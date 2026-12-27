extends CanvasLayer
## Where he changes his armor. C opens it on the road; left and right choose, X changes the style, C or Enter closes it.
## All numbers come from scripts/armory.gd.

const Whole = preload("res://scripts/whole_body.gd")
const Armory = preload("res://scripts/armory.gd")
const Outfit = preload("res://scripts/ronin_outfit.gd")
const Guide = preload("res://journey/guide.gd")
const Brush = preload("res://scripts/brush.gd")
const Breath = preload("res://journey/breath.gd")
const KANJI := Brush.KANJI
const INK := Guide.INK
const PAPER := Guide.PAPER
const RED := Guide.RED
const BLUE := Color("37536b")
const BARS := [["cut", "Cut"], ["thrust", "Thrust"], ["crush", "Crush"], ["guard", "Guard"], ["steady", "Steadiness"]]
const WIDE := 440.0

var journey: Node3D
var open := false
var shown := 0.0
var canvas: Control
var view: Camera3D
var at := 0                     # which one of the armors he may wear
var turn_ := 0.0                 # the player may look at him from all sides
var turning := 0.0
var drawn_ := {}                 # bars that slide to their new length
var font: Font
var worths := {}                 # armor -> what one breath gives (breath.gd)
var closed := -9                 # the picture in which it was closed: the key that closes it does nothing else
var before: Camera3D             # the camera that was looking until now

func setup(j: Node3D) -> void:
	journey = j
	Whole.single = false
	layer = 6
	font = ThemeDB.fallback_font
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	view = Camera3D.new()
	view.fov = 30.0
	view.near = 0.06
	view.far = 500.0
	journey.add_child(view)
	visible = false

func choices() -> Array:
	return Armory.ORDER.filter(func(id): return Armory.may_wear(id))

func show_it(on: bool) -> void:
	Whole.single = on                          # looked at from close by: every part as it was made
	if on == open:
		return
	open = on
	journey.duel.sounds.play("open" if on else "close")
	if on:
		visible = true
		shown = 0.0
		turn_ = 0.0
		turning = 0.0
		at = maxi(choices().find(Armory.worn), 0)
		drawn_ = {}
		journey.wish = Vector2.ZERO
		before = get_viewport().get_camera_3d()
		_look(1.0)
		view.make_current()
		_fetch()
	else:
		visible = false
		Whole.forget()
		closed = Engine.get_process_frames()
		if before:
			before.make_current()
		Armory.note_down()

## The armors to the left and right are loaded while he looks at this one
func _fetch() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var all := choices()
	Whole.ahead(all[at])
	for k: int in [1, -1]:
		var id: String = all[posmod(at + k, all.size())]
		for path in Outfit.files_of(id, 0):
			if not ResourceLoader.has_cached(path):
				ResourceLoader.load_threaded_request(path)
		Whole.ahead(id)

func _unhandled_input(e: InputEvent) -> void:
	if not open or get_tree().paused:
		return
	if e is InputEventMouseMotion:
		turn_ -= e.relative.x * 0.006
	elif e.is_action_pressed("move_left"):
		choose(at - 1)
	elif e.is_action_pressed("move_right"):
		choose(at + 1)
	elif e.is_action_pressed("other_style"):
		other_style()
	elif e.is_action_pressed("tree"):
		show_it(false)
		journey.loadout.show_it(true)
	elif e.is_action_pressed("wardrobe") or e.is_action_pressed("start") or e.is_action_pressed("menu"):
		show_it(false)
	else:
		return
	get_viewport().set_input_as_handled()

func choose(i: int) -> void:
	var all := choices()
	at = posmod(i, all.size())
	_fetch()
	journey.player.wear(all[at], 0)

func other_style() -> void:
	var styles: Array = Armory.ALL[Armory.worn].get("styles", [])
	if styles.size() > 1:
		journey.player.wear(Armory.worn, (Armory.style + 1) % styles.size())

func _process(dt: float) -> void:
	if not open:
		return
	shown = move_toward(shown, 1.0, dt * 5.0)
	var stick := Input.get_axis("look_left", "look_right") if InputMap.has_action("look_left") else 0.0
	turn_ -= stick * dt * 2.5
	_look(1.0 - exp(-dt * 9.0))
	canvas.queue_redraw()

## He stands on the left, the paper with the numbers on the right
func _look(k: float) -> void:
	turning = lerpf(turning, turn_, k)
	var him: Vector3 = journey.player.position + Vector3(0, 0.90, 0)
	var way := Basis(Vector3.UP, journey.facing + 0.30 + turning)
	var side: Vector3 = way * Vector3.RIGHT
	var from: Vector3 = him + way * Vector3(0, 0.25, -4.6)
	view.look_at_from_position(from, him, Vector3.UP)
	view.h_offset = 0.72 * minf(canvas.size.x / maxf(canvas.size.y, 1.0) / 1.78, 1.2) if side != Vector3.ZERO else 0.0

func _value(id: String, gear: Dictionary) -> float:
	match id:
		"guard": return 1.0 - gear.through_guard
	return gear[id]

func _draw_all() -> void:
	var gear: Dictionary = Armory.ALL[Armory.worn]
	var a := shown
	var h := 676.0
	var o := Vector2(canvas.size.x - WIDE - 36.0 + (1.0 - a) * 30.0, maxf((canvas.size.y - h) * 0.5, 6.0))
	var ink := Color(INK, a)
	Brush.paper(canvas, Rect2(o, Vector2(WIDE, h)), a, 2, 3.0)
	var kanji: String = gear.kanji_of[Armory.style] if gear.has("kanji_of") else gear.kanji
	var wide := KANJI.get_string_size(kanji, HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x
	Brush.kanji(canvas, o + Vector2(WIDE - 24.0 - wide * 0.5, 48), kanji, 54, Color(RED, 0.9 * a))
	var title: String = gear.styles[Armory.style] if gear.has("styles") and gear.get("styles_rename", false) else gear.name
	_say(o + Vector2(24, 46), title, 28, ink)
	_say(o + Vector2(24, 68), "%d of %d" % [at + 1, choices().size()], 14, Color(INK, 0.7 * a))
	var y := 98.0
	y += _lines(o + Vector2(24, y), gear.get("story", ""), 15, Color(INK, 0.85 * a)) + 12.0
	# How he fights in it
	Brush.stroke(canvas, o + Vector2(24, y), o + Vector2(WIDE - 24, y), 3.0, Color(INK, 0.55 * a), 5, 0.3)
	y += 28.0
	_say(o + Vector2(24, y), gear.style.name, 21, Color(RED, a))
	var small := KANJI.get_string_size(gear.style.kanji, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	Brush.kanji(canvas, o + Vector2(WIDE - 24.0 - small * 0.5, y - 8), gear.style.kanji, 24, Color(RED, 0.8 * a))
	y += 21.0
	y += _lines(o + Vector2(24, y), gear.style.how, 15, ink) + 8.0
	# What it stops
	Brush.stroke(canvas, o + Vector2(24, y), o + Vector2(WIDE - 24, y), 3.0, Color(INK, 0.55 * a), 6, 0.3)
	y += 25.0
	var pace := Armory.pace_of(gear.weight)
	_say(o + Vector2(24, y), "Weight", 16, ink)
	_say(o + Vector2(124, y), ("%.1f kg" % gear.weight).replace(".0 ", " "), 16, ink)
	_say(o + Vector2(232, y), "Speed", 16, ink)
	_say(o + Vector2(292, y), "%d %%" % roundi(pace * 100.0), 16, Color(BLUE if pace > 1.001 else RED if pace < 0.999 else INK, a))
	y += 10.0
	for b in BARS:
		var v := _value(b[0], gear)
		drawn_[b[0]] = lerpf(drawn_.get(b[0], v), v, 0.18)
		_say(o + Vector2(24, y + 14), b[1], 16, ink)
		_line(o + Vector2(124, y + 9), 212.0, drawn_[b[0]] / (0.6 if b[0] != "guard" else 1.0), BLUE if drawn_[b[0]] >= 0.0 else RED, a)
		_say(o + Vector2(352, y + 14), "%d %%" % roundi(v * 100.0), 16, Color(INK if v >= 0.0 else RED, a))
		y += 23.0
	y += 6.0
	# His breath on the road
	Brush.stroke(canvas, o + Vector2(24, y), o + Vector2(WIDE - 24, y), 3.0, Color(INK, 0.55 * a), 7, 0.3)
	if not worths.has(Armory.worn):
		worths[Armory.worn] = Breath.worth(Armory.worn)
	var one: Dictionary = worths[Armory.worn]
	drawn_["breath"] = lerpf(drawn_.get("breath", one.metres), one.metres, 0.18)
	_say(o + Vector2(24, y + 26), "Breath", 16, ink)
	_line(o + Vector2(124, y + 21), 212.0, drawn_.breath / 140.0, INK, a)
	_say(o + Vector2(352, y + 26), "%d m" % roundi(one.metres), 16, ink)
	_say(o + Vector2(24, y + 47), "Runs %d s, then jogs. Fresh again after %d s of walking." % [roundi(one.seconds), roundi(one.full)], 14, Color(INK, 0.85 * a))
	_lines(o + Vector2(24, y + 65), gear.stamina.trait + ": " + gear.stamina.says if gear.stamina.trait != "" else "", 14, Color(INK, 0.85 * a))
	var styles: Array = gear.get("styles", [])
	if styles.size() > 1:
		var x := 24.0
		_say(o + Vector2(x, h - 44), "X", 16, Color(RED, a))
		x += 22.0
		var letters := 16 if styles.size() < 4 else 13       # many styles: smaller, so they stay on the paper
		for i in styles.size():
			_say(o + Vector2(x, h - 44), styles[i], letters, ink)
			var w := font.get_string_size(styles[i], HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
			if i == Armory.style:
				Brush.stroke(canvas, o + Vector2(x - 2, h - 37), o + Vector2(x + w + 4, h - 37), 4.0, Color(RED, a), 1)
			x += w + (26.0 if styles.size() < 4 else 14.0)
	_say(o + Vector2(24, h - 14), "A / D  choose     Mouse  turn     T  skills     C  done", 15, Color(INK, 0.9 * a))

func _say(where: Vector2, text: String, size: int, color: Color) -> void:
	canvas.draw_string(font, where, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

## Writes over several lines and says how high they are together
func _lines(where: Vector2, text: String, size: int, color: Color) -> float:
	canvas.draw_multiline_string(font, where, text, HORIZONTAL_ALIGNMENT_LEFT, WIDE - 48.0, size, 7, color)
	return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, WIDE - 48.0, size).y

func _line(where: Vector2, long: float, part: float, color: Color, a: float) -> void:
	Brush.stroke(canvas, where, where + Vector2(long, 0), 10.0, Color(INK, 0.13 * a), 2, 0.06)
	if absf(part) > 0.01:
		Brush.stroke(canvas, where, where + Vector2(long, 0), 10.0, Color(color, a), 2, 0.10, maxf(absf(part), 0.04))
