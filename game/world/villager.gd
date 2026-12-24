extends Node3D
## Someone who lives in the village. They keep to their work, and look up when the forgotten soldier passes.

@export var who := ""
@export var head_rest := 0.0        # degrees: how far the head is bowed over the work
@export var hip := Vector3.ZERO
@export var limbs := {}             # r and l: where the shoulder is, how long upper arm and forearm are, size of the hand
const SEES := 7.0                   # metres
const BACK := [[-0.12, 0.45], [0.0, 0.45], [0.05, 0.45], [0.10, 0.46], [0.15, 0.475]]      # height of the dog's back along its body (measured)

var t := 0.0
var work := 1.0                     # 1 = busy, 0 = stopped to look
var yaw := 0.0
var pitch := 0.0
var watched := 0.0                  # how long they have been looking
var puffing := 0.0                  # old man: 1 = the pipe is at his lips
var stranger: Node3D                # the ronin
var friend: Node3D                  # the dog the child strokes
var strain := {}                    # for the tests: how far each wrist bends, and whether an arm is too short
var puff: MeshInstance3D
@onready var base: Node3D = $Base
@onready var top: Node3D = $Top
@onready var head: Node3D = $Top/Head
@onready var tool: Node3D = get_node_or_null("Tool")
@onready var open_eyes: Node3D = get_node_or_null("Top/Head/Look")
@onready var shut_eyes: Node3D = get_node_or_null("Top/Head/Work")

func _ready() -> void:
	t = randf() * 6.0
	pitch = head_rest
	if who == "old_man":
		puff = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.20, 1.2)
		q.center_offset = Vector3(0, 0.58, 0)
		puff.mesh = q
		var m := ShaderMaterial.new()
		m.shader = load("res://world/look/smoke.gdshader")
		m.set_shader_parameter("strength", 0.36)
		m.set_shader_parameter("wind", global_basis * Vector3(-0.62, 0, 0.30))      # drifts away from his face
		puff.material_override = m
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(puff)

func _process(dt: float) -> void:
	live(dt)

func live(dt: float) -> void:
	t += dt * lerpf(0.15, 1.0, work)
	# Do they notice him? A look, then back to work: nobody knows him any more.
	var want_yaw := 0.0
	var want_pitch := head_rest
	var sees := false
	if stranger and stranger.is_inside_tree():
		var to: Vector3 = global_transform.affine_inverse() * (stranger.global_position + Vector3(0, 1.55, 0)) - (top.position + top.basis * head.position)
		var side := atan2(to.x, to.z)
		if to.length() < SEES and absf(side) < 1.75:
			watched += dt
			sees = watched < 5.0
			if sees:
				want_yaw = clampf(rad_to_deg(side), -68.0, 68.0)
				want_pitch = clampf(-rad_to_deg(atan2(to.y - 0.12, Vector2(to.x, to.z).length())), -28.0, 22.0)
		else:
			watched = maxf(watched - dt * 0.5, 0.0)
	if who == "old_man":            # the pipe leaves his lips before he turns his head
		var c := fposmod(t, 11.0)
		puffing = move_toward(puffing, 1.0 if c > 5.0 and c < 9.5 and not sees else 0.0, dt / (0.5 if sees else 1.1))
		if puffing > 0.35:
			want_yaw = 0.0
			want_pitch = head_rest
	if who == "child" and not sees:
		want_yaw = 24.0             # her eyes are on the dog's face
	yaw = lerpf(yaw, want_yaw, 1.0 - exp(-dt * 3.2))
	pitch = lerpf(pitch, want_pitch, 1.0 - exp(-dt * 3.2))
	work = move_toward(work, 0.0 if sees and who in ["woman", "farmer"] else 1.0, dt * 1.6)
	if open_eyes:
		var up := sees and absf(yaw - want_yaw) < 25.0 and puffing < 0.35
		open_eyes.visible = up or (open_eyes.visible and sees)
		shut_eyes.visible = not open_eyes.visible
	var breath := sin(t * 1.7)
	match who:
		"woman": _sweep(breath)
		"farmer": _hoe(breath)
		"old_man": _smoke(breath)
		"child": _stroke(breath)

func _body(bent: float, turned: float, shift: Vector3, leaning := 0.0) -> void:
	top.position = hip + shift
	top.rotation_degrees = Vector3(bent, turned, leaning)
	base.transform = Transform3D(Basis(Vector3.RIGHT, Vector3(shift.x, hip.y + shift.y, shift.z) / hip.y, Vector3.BACK), Vector3.ZERO)      # the feet stay where they are
	head.rotation_degrees = Vector3(pitch - bent * 0.5 + sin(t * 0.7) * 1.2, yaw - turned * 0.6 + sin(t * 0.43) * 3.0 * work, -leaning * 0.6)

## Pushes the leaves to her left with a long stroke, lifts the broom a little and brings it back
func _sweep(breath: float) -> void:
	var u := fposmod(t, 2.5) / 2.5
	var push := smoothstep(0.0, 0.46, u) if u < 0.5 else 1.0 - smoothstep(0.54, 0.98, u)
	var side := (push * 2.0 - 1.0) * lerpf(0.25, 1.0, work)
	var lift := maxf(sin((u - 0.52) / 0.46 * PI), 0.0) if u > 0.52 and u < 0.98 else 0.0
	_body(breath * 0.5 + 3.0 + side * 2.5, side * 11.0, Vector3(side * 0.045, -0.012 * absf(side), 0.01 + side * 0.012), -side * 2.0)
	var foot := Vector3(0.10 + side * 0.26, 0.012 + lift * 0.055 * work, 0.66 + 0.05 * side - 0.05 * side * side)
	var grip := Vector3(-0.075 + side * 0.055, 1.165, 0.395)
	var up := (grip - foot).normalized()
	var wide := Vector3.RIGHT.rotated(Vector3.UP, side * 0.35)
	wide = (wide - up * wide.dot(up)).normalized()
	tool.transform = Transform3D(Basis(wide, up, wide.cross(up)), foot)
	_reach("r", foot + up * 1.19, up, Vector3(-1, -0.75, -0.25))
	_reach("l", foot + up * 0.92, up, Vector3(1, -0.8, -0.35))

## Lifts the hoe with bent elbows, lets it fall, the knees give, he pulls the earth toward him
func _hoe(breath: float) -> void:
	var u := fposmod(t, 3.1) / 3.1
	var lift := 0.0
	if u < 0.42:
		lift = smoothstep(0.0, 0.40, u)
	elif u < 0.53:
		lift = 1.0 - pow((u - 0.42) / 0.11, 2.0)
	lift *= work
	var hit := (smoothstep(0.47, 0.54, u) * (1.0 - smoothstep(0.62, 0.92, u))) * work
	var pull := smoothstep(0.60, 0.78, u) * (1.0 - smoothstep(0.84, 1.0, u)) * work
	_body(5.0 - 18.0 * lift + 4.0 * hit - 4.0 * pull + breath * 0.4, 5.0 * lift - 3.0 * hit, Vector3(0.0, -0.012 - 0.040 * hit, 0.03 * hit - 0.035 * lift - 0.06 * pull))
	var low := Vector3(0.045, -0.715, 0.69).normalized()
	var high := Vector3(0.02, 0.87, 0.49).normalized()
	var way := low.slerp(high, lift)
	var rear := Vector3(-0.020, 1.005, 0.395).lerp(Vector3(-0.075, 1.13, 0.36), lift) + Vector3(0, 0.02, -0.07) * sin(lift * PI) + Vector3(-0.02, 0.0, -0.05) * pull
	var x := Vector3.RIGHT
	x = (x - way * x.dot(way)).normalized()
	tool.transform = Transform3D(Basis(x, way.cross(x), way), rear)
	_reach("r", rear, way, Vector3(-1, -0.55, -0.45))
	_reach("l", rear + way * lerpf(0.175, 0.24, lift), way, Vector3(1, -0.65, -0.25).lerp(Vector3(1, 0.05, 0.1), 1.0 - lift))

func _smoke(breath: float) -> void:
	var near := smoothstep(0.0, 1.0, puffing)
	_body(breath * 0.6 + near * 1.5, sin(t * 0.31) * 3.0 * (1.0 - near), Vector3.ZERO)
	var lips := top.transform * (head.transform * Vector3(0.0, 0.0665, 0.1120))
	var out := Vector3(-0.30, -0.34, 0.89).normalized()
	var held := Vector3(-0.10, 0.835, 0.40) + Vector3(0, breath * 0.003, 0)
	var held_out := Vector3(-0.50, 0.22, 0.84).normalized()
	var way := held_out.slerp(out, near)
	var grip := held.lerp(lips + out * 0.125, near) + Vector3(-0.02, 0, 0.05) * sin(near * PI)
	var x := Vector3.UP.cross(-way).normalized()
	tool.transform = Transform3D(Basis(x, (-way).cross(x), -way), grip - way * 0.125)
	_reach("r", grip, -way, Vector3(-1, -0.8, 0.0))
	_reach("l", Vector3(0.118, 0.655, 0.335), Vector3(-1, 0.0, -0.30).normalized(), Vector3(1, -0.3, -0.5))
	puff.position = tool.transform * Vector3(0, 0.03, -0.272)

func _stroke(breath: float) -> void:
	_body(breath * 0.6 + 2.0, 0.0, Vector3.ZERO)
	var dog := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-0.13, 0, 0.385))
	if friend:
		dog = global_transform.affine_inverse() * friend.global_transform
	var u := fposmod(t, 2.8) / 2.8
	var down := smoothstep(0.0, 0.62, u) if u < 0.64 else 1.0 - smoothstep(0.66, 0.98, u)
	var z := lerpf(0.125, -0.085, down)
	var y := 0.0
	for i in BACK.size() - 1:
		if z >= BACK[i][0] and z <= BACK[i + 1][0]:
			y = remap(z, BACK[i][0], BACK[i + 1][0], BACK[i][1], BACK[i + 1][1])
	y += 0.03 * maxf(sin((u - 0.65) / 0.33 * PI), 0.0) if u > 0.65 and u < 0.98 else 0.0
	_lay("r", dog * Vector3(0, y, z), Vector3(-1, -0.5, -0.2))
	_reach("l", Vector3(0.100, 0.408, 0.190), Vector3(-1, 0.05, -0.25).normalized(), Vector3(1, -0.4, -0.4))

# ---------- arms ----------
## A hand closed round a handle: thumb points along `thumb`. It turns round the handle until the wrist is as straight as it can be.
func _reach(h: String, grip: Vector3, thumb: Vector3, pole: Vector3) -> void:
	var k: float = limbs[h].k
	var wrist := Vector3(-0.092, -0.0215 * (1.0 if h == "r" else -1.0), 0) * k
	var way := grip - _shoulder(h)
	var b := Basis()
	for i in 5:
		way = way.normalized()
		var x := (way - thumb * way.dot(thumb)).normalized()
		var tilt := clampf(asin(clampf(way.dot(thumb), -1, 1)) * 0.7, -0.36, 0.36)
		b.x = x * cos(tilt) + thumb * sin(tilt)
		b.z = thumb * cos(tilt) - x * sin(tilt)
		b.y = b.z.cross(b.x)
		way = _arm(h, grip + b * wrist, pole)
	get_node("Hand" + h.to_upper()).transform = Transform3D(b, grip)
	strain[h] = [rad_to_deg(way.angle_to(b.x)), strain[h][1]]

## An open hand laid flat on something
func _lay(h: String, at: Vector3, pole: Vector3) -> void:
	var k: float = limbs[h].k
	var way := at - _shoulder(h)
	var b := Basis()
	for i in 5:
		b.x = Vector3(way.x, way.y * 0.35, way.z).normalized()
		b.z = b.x.cross(Vector3.UP).normalized()
		b.y = b.z.cross(b.x)
		way = _arm(h, at + b * (Vector3(-0.075, 0.026, 0) * k), pole)
	get_node("Hand" + h.to_upper()).transform = Transform3D(b, at)
	strain[h] = [rad_to_deg(way.angle_to(b.x)), strain[h][1]]

func _shoulder(h: String) -> Vector3:
	return top.transform * (limbs[h].s - hip)

func _arm(h: String, wrist: Vector3, pole: Vector3) -> Vector3:
	var s := _shoulder(h)
	var a: float = limbs[h].a
	var c: float = limbs[h].b
	var gap := s.distance_to(wrist)
	var d := minf(gap, (a + c) * 0.998)
	var u := (wrist - s) / gap
	var out := (pole - u * pole.dot(u)).normalized()
	var x := (a * a - c * c + d * d) / (2.0 * d)
	var elbow := s + u * x + out * sqrt(maxf(a * a - x * x, 0.0))
	for part in [["Upper", s, elbow], ["Fore", elbow, wrist]]:
		var along: Vector3 = (part[2] - part[1]).normalized()
		var y := -(out - along * out.dot(along)).normalized()
		get_node(part[0] + h.to_upper()).transform = Transform3D(Basis(along, y, along.cross(y)), part[1])
	strain[h] = [0.0, maxf(gap - (a + c) * 0.998, 0.0)]
	return (wrist - elbow).normalized()
