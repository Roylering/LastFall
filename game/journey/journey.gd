extends Node3D
## Last Fall, from the village to the duel. He starts among the houses, walks through the forest, and the duel begins
## where he steps onto the duelling ground. The duel itself is main.tscn: nothing in it is changed here.

const Controls = preload("res://scripts/controls.gd")
const S = preload("res://scripts/settings.gd")
const Armory = preload("res://scripts/armory.gd")
const Wardrobe = preload("res://journey/wardrobe.gd")
const Loadout = preload("res://scripts/loadout.gd")
const Skills = preload("res://scripts/skills.gd")
const Soundscape = preload("res://journey/soundscape.gd")
const Wayfarer = preload("res://journey/wayfarer.gd")
const Breath = preload("res://journey/breath.gd")
const Graphics = preload("res://scripts/graphics.gd")
const Warmup = preload("res://journey/warmup.gd")
const Benchmark = preload("res://journey/benchmark.gd")

const START := Vector3(0.0, 0.0, 128.0)
const WALK := 1.7                # metres per second: a calm, long walk
const RUN := Armory.RUN           # sprinting; how long he can, says breath.gd
const WALK_STAIRS := 1.5         # one tread a step
const RUN_STAIRS := 3.7          # two treads a step
const TURN := 11.3               # how briskly he turns to a new direction
const TURN_MOST := 8.0           # radians per second
const STEEP := 0.80              # he does not climb ground steeper than this (metres up for each metre forward)
const RING := S.ARENA_RADIUS     # crossing this circle starts the duel

enum Stage { TITLE, ROAD, FACING, DUEL }      # FACING: they stand opposite each other until he is ready

@onready var world: Node3D = $World
@onready var duel: Node3D = $Duel
@onready var eye: Camera3D = $Eye
@onready var guide: CanvasLayer = $Guide

var stage := Stage.TITLE
var player: Node3D
var rival: Node3D
var velocity := Vector3.ZERO
var facing := 0.0
var aim := 0.0                   # the way he was last told to go; after a short tap he still finishes the turn
var spin := 0.0                  # radians per second
var pull := 0.0                  # metres per second, every second
var spot := Vector3.ZERO         # where he stands on the map; y is the ground under him
var walked := 0.0
var trunk: AnimatableBody3D      # the space he takes up
var paused := false
var use_input := true            # tests switch this off and call advance() themselves
var wish := Vector2.ZERO         # x = right, y = forward, seen from the camera
var hurry := false
var breath := Breath.new()
var wardrobe: CanvasLayer
var loadout: CanvasLayer         # the tree of his skills
var soundscape: Node3D

func _enter_tree() -> void:
	Controls.setup()
	_more_keys()
	$Duel/Arena.free()           # the bare practice ground; the duel is fought in the world now

func _ready() -> void:
	process_priority = 10        # after the duel and its camera
	player = duel.player
	rival = duel.rival
	duel.set_physics_process(false)
	duel.camera.set_process(false)
	duel.hud.visible = false
	var old: Node3D = player.model
	player.model = Wayfarer.new()
	player.model.setup(player, Color.WHITE, Color.WHITE, Color.WHITE, false)
	player.add_child(player.model)
	old.free()
	if use_input:
		Armory.remember()
		Skills.remember()
	player.wear(Armory.worn, Armory.style)
	trunk = AnimatableBody3D.new()
	trunk.sync_to_physics = false
	trunk.collision_mask = 5         # walls and posts
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.30
	capsule.height = 1.45
	shape.shape = capsule
	shape.position.y = 0.16 + 0.725
	trunk.add_child(shape)
	add_child(trunk)
	world.meet(player)
	eye.setup(self)
	guide.setup(self)
	wardrobe = Wardrobe.new()
	add_child(wardrobe)
	wardrobe.setup(self)
	loadout = Loadout.new()
	add_child(loadout)
	loadout.setup(self)
	soundscape = Soundscape.new()
	add_child(soundscape)
	soundscape.setup(self)
	to_village()
	if use_input:
		Graphics.remember()
		Graphics.apply(world)
	if DisplayServer.get_name() != "headless" and use_input:
		var warm := Warmup.new()
		add_child(warm)
		warm.setup(self)

func to_village() -> void:
	stage = Stage.TITLE
	duel.restart()
	duel.phase = duel.Phase.INTRO
	duel.set_physics_process(false)
	duel.hud.visible = false
	place(START, 0.0)
	eye.make_current()
	world.mood(spot, 1.0)
	world.look(eye.global_position, true)
	guide.title()

## Puts him somewhere on the road
func place(at: Vector3, face: float) -> void:
	spot = Vector3(at.x, world.slope(at.x, at.z), at.z)
	facing = face
	velocity = Vector3.ZERO
	aim = face
	spin = 0.0
	pull = 0.0
	breath.fill()
	player.position = spot
	player.rotation.y = facing
	trunk.position = spot
	player.model.start_roaming(world)
	eye.snap(facing)

func set_out() -> void:
	if stage == Stage.TITLE:
		stage = Stage.ROAD
		_hold_mouse(true)
		guide.road()

func feet_at() -> Vector3:
	return spot

func own_shapes() -> Array[RID]:
	return [trunk.get_rid()]

## He is busy with his clothes or his skills
func choosing() -> bool:
	return wardrobe.open or loadout.open

func hold_mouse() -> void:
	_hold_mouse(stage == Stage.ROAD and not paused and not loadout.open)

func _hold_mouse(on: bool) -> void:
	if use_input and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE

func _unhandled_input(e: InputEvent) -> void:
	if not use_input:
		return
	if e.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		pause(true)
	elif e.is_action_pressed("wardrobe") and stage in [Stage.ROAD, Stage.FACING]:
		wardrobe.show_it(true)
	elif e.is_action_pressed("tree") and stage in [Stage.ROAD, Stage.FACING]:
		loadout.show_it(true)
	elif e.is_action_pressed("measure") and not choosing():
		get_viewport().set_input_as_handled()
		var bench := Benchmark.new()
		add_child(bench)
		bench.setup(self)
	elif e.is_action_pressed("counter"):
		guide.counter = not guide.counter
	elif e.is_action_pressed("help") and stage != Stage.TITLE:
		get_viewport().set_input_as_handled()
		pause(true)                      # the keys are listed in the pause menu, so nothing ever covers the fight
	elif stage == Stage.TITLE and (e.is_action_pressed("start") or (e is InputEventMouseButton and e.pressed) or (e is InputEventJoypadButton and e.pressed)):
		set_out()
	elif stage == Stage.ROAD and e is InputEventMouseMotion and not paused and not choosing():
		eye.turn_by(e.screen_relative)

func pause(on: bool) -> void:
	paused = on
	get_tree().paused = on
	hold_mouse()
	guide.menu(on)

func _process(dt: float) -> void:
	if use_input:
		advance(minf(dt, 0.05))

## One step of the journey. Tests call this directly.
func advance(dt: float) -> void:
	if use_input:
		wish = Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_back", "move_forward")).limit_length(1.0)
		hurry = Input.is_action_pressed("run")
		if choosing():                   # he stands still while he changes
			wish = Vector2.ZERO
			hurry = false
	match stage:
		Stage.TITLE:
			pose_him(dt)
			eye.follow(dt)
			if use_input and wish.length() > 0.5:
				set_out()
		Stage.ROAD:
			_travel(dt)
			pose_him(dt)
			_watched_by_ganzo(dt)
			eye.follow(dt)
			if Vector2(spot.x, spot.z).length() < RING:
				_begin_duel()
		Stage.FACING, Stage.DUEL:
			if stage == Stage.FACING and use_input and not choosing() and Engine.get_process_frames() > maxi(wardrobe.closed, loadout.closed) + 1 and (Input.is_action_just_pressed("start") or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("guard") or Input.is_action_just_pressed("dodge")):
				strike_up()
			if not eye_done and eye.hand_over(dt, duel.camera):
				eye_done = true
				if wardrobe.open:
					wardrobe.before = duel.camera
				else:
					duel.camera.make_current()
	var from: Camera3D = eye if stage < Stage.FACING or not eye_done else duel.camera
	world.look(from.global_position)
	_wake_ganzo(from.global_position)
	world.mood(player.position, 1.0 - exp(-dt * 0.9))

var eye_done := false

# --- Walking ---

## Speed and direction both ease in and out: he has weight, but he answers at once.
func _travel(dt: float) -> void:
	var way := Vector3(wish.x, 0, -wish.y).rotated(Vector3.UP, eye.yaw)
	var strength := minf(wish.length(), 1.0)
	var pace := velocity.length()
	breath.wear(Armory.worn)
	var quick := breath.step(dt, hurry and strength > 0.15, pace)       # his running speed, or a jog when he is out of breath
	var goal: float = lerpf(WALK, WALK_STAIRS, player.model.climbing) * player.pace      # what he wears makes him slower or quicker
	if hurry:
		goal = lerpf(quick, minf(quick * 0.88, RUN_STAIRS * player.pace), player.model.climbing)
	if strength > 0.15:
		aim = atan2(-way.x, -way.z)
	var off := angle_difference(facing, aim)
	if strength > 0.15:
		goal *= strength * clampf(cos(off) * 1.25, 0.0, 1.0)      # he turns first, then goes
	else:
		goal = 0.0
	# Two springs without any bounce, worked out exactly so that the frame rate makes no difference
	var brisk := minf(player.pace, 1.0)                  # heavy armor turns slower; light clothes do not spin him faster than his feet can follow
	var turned := _ease(-off, spin, TURN * brisk, dt)
	var most: float = TURN_MOST * brisk * dt
	var by := clampf(turned.x + off, -most, most)
	spin = clampf(turned.y, -TURN_MOST * brisk, TURN_MOST * brisk)
	facing = wrapf(facing + by, -PI, PI)
	var eased := _ease(pace - goal, pull, lerpf(10.0, 6.0, smoothstep(WALK, RUN, maxf(pace, goal) / player.pace)) * minf(player.pace, 1.0), dt)
	pace = maxf(goal + eased.x, 0.0)
	pull = eased.y
	if goal == 0.0 and pace < 0.03:
		pace = 0.0
		pull = 0.0
	var ahead := Vector3(-sin(facing), 0, -cos(facing))
	var before := spot
	_move(ahead * pace * dt)
	var gone := spot - before
	gone.y = 0.0
	velocity = ahead * minf(pace, gone.length() / maxf(dt, 0.0001) + 0.4) if pace > 0.0 else Vector3.ZERO
	walked += gone.length()
	player.position = Vector3(spot.x, player.position.y, spot.z)
	player.rotation.y = facing
	var m: Node3D = player.model
	m.quickness = player.pace
	m.winded = breath.winded()
	# When a wall stops him at once, his legs and arms still need a moment to come to rest
	m.speed = maxf(gone.length() / maxf(dt, 0.0001), m.speed - 25.0 * dt)
	m.heading = gone.normalized() if gone.length() > 0.0001 else ahead
	m.turning = spin

## A spring that never swings over: how far off it still is after dt, and how fast it moves
func _ease(off: float, rate: float, stiff: float, dt: float) -> Vector2:
	var c := rate + stiff * off
	var fade := exp(-stiff * dt)
	return Vector2((off + c * dt) * fade, (rate - stiff * c * dt) * fade)

## He is moved first and posed afterwards, in the same frame; the other way round his legs come one frame late
func pose_him(dt: float) -> void:
	if player.model.roaming:
		player.model._process(dt)

## Slides along whatever is in the way and does not climb steep banks
func _move(step: Vector3) -> void:
	for i in 4:
		if step.length() < 0.00005:
			break
		step = _not_up_a_bank(step)
		var hit := trunk.move_and_collide(step, false, 0.004, true)
		if hit == null:
			break
		var wall := hit.get_normal()
		wall.y = 0.0
		if wall.length() < 0.05:            # it lies under him: push him off its middle
			wall = trunk.position - hit.get_position()
			wall.y = 0.0
		wall = wall.normalized()
		step = hit.get_remainder()
		step.y = 0.0
		step -= wall * minf(step.dot(wall), 0.0)
		trunk.position += wall * 0.0015
	var p: Vector3 = world.keep_in(trunk.position)
	spot = Vector3(p.x, world.slope(p.x, p.z), p.z)       # body and camera glide over stairs; the feet find the steps
	trunk.position = spot

func _not_up_a_bank(step: Vector3) -> Vector3:
	var p := trunk.position
	var e := 0.35
	var up := Vector3(world.soil(p.x + e, p.z) - world.soil(p.x - e, p.z), 0, world.soil(p.x, p.z + e) - world.soil(p.x, p.z - e)) / (2.0 * e)
	var steep := up.length()
	if steep < STEEP or step.dot(up) <= 0.0:
		return step
	if absf(world.height(p.x, p.z) - world.soil(p.x, p.z)) > 0.01:      # on a laid step
		return step
	var uphill := up / steep
	return step - uphill * step.dot(uphill) * smoothstep(STEEP, STEEP + 0.15, steep)

# --- The duel ---

## As long as his yard is not drawn (world.gd, look), Ganzo is not drawn or moved either
func _wake_ganzo(from: Vector3) -> void:
	var near: bool = world.yard_seen(from)
	if rival.visible != near:
		rival.visible = near
		rival.model.set_process(near)

## He sees you coming, and turns to you
func _watched_by_ganzo(dt: float) -> void:
	var gap := player.position - rival.position
	gap.y = 0.0
	if gap.length() < 24.0:
		rival.rotation.y = rotate_toward(rival.rotation.y, atan2(-gap.x, -gap.z), dt * 1.4)

func _begin_duel() -> void:
	_wake_ganzo(Vector3.ZERO)
	stage = Stage.FACING
	eye_done = false
	eye.blend = -1.0
	var his: Vector3 = rival.position
	var his_turn: float = rival.rotation.y
	var mine := Vector3(spot.x, 0, spot.z)
	player.model.stop_roaming()
	duel.restart()
	player.position = mine               # restart puts both on their marks; here they stay where they are
	player.rotation.y = facing
	player.model.last_pos = mine
	rival.position = his
	rival.rotation.y = his_turn
	rival.model.last_pos = his
	duel.camera.snap()
	duel.camera.set_process(true)
	_hold_mouse(false)
	guide.facing()

## He is ready: the fight begins
func strike_up() -> void:
	stage = Stage.DUEL
	duel.hud.visible = true
	duel.hud.begins()
	duel.hud.callout("BEGIN", Color("221d1a"))
	duel.set_physics_process(use_input)
	guide.fight()

func _more_keys() -> void:
	for k in [["run", [KEY_SHIFT], JOY_BUTTON_LEFT_STICK], ["menu", [KEY_ESCAPE], -1], ["counter", [KEY_F3], -1], ["measure", [KEY_F4], -1], ["help", [KEY_H], -1], ["wardrobe", [KEY_C], JOY_BUTTON_DPAD_UP], ["other_style", [KEY_X], JOY_BUTTON_Y], ["tree", [KEY_T], JOY_BUTTON_DPAD_DOWN]]:
		if InputMap.has_action(k[0]):
			continue
		InputMap.add_action(k[0])
		for key in k[1]:
			var e := InputEventKey.new()
			e.physical_keycode = key
			InputMap.action_add_event(k[0], e)
		if k[2] >= 0:
			var b := InputEventJoypadButton.new()
			b.button_index = k[2]
			InputMap.action_add_event(k[0], b)
