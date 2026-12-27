extends CanvasLayer
## Everything written on the screen that is not part of the duel: the title, what the keys do, the pause menu, the frame counter.

const Brush = preload("res://scripts/brush.gd")
const Volume = preload("res://journey/volume.gd")
const Skills = preload("res://scripts/skills.gd")
const Sign = preload("res://scripts/skill_sign.gd")
const INK := Color("221d1a")
const BRUSH := preload("res://journey/font/yuji_boku.woff2")      # Yuji Boku, free under the Open Font License
const PAPER := Color("f3ead5")
const RED := Color("a8322b")
const ROAD_KEYS := [["W A S D", "Walk"], ["Shift", "Run"], ["Mouse", "Look around"], ["C", "Armor"], ["T", "Skills"]]
const FIGHT_KEYS := [["Left click", "Light blows, in a row"], ["Right click", "Hold to guard. Tap just before a hit to parry"], ["Space", "Dodge"], ["1  2  3", "Your skills. They cost gauge. Gold: follows well now"], ["4", "Drink from the gourd"], ["Tab", "A calm look: time crawls"], ["Gold flash", "Parry it"], ["Red flash", "Cannot be guarded, so dodge"]]

var journey: Node3D
var canvas: Control
var box: VBoxContainer
var picture: Control             # the picture sheet beside it
var volume: Control              # the sound sheet of the pause menu
var counter := false
var page := "title"
var shown := 0.0                 # how strongly the hints are drawn
var age := 0.0
var breath_shown := 0.0          # his breath is drawn only while it is not full
var breath_at := Vector2.INF
var font: Font
var frames: Array = []
var numbers := ""
var numbers_age := 9.0
var last_state := []              # what was drawn last

func setup(j: Node3D) -> void:
	journey = j
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	font = ThemeDB.fallback_font
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	box = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-150, -70)
	box.add_theme_constant_override("separation", 12)
	for b in [["Go on", func(): journey.pause(false)], ["Back to the village", func(): _again()], ["Leave the game", func(): get_tree().quit()]]:
		var button := Button.new()
		button.text = b[0]
		button.custom_minimum_size = Vector2(300, 52)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 21)
		for look in [["normal", PAPER], ["hover", Color("ffe2a0")], ["pressed", Color("d99a22")]]:
			var style := StyleBoxFlat.new()
			style.bg_color = look[1]
			style.border_color = INK
			style.set_border_width_all(3)
			button.add_theme_stylebox_override(look[0], style)
		for c in ["font_color", "font_hover_color", "font_pressed_color"]:
			button.add_theme_color_override(c, INK)
		button.pressed.connect(b[1])
		box.add_child(button)
	box.visible = false
	add_child(box)
	volume = Volume.new()
	add_child(volume)
	volume.setup(j.get_node("Duel").sounds)
	picture = preload("res://journey/graphics_sheet.gd").new()
	add_child(picture)
	picture.setup(j)

func _unhandled_input(e: InputEvent) -> void:
	if get_tree().paused and (e.is_action_pressed("menu") or e.is_action_pressed("help")):
		get_viewport().set_input_as_handled()
		journey.pause(false)

func _again() -> void:
	journey.pause(false)
	journey.to_village()

func title() -> void:
	_turn_to("title")

func road() -> void:
	_turn_to("road")

func facing() -> void:
	_turn_to("facing")

func fight() -> void:
	_turn_to("fight")

func _turn_to(p: String) -> void:
	page = p
	age = 0.0
	shown = 0.0

func menu(on: bool) -> void:
	box.visible = on
	volume.visible = on
	picture.visible = on
	volume.sounds.play("open" if on else "close")

func _process(dt: float) -> void:
	if journey == null:
		return
	age += dt
	var wanted := false
	match page:
		"title": wanted = true
		"road": wanted = journey.walked < 9.0
		"facing": wanted = age > 0.7
		"fight": wanted = age < 12.0
	if page != "title" and (get_tree().paused or journey.choosing()):
		wanted = false
	var tired: bool = journey.stage == journey.Stage.ROAD and journey.breath.left < 99.9 and not journey.choosing() and not get_tree().paused
	breath_shown = move_toward(breath_shown, 1.0 if tired else 0.0, dt * (5.0 if tired else 1.8))
	shown = move_toward(shown, 1.0 if wanted else 0.0, dt * 2.5)
	frames.append(dt)
	numbers_age += dt
	if counter and numbers_age > 0.4:
		numbers_age = 0.0
		var all := 0.0
		var worst := 0.0
		for f in frames:
			all += f
			worst = maxf(worst, f)
		numbers = "%d frames per second, slowest %.1f ms\n%d draw calls, %.1f million triangles" % [roundi(frames.size() / maxf(all, 0.0001)), worst * 1000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000000.0]
	if frames.size() > 40 and numbers_age < dt * 1.5:
		frames.clear()
	elif frames.size() > 400:
		frames = frames.slice(200)
	# Drawn again only when something on it changes
	var state := [canvas.size, get_tree().paused, counter, numbers if counter else "", page, journey.stage, shown, Skills.chosen, journey.Armory.worn, journey.Armory.style, Engine.get_process_frames() if breath_shown > 0.0 else 0]
	if state != last_state:
		last_state = state.duplicate(true)
		canvas.queue_redraw()

func _text(at: Vector2, text: String, size: int, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	canvas.draw_string_outline(font, at, text, align, width, size, 8, Color(PAPER, color.a))
	canvas.draw_string(font, at, text, align, width, size, color)

func _draw_all() -> void:
	var size := canvas.size
	if counter:
		canvas.draw_rect(Rect2(size.x * 0.5 - 160, 4, 320, 64), Color(PAPER, 0.9))      # between the two health bars: covers nothing
		canvas.draw_multiline_string(font, Vector2(size.x * 0.5 - 160, 20), numbers + "\nF3 hides this", HORIZONTAL_ALIGNMENT_CENTER, 320, 14, -1, INK)
	if get_tree().paused:
		canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(PAPER, 0.62))
		_brush(Vector2(0, 128), "Last Fall", 72, INK, size.x)
		_list(Vector2(size.x * 0.5 - 260, size.y * 0.5 + 118), FIGHT_KEYS if journey.stage >= journey.Stage.FACING else ROAD_KEYS, 1.0)
		return
	if breath_shown > 0.0:
		_draw_breath()
	if shown <= 0.0:
		return
	var a := shown
	if page == "title":
		_brush(Vector2(0, 104), "Last Fall", 104, Color(INK, a), size.x)
		canvas.draw_rect(Rect2(size.x * 0.5 - 150, size.y - 124, 300, 38), Color(PAPER, 0.94 * a))
		canvas.draw_rect(Rect2(size.x * 0.5 - 150, size.y - 124, 300, 38), Color(INK, a), false, 2.0)
		canvas.draw_string(font, Vector2(size.x * 0.5 - 150, size.y - 98), "Press Enter to set out", HORIZONTAL_ALIGNMENT_CENTER, 300, 22, Color(INK, a))
	if page == "facing":                 # nobody moves until he is ready, so this may take its time
		_brush(Vector2(0, 92), "Ganzo", 78, Color(INK, a), size.x)
		_text(Vector2(0, 126), "The Wall Breaker", 20, Color(INK, a), size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_list(Vector2(size.x - 552, size.y - 96 - FIGHT_KEYS.size() * 27.0), FIGHT_KEYS, a)
		_what_he_brings(Vector2(32, size.y - 238), a)
		_text(Vector2(0, size.y - 28), "Press Enter or strike when you are ready", 22, Color(INK, a), size.x, HORIZONTAL_ALIGNMENT_CENTER)
	elif page == "fight":
		_text(Vector2(size.x - 332, size.y - 18), "H: pause and show the keys", 14, Color(INK, a), 300, HORIZONTAL_ALIGNMENT_RIGHT)      # bottom right: his skills are on the left
	else:                            # the road keys, in one quiet line
		var long := -34.0
		for k in ROAD_KEYS:
			long += font.get_string_size(k[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 28.0 + font.get_string_size(k[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 34.0
		var x := (size.x - long) * 0.5
		for k in ROAD_KEYS:
			var w := font.get_string_size(k[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 18.0
			canvas.draw_rect(Rect2(x, size.y - 74, w, 30), Color(PAPER, 0.94 * a))
			canvas.draw_rect(Rect2(x, size.y - 74, w, 30), Color(INK, a), false, 2.0)
			canvas.draw_string(font, Vector2(x + 9, size.y - 52), k[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(INK, a))
			_text(Vector2(x + w + 10, size.y - 52), k[1], 19, Color(INK, a))
			x += w + 10.0 + font.get_string_size(k[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 34.0

## Before the duel: his armor's way of fighting and his three skills, and the keys that change them
func _what_he_brings(o: Vector2, a: float) -> void:
	var style: Dictionary = journey.player.style
	Brush.paper(canvas, Rect2(o, Vector2(430, 176)), a, 6)
	canvas.draw_string(Brush.WORDS, o + Vector2(18, 32), style.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(RED, a))
	canvas.draw_multiline_string(font, o + Vector2(18, 53), style.hint, HORIZONTAL_ALIGNMENT_LEFT, 396, 15, 2, Color(INK, a))
	Brush.begin(canvas)
	for i in Skills.chosen.size():
		Sign.draw(canvas, o + Vector2(50 + i * 92, 118), Skills.chosen[i], 28.0, {"alpha": a})
	Brush.end()
	canvas.draw_string(font, o + Vector2(302, 108), "C  armor", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(INK, a))
	canvas.draw_string(font, o + Vector2(302, 134), "T  skills", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(INK, a))

## One stroke of ink beside him that gets shorter as he runs. Red when he is spent, gold when his second wind comes
func _draw_breath() -> void:
	var b: RefCounted = journey.breath
	var eye: Camera3D = journey.eye
	var aside: Vector3 = eye.global_transform.basis.x
	var spot: Vector2 = eye.unproject_position(journey.spot + Vector3(0, 1.02, 0) + aside * 0.62)
	breath_at = spot if breath_at == Vector2.INF or breath_at.distance_to(spot) > 120.0 else breath_at.lerp(spot, 0.25)
	var at := breath_at.round()
	var a := breath_shown
	var long := 128.0
	Brush.begin(canvas)
	Brush.stroke(canvas, at - Vector2(5, 0), at + Vector2(long + 8, 0), 19.0, Color(PAPER, 0.80 * a), 3, 0.05)
	Brush.stroke(canvas, at, at + Vector2(long, 0), 9.0, Color(INK, 0.16 * a), 3, 0.10)
	var color := INK.lerp(RED, 1.0 if b.dry else smoothstep(30.0, 12.0, b.left)).lerp(Color("d99a22"), b.gift)
	Brush.stroke(canvas, at, at + Vector2(long, 0), 10.0, Color(color, a), 3, 0.10, maxf(b.left / 100.0, 0.03))
	if b.dry:                             # from here he runs again by himself
		var x: float = at.x + long * journey.Armory.BREATH_AGAIN / 100.0
		Brush.line(canvas, Vector2(x, at.y - 9), Vector2(x, at.y + 9), Color(INK, 0.7 * a), 2.0)
	Brush.end()

func _brush(at: Vector2, text: String, size: int, color: Color, width: float) -> void:
	canvas.draw_string_outline(BRUSH, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, 14, Color(PAPER, color.a * 0.85))
	canvas.draw_string(BRUSH, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)

func _list(at: Vector2, keys: Array, a: float) -> void:
	var h := keys.size() * 27.0 + 20.0
	Brush.paper(canvas, Rect2(at, Vector2(520, h)), a, 14)
	for i in keys.size():
		canvas.draw_string(font, at + Vector2(16, 29 + i * 27), keys[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(RED, a))
		canvas.draw_string(font, at + Vector2(126, 29 + i * 27), keys[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(INK, a))
