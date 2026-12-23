extends CanvasLayer
## Health, gauge, stagger, the command menu and the start and end screens.

const S = preload("res://scripts/settings.gd")
const INK := Color("221d1a")
const PAPER := Color("f3ead5")
const RED := Color("a8322b")
const GOLD := Color("d99a22")
const BLUE := Color("37536b")

var duel: Node
var canvas: Control
var tint: ColorRect
var buttons: Array = []
var menu: Control
var shown := {"player": 1.0, "rival": 1.0}
var call_text := ""
var call_color := INK
var call_time := 0.0
var numbers: Array = []
var font: Font

func setup(d: Node) -> void:
	duel = d
	font = ThemeDB.fallback_font
	tint = ColorRect.new()
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/planning.gdshader")
	tint.material = mat
	add_child(tint)
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_hud)
	add_child(canvas)
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(menu)
	for i in S.COMMANDS.size():
		var id: String = S.COMMANDS[i]
		var b := _button(Vector2(48, 250 + i * 74), Vector2(400, 64))
		b.pressed.connect(func(): duel.add_command(id))
		buttons.append(b)
	var undo := _button(Vector2(48, 478), Vector2(192, 46))
	undo.text = "Undo  [Q]"
	undo.pressed.connect(func(): duel.undo_command())
	var go := _button(Vector2(256, 478), Vector2(192, 46))
	go.text = "Release  [Tab]"
	go.pressed.connect(func(): duel.release_plan())

func _button(at: Vector2, size: Vector2) -> Button:
	var b := Button.new()
	b.position = at
	b.size = size
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 19)
	for look in [["normal", PAPER], ["hover", Color("ffe2a0")], ["pressed", GOLD], ["disabled", Color("b9b4aa")]]:
		var box := StyleBoxFlat.new()
		box.bg_color = look[1]
		box.border_color = INK
		box.set_border_width_all(3)
		box.set_content_margin_all(12)
		b.add_theme_stylebox_override(look[0], box)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, INK)
	b.add_theme_color_override("font_disabled_color", Color("5d574f"))
	menu.add_child(b)
	return b

func callout(text: String, color: Color) -> void:
	call_text = text
	call_color = color
	call_time = 1.1

func number(at: Vector3, amount: float, big: bool) -> void:
	numbers.append({"at": at + Vector3(randf_range(-0.3, 0.3), 0.6, 0), "text": str(roundi(amount)), "life": 0.9, "big": big})

func _process(dt: float) -> void:
	if duel == null:
		return
	var planning: bool = duel.phase == duel.Phase.PLANNING
	var amount: float = tint.material.get_shader_parameter("amount") if tint.material.get_shader_parameter("amount") != null else 0.0
	amount = move_toward(amount, 1.0 if planning else 0.0, dt * 6.0)
	tint.material.set_shader_parameter("amount", amount)
	tint.visible = amount > 0.0
	menu.visible = planning
	if planning:
		for i in buttons.size():
			var id: String = S.COMMANDS[i]
			var m: Dictionary = S.MOVES[id]
			var extra: String = "x%d" % (duel.player.potions - duel.plan.count("potion")) if id == "potion" else "%d damage" % int(m.damage)
			buttons[i].text = "%d   %s   (%s)\n     %s" % [i + 1, m.name, extra, m.hint]
			buttons[i].add_theme_font_size_override("font_size", 16)
			buttons[i].disabled = not duel.can_add(id)
	call_time = maxf(call_time - dt, 0.0)
	for n in numbers:
		n.life -= dt
		n.at.y += dt * 0.9
	numbers = numbers.filter(func(n): return n.life > 0.0)
	for who in ["player", "rival"]:
		var f = duel.player if who == "player" else duel.rival
		shown[who] = maxf(move_toward(shown[who], f.hp / f.max_hp, dt * 0.35), f.hp / f.max_hp)
	canvas.queue_redraw()

# --- Drawing ---

func _text(at: Vector2, text: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, halo := 0) -> void:
	if halo > 0:
		canvas.draw_string_outline(font, at, text, align, width, size, halo, PAPER)
	canvas.draw_string(font, at, text, align, width, size, color)

func _bar(rect: Rect2, value: float, color: Color, ghost := 0.0, from_right := false) -> void:
	canvas.draw_rect(rect.grow(3), INK)
	canvas.draw_rect(rect, Color("b8ab91"))
	for pair in [[ghost, PAPER], [value, color]]:
		var w: float = rect.size.x * clampf(pair[0], 0.0, 1.0)
		var x := rect.end.x - w if from_right else rect.position.x
		canvas.draw_rect(Rect2(x, rect.position.y, w, rect.size.y), pair[1])

func _draw_hud() -> void:
	var size := canvas.size
	if duel.phase == duel.Phase.INTRO:
		_draw_intro(size)
		return
	var p = duel.player
	var r = duel.rival
	var w := size.x * 0.36
	_text(Vector2(48, 38), "FORGOTTEN SOLDIER", 18, INK, HORIZONTAL_ALIGNMENT_LEFT, -1, 6)
	_bar(Rect2(48, 48, w, 22), p.hp / p.max_hp, BLUE, shown.player)
	_bar(Rect2(48, 80, w * 0.7, 8), p.stagger / S.STAGGER_MAX, GOLD)
	var rx := size.x - 48 - w
	_text(Vector2(rx, 38), S.RIVAL_TITLE, 18, INK, HORIZONTAL_ALIGNMENT_RIGHT, w, 6)
	_bar(Rect2(rx, 48, w, 22), r.hp / r.max_hp, RED, shown.rival, true)
	_bar(Rect2(rx + w * 0.3, 80, w * 0.7, 8), r.stagger / S.STAGGER_MAX, GOLD, 0.0, true)
	_text(Vector2(48, 108), "Stagger", 14, INK, HORIZONTAL_ALIGNMENT_LEFT, -1, 5)
	_text(Vector2(rx, 108), "Stagger", 14, INK, HORIZONTAL_ALIGNMENT_RIGHT, w, 5)

	# Gauge
	var gx := size.x * 0.5 - 210
	var gy := size.y - 58
	for i in S.SEGMENTS:
		var fill: float = clampf(p.gauge / S.SEGMENT - i, 0.0, 1.0)
		var planned: bool = duel.phase == duel.Phase.PLANNING and i >= p.segments() - duel.plan.size() and i < p.segments()
		_bar(Rect2(gx + i * 142, gy, 136, 20), fill, PAPER if planned else (GOLD if fill >= 1.0 else Color("8f7a4c")))
	var tip := "Tab: freeze time and queue moves" if p.segments() > 0 else "Hit, parry and dodge to fill the gauge"
	if duel.phase == duel.Phase.FIGHT:
		_text(Vector2(gx, gy + 42), tip, 15, INK, HORIZONTAL_ALIGNMENT_CENTER, 420, 5)
		var upcoming: Array = p.queue
		if p.running_queue:
			var names: Array = [S.MOVES[p.move_id].name] + upcoming.map(func(id): return S.MOVES[id].name)
			_text(Vector2(gx - 100, gy - 18), "  >  ".join(names), 20, INK, HORIZONTAL_ALIGNMENT_CENTER, 620, 8)
		elif p.riposte > 0.0:
			_text(Vector2(gx, gy - 18), "Riposte ready: strike now", 20, Color("8a5a08"), HORIZONTAL_ALIGNMENT_CENTER, 420, 8)
	if duel.phase == duel.Phase.PLANNING:
		_draw_plan()

	var cam: Camera3D = duel.camera
	for n in numbers:
		if not cam.is_position_behind(n.at):
			var at := cam.unproject_position(n.at)
			_text(at - Vector2(40, 0), n.text, 40 if n.big else 27, Color("8a5a08") if n.big else RED, HORIZONTAL_ALIGNMENT_CENTER, 80, 8)
	if call_time > 0.0 and duel.phase != duel.Phase.PLANNING:
		var c := call_color
		c.a = clampf(call_time * 3.0, 0.0, 1.0)
		_text(Vector2(0, size.y * 0.25), call_text, int(40 + 14 * clampf(call_time - 0.95, 0.0, 0.15) / 0.15), c, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12 if c.a >= 1.0 else 0)
	if duel.phase == duel.Phase.OVER and duel.over_time > 0.6:
		_draw_end(size)

func _draw_plan() -> void:
	canvas.draw_rect(Rect2(32, 140, 432, 402), Color(PAPER, 0.94))
	canvas.draw_rect(Rect2(32, 140, 432, 402), INK, false, 3)
	_text(Vector2(48, 172), "Time is stopped. Queue your moves.", 19, INK)
	for i in S.QUEUE_SIZE:
		var slot := Rect2(48 + i * 134, 186, 128, 40)
		var usable: bool = i < duel.player.segments()
		canvas.draw_rect(slot, GOLD if i < duel.plan.size() else (Color("fffaf0") if usable else Color("b9b4aa")))
		canvas.draw_rect(slot, INK, false, 2)
		var label: String = S.MOVES[duel.plan[i]].name if i < duel.plan.size() else ("empty" if usable else "no gauge")
		_text(slot.position + Vector2(0, 26), label, 16, INK, HORIZONTAL_ALIGNMENT_CENTER, 128)
	var gap: float = duel.player.distance()
	var note := "Ganzo is %.1f m away: in reach of Heavy Cut." % gap
	if gap > S.MOVES.heavy_cut.reach + S.MOVES.heavy_cut.lunge:
		note = "Ganzo is %.1f m away: open with Dash Strike." % gap
	_text(Vector2(48, 244), note, 15, INK)

func _draw_intro(size: Vector2) -> void:
	var box := Rect2(size * 0.5 - Vector2(330, 250), Vector2(660, 500))
	canvas.draw_rect(box, Color(PAPER, 0.95))
	canvas.draw_rect(box, INK, false, 4)
	var x := box.position.x + 50
	var y := box.position.y + 62
	_text(Vector2(box.position.x, y), "LAST FALL", 38, INK, HORIZONTAL_ALIGNMENT_CENTER, 660)
	y += 50
	for row in [["W A S D", "Move around your opponent"], ["Left click", "Light attack, up to 3 in a row"],
			["Right click", "Hold to guard. Tap just before a hit to parry"], ["Space", "Dodge"],
			["Tab", "Freeze time and queue moves (needs gauge)"]]:
		_text(Vector2(x, y), row[0], 19, RED)
		_text(Vector2(x + 140, y), row[1], 19, INK)
		y += 34
	y += 12
	canvas.draw_circle(Vector2(x + 10, y - 6), 9, Color("ffc02e"))
	canvas.draw_arc(Vector2(x + 10, y - 6), 9, 0, TAU, 24, INK, 2.0, true)
	_text(Vector2(x + 32, y), "Gold flash: parry it for gauge and a riposte", 19, INK)
	y += 34
	canvas.draw_circle(Vector2(x + 10, y - 6), 9, Color("ff2a1a"))
	canvas.draw_arc(Vector2(x + 10, y - 6), 9, 0, TAU, 24, INK, 2.0, true)
	_text(Vector2(x + 32, y), "Red flash: cannot be guarded, so dodge", 19, INK)
	_text(Vector2(box.position.x, box.end.y - 34), "Press Enter to begin", 24, RED, HORIZONTAL_ALIGNMENT_CENTER, 660)

func _draw_end(size: Vector2) -> void:
	var box := Rect2(size * 0.5 - Vector2(260, 125), Vector2(520, 250))
	canvas.draw_rect(box, Color(PAPER, 0.95))
	canvas.draw_rect(box, INK, false, 4)
	var title := "VICTORY" if duel.player_won else "DEFEATED"
	_text(box.position + Vector2(0, 76), title, 50, BLUE if duel.player_won else RED, HORIZONTAL_ALIGNMENT_CENTER, 520)
	var line := "%d:%02d   |   %d parries   |   %d staggers" % [int(duel.clock) / 60, int(duel.clock) % 60, duel.player.stats.parries, duel.player.stats.staggers]
	_text(box.position + Vector2(0, 128), line, 20, INK, HORIZONTAL_ALIGNMENT_CENTER, 520)
	_text(box.position + Vector2(0, 200), "Press R to duel again", 24, RED, HORIZONTAL_ALIGNMENT_CENTER, 520)
