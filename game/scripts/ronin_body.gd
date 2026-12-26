extends RefCounted
## Turns a pose from ronin_moves.gd into bone rotations.
##   1. Hips, torso, head and legs are placed.
##   2. The sword is placed, and both arms reach for the handle.
##   3. HITBOXES: hands, forearms, handle and blade are pushed out of the body, and the arms reach again.

# Where each number sits in a pose list
enum { HIP = 0, HYAW = 3, TWIST = 4, LEAN = 5, ROLL = 6, LOOK = 7, NOD = 8, GRIP = 9, POLE_R = 12, POLE_L = 15, FOOT_L = 18, FOOT_R = 23,
	FREE = 28, LEFT = 29, LEFT_POLE = 32, FLIP = 35, SHEATHED = 36, RIGHT = 37,
	HPITCH = 40, RIGHT_FREE = 41, DRAWING = 42, GOURD = 43, BLADE_Q = 44, LEFT_Q = 48, RIGHT_Q = 52, PULLED = 56, SPIN = 57, HOLD = 58, SIZE = 59 }

# What differs between characters (see ganzo_body.gd)
var right_on_handle := 0.055    # where the hands sit along the handle, from its middle
var left_on_handle := -0.077
var fist := Vector2(0.092, 0.0215)   # wrist to the middle of the fist: down the arm, toward the palm
var bulk := 1.0                 # how thick his hands and arms are
var has_scabbard := true
var guards := {"sode": "L"}     # shoulder guard -> the arm it sits on
var fit := {"boxes": {}, "arms": 0.0, "belt": Vector3.ZERO, "gourd": Vector3.ZERO, "shoulders": 0.0, "guards": {}, "skirt": {}, "slide": 0.022}   # what an outfit adds (see ronin_outfit.gd)
var handle_points := [-0.13, 0.0, 0.13]
var weapon_points := [0.24, 0.34, 0.44, 0.54, 0.64, 0.74, 0.84]
var weapon_start := -0.13       # the end of the handle
var weapon_step := 0.0405       # 25 of these reach the tip
var lean_hands := Vector2(0.020, -0.085)     # hands stacked when he leans on his weapon
const SCABBARD_ROOM := 0.045   # space between scabbard and hitbox: pleats swing wider than the leg
const GUARD_DOWN := Vector3(0.5547, -0.8321, 0)
const GUARD_OUT := Vector3(0.8321, 0.5547, 0)
const BLADE_OUT := 0.70        # pulled this far, the tip has left the scabbard
const WRIST_ROLL := 0.95        # radians
const PASSES := 7
const HOLD_AT := 0.200           # where his left hand holds the scabbard: metres from the middle of the handle, just under the guard
const HOLD_ROLL := 0.35         # radians his fist is rolled around it, so that the wrist clears his coat
const FIST_ROOM := 0.040        # from the middle of that fist to its fingers, and a little air
const HOLD_OUT := Vector3(0.03, 0.0, 0.01)     # his grip draws the scabbard this far off his hip: room for the fingers

var skeleton: Skeleton3D
var id := {}                    # bone name -> index
var parent: PackedInt32Array
var rest: PackedVector3Array    # rest position of every bone (rest rotations are all zero)
var pos: PackedVector3Array
var rot: Array = []             # Basis per bone, in model space
var boxes: Array = []           # [from, to, radius at from, radius at to, name]
var hand_z := {}
var hand_u := {}
var hand_c := {}                # wrist to the middle of the fist
var sword_rest: Basis
var sword_at := Vector3.ZERO
var sword_basis := Basis()
var scabbard_lag := 1.0         # share of the way the scabbard swings to its new place in this picture; 1 = at once (set by wayfarer.gd)
var scabbard_at := Vector3.INF  # seen from his hips
var scabbard_turn := Quaternion()
var scabbard_goal := Quaternion()
var off_handle := 0.0           # how far a hand is from where it should hold (for the checker)

func setup(s: Skeleton3D) -> void:
	skeleton = s
	for i in s.get_bone_count():
		id[s.get_bone_name(i)] = i
		parent.append(s.get_bone_parent(i))
		var p := s.get_bone_rest(i).origin
		if parent[i] >= 0:
			p += rest[parent[i]]
		rest.append(p)
		pos.append(p)
		rot.append(Basis())
	for k in ["R", "L"]:
		var side := 1.0 if k == "L" else -1.0
		var u := (at("hand" + k) - at("forearm" + k)).normalized()
		var q := Vector3(0, 0, 1).cross(u)
		if q.x * side > 0.0:
			q = -q
		var z := u.cross(q)
		if z.z < 0.0:
			z = -z
		hand_u[k] = u
		hand_z[k] = z
		hand_c[k] = u * fist.x + q * fist.y
	sword_rest = frame(hand_z.R, hand_u.R)

func at(bone: String) -> Vector3:
	return rest[id[bone]]

static func frame(a: Vector3, b: Vector3) -> Basis:
	a = a.normalized()
	b = (b - a * b.dot(a))
	b = b.normalized() if b.length() > 0.00001 else a.cross(Vector3(0.31, 0.77, 0.55)).normalized()
	return Basis(a, b, a.cross(b))

static func v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

static func turn(yaw: float, lean: float, roll: float) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(lean), deg_to_rad(yaw), deg_to_rad(roll)), EULER_ORDER_YXZ)

# --- Poses as lists of numbers, so any two can be blended ---

func pack(d: Dictionary) -> PackedFloat32Array:
	var v := PackedFloat32Array()
	v.resize(SIZE)
	_put(v, HIP, v3(d.hip))
	v[HYAW] = d.get("hyaw", 0.0)
	v[TWIST] = d.get("twist", 0.0)
	v[LEAN] = d.get("lean", 0.0)
	v[ROLL] = d.get("roll", 0.0)
	v[LOOK] = d.get("look", 0.0)
	v[NOD] = d.get("nod", 0.0)
	for f in [["L", FOOT_L], ["R", FOOT_R]]:
		for i in d.feet[f[0]].size():
			v[f[1] + i] = d.feet[f[0]][i]
	_put(v, POLE_R, v3(d.get("poleR", [-0.9, -0.9, -0.1])))
	_put(v, POLE_L, v3(d.get("poleL", [0.9, -0.9, -0.1])))
	v[FREE] = d.get("free", 0.0)
	v[FLIP] = d.get("flip", 0.0)
	v[SHEATHED] = d.get("sheathed", 0.0)
	v[HPITCH] = d.get("hpitch", 0.0)
	v[RIGHT_FREE] = d.get("right_free", d.get("sheathed", 0.0))
	v[DRAWING] = d.get("drawing", 0.0)
	v[GOURD] = d.get("gourd", 0.0)
	v[PULLED] = d.get("pulled", 0.9)
	v[SPIN] = d.get("spin", 0.0)
	# His left hand is closed around the scabbard until the tip of the sword has left it, unless the pose says otherwise
	v[HOLD] = d.get("hold", 1.0 if v[FREE] > 0.5 and (v[SHEATHED] > 0.5 or (v[DRAWING] > 0.5 and v[PULLED] < 0.8)) else 0.0) if has_scabbard else 0.0
	var left: Dictionary = d.get("left", {"at": [0.28, -0.25, 0.22], "dir": [0.1, -0.8, 0.5], "thumb": [-0.2, 0.5, 0.8]})
	_torso(v)
	_put(v, LEFT_POLE, v3(left.get("pole", [0.8, -0.4, -0.8])))
	_free_hand(v, left, "L", LEFT, LEFT_Q)
	_free_hand(v, d.get("right", {"at": [-0.28, -0.25, 0.22], "dir": [-0.1, -0.8, 0.5], "thumb": [0.2, 0.5, 0.8]}), "R", RIGHT, RIGHT_Q)
	var grip := v3(d.get("grip", [-0.30, -0.30, 0.25]))
	var blade := frame(v3(d.get("blade", [0, 0.4, 0.9])), v3(d.get("edge", [0, -0.9, 0.4])))
	var c: Basis = rot[id.chest]
	if d.has("pulled"):       # sword on the line of the scabbard, pulled out this many metres
		_child("saya", rot[id.hips])
		var line := scabbard_line()
		grip = line[0] - line[1] * (float(d.pulled) + 0.0)
		blade = frame(line[1], rot[id.hips] * Vector3(-0.3, 0.9, -0.6))
	if d.has("ground") or d.has("pulled"):       # given from the floor instead of from the chest
		grip = c.inverse() * (grip - pos[id.chest])
		blade = c.inverse() * blade
	_put(v, GRIP, grip)
	_put_q(v, BLADE_Q, blade)
	return v

## A hand that is not on the sword. Give the wrist ("at") or the middle of the fist ("fist"), seen from
## the chest, or from the floor with "floor".
func _free_hand(v: PackedFloat32Array, h: Dictionary, k: String, where: int, turn_at: int) -> void:
	var c: Basis = rot[id.chest]
	var b := frame(v3(h.dir), v3(h.thumb))
	var p := v3(h.get("at", h.get("fist", [0, 0, 0])))
	if h.has("floor"):
		b = c.inverse() * b
		p = c.inverse() * (p - pos[id.chest])
	if h.has("fist"):
		p -= b * frame(hand_u[k], hand_z[k]).transposed() * hand_c[k]
	_put(v, where, p)
	_put_q(v, turn_at, b)

## Middle of the handle and the direction of the blade while the sword is in the scabbard.
func scabbard_line() -> Array:
	var b: Basis = rot[id.saya]
	var o: Vector3 = pos[id.saya]
	return [o + b * (Vector3(0.0914, 1.1205, 0.1678) - rest[id.saya]), (b * Vector3(0.3242, -0.7649, -0.5567)).normalized()]

## His left hand around the scabbard: [middle of the fist, turn of the hand]. The scabbard goes through the fist as the handle
## does in a fight: thumb toward the guard, palm toward his body, knuckles down and forward.
func holding() -> Array:
	var l := scabbard_line()
	var knuckles: Vector3 = (rot[id.saya] * Vector3(0.3, -0.9, 0.6)).rotated(l[1], HOLD_ROLL)
	return [l[0] + l[1] * HOLD_AT, frame(-l[1], knuckles) * frame(hand_z.L, hand_u.L).transposed()]

## The part of the blade past this plane is inside the scabbard and must not be seen.
func scabbard_mouth(v: PackedFloat32Array) -> Vector4:
	if v[DRAWING] < 0.02 or v[PULLED] > BLADE_OUT:
		return Vector4.ZERO
	var l := scabbard_line()
	var d: Vector3 = l[1]
	return Vector4(d.x, d.y, d.z, d.dot(l[0] + d * 0.150))

static func _put(v: PackedFloat32Array, i: int, a: Vector3) -> void:
	v[i] = a.x
	v[i + 1] = a.y
	v[i + 2] = a.z

static func _put_q(v: PackedFloat32Array, i: int, b: Basis) -> void:
	var q := b.orthonormalized().get_rotation_quaternion()
	v[i] = q.x
	v[i + 1] = q.y
	v[i + 2] = q.z
	v[i + 3] = q.w

static func get3(v: PackedFloat32Array, i: int) -> Vector3:
	return Vector3(v[i], v[i + 1], v[i + 2])

static func get_q(v: PackedFloat32Array, i: int) -> Basis:
	return Basis(Quaternion(v[i], v[i + 1], v[i + 2], v[i + 3]).normalized())

## Flips quaternion signs in b so blending from a takes the short way round.
static func align(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var o := b.duplicate()
	for i in [BLADE_Q, LEFT_Q, RIGHT_Q]:
		if a[i] * b[i] + a[i + 1] * b[i + 1] + a[i + 2] * b[i + 2] + a[i + 3] * b[i + 3] < 0.0:
			for j in 4:
				o[i + j] = -b[i + j]
	return o

static func mix_pose(a: PackedFloat32Array, b: PackedFloat32Array, k: float) -> PackedFloat32Array:
	b = align(a, b)
	var o := a.duplicate()
	for i in SIZE:
		o[i] = lerpf(a[i], b[i], k)
	return o

# --- Solving ---

func _child(bone: String, basis: Basis) -> void:
	var i: int = id[bone]
	var p := parent[i]
	pos[i] = pos[p] + rot[p] * (rest[i] - rest[p])
	rot[i] = basis

func _torso(v: PackedFloat32Array) -> void:
	var hips := turn(v[HYAW], v[HPITCH], 0)
	pos[id.hips] = rest[id.hips] + get3(v, HIP)
	rot[id.hips] = hips
	_child("spine", hips * turn(v[TWIST] * 0.45, v[LEAN] * 0.5, v[ROLL] * 0.5))
	_child("chest", rot[id.spine] * turn(v[TWIST] * 0.55, v[LEAN] * 0.5, v[ROLL] * 0.5))

func solve(v: PackedFloat32Array, hair: Basis = Basis()) -> void:
	_torso(v)
	var look := turn(v[LOOK], v[NOD], 0)
	var chest: Basis = rot[id.chest]
	_child("neck", chest.orthonormalized().slerp(look, 0.5))
	_child("head", look)
	var hang := hair * look.slerp(Basis(), 0.6)
	for b in ["hair1", "hair2", "hairfL", "hairfR"]:
		_child(b, hang)
	_child("bow", rot[id.hips])
	_leg("L", 1.0, v, FOOT_L)
	_leg("R", -1.0, v, FOOT_R)
	_build_boxes()
	_fit_boxes()
	_swing_skirt()
	_swing_scabbard(smoothstep(0.0, 1.0, clampf(v[HOLD], 0.0, 1.0)))
	_arms_and_sword(v)
	for i in rot.size():
		var p := parent[i]
		var local: Basis = rot[i] if p < 0 else rot[p].inverse() * rot[i]
		skeleton.set_bone_pose_rotation(i, local.orthonormalized().get_rotation_quaternion())
	skeleton.set_bone_pose_position(id.hips, pos[id.hips])
	for b in ["sword", "gourd", "saya"]:
		skeleton.set_bone_pose_position(id[b], rot[id.hips].inverse() * (pos[id[b]] - pos[id.hips]))
	for g in guards:
		var s: int = id["shoulder" + guards[g]]
		skeleton.set_bone_pose_position(id[g], rot[s].inverse() * (pos[id[g]] - pos[s]))

func _leg(k: String, side: float, v: PackedFloat32Array, f: int) -> void:
	var th: int = id["thigh" + k]
	var sh: int = id["shin" + k]
	var ft: int = id["foot" + k]
	_child("thigh" + k, Basis())
	var start := pos[th]
	var goal := Vector3(v[f], 0.085 + v[f + 3], v[f + 1])
	var foot := turn(v[f + 2] - side * 13.0, v[f + 4], 0)
	for q in [Vector3(0, -0.055, 0.145), Vector3(0, -0.055, -0.055)]:      # toes and heel stay above the ground
		goal.y = maxf(goal.y, 0.004 - (foot * q).y)
	var yaw := deg_to_rad(v[f + 2])
	var r := _reach(start, goal, rest[sh] - rest[th], rest[ft] - rest[sh], Vector3(sin(yaw), 0.25, cos(yaw)), Vector3(0, 0, 1))
	rot[th] = r[0]
	pos[sh] = r[1]
	rot[sh] = r[2]
	pos[ft] = r[3]
	rot[ft] = foot

## Two-bone reach. Returns [upper rotation, joint, lower rotation, end].
func _reach(start: Vector3, goal: Vector3, upper: Vector3, lower: Vector3, pole: Vector3, rest_pole: Vector3) -> Array:
	var a := upper.length()
	var b := lower.length()
	var w := goal - start
	var l := clampf(w.length(), 0.12, (a + b) * 0.997)
	var t := w.normalized()
	var c := clampf((a * a + l * l - b * b) / (2.0 * a * l), -1.0, 1.0)
	pole = pole - t * pole.dot(t)
	pole = pole.normalized() if pole.length() > 0.001 else t.cross(Vector3.RIGHT).normalized()
	var joint := start + t * a * c + pole * a * sqrt(maxf(0.0, 1.0 - c * c))
	var end := start + t * l
	return [frame(joint - start, pole) * frame(upper, rest_pole).transposed(), joint, frame(end - joint, pole) * frame(lower, rest_pole).transposed(), end]

func _arm(k: String, wrist: Vector3, hand: Basis, pole: Vector3) -> void:
	var s: int = id["shoulder" + k]
	var up: int = id["upperarm" + k]
	var fo: int = id["forearm" + k]
	var ha: int = id["hand" + k]
	var chest: Basis = rot[id.chest]
	_child("shoulder" + k, chest)
	# The collarbone helps the arm reach
	var v0 := (chest * (rest[up] - rest[s])).normalized()
	var v1 := (wrist - pos[s]).normalized()
	var ax := v0.cross(v1)
	if ax.length() > 0.001:
		rot[s] = Basis(ax.normalized(), minf(v0.angle_to(v1) * 0.30, 0.42)) * chest
	_child("upperarm" + k, chest)
	var r := _reach(pos[up], wrist, rest[fo] - rest[up], rest[ha] - rest[fo], pole, Vector3(0, 0, -1))
	rot[up] = r[0]
	pos[fo] = r[1]
	pos[ha] = r[3]
	rot[ha] = hand
	# Share the wrist's twist with the forearm so the wrist never wrings
	var axis: Vector3 = (r[3] - r[1]).normalized()
	var q: Quaternion = (hand * r[2].transposed()).orthonormalized().get_rotation_quaternion()
	var twist := wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(axis), q.w), -PI, PI)
	rot[fo] = Basis(axis, twist * 0.55) * r[2]

func _arms_and_sword(v: PackedFloat32Array) -> void:
	var chest: Basis = rot[id.chest]
	var from := pos[id.chest]
	var grip := from + chest * get3(v, GRIP)
	var blade := chest * get_q(v, BLADE_Q)
	var free := clampf(v[FREE], 0.0, 1.0)
	var away := clampf(v[RIGHT_FREE], 0.0, 1.0)     # right hand has let go of the sword
	var drawing := clampf(v[DRAWING], 0.0, 1.0)     # sword is sliding out of the scabbard
	var left := from + chest * get3(v, LEFT)
	var hold := smoothstep(0.0, 1.0, clampf(v[HOLD], 0.0, 1.0))     # left hand is closed around the scabbard
	var clasp := holding() if hold > 0.0 else []
	var right := from + chest * get3(v, RIGHT)
	var pole := {"R": chest * get3(v, POLE_R), "L": (chest * get3(v, POLE_L)).lerp(chest * get3(v, LEFT_POLE), free)}
	if drawing > 0.0:         # while the blade is in the scabbard it follows it exactly
		var line := scabbard_line()
		var k := smoothstep(0.0, 1.0, drawing) * (1.0 - smoothstep(BLADE_OUT, BLADE_OUT + 0.09, v[PULLED]))
		grip = grip.lerp(line[0] - line[1] * v[PULLED], k)
		blade = blade.orthonormalized().slerp(frame(line[1], rot[id.saya] * Vector3(-0.3, 0.9, -0.6)), k)
	var flip := v[FLIP]
	for n in PASSES:
		var want := {}
		for k in ["R", "L"]:
			var loose := away if k == "R" else free
			var on := right_on_handle if k == "R" else left_on_handle
			on = lerpf(on, -0.045, drawing) if k == "R" else on
			on = lerpf(on, lean_hands.x if k == "R" else lean_hands.y, flip)     # leaning: hands stacked at the end of the handle
			var z := blade.x.rotated(blade.y, flip * PI * (1.0 if k == "R" else -1.0))
			# Each fist rolls around the handle toward its own arm, as real wrists do
			var along: Vector3 = grip + blade.x * on - (from + chest * (rest[id["upperarm" + k]] - rest[id.chest]))
			along -= blade.x * along.dot(blade.x)
			var knuckles := blade.y
			if along.length() > 0.02:
				var roll := blade.y.signed_angle_to(along.normalized(), blade.x)
				knuckles = blade.y.rotated(blade.x, clampf(roll * 0.75, -WRIST_ROLL, WRIST_ROLL))
			var hand := frame(z, knuckles) * frame(hand_z[k], hand_u[k]).transposed()
			var wrist: Vector3 = grip + blade.x * on - hand * hand_c[k]
			if loose > 0.0:
				var fb := chest * get_q(v, LEFT_Q if k == "L" else RIGHT_Q) * frame(hand_u[k], hand_z[k]).transposed()
				var to := left if k == "L" else right
				if k == "L" and hold > 0.0:
					fb = fb.orthonormalized().slerp((clasp[1] as Basis).orthonormalized(), hold)
					to = to.lerp(clasp[0] - clasp[1] * hand_c.L, hold)
				hand = hand.orthonormalized().slerp(fb.orthonormalized(), smoothstep(0.0, 1.0, loose))
				wrist = wrist.lerp(to, loose)
			want[k] = wrist
			_arm(k, wrist, hand, pole[k])
		off_handle = 0.0
		if free < 0.01:
			off_handle = want.L.distance_to(pos[id.handL])
		if away < 0.01:
			off_handle = maxf(off_handle, want.R.distance_to(pos[id.handR]))
		if n == PASSES - 1:
			break
		# --- push everything out of the hitboxes, and pull the handle within reach ---
		var push := Vector3.ZERO
		var push_left := Vector3.ZERO
		var push_right := Vector3.ZERO
		var spin := Vector3.ZERO
		for k in ["R", "L"]:
			var loose := away if k == "R" else free
			var h: Vector3 = pos[id["hand" + k]]
			var e: Vector3 = pos[id["forearm" + k]]
			var shoulder: Vector3 = pos[id["upperarm" + k]]
			var knuckle: Vector3 = h + rot[id["hand" + k]] * hand_c[k] * 0.8
			var p: Vector3 = (h - want[k]) * 0.8                        # out of reach
			p += _out(h, 0.036 * bulk) + _out(knuckle, 0.050 * bulk)
			for t in [0.45, 0.75]:
				var f := _out(e.lerp(h, t), 0.050 * bulk)
				p += f * 0.6
				pole[k] += f * 9.0
			pole[k] += _out(e, 0.055) * 9.0 + _out(shoulder.lerp(e, 0.7), 0.055, true) * 9.0
			if k == "R":
				push += p * (1.0 - loose)
				push_right += p * loose
			else:
				push += p * (1.0 - loose)
				push_left += p * loose
		# forearms keep clear of each other
		var gap := _segments(pos[id.forearmR], pos[id.handR], pos[id.forearmL], pos[id.handL])
		var apart: float = 0.095 * bulk + fit.arms * 1.6        # thick sleeves need more room
		if gap[0] < apart:
			var d: Vector3 = gap[1] * (apart - gap[0])
			pole.R += d * 7.0
			pole.L -= d * 7.0
		if away < 0.5 and (drawing < 0.02 or v[PULLED] > BLADE_OUT):
			for t in handle_points:
				push += _out(grip + blade.x * t, 0.020) * 0.7
			for t in weapon_points:
				var o := _out(grip + blade.x * t, weapon_radius(t) + 0.004) + _out_arms(grip + blade.x * t, weapon_radius(t) + 0.004)
				if o != Vector3.ZERO:
					spin += (blade.x * t).cross(o) / (t * t)
					push += o * 0.25
		grip += push.limit_length(0.12)
		left += push_left.limit_length(0.12) * (1.0 - hold)      # what holds the scabbard goes where the scabbard goes
		right += push_right.limit_length(0.12)
		if spin.length() > 0.0001:
			blade = Basis(spin.normalized(), minf(spin.length(), 0.5)) * blade
	sword_at = grip
	sword_basis = blade
	pos[id.sword] = grip
	rot[id.sword] = frame(blade.x, blade.y) * sword_rest.transposed()
	_shoulder_guard()
	# The gourd hangs on his sash until his left hand takes it
	_child("gourd", rot[id.hips])
	pos[id.gourd] += rot[id.hips] * fit.gourd
	var held := smoothstep(0.0, 1.0, clampf(v[GOURD], 0.0, 1.0))
	if held > 0.0:
		var h: Basis = rot[id.handL]
		var palm: Vector3 = pos[id.handL] + h * hand_c.L
		var up := frame(h * hand_z.L, h * hand_u.L) * Basis(Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1))
		pos[id.gourd] = pos[id.gourd].lerp(palm - h * hand_z.L * 0.034, held)
		rot[id.gourd] = (rot[id.gourd] as Basis).orthonormalized().slerp(up.orthonormalized(), held)

## The guard follows part of the arm's swing, then slides outward so the arm never comes through it
## and it never leans on his head.
func _shoulder_guard() -> void:
	for g in guards:
		var k: String = guards[g]
		var side := 1.0 if k == "L" else -1.0
		var s: int = id["shoulder" + k]
		var me: int = id[g]
		var arm0: Vector3 = rot[s] * (rest[id["forearm" + k]] - rest[id["upperarm" + k]]).normalized()
		var arm1: Vector3 = (pos[id["forearm" + k]] - pos[id["upperarm" + k]]).normalized()
		var a := arm0.cross(arm1)
		var angle := arm0.angle_to(arm1)
		_child(g, (Basis(a.normalized(), 0.50 * (1.0 - exp(-angle / 0.50))) if a.length() > 0.001 else Basis()) * rot[s])
		var out: Vector3 = rot[me] * (GUARD_OUT * Vector3(side, 1, 1))
		var push := 0.0
		for t in [0.06, 0.13, 0.20]:
			push = maxf(push, (arm1 * t).dot(out) + 0.070 - 0.072)
		pos[me] += out * minf(push, 0.09)
		for i in 3:
			for c in guard_corners(g):
				for b in boxes:
					if b[4] == "head" or b[4] == "neck":
						var d := _depth(c, b, 0.012)
						pos[me] += Vector3(d.x, maxf(d.y, 0.0), d.z) * d.w

func guard_corners(g: String) -> Array:
	var o: Array = []
	var mirror := Vector3(1.0 if guards[g] == "L" else -1.0, 1, 1)
	for along in [-0.050, 0.06, 0.150]:
		for side in [-0.066, 0.0, 0.066]:
			o.append(pos[id[g]] + rot[id[g]] * ((GUARD_DOWN * along + GUARD_OUT * 0.082) * mirror + Vector3(0, 0, side)))
	return o

## How thick the weapon is, this far from the middle of the handle.
func weapon_radius(_t: float) -> float:
	return 0.010

## The scabbard hangs from his sash. It swings away from the leg instead of cutting through the trousers.
func _swing_scabbard(hold := 0.0) -> void:
	_child("saya", rot[id.hips])
	pos[id.saya] += rot[id.hips] * (fit.belt + HOLD_OUT * hold)
	if not has_scabbard:
		return
	var o: Vector3 = pos[id.saya]
	var down: Vector3 = rot[id.hips] * Vector3(0.3242, -0.7649, -0.5567)
	if scabbard_lag < 1.0 and scabbard_at != Vector3.INF:      # it is looked for from where it was, so it never changes to the other side of his knee
		rot[id.saya] = rot[id.hips] * Basis(scabbard_goal.slerp(Quaternion(), maxf(0.25, scabbard_lag * scabbard_lag)))
		down = rot[id.saya] * Vector3(0.3242, -0.7649, -0.5567)
	var slid := Vector3.ZERO
	for n in 12:
		var spin := Vector3.ZERO
		var slide := Vector3.ZERO         # it also slides a little where the sash holds it
		for t in ([0.30, 0.38, 0.46, 0.58, 0.70, 0.76] if fit.slide <= 0.022 else [0.20, 0.25, 0.30, 0.38, 0.46, 0.58, 0.70, 0.76]):
			var p: Vector3 = o + down * t
			var push := Vector3.ZERO
			for b in boxes:
				if b[4] in ["thighL", "trouserL", "thighR", "trouserR", "coat tails", "hips", "skirt"]:
					var d := _depth(p, b, SCABBARD_ROOM if b[4] != "skirt" else 0.036)
					# outward and backward only: never forward into the leg
					push += Vector3(d.x, d.y * 0.3, d.z) * d.w
			var floor_gap := 0.055 - p.y
			if floor_gap > 0.0:
				push.y += floor_gap
			if push != Vector3.ZERO:
				spin += (down * t).cross(push) / (t * t) * 0.5
				slide += Vector3(push.x, 0, push.z) * 0.15
		if spin.length() < 0.0005 and slide.length() < 0.0005:
			break
		slid = (slid + slide).limit_length(fit.slide)
		o = pos[id.saya] + slid
		if spin.length() < 0.0005:
			continue
		var turn_by := Basis(spin.normalized(), minf(spin.length(), 0.25))
		down = turn_by * down
		rot[id.saya] = turn_by * rot[id.saya]
	# A hard skirt plate that swings out, or a knee that comes up high, takes the hand on the scabbard along with it
	if hold > 0.0:
		var aside := Vector3.ZERO
		for n in 4:
			var out := Vector3.ZERO
			for b in boxes:
				if b[4] == "skirt":
					var d := _depth(o + aside + down * (HOLD_AT - 0.146), b, FIST_ROOM)
					if d.w > 0.0:
						out += b[5] * (d.w * d.w / (d.w + 0.020)) * maxf(Vector3(d.x, d.y, d.z).dot(b[5]), 0.25)      # it meets him softly, not at once
				elif b[4] == "thighL":
					var d := _depth(o + aside + down * (HOLD_AT - 0.146), b, -0.040)
					if d.w > 0.0:
						out += Vector3(d.x, 0, d.z) * (d.w * d.w / (d.w + 0.020))
			aside += out * 0.6
		o += aside.limit_length(0.09) * hold
	pos[id.saya] = o
	if scabbard_lag < 1.0:                # on the road it swings aside with a little weight, and his hand with it
		var hips: Basis = rot[id.hips]
		var at_: Vector3 = hips.inverse() * (o - pos[id.hips])
		var turn_ := (hips.inverse() * (rot[id.saya] as Basis)).orthonormalized().get_rotation_quaternion()
		scabbard_goal = turn_
		if scabbard_at == Vector3.INF:
			scabbard_at = at_
			scabbard_turn = turn_
		scabbard_at = scabbard_at.lerp(at_, scabbard_lag)
		scabbard_turn = scabbard_turn.slerp(turn_, scabbard_lag)
		o = pos[id.hips] + hips * scabbard_at
		pos[id.saya] = o
		rot[id.saya] = hips * Basis(scabbard_turn)
		down = rot[id.saya] * Vector3(0.3242, -0.7649, -0.5567)
	else:
		scabbard_at = Vector3.INF
	boxes.append([o, o + down * 0.75, 0.022, 0.022, "scabbard"])

# --- HITBOXES ---

## Rounded boxes around the parts of his body that nothing may enter. Sizes include clothing and hair.
func _build_boxes() -> void:
	boxes.clear()
	_box("head", "head", Vector3(0, 0.055, 0.020), Vector3(0, 0.105, 0.005), 0.098, 0.104)
	_box("neck", "neck", Vector3(0, 0.0, 0.0), Vector3(0, 0.07, 0.01), 0.085, 0.080)
	_box("chest", "chest", Vector3(-0.075, 0.13, 0.0), Vector3(0.075, 0.13, 0.0), 0.130, 0.130)
	_box("ribs", "chest", Vector3(-0.055, 0.02, 0.0), Vector3(0.055, 0.02, 0.0), 0.130, 0.130)
	_box("sash", "hips", Vector3(-0.045, 0.145, 0.0), Vector3(0.045, 0.145, 0.0), 0.140, 0.140)
	_box("hips", "hips", Vector3(-0.055, 0.0, 0.0), Vector3(0.055, 0.0, 0.0), 0.140, 0.140)
	_box("coat tails", "hips", Vector3(-0.06, -0.14, -0.07), Vector3(0.06, -0.14, -0.07), 0.130, 0.130)
	for k in ["L", "R"]:
		var hip: Vector3 = pos[id["thigh" + k]]
		var knee: Vector3 = pos[id["shin" + k]]
		var foot: Vector3 = pos[id["foot" + k]]
		boxes.append([hip, knee, 0.130, 0.145, "thigh" + k])
		boxes.append([knee, knee.lerp(foot, 0.62), 0.145, 0.150, "trouser" + k])

## An outfit makes some of these boxes larger, and may add its own: {"boxes": {"chest": 0.03}}.
func _fit_boxes() -> void:
	for x in fit.get("more", []):
		_box(x[0], x[1], x[2], x[3], x[4], x[5])
	for b in boxes:
		var more: float = fit.boxes.get(b[4], 0.0)
		b[2] += more
		b[3] += more

## Hard skirt plates hang from the waist and swing out of the way of the thighs; hands and scabbard keep out of the plates.
## {"skFL": [length, thickness, middle angle from the front, half width in radians], ...}; without the angle it is cloth.
func _swing_skirt() -> void:
	for g in fit.skirt:
		_child(g, rot[id.hips])
		var hinge: Vector3 = pos[id[g]]
		var tilt := Basis()
		var hips: Basis = rot[id.hips]
		var out: Vector3 = hips * {"F": Vector3(0, 0, 1), "S": Vector3(1.0 if g.ends_with("L") else -1.0, 0, 0), "B": Vector3(0, 0, -1)}[g[2]]
		var axis: Vector3 = (hips * Vector3.DOWN).cross(out).normalized()
		var length: float = fit.skirt[g][0]
		var thick: float = fit.skirt[g][1]
		var angle := 0.0
		for n in 8:
			var more := 0.0
			for t in [0.35, 0.55, 0.75, 1.0]:
				for side in [-0.05, 0.05]:
					var p: Vector3 = hinge + Basis(axis, angle) * (hips * Vector3(0, -length * t, 0)) + out.cross(hips * Vector3.UP) * side
					for k in ["L", "R"]:
						var hip: Vector3 = pos[id["thigh" + k]]
						var knee: Vector3 = pos[id["shin" + k]]
						var d := _depth(p, [hip, knee.lerp(hip, -0.06), 0.085, 0.075], thick)
						more = maxf(more, d.w / (length * t))
			if more < 0.002:
				break
			angle = minf(angle + more * 0.8, 1.9)
		rot[id[g]] = Basis(axis, angle) * hips
		if fit.skirt[g].size() > 2:
			for k in [-0.62, 0.0, 0.62]:
				var a: float = (fit.skirt[g][2] + fit.skirt[g][3] * k) * (1.0 if g.ends_with("L") else -1.0)
				var ends: Array = []
				for t in [0.03, length]:
					var w: float = fit.get("flare", [0.150, 0.150])[0] + fit.get("flare", [0.150, 0.150])[1] * t - 0.050            # the solid reaches inward, so nothing is ever pushed through the plate
					ends.append(hinge + rot[id[g]] * (Vector3(sin(a) * 1.22 * w, 1.046 - t, cos(a) * w) - rest[id[g]]))
				var facing: Vector3 = rot[id[g]] * Vector3(sin(a), 0, cos(a)).normalized()
				boxes.append([ends[0], ends[1], 0.062, 0.062, "skirt", facing])

func _box(label: String, bone: String, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	boxes.append([pos[id[bone]] + rot[id[bone]] * a, pos[id[bone]] + rot[id[bone]] * b, ra, rb, label])

static func _depth(p: Vector3, b: Array, radius: float) -> Vector4:
	var ab: Vector3 = b[1] - b[0]
	var t := clampf((p - b[0]).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
	var q: Vector3 = p - b[0] - ab * t
	var l := q.length()
	var deep := lerpf(b[2], b[3], t) + radius - l
	if deep <= 0.0:
		return Vector4.ZERO
	var n := q / l if l > 0.0001 else Vector3(0, 0, 1)
	return Vector4(n.x, n.y, n.z, deep)

func _out(p: Vector3, radius: float, only_head := false) -> Vector3:
	var o := Vector3.ZERO
	for b in boxes:
		if only_head and b[4] != "head":
			continue
		var d := _depth(p, b, radius)
		var n := Vector3(d.x, d.y, d.z)
		if d.w > 0.0 and b.size() > 5 and n.dot(b[5]) < 0.0:      # already behind a hard plate: out through its front, never deeper in
			var behind: float = -n.dot(b[5])
			o += (n + b[5] * 2.0 * behind) * minf(d.w + 2.0 * (b[2] + radius - d.w) * behind, 0.10)
		elif d.w > 0.0:
			o += Vector3(d.x, d.y, d.z) * d.w
	return o

func arm_boxes() -> Array:
	var o: Array = []
	for k in ["L", "R"]:
		var s: Vector3 = pos[id["upperarm" + k]]
		var e: Vector3 = pos[id["forearm" + k]]
		var h: Vector3 = pos[id["hand" + k]]
		o.append([s, e, (0.080 if k == "R" else 0.095) + fit.shoulders * 0.5, 0.075 + fit.arms, "upper arm " + k])
		o.append([e, e.lerp(h, 0.8), 0.055 + fit.arms, 0.045 + fit.arms, "forearm " + k])
	return o

func _out_arms(p: Vector3, radius: float) -> Vector3:
	var o := Vector3.ZERO
	for b in arm_boxes():
		var d := _depth(p, b, radius)
		if d.w > 0.0:
			o += Vector3(d.x, d.y, d.z) * d.w
	return o

static func _segments(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> Array:
	var pts := Geometry3D.get_closest_points_between_segments(a, b, c, d)
	var q := pts[0] - pts[1]
	return [q.length(), q.normalized() if q.length() > 0.0001 else Vector3.UP]

## For the checker: every part that is inside something it should not be. [what, into what, metres]
func overlaps(v: PackedFloat32Array) -> Array:
	var found: Array = []
	var in_scabbard: bool = (v[DRAWING] > 0.02 and v[PULLED] <= BLADE_OUT) or v[SHEATHED] > 0.02
	for k in ["R", "L"]:
		var side := "right" if k == "R" else "left"
		var h: Vector3 = pos[id["hand" + k]]
		var e: Vector3 = pos[id["forearm" + k]]
		var knuckle: Vector3 = h + rot[id["hand" + k]] * hand_c[k] * 0.8
		for b in boxes:
			if b[4] == "scabbard" and in_scabbard:
				continue
			for q in [[knuckle, 0.046 * bulk, side + " hand"], [e.lerp(h, 0.75), 0.046 * bulk, side + " forearm"], [e.lerp(h, 0.45), 0.046 * bulk, side + " forearm"]]:
				var d := _depth(q[0], b, q[1])
				if k == "L" and b[4] in ["scabbard", "hips", "sash", "coat tails", "thighL", "trouserL", "skirt", "rope"]:
					d.w -= v[HOLD] * 0.10      # his grip on the scabbard lies close at his hip, inside these wide boxes; cut_test.py looks at the real surfaces there
				if d.w > 0.0:
					found.append([q[2], b[4], d.w])
		for q in [[knuckle, 0.040, side + " hand"], [e, 0.045, side + " elbow"], [pos[id["shin" + k]], 0.045, side + " knee"], [pos[id["foot" + k]], 0.050, side + " ankle"]]:
			if q[0].y < q[1]:
				found.append([q[2], "the floor", q[1] - q[0].y])
	var gap := _segments(pos[id.forearmR], pos[id.handR], pos[id.forearmL], pos[id.handL])
	if gap[0] < 0.080 * bulk:
		found.append(["right forearm", "left forearm", 0.080 * bulk - gap[0]])
	# scabbard against legs and floor
	var s: Array = boxes[-1]
	for i in (12 if has_scabbard else 0):
		var p: Vector3 = s[0].lerp(s[1], 0.40 + 0.60 * i / 11.0)
		for b in boxes:
			if b[4] in ["thighL", "trouserL", "thighR", "trouserR", "coat tails"]:
				var d := _depth(p, b, 0.024)
				if d.w > 0.0:
					found.append(["scabbard", b[4], d.w])
		if p.y < 0.035:
			found.append(["scabbard", "the floor", 0.035 - p.y])
	for k in ["L", "R"]:      # toes and heels
		for q in [Vector3(0, -0.055, 0.145), Vector3(0, -0.055, -0.055)]:
			var y: float = (pos[id["foot" + k]] + rot[id["foot" + k]] * q).y
			if y < 0.0:
				found.append(["foot", "the floor", -y])
	# while drawing: the part of the blade you can see must not touch his chest or belly
	if v[DRAWING] > 0.02 and v[PULLED] <= BLADE_OUT and v[SHEATHED] < 0.9:
		var plane := scabbard_mouth(v)
		for i in 25:
			var p := sword_at + sword_basis.x * (-0.13 + i * 0.0405)
			if p.dot(Vector3(plane.x, plane.y, plane.z)) > plane.w - 0.10:
				continue
			for b in boxes:
				if b[4] in ["chest", "ribs", "sash", "neck", "head"]:
					var d := _depth(p, b, 0.006)
					if d.w > 0.0:
						found.append(["blade", b[4], d.w])
	for g in guards:
		for c in guard_corners(g):
			for b in boxes:
				if b[4] in ["head", "neck"]:
					var d := _depth(c, b, 0.004)
					if d.w > 0.0:
						found.append(["shoulder guard", b[4], d.w])
	if not in_scabbard and v[RIGHT_FREE] < 0.05:
		for i in 25:
			var t := weapon_start + i * weapon_step
			var p := sword_at + sword_basis.x * t
			var list: Array = boxes if t < 0.22 else boxes + arm_boxes()
			for b in list:
				var d := _depth(p, b, weapon_radius(t))
				if d.w > 0.0:
					found.append(["handle" if t < 0.14 else "blade", b[4], d.w])
			if p.y < -0.07:
				found.append(["blade", "the floor", -0.07 - p.y])
	return found
