extends Node3D
## The shiba and the deer. Models by Quaternius (CC0), rounded off and repainted: tools/world_builder/animals.py

@export var kind := "shiba"
@export var stroked := false                      # stands still while a hand is on its back
@export var flees_to := PackedVector2Array()      # where a deer runs when he comes close
const SIZE := {"shiba": 0.20, "deer": 0.28}
const SHY := 8.5                    # metres
const STRIDE := 2.86                # metres per second at which its planted hooves stand still (measured by tests/stride.gd)
const HASTE := 1.65                 # it gallops this much faster than the recorded move

var stranger: Node3D
var world: Node3D
var player: AnimationPlayer
var step := 0
var running := false
var calm := 0.0
var speed := 0.0

func _ready() -> void:
	var model: Node3D = load("res://world/animals/%s.glb" % kind).instantiate()
	model.scale = Vector3.ONE * SIZE[kind]
	add_child(model)
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var mat: ShaderMaterial = load("res://world/look/cloth.tres").duplicate()
		var ink: ShaderMaterial = mat.next_pass.duplicate()
		ink.set_shader_parameter("width", 0.0052 / SIZE[kind] / 100.0)
		mat.next_pass = ink
		m.material_override = mat
	player = model.find_children("*", "AnimationPlayer", true, false)[0]
	for id in player.get_animation_list():
		player.get_animation(id).loop_mode = Animation.LOOP_LINEAR
	_rest()

func _rest() -> void:
	calm = randf_range(3.0, 7.0)
	if stroked:
		player.play("Idle", 0.5)
		player.speed_scale = 0.6
		return
	player.play(["Idle", "Idle_2"].pick_random() if kind == "shiba" else ["Eating", "Eating", "Idle"].pick_random(), 0.5)

func _process(dt: float) -> void:
	live(dt)

func live(dt: float) -> void:
	if running:
		var goal := flees_to[step]
		var gap := goal - Vector2(position.x, position.z)
		speed = move_toward(speed, STRIDE * HASTE, dt * 11.0)
		player.speed_scale = speed / STRIDE
		if gap.length() < speed * dt + 0.1:
			step += 1
			running = false
			speed = 0.0
			player.speed_scale = 1.0
			player.play("Idle", 0.3)
			calm = 4.0
			return
		rotation.y = lerp_angle(rotation.y, atan2(gap.x, gap.y), 1.0 - exp(-dt * 7.0))
		var ahead := Vector2(sin(rotation.y), cos(rotation.y)) * speed * dt
		position.x += ahead.x
		position.z += ahead.y
		if world:
			position.y = world.height(position.x, position.z)
		return
	calm -= dt
	if calm <= 0.0:
		_rest()
	if step < flees_to.size() and stranger and stranger.is_inside_tree() and stranger.global_position.distance_to(global_position) < SHY:
		running = true
		player.play("Gallop", 0.15)
