extends Node3D
## Rules shared by the player and the rival: health, gauge, attacks, guard, parry, stagger.
## The functions under "Doors" do nothing special here; player.gd fills them with his skills and the style of his armor.

const S = preload("res://scripts/settings.gd")
const Model = preload("res://scripts/fighter_model.gd")

enum State { IDLE, ATTACK, ITEM, DODGE, GUARD, HIT, PARRIED, STAGGERED, KO }

var duel: Node
var opponent: Node3D
var model: Node3D

var max_hp := 100.0
var hp := 100.0
var gauge := 0.0
var stagger := 0.0
var potions := 0
var walk_speed := 4.0

var state: State = State.IDLE
var t := 0.0                  # time spent in the current state
var state_length := 0.0       # for HIT, PARRIED and STAGGERED
var move_id := ""
var move := {}
var hit_done := false
var landed := false            # the blow has reached the end of its swing (starts a shockwave)
var gauge_passive := S.GAUGE_PASSIVE
var skill := ""               # the skill this move belongs to ("" = none), and whether it is linked (skills.gd)
var linked := false
var to_fly: Array = []        # what will still leave his blade in this move
var serial := 0               # counts blows; all parts of one skill share a number
var blow := {}                # what the opponent is being struck with at this moment: see _blow()
var dodged := false           # this dodge has already let something pass
var blind := 0.0              # seconds in which he sees nothing (the rival, after Heron's clean dodge)
var guard_held := false
var press_age := 99.0         # time since Guard was last pressed
var parry_ok := false
var riposte := 0.0
var pressure_age := 99.0
var move_dir := Vector2.ZERO  # x = sideways, y = toward the opponent
var dodge_vector := Vector3.ZERO
var knock := Vector3.ZERO
var stats := {}
var pace := 1.0               # how quick his armor lets him be: 1 = road clothes (see armory.gd)
var gear := {}                # what his armor does; empty = nothing
var strikes_with := "cut"     # what his own blows do to armor: cut, thrust or crush

## A heavy man needs longer to recover and to dodge. The square root keeps him under control.
func drag() -> float:
	return 1.0 / sqrt(pace)

func dodge_time() -> float:
	return S.DODGE_TIME * drag()

func through_guard() -> float:
	return gear.get("through_guard", S.GUARD_DAMAGE)

func shrugs_off() -> float:
	return gear.get("steady", 0.0)

## The share of a blow that his armor stops
func protection(kind: String) -> float:
	var p: float = gear.get(kind, 0.0)
	if state == State.STAGGERED and p > 0.0:
		p *= gear.get("while_staggered", 1.0)
	return p

func reset(start: Vector3) -> void:
	position = start
	hp = max_hp
	gauge = 0.0
	stagger = 0.0
	skill = ""
	linked = false
	blow = {}
	blind = 0.0
	guard_held = false
	parry_ok = false
	press_age = 99.0
	riposte = 0.0
	move_dir = Vector2.ZERO
	knock = Vector3.ZERO
	stats = {"parries": 0, "damage": 0.0, "staggers": 0}
	set_state(State.IDLE)
	face_opponent(1.0)

func think(_dt: float) -> void:
	pass  # the player reads input here, the rival decides here

func on_opponent_attack(_id: String) -> void:
	pass

func set_state(next: State, length := 0.0) -> void:
	state = next
	if next != State.ATTACK:
		to_fly.clear()
		skill = ""
		linked = false
	state_length = length
	t = 0.0

func to_opponent() -> Vector3:
	var d := opponent.position - position
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else Vector3.FORWARD

func distance() -> float:
	return Vector2(opponent.position.x - position.x, opponent.position.z - position.z).length()

func forward() -> Vector3:
	return Vector3(-sin(rotation.y), 0, -cos(rotation.y))

func face_opponent(amount: float) -> void:
	var d := to_opponent()
	rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), clampf(amount, 0.0, 1.0))

func segments() -> int:
	return int((gauge + 0.001) / S.SEGMENT)

func add_gauge(amount: float) -> void:
	gauge = clampf(gauge + amount, 0.0, S.SEGMENT * S.SEGMENTS)

func in_recovery() -> bool:
	return state == State.ATTACK and t >= move.windup + move.active

## Seconds until this fighter's current attack can land; 99 if it is not about to.
func time_to_hit() -> float:
	if state != State.ATTACK or hit_done or t > move.windup + move.active:
		return 99.0
	return maxf(move.windup - t, 0.0)

# --- One step of game time ---

func tick(dt: float) -> void:
	t += dt
	press_age += dt
	pressure_age += dt
	riposte = maxf(riposte - dt, 0.0)
	blind = maxf(blind - dt, 0.0)
	if state != State.KO:
		add_gauge(gauge_passive * dt)
	if pressure_age > S.STAGGER_DECAY_DELAY and state != State.STAGGERED:
		stagger = maxf(stagger - S.STAGGER_DECAY * dt, 0.0)
	think(dt)
	match state:
		State.IDLE: _walk(walk_speed * pace, dt)
		State.GUARD:
			_walk(S.GUARD_WALK_SPEED * pace, dt)
			if (not guard_held and t > parry_window()) or t > guard_lasts():
				guard_held = false
				finish_action()
		State.ATTACK: _tick_attack(dt)
		State.ITEM: _tick_item()
		State.DODGE:
			position += dodge_vector * S.DODGE_DISTANCE * pace / dodge_time() * dt
			face_opponent(dt * 8.0)
			if t >= dodge_time():
				finish_action()
		State.HIT, State.PARRIED, State.STAGGERED:
			if t >= state_length:
				if state == State.STAGGERED:
					stagger = 0.0
				finish_action()
	position += knock * dt
	knock = knock.lerp(Vector3.ZERO, clampf(dt * 9.0, 0.0, 1.0))

func _walk(speed: float, dt: float) -> void:
	face_opponent(dt * 14.0)
	var ahead := to_opponent()
	var side := ahead.cross(Vector3.UP)
	var wish := ahead * move_dir.y + side * move_dir.x
	position += wish.limit_length(1.0) * speed * dt

# --- Attacks and commands ---

## m: the move with other numbers than in settings.gd (a linked skill)
func start_move(id: String, m := {}) -> void:
	move_id = id
	move = S.MOVES[id] if m.is_empty() else m
	if pace != 1.0 and move.has("recover"):
		move = move.duplicate()
		move.recover *= drag()        # windups never change: they are the player's timing
	hit_done = false
	landed = false
	if move.has("item"):
		set_state(State.ITEM)
	else:
		if skill == "":
			serial += 1
		set_state(State.ATTACK)
		to_fly = [move.flying] if move.has("flying") else []
		if skill == "" and not move.has("quiet"):
			opponent.on_opponent_attack(id)
	duel.on_event("move", self, {"id": id})

## What a blow is, for the one who takes it and for everything that counts blows
func _blow(flying := "") -> Dictionary:
	return {"what": skill if skill != "" else move_id, "skill": skill, "linked": linked, "serial": serial, "flying": flying,
		"light": move.has("light"), "opens": move.has("opens"), "cut": 1, "of": 1}

func strike(m: Dictionary, with_: Dictionary) -> void:
	blow = with_
	opponent.receive(self, m)

func _tick_attack(dt: float) -> void:
	var windup: float = move.windup
	if t < windup - 0.12:
		face_opponent(dt * 10.0)
	# Step forward just before the hit, without running through the opponent.
	var lunge_time: float = minf(move.get("lunge_time", 0.22), windup)
	if t > windup - lunge_time and t <= windup and distance() > float(move.get("stop", 1.5)):
		position += forward() * float(move.lunge) / lunge_time * dt
	if not hit_done and t >= windup and t < windup + move.active:
		_try_hit()
	if state != State.ATTACK:
		return
	if not landed and t >= windup:
		landed = true
		if move.has("wave"):
			duel.launch(self, move.wave, _blow("quake"))
		_swung()
	for f in to_fly.duplicate():
		if t >= windup + f.after:
			to_fly.erase(f)
			_sends(f)
			duel.launch(self, f, _blow(f.kind))
	var over := t - windup - float(move.active)
	if move.has("back") and over > 0.0 and over < 0.22:
		position -= forward() * float(move.back) / 0.22 * dt
	if over >= move.recover:
		if move.has("chain"):
			start_move(move.chain)
		else:
			_move_ends()

func _try_hit() -> void:
	if distance() > move.reach:
		return
	if rad_to_deg(forward().angle_to(to_opponent())) > float(move.arc) * 0.5:
		return
	hit_done = true
	strike(move, _blow())

func _tick_item() -> void:
	if not hit_done and t >= S.POTION_TIME * 0.7:
		hit_done = true
		potions -= 1
		hp = minf(hp + S.POTION_HEAL, max_hp)
		duel.on_event("heal", self, {})
	if t >= S.POTION_TIME:
		finish_action()

func finish_action() -> void:
	set_state(State.IDLE)

# --- Doors: what the ronin's skills and armor styles change ---

func parry_window() -> float:
	return S.PARRY_WINDOW

func guard_lasts() -> float:
	return INF

func dodge_safe() -> float:
	return S.DODGE_INVINCIBLE

func riposte_damage() -> float:
	return S.RIPOSTE_DAMAGE

func extra_damage() -> float:          # added to the blow he is striking now
	return 0.0

func answers(_attacker: Node3D) -> bool:      # true: the blow did nothing, he turns it against the attacker
	return false

func parry_gives() -> Dictionary:      # gauge, and whether it throws the attacker open
	return {"gauge": S.PARRY_GAUGE, "opens": true}

func _swung() -> void:                 # the wind-up is over
	pass

func _sends(_flying: Dictionary) -> void:     # something leaves his blade
	pass

func _move_ends() -> void:
	finish_action()

func _struck(_damage: float) -> void:  # his blow hit, and was not blocked
	pass

func _hurt(_lost: float, _blocked: bool) -> void:
	pass

func _held(_attacker: Node3D) -> void: # he blocked a blow
	pass

func _parried(_stops: bool) -> void:
	pass

func _let_pass() -> void:              # a clean dodge
	add_gauge(S.GAUGE_PERFECT_DODGE)

func _interrupted() -> void:           # knocked out of whatever he was doing
	pass

# --- Defence ---

func press_guard(can_parry := true) -> void:
	parry_ok = can_parry and press_age > S.PARRY_SPAM_LOCK
	press_age = 0.0
	guard_held = true

func can_defend() -> bool:
	return state == State.IDLE or in_recovery()

func start_guard() -> void:
	set_state(State.GUARD)

func start_dodge(dir: Vector2) -> void:
	var ahead := to_opponent()
	if dir.length() < 0.2:
		dir = Vector2(0, -1)
	dir = dir.normalized()
	dodged = false
	dodge_vector = ahead * dir.y + ahead.cross(Vector3.UP) * dir.x
	set_state(State.DODGE)
	duel.on_event("dodge", self, {})

## Nothing can touch him now
func slips() -> bool:
	return state == State.DODGE and t <= dodge_safe()

func receive(attacker: Node3D, m: Dictionary) -> void:
	if state == State.KO:
		return
	if slips():
		if not dodged:
			dodged = true
			_let_pass()
			duel.on_event("perfect_dodge", self, {})
		return
	if answers(attacker):
		return
	var b: Dictionary = attacker.blow
	var away: Vector3 = -to_opponent()
	pressure_age = 0.0
	if state == State.GUARD and not m.has("red") and not m.has("guard_break"):
		if parry_ok and press_age <= parry_window():
			_parry(attacker, b.get("flying", "") != "")
			return
		hp = maxf(hp - m.damage * through_guard(), 0.0)
		stagger += m.stagger * S.GUARD_STAGGER * (1.0 - shrugs_off())
		knock = away * 4.0
		attacker.add_gauge(m.gauge * 0.4)
		duel.on_event("guard", self, {"damage": m.damage * through_guard(), "cut": b.get("cut", 1), "of": b.get("of", 1)})
		_hurt(m.damage * through_guard(), true)
		if b.get("flying", "") == "":
			_held(attacker)
		_check_break()
		return

	var damage: float = m.damage
	damage *= 1.0 - protection(m.get("kind", attacker.strikes_with))
	var is_riposte: bool = attacker.riposte > 0.0 and b.get("flying", "") == ""
	if is_riposte:
		damage *= attacker.riposte_damage()
		attacker.riposte = 0.0
	if state == State.STAGGERED:
		damage *= S.STAGGER_DAMAGE
	else:
		stagger += m.stagger * (1.0 - shrugs_off())
	damage += attacker.extra_damage()
	hp = maxf(hp - damage, 0.0)
	attacker.stats.damage += damage
	attacker.add_gauge(m.gauge)
	duel.on_event("hit", self, {"damage": damage, "riposte": is_riposte, "heavy": m.has("heavy"), "cut": b.get("cut", 1), "of": b.get("of", 1), "broke": state == State.GUARD and m.has("guard_break")})
	if b.get("skill", "") != "":
		duel.on_event("skill_hit", self, {"id": b.skill, "damage": damage, "linked": b.linked, "flying": b.flying})
	_hurt(damage, false)
	attacker._struck(damage)
	if hp > 0.0 and state != State.STAGGERED and stagger < S.STAGGER_MAX:
		var armored: bool = state == State.ATTACK and move.has("armor") and not m.has("heavy")
		if not armored:
			_interrupted()
			knock = away * float(m.get("push", 7.0 if m.has("heavy") else 3.0))
			# A parry's opening is never cut short by the riposte itself.
			var left := state_length - t if state == State.PARRIED else 0.0
			set_state(State.HIT, maxf(m.stun, left))
	_check_break()

func _parry(attacker: Node3D, flying := false) -> void:
	stats.parries += 1
	var gives := parry_gives()
	var stops: bool = gives.opens and not flying and not attacker.move.has("unbroken")
	add_gauge(gives.gauge * (1.0 if stops or not gives.opens else S.DEFLECT_SHARE))
	if stops:
		riposte = S.RIPOSTE_TIME
	parry_ok = false
	press_age = 99.0          # a clean parry lets you parry again straight away
	guard_held = false
	set_state(State.IDLE)
	if stops:
		attacker.get_parried(-attacker.to_opponent())
	elif not flying:          # he keeps coming: be ready for the next blow
		attacker.stagger += S.PARRY_STAGGER * S.DEFLECT_SHARE
		attacker.pressure_age = 0.0
		attacker._check_break()
	_parried(stops)
	duel.on_event("parry", self, {"stops": stops})

func get_parried(away: Vector3) -> void:
	_interrupted()
	stagger += S.PARRY_STAGGER
	pressure_age = 0.0
	knock = away * 5.0
	set_state(State.PARRIED, S.PARRY_STUN)
	_check_break()

func _check_break() -> void:
	if hp <= 0.0:
		_interrupted()
		set_state(State.KO)
		duel.on_event("ko", self, {})
	elif stagger >= S.STAGGER_MAX and state != State.STAGGERED:
		stagger = S.STAGGER_MAX
		_interrupted()
		opponent.stats.staggers += 1
		set_state(State.STAGGERED, S.STAGGER_TIME)
		duel.on_event("stagger", self, {})
