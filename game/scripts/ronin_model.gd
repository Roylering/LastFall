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
var heft := 0.0                # 0 = road clothes or lighter, 1 = the heaviest armor: he sits lower in his knees
var outfit_parts: Array = []    # the pieces of the armor he wears (see ronin_outfit.gd)
var hair_swing := Vector2.ZERO
var pace := 0.0
var step := Vector2.ZERO        # walking direction as he sees it
var walk := 0.0
var cloth_mats: Array = []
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
	var scene: Node3D = scene_file.instantiate()
	root = scene
	scene.scale = Vector3.ONE * size
	scene.rotation.y = PI   # the model faces +Z, fighters face -Z
	add_child(scene)
	skeleton = scene.find_children("*", "Skeleton3D", true, false)[0]
	for m in scene.find_children("*", "MeshInstance3D", true, false):
		_paint(m)
	for shape in face_parts:
		face[shape] = 0.0
	body = body_script.new()
	body.setup(skeleton)
	if scene_file == SCENE:
		Outfit.wear(self, Armory.ALL[Armory.worn], Armory.style)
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
	if fighter.duel.phase == fighter.duel.Phase.PLANNING:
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
	var want: Dictionary = book.mix(face_name)
	if face_name in ["dazed", "worn"]:      # his mouth opens and closes with each breath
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
		if shape.begins_with("eye_close"):
			v = maxf(v, shut)
		elif shape.begins_with("eye_"):
			v *= 1.0 - shut
		for p in face_parts[shape]:
			p[0].set_blend_shape_value(p[1], v)

## A smooth curve through the keys, starting from the pose he was in.
func _sample(t: float) -> PackedFloat32Array:
	var keys: Array = [[0.0, from]] + clip
	for i in range(1, keys.size()):
		keys[i] = [keys[i][0], Body.align(keys[i - 1][1], keys[i][1])]
	if t >= keys[-1][0]:
		return keys[-1][1]
	var i := 0
	while t > keys[i + 1][0]:
		i += 1
	var a: PackedFloat32Array = keys[i][1]
	var b: PackedFloat32Array = keys[i + 1][1]
	var span: float = keys[i + 1][0] - keys[i][0]
	var u := clampf((t - keys[i][0]) / span, 0.0, 1.0)
	var o := a.duplicate()
	var h00 := (1.0 + 2.0 * u) * (1.0 - u) * (1.0 - u)
	var h10 := u * (1.0 - u) * (1.0 - u)
	var h01 := u * u * (3.0 - 2.0 * u)
	var h11 := u * u * (u - 1.0)
	for n in Body.SIZE:
		var ma := _slope(keys, i, n) * span
		var mb := _slope(keys, i + 1, n) * span
		o[n] = h00 * a[n] + h10 * ma + h01 * b[n] + h11 * mb
	return o

## Speed through a key. Zero where the motion stops or turns back, so it never overshoots.
func _slope(keys: Array, i: int, n: int) -> float:
	if i == 0 or i == keys.size() - 1:
		return 0.0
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
	var breath := sin(Time.get_ticks_msec() * 0.0022)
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
	var a: Array = []
	var b: Array = []
	for k in ["L", "R"]:
		var elbow: Vector3 = body.pos[body.id["forearm" + k]]
		var wrist: Vector3 = body.pos[body.id["hand" + k]]
		var knuckles: Vector3 = wrist + body.rot[body.id["hand" + k]] * body.hand_u[k] * (body.fist.x + 0.001)
		a.append(Vector4(elbow.x, elbow.y, elbow.z, 0.052))
		b.append(Vector4(wrist.x, wrist.y, wrist.z, 0.038))
		a.append(Vector4(wrist.x, wrist.y, wrist.z, 0.042))
		b.append(Vector4(knuckles.x, knuckles.y, knuckles.z, 0.044))
	var solid := {}
	for x in body.boxes:
		solid[x[4]] = x
	if body.has_scabbard:
		var s: Array = solid.scabbard
		a.append(Vector4(s[0].x, s[0].y, s[0].z, 0.027))
		b.append(Vector4(s[1].x, s[1].y, s[1].z, 0.027))
	else:
		a.append(Vector4(0, -9, 0, 0.01))
		b.append(Vector4(0, -9, 0.1, 0.01))
	var c: Array = []
	var d: Array = []
	for x in ["chest", "ribs"]:
		c.append(Vector4(solid[x][0].x, solid[x][0].y, solid[x][0].z, solid[x][2] + 0.008))
		d.append(Vector4(solid[x][1].x, solid[x][1].y, solid[x][1].z, solid[x][3] + 0.008))
	for k in ["L", "R"]:
		var top: Vector3 = body.pos[body.id["upperarm" + k]]
		var low: Vector3 = top.lerp(body.pos[body.id["forearm" + k]], 0.4)
		c.append(Vector4(top.x, top.y, top.z, 0.096 + body.fit.shoulders))
		d.append(Vector4(low.x, low.y, low.z, 0.096 + body.fit.shoulders))
	for m in cloth_mats:
		m.set_shader_parameter("arm_from", a)
		m.set_shader_parameter("arm_to", b)
		m.set_shader_parameter("body_from", c)
		m.set_shader_parameter("body_to", d)
		m.set_shader_parameter("hip_at", body.pos[body.id.hips])
		m.set_shader_parameter("chest_at", body.pos[body.id.chest])
	var plane := body.scabbard_mouth(now)
	for m in drawn:
		m.material_override.set_shader_parameter("hide_past", plane)
		m.material_override.next_pass.set_shader_parameter("hide_past", plane)
	if watch.is_valid():
		watch.call(self)
