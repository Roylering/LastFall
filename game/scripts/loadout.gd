extends CanvasLayer
## THE TREE: which three skills he takes into the duel. T opens it on the road and before the duel (pad: D-pad down).
## Three ways grow from one trunk, each with a root, two branches and a crown. All of it comes from skills.gd.
## Mouse: point and click. Keys: W A S D to move, Space to take or put back, 1 2 3 for a slot, Enter or T to finish, Esc to leave it as it was.

const Brush = preload("res://scripts/brush.gd")
const Skills = preload("res://scripts/skills.gd")
const Sign = preload("res://scripts/skill_sign.gd")
const INK := Brush.INK
const PAPER := Brush.PAPER
const RED := Brush.RED
const R := 36.0
const COLUMN := [150.0, 415.0, 680.0]                      # where the three ways stand
const SPOT := [Vector2(0, 478), Vector2(-68, 350), Vector2(68, 350), Vector2(0, 218)]      # root, two branches, crown
const PANEL := Rect2(862, 60, 386, 512)

var journey: Node3D
var canvas: Control
var font: Font
var open := false
var closed := -9
var shown := 0.0
var picked: Array = []           # his choice while the tree is open
var at := "first_leaf"           # the skill he is looking at
var says := ""                   # why this choice does not work
var shake := 0.0
var pop := {}                    # skill -> just taken
var stick := Vector2.ZERO

func setup(j: Node3D) -> void:
	journey = j
	layer = 7
	font = ThemeDB.fallback_font
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	visible = false

func show_it(on: bool) -> void:
	if on == open:
		return
	open = on
	visible = on
	shown = 0.0
	if on:
		picked = Skills.chosen.duplicate()
		says = ""
		at = picked[0] if not picked.is_empty() else "first_leaf"
	else:
		closed = Engine.get_process_frames()
	_sound("open" if on else "close")
	if journey:
		journey.wish = Vector2.ZERO
		journey.hold_mouse()

func _sound(id: String) -> void:
	if journey:
		journey.duel.sounds.play(id)

## Take it, or put it back. slot: 0 to 2, or -1 for the first free one
func take(id: String, slot := -1) -> void:
	says = ""
	var had := picked.find(id)
	if had >= 0 and (slot < 0 or slot == had):
		picked.remove_at(had)
		_sound("back")
		return
	if had >= 0:
		if slot < picked.size():              # change places
			picked[had] = picked[slot]
			picked[slot] = id
		return
	pop[id] = 1.0
	_sound("brush")
	if slot >= 0 and slot < picked.size():
		picked[slot] = id
	elif picked.size() < Skills.SLOTS:
		picked.append(id)
	else:
		pop.erase(id)
		says = "Three at most. Put one back, or press 1, 2 or 3 to replace it."
		shake = 0.4

## Finish. A choice that does not work is not taken, and he is told why
func finish() -> bool:
	says = Skills.problem(picked)
	if says != "" or not Skills.choose(picked):
		shake = 0.4
		_sound("back")
		return false
	show_it(false)
	return true

func _unhandled_input(e: InputEvent) -> void:
	if not open or get_tree().paused:
		return
	if e is InputEventMouseMotion:
		var under := _under(e.position)
		if under != "":
			at = under
	elif e is InputEventMouseButton:
		if e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var under := _under(e.position)
			if under != "":
				at = under
				take(under)
			else:
				for i in picked.size():
					if e.position.distance_to(_slot(i)) < R:
						take(picked[i])
						break
				if _ready_button().has_point(e.position):
					finish()
	elif e.is_action_pressed("menu"):
		show_it(false)
	elif e.is_action_pressed("tree") or e.is_action_pressed("start"):
		finish()
	elif e.is_action_pressed("dodge") or e.is_action_pressed("attack") or e.is_action_pressed("pad_skill_3"):
		take(at)
	elif e.is_action_pressed("skill_1"):
		take(at, 0)
	elif e.is_action_pressed("skill_2"):
		take(at, 1)
	elif e.is_action_pressed("skill_3"):
		take(at, 2)
	else:
		for k: Array in [["move_left", Vector2.LEFT], ["move_right", Vector2.RIGHT], ["move_forward", Vector2.UP], ["move_back", Vector2.DOWN]]:
			if e.is_action_pressed(k[0]) and not (e is InputEventJoypadMotion and stick == k[1]):
				stick = k[1] if e is InputEventJoypadMotion else Vector2.ZERO
				_go(k[1])
	get_viewport().set_input_as_handled()

## To the nearest skill in that direction
func _go(way: Vector2) -> void:
	var best := ""
	var least := 1e9
	for id: String in Skills.ALL:
		var d := _where(id) - _where(at)
		var along := d.dot(way)
		if along > 20.0:
			var far := along + 2.2 * absf(d.dot(way.orthogonal()))
			if far < least:
				least = far
				best = id
	if best != "":
		at = best
		_sound("select")

func _process(dt: float) -> void:
	if not open:
		return
	shown = move_toward(shown, 1.0, dt * 5.0)
	shake = maxf(shake - dt, 0.0)
	if Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() < 0.3:
		stick = Vector2.ZERO
	for id in pop:
		pop[id] = maxf(pop[id] - dt * 3.0, 0.0)
	canvas.queue_redraw()

# --- Where things are ---

func _off() -> Vector2:                  # on a larger window everything stands in the middle
	return Vector2(maxf((canvas.size.x - 1280.0) * 0.5, 0.0), maxf((canvas.size.y - 720.0) * 0.5, 0.0))

func _where(id: String) -> Vector2:
	var way: String = Skills.ALL[id].way
	return _off() + Vector2(COLUMN[Skills.WAY_ORDER.find(way)], 0) + SPOT[Skills.WAYS[way].skills.find(id)]

func _slot(i: int) -> Vector2:
	return _off() + Vector2(415.0 + (i - 1) * 150.0, 634.0)

func _ready_button() -> Rect2:
	return Rect2(_off() + Vector2(970, 622), Vector2(170, 48))

func _under(p: Vector2) -> String:
	for id: String in Skills.ALL:
		if p.distance_to(_where(id)) < R + 8.0:
			return id
	return ""

# --- Drawing ---

func _say(where: Vector2, text: String, size: int, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	canvas.draw_string(font, where, text, align, width, size, color)

func _brushed(where: Vector2, text: String, size: int, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	canvas.draw_string(Brush.WORDS, where, text, align, width, size, color)

func _draw_all() -> void:
	var a := shown
	var o := _off()
	var ink := Color(INK, a)
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), Color(PAPER, a))
	_brushed(o + Vector2(44, 58), "What he takes with him", 34, ink)
	_say(o + Vector2(46, 84), "Three skills, from any way. The top one needs another skill of the same colour.", 16, Color(INK, 0.8 * a))
	# How they follow one another
	var x := o.x + 872.0
	for b: int in [1, 2, 3]:
		Brush.kanji(canvas, Vector2(x + 14, o.y + 28), Skills.BEATS[b].kanji, 28, Color(RED, a))
		_say(Vector2(x + 34, o.y + 36), Skills.BEATS[b].name, 17, ink)
		x += 96.0
		if b < 3:
			Brush.stroke(canvas, Vector2(x - 2, o.y + 30), Vector2(x + 24, o.y + 30), 4.0, Color(INK, 0.6 * a), b, 0.5)
			x += 34.0
	_draw_wood(o, a)
	for way: String in Skills.WAY_ORDER:
		var w: Dictionary = Skills.WAYS[way]
		var c := o + Vector2(COLUMN[Skills.WAY_ORDER.find(way)], 0)
		_brushed(c + Vector2(-130, 142), w.name, 22, Color(w.color, a), 260, HORIZONTAL_ALIGNMENT_CENTER)
		for id: String in w.skills:
			_draw_skill(id, a)
	_draw_slots(a)
	_draw_panel(o, a)

## The tree itself: one trunk, three limbs, twigs to the skills
func _draw_wood(o: Vector2, a: float) -> void:
	var foot := o + Vector2(415, 578)
	for i in 3:
		var at_ := o + Vector2(COLUMN[i], 0)
		var root: Vector2 = at_ + SPOT[0]
		var alive: bool = picked.any(func(id): return Skills.ALL[id].way == Skills.WAY_ORDER[i])
		var c := Color(INK.lerp(PAPER, 0.18 if alive else 0.58), a)
		Brush.limb(canvas, foot, root + Vector2(0, 20 if i != 1 else 0), 15.0 if i == 1 else 13.0, [34.0, 0.0, -34.0][i], c, 1 + i)
		Brush.limb(canvas, root, at_ + SPOT[1], 9.0, 12.0, c, 4 + i)
		Brush.limb(canvas, root, at_ + SPOT[2], 8.0, -12.0, c, 7 + i)
		Brush.limb(canvas, root + Vector2(0, -20), at_ + SPOT[3], 6.5, 7.0 if i % 2 else -7.0, c, 10 + i)

func _draw_skill(id: String, a: float) -> void:
	var c := _where(id)
	var it: Dictionary = Skills.ALL[id]
	var slot := picked.find(id)
	var follows: bool = at != id and it.beat > Skills.ALL[at].beat                # it would link after the one he looks at
	canvas.draw_circle(c, R + 5.0, Color(PAPER, a))
	if id == at:
		Brush.ring(canvas, c, R + 11.0, 5.0, Color(RED, a), 1.0, 3)
	Sign.draw(canvas, c, id, R + 7.0 * pop.get(id, 0.0), {"alpha": a, "glow": 0.75 if slot >= 0 else 0.0, "ring": INK if slot >= 0 else Color("6d6357")})
	Brush.kanji(canvas, c + Vector2(R - 2, -R + 6), Skills.BEATS[it.beat].kanji, 20, Color(RED if follows or id == at else Color(INK, 0.55), a), 6)
	if slot >= 0:
		_number(c + Vector2(-R + 3, -R + 6), slot, a)
	# The limb behind the name is left out, as a painter would do it
	var w := font.get_string_size(it.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 16.0
	canvas.draw_rect(Rect2(c + Vector2(-w * 0.5, R + 14), Vector2(w, 38)), Color(PAPER, a))
	Brush.words(canvas, font, c + Vector2(-70, R + 30), it.name, 15, Color(INK, a), HORIZONTAL_ALIGNMENT_CENTER, 140, 7)
	Brush.words(canvas, font, c + Vector2(-70, R + 45), Skills.BEATS[it.beat].name, 12, Color(RED if follows or id == at else Color(INK, 0.6), a), HORIZONTAL_ALIGNMENT_CENTER, 140, 5)

func _number(c: Vector2, i: int, a: float) -> void:
	canvas.draw_circle(c, 11.0, Color(INK, a))
	_say(c + Vector2(-11, 6), str(i + 1), 16, Color(PAPER, a), 22, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_slots(a: float) -> void:
	for i in Skills.SLOTS:
		var c := _slot(i) + Vector2(sin(shake * 60.0) * 6.0 * minf(shake * 4.0, 1.0), 0)
		if i < picked.size():
			Sign.draw(canvas, c, picked[i], R - 4.0, {"alpha": a})
		else:
			canvas.draw_circle(c, R - 4.0, Color(INK, 0.07 * a))
			Brush.ring(canvas, c, R - 4.0, 3.0, Color(INK, 0.35 * a), 1.0, i)
		_number(c + Vector2(-R + 5, -R + 10), i, a)
	var line := "Space or click  take, put back     1 2 3  into a slot     T  done     Esc  leave it as it was"
	var color := Color(INK, 0.85)
	var beats := picked.map(func(id): return Skills.ALL[id].beat)
	if says != "":
		line = says
		color = RED
	elif beats.has(1) and beats.has(2) and beats.has(3):
		line = "Open, Break, Close: in that order the last one costs a segment less."
		color = Color("8a5a08")
	_say(_off() + Vector2(0, 704), line, 16, Color(color, color.a * a), 830, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_panel(o: Vector2, a: float) -> void:
	var it: Dictionary = Skills.ALL[at]
	var way: Dictionary = Skills.WAYS[it.way]
	var p := o + PANEL.position
	var w := PANEL.size.x
	Brush.paper(canvas, Rect2(p, PANEL.size), a, 4, 3.0)
	_brushed(p + Vector2(22, 46), it.name, 32, Color(INK, a))
	Brush.upright(canvas, p + Vector2(w - 40, 42), it.kanji, 40, Color(way.color, 0.92 * a))
	_say(p + Vector2(22, 72), way.name, 16, Color(way.color, a))
	_say(p + Vector2(22, 98), "%s, costs %d" % [Skills.BEATS[it.beat].name, it.cost], 16, Color(RED, a))
	var y := 128.0 + 40.0 * maxi(it.kanji.length() - 2, 0)
	for part: Array in [["", it.hint, 18, INK], ["When", it.job, 16, INK], ["Linked", it.linked.say, 16, Color("8a5a08")], ["", it.story, 15, Color("6d6357")]]:
		if part[0] != "":
			_say(p + Vector2(22, y), part[0], 15, Color(RED, a))
			y += 21.0
		canvas.draw_multiline_string(font, p + Vector2(22, y), part[1], HORIZONTAL_ALIGNMENT_LEFT, w - 46.0, part[2], 6, Color(part[3], a))
		y += font.get_multiline_string_size(part[1], HORIZONTAL_ALIGNMENT_LEFT, w - 46.0, part[2]).y + 14.0
	# What may follow it: of its own way, and of what he has already taken
	var next := Skills.ALL.keys().filter(func(id): return Skills.ALL[id].beat > it.beat and (picked.has(id) or Skills.ALL[id].way == it.way))
	if not next.is_empty():
		_say(p + Vector2(22, PANEL.size.y - 82), "Goes on into", 15, Color(RED, a))
		for i in mini(next.size(), 6):
			Sign.draw(canvas, p + Vector2(40.0 + i * 58.0, PANEL.size.y - 48), next[i], 20.0, {"alpha": a, "glow": 0.7 if picked.has(next[i]) else 0.0})
	var done := _ready_button()
	Brush.paper(canvas, done, a, 8, 3.0)
	_brushed(done.position + Vector2(0, 33), "Ready", 25, Color(RED, a), done.size.x, HORIZONTAL_ALIGNMENT_CENTER)
