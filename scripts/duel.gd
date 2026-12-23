extends Node3D
## Runs the match: start, fight, pause and queue, win or lose.

const S = preload("res://scripts/settings.gd")
const Controls = preload("res://scripts/controls.gd")
const Sounds = preload("res://scripts/sounds.gd")
const Effects = preload("res://scripts/effects.gd")

enum Phase { INTRO, FIGHT, PLANNING, OVER }

@onready var player = $Player
@onready var rival = $Rival
@onready var hud = $HUD
@onready var camera = $Camera

var phase: Phase = Phase.INTRO
var plan: Array = []
var hitstop := 0.0
var clock := 0.0
var over_time := 0.0
var player_won := false
var event_counts := {}
var sounds: Node
var effects: Node3D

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
	player.reset(Vector3(0, 0, 3.5))
	rival.reset(Vector3(0, 0, -3.5))
	player.face_opponent(1.0)
	plan.clear()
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
			if Input.is_action_just_pressed("pause_queue"):
				open_plan()
			else:
				step(dt)
		Phase.PLANNING:
			for i in S.COMMANDS.size():
				if Input.is_action_just_pressed("command_%d" % (i + 1)):
					add_command(S.COMMANDS[i])
			if Input.is_action_just_pressed("undo"):
				undo_command()
			if Input.is_action_just_pressed("pause_queue") or Input.is_action_just_pressed("start"):
				release_plan()
			elif S.PAUSE_TIME_SCALE > 0.0:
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
	player.tick(dt)
	rival.tick(dt)
	_keep_apart()

func _keep_apart() -> void:
	var gap: Vector3 = rival.position - player.position
	gap.y = 0.0
	if gap.length() < 1.1:
		var push := gap.normalized() if gap.length() > 0.01 else Vector3.FORWARD
		push *= (1.1 - gap.length()) * 0.5
		player.position -= push
		rival.position += push
	for f in [player, rival]:
		f.position.y = 0.0
		f.position = f.position.limit_length(S.ARENA_RADIUS)

# --- Pause and queue ---

func open_plan() -> void:
	if player.state in [player.State.STAGGERED, player.State.KO] or player.running_queue:
		return
	if player.segments() < 1:
		hud.callout("NEED 1 GAUGE SEGMENT", Color("7a6a55"))
		return
	plan.clear()
	phase = Phase.PLANNING
	sounds.play("pause")

func can_add(id: String) -> bool:
	if plan.size() >= mini(S.QUEUE_SIZE, player.segments()):
		return false
	return id != "potion" or plan.count("potion") < player.potions

func add_command(id: String) -> void:
	if phase == Phase.PLANNING and can_add(id):
		plan.append(id)
		sounds.play("select")

func undo_command() -> void:
	plan.pop_back()

func release_plan() -> void:
	if phase != Phase.PLANNING:
		return
	phase = Phase.FIGHT
	player.guard_held = false
	player.attack_buffer = 0.0
	player.dodge_buffer = 0.0
	player.release_queue(plan)
	plan.clear()
	sounds.play("release")

# --- Feedback: everything the fighters report ends up here ---

func on_event(kind: String, who: Node3D, info: Dictionary) -> void:
	var key := "%s_%s" % ["player" if who == player else "rival", kind]
	event_counts[key] = event_counts.get(key, 0) + 1
	var chest: Vector3 = who.position + Vector3(0, 1.3, 0)
	var clash: Vector3 = chest + who.to_opponent() * 0.7
	var theirs: bool = who == rival
	match kind:
		"move":
			if S.COMMANDS.has(info.id) and theirs:
				hud.callout("RIVAL: " + S.MOVES[info.id].name.to_upper(), Color("a8322b"))
		"hit":
			hitstop = 0.10 if info.heavy or info.riposte else 0.05
			camera.shake(0.22 if info.heavy else 0.10)
			effects.burst(chest, Color("a8322b"), 10)
			hud.number(chest, info.damage, info.riposte)
			sounds.play("heavy" if info.heavy else "hit")
			if info.riposte:
				hud.callout("RIPOSTE", Color("b8801c"))
		"guard":
			hitstop = 0.03
			effects.burst(clash, Color("8b8172"), 5)
			sounds.play("guard")
		"parry":
			hitstop = 0.16
			camera.shake(0.16)
			effects.burst(clash, Color("f2b632"), 18)
			effects.ring(clash)
			hud.callout("RIVAL PARRIED YOU" if theirs else "PARRY", Color("a8322b") if theirs else Color("b8801c"))
			sounds.play("parry")
		"perfect_dodge":
			if not theirs:
				hud.callout("CLEAN DODGE", Color("37536b"))
		"heal":
			effects.burst(chest, Color("5d8a4c"), 12)
			sounds.play("heal")
		"stagger":
			hitstop = 0.18
			camera.shake(0.3)
			effects.ring(chest)
			hud.callout("RIVAL STAGGERED" if theirs else "YOU ARE STAGGERED", Color("b8801c") if theirs else Color("a8322b"))
			sounds.play("heavy")
		"ko":
			hitstop = 0.35
			phase = Phase.OVER
			player_won = theirs
			over_time = 0.0
