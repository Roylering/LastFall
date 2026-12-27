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
var fit := {"boxes": {}, "arms": 0.0, "belt": Vector3.ZERO, "gourd": Vector3.ZERO, "shoulders": 0.0, "guards": {}, "skirt": {}, "slide": 0.022}:   # what an outfit adds (see ronin_outfit.gd)
	set(new):
		fit = new
		fitted = false
var handle_points: Array[float] = [-0.13, 0.0, 0.13]
var weapon_points: Array[float] = [0.24, 0.34, 0.44, 0.54, 0.64, 0.74, 0.84]
var weapon_start := -0.13       # the end of the handle
var weapon_step := 0.0405       # 25 of these reach the tip
var lean_hands := Vector2(0.020, -0.085)     # hands stacked when he leans on his weapon
const SCABBARD_ROOM := 0.045   # space between scabbard and hitbox: pleats swing wider than the leg
const GUARD_DOWN := Vector3(0.5547, -0.8321, 0)
const GUARD_OUT := Vector3(0.8321, 0.5547, 0)
const BLADE_OUT := 0.70        # pulled this far, the tip has left the scabbard
const WRIST_ROLL := 0.95        # radians
const PASSES := 7
const SETTLED := 0.0000000001        # squared metres: a hundredth of a millimetre
const SCABBARD_FEW: Array[float] = [0.30, 0.38, 0.46, 0.58, 0.70, 0.76]           # where along the scabbard it is looked for
const SCABBARD_MANY: Array[float] = [0.20, 0.25, 0.30, 0.38, 0.46, 0.58, 0.70, 0.76]
const HOLD_AT := 0.200           # where his left hand holds the scabbard: metres from the middle of the handle, just under the guard
const HOLD_ROLL := 0.35         # radians his fist is rolled around it, so that the wrist clears his coat
const FIST_ROOM := 0.040        # from the middle of that fist to its fingers, and a little air
const HOLD_OUT := Vector3(0.03, 0.0, 0.01)     # his grip draws the scabbard this far off his hip: room for the fingers

var skeleton: Skeleton3D
var id := {}                    # bone name -> index
var parent: PackedInt32Array
var rest: PackedVector3Array    # rest position of every bone (rest rotations are all zero)
var pos: PackedVector3Array
var rot: Array[Basis] = []      # per bone, in model space
var boxes: Array:               # [from, to, radius at from, radius at to, name (, facing)]: for reading only. The numbers live in the lists below
	get:
		return _as_boxes()

# This file runs twice in every picture, so its inner loops are written for speed: every solid is one entry in each of these lists,
# bones are numbers, and a list of solids is first thinned out to those near enough to matter.
enum { HEAD, NECK, CHEST, RIBS, SASH, HIPS, COAT_TAILS, THIGH_L, TROUSER_L, THIGH_R, TROUSER_R, SCABBARD, SKIRT, OTHER }
const KIND := {"head": HEAD, "neck": NECK, "chest": CHEST, "ribs": RIBS, "sash": SASH, "hips": HIPS, "coat tails": COAT_TAILS, "thighL": THIGH_L, "trouserL": TROUSER_L,
	"thighR": THIGH_R, "trouserR": TROUSER_R, "scabbard": SCABBARD, "skirt": SKIRT}
var b_count := 0
var b_kind := PackedInt32Array()
var b_from := PackedVector3Array()
var b_way := PackedVector3Array()      # from one end to the other
var b_inv := PackedFloat32Array()      # 1 / its length squared
var b_r0 := PackedFloat32Array()
var b_dr := PackedFloat32Array()       # how much thicker the other end is
var b_big := PackedFloat32Array()      # the thicker end
var b_facing := PackedVector3Array()   # of a hard plate, else zero
var b_name: Array[String] = []
var fitted := false                    # fit has been worked out into the three lists below
var grow := PackedFloat32Array()       # what the outfit adds to each kind
var skirt_plates: Array = []           # [bone, length, thickness, outward, bone L or R, middle angle, half width, has angles]
var guard_bones: Array = []            # [name, bone, shoulder]
var i_hips := 0
var i_spine := 0
var i_chest := 0
var i_neck := 0
var i_head := 0
var i_saya := -1
var i_sword := 0
var i_gourd := -1
var i_hang := PackedInt32Array()       # hair
var i_bow := 0
var S := PackedInt32Array()            # shoulder, upper arm, forearm, hand, thigh, shin, foot: right, left
var U := PackedInt32Array()
var F := PackedInt32Array()
var H := PackedInt32Array()
var T := PackedInt32Array()
var N := PackedInt32Array()
var A := PackedInt32Array()
var fist_c := PackedVector3Array()     # wrist to the middle of the fist: right, left
var fist_t: Array[Basis] = []          # the hand's own directions, turned round
var fist_o: Array[Basis] = []          # the same for an open hand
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
	fitted = false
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
	for k in ["R", "L"]:
		S.append(id["shoulder" + k])
		U.append(id["upperarm" + k])
		F.append(id["forearm" + k])
		H.append(id["hand" + k])
		T.append(id["thigh" + k])
		N.append(id["shin" + k])
		A.append(id["foot" + k])
		fist_c.append(hand_c[k])
		fist_t.append(frame(hand_z[k], hand_u[k]).transposed())
		fist_o.append(frame(hand_u[k], hand_z[k]).transposed())
	i_hips = id.hips
	i_spine = id.spine
	i_chest = id.chest
	i_neck = id.neck
	i_head = id.head
	i_saya = id.get("saya", -1)
	i_sword = id.sword
	i_gourd = id.get("gourd", -1)
	i_bow = id.bow
	i_hang = PackedInt32Array([id.hair1, id.hair2, id.hairfL, id.hairfR])

## Works the outfit's sizes out once, not in every picture
func _take_fit() -> void:
	fitted = true
	grow.resize(OTHER + 1)
	grow.fill(0.0)
	for k in fit.boxes:
		if KIND.has(k):
			grow[KIND[k]] = fit.boxes[k]
	skirt_plates.clear()
	for g: String in fit.skirt:
		var f: Array = fit.skirt[g]
		skirt_plates.append([id[g], float(f[0]), float(f[1]), {"F": Vector3(0, 0, 1), "S": Vector3(1.0 if g.ends_with("L") else -1.0, 0, 0), "B": Vector3(0, 0, -1)}[g[2]],
			1.0 if g.ends_with("L") else -1.0, float(f[2]) if f.size() > 2 else 0.0, float(f[3]) if f.size() > 2 else 0.0, f.size() > 2])

func _as_boxes() -> Array:
	var o: Array = []
	for i in b_count:
		var one := [b_from[i], b_from[i] + b_way[i], b_r0[i], b_r0[i] + b_dr[i], b_name[i]]
		if b_facing[i] != Vector3.ZERO:
			one.append(b_facing[i])
		o.append(one)
	return o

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
		_child("saya", rot[i_hips])
		var line := scabbard_line()
		grip = line[0] - line[1] * (float(d.pulled) + 0.0)
		blade = frame(line[1], rot[i_hips] * Vector3(-0.3, 0.9, -0.6))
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
	var b: Basis = rot[i_saya]
	var o: Vector3 = pos[i_saya]
	return [o + b * (Vector3(0.0914, 1.1205, 0.1678) - rest[i_saya]), (b * Vector3(0.3242, -0.7649, -0.5567)).normalized()]

## His left hand around the scabbard: [middle of the fist, turn of the hand]. The scabbard goes through the fist as the handle
## does in a fight: thumb toward the guard, palm toward his body, knuckles down and forward.
func holding() -> Array:
	var l := scabbard_line()
	var knuckles: Vector3 = (rot[i_saya] * Vector3(0.3, -0.9, 0.6)).rotated(l[1], HOLD_ROLL)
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
	_put_bone(id[bone], basis)

func _put_bone(i: int, basis: Basis) -> void:
	var p := parent[i]
	pos[i] = pos[p] + rot[p] * (rest[i] - rest[p])
	rot[i] = basis

func _torso(v: PackedFloat32Array) -> void:
	var hips := turn(v[HYAW], v[HPITCH], 0)
	pos[i_hips] = rest[i_hips] + Vector3(v[HIP], v[HIP + 1], v[HIP + 2])
	rot[i_hips] = hips
	_put_bone(i_spine, hips * turn(v[TWIST] * 0.45, v[LEAN] * 0.5, v[ROLL] * 0.5))
	_put_bone(i_chest, rot[i_spine] * turn(v[TWIST] * 0.55, v[LEAN] * 0.5, v[ROLL] * 0.5))

func solve(v: PackedFloat32Array, hair: Basis = Basis()) -> void:
	if not fitted:
		_take_fit()
	_torso(v)
	var look := turn(v[LOOK], v[NOD], 0)
	_put_bone(i_neck, rot[i_chest].orthonormalized().slerp(look, 0.5))
	_put_bone(i_head, look)
	var hang := hair * look.slerp(Basis(), 0.6)
	for i in i_hang:
		_put_bone(i, hang)
	_put_bone(i_bow, rot[i_hips])
	_leg(1, 1.0, v, FOOT_L)
	_leg(0, -1.0, v, FOOT_R)
	_build_boxes()
	_fit_boxes()
	_swing_skirt()
	_swing_scabbard(smoothstep(0.0, 1.0, clampf(v[HOLD], 0.0, 1.0)))
	_arms_and_sword(v)
	for i in rot.size():
		var p := parent[i]
		var local := rot[i] if p < 0 else rot[p].inverse() * rot[i]
		skeleton.set_bone_pose_rotation(i, local.orthonormalized().get_rotation_quaternion())
	skeleton.set_bone_pose_position(i_hips, pos[i_hips])
	var back := rot[i_hips].inverse()
	for b: int in [i_sword, i_gourd, i_saya]:
		skeleton.set_bone_pose_position(b, back * (pos[b] - pos[i_hips]))
	for g in guards:
		var s: int = id["shoulder" + guards[g]]
		skeleton.set_bone_pose_position(id[g], rot[s].inverse() * (pos[id[g]] - pos[s]))

func _leg(k: int, side: float, v: PackedFloat32Array, f: int) -> void:
	var th := T[k]
	var sh := N[k]
	var ft := A[k]
	_put_bone(th, Basis())
	var start := pos[th]
	var goal := Vector3(v[f], 0.085 + v[f + 3], v[f + 1])
	var foot := turn(v[f + 2] - side * 13.0, v[f + 4], 0)
	goal.y = maxf(maxf(goal.y, 0.004 - (foot * Vector3(0, -0.055, 0.145)).y), 0.004 - (foot * Vector3(0, -0.055, -0.055)).y)      # toes and heel stay above the ground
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

func _arm(k: int, wrist: Vector3, hand: Basis, pole: Vector3) -> void:
	var s := S[k]
	var up := U[k]
	var fo := F[k]
	var ha := H[k]
	var chest := rot[i_chest]
	_put_bone(s, chest)
	# The collarbone helps the arm reach
	var v0 := (chest * (rest[up] - rest[s])).normalized()
	var v1 := (wrist - pos[s]).normalized()
	var ax := v0.cross(v1)
	if ax.length() > 0.001:
		rot[s] = Basis(ax.normalized(), minf(v0.angle_to(v1) * 0.30, 0.42)) * chest
	_put_bone(up, chest)
	var r := _reach(pos[up], wrist, rest[fo] - rest[up], rest[ha] - rest[fo], pole, Vector3(0, 0, -1))
	var lower: Basis = r[2]
	var end: Vector3 = r[3]
	rot[up] = r[0]
	pos[fo] = r[1]
	pos[ha] = end
	rot[ha] = hand
	# Share the wrist's twist with the forearm so the wrist never wrings
	var axis := (end - pos[fo]).normalized()
	var q := (hand * lower.transposed()).orthonormalized().get_rotation_quaternion()
	var twist := wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(axis), q.w), -PI, PI)
	rot[fo] = Basis(axis, twist * 0.55) * lower

func _arms_and_sword(v: PackedFloat32Array) -> void:
	var chest := rot[i_chest]
	var from := pos[i_chest]
	var grip := from + chest * Vector3(v[GRIP], v[GRIP + 1], v[GRIP + 2])
	var blade := chest * get_q(v, BLADE_Q)
	var free := clampf(v[FREE], 0.0, 1.0)
	var away := clampf(v[RIGHT_FREE], 0.0, 1.0)     # right hand has let go of the sword
	var drawing := clampf(v[DRAWING], 0.0, 1.0)     # sword is sliding out of the scabbard
	var left := from + chest * get3(v, LEFT)
	var hold := smoothstep(0.0, 1.0, clampf(v[HOLD], 0.0, 1.0))     # left hand is closed around the scabbard
	var clasp := holding() if hold > 0.0 else []
	var right := from + chest * get3(v, RIGHT)
	var pole := PackedVector3Array([chest * get3(v, POLE_R), (chest * get3(v, POLE_L)).lerp(chest * get3(v, LEFT_POLE), free)])      # right, left
	if drawing > 0.0:         # while the blade is in the scabbard it follows it exactly
		var line := scabbard_line()
		var k := smoothstep(0.0, 1.0, drawing) * (1.0 - smoothstep(BLADE_OUT, BLADE_OUT + 0.09, v[PULLED]))
		grip = grip.lerp(line[0] - line[1] * v[PULLED], k)
		blade = blade.orthonormalized().slerp(frame(line[1], rot[i_saya] * Vector3(-0.3, 0.9, -0.6)), k)
	var flip := v[FLIP]
	var let_go := PackedFloat32Array([away, free])
	var ons := PackedFloat32Array([lerpf(lerpf(right_on_handle, -0.045, drawing), lean_hands.x, flip), lerpf(left_on_handle, lean_hands.y, flip)])     # leaning: hands stacked at the end of the handle
	var open_hand: Array[Basis] = [Basis(), Basis()]
	if away > 0.0:
		open_hand[0] = chest * get_q(v, RIGHT_Q) * fist_o[0]
	if free > 0.0:
		open_hand[1] = chest * get_q(v, LEFT_Q) * fist_o[1]
		if hold > 0.0:
			open_hand[1] = open_hand[1].orthonormalized().slerp((clasp[1] as Basis).orthonormalized(), hold)
	var clasp_at: Vector3 = clasp[0] - clasp[1] * fist_c[1] if hold > 0.0 else Vector3.ZERO
	var points := PackedVector3Array([from + chest * (rest[U[0]] - rest[i_chest]), from + chest * (rest[U[1]] - rest[i_chest])])
	var want := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
	var apart: float = 0.095 * bulk + fit.arms * 1.6        # thick sleeves need more room
	var weapon_out := away < 0.5 and (drawing < 0.02 or v[PULLED] > BLADE_OUT)
	var tip: float = weapon_points[-1]
	var tip_room := weapon_radius(tip) + 0.004
	for n in PASSES:
		for k in 2:
			var loose := let_go[k]
			var z := blade.x.rotated(blade.y, flip * PI * (1.0 if k == 0 else -1.0)) if flip != 0.0 else blade.x
			# Each fist rolls around the handle toward its own arm, as real wrists do
			var held := grip + blade.x * ons[k]
			var along := held - points[k]
			along -= blade.x * along.dot(blade.x)
			var knuckles := blade.y
			if along.length() > 0.02:
				var roll := blade.y.signed_angle_to(along.normalized(), blade.x)
				knuckles = blade.y.rotated(blade.x, clampf(roll * 0.75, -WRIST_ROLL, WRIST_ROLL))
			var hand := frame(z, knuckles) * fist_t[k]
			var wrist := held - hand * fist_c[k]
			if loose > 0.0:
				var to := left if k == 1 else right
				if k == 1 and hold > 0.0:
					to = to.lerp(clasp_at, hold)
				hand = hand.orthonormalized().slerp(open_hand[k].orthonormalized(), smoothstep(0.0, 1.0, loose))
				wrist = wrist.lerp(to, loose)
			want[k] = wrist
			_arm(k, wrist, hand, pole[k])
		if n == PASSES - 1:
			break
		# --- push everything out of the hitboxes, and pull the handle within reach ---
		var push := Vector3.ZERO
		var push_left := Vector3.ZERO
		var push_right := Vector3.ZERO
		var spin := Vector3.ZERO
		var bent := Vector3.ZERO                                     # what the elbows were moved by
		for k in 2:
			var loose := let_go[k]
			var h := pos[H[k]]
			var e := pos[F[k]]
			var knuckle := h + rot[H[k]] * fist_c[k] * 0.8
			var p := (h - want[k]) * 0.8                        # out of reach
			# Only the solids that this arm can touch at all: a ball round forearm and fist
			var near := _near(e.lerp(h, 0.55), e.distance_to(h) * 0.55 + 0.055 * bulk + 0.02 + h.distance_to(knuckle))
			var bend := Vector3.ZERO
			if not near.is_empty():
				p += _push_out(h, 0.036 * bulk, near) + _push_out(knuckle, 0.050 * bulk, near)
				for t: float in [0.45, 0.75]:
					var f := _push_out(e.lerp(h, t), 0.050 * bulk, near)
					p += f * 0.6
					bend += f * 9.0
				bend += _push_out(e, 0.055, near) * 9.0
			bend += _out_head(pos[U[k]].lerp(e, 0.7), 0.055) * 9.0
			pole[k] += bend
			bent += bend.abs()
			if k == 0:
				push += p * (1.0 - loose)
				push_right += p * loose
			else:
				push += p * (1.0 - loose)
				push_left += p * loose
		# forearms keep clear of each other
		var gap := Geometry3D.get_closest_points_between_segments(pos[F[0]], pos[H[0]], pos[F[1]], pos[H[1]])
		var between := gap[0] - gap[1]
		var wide := between.length()
		if wide < apart:
			var d := (between / wide if wide > 0.0001 else Vector3.UP) * (apart - wide)
			pole[0] += d * 7.0
			pole[1] -= d * 7.0
			bent += d.abs()
		if weapon_out:
			var near := _near_line(grip + blade.x * handle_points[0], blade.x * (tip - handle_points[0]), maxf(tip_room, 0.022))
			if not near.is_empty():
				for t in handle_points:
					push += _push_out(grip + blade.x * t, 0.020, near) * 0.7
			var arms := _arm_solids(grip + blade.x * weapon_points[0], blade.x * (tip - weapon_points[0]), tip_room)
			if not near.is_empty() or not arms.is_empty():
				for t in weapon_points:
					var at_ := grip + blade.x * t
					var room := weapon_radius(t) + 0.004
					var o := _push_out(at_, room, near)
					for b: Array in arms:
						var ap: Vector3 = at_ - b[0]
						var u := clampf(ap.dot(b[1]) * b[2], 0.0, 1.0)
						ap -= b[1] * u
						var l := ap.length()
						var deep: float = b[3] + b[4] * u + room - l
						if deep > 0.0:
							o += (ap / l if l > 0.0001 else Vector3(0, 0, 1)) * deep
					if o != Vector3.ZERO:
						spin += (blade.x * t).cross(o) / (t * t)
						push += o * 0.25
		grip += push.limit_length(0.12)
		left += push_left.limit_length(0.12) * (1.0 - hold)      # what holds the scabbard goes where the scabbard goes
		right += push_right.limit_length(0.12)
		if spin.length() > 0.0001:
			blade = Basis(spin.normalized(), minf(spin.length(), 0.5)) * blade
		# Nothing moved: the next pass would find exactly this again
		elif push.length_squared() + push_left.length_squared() + push_right.length_squared() < SETTLED and bent.length_squared() < SETTLED:
			break
	off_handle = 0.0
	if free < 0.01:
		off_handle = want[1].distance_to(pos[H[1]])
	if away < 0.01:
		off_handle = maxf(off_handle, want[0].distance_to(pos[H[0]]))
	sword_at = grip
	sword_basis = blade
	pos[i_sword] = grip
	rot[i_sword] = frame(blade.x, blade.y) * sword_rest.transposed()
	_shoulder_guard()
	# The gourd hangs on his sash until his left hand takes it
	_child("gourd", rot[i_hips])
	pos[i_gourd] += rot[i_hips] * fit.gourd
	var held := smoothstep(0.0, 1.0, clampf(v[GOURD], 0.0, 1.0))
	if held > 0.0:
		var h: Basis = rot[id.handL]
		var palm: Vector3 = pos[id.handL] + h * hand_c.L
		var up := frame(h * hand_z.L, h * hand_u.L) * Basis(Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1))
		pos[i_gourd] = pos[i_gourd].lerp(palm - h * hand_z.L * 0.034, held)
		rot[i_gourd] = (rot[i_gourd] as Basis).orthonormalized().slerp(up.orthonormalized(), held)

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
			for c: Vector3 in guard_corners(g):
				for b in 2:                               # head and neck
					var ap := c - b_from[b]
					var u := clampf(ap.dot(b_way[b]) * b_inv[b], 0.0, 1.0)
					ap -= b_way[b] * u
					var l := ap.length()
					var deep := b_r0[b] + b_dr[b] * u + 0.012 - l
					if deep > 0.0:
						var d := ap / l if l > 0.0001 else Vector3(0, 0, 1)
						pos[me] += Vector3(d.x, maxf(d.y, 0.0), d.z) * deep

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
	_child("saya", rot[i_hips])
	pos[i_saya] += rot[i_hips] * (fit.belt + HOLD_OUT * hold)
	if not has_scabbard:
		return
	var o: Vector3 = pos[i_saya]
	var down: Vector3 = rot[i_hips] * Vector3(0.3242, -0.7649, -0.5567)
	if scabbard_lag < 1.0 and scabbard_at != Vector3.INF:      # it is looked for from where it was, so it never changes to the other side of his knee
		rot[i_saya] = rot[i_hips] * Basis(scabbard_goal.slerp(Quaternion(), maxf(0.25, scabbard_lag * scabbard_lag)))
		down = rot[i_saya] * Vector3(0.3242, -0.7649, -0.5567)
	var slid := Vector3.ZERO
	var slide_most: float = fit.slide
	var marks: Array[float] = SCABBARD_FEW if slide_most <= 0.022 else SCABBARD_MANY
	var near := PackedInt32Array()
	for i in b_count:                         # legs, coat, hips and plates
		if b_kind[i] >= HIPS and b_kind[i] <= SKIRT:
			near.append(i)
	for n in 12:
		var spin := Vector3.ZERO
		var slide := Vector3.ZERO         # it also slides a little where the sash holds it
		for t in marks:
			var p := o + down * t
			var push := Vector3.ZERO
			for i in near:
				var ap := p - b_from[i]
				var u := clampf(ap.dot(b_way[i]) * b_inv[i], 0.0, 1.0)
				ap -= b_way[i] * u
				var full := b_r0[i] + b_dr[i] * u + (SCABBARD_ROOM if b_kind[i] != SKIRT else 0.036)
				var l2 := ap.length_squared()
				if l2 < full * full:
					# outward and backward only: never forward into the leg
					var l := sqrt(l2)
					var d := ap / l if l > 0.0001 else Vector3(0, 0, 1)
					push += Vector3(d.x, d.y * 0.3, d.z) * (full - l)
			var floor_gap := 0.055 - p.y
			if floor_gap > 0.0:
				push.y += floor_gap
			if push != Vector3.ZERO:
				spin += (down * t).cross(push) / (t * t) * 0.5
				slide += Vector3(push.x, 0, push.z) * 0.15
		if spin.length() < 0.0005 and slide.length() < 0.0005:
			break
		slid = (slid + slide).limit_length(slide_most)
		o = pos[i_saya] + slid
		if spin.length() < 0.0005:
			continue
		var turn_by := Basis(spin.normalized(), minf(spin.length(), 0.25))
		down = turn_by * down
		rot[i_saya] = turn_by * rot[i_saya]
	# A hard skirt plate that swings out, or a knee that comes up high, takes the hand on the scabbard along with it
	if hold > 0.0:
		var aside := Vector3.ZERO
		for n in 4:
			var out := Vector3.ZERO
			var p := o + aside + down * (HOLD_AT - 0.146)
			for i in near:
				var kind := b_kind[i]
				if kind != SKIRT and kind != THIGH_L:
					continue
				var ap := p - b_from[i]
				var u := clampf(ap.dot(b_way[i]) * b_inv[i], 0.0, 1.0)
				ap -= b_way[i] * u
				var l := ap.length()
				var deep := b_r0[i] + b_dr[i] * u + (FIST_ROOM if kind == SKIRT else -0.040) - l
				if deep <= 0.0:
					continue
				var d := ap / l if l > 0.0001 else Vector3(0, 0, 1)
				if kind == SKIRT:
					out += b_facing[i] * (deep * deep / (deep + 0.020)) * maxf(d.dot(b_facing[i]), 0.25)      # it meets him softly, not at once
				else:
					out += Vector3(d.x, 0, d.z) * (deep * deep / (deep + 0.020))
			if out == Vector3.ZERO:
				break
			aside += out * 0.6
		o += aside.limit_length(0.09) * hold
	pos[i_saya] = o
	if scabbard_lag < 1.0:                # on the road it swings aside with a little weight, and his hand with it
		var hips: Basis = rot[i_hips]
		var at_: Vector3 = hips.inverse() * (o - pos[i_hips])
		var turn_ := (hips.inverse() * (rot[i_saya] as Basis)).orthonormalized().get_rotation_quaternion()
		scabbard_goal = turn_
		if scabbard_at == Vector3.INF:
			scabbard_at = at_
			scabbard_turn = turn_
		scabbard_at = scabbard_at.lerp(at_, scabbard_lag)
		scabbard_turn = scabbard_turn.slerp(turn_, scabbard_lag)
		o = pos[i_hips] + hips * scabbard_at
		pos[i_saya] = o
		rot[i_saya] = hips * Basis(scabbard_turn)
		down = rot[i_saya] * Vector3(0.3242, -0.7649, -0.5567)
	else:
		scabbard_at = Vector3.INF
	_solid(SCABBARD, "scabbard", o, down * 0.75, 0.022, 0.022)

# --- HITBOXES ---

## Rounded boxes around the parts of his body that nothing may enter. Sizes include clothing and hair.
func _build_boxes() -> void:
	b_count = 0
	_box("head", "head", Vector3(0, 0.055, 0.020), Vector3(0, 0.105, 0.005), 0.098, 0.104)
	_box("neck", "neck", Vector3(0, 0.0, 0.0), Vector3(0, 0.07, 0.01), 0.085, 0.080)
	_box("chest", "chest", Vector3(-0.075, 0.13, 0.0), Vector3(0.075, 0.13, 0.0), 0.130, 0.130)
	_box("ribs", "chest", Vector3(-0.055, 0.02, 0.0), Vector3(0.055, 0.02, 0.0), 0.130, 0.130)
	_box("sash", "hips", Vector3(-0.045, 0.145, 0.0), Vector3(0.045, 0.145, 0.0), 0.140, 0.140)
	_box("hips", "hips", Vector3(-0.055, 0.0, 0.0), Vector3(0.055, 0.0, 0.0), 0.140, 0.140)
	_box("coat tails", "hips", Vector3(-0.06, -0.14, -0.07), Vector3(0.06, -0.14, -0.07), 0.130, 0.130)
	for k: int in [1, 0]:
		var hip := pos[T[k]]
		var knee := pos[N[k]]
		_solid(THIGH_L if k else THIGH_R, "thighL" if k else "thighR", hip, knee - hip, 0.130, 0.145)
		_solid(TROUSER_L if k else TROUSER_R, "trouserL" if k else "trouserR", knee, (pos[A[k]] - knee) * 0.62, 0.145, 0.150)

## An outfit makes some of these boxes larger, and may add its own: {"boxes": {"chest": 0.03}}.
func _fit_boxes() -> void:
	for x in fit.get("more", []):
		_box(x[0], x[1], x[2], x[3], x[4], x[5])
	for i in b_count:
		var more := grow[b_kind[i]]
		b_r0[i] += more
		b_big[i] += more

## Hard skirt plates hang from the waist and swing out of the way of the thighs; hands and scabbard keep out of the plates.
## {"skFL": [length, thickness, middle angle from the front, half width in radians], ...}; without the angle it is cloth.
func _swing_skirt() -> void:
	if skirt_plates.is_empty():
		return
	var hips := rot[i_hips]
	var legs := PackedVector3Array()              # hip, way to just past the knee: left, right
	var inv := PackedFloat32Array()
	for k: int in [1, 0]:
		var hip := pos[T[k]]
		var way := pos[N[k]].lerp(hip, -0.06) - hip
		legs.append(hip)
		legs.append(way)
		inv.append(1.0 / maxf(way.length_squared(), 0.000001))
	var under := hips * Vector3.DOWN
	for g: Array in skirt_plates:
		var me: int = g[0]
		_put_bone(me, hips)
		var hinge := pos[me]
		var out: Vector3 = hips * (g[3] as Vector3)
		var axis := under.cross(out).normalized()
		var length: float = g[1]
		var thick: float = g[2]
		var aside := out.cross(-under) * 0.05
		var angle := 0.0
		for n in 8:
			var more := 0.0
			var hang := Basis(axis, angle) * under
			var reached := false                    # does a leg come near this plate at all?
			for k in 2:
				var gap := Geometry3D.get_closest_points_between_segments(hinge + hang * (length * 0.35), hinge + hang * length, legs[k * 2], legs[k * 2] + legs[k * 2 + 1])
				var room := 0.086 + thick + 0.05
				reached = reached or gap[0].distance_squared_to(gap[1]) < room * room
			if not reached:
				break
			for t: float in [0.35, 0.55, 0.75, 1.0]:
				var mid := hinge + hang * (length * t)
				for p: Vector3 in [mid - aside, mid + aside]:
					for k in 2:
						var ap := p - legs[k * 2]
						var way := legs[k * 2 + 1]
						var u := clampf(ap.dot(way) * inv[k], 0.0, 1.0)
						var full := 0.085 - 0.010 * u + thick
						var l2 := (ap - way * u).length_squared()
						if l2 < full * full:
							more = maxf(more, (full - sqrt(l2)) / (length * t))
			if more < 0.002:
				break
			angle = minf(angle + more * 0.8, 1.9)
		rot[me] = Basis(axis, angle) * hips
		if g[7]:
			var flare: Array = fit.get("flare", [0.150, 0.150])
			for k: float in [-0.62, 0.0, 0.62]:
				var a: float = (g[5] + g[6] * k) * g[4]
				var w0: float = flare[0] + flare[1] * 0.03 - 0.050            # the solid reaches inward, so nothing is ever pushed through the plate
				var w1: float = flare[0] + flare[1] * length - 0.050
				var top := hinge + rot[me] * (Vector3(sin(a) * 1.22 * w0, 1.046 - 0.03, cos(a) * w0) - rest[me])
				var low := hinge + rot[me] * (Vector3(sin(a) * 1.22 * w1, 1.046 - length, cos(a) * w1) - rest[me])
				_solid(SKIRT, "skirt", top, low - top, 0.062, 0.062, rot[me] * Vector3(sin(a), 0, cos(a)).normalized())

func _box(label: String, bone: String, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	var i: int = id[bone]
	_solid(KIND.get(label, OTHER), label, pos[i] + rot[i] * a, rot[i] * (b - a), ra, rb)

func _solid(kind: int, label: String, from: Vector3, way: Vector3, ra: float, rb: float, facing := Vector3.ZERO) -> void:
	var i := b_count
	b_count += 1
	if b_kind.size() < b_count:
		for list in [b_kind, b_from, b_way, b_inv, b_r0, b_dr, b_big, b_facing, b_name]:
			list.resize(b_count)
	b_kind[i] = kind
	b_from[i] = from
	b_way[i] = way
	b_inv[i] = 1.0 / maxf(way.length_squared(), 0.000001)
	b_r0[i] = ra
	b_dr[i] = rb - ra
	b_big[i] = maxf(ra, rb)
	b_facing[i] = facing
	b_name[i] = label

## The solids that come nearer than this to a ball
func _near(p: Vector3, radius: float) -> PackedInt32Array:
	var o := PackedInt32Array()
	for i in b_count:
		var ap := p - b_from[i]
		var full := b_big[i] + radius
		if (ap - b_way[i] * clampf(ap.dot(b_way[i]) * b_inv[i], 0.0, 1.0)).length_squared() < full * full:
			o.append(i)
	return o

## The solids that come nearer than this to a straight line
func _near_line(from: Vector3, way: Vector3, radius: float) -> PackedInt32Array:
	var o := PackedInt32Array()
	var middle := from + way * 0.5
	var half := way.length() * 0.5
	for i in b_count:
		var full := b_big[i] + radius + 0.001
		var ap := middle - b_from[i]
		if (ap - b_way[i] * clampf(ap.dot(b_way[i]) * b_inv[i], 0.0, 1.0)).length_squared() > (full + half) * (full + half):
			continue
		var q := Geometry3D.get_closest_points_between_segments(from, from + way, b_from[i], b_from[i] + b_way[i])
		if q[0].distance_squared_to(q[1]) < full * full:
			o.append(i)
	return o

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

## The way out of every solid that comes nearer than this
func _out(p: Vector3, radius: float) -> Vector3:
	return _push_out(p, radius, _near(p, radius))

func _push_out(p: Vector3, radius: float, near: PackedInt32Array) -> Vector3:
	var o := Vector3.ZERO
	for i in near:
		var ap := p - b_from[i]
		var u := clampf(ap.dot(b_way[i]) * b_inv[i], 0.0, 1.0)
		ap -= b_way[i] * u
		var full := b_r0[i] + b_dr[i] * u + radius
		var l2 := ap.length_squared()
		if l2 >= full * full:
			continue
		var l := sqrt(l2)
		var deep := full - l
		var n := ap / l if l > 0.0001 else Vector3(0, 0, 1)
		var facing := b_facing[i]
		var behind := -n.dot(facing)
		if behind > 0.0:      # already behind a hard plate: out through its front, never deeper in
			o += (n + facing * 2.0 * behind) * minf(deep + 2.0 * (b_r0[i] + radius - deep) * behind, 0.10)
		else:
			o += n * deep
	return o

func _out_head(p: Vector3, radius: float) -> Vector3:
	var ap := p - b_from[0]
	var u := clampf(ap.dot(b_way[0]) * b_inv[0], 0.0, 1.0)
	ap -= b_way[0] * u
	var l := ap.length()
	var deep := b_r0[0] + b_dr[0] * u + radius - l
	return (ap / l if l > 0.0001 else Vector3(0, 0, 1)) * deep if deep > 0.0 else Vector3.ZERO

func arm_boxes() -> Array:
	var o: Array = []
	for k in ["L", "R"]:
		var s: Vector3 = pos[id["upperarm" + k]]
		var e: Vector3 = pos[id["forearm" + k]]
		var h: Vector3 = pos[id["hand" + k]]
		o.append([s, e, (0.080 if k == "R" else 0.095) + fit.shoulders * 0.5, 0.075 + fit.arms, "upper arm " + k])
		o.append([e, e.lerp(h, 0.8), 0.055 + fit.arms, 0.045 + fit.arms, "forearm " + k])
	return o

## His arms as solids, but only those that a straight line comes near: [from, way, 1 / length squared, radius, how much thicker at the end]
func _arm_solids(from: Vector3, way: Vector3, radius: float) -> Array:
	var o: Array = []
	for b: Array in arm_boxes():
		var full: float = maxf(b[2], b[3]) + radius + 0.001
		var q := Geometry3D.get_closest_points_between_segments(from, from + way, b[0], b[1])
		if q[0].distance_squared_to(q[1]) < full * full:
			var w: Vector3 = b[1] - b[0]
			o.append([b[0], w, 1.0 / maxf(w.length_squared(), 0.000001), b[2], b[3] - b[2]])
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
