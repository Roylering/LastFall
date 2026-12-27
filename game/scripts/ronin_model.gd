extends "res://scripts/fighter_model.gd"
## The ronin: a real 3D model with a skeleton (characters/ronin.glb).
## This script decides WHAT he is doing. ronin_moves.gd holds the poses and timing,
## and ronin_body.gd turns them into bones, with both hands on the sword and nothing inside his body.

const SCENE = preload("res://characters/ronin.glb")
const Body = preload("res://scripts/ronin_body.gd")
const Moves = preload("res://scripts/ronin_moves.gd")
const Faces = preload("res://scripts/ronin_faces.gd")
const Armory = preload("res://scripts/armory.gd")
const Outfit = preload("res://scripts/ronin_outfit.gd")
const OUTLINE := 0.006
const ROOM := 20                 # 5 ends of solids that sleeves and coat give way to, their 5 other ends, 4 and 4 for the hair, hip, chest
const CLOTH := ["kimono", "collar", "under", "coat", "lining", "hakama", "belt", "wrap", "patchA", "patchB"]

# What differs between characters (see ganzo_model.gd)
var scene_file: PackedScene = SCENE
var body_script: GDScript = Body
var moves: GDScript = Moves
var book: GDScript = Faces      # his expressions
var size := 1.0                 # 1 = the ronin's 175 cm

var root: Node3D
var skeleton: Skeleton3D
var body: Body
var library := {}              # pose name -> list of numbers
var now := PackedFloat32Array()  # the pose he is in
var from := PackedFloat32Array() # the pose he was in when the current move began
var clip: Array = []           # [[seconds, pose], ...] for the current move
var clip_name := ""
var clip_time := 0.0
var last_t := 0.0
var drawn: Array = []
var sheathed: Array = []
var stopper: Array = []
static var watch := Callable()  # tests listen here
static var held_clock := -1.0   # tests stop the clock here (milliseconds); below 0 = the real time
var heft := 0.0                # 0 = road clothes or lighter, 1 = the heaviest armor: he sits lower in his knees
var outfit_parts: Array = []    # the pieces of the armor he wears (see ronin_outfit.gd)
var whole: RefCounted           # draws all of that in one piece from a few steps away (whole_body.gd)
var hair_swing := Vector2.ZERO
var pace := 0.0
var step := Vector2.ZERO        # walking direction as he sees it
var walk := 0.0
var cloth_mats: Array = []
var room := PackedFloat32Array()      # where his solid parts are, four numbers each: the shaders of all his cloth read it from one small picture (make_room.gdshaderinc)
var room_image: Image
var room_picture: ImageTexture
var last_plane := Vector4.INF
var clip_keys: Array = []             # the keys of the current move, ready to be read: [seconds, pose, speed through it]
var face_kind := {}                   # face shape -> 1: closes an eye, 2: moves an eye, 0: neither
var face_shown := {}                  # face shape -> what the meshes were told last
var face_mixes := {}                  # expression -> its shapes, worked out once
var face_parts := {}            # face shape -> [[mesh, number], ...]
var face := {}                  # face shape -> how much of it he shows now
var face_plan: Array = []       # [[seconds, expression], ...] for the current move
var face_name := "calm"
var story_face := ""            # set by express(); wins over the fighting faces
var story_time := 0.0
var blink := 0.0                # counts down through one blink
var next_blink := 2.0

func setup(owner_: Node3D, _cloth: Color, _armor: Color, _trim: Color, _crest: bool) -> void:
	fighter = owner_
	room.resize(ROOM * 4)
	room_image = Image.create_empty(ROOM, 1, false, Image.FORMAT_RGBAF)
	room_picture = ImageTexture.create_from_image(room_image)
	var scene: Node3D = scene_file.instantiate()
	root = scene
	scene.scale = Vector3.ONE * size
	scene.rotation.y = PI   # the model faces +Z, fighters face -Z
	add_child(scene)
	skeleton = scene.find_children("*", "Skeleton3D", true, false)[0]
	for m in scene.find_children("*", "MeshInstance3D", true, false):
		_paint(m)
	for shape: String in face_parts:
		face[shape] = 0.0
		face_kind[shape] = 1 if shape.begins_with("eye_close") else (2 if shape.begins_with("eye_") else 0)
	body = body_script.new()
	body.setup(skeleton)
	if scene_file == SCENE:
		Outfit.wear(self, Armory.ALL[Armory.worn], Armory.style)
	else:
		Outfit.in_one_piece(self, str(scene_file.resource_path.get_file().get_basename()) + "_0")
	for id in moves.POSE:
		library[id] = body.pack(moves.POSE[id])
	now = library.relaxed.duplicate()
	from = now
	_make_glint(self, Vector3.ZERO)

## Gives one piece of the model our paint, its ink outline, and the way it moves aside for arms and sword.
func _paint(m: MeshInstance3D) -> void:
	var part := str(m.name)
	var source: BaseMaterial3D = m.mesh.surface_get_material(0)
	var cloth := part.get_slice("_", 1) in CLOTH or source.roughness > 0.95       # armor marks its cloth this way
	var mat := ShaderMaterial.new()
	mat.shader = Kit.TOON
	mat.set_shader_parameter("color", Color(source.albedo_color.srgb_to_linear() * 0.8, 1.0).linear_to_srgb())
	if source.emission_enabled:                   # armor keeps the colour of its second dye here
		mat.set_shader_parameter("stain", Color(source.emission.srgb_to_linear() * 0.8, 1.0).linear_to_srgb())
	mat.set_shader_parameter("hatch", 0.0 if cloth else 0.35)
	mat.set_shader_parameter("brush", 1.0 if cloth else 0.0)
	if part.begins_with("ink") or part.begins_with("cink") or part.begins_with("sink"):
		mat.set_shader_parameter("hatch", 0.0)   # drawn on: eyes, beard, folds, stitches
	else:
		var ink := ShaderMaterial.new()
		ink.shader = Kit.INK
		ink.set_shader_parameter("width", OUTLINE)
		ink.set_shader_parameter("vary", 1.0)
		mat.next_pass = ink
	m.material_override = mat
	m.custom_aabb = AABB(Vector3(-2.5, -1.0, -2.5), Vector3(5, 5, 5))      # always drawn, however far he leaps or bends
	var kind := 0
	if part.begins_with("sleeve") or part.begins_with("sink"):
		kind = 1
	elif part.begins_with("cink") or part.begins_with("cloth") or part.trim_suffix("_knot") in ["body_kimono", "body_collar", "body_under", "body_coat", "body_lining", "body_hakama", "body_belt"]:
		kind = 2
	elif part.begins_with("body_hair"):
		kind = 3
	if kind > 0:
		for c in [mat, mat.next_pass]:
			if c == null:
				continue
			c.set_shader_parameter("cloth", kind)
			c.set_shader_parameter("room", room_picture)
			cloth_mats.append(c)
	painted.append(mat)
	for i in m.get_blend_shape_count():
		face_parts.get_or_add(str(m.mesh.get_blend_shape_name(i)), []).append([m, i])
	if part.begins_with("drawn"):
		drawn.append(m)
	elif part.begins_with("sheathed"):
		sheathed.append(m)
	elif part.begins_with("stopper") or part.begins_with("gourd_"):
		stopper.append(m)

## Called every frame with the name of what he should be doing.
func _blend(_want: String, _k: float) -> void:
	animate(get_process_delta_time())

func animate(dt: float) -> void:
	if fighter.duel.phase == fighter.duel.Phase.CALM:
		dt *= fighter.S.PAUSE_TIME_SCALE
	var st = fighter.State
	# Before the duel, and after winning it, he stands with the sword in its scabbard.
	var at_rest: bool = fighter.duel.phase == fighter.duel.Phase.INTRO \
		or (fighter.duel.phase == fighter.duel.Phase.OVER and fighter.hp > 0.0 and fighter.duel.over_time > 0.8)
	var state_name: String = st.keys()[fighter.state]
	var key := state_name
	if fighter.state == st.ATTACK:
		key = "ATTACK " + fighter.move_id
	elif parry_flash > 0.0 and fighter.state in [st.IDLE, st.GUARD]:
		key = "PARRY"
	if at_rest:
		key = "REST" if fighter.duel.phase == fighter.duel.Phase.INTRO or clip_name == "REST" else "SHEATHE"
		if clip_name == "SHEATHE" and clip_time > clip[-1][0]:
			key = "REST"
	elif key == "IDLE" and (clip_name == "REST" or (clip_name == "DRAW" and clip_time < clip[-1][0])):
		key = "DRAW"
	# A new move starts from whatever pose he is in, so nothing ever jumps.
	if key != clip_name or (fighter.t < last_t and key not in ["PARRY", "REST", "SHEATHE", "DRAW"]):
		clip_name = key
		clip_time = 0.0
		now[Body.SPIN] = wrapf(now[Body.SPIN], -180.0, 180.0)      # a full turn ends where it began
		from = now.duplicate()
		clip = _clip_for(key)
		_ready_keys()
		face_plan = _face_plan(key)
	last_t = fighter.t
	clip_time += dt
	if clip.is_empty():
		var target: PackedFloat32Array = library.idle
		var speed := 11.0
		if at_rest:
			target = library.relaxed
			speed = 5.0
		elif fighter.state == st.GUARD:
			target = library.guard
			speed = 26.0
		now = Body.mix_pose(now, target, 1.0 - exp(-speed * dt))
	else:
		now = _sample(clip_time if key in ["PARRY", "DRAW", "SHEATHE"] else fighter.t)
	_make_face(dt)
	var away: bool = now[Body.SHEATHED] > 0.985      # the blade is home: swap to the sheathed sword
	for m in drawn:
		m.visible = not away
	for m in sheathed:
		m.visible = away
	for m in stopper:
		m.visible = now[Body.GOURD] < 0.15     # he pulls the stopper and unhooks the string to drink

## Works out the timing of a move from the numbers in settings.gd.
func _clip_for(key: String) -> Array:
	var out: Array = []
	if key.begins_with("ATTACK"):
		var m: Dictionary = fighter.move
		for k in moves.ATTACK[m.pose]:
			var w: Array = k[0]
			out.append([w[0] * m.windup + w[1] + w[2] * maxf(m.active + m.recover - w[1], 0.0), library[k[1]]])
	elif moves.REACTION.has(key):
		var length: float = {"DODGE": fighter.dodge_time(), "ITEM": fighter.S.POTION_TIME, "PARRY": 0.32}.get(key, fighter.state_length)
		for k in moves.REACTION[key]:
			var ends_with_state: bool = k[0] < 0.0 or is_same(k, moves.REACTION[key][-1])
			var when: float = length + k[0] if ends_with_state and key not in ["ITEM", "PARRY", "DRAW", "SHEATHE", "KO"] else k[0]
			out.append([when, library[k[1]]])
	# Keep the keys in order even when a state is very short
	var last := 0.0
	for k in out:
		k[0] = maxf(k[0], last + 0.012)
		last = k[0]
	return out

## Shows an expression for the story, on top of whatever he is doing. seconds = 0 keeps it until express("").
func express(id: String, seconds := 0.0) -> void:
	story_face = id
	story_time = seconds

func _face_plan(key: String) -> Array:
	var out: Array = []
	for k in book.MOVES.get(key, []):
		var when: float
		if k[0] is Array:
			var m: Dictionary = fighter.move
			when = k[0][0] * m.windup + k[0][1] + k[0][2] * maxf(m.active + m.recover - k[0][1], 0.0)
		else:
			when = k[0] if k[0] >= 0.0 else fighter.state_length + k[0]
		out.append([when, k[1]])
	return out

func _make_face(dt: float) -> void:
	if story_time > 0.0:
		story_time -= dt
		if story_time <= 0.0:
			story_face = ""
	face_name = "calm"
	if fighter.state == fighter.State.IDLE and fighter.hp < fighter.max_hp * book.WORN_BELOW:
		face_name = "worn"
	var t: float = clip_time if clip_name in ["PARRY", "DRAW", "SHEATHE"] else fighter.t
	for k in face_plan:
		if t >= k[0]:
			face_name = k[1]
	if story_face != "":
		face_name = story_face
	if not face_mixes.has(face_name):
		face_mixes[face_name] = book.mix(face_name)
	var want: Dictionary = face_mixes[face_name]
	if face_name in ["dazed", "worn"]:      # his mouth opens and closes with each breath
		want = want.duplicate()
		want.mouth_open *= 0.72 + 0.36 * sin(fighter.t * 5.2 - 0.6)
	var k: float = 1.0 - exp(-book.SPEED.get(face_name, 20.0) * dt)
	for shape in face:
		face[shape] = lerpf(face[shape], want.get(shape, 0.0), k)
	# Blinking, slower when he is dazed
	next_blink -= dt
	blink = maxf(blink - dt, 0.0)
	if next_blink <= 0.0:
		blink = 0.42 if face_name == "dazed" else 0.20
		next_blink = randf_range(0.7, 1.3) if face_name == "dazed" else randf_range(2.2, 5.5)
	var whole := 0.42 if face_name == "dazed" else 0.20
	var shut := clampf(minf((whole - blink) / (whole * 0.3), blink / (whole * 0.55)), 0.0, 1.0) if blink > 0.0 else 0.0
	for shape: String in face:
		var v: float = face[shape]
		match face_kind[shape]:
			1: v = maxf(v, shut)
			2: v *= 1.0 - shut
		if absf(v) < 0.0002:
			v = 0.0
		var was: float = face_shown.get(shape, -9.0)
		if v == was or (absf(v - was) < 0.0005 and v != 0.0):      # nothing anybody could see
			continue
		face_shown[shape] = v
		for p in face_parts[shape]:
			p[0].set_blend_shape_value(p[1], v)

## A smooth curve through the keys, starting from the pose he was in.
func _sample(t: float) -> PackedFloat32Array:
	var last: Array = clip_keys[-1]
	if t >= last[0]:
		return last[1]
	var i := 0
	while t > clip_keys[i + 1][0]:
		i += 1
	var a: PackedFloat32Array = clip_keys[i][1]
	var b: PackedFloat32Array = clip_keys[i + 1][1]
	var ma: PackedFloat32Array = clip_keys[i][2]
	var mb: PackedFloat32Array = clip_keys[i + 1][2]
	var span: float = clip_keys[i + 1][0] - clip_keys[i][0]
	var u := clampf((t - clip_keys[i][0]) / span, 0.0, 1.0)
	var o := a.duplicate()
	var h00 := (1.0 + 2.0 * u) * (1.0 - u) * (1.0 - u)
	var h10 := u * (1.0 - u) * (1.0 - u) * span
	var h01 := u * u * (3.0 - 2.0 * u)
	var h11 := u * u * (u - 1.0) * span
	for n in Body.SIZE:
		o[n] = h00 * a[n] + h10 * ma[n] + h01 * b[n] + h11 * mb[n]
	return o

## The keys of a move with everything that stays the same while it runs: the short way round for turns, and the speed through each key
func _ready_keys() -> void:
	clip_keys = [[0.0, from, null]]
	for k in clip:
		clip_keys.append([k[0], Body.align(clip_keys[-1][1], k[1]), null])
	for i in clip_keys.size():
		var speed := PackedFloat32Array()
		speed.resize(Body.SIZE)
		if i > 0 and i < clip_keys.size() - 1:
			for n in Body.SIZE:
				speed[n] = _slope(clip_keys, i, n)
		clip_keys[i][2] = speed

## Speed through a key. Zero where the motion stops or turns back, so it never overshoots.
func _slope(keys: Array, i: int, n: int) -> float:
	var before: float = (keys[i][1][n] - keys[i - 1][1][n]) / (keys[i][0] - keys[i - 1][0])
	var after: float = (keys[i + 1][1][n] - keys[i][1][n]) / (keys[i + 1][0] - keys[i][0])
	if before * after <= 0.0:
		return 0.0
	return 2.0 * before * after / (before + after)

func _apply_pose(dt: float) -> void:
	var travelled := fighter.position - last_pos
	last_pos = fighter.position
	if dt > 0.0:
		var walking: bool = fighter.state in [fighter.State.IDLE, fighter.State.GUARD]
		var local: Vector3 = travelled.rotated(Vector3.UP, -fighter.rotation.y) / dt
		var seen := Vector2(-local.x, -local.z)            # the model faces the other way round
		pace = lerpf(pace, clampf(seen.length() / 3.0 / size, 0.0, 1.0) if walking else 0.0, clampf(dt * 10.0, 0.0, 1.0))
		if seen.length() > 0.3:
			step = step.lerp(seen.normalized(), clampf(dt * 10.0, 0.0, 1.0))
		walk += travelled.length() / size / lerpf(1.20, 1.40, absf(step.y))
		hair_swing = hair_swing.lerp(Vector2(clampf(-local.z * 0.07, -0.5, 0.6), clampf(local.x * 0.07, -0.4, 0.4)), clampf(dt * 7.0, 0.0, 1.0))
	root.rotation.y = PI + deg_to_rad(now[Body.SPIN])
	var v := now.duplicate()
	if pace > 0.01:
		_walk_cycle(v)
	if fighter.state == fighter.State.DODGE:
		_dodge_lean(v)
	var breath := sin((Time.get_ticks_msec() if held_clock < 0.0 else held_clock) * 0.0022)
	v[Body.HIP + 1] += breath * 0.004 - 0.016 * heft * (1.0 - v[Body.FLIP])
	if fighter.state == fighter.State.STAGGERED:      # out of breath: shoulders heave, head sways
		var heave := sin(fighter.t * 5.2) * v[Body.FLIP]
		v[Body.LEAN] += heave * 7.5
		v[Body.GRIP + 1] += heave * 0.012
		v[Body.NOD] += sin(fighter.t * 5.2 - 0.9) * 6.0 * v[Body.FLIP]
		v[Body.HIP + 1] += heave * 0.030
		v[Body.ROLL] += sin(fighter.t * 2.1) * 3.5 * v[Body.FLIP]
	v[Body.GRIP + 1] += breath * 0.003 * (1.0 - v[Body.FLIP])
	body.solve(v, Basis(Vector3.RIGHT, hair_swing.x * 0.7) * Basis(Vector3.BACK, hair_swing.y * 0.7))
	_make_room()
	_tip_glint()
	if whole != null and is_inside_tree():
		var eye := get_viewport().get_camera_3d()
		if eye != null:
			whole.look_from(eye)

## The warning flash sits near the end of the weapon.
func _tip_glint() -> void:
	glint.global_position = skeleton.global_transform * (body.sword_at + body.sword_basis.x * (body.weapon_points[-1] - 0.05))

## Steps that match the ground: a planted foot moves back exactly as fast as he moves forward.
func _walk_cycle(v: PackedFloat32Array) -> void:
	var reach := Vector2(0.27, 0.33) * pace
	v[Body.FOOT_L + 1] *= 1.0 - 0.75 * pace * absf(step.y)
	v[Body.FOOT_R + 1] *= 1.0 - 0.75 * pace * absf(step.y)
	for f in [[Body.FOOT_L, 0.0], [Body.FOOT_R, 0.5]]:
		var u := fposmod(walk + f[1], 1.0)
		var along := 1.0 - 4.0 * u                # planted: front to back
		var lift := 0.0
		if u > 0.5:                               # in the air: back to front
			var w := (u - 0.5) * 2.0
			along = -1.0 + 2.0 * smoothstep(0.0, 1.0, w)
			lift = sin(w * PI)
		v[f[0]] += step.x * along * reach.x
		v[f[0] + 1] += step.y * along * reach.y
		v[f[0] + 3] += lift * 0.10 * pace
		v[f[0] + 4] += lift * 26.0 * pace * maxf(step.y, 0.2)
	# The body answers the legs: hips turn, shoulders turn back, weight drops on each step, the sword trails
	var swing := cos(walk * TAU)
	var bounce := cos(walk * TAU * 2.0)
	v[Body.HYAW] += -swing * 9.0 * pace * step.y
	v[Body.TWIST] += swing * 14.0 * pace * step.y
	v[Body.HIP] += sin(walk * TAU) * 0.018 * pace
	v[Body.HIP + 1] += (-0.040 - 0.020 * bounce) * pace
	v[Body.LEAN] += (7.0 * step.y + 1.5 * bounce) * pace
	v[Body.ROLL] += (-step.x * 5.0 + sin(walk * TAU) * 1.8) * pace
	v[Body.NOD] -= 1.2 * bounce * pace
	v[Body.GRIP] += sin(walk * TAU - 0.7) * 0.014 * pace
	v[Body.GRIP + 1] += cos(walk * TAU * 2.0 - 1.2) * 0.013 * pace

## He throws his weight the way he dodges: pushes off one foot and lands on the other.
func _dodge_lean(v: PackedFloat32Array) -> void:
	var d: Vector3 = fighter.dodge_vector.rotated(Vector3.UP, -fighter.rotation.y)
	var way := Vector2(-d.x, -d.z)
	var u := clampf(fighter.t / fighter.dodge_time(), 0.0, 1.0)
	var s := sin(PI * u)
	v[Body.LEAN] += way.y * 16.0 * s
	v[Body.ROLL] -= way.x * 20.0 * s
	v[Body.HIP] += way.x * 0.12 * s
	v[Body.HIP + 2] += way.y * 0.08 * s
	var lead: int = Body.FOOT_L if way.x > 0.3 or (absf(way.x) <= 0.3 and way.y < 0.0) else Body.FOOT_R
	var push: int = Body.FOOT_R if lead == Body.FOOT_L else Body.FOOT_L
	v[lead] += way.x * 0.20 * s
	v[lead + 1] += way.y * 0.18 * s
	v[lead + 3] += 0.10 * sin(PI * clampf(u * 1.5, 0.0, 1.0))
	v[push] -= way.x * 0.08 * s
	v[push + 1] -= way.y * 0.10 * s
	v[push + 4] += 30.0 * s

## Tells the clothing and hair where the solid parts are, so they move out of the way.
func _make_room() -> void:
	for k in 2:                                  # left, right
		var j := 1 - k                           # ronin_body.gd counts the right one first
		var elbow := body.pos[body.F[j]]
		var wrist := body.pos[body.H[j]]
		_solid_at(k * 2, 5 + k * 2, elbow, 0.052, wrist, 0.038)
		_solid_at(k * 2 + 1, 6 + k * 2, wrist, 0.042, wrist + body.rot[body.H[j]] * body.hand_u["R" if k else "L"] * (body.fist.x + 0.001), 0.044)
		var top := body.pos[body.U[j]]
		_solid_at(12 + k, 16 + k, top, 0.096 + body.fit.shoulders, top.lerp(elbow, 0.4), 0.096 + body.fit.shoulders)
	if body.has_scabbard:
		var i: int = body.b_count - 1                     # always the last of his solids
		_solid_at(4, 9, body.b_from[i], 0.027, body.b_from[i] + body.b_way[i], 0.027)
	else:
		_solid_at(4, 9, Vector3(0, -9, 0), 0.01, Vector3(0, -9, 0.1), 0.01)
	for k in 2:
		var i: int = Body.CHEST + k                       # chest, ribs
		_solid_at(10 + k, 14 + k, body.b_from[i], body.b_r0[i] + 0.008, body.b_from[i] + body.b_way[i], body.b_r0[i] + body.b_dr[i] + 0.008)
	_solid_at(18, 19, body.pos[body.i_hips], 0.0, body.pos[body.i_chest], 0.0)
	room_image.set_data(ROOM, 1, false, Image.FORMAT_RGBAF, room.to_byte_array())
	room_picture.update(room_image)
	var plane := body.scabbard_mouth(now)
	if plane != last_plane:
		last_plane = plane
		for m in drawn:
			m.material_override.set_shader_parameter("hide_past", plane)
			m.material_override.next_pass.set_shader_parameter("hide_past", plane)
	if watch.is_valid():
		watch.call(self)

func _solid_at(i: int, j: int, a: Vector3, ra: float, b: Vector3, rb: float) -> void:
	i *= 4
	j *= 4
	room[i] = a.x
	room[i + 1] = a.y
	room[i + 2] = a.z
	room[i + 3] = ra
	room[j] = b.x
	room[j + 1] = b.y
	room[j + 2] = b.z
	room[j + 3] = rb
