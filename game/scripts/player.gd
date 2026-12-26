extends "res://scripts/fighter.gd"
## The ronin in the duel: input, his skills and how they link (skills.gd), and what the style of his armor changes (armory.gd).
## The rules in words: docs/Combat_design.md. Presses are remembered briefly so the controls feel responsive.

const RoninModel = preload("res://scripts/ronin_model.gd")
const Armory = preload("res://scripts/armory.gd")
const Outfit = preload("res://scripts/ronin_outfit.gd")
const Skills = preload("res://scripts/skills.gd")
const BUFFER := 0.2
const STRING := ["light1", "light2", "light3"]      # his light blows, if the armor has none of its own
const TAP := 0.25                                   # the right shoulder let go sooner than this is a tap

var use_input := true   # tests switch this off and drive the fighter directly
var attack_buffer := 0.0
var dodge_buffer := 0.0
var cast_id := ""             # the skill he asked for, and how long that is remembered
var cast_buffer := 0.0
var shoulder := 9.0           # how long the right shoulder of the pad is held; 9 = it was used, or is not held

# --- the skill he is doing ---
var parts: Array = []         # moves of it that are still to come: [id, move]
var paid := 0.0               # gauge it cost
var skill_landed := false
var next_beats := 1           # beats in a row, once it lands

# --- the chain ---
var beat := 0                 # the last beat that landed: 0 none, 1 Open, 2 Break, 3 Close
var beats := 0                # how many in a row
var link_left := 0.0          # seconds to go on
var link_whole := 1.0         # ... of how many

# --- the style of his armor ---
var style := {}
var place := 0                # which blow of the string this is
var since := {"dodge": 99.0, "clean_dodge": 99.0, "parry": 99.0}
var guard_spent := false      # it dropped by itself: he must press again
var leaves := 0
var last_what := ""
var last_serial := -1
var warm := 0.0               # health lost a moment ago, still to be won back
var warm_left := 0.0
var edge := {}                # Moonlit Edge: what every light blow throws
var edge_left := 0.0
var edge_whole := 1.0

func _ready() -> void:
	max_hp = S.PLAYER_HP
	walk_speed = S.WALK_SPEED
	model = RoninModel.new()
	model.setup(self, Color("5f7f96"), Color("c9c2b0"), Color("37536b"), false)
	add_child(model)
	_take_numbers()

## Puts on an armor from armory.gd, with its numbers.
func wear(id: String, look := 0) -> void:
	Armory.worn = id
	Armory.style = look
	Outfit.wear(model, Armory.ALL[id], look)
	_take_numbers()

func _take_numbers() -> void:
	gear = Armory.ALL[Armory.worn]
	style = gear.style
	pace = Armory.pace_of(gear.weight)
	model.heft = clampf((gear.weight - Armory.NEUTRAL) / 27.0, 0.0, 1.0)

func reset(start: Vector3) -> void:
	potions = S.POTIONS
	attack_buffer = 0.0
	dodge_buffer = 0.0
	cast_buffer = 0.0
	parts.clear()
	_break_chain()
	place = 0
	for k in since:
		since[k] = 99.0
	guard_spent = false
	leaves = 0
	last_what = ""
	warm = 0.0
	edge_left = 0.0
	super(start)
	gauge = style.get("start_gauge", 0.0)

# --- Every moment ---

func think(dt: float) -> void:
	attack_buffer = maxf(attack_buffer - dt, 0.0)
	dodge_buffer = maxf(dodge_buffer - dt, 0.0)
	cast_buffer = maxf(cast_buffer - dt, 0.0)
	edge_left = maxf(edge_left - dt, 0.0)
	warm_left = maxf(warm_left - dt, 0.0)
	if warm_left <= 0.0:
		warm = 0.0
	for k in since:
		since[k] += dt
	if not busy_with_skill():
		link_left = maxf(link_left - dt, 0.0)
		if link_left <= 0.0:
			_break_chain()
	if use_input:
		_read_input(dt)
	if cast_buffer > 0.0 and can_cast():
		cast_buffer = 0.0
		if cast_id == "gourd":
			start_move("potion")
		else:
			cast(cast_id)
	elif dodge_buffer > 0.0 and (can_defend() or state == State.GUARD or _may_slip_away()):
		dodge_buffer = 0.0
		if not can_defend() and state != State.GUARD:
			_style("tide")
		start_dodge(move_dir)
	elif ((guard_held and not guard_spent) or press_age < 0.05) and can_defend():
		start_guard()
	elif attack_buffer > 0.0:
		if state == State.IDLE or (state == State.GUARD and not guard_held) or (skill != "" and can_defend()):
			_strike_light(0)
		elif skill == "" and in_recovery() and place + 1 < string().size():
			_strike_light(place + 1)

func _read_input(dt: float) -> void:
	move_dir = Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_back", "move_forward"))
	var pad := Input.is_action_pressed("shoulder")      # held, the buttons of the pad are skills
	var calm: bool = duel.phase == duel.Phase.CALM
	for i in 3:
		if Input.is_action_just_pressed("skill_%d" % (i + 1)) or ((pad or calm) and Input.is_action_just_pressed("pad_skill_%d" % (i + 1))):
			shoulder = 9.0
			want(Skills.chosen[i] if i < Skills.chosen.size() else "")
	if Input.is_action_just_pressed("gourd") or ((pad or calm) and Input.is_action_just_pressed("pad_gourd")):
		shoulder = 9.0
		want("gourd")
	if Input.is_action_just_pressed("shoulder"):
		shoulder = 0.0
	elif pad:
		shoulder += dt / (S.PAUSE_TIME_SCALE if calm else 1.0)
	elif shoulder < TAP and Input.is_action_just_released("shoulder"):
		shoulder = 9.0
		duel.look_calmly()
	if not pad and not calm:
		if Input.is_action_just_pressed("attack"):
			attack_buffer = BUFFER
		if Input.is_action_just_pressed("dodge"):
			dodge_buffer = BUFFER
		if Input.is_action_just_pressed("guard"):
			press_guard(duel.calm_lock <= 0.0)
	guard_held = Input.is_action_pressed("guard") and not guard_spent

func press_guard(can_parry := true) -> void:
	guard_spent = false
	super(can_parry)

# --- Skills ---

## He is asked for a skill (or "gourd"). It is remembered for a moment and starts as soon as he can.
func want(id: String) -> void:
	if id == "" or state == State.KO:
		return
	if id == "gourd" and potions <= 0:
		duel.on_event("refused", self, {"id": id})
		return
	cast_id = id
	cast_buffer = S.CAST_BUFFER
	duel.end_calm()

## What this skill would be right now: linked or not, the how manieth beat, its price in segments, and whether he can pay
func offer(id: String) -> Dictionary:
	var b: int = Skills.ALL[id].beat
	var turns: bool = beat == 3 and b == 1 and style.has("year_turns")       # Red Maple: after a Close the year begins again
	var follows := link_left > 0.0 and beat > 0 and (b > beat or turns)
	var n := 1 if turns or not follows else beats + 1
	var cost := Skills.price(id, n)
	var missing := maxi(ceili((cost * S.SEGMENT - gauge) / S.SEGMENT - 0.0001), 0)
	var health: float = missing * style.blood.health if style.has("blood") else 0.0
	return {"linked": follows, "beats": n, "cost": cost, "missing": missing, "health": health, "can": missing == 0 or (health > 0.0 and health < hp)}

func busy_with_skill() -> bool:
	return skill != "" and state == State.ATTACK

## How far he is through the recovery of the last move of this skill, 0 to 1; -1 = not there yet
func _recovered() -> float:
	if state != State.ATTACK or not parts.is_empty() or not in_recovery():
		return -1.0
	return (t - move.windup - move.active) / maxf(move.recover, 0.001)

func can_cast() -> bool:
	match state:
		State.IDLE, State.GUARD:
			return true
		State.ATTACK:
			if skill == "":
				return move.has("light") or in_recovery()
			return _recovered() >= (S.NEXT_SKILL_HIT[Skills.ALL[skill].beat] if skill_landed else S.NEXT_SKILL_MISS)
	return false

func can_defend() -> bool:
	if busy_with_skill():
		return _recovered() >= S.DEFEND_AFTER[Skills.ALL[skill].beat]
	return super()

func _may_slip_away() -> bool:         # Night Tide: a dodge breaks off any light blow
	return style.has("dodge_anytime") and state == State.ATTACK and skill == "" and move.has("light")

func cast(id: String) -> bool:
	var o := offer(id)
	if not o.can:
		duel.on_event("refused", self, {"id": id})
		return false
	paid = minf(o.cost * S.SEGMENT, gauge)
	gauge -= paid
	if o.health > 0.0:
		hp -= o.health
		duel.on_event("style", self, {"what": "blood", "health": o.health, "style": Armory.worn})
	var it: Dictionary = Skills.ALL[id]
	var ids: Array = it.linked.get("moves", it.moves) if o.linked else it.moves
	parts.clear()
	for i in ids.size():
		var m := Skills.linked_move(ids[i], it.linked.get("times", {}) if o.linked else {})
		if i == 0 and o.linked:
			m.windup *= S.LINK_SWIFT
		if i < ids.size() - 1:
			m.recover = 0.0
		parts.append([ids[i], m])
	set_state(State.IDLE)              # whatever he was doing is over
	skill = id
	linked = o.linked
	next_beats = o.beats
	skill_landed = false
	serial += 1
	duel.on_event("skill", self, {"id": id, "cost": o.cost, "linked": linked, "beats": next_beats})
	opponent.on_opponent_skill(id, linked)
	var first: Array = parts.pop_front()
	start_move(first[0], first[1])
	return true

func _move_ends() -> void:
	if parts.is_empty():
		super()
	else:
		var next: Array = parts.pop_front()
		start_move(next[0], next[1])

## The skill did what it was for: the chain goes on from here
func _lands() -> void:
	link_whole = style.get("link_time", S.LINK_TIME)
	link_left = link_whole
	if skill_landed:
		return
	skill_landed = true
	beat = Skills.ALL[skill].beat
	beats = next_beats
	duel.on_event("chain", self, {"beat": beat, "beats": beats, "free": false})
	if style.has("leaves") and leaves >= style.leaves.most:
		_let_the_leaves_fall()

## The end of a string, a parry or a clean dodge: as good as an Open skill, for a short time. It never spoils a longer chain
func _free_open() -> void:
	if beat == 2 and link_left > 0.0:
		return
	var fresh := beat != 1 or link_left <= 0.0
	if fresh:
		beats = 1
	beat = 1
	if link_left < S.OPEN_TIME:
		link_left = S.OPEN_TIME
		link_whole = S.OPEN_TIME
	if fresh:
		duel.on_event("chain", self, {"beat": 1, "beats": 1, "free": true})

func _break_chain() -> void:
	beat = 0
	beats = 0
	link_left = 0.0

func _interrupted() -> void:
	if busy_with_skill() and not skill_landed and t < move.windup:
		add_gauge(paid * S.INTERRUPT_REFUND)
	paid = 0.0
	parts.clear()

func _swung() -> void:
	if move.has("edge"):
		edge = move.edge.flying
		edge_left = move.edge.seconds
		edge_whole = edge_left
		_lands()
	if move.has("stance"):             # nothing came
		add_gauge(move.stance.back)

func _sends(_flying: Dictionary) -> void:
	if skill != "":
		_lands()

## Moon in Water: whatever comes while he waits is answered
func answers(attacker: Node3D) -> bool:
	if state != State.ATTACK or not move.has("stance") or t < move.stance.from or t > move.stance.until:
		return false
	var id: String = move.stance.answer
	var it: Dictionary = Skills.ALL[skill]
	face_opponent(1.0)
	_lands()
	start_move(id, Skills.linked_move(id, it.linked.times if linked else {}))
	attacker.pressure_age = 0.0
	return true

# --- Light blows and the armor's style ---

func string() -> Array:
	return style.get("string", STRING)

func _strike_light(which: int) -> void:
	attack_buffer = 0.0
	skill = ""
	linked = false
	place = which
	var id: String = string()[which]
	for k in style.get("after", {}):
		if since[k] <= style.after[k][1]:
			since[k] = 99.0
			id = style.after[k][0]
			place = 0
	start_move(id)
	if edge_left > 0.0:
		to_fly.append(edge)

func start_dodge(dir: Vector2) -> void:
	super(dir)
	since.dodge = -dodge_time()        # counts from the end of the dodge

func dodge_safe() -> float:
	return style.get("dodge", {}).get("invincible", S.DODGE_INVINCIBLE)

func _let_pass() -> void:
	var clean: Dictionary = style.get("clean", {})
	add_gauge(clean.get("gauge", S.GAUGE_PERFECT_DODGE))
	riposte = maxf(riposte, clean.get("riposte", 0.0))
	since.clean_dodge = 0.0
	if clean.has("blind"):
		opponent.blind = clean.blind
		_style("blind")
	_free_open()

func parry_window() -> float:
	return style.get("parry", {}).get("window", S.PARRY_WINDOW)

func riposte_damage() -> float:
	return style.get("parry", {}).get("riposte", S.RIPOSTE_DAMAGE)

func parry_gives() -> Dictionary:
	var p: Dictionary = style.get("parry", {})
	return {"gauge": p.get("gauge", S.PARRY_GAUGE), "opens": p.get("opens", true)}

func _parried(stops: bool) -> void:
	since.parry = 0.0
	if style.has("leaves"):
		_count_leaves(style.leaves.parry)
	if stops:
		_free_open()

func guard_lasts() -> float:
	return style.get("guard", {}).get("lasts", INF)

func finish_action() -> void:
	if state == State.GUARD and t > guard_lasts():
		guard_spent = true
	super()

## Temple Bell: a blow he blocks rings
func _held(attacker: Node3D) -> void:
	var g: Dictionary = style.get("guard", {})
	if not g.has("gauge"):
		return
	add_gauge(g.gauge)
	attacker.stagger += g.stagger
	attacker.pressure_age = 0.0
	attacker.knock = to_opponent() * g.push
	_style("ring")
	attacker._check_break()

func _hurt(lost: float, blocked: bool) -> void:
	if style.has("grudge"):
		var g: Dictionary = style.grudge
		warm = minf(warm + lost, g.most)
		warm_left = g.seconds
		add_gauge(lost * g.gauge)
	if blocked:
		return
	_break_chain()
	if style.has("leaves"):
		_count_leaves(style.leaves.hurt)

## Moon Bear: this much of the warm health comes back with the blow he strikes now
func _wins_back() -> float:
	if not style.has("grudge") or warm <= 0.0 or blow.serial == last_serial:
		return 0.0
	var share: Dictionary = style.grudge.back
	return warm * (share.skill if blow.skill != "" else share.opens if blow.opens else share.light)

func extra_damage() -> float:
	return _wins_back() * style.grudge.harder if style.has("grudge") else 0.0

func _struck(_damage: float) -> void:
	var back := _wins_back()
	if back > 0.0:
		warm -= back
		hp = minf(hp + back, max_hp)
		_style("grudge", {"health": back})
	if skill != "" and blow.skill == skill:
		_lands()
	if blow.opens and blow.flying == "":
		_free_open()
	if style.has("leaves") and blow.serial != last_serial and blow.what != "leaf_fall":
		if blow.what != last_what:
			_count_leaves(style.leaves.blow)
		last_what = blow.what
	last_serial = blow.serial

## Red Maple: leaves for blows that are not the same twice. At five he is Full Red
func _count_leaves(by: int) -> void:
	var was := leaves
	leaves = clampi(leaves + by, 0, style.leaves.most)
	if leaves != was:
		_style("full_red" if leaves == style.leaves.most else "leaf", {"count": leaves, "more": leaves - was})

func _let_the_leaves_fall() -> void:
	leaves = 0
	last_what = skill
	add_gauge(style.leaves.gauge)
	_style("leaves_fall")
	var f := _blow("leaf_fall")
	f.merge({"what": "leaf_fall", "skill": "", "opens": false, "light": false, "serial": -2 - serial}, true)
	duel.launch(self, style.leaves.flying, f, style.leaves.flying.after)

func _style(what: String, more := {}) -> void:
	var info := {"what": what, "style": Armory.worn}
	info.merge(more)
	duel.on_event("style", self, info)
