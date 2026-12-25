extends CanvasLayer
## Where he changes his armor. C opens it on the road; left and right choose, X changes the style, C or Enter closes it.
## All numbers come from scripts/armory.gd.

const Armory = preload("res://scripts/armory.gd")
const Guide = preload("res://journey/guide.gd")
const KANJI := preload("res://journey/font/yuji_boku_kanji.woff2")      # Yuji Boku, free under the Open Font License
const INK := Guide.INK
const PAPER := Guide.PAPER
const RED := Guide.RED
const BLUE := Color("37536b")
const BARS := [["cut", "Cut"], ["thrust", "Thrust"], ["crush", "Crush"], ["guard", "Guard"], ["steady", "Steadiness"]]
const WIDE := 432.0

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
var closed := -9                 # the picture in which it was closed: the key that closes it does nothing else
var before: Camera3D             # the camera that was looking until now

func setup(j: Node3D) -> void:
	journey = j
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
	if on == open:
		return
	open = on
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
	else:
		visible = false
		closed = Engine.get_process_frames()
		if before:
			before.make_current()
		Armory.note_down()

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
	elif e.is_action_pressed("wardrobe") or e.is_action_pressed("start") or e.is_action_pressed("menu"):
		show_it(false)
	else:
		return
	get_viewport().set_input_as_handled()

func choose(i: int) -> void:
	var all := choices()
	at = posmod(i, all.size())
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
	var h := 520.0
	var o := Vector2(canvas.size.x - WIDE - 44.0 + (1.0 - a) * 30.0, maxf((canvas.size.y - h) * 0.5 - 10.0, 12.0))
	canvas.draw_rect(Rect2(o, Vector2(WIDE, h)), Color(PAPER, 0.95 * a))
	canvas.draw_rect(Rect2(o, Vector2(WIDE, h)), Color(INK, a), false, 3.0)
	canvas.draw_string(KANJI, o + Vector2(WIDE - 24.0 - KANJI.get_string_size(gear.kanji_of[Armory.style] if gear.has("kanji_of") else gear.kanji, HORIZONTAL_ALIGNMENT_LEFT, -1, 58).x, 70), gear.kanji_of[Armory.style] if gear.has("kanji_of") else gear.kanji, HORIZONTAL_ALIGNMENT_LEFT, -1, 58, Color(RED, 0.9 * a))
	var title: String = gear.styles[Armory.style] if gear.has("styles") and gear.get("styles_rename", false) else gear.name
	canvas.draw_string(font, o + Vector2(24, 48), title, HORIZONTAL_ALIGNMENT_LEFT, WIDE - 160.0, 28, Color(INK, a))
	canvas.draw_string(font, o + Vector2(24, 72), "%d of %d" % [at + 1, choices().size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(INK, 0.75 * a))
	canvas.draw_multiline_string(font, o + Vector2(24, 108), gear.get("story", ""), HORIZONTAL_ALIGNMENT_LEFT, WIDE - 48.0, 17, 3, Color(INK, a))
	var y := 182.0
	var pace := Armory.pace_of(gear.weight)
	canvas.draw_line(o + Vector2(24, y - 6), o + Vector2(WIDE - 24, y - 6), Color(INK, 0.5 * a), 1.5)
	canvas.draw_string(font, o + Vector2(24, y + 24), "Weight", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(INK, a))
	canvas.draw_string(font, o + Vector2(140, y + 24), ("%.1f kg" % gear.weight).replace(".0 ", " "), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(INK, a))
	canvas.draw_string(font, o + Vector2(236, y + 24), "Speed", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(INK, a))
	canvas.draw_string(font, o + Vector2(306, y + 24), "%d %%" % roundi(pace * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(BLUE if pace > 1.001 else RED if pace < 0.999 else INK, a))
	y += 52.0
	for b in BARS:
		var v := _value(b[0], gear)
		drawn_[b[0]] = lerpf(drawn_.get(b[0], v), v, 0.18)
		var w: float = drawn_[b[0]]
		canvas.draw_string(font, o + Vector2(24, y + 17), b[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(INK, a))
		var line := Rect2(o + Vector2(140, y + 4), Vector2(200, 13))
		var full := 0.6 if b[0] != "guard" else 1.0
		canvas.draw_rect(line, Color(INK, 0.12 * a))
		canvas.draw_rect(Rect2(line.position, Vector2(line.size.x * clampf(absf(w) / full, 0.0, 1.0), line.size.y)), Color(BLUE if w >= 0.0 else RED, a))
		canvas.draw_rect(line, Color(INK, a), false, 1.5)
		canvas.draw_string(font, o + Vector2(352, y + 17), "%d %%" % roundi(v * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(INK if v >= 0.0 else RED, a))
		y += 32.0
	canvas.draw_string(font, o + Vector2(24, y + 14), "How much of each blow it stops. Guard: while he blocks.", HORIZONTAL_ALIGNMENT_LEFT, WIDE - 48.0, 14, Color(INK, 0.8 * a))
	var styles: Array = gear.get("styles", [])
	if styles.size() > 1:
		canvas.draw_string(font, o + Vector2(24, y + 44), "X  " + "      ".join(styles), HORIZONTAL_ALIGNMENT_LEFT, WIDE - 48.0, 17, Color(INK, a))
		var x := font.get_string_size("X  " + "      ".join(styles.slice(0, Armory.style)) + ("      " if Armory.style > 0 else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		canvas.draw_rect(Rect2(o + Vector2(24 + x, y + 49), Vector2(font.get_string_size(styles[Armory.style], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, 3)), Color(RED, a))
	canvas.draw_line(o + Vector2(24, h - 50), o + Vector2(WIDE - 24, h - 50), Color(INK, 0.5 * a), 1.5)
	canvas.draw_string(font, o + Vector2(24, h - 20), "A / D  choose      Mouse  turn      C  done", HORIZONTAL_ALIGNMENT_LEFT, WIDE - 48.0, 17, Color(INK, a))
