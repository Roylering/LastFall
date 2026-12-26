extends "res://scripts/fighter.gd"
## Ganzo's decisions. He remembers which skills he has seen, and finds an answer to them. He obeys the same rules as the player, and spends gauge on his own two skills.

const Skills = preload("res://scripts/skills.gd")
const GanzoModel = preload("res://scripts/ganzo_model.gd")

var wait := 1.5
var last_skill := ""
var circle := 1.0
var circle_time := 0.0
var guard_time := 0.0
var follow_up := ""
var hits_in_row := 0          # hits taken without a break
var last_blow := -1           # all cuts of one skill count as one hit
var seen_attacks := 0.0       # how many of your attacks it has seen lately
var seen_skills := {}         # skill -> when he saw it (his own clock)
var clock := 0.0
var braced := {}                # skill -> the share of it that still reaches him, because he knows it
var steps_out := 0.0          # seconds in which he waits for the moment to step out of a skill
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	max_hp = S.RIVAL_HP
	walk_speed = S.RIVAL_WALK_SPEED
	rng.randomize()
	gauge_passive = S.RIVAL_GAUGE_PASSIVE
	strikes_with = "crush"       # club, shoulder and foot
	model = GanzoModel.new()
	model.setup(self, Color("a8322b"), Color("3b3431"), Color("d0a03c"), true)
	add_child(model)

func reset(start: Vector3) -> void:
	wait = 1.8
	last_skill = ""
	follow_up = ""
	guard_time = 0.0
	hits_in_row = 0
	last_blow = -1
	seen_attacks = 0.0
	seen_skills.clear()
	clock = 0.0
	steps_out = 0.0
	braced = {}
	super(start)
	gauge = S.RIVAL_GAUGE_START

func angry() -> bool:
	return hp < max_hp * 0.5

func think(dt: float) -> void:
	guard_time -= dt
	clock += dt
	steps_out = maxf(steps_out - dt, 0.0)
	seen_attacks = maxf(seen_attacks - dt * 0.7, 0.0)
	if pressure_age > 1.2:
		hits_in_row = 0
	if guard_time <= 0.0:
		guard_held = false
	if blind > 0.0:                    # he has lost sight of you: he finishes what he began and does nothing else
		follow_up = ""
		guard_held = false
		move_dir = Vector2.ZERO
		return
	# Second half of a two-hit string
	if follow_up != "" and in_recovery() and t > move.windup + move.active + 0.12:
		var id := follow_up
		follow_up = ""
		start_move(id)
		return
	if state != State.IDLE:
		if state != State.ATTACK:
			follow_up = ""
		return
	if steps_out > 0.0 and duel.coming(self) < 0.14:
		steps_out = 0.0
		start_dodge(Vector2([-1.0, 1.0].pick_random(), -0.4))
		return
	if hits_in_row >= S.RIVAL_PATIENCE:
		hits_in_row = 0
		_break_away()
		return
	_position_self(dt)
	if steps_out > 0.0:                # he waits for it
		return
	wait -= dt
	var opening: bool = opponent.state in [State.STAGGERED, State.PARRIED, State.ITEM]
	if opening:
		wait = minf(wait, 0.15)
	if wait <= 0.0:
		_choose_attack(opening)
		var range_: Vector2 = S.RIVAL_WAIT_ANGRY if angry() else S.RIVAL_WAIT
		wait = rng.randf_range(range_.x, range_.y)

## Taken too many hits in a row: jump clear, or answer with an armored swing.
func _break_away() -> void:
	if rng.randf() < 0.4:
		start_dodge(Vector2([-0.6, 0.6].pick_random(), -1.0))
		wait = 0.3
	else:
		start_move("g_smash" if rng.randf() < 0.5 else "g_kick")

func receive(attacker: Node3D, m: Dictionary) -> void:
	var guarding := state == State.GUARD
	var share: float = braced.get(attacker.blow.get("skill", ""), 1.0)
	if share < 1.0 and state != State.STAGGERED:   # he has seen this skill a moment ago and is ready for it
		m = m.merged({"damage": m.damage * share, "stagger": m.stagger * share}, true)
	super(attacker, m)
	if guarding:
		wait = minf(wait, 0.25)  # a blocked attack invites a counter
	elif state == State.HIT and attacker.blow.get("serial", -9) != last_blow:
		hits_in_row += 1
	last_blow = attacker.blow.get("serial", -9)

func _position_self(dt: float) -> void:
	circle_time -= dt
	if circle_time <= 0.0:
		circle_time = rng.randf_range(1.0, 2.5)
		circle = [-1.0, 1.0, 0.0].pick_random()
	var d := distance()
	var ahead := 0.0
	if d > S.RIVAL_REACH + 0.9:
		ahead = 1.0
	elif d < S.RIVAL_REACH - 0.7:
		ahead = -0.7
	move_dir = Vector2(circle * 0.55, ahead)

func _choose_attack(opening: bool) -> void:
	var d := distance()
	if segments() >= 1 and not opening and d < 7.0 and rng.randf() < 0.75:
		_use_skill(d)
	elif d > 4.0:
		if d < 6.6:
			start_move("g_ram")
	elif opening:
		start_move("g_smash")
	else:
		var roll := rng.randf()
		if d < 2.3 and roll < 0.40:
			start_move("g_kick")
		elif roll < 0.45:
			start_move("g_swing")
		elif roll < 0.76:
			start_move("g_swing")
			follow_up = "g_back"
		else:
			start_move("g_smash")

## Earthbreaker closes long distances; Iron Storm needs you near. He does not repeat himself if he can help it.
func _use_skill(d: float) -> void:
	var id: String = "g_storm1" if last_skill == "g_quake" else "g_quake"
	if d > 4.6:
		id = "g_quake"
	elif last_skill == "":
		id = ["g_quake", "g_storm1"].pick_random()
	last_skill = id
	gauge -= S.SEGMENT
	start_move(id)

## You begin a skill. The more often he has seen it lately, the better he answers; out of a flow it is harder to read.
func on_opponent_skill(id: String, linked_: bool) -> void:
	var times: Array = seen_skills.get(id, []).filter(func(when): return clock - when < S.RIVAL_SKILL_FORGET)
	var chance := minf(S.RIVAL_SKILL_AVOID + S.RIVAL_SKILL_LEARN * times.size(), S.RIVAL_SKILL_AVOID_MOST)
	braced[id] = maxf(1.0 - S.RIVAL_BRACED * times.size() * (S.RIVAL_LINK_SURPRISE if linked_ else 1.0), S.RIVAL_BRACED_LEAST)
	times.append(clock)
	seen_skills[id] = times
	var answer: String = Skills.ALL[id].answer
	if state != State.IDLE or blind > 0.0 or answer == "" or rng.randf() > chance * (S.RIVAL_LINK_SURPRISE if linked_ else 1.0):
		return
	if answer == "guard":
		press_guard(false)
		guard_time = 1.3
		start_guard()
	else:
		steps_out = 2.6

func on_opponent_attack(id: String) -> void:
	if state != State.IDLE or blind > 0.0 or distance() > 4.5:
		return
	var roll := rng.randf()
	seen_attacks += 1.0
	if S.MOVES[id].has("heavy"):
		if roll < S.RIVAL_DODGE_HEAVY_CHANCE:
			start_dodge(Vector2([-1.0, 1.0].pick_random(), -0.4))
		return
	if roll < S.RIVAL_PARRY_CHANCE:
		press_guard(true)
	elif roll < S.RIVAL_PARRY_CHANCE + S.RIVAL_GUARD_CHANCE + (seen_attacks - 1.0) * S.RIVAL_GUARD_LEARN:
		press_guard(false)
	else:
		return
	guard_time = 0.45
	start_guard()
