extends Node3D
## Placeholder body made of simple shapes, posed by code. Replace this file's shapes with a real model later.

const Kit = preload("res://scripts/draw_kit.gd")

# Pose = [torso turn, lean forward, sword arm lift, sword arm turn, wrist, other arm lift, crouch]
const POSES := {
	"idle": [-18, 6, 42, -10, 62, 25, 0.05],
	"slash_a": [-50, 0, 88, -85, 15, 20, 0.08], "slash_b": [40, 14, 82, 75, 5, -20, 0.10],
	"backslash_a": [45, 4, 85, 80, 15, 10, 0.08], "backslash_b": [-45, 12, 85, -80, 5, -20, 0.10],
	"overhead_a": [-15, -14, 185, 0, 35, 60, 0.0], "overhead_b": [8, 28, 55, 5, 10, -25, 0.18],
	"thrust_a": [-60, 4, 40, -20, 50, 60, 0.15], "thrust_b": [35, 24, 90, 5, 0, -40, 0.16],
	"sweep_a": [-95, 10, 70, -70, 5, 50, 0.22], "sweep_b": [100, 10, 75, 85, 5, -40, 0.22],
	"guard": [10, 0, 78, 38, 88, 60, 0.12],
	"parry": [-25, -4, 105, -45, 55, 40, 0.05],
	"item": [0, -8, 20, -10, 60, 150, 0.0],
	"hit": [25, -22, 30, -40, 30, 40, 0.08],
	"parried": [-55, -26, 130, -95, 40, 70, 0.05],
	"staggered": [0, 42, 12, 0, 12, 8, 0.38],
	"dodge": [0, 24, 30, -30, 60, 30, 0.25],
}

var fighter: Node3D
var pose: Array = []
var hips: Node3D
var torso: Node3D
var arm_r: Node3D
var arm_l: Node3D
var hand: Node3D
var leg_r: Node3D
var leg_l: Node3D
var cape: Node3D
var glint: MeshInstance3D
var blade: MeshInstance3D
var painted: Array = []
var last_glow := Color(-1, 0, 0)
var glowing := -1               # how many parts know it
var last_pos := Vector3.ZERO
var stride := 0.0
var parry_flash := 0.0
var was_parries := 0
var fall := 0.0

func setup(owner_: Node3D, cloth: Color, armor: Color, trim: Color, crest: bool) -> void:
	fighter = owner_
	pose = POSES.idle.duplicate()
	var skin := Color("d9b391")
	hips = _pivot(self, Vector3(0, 0.95, 0))
	leg_r = _leg(0.14, armor, cloth)
	leg_l = _leg(-0.14, armor, cloth)
	torso = _pivot(hips, Vector3.ZERO)
	_add(torso, Kit.tube(0.27, 0.36, 0.42, cloth), Vector3(0, -0.10, 0))
	_add(torso, Kit.tube(0.29, 0.21, 0.52, armor), Vector3(0, 0.32, 0))
	_add(torso, Kit.tube(0.245, 0.245, 0.09, trim), Vector3(0, 0.09, 0))
	_add(torso, Kit.ball(0.17, skin), Vector3(0, 0.80, 0))
	_add(torso, Kit.ball(0.195, armor), Vector3(0, 0.85, 0.03))
	_add(torso, Kit.box(Vector3(0.25, 0.045, 0.06), Color("221d1a"), 0.0), Vector3(0, 0.81, -0.165))
	if crest:
		_add(torso, Kit.box(Vector3(0.05, 0.22, 0.42), trim), Vector3(0, 1.06, 0.06))
	else:
		_add(torso, Kit.tube(0.20, 0.27, 0.16, cloth), Vector3(0, 0.61, 0.02))
	for x in [-0.33, 0.33]:
		_add(torso, Kit.ball(0.14, trim if crest else armor), Vector3(x, 0.52, 0))
	cape = _pivot(torso, Vector3(0, 0.55, 0.24))
	var cloak := Kit.tube(0.17, 0.34, 0.80 if crest else 1.0, cloth.darkened(0.2))
	cloak.scale.z = 0.22
	_add(cape, cloak, Vector3(0, -0.45, 0.02))
	arm_r = _arm(0.34, cloth, armor)
	arm_l = _arm(-0.34, cloth, armor)
	hand = _pivot(arm_r, Vector3(0, -0.62, 0))
	_add(hand, Kit.tube(0.028, 0.028, 0.24, Color("4a3728"), 0.012), Vector3(0, 0.02, 0))
	_add(hand, Kit.box(Vector3(0.26, 0.05, 0.07), trim, 0.014), Vector3(0, -0.12, 0))
	blade = Kit.box(Vector3(0.075, 1.15, 0.025), Color("e8ebec"), 0.016)
	_add(hand, blade, Vector3(0, -0.72, 0))
	_make_glint(hand, Vector3(0, -1.25, 0))

## The flash on the weapon that warns of a hit.
func _make_glint(parent: Node3D, at: Vector3) -> void:
	glint = MeshInstance3D.new()
	var star := SurfaceTool.new()       # a four-pointed star that always faces you
	star.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		for q in [Vector2.ZERO, _star(i + 1), _star(i)]:
			star.add_vertex(Vector3(q.x, q.y, 0))
	glint.mesh = star.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = true
	glint.material_override = mat
	glint.visible = false
	glint.position = at
	parent.add_child(glint)

static func _star(i: int) -> Vector2:
	return Vector2.from_angle(i * PI / 4.0) * (0.42 if i % 2 == 0 else 0.075)

func _pivot(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	return n

func _add(parent: Node3D, node: MeshInstance3D, at: Vector3) -> void:
	node.position = at
	parent.add_child(node)
	if node.mesh.surface_get_material(0) is ShaderMaterial:
		painted.append(node.mesh.surface_get_material(0))

func _leg(x: float, armor: Color, cloth: Color) -> Node3D:
	var p := _pivot(self, Vector3(x, 0.92, 0))
	_add(p, Kit.capsule(0.105, 0.55, cloth.darkened(0.35)), Vector3(0, -0.24, 0))
	_add(p, Kit.capsule(0.095, 0.52, armor), Vector3(0, -0.64, 0))
	_add(p, Kit.box(Vector3(0.15, 0.09, 0.28), armor.darkened(0.3)), Vector3(0, -0.87, -0.05))
	return p

func _arm(x: float, cloth: Color, armor: Color) -> Node3D:
	var p := _pivot(torso, Vector3(x, 0.50, 0))
	_add(p, Kit.capsule(0.08, 0.38, cloth), Vector3(0, -0.17, 0))
	_add(p, Kit.capsule(0.075, 0.36, armor), Vector3(0, -0.45, 0))
	_add(p, Kit.ball(0.075, Color("4a3728")), Vector3(0, -0.62, 0))
	return p

func _process(dt: float) -> void:
	if fighter.duel == null:
		return
	if fighter.duel.phase == fighter.duel.Phase.CALM:
		dt *= fighter.S.PAUSE_TIME_SCALE
	var st = fighter.State
	var speed := 14.0
	var want := "idle"
	var warn := 99.0
	parry_flash = maxf(parry_flash - dt, 0.0)
	if fighter.stats.parries > was_parries:
		parry_flash = 0.28
	was_parries = fighter.stats.parries
	match fighter.state:
		st.IDLE:
			if parry_flash > 0.0:
				want = "parry"
				speed = 40.0
		st.GUARD:
			want = "guard"
			speed = 30.0
		st.ATTACK:
			var m: Dictionary = fighter.move
			warn = fighter.time_to_hit()
			if fighter.t < m.windup - 0.05:
				want = m.pose + "_a"
				speed = clampf(4.0 / m.windup, 8.0, 24.0)
			else:
				want = m.pose + "_b"
				speed = 30.0 if fighter.t < m.windup + m.active + 0.1 else 8.0
		st.ITEM: want = "item"
		st.DODGE: want = "dodge"
		st.HIT:
			want = "hit"
			speed = 26.0
		st.PARRIED:
			want = "parried"
			speed = 26.0
		st.STAGGERED: want = "staggered"
	_blend(want, clampf(dt * speed, 0.0, 1.0))
	fall = move_toward(fall, 1.0 if fighter.state == st.KO else 0.0, dt * (2.2 if fighter.state == st.KO else 20.0))
	_apply_pose(dt)
	_tell(warn)

func _blend(want: String, k: float) -> void:
	var target: Array = POSES[want]
	for i in pose.size():
		pose[i] = lerpf(pose[i], target[i], k)

func _apply_pose(dt: float) -> void:
	var travelled := fighter.position - last_pos
	last_pos = fighter.position
	var pace := clampf(travelled.length() / maxf(dt, 0.001) / 4.0, 0.0, 1.0)
	stride += travelled.length() * 3.2
	var breathe := sin(Time.get_ticks_msec() * 0.0025) * 0.012 if dt > 0.0 else 0.0
	torso.rotation_degrees = Vector3(-pose[1], pose[0], 0)
	arm_r.rotation_degrees = Vector3(pose[2], pose[3], 0)
	hand.rotation_degrees.x = pose[4]
	arm_l.rotation_degrees = Vector3(pose[5], 12, 0)
	hips.position.y = 0.95 - pose[6] + breathe
	var step := sin(stride) * 32.0 * pace
	var wide: float = pose[6] * 90.0
	leg_r.rotation_degrees = Vector3(step - wide, 0, 4)
	leg_l.rotation_degrees = Vector3(-step + wide, 0, -4)
	leg_r.position.y = 0.92 - pose[6] * 0.35
	leg_l.position.y = 0.92 - pose[6] * 0.35
	cape.rotation_degrees.x = -8.0 - pace * 24.0 + pose[1] * 0.5
	var drop := ease(fall, 2.2)
	rotation_degrees.x = 88.0 * drop
	position.y = 0.16 * drop

## The warning before an attack lands. Gold: guard or parry. Red: dodge.
func _tell(warn: float) -> void:
	var st = fighter.State
	var is_rival: bool = fighter == fighter.duel.rival
	var red: bool = fighter.state == st.ATTACK and fighter.move.has("red")
	glint.visible = is_rival and warn < 0.26 and warn > 0.0
	if glint.visible:
		var c := Color("ff2a1a") if red else Color("ffd34d")
		glint.material_override.albedo_color = c
		glint.scale = Vector3.ONE * (0.5 + 1.1 * sin(PI * clampf(warn / 0.26, 0.0, 1.0)))
	var glow := Color.BLACK
	if is_rival and red and warn < 90.0:
		glow = Color(0.45, 0.02, 0.0)
	elif fighter.state == st.STAGGERED:
		glow = Color(0.25, 0.17, 0.0) * (0.6 + 0.4 * sin(fighter.t * 14.0))
	elif fighter.state == st.HIT and fighter.t < 0.09:
		glow = Color(0.5, 0.45, 0.4)
	if glow != last_glow or painted.size() != glowing:
		last_glow = glow
		glowing = painted.size()
		for m in painted:
			m.set_shader_parameter("glow", glow)
