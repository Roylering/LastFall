extends Node3D
## The first map. Knows how high the ground is, what blocks the way, and how the light changes from village to arena.

const LOOK := {      # sky low, sky high, mist, mist thickness, sun colour, sun strength, shade colour, shade strength
	"village": [Color("e9d9b6"), Color("b9c3bd"), Color("dccfae"), 0.0065, Color("ffeccb"), 0.70, Color("c6c6c8"), 0.68],
	"forest": [Color("c9cdb8"), Color("9fb0ab"), Color("a9b5a2"), 0.0130, Color("fff0cc"), 0.64, Color("b6c2c2"), 0.66],
	"arena": [Color("c7c1b8"), Color("8f979e"), Color("b3aca6"), 0.0050, Color("fbeddb"), 0.78, Color("c0c3cb"), 0.70],
}
const ARENA := Vector3.ZERO
const TOP_X := 1.40             # half the size of the measured square over a laid step
const TOP_Z := 0.50
const TOP_CELL := 0.02
const TOP_W := 140

var ground: Image
var path := PackedVector2Array()  # from the village to the arena
var rect: Vector4
var env: Environment
var sun: DirectionalLight3D
var sky: ShaderMaterial
var now: Array = []
var crowd: Node3D
var stair_area: Array = []       # where there are steps at all
var stair_top := PackedFloat32Array()
var ramps: Array = []            # the even lines over the stairs: {line, room}
var stairs: Array = []           # [turned into the step's own directions, height of its top]

func _ready() -> void:
	for q in JSON.parse_string(FileAccess.get_file_as_string("res://world/path.json")):
		path.append(Vector2(q[0], q[1]))
	for one in JSON.parse_string(FileAccess.get_file_as_string("res://world/stairs.json")):
		var line := PackedVector3Array()
		var room := Rect2(one[0][0], one[0][1], 0, 0)
		for q in one:
			line.append(Vector3(q[0], q[2], q[1]))
			room = room.expand(Vector2(q[0], q[1]))
		ramps.append({"line": line, "room": room.grow(2.1)})
	ground = (load("res://world/look/ground_map.res") as Texture2D).get_image()
	rect = (load("res://world/look/ground.tres") as ShaderMaterial).get_shader_parameter("map_rect")
	for piece in get_node("Path").get_children():
		if str(piece.name).begins_with("Stair"):
			var t: Transform3D = piece.transform
			t.basis = t.basis.orthonormalized()
			stairs.append([t.affine_inverse(), piece.position.y])
			if stair_top.is_empty():
				_measure_step(piece.get_node("Shape").mesh)
			var here := Rect2(piece.position.x - 1.5, piece.position.z - 1.5, 3.0, 3.0)
			var joined := false
			for i in stair_area.size():
				if stair_area[i].intersects(here):
					stair_area[i] = stair_area[i].merge(here)
					joined = true
					break
			if not joined:
				stair_area.append(here)
	_light()
	_walls()
	crowd = preload("res://world/crowd.gd").new()
	crowd.name = "Crowd"
	crowd.setup(self)
	add_child(crowd)

## Where his feet stand: the ground, or the top of a laid step
func height(x: float, z: float) -> float:
	var earth := soil(x, z)
	if not stair_area.any(func(r: Rect2): return r.has_point(Vector2(x, z))):
		return earth
	var top := earth
	for s in stairs:
		var p: Vector3 = s[0] * Vector3(x, 0, z)
		if absf(p.x) < TOP_X and absf(p.z) < TOP_Z:
			var stone: float = stair_top[int((p.z + TOP_Z) / TOP_CELL) * TOP_W + int((p.x + TOP_X) / TOP_CELL)]
			if stone > 0.0:
				top = maxf(top, s[1] + stone)
	return top

## The upper face of a laid step, read from the stone itself, so his feet stand on what you see
func _measure_step(mesh: Mesh) -> void:
	stair_top.resize(TOP_W * int(ceil(2.0 * TOP_Z / TOP_CELL)))
	stair_top.fill(0.0)
	var data := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	for i in range(0, order.size(), 3):
		var a := v[order[i]]
		var b := v[order[i + 1]]
		var c := v[order[i + 2]]
		var area := (b.x - a.x) * (c.z - a.z) - (c.x - a.x) * (b.z - a.z)
		if absf(area) < 0.000001:
			continue
		for gz in range(maxi(int((minf(a.z, minf(b.z, c.z)) + TOP_Z) / TOP_CELL), 0), int((maxf(a.z, maxf(b.z, c.z)) + TOP_Z) / TOP_CELL) + 1):
			for gx in range(maxi(int((minf(a.x, minf(b.x, c.x)) + TOP_X) / TOP_CELL), 0), int((maxf(a.x, maxf(b.x, c.x)) + TOP_X) / TOP_CELL) + 1):
				var x := (gx + 0.5) * TOP_CELL - TOP_X
				var z := (gz + 0.5) * TOP_CELL - TOP_Z
				var u := ((x - a.x) * (c.z - a.z) - (c.x - a.x) * (z - a.z)) / area
				var w := ((b.x - a.x) * (z - a.z) - (x - a.x) * (b.z - a.z)) / area
				var k := gz * TOP_W + gx
				if u > -0.02 and w > -0.02 and u + w < 1.02 and k < stair_top.size():
					stair_top[k] = maxf(stair_top[k], a.y + (b.y - a.y) * u + (c.y - a.y) * w)

## He stays in the village, on and beside the path, and in the arena: 9 metres of forest on either side
func keep_in(p: Vector3) -> Vector3:
	var at := Vector2(p.x, p.z)
	if at.length() < 18.5 or (p.z > 93.0 and p.z < 134.5 and absf(p.x) < 27.0):
		return p
	var best := Vector2.ZERO
	for i in path.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(at, path[i], path[i + 1])
		if i == 0 or q.distance_squared_to(at) < best.distance_squared_to(at):
			best = q
	if best.distance_to(at) > 9.0:
		at = best + (at - best).normalized() * 9.0
	return Vector3(at.x, p.y, at.y)

## The even line his body and the camera follow: over a stair a straight ramp through the middle of every step.
## Only his feet read the single steps (height).
func slope(x: float, z: float) -> float:
	var earth := soil(x, z)
	var at := Vector2(x, z)
	for r in ramps:
		if not (r.room as Rect2).has_point(at):
			continue
		var best := 9.0
		var h := earth
		var past := false                 # beyond the foot or the head of the stair the ground counts again
		var line: PackedVector3Array = r.line
		for i in line.size() - 1:
			var a := Vector2(line[i].x, line[i].z)
			var b := Vector2(line[i + 1].x, line[i + 1].z)
			var t := clampf((at - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
			var d := at.distance_to(a.lerp(b, t))
			if d < best:
				best = d
				h = lerpf(line[i].y, line[i + 1].y, t)
				past = (i == 0 and t <= 0.0) or (i == line.size() - 2 and t >= 1.0)
		return lerpf(h, earth, smoothstep(0.0, 0.6, best) if past else smoothstep(1.4, 2.1, best))
	return earth

## Height of the bare ground at a spot
func soil(x: float, z: float) -> float:
	var u := (x - rect.x) / rect.z * ground.get_width() - 0.5
	var v := (z - rect.y) / rect.w * ground.get_height() - 0.5
	var i := clampi(floori(u), 0, ground.get_width() - 2)
	var j := clampi(floori(v), 0, ground.get_height() - 2)
	var a := clampf(u - i, 0.0, 1.0)
	var b := clampf(v - j, 0.0, 1.0)
	return lerpf(lerpf(ground.get_pixel(i, j).a, ground.get_pixel(i + 1, j).a, a), lerpf(ground.get_pixel(i, j + 1).a, ground.get_pixel(i + 1, j + 1).a, a), b)

func _light() -> void:
	sky = ShaderMaterial.new()
	sky.shader = load("res://world/look/sky.gdshader")
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	env.sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	var w := WorldEnvironment.new()
	w.environment = env
	add_child(w)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -52, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 46.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.28
	sun.shadow_bias = 0.06
	add_child(sun)
	mood(Vector3(0, 0, 128), 1.0)

## Tells the world where he stands and where the camera is, so it draws only what matters. all = decide everything now.
func look(eye: Vector3, all := false) -> void:
	crowd.look(eye, all)
	get_node("Arena").visible = yard_seen(eye)
	for g in ["Village", "People"]:
		get_node(g).visible = eye.z > 40.0
	get_node("People").process_mode = PROCESS_MODE_INHERIT if eye.z > 40.0 else PROCESS_MODE_DISABLED

func yard_seen(eye: Vector3) -> bool:
	return Vector2(eye.x, eye.z).length() < 72.0

## Introduces the ronin to everyone who may look up or run away
func meet(ronin: Node3D) -> void:
	for p in get_node("People").get_children():
		p.stranger = ronin
	for a in get_node("Animals").get_children():
		a.stranger = ronin
		a.world = self
		if a.stroked:
			for p in get_node("People").get_children():
				if p.who == "child":
					p.friend = a

## How the place feels at this spot. Called every frame with a small amount, so it drifts.
func mood(at: Vector3, amount := 1.0) -> void:
	var wood := smoothstep(98.0, 78.0, at.z)
	var yard := smoothstep(31.0, 22.0, Vector2(at.x, at.z).length())
	var goal: Array = []
	for i in 8:
		var v = lerp(lerp(LOOK.village[i], LOOK.forest[i], wood), LOOK.arena[i], yard)
		goal.append(v if now.is_empty() else lerp(now[i], v, amount))
	now = goal
	sky.set_shader_parameter("low", now[0])
	sky.set_shader_parameter("high", now[1])
	env.fog_light_color = now[2]
	env.fog_density = now[3]
	sun.light_color = now[4]
	sun.light_energy = now[5]
	env.ambient_light_color = now[6]
	env.ambient_light_energy = now[7]

## Reads every piece in the scene and builds what he bumps into. Move a house in the editor and its walls move with it.
func _walls() -> void:
	var walls := Node3D.new()
	walls.name = "Walls"
	add_child(walls)
	_roofs()
	for a in get_node("Animals").get_children():
		if a.stroked:                    # the dog stands still, so he walks round it
			for k in [-0.18, 0.18]:
				var side := CollisionShape3D.new()
				var round := CylinderShape3D.new()
				round.radius = 0.22
				round.height = 3.0
				side.shape = round
				side.position = a.transform * Vector3(0, 0, k)
				_wall(walls, side)
	for group in get_children():
		for piece in group.get_children():
			if piece.has_meta("walk_over"):
				continue
			var t: Transform3D = group.transform * piece.transform
			var turn := atan2(-t.basis.x.z, t.basis.x.x)
			var size := t.basis.x.length()
			if piece.has_meta("solid"):
				# As tall as it really is, so the camera can look over bales and woodpiles
				var tall := 3.2
				if piece.has_node("Shape") and not piece.has_node("FarShape"):
					tall = clampf(piece.get_node("Shape").mesh.get_aabb().end.y * t.basis.y.length() + 0.05, 0.5, 3.2)
				elif piece.has_node("Top"):
					tall = 1.7
				for s in piece.get_meta("solid"):
					var shape := CollisionShape3D.new()
					if s.size() == 3:
						var c := CylinderShape3D.new()
						c.radius = s[2] * size
						c.height = tall + 1.5
						shape.shape = c
					else:
						var b := BoxShape3D.new()
						b.size = Vector3(s[2] * 2.0 * size, tall + 1.5, s[3] * 2.0 * size)
						shape.shape = b
						shape.rotation.y = turn
					shape.position = t * Vector3(s[0], 0, s[1]) + Vector3(0, (tall - 1.5) * 0.5, 0)
					_wall(walls, shape, s.size() == 3 or str(piece.name).get_slice(" ", 0) in ["Signpost", "Banner", "Fence", "Washing"])
			elif piece.has_meta("hull"):
				var points: PackedVector3Array = piece.get_meta("hull")
				var world_points := PackedVector3Array()
				for p in points:
					world_points.append(t.basis * p)
				var hull := ConvexPolygonShape3D.new()
				hull.points = world_points
				var shape := CollisionShape3D.new()
				shape.shape = hull
				shape.position = t.origin
				_wall(walls, shape)

## One body for every 10 metres: far quicker to walk among than a single huge one
## thin = a post, a trunk, a person: he bumps into it, the camera may look past it but never stops inside it
func _wall(walls: Node3D, shape: CollisionShape3D, thin := false) -> void:
	var cell := "%d %d" % [floori(shape.position.x / 10.0), floori(shape.position.z / 10.0)] + (" posts" if thin else "")
	var body: StaticBody3D = walls.get_node_or_null(cell)
	if body == null:
		body = StaticBody3D.new()
		body.name = cell
		body.collision_layer = 4 if thin else 1
		walls.add_child(body)
	body.add_child(shape)

## Roofs reach out over the walls. He walks under them, but the camera must not climb through them.
func _roofs() -> void:
	var body := StaticBody3D.new()
	body.name = "Roofs"
	body.collision_layer = 2
	add_child(body)
	for piece in get_node("Village").get_children():
		if not piece.has_node("Shape") or piece.has_node("FarShape") or not piece.has_meta("solid"):
			continue
		var mesh: Mesh = piece.get_node("Shape").mesh
		if mesh.get_aabb().end.y < 2.4:
			continue
		var low := Vector3(99, 99, 99)
		var high := -low
		for v in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var beyond: bool = v.y > 1.55
			for s in piece.get_meta("solid"):
				var reach: float = s[2] if s.size() == 3 else 0.0
				if absf(v.x - s[0]) < (reach if s.size() == 3 else s[2]) + 0.35 and absf(v.z - s[1]) < (reach if s.size() == 3 else s[3]) + 0.35:
					beyond = false
			if beyond:
				low = low.min(v)
				high = high.max(v)
		if low.y > 90.0:
			continue
		var top := mesh.get_aabb().end.y
		var t: Transform3D = get_node("Village").transform * piece.transform
		var hull := ConvexPolygonShape3D.new()
		var points := PackedVector3Array()
		for x in [low.x, high.x]:
			for z in [low.z, high.z]:
				points.append(t.basis * Vector3(x, low.y, z))
				points.append(t.basis * Vector3(x, minf(low.y + 0.5, top), z))        # the thick edge of the thatch
				points.append(t.basis * Vector3(x * 0.45 + (low.x + high.x) * 0.275, top, lerpf(low.z, high.z, 0.5)))
		hull.points = points
		var shape := CollisionShape3D.new()
		shape.shape = hull
		shape.position = t.origin
		body.add_child(shape)
		print_verbose("roof ", piece.name, " from ", low, " to ", high)
