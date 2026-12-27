extends CanvasLayer
## F4: measures how fast the game runs on this computer. A minute through the same places as Ömer's screenshots: village, forest, gate, and the duel in
## four armors with skills flying. At the end a small table on the screen; it is also in user://benchmark.txt and in the clipboard, ready to paste.
## Vertical sync and the frame limit are off while it runs. F4 or Esc stops it.

const Brush = preload("res://scripts/brush.gd")
const Graphics = preload("res://scripts/graphics.gd")
const Armory = preload("res://scripts/armory.gd")
const Skills = preload("res://scripts/skills.gd")
const NOTE := "user://benchmark.txt"
var settle := 1.2             # seconds after each change that are written down apart
var measure := 6.0
## name, armor, look, where he stands, which way he goes (degrees); "duel" or ""
const PLACES := [
	["Village, Road Clothes", "road", 0, Vector3(0, 0, 124), 0.0, ""],
	["Forest, Paper Names", "paper_names", 0, Vector3(4, 0, 84), -52.0, ""],
	["Gate, Thorn", "heron", 1, Vector3(1.0, 0, 99.0), 0.0, ""],
	["Duel, Paper Names", "paper_names", 0, Vector3(0, 0, 3.5), 0.0, "duel"],
	["Duel, Thorn", "heron", 1, Vector3(3.0, 0, 1.0), 0.0, "duel"],
	["Duel, Temple Bell", "temple_bell", 0, Vector3(1.0, 0, -3.0), 0.0, "duel"],
	["Duel, Red Maple", "red_maple", 0, Vector3(-2.0, 0, -2.5), 0.0, "duel"],
	["Duel, Red Maple, storm", "red_maple", 1, Vector3(2.0, 0, 2.5), 0.0, "duel"],
]

var game: Node3D
var sheet: Control
var now := -1
var clock := 0.0
var last := 0
var frames := PackedFloat32Array()
var cpu := 0.0
var gpu := 0.0
var script_ := 0.0
var code := 0.0                # milliseconds from the first script of a picture to the moment it is drawn
var draws := 0.0
var tris := 0.0
var settle_worst := 0.0
var rows: Array = []
var text := ""
var kept := {}
var next := 0.0
var luck := RandomNumberGenerator.new()
var over := false

func setup(g: Node3D) -> void:
	game = g
	layer = 20
	process_priority = -10
	kept = {"worn": Armory.worn, "style": Armory.style, "chosen": Skills.chosen.duplicate(), "input": game.duel.player.use_input}
	luck.seed = 7
	game.use_input = false
	game.duel.player.use_input = false
	game._hold_mouse(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	RenderingServer.frame_pre_draw.connect(_drawn)
	sheet = Control.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.draw.connect(_draw_it)
	add_child(sheet)
	_go_on()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("measure") or e.is_action_pressed("menu") or (over and e.is_action_pressed("start")):
		get_viewport().set_input_as_handled()
		_leave()
	elif e is InputEventKey or e is InputEventMouseButton:
		get_viewport().set_input_as_handled()

func _go_on() -> void:
	if now >= 0:
		_note()
	now += 1
	if now >= PLACES.size():
		_finish()
		return
	var p: Array = PLACES[now]
	clock = 0.0
	settle_worst = 0.0
	frames.clear()
	cpu = 0.0
	gpu = 0.0
	script_ = 0.0
	draws = 0.0
	tris = 0.0
	last = 0
	var him: Node3D = game.player
	him.wear(p[1], p[2])
	if p[5] == "":
		if game.stage != game.Stage.ROAD:
			game.to_village()
			game.set_out()
		game.place(p[3], deg_to_rad(p[4]))
		game.world.mood(game.spot, 1.0)
		game.world.look(game.eye.global_position, true)
	else:
		if game.stage != game.Stage.DUEL:
			him.model.stop_roaming()
			game.stage = game.Stage.DUEL
			game.eye_done = true
			game.guide.fight()
			game._wake_ganzo(Vector3.ZERO)
		him.model.visible = true
		game.duel.restart()
		game.duel.phase = game.duel.Phase.FIGHT
		him.position = p[3]
		game.rival.position = p[3] + Vector3(0, 0, -3.2).rotated(Vector3.UP, now * 1.3)
		game.duel.hud.visible = true
		game.duel.set_physics_process(true)
		game.duel.camera.set_process(true)
		game.duel.camera.snap()
		game.duel.camera.make_current()
		game.world.mood(p[3], 1.0)
		game.world.look(game.duel.camera.global_position, true)
	next = 0.4
	sheet.queue_redraw()

func _drawn() -> void:
	code = (Time.get_ticks_usec() - last) / 1000.0

func _process(dt: float) -> void:
	if over:
		return
	var t := Time.get_ticks_usec()
	var took := (t - last) / 1000.0 if last > 0 else 0.0
	last = t
	clock += dt
	if took > 0.0:
		if clock < settle:
			settle_worst = maxf(settle_worst, took)
		else:
			var v := get_viewport().get_viewport_rid()
			frames.append(took)
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(v) + RenderingServer.get_frame_setup_time_cpu()
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(v)
			script_ += code
			draws += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			tris += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000000.0
	if clock > settle + measure:
		_go_on()
		return
	var step := minf(dt, 0.05)
	if PLACES[now][5] == "":
		game.wish = Vector2(0, 1)
		game.hurry = clock > settle + measure * 0.5
		game.breath.fill()
	else:
		_fight(step)
	game.advance(step)

## Both strike, he casts everything he knows, and nobody dies
func _fight(dt: float) -> void:
	var p: Node3D = game.player
	p.hp = maxf(p.hp, p.max_hp * 0.5)
	game.rival.hp = maxf(game.rival.hp, game.rival.max_hp * 0.5)
	next -= dt
	if next > 0.0:
		return
	next = luck.randf_range(0.35, 0.8)
	p.gauge = 300.0
	p.move_dir = Vector2(luck.randf_range(-1, 1), luck.randf_range(-0.3, 1))
	match luck.randi() % 6:
		0, 1: p.attack_buffer = 0.2
		2: p.dodge_buffer = 0.2
		_: p.want(Skills.ALL.keys()[luck.randi() % Skills.ALL.size()])

func _note() -> void:
	if frames.is_empty():
		return
	var sorted := frames.duplicate()
	sorted.sort()
	var n := sorted.size()
	var all := 0.0
	for f in sorted:
		all += f
	var few := maxi(n / 100, 1)
	var slow := 0.0
	for i in few:
		slow += sorted[n - 1 - i]
	rows.append([PLACES[now][0], 1000.0 * n / all, 1000.0 / (slow / few), sorted[n - 1], script_ / n, cpu / n, gpu / n, draws / n, tris / n, settle_worst])

func _finish() -> void:
	over = true
	game.duel.set_physics_process(false)
	var w := get_window().size
	var lines := PackedStringArray()
	lines.append("LAST FALL, speed test")
	lines.append("%s, %s, Godot %s%s" % [RenderingServer.get_video_adapter_name(), OS.get_processor_name(), Engine.get_version_info().string, ", editor build" if OS.has_feature("editor") else ""])
	lines.append("%d x %d, quality %s" % [w.x, w.y, Graphics.LEVELS[Graphics.level]])
	lines.append("%-24s %6s %7s %8s %8s %8s %7s %6s %6s %8s" % ["place", "fps", "1% low", "slowest", "scripts", "drawing", "GPU", "draws", "M tri", "change"])
	for r: Array in rows:
		lines.append("%-24s %6.0f %7.0f %5.1f ms %5.2f ms %5.2f ms %4.1f ms %5.0f %6.2f %5.0f ms" % r)
	lines.append("scripts = all code; drawing = processor time to give the picture to the card; change = slowest picture while place and armor changed")
	text = "\n".join(lines)
	print(text)
	var f := FileAccess.open(NOTE, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
	DisplayServer.clipboard_set(text)
	sheet.queue_redraw()

func _leave() -> void:
	game.duel.player.use_input = kept.input
	Skills.chosen = kept.chosen
	game.player.wear(kept.worn, kept.style)
	Graphics.pace()
	RenderingServer.frame_pre_draw.disconnect(_drawn)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), false)
	game.use_input = true
	game.to_village()
	queue_free()

func _draw_it() -> void:
	var size := sheet.size
	if not over:
		sheet.draw_string_outline(ThemeDB.fallback_font, Vector2(0, size.y - 60), "Speed test %d of %d: %s.   F4 stops it" % [now + 1, PLACES.size(), PLACES[mini(now, PLACES.size() - 1)][0]], HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, 8, Brush.PAPER)
		sheet.draw_string(ThemeDB.fallback_font, Vector2(0, size.y - 60), "Speed test %d of %d: %s.   F4 stops it" % [now + 1, PLACES.size(), PLACES[mini(now, PLACES.size() - 1)][0]], HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Brush.INK)
		return
	var wide := minf(size.x - 40.0, 1060.0)
	var o := Vector2((size.x - wide) * 0.5, maxf((size.y - 420.0) * 0.5, 10.0))
	Brush.paper(sheet, Rect2(o, Vector2(wide, 420)), 1.0, 7)
	var font := ThemeDB.fallback_font
	sheet.draw_string(Brush.WORDS, o + Vector2(24, 42), "Speed test", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Brush.RED)
	sheet.draw_string(font, o + Vector2(24, 68), text.get_slice("\n", 1) + ".  " + text.get_slice("\n", 2), HORIZONTAL_ALIGNMENT_LEFT, wide - 48, 14, Brush.INK)
	var y := o.y + 100.0
	var x := [0.0, 270.0, 340.0, 420.0, 510.0, 600.0, 690.0, 770.0, 840.0, 915.0]
	var k := (wide - 60.0) / 1000.0
	var heads := ["", "fps", "1 % low", "slowest", "scripts", "drawing", "GPU", "draws", "M tri", "change"]
	for i in heads.size():
		sheet.draw_string(font, Vector2(o.x + 24 + x[i] * k, y), heads[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Brush.RED)
	for r: Array in rows:
		y += 27.0
		for i in r.size():
			var says: String = r[0] if i == 0 else (["%.0f", "%.0f", "%.1f ms", "%.2f ms", "%.2f ms", "%.1f ms", "%.0f", "%.2f", "%.0f ms"][i - 1] % r[i])
			sheet.draw_string(font, Vector2(o.x + 24 + x[i] * k, y), says, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Brush.INK)
	sheet.draw_string(font, Vector2(o.x + 24, o.y + 384), "It is in the clipboard already: just paste it to Claude.   F4, Esc or Enter: back to the village", HORIZONTAL_ALIGNMENT_LEFT, wide - 48, 16, Brush.INK)
