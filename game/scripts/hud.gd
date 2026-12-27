extends CanvasLayer
## What the duel writes on the screen, in ink on paper: health, balance, gauge, his three skills and the gourd, the chain,
## what his armor does, and the calm look (Tab).

const S = preload("res://scripts/settings.gd")
const Brush = preload("res://scripts/brush.gd")
const Skills = preload("res://scripts/skills.gd")
const Sign = preload("res://scripts/skill_sign.gd")
const INK := Brush.INK
const PAPER := Brush.PAPER
const RED := Brush.RED
const GOLD := Brush.GOLD
const BLUE := Brush.BLUE
const SEASON := [Color("7f8f4a"), Color("a9973c"), Color("cf9a2c"), Color("cc6a24"), Color("b3271e")]     # Red Maple's leaves, first to fifth
const STYLE_SAYS := {"full_red": "Full Red", "leaves_fall": "Let them fall", "ring": "The bell rings", "blind": "He has lost sight of you", "tide": "Gone", "blood": "Paid in blood"}
const MOST_LEAVES := 5
const SLOT := 37.0                # how large a skill is drawn

var duel: Node
var root: Control                 # holds the sheets
var canvas: Control               # the sheet that is being drawn on
var sheets: Array = []            # [its Control, what it shows: Callable -> Array, how it is drawn: Callable, what it showed last]
var tint: ColorRect
var shown := {"player": 1.0, "rival": 1.0}
var call_text := ""
var call_color := INK
var call_time := 0.0
var numbers: Array = []
var font: Font
var skill_call := {}              # the skill he has just begun
var skill_time := 0.0
var skill_linked := false
var refused := ["", 0.0]          # which slot shakes, and how long still
var beat_pop := 0.0               # a beat was just reached
var note := ""                    # what his armor has just done
var note_time := 0.0
var leaf_pop := 0.0
var leaf_sheets: Array = []
var calm := 0.0                   # 0 = fighting, 1 = the calm look is open
var age := 0.0                    # seconds since the duel began: his style introduces itself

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
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_make_sheets()

# --- Sheets: the screen is drawn in pieces, and a piece is drawn again only when what it shows has changed ---

func _sheet(shows: Callable, draws: Callable) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var entry := [c, shows, draws, null]
	c.draw.connect(func():
		canvas = c
		Brush.begin(c)
		draws.call()
		Brush.end())
	root.add_child(c)
	sheets.append(entry)
	return c

## Shows whatever has changed. all: draw everything again
func refresh(all := false) -> void:
	for s: Array in sheets:
		var now: Array = s[1].call()
		if all or now != s[3]:
			s[3] = now
			s[0].visible = not now.is_empty()          # an empty list: there is nothing to draw
			s[0].queue_redraw()

## A length on the screen in half pixels: finer changes cannot be seen
func _fine(share: float, long: float) -> int:
	return roundi(share * long * 2.0)

func _make_sheets() -> void:
	var on := func() -> bool: return duel.phase != duel.Phase.INTRO
	_sheet(func(): return [root.size] if not on.call() else [], func(): _draw_intro(root.size))
	_sheet(func(): return [root.size] if on.call() else [], _draw_still)
	_sheet(_shows_health.bind("player"), _draw_health_left)
	_sheet(func(): return [root.size, _fine(duel.player.stagger / S.STAGGER_MAX, _wide() * 0.62)] if on.call() else [], func(): _fill_bar(Vector2(48, 82), _wide() * 0.62, 7, duel.player.stagger / S.STAGGER_MAX, GOLD, 0.0, false, 2))
	_sheet(_shows_health.bind("rival"), _draw_health_right)
	_sheet(func(): return [root.size, _fine(duel.rival.stagger / S.STAGGER_MAX, _wide() * 0.62)] if on.call() else [], func(): _fill_bar(Vector2(root.size.x - 48 - _wide() * 0.62, 82), _wide() * 0.62, 7, duel.rival.stagger / S.STAGGER_MAX, GOLD, 0.0, true, 5))
	_sheet(func(): return [root.size] if on.call() and duel.rival.blind > 0.0 else [], func(): _text(Vector2(root.size.x - 48 - _wide(), 116), "sees nothing", 17, BLUE, HORIZONTAL_ALIGNMENT_RIGHT, _wide(), 6))
	for i in MOST_LEAVES:
		leaf_sheets.append(_sheet(_shows_leaf.bind(i), func(): _draw_leaf(duel.player, i)))
		leaf_sheets[i].pivot_offset = Vector2(60 + i * 31.0, 118)
	_sheet(_shows_style, func(): _draw_style(duel.player))
	for i in S.SEGMENTS:
		_sheet(func():
			var fill := clampf(duel.player.gauge / S.SEGMENT - i, 0.0, 1.0)
			return [root.size, _fine(fill, 126.0), fill >= 1.0] if on.call() else [], func(): _draw_gauge(root.size, duel.player, i))
	_sheet(_shows_chain, func(): _draw_chain(root.size, duel.player))
	_sheet(_shows_chain_ring, func(): _draw_chain_ring(root.size, duel.player))
	for i in 3:
		_sheet(func():
			var shows := _shows_slot(i)
			return [root.size, Engine.get_process_frames()] if not shows.is_empty() and shows[3] and shows[2] else [], func(): _draw_glow(_slot_spot(root.size, i)))
		_sheet(_shows_slot.bind(i), func(): _draw_slot(root.size, duel.player, i))
	_sheet(func():
		return [root.size, duel.player.potions, _pad(), calm <= 0.0 and duel.phase == duel.Phase.FIGHT and age < 20.0] if on.call() else [], func(): _draw_gourd(root.size, duel.player))
	_sheet(func(): return [Engine.get_process_frames()] if on.call() and calm > 0.0 else [], func(): _draw_calm(root.size, duel.player))
	_sheet(func(): return [Engine.get_process_frames()] if on.call() and not numbers.is_empty() else [], _draw_numbers)
	_sheet(_shows_calls, func(): _draw_calls(root.size, duel.player))
	_sheet(func(): return [root.size, duel.player_won, int(duel.clock)] if duel.phase == duel.Phase.OVER and duel.over_time > 0.6 else [], func(): _draw_end(root.size))

func _wide() -> float:
	return root.size.x * 0.36

static func _pad() -> bool:
	return not Input.get_connected_joypads().is_empty()

func _shows_health(who: String) -> Array:
	if duel.phase == duel.Phase.INTRO:
		return []
	var f = duel.player if who == "player" else duel.rival
	var warm: float = f.warm if who == "player" else 0.0
	return [root.size, _fine(f.hp / f.max_hp, _wide()), _fine(shown[who], _wide()), _fine(warm / f.max_hp, _wide()), Engine.get_process_frames() if warm > 0.0 else 0]      # warm health glows, so it is drawn all the time

func _leaves_full(p) -> bool:
	return p.leaves == p.style.leaves.most

## A leaf that has come pops up for a moment; when all are there they breathe (the sheet itself grows and shrinks, so nothing is drawn again)
func _shows_leaf(i: int) -> Array:
	var p = duel.player
	if duel.phase == duel.Phase.INTRO or not p.style.has("leaves") or i >= int(p.style.leaves.most):
		return []
	var full := _leaves_full(p)
	leaf_sheets[i].scale = Vector2.ONE * (1.0 + 0.08 * sin(age * 6.0 + i) if full else 1.0)
	return [i < p.leaves, full, roundi(leaf_pop * 12.0) if i < p.leaves and (i == p.leaves - 1 or full) else 0]

func _shows_style() -> Array:
	var p = duel.player
	if duel.phase == duel.Phase.INTRO or not (p.edge_left > 0.0 or note_time > 0.0):
		return []
	return [int(p.style.leaves.most) if p.style.has("leaves") else 0, roundi(88.0 * p.edge_left / maxf(p.edge_whole, 0.01)), note if note_time > 0.0 else "", roundi(clampf(note_time * 3.0, 0.0, 1.0) * 24.0)]

func _shows_chain() -> Array:
	var p = duel.player
	if duel.phase == duel.Phase.INTRO or (p.beat == 0 and not p.busy_with_skill()):
		return []
	return [root.size, p.beat, p.beats, roundi(beat_pop * 12.0)]

func _shows_chain_ring() -> Array:
	var p = duel.player
	if duel.phase == duel.Phase.INTRO or p.beat == 0:
		return []
	return [root.size, p.beat, 88 if p.busy_with_skill() else roundi(88.0 * p.link_left / maxf(p.link_whole, 0.01))]

func _shows_slot(i: int) -> Array:
	if duel.phase == duel.Phase.INTRO or i >= Skills.chosen.size():
		return []
	var id: String = Skills.chosen[i]
	var o: Dictionary = duel.player.offer(id)
	var shakes: bool = refused[0] == id and refused[1] > 0.0
	return [root.size, id, o.can, o.linked, o.cost, o.health, duel.player.segments(), _pad(), Engine.get_process_frames() if shakes else 0]

func _shows_calls() -> Array:
	var p = duel.player
	if duel.phase in [duel.Phase.CALM, duel.Phase.INTRO]:
		return []
	var fights: bool = duel.phase == duel.Phase.FIGHT
	var intro: bool = age < 7.0 and fights
	var skill: bool = skill_time > 0.0 and fights
	var riposte: bool = p.riposte > 0.0 and fights and not intro
	if not (call_time > 0.0 or skill or intro or riposte):
		return []
	var moves: bool = (call_time > 0.0 and (call_time < 0.35 or call_time > 0.94)) or (skill and (skill_time < 0.35 or skill_time > 1.14)) or (intro and (age < 0.52 or age > 6.3))
	return [root.size, call_text if call_time > 0.0 else "", call_color, skill_call.get("name", "") if skill else "", skill_linked, p.style.name if intro else "", riposte, Engine.get_process_frames() if moves else 0]

# --- What the duel tells it ---

func callout(text: String, color: Color) -> void:
	call_text = text
	call_color = color
	call_time = 1.1

func number(at: Vector3, amount: float, big: bool) -> void:
	numbers.append({"at": at + Vector3(randf_range(-0.3, 0.3), 0.6, 0), "text": str(roundi(amount)), "life": 0.9, "big": big})

func shout(skill: Dictionary, linked: bool) -> void:
	skill_call = skill
	skill_linked = linked
	skill_time = 1.3

func chain_moves(_info: Dictionary) -> void:
	beat_pop = 1.0

func style_does(info: Dictionary) -> void:
	if info.what in ["leaf", "full_red"]:
		leaf_pop = 1.0
	var says: String = "+%d health won back" % roundi(info.health) if info.what == "grudge" else STYLE_SAYS.get(info.what, "")
	if says != "":
		note = says
		note_time = 1.4

func refuse(id: String) -> void:
	refused = [id, 0.45]

func begins() -> void:
	age = 0.0
	note_time = 0.0
	skill_time = 0.0

func _process(dt: float) -> void:
	if duel == null:
		return
	var looking: bool = duel.phase == duel.Phase.CALM
	calm = move_toward(calm, 1.0 if looking else 0.0, dt * 6.0)
	tint.material.set_shader_parameter("amount", calm)
	tint.visible = calm > 0.0
	if duel.phase == duel.Phase.FIGHT and visible:
		age += dt
	call_time = maxf(call_time - dt, 0.0)
	skill_time = maxf(skill_time - dt, 0.0)
	note_time = maxf(note_time - dt, 0.0)
	refused[1] = maxf(refused[1] - dt, 0.0)
	beat_pop = maxf(beat_pop - dt * 3.0, 0.0)
	leaf_pop = maxf(leaf_pop - dt * 2.5, 0.0)
	for n in numbers:
		n.life -= dt
		n.at.y += dt * 0.9
	numbers = numbers.filter(func(n): return n.life > 0.0)
	for who in ["player", "rival"]:
		var f = duel.player if who == "player" else duel.rival
		shown[who] = maxf(move_toward(shown[who], f.hp / f.max_hp, dt * 0.35), f.hp / f.max_hp)
	if visible:
		refresh()

# --- Drawing ---

func _text(at: Vector2, text: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, halo := 0) -> void:
	Brush.words(canvas, font, at, text, size, color, align, width, halo)

## A bar is one stroke of the brush on a pale one; ghost = what was just lost
func _empty_bar(at: Vector2, long: float, thick: float, from_right := false, seed_ := 0) -> void:
	var a := at + Vector2(long if from_right else 0.0, thick * 0.5)
	var b := at + Vector2(0.0 if from_right else long, thick * 0.5)
	var out := (b - a).normalized() * thick * 0.35
	Brush.stroke(canvas, a - out, b + out, thick + 9.0, Color(PAPER, 0.88), seed_, 0.02)
	Brush.stroke(canvas, a, b, thick, Color(INK, 0.17), seed_, 0.03)

func _fill_bar(at: Vector2, long: float, thick: float, value: float, color: Color, ghost := 0.0, from_right := false, seed_ := 0) -> void:
	var a := at + Vector2(long if from_right else 0.0, thick * 0.5)
	var b := at + Vector2(0.0 if from_right else long, thick * 0.5)
	if ghost > value + 0.002:
		Brush.stroke(canvas, a, b, thick, Color("cbb58f"), seed_, 0.03, ghost)
	if value > 0.004:
		Brush.stroke(canvas, a, b, thick, color, seed_, 0.03, value)

## What never changes in a duel: names and empty bars
func _draw_still() -> void:
	var size := root.size
	var w := _wide()
	_empty_bar(Vector2(48, 48), w, 20, false, 1)
	_empty_bar(Vector2(48, 82), w * 0.62, 7, false, 2)
	_empty_bar(Vector2(size.x - 48 - w, 48), w, 20, true, 3)
	_empty_bar(Vector2(size.x - 48 - w * 0.62, 82), w * 0.62, 7, true, 5)
	for i in S.SEGMENTS:
		_empty_bar(Vector2(size.x * 0.5 - 141.0 + i * 138.0, size.y - 46.0), 126.0, 15, false, 11 + i)
	_text(Vector2(48, 36), "FORGOTTEN SOLDIER", 18, INK, HORIZONTAL_ALIGNMENT_LEFT, -1, 6)
	_text(Vector2(size.x - 48 - w, 36), S.RIVAL_TITLE, 18, INK, HORIZONTAL_ALIGNMENT_RIGHT, w, 6)

func _draw_health_left() -> void:
	var p = duel.player
	var w := _wide()
	var warm: float = (p.hp + p.warm) / p.max_hp if p.warm > 0.0 else 0.0
	_fill_bar(Vector2(48, 48), w, 20, p.hp / p.max_hp, BLUE, shown.player, false, 1)
	if warm > 0.0:                     # Moon Bear: still warm, still to be won back
		var from: float = p.hp / p.max_hp
		var glow := 0.55 + 0.45 * sin(age * 9.0)
		Brush.stroke(canvas, Vector2(48 + w * from, 58), Vector2(48 + w * minf(warm, 1.0), 58), 15.0, Color(Color("c4452b"), 0.65 + 0.3 * glow), 4, 0.05, 1.0)

func _draw_health_right() -> void:
	var r = duel.rival
	_fill_bar(Vector2(root.size.x - 48 - _wide(), 48), _wide(), 20, r.hp / r.max_hp, RED, shown.rival, true, 3)

func _draw_numbers() -> void:
	var cam: Camera3D = duel.camera
	for n in numbers:
		if not cam.is_position_behind(n.at):
			var at := cam.unproject_position(n.at)
			_text(at - Vector2(40, 0), n.text, 40 if n.big else 27, Color("8a5a08") if n.big else RED, HORIZONTAL_ALIGNMENT_CENTER, 80, 8)

func _draw_calls(size: Vector2, p) -> void:
	if call_time > 0.0:
		var c := call_color
		c.a = clampf(call_time * 3.0, 0.0, 1.0)
		_text(Vector2(0, size.y * 0.25), call_text, int(38 + 14 * clampf(call_time - 0.95, 0.0, 0.15) / 0.15), c, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12 if c.a >= 1.0 else 0)
	if skill_time > 0.0 and duel.phase == duel.Phase.FIGHT:      # the name of the skill, brushed beside him
		var a := clampf(skill_time * 3.0, 0.0, 1.0)
		var color: Color = Color(Skills.WAYS[skill_call.way].color, a)
		var x := 78.0 - 26.0 * clampf((skill_time - 1.15) / 0.15, 0.0, 1.0)
		for i in skill_call.kanji.length():
			Brush.kanji(canvas, Vector2(x, size.y * 0.33 + i * 58.0), skill_call.kanji[i], 56, color, 12)
		Brush.flush(canvas)
		canvas.draw_string_outline(Brush.WORDS, Vector2(x + 44, size.y * 0.33 + 14), skill_call.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 10, Color(PAPER, a))
		Brush.flush(canvas)
		canvas.draw_string(Brush.WORDS, Vector2(x + 44, size.y * 0.33 + 14), skill_call.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(INK, a))
		if skill_linked:
			_text(Vector2(x + 46, size.y * 0.33 + 38), "linked", 17, Color(Color("8a5a08"), a), HORIZONTAL_ALIGNMENT_LEFT, -1, 6)
	var style: Dictionary = p.style
	if age < 7.0 and duel.phase == duel.Phase.FIGHT:             # how he fights today
		var a := clampf(minf(age * 2.0, (7.0 - age) * 1.5), 0.0, 1.0)
		Brush.flush(canvas)
		canvas.draw_string_outline(Brush.WORDS, Vector2(0, size.y - 168), style.name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, 10, Color(PAPER, a))
		Brush.flush(canvas)
		canvas.draw_string(Brush.WORDS, Vector2(0, size.y - 168), style.name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, Color(RED, a))
		_text(Vector2(0, size.y - 142), style.hint, 18, Color(INK, a), HORIZONTAL_ALIGNMENT_CENTER, size.x, 7)
	elif p.riposte > 0.0 and duel.phase == duel.Phase.FIGHT:
		_text(Vector2(0, size.y - 142), "Riposte: strike now", 20, Color("8a5a08"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 8)

func _draw_leaf(p, i: int) -> void:
	var c := Vector2(60 + i * 31.0, 118)
	if i < p.leaves:
		var full := _leaves_full(p)
		var pop := leaf_pop if i == p.leaves - 1 or full else 0.0
		Brush.leaf(canvas, c, 15.0 + 5.0 * pop, SEASON[4] if full else SEASON[i], 0.25 * sin(i * 2.3))
	else:
		Brush.leaf(canvas, c, 12.5, Color(PAPER, 0.55), 0.25 * sin(i * 2.3), 1.0)

## Under his health: what the style of his armor is doing right now
func _draw_style(p) -> void:
	var at := Vector2(60, 118)
	if p.style.has("leaves"):
		at.x += p.style.leaves.most * 31.0 + 6.0
	if p.edge_left > 0.0:
		Brush.dot(canvas, at, 15.0, Color(PAPER, 0.9))
		Brush.ring(canvas, at, 14.0, 5.0, BLUE, p.edge_left / p.edge_whole, 2)
		_text(at + Vector2(24, 6), "Moonlit Edge", 16, BLUE, HORIZONTAL_ALIGNMENT_LEFT, -1, 6)
		at.x += 140.0
	if note_time > 0.0:
		_text(at + Vector2(-12 if at.x < 61.0 else 0, 7), note, 19, Color(RED, clampf(note_time * 3.0, 0.0, 1.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 7)

## Three strokes: hits, parries and clean dodges fill them
func _draw_gauge(size: Vector2, p, i: int) -> void:
	var o := Vector2(size.x * 0.5 - 141.0, size.y - 46.0)
	var fill := clampf(p.gauge / S.SEGMENT - i, 0.0, 1.0)
	_fill_bar(o + Vector2(i * 138.0, 0), 126.0, 15, fill, GOLD if fill >= 1.0 else Color("9a8353"), 0.0, false, 11 + i)

## Open, Break, Close: the beats he has reached are inked. The ring around the last one is the time he has to go on
func _draw_chain(size: Vector2, p) -> void:
	if p.beat == 0 and not p.busy_with_skill():
		return
	var o := Vector2(size.x * 0.5 - 2.0, size.y - 108.0)
	for b in [1, 2, 3]:
		var c := o + Vector2((b - 1) * 62.0, 0)
		var on: bool = b <= p.beat and (b == p.beat or p.beats >= p.beat or b == 1)
		var last: bool = b == p.beat
		Brush.dot(canvas, c, 21.0, Color(PAPER, 0.92 if on else 0.6))
		Brush.kanji(canvas, c, Skills.BEATS[b].kanji, int(27 + (10.0 * beat_pop if last else 0.0)), RED if last else Color(INK, 0.85 if on else 0.28))
		_text(c + Vector2(-31, 37), Skills.BEATS[b].name, 13, RED if last else Color(INK, 1.0 if on else 0.6), HORIZONTAL_ALIGNMENT_CENTER, 62, 5)

func _draw_chain_ring(size: Vector2, p) -> void:
	Brush.ring(canvas, Vector2(size.x * 0.5 - 2.0 + (p.beat - 1) * 62.0, size.y - 108.0), 22.0, 5.0, RED, 1.0 if p.busy_with_skill() else p.link_left / maxf(p.link_whole, 0.01), p.beat)

## The gold light behind a skill that would follow well now. It shimmers, so it is drawn in every picture: two plain circles
func _draw_glow(at: Vector2) -> void:
	var glow := 0.8 + 0.2 * sin(age * 8.0)
	canvas.draw_circle(at, SLOT + 9.0, Color(GOLD, 0.45 * glow))
	canvas.draw_circle(at, SLOT, Color(PAPER.lerp(Color("ffe9b0"), glow), 0.95))

## Where a slot is now: it shakes when he cannot pay
func _slot_spot(size: Vector2, i: int) -> Vector2:
	var c := _slot_at(size, i)
	if refused[0] == Skills.chosen[i] and refused[1] > 0.0:
		c.x += sin(refused[1] * 70.0) * 5.0
	return c

func _slot_at(size: Vector2, i: int) -> Vector2:
	return Vector2(92.0 + i * 112.0, size.y - 90.0)

func _draw_slot(size: Vector2, p, i: int) -> void:
	var pad := _pad()
	var id: String = Skills.chosen[i]
	var o: Dictionary = p.offer(id)
	var c := _slot_spot(size, i)
	var how := {"can": o.can, "lit": o.linked and o.can, "cost": o.cost, "have": p.segments()}
	if refused[0] == id and refused[1] > 0.0:
		how.ring = RED
	Sign.draw(canvas, c, id, SLOT, how)
	_text(c + Vector2(-60, SLOT + 29), Skills.ALL[id].name, 14, Color(INK, 1.0 if o.can else 0.7), HORIZONTAL_ALIGNMENT_CENTER, 120, 6)
	if o.health > 0.0 and o.can:
		_text(c + Vector2(-50, -SLOT - 8), "-%d health" % roundi(o.health), 15, RED, HORIZONTAL_ALIGNMENT_CENTER, 100, 6)
	_key(c + Vector2(-SLOT + 2, -SLOT + 6), ["1", "2", "3"][i] if not pad else ["X", "Y", "A"][i])

func _draw_gourd(size: Vector2, p) -> void:
	var pad := _pad()
	var g := _slot_at(size, 3) - Vector2(12, -10)
	Brush.dot(canvas, g, 25.0, Color(PAPER, 0.92))
	Brush.ring(canvas, g, 25.0, 4.0, INK if p.potions > 0 else Color(INK, 0.3), 1.0, 8)
	var tone := Color("a5702c") if p.potions > 0 else Color("b9b4aa")
	Brush.dot(canvas, g + Vector2(0, 6), 9.5, tone)
	Brush.dot(canvas, g + Vector2(0, -6), 6.5, tone)
	Brush.line(canvas, g + Vector2(0, -12), g + Vector2(0, -16), INK, 4.0)
	_text(g + Vector2(12, 24), "x%d" % p.potions, 16, INK, HORIZONTAL_ALIGNMENT_LEFT, -1, 6)
	_key(g + Vector2(-22, -20), "4" if not pad else "B")
	_text(g + Vector2(-40, SLOT + 19), "Drink", 14, Color(INK, 1.0 if p.potions > 0 else 0.7), HORIZONTAL_ALIGNMENT_CENTER, 80, 6)
	if calm <= 0.0 and duel.phase == duel.Phase.FIGHT and age < 20.0:
		_text(Vector2(54, size.y - 152), "Tab: a calm look" if not pad else "Hold RB for skills, tap it for a calm look", 14, INK, HORIZONTAL_ALIGNMENT_LEFT, -1, 5)

func _key(at: Vector2, name_: String) -> void:
	Brush.dot(canvas, at, 11.0, INK)
	_text(at + Vector2(-11, 6), name_, 16, PAPER, HORIZONTAL_ALIGNMENT_CENTER, 22)

## The calm look: each skill with its name, what it costs right now, what it does, and what a link would add
func _draw_calm(size: Vector2, p) -> void:
	var a := calm
	const WIDE := 384.0
	var rows := []                        # [skill, offer, height of its hint, height of the row]
	var high := 74.0
	for id: String in Skills.chosen:
		var it: Dictionary = Skills.ALL[id]
		var offer: Dictionary = p.offer(id)
		var hint := font.get_multiline_string_size(it.hint, HORIZONTAL_ALIGNMENT_LEFT, WIDE - 64.0, 15).y
		var link := font.get_multiline_string_size("Linked: " + it.linked.say, HORIZONTAL_ALIGNMENT_LEFT, WIDE - 64.0, 15).y if offer.linked else 0.0
		rows.append([it, offer, hint, 40.0 + hint + link])
		high += rows[-1][3]
	var o := Vector2(36.0 - 30.0 * (1.0 - a), size.y - 166.0 - high)
	Brush.paper(canvas, Rect2(o, Vector2(WIDE, high)), a, 5)
	_text(o + Vector2(18, 27), "Time crawls", 16, Color(INK, a))
	Brush.stroke(canvas, o + Vector2(124, 22), o + Vector2(WIDE - 20, 22), 8.0, Color(INK, 0.15 * a), 6, 0.05)
	Brush.stroke(canvas, o + Vector2(124, 22), o + Vector2(WIDE - 20, 22), 8.0, Color(BLUE, a), 6, 0.08, duel.calm_breath / S.CALM_BREATH)
	var y := 38.0
	for i in rows.size():
		var it: Dictionary = rows[i][0]
		var offer: Dictionary = rows[i][1]
		Brush.stroke(canvas, o + Vector2(16, y), o + Vector2(WIDE - 16, y), 2.5, Color(INK, 0.4 * a), i, 0.3)
		_text(o + Vector2(18, y + 27), "%d" % (i + 1), 22, Color(RED, a))
		Brush.flush(canvas)
		canvas.draw_string(Brush.WORDS, o + Vector2(42, y + 27), it.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color(INK, a * (1.0 if offer.can else 0.55)))
		var cost: String = "%d health" % roundi(offer.health) if offer.health > 0.0 else ("free" if offer.cost == 0 else "costs %d" % offer.cost)
		_text(o + Vector2(WIDE - 188, y + 26), "%s, %s" % [Skills.BEATS[it.beat].name, cost if offer.can else cost + ", too much"], 14, Color(Color("8a5a08") if offer.linked and offer.can else (BLUE if offer.can else RED), a), HORIZONTAL_ALIGNMENT_RIGHT, 170)
		Brush.flush(canvas)
		canvas.draw_multiline_string(font, o + Vector2(42, y + 47), it.hint, HORIZONTAL_ALIGNMENT_LEFT, WIDE - 64.0, 15, 3, Color(INK, a))
		if offer.linked:
			Brush.flush(canvas)
			canvas.draw_multiline_string(font, o + Vector2(42, y + 47 + rows[i][2]), "Linked: " + it.linked.say, HORIZONTAL_ALIGNMENT_LEFT, WIDE - 64.0, 15, 3, Color(Color("8a5a08"), a))
		y += rows[i][3]
	Brush.stroke(canvas, o + Vector2(16, y), o + Vector2(WIDE - 16, y), 2.5, Color(INK, 0.4 * a), 9, 0.3)
	_text(o + Vector2(18, y + 25), "4", 18, Color(RED, a))
	_text(o + Vector2(42, y + 25), "Drink: %d health, %d left.   He is %.1f m away" % [roundi(S.POTION_HEAL), p.potions, p.distance()], 15, Color(INK, a))

func _draw_intro(size: Vector2) -> void:
	var box := Rect2(size * 0.5 - Vector2(330, 250), Vector2(660, 500))
	Brush.paper(canvas, box, 1.0, 3, 3.5)
	var x := box.position.x + 50
	var y := box.position.y + 62
	_text(Vector2(box.position.x, y), "LAST FALL", 38, INK, HORIZONTAL_ALIGNMENT_CENTER, 660)
	y += 50
	for row in [["W A S D", "Move around your opponent"], ["Left click", "Light attack, up to 3 in a row"],
			["Right click", "Hold to guard. Tap just before a hit to parry"], ["Space", "Dodge"],
			["1 2 3, 4", "Your three skills, and the gourd"], ["Tab", "A calm look: time crawls while you read your skills"]]:
		_text(Vector2(x, y), row[0], 19, RED)
		_text(Vector2(x + 140, y), row[1], 19, INK)
		y += 34
	y += 12
	Brush.dot(canvas, Vector2(x + 10, y - 6), 9, Color("ffc02e"))
	Brush.hoop(canvas, Vector2(x + 10, y - 6), 9, INK, 2.0, 24)
	_text(Vector2(x + 32, y), "Gold flash: parry it for gauge and a riposte", 19, INK)
	y += 34
	Brush.dot(canvas, Vector2(x + 10, y - 6), 9, Color("ff2a1a"))
	Brush.hoop(canvas, Vector2(x + 10, y - 6), 9, INK, 2.0, 24)
	_text(Vector2(x + 32, y), "Red flash: cannot be guarded, so dodge", 19, INK)
	_text(Vector2(box.position.x, box.end.y - 34), "Press Enter to begin", 24, RED, HORIZONTAL_ALIGNMENT_CENTER, 660)

func _draw_end(size: Vector2) -> void:
	var box := Rect2(size * 0.5 - Vector2(260, 125), Vector2(520, 250))
	Brush.paper(canvas, box, 1.0, 3, 3.5)
	var title := "VICTORY" if duel.player_won else "DEFEATED"
	_text(box.position + Vector2(0, 76), title, 50, BLUE if duel.player_won else RED, HORIZONTAL_ALIGNMENT_CENTER, 520)
	var line := "%d:%02d   |   %d parries   |   %d staggers" % [int(duel.clock) / 60, int(duel.clock) % 60, duel.player.stats.parries, duel.player.stats.staggers]
	_text(box.position + Vector2(0, 128), line, 20, INK, HORIZONTAL_ALIGNMENT_CENTER, 520)
	_text(box.position + Vector2(0, 200), "Press R to duel again", 24, RED, HORIZONTAL_ALIGNMENT_CENTER, 520)
