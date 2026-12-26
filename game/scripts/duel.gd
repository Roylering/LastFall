extends Node3D
## Runs the match: start, fight, the calm look, everything that flies, win or lose.

const S = preload("res://scripts/settings.gd")
const Controls = preload("res://scripts/controls.gd")
const Sounds = preload("res://scripts/sounds.gd")
const Effects = preload("res://scripts/effects.gd")
const Skills = preload("res://scripts/skills.gd")

enum Phase { INTRO, FIGHT, CALM, OVER }      # CALM: he looks, and time crawls

@onready var player = $Player
@onready var rival = $Rival
@onready var hud = $HUD
@onready var camera = $Camera

var phase: Phase = Phase.INTRO
var calm_breath := S.CALM_BREATH      # real seconds of looking he has left
var calm_lock := 0.0                  # just after a look Guard only guards
var hitstop := 0.0
var clock := 0.0
var over_time := 0.0
var player_won := false
var event_counts := {}
var sounds: Node
var effects: Node3D
var waves: Array = []           # everything that flies, and shockwaves: see launch()

func _ready() -> void:
	Controls.setup()
	sounds = Sounds.new()
	add_child(sounds)
	effects = Effects.new()
	add_child(effects)
	for pair in [[player, rival], [rival, player]]:
		pair[0].duel = self
		pair[0].opponent = pair[1]
	camera.setup(self)
	hud.setup(self)
	restart()
	phase = Phase.INTRO

func restart() -> void:
	hud.numbers.clear()
	hud.begins()
	player.reset(Vector3(0, 0, 3.5))
	rival.reset(Vector3(0, 0, -3.5))
	player.face_opponent(1.0)
	calm_breath = S.CALM_BREATH
	calm_lock = 0.0
	for w in waves:
		_forget(w, false)
	waves.clear()
	effects.clear_waves()
	clock = 0.0
	hitstop = 0.0
	over_time = 0.0
	event_counts = {}
	phase = Phase.FIGHT
	camera.snap()

func _physics_process(dt: float) -> void:
	match phase:
		Phase.INTRO:
			if Input.is_action_just_pressed("start"):
				begin()
		Phase.FIGHT:
			calm_breath = minf(calm_breath + S.CALM_RETURNS * dt, S.CALM_BREATH)
			if Input.is_action_just_pressed("calm"):
				look_calmly()
			else:
				step(dt)
		Phase.CALM:
			calm_breath -= dt
			if calm_breath <= 0.0 or Input.is_action_just_pressed("calm") or Input.is_action_just_pressed("start"):
				end_calm()
			step(dt * S.PAUSE_TIME_SCALE)
		Phase.OVER:
			over_time += dt
			step(dt)
			if over_time > 0.6 and (Input.is_action_just_pressed("restart") or Input.is_action_just_pressed("start")):
				restart()

func begin() -> void:
	restart()
	hud.callout("DUEL", Color("221d1a"))

## Advances the fight by dt seconds. Tests call this directly.
func step(dt: float) -> void:
	if hitstop > 0.0:
		hitstop -= dt
		return
	clock += dt
	calm_lock = maxf(calm_lock - dt, 0.0)
	player.tick(dt)
	rival.tick(dt)
	_clear_weapon(dt)
	_keep_apart()
	_move_flying(dt)

# --- What flies ---

## Something leaves a blade. info: the numbers of a blow plus shape, speed, range, width, hits ... (docs/Combat_design.md, "Things that fly").
## blow: whose doing it is (fighter.gd, _blow). Ganzo's shockwave is a ring too.
func launch(from: Node3D, info: Dictionary, blow: Dictionary, wait := 0.0) -> void:
	var shape: String = info.get("shape", "ring")
	var to: Node3D = from.opponent
	var at: Vector3 = from.position + from.forward() * 0.9
	if shape == "storm":               # it comes down where he stands
		at = from.position + (to.position - from.position).limit_length(info.range)
	at.y = 0.0
	var w := {"from": from, "to": to, "info": info, "blow": blow, "shape": shape, "start": at, "at": at, "dir": from.forward(), "radius": 0.6 if shape == "ring" else 0.0,
		"left": int(info.get("hits", 1)), "of": int(info.get("hits", 1)), "next": wait, "bites": false, "done": false, "hit": false, "life": 1.0, "look": null}
	if blow.get("flying", "") == "quake":
		w.done = from.hit_done         # the club has met him already
		w.look = effects.wave(at)
		camera.shake(0.45)
		sounds.play("quake", at)
	else:
		w.look = effects.flying(info.kind, at + Vector3(0, (info.height[0] + info.height[1]) * 0.5, 0) if shape == "front" else at, w.dir, info)
	waves.append(w)

func _move_flying(dt: float) -> void:
	for w in waves:
		match w.shape:
			"ring": _move_ring(w, dt)
			"front": _move_front(w, dt)
			"storm": _move_storm(w, dt)
		if w.look != null:
			if w.blow.get("flying", "") == "quake":
				effects.show_wave(w.look, w.radius, w.radius / w.info.range)
			else:
				var high: float = (w.info.height[0] + w.info.height[1]) * 0.5 if w.shape == "front" else 0.0
				effects.fly(w.look, w.at + Vector3(0, high, 0), clampf(w.life, 0.0, 1.0))
	for w in waves:
		if w.life <= 0.0:
			_forget(w, w.hit)
	waves = waves.filter(func(w): return w.life > 0.0)

func _forget(w: Dictionary, hit: bool) -> void:
	if w.look != null:
		if w.blow.get("flying", "") == "quake":
			effects.end_wave(w.look)
		else:
			effects.fly_ends(w.look, hit)

## A circle that grows over the ground
func _move_ring(w: Dictionary, dt: float) -> void:
	w.radius += w.info.speed * dt
	w.life = 1.0 - w.radius / float(w.info.range)
	var d := _flat(w.to.position - w.start).length()
	if not w.done and absf(d - w.radius) < 0.30 and (d <= w.radius or w.to.slips()):
		w.done = true
		_cut(w)

## A straight front that runs along his line. When it has touched him it stays on him until its cuts are done
func _move_front(w: Dictionary, dt: float) -> void:
	if w.bites:
		w.at = Vector3(w.to.position.x, 0, w.to.position.z)
		w.next -= dt
		if w.next <= 0.0:
			_cut(w)
			w.next += w.info.get("every", 0.1)
		if w.left <= 0:
			w.life = 0.0
		return
	w.radius += w.info.speed * dt
	w.at = w.start + w.dir * w.radius
	w.life = 1.0 - w.radius / float(w.info.range)
	if w.done:
		return
	var gap := _flat(w.to.position - w.start)
	var along: float = gap.dot(w.dir)
	if w.radius < along - 0.30 or w.radius - w.info.speed * dt > along + 0.45 or absf((gap - w.dir * along).length()) > w.info.width * 0.5 + 0.35:
		return
	w.done = true
	if w.to.slips():
		_cut(w)                        # it passes through him: a clean dodge
	else:
		w.bites = true
		w.life = maxf(w.life, 0.05)

## Leaves that come down on one place, cut after cut
func _move_storm(w: Dictionary, dt: float) -> void:
	w.radius += dt
	w.life = 1.0 - w.radius / (float(w.of) * w.info.every + 0.35)
	w.next -= dt
	if w.left > 0 and w.next <= 0.0:
		w.next += w.info.every
		if _flat(w.to.position - w.at).length() < w.info.width * 0.5 + 0.2:
			_cut(w)
		else:
			w.left -= 1

func _cut(w: Dictionary) -> void:
	w.left -= 1
	var m: Dictionary = w.info
	if w.shape == "storm" and not m.has("push"):      # what comes down on him holds him; it does not throw him out
		m = m.merged({"push": 0.0})
	if w.left == 0 and m.has("last"):
		m = m.duplicate()
		m.merge(w.info.last, true)
	var b: Dictionary = w.blow.duplicate()
	b.cut = w.of - w.left
	b.of = w.of
	w.hit = true
	w.from.strike(m, b)

static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)

## Seconds until a blow or something that flies reaches him; 99 = nothing is on its way
func coming(who: Node3D) -> float:
	var foe: Node3D = who.opponent
	var soon := 99.0
	if foe.state == foe.State.ATTACK and who.distance() < float(foe.move.get("reach", 0.0)) + float(foe.move.get("lunge", 0.0)) + 0.3:
		soon = foe.time_to_hit()
	for w in waves:
		if w.to != who or w.done:
			continue
		var gap := _flat(who.position - w.start)
		if w.shape == "storm":
			if _flat(who.position - w.at).length() < w.info.width * 0.5 + 0.2:
				soon = minf(soon, maxf(w.next, 0.0))
		elif w.shape == "ring" or absf((gap - w.dir * gap.dot(w.dir)).length()) < w.info.width * 0.5 + 0.4:
			var far: float = (gap.length() if w.shape == "ring" else gap.dot(w.dir)) - w.radius
			if far > -0.3:
				soon = minf(soon, maxf(far, 0.0) / float(w.info.speed))
	return soon

## While his club comes round, you are driven back to its length: it strikes you and never passes through you.
func _clear_weapon(dt: float) -> void:
	if rival.state != rival.State.ATTACK or not rival.move.has("stop"):
		return
	var from_hit: float = rival.t - rival.move.windup
	var gap: Vector3 = player.position - rival.position
	gap.y = 0.0
	var short: float = rival.move.stop - gap.length()
	if from_hit < -0.22 or from_hit > rival.move.active + 0.16 or short <= 0.0:
		return
	player.position += (gap.normalized() if gap.length() > 0.01 else Vector3.BACK) * minf(short, 5.0 * dt)

func _keep_apart() -> void:
	var gap: Vector3 = rival.position - player.position
	gap.y = 0.0
	if gap.length() < 1.3:
		var push := gap.normalized() if gap.length() > 0.01 else Vector3.FORWARD
		push *= (1.3 - gap.length()) * 0.5
		player.position -= push
		rival.position += push
	for f in [player, rival]:
		f.position.y = 0.0
		f.position = f.position.limit_length(S.ARENA_RADIUS)

# --- The calm look ---

## Tab: time crawls, and he sees what his skills cost and what they would do now. A second time closes it.
func look_calmly() -> void:
	if phase == Phase.CALM:
		end_calm()
		return
	var st = player.State
	if phase != Phase.FIGHT or player.state in [st.HIT, st.PARRIED, st.STAGGERED, st.KO] or calm_breath < S.CALM_LEAST:
		sounds.play("select")
		return
	phase = Phase.CALM
	sounds.play("pause")

func end_calm() -> void:
	if phase != Phase.CALM:
		return
	phase = Phase.FIGHT
	calm_lock = S.CALM_LOCK
	sounds.play("release")

# --- Feedback: everything the fighters report ends up here ---

func on_event(kind: String, who: Node3D, info: Dictionary) -> void:
	var key := "%s_%s" % ["player" if who == player else "rival", kind]
	event_counts[key] = event_counts.get(key, 0) + 1
	sounds.event(kind, who, info)
	var chest: Vector3 = who.position + Vector3(0, 1.3, 0)
	var clash: Vector3 = chest + who.to_opponent() * 0.7
	var theirs: bool = who == rival
	match kind:
		"move":
			if S.RIVAL_SKILLS.has(info.id) and theirs:
				hud.callout(S.RIVAL_NAME + ": " + S.MOVES[info.id].name.to_upper(), Color("a8322b"))
		"hit":
			if info.cut in [1, info.of]:      # a series only stops time at its first and its last cut, or it stutters
				hitstop = 0.10 if info.heavy or info.riposte else 0.05
				camera.shake(0.22 if info.heavy else 0.10)
			effects.burst(chest, Color("a8322b"), 10)
			hud.number(chest, info.damage, info.riposte)
			if info.riposte:
				hud.callout("RIPOSTE", Color("b8801c"))
			elif info.broke:
				hud.callout("GUARD BROKEN", Color("b8801c"))
		"guard":
			hitstop = 0.03
			effects.burst(clash, Color("8b8172"), 5)
		"parry":
			hitstop = 0.16
			camera.shake(0.16)
			effects.burst(clash, Color("f2b632"), 18)
			effects.ring(clash)
			hud.callout(S.RIVAL_NAME + " PARRIED YOU" if theirs else ("PARRY" if info.get("stops", true) else "DEFLECTED"), Color("a8322b") if theirs else Color("b8801c"))
		"skill":
			var it: Dictionary = Skills.ALL[info.id]
			hud.shout(it, info.linked)
			effects.cast(info.id, who, "start", info)
		"skill_hit":
			effects.cast(info.id, who, "hit", info)
		"chain":
			hud.chain_moves(info)
		"style":
			hud.style_does(info)
		"refused":
			hud.refuse(info.id)
		"perfect_dodge":
			if not theirs:
				hud.callout("CLEAN DODGE", Color("37536b"))
		"heal":
			effects.burst(chest, Color("5d8a4c"), 12)
		"stagger":
			hitstop = 0.18
			camera.shake(0.3)
			effects.ring(chest)
			hud.callout(S.RIVAL_NAME + " STAGGERED" if theirs else "YOU ARE STAGGERED", Color("b8801c") if theirs else Color("a8322b"))
		"ko":
			hitstop = 0.35
			phase = Phase.OVER
			player_won = theirs
			over_time = 0.0
