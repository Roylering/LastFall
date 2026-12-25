extends CanvasLayer
## Everything written on the screen that is not part of the duel: the title, what the keys do, the pause menu, the frame counter.

const INK := Color("221d1a")
const BRUSH := preload("res://journey/font/yuji_boku.woff2")      # Yuji Boku, free under the Open Font License
const PAPER := Color("f3ead5")
const RED := Color("a8322b")
const ROAD_KEYS := [["W A S D", "Walk"], ["Shift", "Run"], ["Mouse", "Look around"], ["C", "Change armor"]]
const FIGHT_KEYS := [["Left click", "Light attack, up to 3 in a row"], ["Right click", "Hold to guard. Tap just before a hit to parry"], ["Space", "Dodge"], ["Tab", "Freeze time and queue moves (needs gauge)"], ["Gold flash", "Parry it"], ["Red flash", "Cannot be guarded, so dodge"]]

var journey: Node3D
var canvas: Control
var box: VBoxContainer
var counter := false
var page := "title"
var shown := 0.0                 # how strongly the hints are drawn
var age := 0.0
var font: Font
var frames: Array = []
var numbers := ""
var numbers_age := 9.0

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
	if page != "title" and (get_tree().paused or journey.wardrobe.open):
		wanted = false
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
		numbers = "%d frames per second   slowest %.1f ms   %d draw calls   %.1f million triangles" % [roundi(frames.size() / maxf(all, 0.0001)), worst * 1000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000000.0]
	if frames.size() > 40 and numbers_age < dt * 1.5:
		frames.clear()
	elif frames.size() > 400:
		frames = frames.slice(200)
	canvas.queue_redraw()

func _text(at: Vector2, text: String, size: int, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	canvas.draw_string_outline(font, at, text, align, width, size, 8, Color(PAPER, color.a))
	canvas.draw_string(font, at, text, align, width, size, color)

func _draw_all() -> void:
	var size := canvas.size
	if counter:
		canvas.draw_rect(Rect2(0, size.y - 26, size.x, 26), Color(PAPER, 0.9))
		canvas.draw_string(font, Vector2(12, size.y - 8), numbers + "      F3 hides this", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)
	if get_tree().paused:
		canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(PAPER, 0.62))
		_brush(Vector2(0, 128), "Last Fall", 72, INK, size.x)
		_list(Vector2(size.x * 0.5 - 260, size.y * 0.5 + 118), FIGHT_KEYS if journey.stage >= journey.Stage.FACING else ROAD_KEYS, 1.0)
		return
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
		_list(Vector2(size.x - 552, size.y - 262), FIGHT_KEYS, a)
		_text(Vector2(0, size.y - 28), "Press Enter or strike when you are ready", 22, Color(INK, a), size.x, HORIZONTAL_ALIGNMENT_CENTER)
	elif page == "fight":
		_text(Vector2(32, size.y - 18), "H: pause and show the keys", 14, Color(INK, a))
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

func _brush(at: Vector2, text: String, size: int, color: Color, width: float) -> void:
	canvas.draw_string_outline(BRUSH, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, 14, Color(PAPER, color.a * 0.85))
	canvas.draw_string(BRUSH, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)

func _list(at: Vector2, keys: Array, a: float) -> void:
	var h := keys.size() * 27.0 + 20.0
	canvas.draw_rect(Rect2(at, Vector2(520, h)), Color(PAPER, 0.92 * a))
	canvas.draw_rect(Rect2(at, Vector2(520, h)), Color(INK, a), false, 2.0)
	for i in keys.size():
		canvas.draw_string(font, at + Vector2(16, 29 + i * 27), keys[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(RED, a))
		canvas.draw_string(font, at + Vector2(126, 29 + i * 27), keys[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(INK, a))
