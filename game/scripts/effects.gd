extends Node3D
## Small bursts and rings when blades meet, and shockwaves along the ground.

const Kit = preload("res://scripts/draw_kit.gd")
const ROCKS := 44

func _flat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func burst(at: Vector3, color: Color, count: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mat := _flat(color)
	for i in count:
		var bit := MeshInstance3D.new()
		bit.mesh = _splinter()
		bit.material_override = mat
		var size := Vector3(0.05, 0.05, randf_range(0.15, 0.42))
		add_child(bit)
		var dir := Vector3(randf_range(-1, 1), randf_range(-0.4, 1), randf_range(-1, 1)).normalized()
		bit.position = at + dir * 0.1
		bit.look_at(at + dir * 2.0 + Vector3(0.001, 0, 0))
		bit.scale = size
		var tw := create_tween()
		tw.tween_property(bit, "position", at + dir * randf_range(0.6, 1.5), 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.parallel().tween_property(bit, "scale", size * 0.05, 0.28)
		tw.tween_callback(bit.queue_free)

## One box for all splinters, so a clash does not have to make eighteen
static func _splinter() -> Mesh:
	if not shapes.has("splinter"):
		var m := BoxMesh.new()
		m.size = Vector3.ONE
		shapes["splinter"] = m
	return shapes["splinter"]

## Lumps of broken ground: sixteen kinds, made once
static func _lump(i: int) -> Mesh:
	var id := "lump%d" % (i % 16)
	if not shapes.has(id):
		var size := lerpf(0.08, 0.20, fposmod(i * 0.618, 1.0))
		var n := Kit.box(Vector3(size, size * lerpf(0.8, 1.6, fposmod(i * 0.377, 1.0)), size), Color("a8987a") if i % 3 else Color("8a795c"), 0.016)
		shapes[id] = n.mesh
		n.free()
	return shapes[id]

func ring(at: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var node := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.42
	mesh.outer_radius = 0.5
	var mat := _flat(Color("f2b632"))
	mesh.material = mat
	node.mesh = mesh
	node.position = at
	node.rotation.x = PI / 2
	add_child(node)
	node.scale = Vector3.ONE * 0.3
	var tw := create_tween()
	tw.tween_property(node, "scale", Vector3.ONE * 3.2, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tw.tween_callback(node.queue_free)

# --- Shockwave: broken ground thrown up in a widening ring, with a red edge so you know to dodge ---

func wave(at: Vector3) -> Node3D:
	if DisplayServer.get_name() == "headless":
		return null
	var node := Node3D.new()
	node.position = at
	add_child(node)
	var edge := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.95
	mesh.outer_radius = 1.0
	mesh.rings = 64
	mesh.ring_segments = 6
	mesh.material = _flat(Color("c8321e"))
	edge.mesh = mesh
	edge.name = "edge"
	node.add_child(edge)
	for i in ROCKS:
		var rock := MeshInstance3D.new()
		rock.mesh = _lump(randi() % 16)
		rock.rotation = Vector3(randf_range(-0.5, 0.5), randf() * TAU, randf_range(-0.5, 0.5))
		rock.set_meta("angle", TAU * (i + randf_range(-0.3, 0.3)) / ROCKS)
		rock.set_meta("back", randf_range(-0.15, 0.45))
		rock.set_meta("high", randf_range(0.05, 0.34))
		node.add_child(rock)
	var dark := _flat(Color("2a211a"))
	for i in 9:                    # cracks where the club struck
		var crack := MeshInstance3D.new()
		var length := randf_range(0.7, 1.9)
		crack.mesh = _splinter()
		crack.material_override = dark
		var a := TAU * i / 9.0 + randf_range(-0.25, 0.25)
		crack.rotation.y = a
		crack.position = Vector3(sin(a), 0, cos(a)) * (length * 0.5 + 0.1) + Vector3(0, 0.012, 0)
		crack.scale = Vector3(randf_range(0.012, 0.030), 0.006, length)
		crack.name = "crack%d" % i
		node.add_child(crack)
	return node

func show_wave(node: Node3D, radius: float, part: float) -> void:
	if node == null:
		return
	var life := clampf((1.0 - part) * 3.0, 0.0, 1.0)
	for c in node.get_children():
		if c.name == "edge":
			c.scale = Vector3(radius, 1.6, radius)
			c.position.y = 0.03
			c.mesh.material.albedo_color.a = 0.9 * life
		elif c.has_meta("angle"):
			var a: float = c.get_meta("angle")
			var r: float = maxf(radius - c.get_meta("back"), 0.1)
			c.position = Vector3(sin(a) * r, c.get_meta("high") * life * (0.7 + 0.3 * sin(radius * 5.0 + a * 7.0)) - 0.05, cos(a) * r)
			c.scale = Vector3.ONE * lerpf(0.05, 1.0, life) * clampf(radius / 1.8, 0.25, 1.0)

func end_wave(node: Node3D) -> void:
	if node != null:
		for c in node.get_children():
			c.visible = str(c.name).begins_with("crack")
		var tw := create_tween()
		tw.tween_interval(1.2)          # the cracks stay a moment
		tw.tween_callback(node.queue_free)

func clear_waves() -> void:
	for c in get_children():
		if c.has_node("edge") or c.has_node("head"):
			c.queue_free()
	for m in marks:
		if is_instance_valid(m[0]):
			m[0].queue_free()
	marks.clear()

# --- Skills: ink, paper, leaves. Everything is a brush stroke with a hard edge (shaders/stroke.gdshader), nothing glows ---
# A red front edge means: a guard does not help. The meshes are made once and shared; one flying thing is 3 to 7 nodes.
# Headless: nothing is drawn and flying() returns null.

const STROKE = preload("res://shaders/stroke.gdshader")
const INK := Color("1c1613")
const PAPER := Color("f5edd9")
const DANGER := Color("c8321e")
const MOON := Color("5f86a3")
const MOON_DEEP := Color("37536b")
const BRONZE := Color("8f6a30")
const SEASON := [Color("d9a53a"), Color("c9762c"), Color("b8502a"), Color("a93527"), Color("86241f")]
static var shapes := {}           # name -> mesh
var marks: Array = []             # [node, age, seconds, what to do with it: Callable(part 0..1)]
var red_leaves: MultiMeshInstance3D
var smudge: Node3D
var clock := 0.0
var lit := false
var was_lost := false

static func _quiet() -> bool:
	return DisplayServer.get_name() == "headless"

# --- shapes ---

## A ribbon between two lines of points: its front edge and its back edge
static func _ribbon(front: PackedVector3Array, back: PackedVector3Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in front.size():
		var u := float(i) / (front.size() - 1)
		v.append_array([front[i], back[i]])
		uv.append_array([Vector2(u, 0), Vector2(u, 1)])
		if i > 0:
			var a := i * 2
			idx.append_array([a - 2, a, a - 1, a - 1, a, a + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

static func _shape(name_: String) -> Mesh:
	if shapes.has(name_):
		return shapes[name_]
	var f := PackedVector3Array()
	var b := PackedVector3Array()
	var m: Mesh
	match name_:
		"moon":               # a crescent one metre wide, horns back, lying in the plane x, z
			for i in 33:
				var a := deg_to_rad(lerpf(-84.0, 84.0, i / 32.0))
				var thick := 0.56 * pow(maxf(cos(a * 90.0 / 84.0), 0.0), 0.75)
				var p := Vector3(sin(a), 0, -cos(a)) * 0.5
				f.append(p + Vector3(0, 0, 0.25))
				b.append(p + Vector3(-sin(a) * 0.4, 0, 1.0) * thick + Vector3(0, 0, 0.25))
		"bow_left", "bow_right":     # light that comes on like the bow of a ship: a pointed arch, open behind
			var s := -1.0 if name_ == "bow_left" else 1.0
			for i in 25:
				var t := i / 24.0
				f.append(Vector3(0, t, -0.22 - 0.25 * sin(PI * minf(t * 1.2, 1.0))))
				b.append(Vector3(s * 0.5 * sqrt(maxf(1.0 - pow(t, 1.7), 0.0)), t * 0.96, 0.85 - 0.5 * t))
		"wave":               # wind, one metre across
			for i in 25:
				var x := i / 24.0 - 0.5
				var p := Vector3(x, 0.10 * sin(x * 7.0), -0.20 * cos(x * PI))
				f.append(p)
				b.append(p + Vector3(x * 0.16, 0.24 + 0.07 * sin(x * 9.0 + 1.0), 0.30 * (0.35 + 0.65 * cos(x * PI))))
		"door":               # a wall of light seen from behind: a pointed arch, open at the foot
			for i in 25:
				var t := i / 24.0
				var x := 0.5 * sqrt(maxf(1.0 - pow(t, 2.2), 0.0))
				f.append(Vector3(-x, t, 0))
				b.append(Vector3(x, t, 0))
		"arch":               # half a circle standing on the ground
			for i in 25:
				var a := PI * i / 24.0
				f.append(Vector3(-cos(a), sin(a) * 1.15, 0) * 0.5)
				b.append(Vector3(-cos(a) * 0.62, sin(a) * 0.70, 0.22) * 0.5)
		"fence":              # a ring that stands on the ground: radius 1, height 1, red foot
			for i in 73:
				var a := TAU * i / 72.0
				f.append(Vector3(sin(a), 0, cos(a)))
				b.append(Vector3(sin(a) * 0.93, 1, cos(a) * 0.93))
		"ring":               # the same, flat
			for i in 73:
				var a := TAU * i / 72.0
				f.append(Vector3(sin(a), 0, cos(a)))
				b.append(Vector3(sin(a), 0, cos(a)) * 0.88)
		"circle":             # a circle in one sweep, upright
			for i in 49:
				var a := PI * 1.30 - TAU * 0.97 * i / 48.0
				var w := lerpf(0.17, 0.07, i / 48.0)
				f.append(Vector3(cos(a), sin(a), 0))
				b.append(Vector3(cos(a), sin(a), 0) * (1.0 - w))
		"cut":                # one stroke, a metre long, a little bent
			for i in 17:
				var t := i / 16.0
				var w := 0.075 * pow(sin(PI * clampf(t * 0.86 + 0.10, 0.0, 1.0)), 0.8)
				var p := Vector3(t - 0.5, 0.10 * sin(PI * t), 0)
				f.append(p + Vector3(0, w, 0))
				b.append(p - Vector3(0, w, 0))
		"trail":              # one metre along the ground, forward
			for i in 13:
				f.append(Vector3(-0.5, 0, -i / 12.0))
				b.append(Vector3(0.5, 0, -i / 12.0))
		"swirl":              # one turn of wind round a pillar: radius 1, climbs 1
			for i in 41:
				var t := i / 40.0
				var a := t * PI * 1.55
				var r := lerpf(1.0, 0.72, t)
				f.append(Vector3(sin(a) * r, t, cos(a) * r))
				b.append(Vector3(sin(a) * r * 0.90, t + 0.24 * sin(PI * t) + 0.02, cos(a) * r * 0.90))
		"crack":
			var rng := RandomNumberGenerator.new()
			rng.seed = 108
			for i in 27:
				var t := i / 26.0
				var w := lerpf(0.13, 0.03, t) * rng.randf_range(0.5, 1.2)
				var x := rng.randf_range(-0.13, 0.13) * minf(t * 6.0, 1.0)
				f.append(Vector3(x - w, 0, -t))
				b.append(Vector3(x + w, 0, -t))
		"leaf":
			m = _flat_shape(_leaf_points())
		"clod":
			m = _flat_shape(PackedVector2Array([Vector2(-0.7, -0.4), Vector2(0.1, -0.8), Vector2(0.8, -0.1), Vector2(0.4, 0.7), Vector2(-0.6, 0.5)]))
	if m == null:
		m = _ribbon(f, b)
	shapes[name_] = m
	return m

static func _leaf_points() -> PackedVector2Array:
	var p := PackedVector2Array()
	for q: Array in [[0.0, 1.08], [0.17, 0.70], [0.42, 0.50], [0.70, 0.82], [0.88, 1.02], [1.22, 0.48], [1.80, 0.86], [1.98, 0.50], [2.75, 0.50]]:
		p.append(Vector2(sin(q[0]), cos(q[0])) * q[1])
	p.append(Vector2(0.05, -0.55))
	p.append(Vector2(0.04, -1.05))
	for i in range(p.size() - 1, 0, -1):
		p.append(Vector2(-p[i].x, p[i].y))
	return p

## A flat shape in the colour of its instance with an ink edge, folded a little along the middle. Both sides show.
static func _flat_shape(points: PackedVector2Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := Geometry2D.triangulate_polygon(points)
	for layer: Array in [[1.0, 0.0, Color(0.10, 0.08, 0.07)], [0.74, 0.02, Color.WHITE], [0.74, -0.02, Color.WHITE]]:
		st.set_color(layer[2])
		for i in tris:
			var q := points[i] * float(layer[0])
			st.add_vertex(Vector3(q.x, q.y, 0.22 * absf(q.x) + layer[1]))
	var m := st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.surface_set_material(0, mat)
	return m

## One stroke. how: any uniform of the shader
func _stroke(to: Node3D, shape_: String, color: Color, how := {}) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = _shape(shape_)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = STROKE
	mat.set_shader_parameter("body", color)
	mat.set_shader_parameter("seed", randf() * 50.0)
	for k in how:
		mat.set_shader_parameter(k, how[k])
	n.material_override = mat
	to.add_child(n)
	return n

static func _put(n: Node, key: String, value: float) -> void:
	if n is MeshInstance3D and n.material_override is ShaderMaterial:
		n.material_override.set_shader_parameter(key, value)

static func _live(n: Node, life: float) -> void:
	for c in n.get_children():
		_put(c, "life", life)
		_live(c, life)

## Many leaves (or clods of earth) in one draw call. Each keeps five random numbers for its way through the air.
func _many(to: Node3D, shape_: String, count: int, colors: Array, big := 0.07) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _shape(shape_)
	mm.instance_count = count
	var ways := []
	for i in count:
		mm.set_instance_color(i, colors[randi() % colors.size()])
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
		ways.append([randf(), randf(), randf(), randf(), big * randf_range(0.65, 1.35)])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-8, -1, -8), Vector3(16, 8, 16))
	n.set_meta("ways", ways)
	to.add_child(n)
	return n

## where(way: Array) -> Vector3; turn: how far they have tumbled; size 0..1
static func _blow(n: MultiMeshInstance3D, where: Callable, turn: float, size := 1.0) -> void:
	var ways: Array = n.get_meta("ways")
	for i in ways.size():
		var w: Array = ways[i]
		var basis_ := Basis.from_euler(Vector3(w[0] * TAU + turn * (3.0 + 4.0 * w[1]), w[2] * TAU + turn * 2.0, w[3] * TAU + turn * 3.0 * (w[0] - 0.5)))
		n.multimesh.set_instance_transform(i, Transform3D(basis_.scaled(Vector3.ONE * maxf(float(w[4]) * size, 0.0005)), where.call(w)))

# --- what flies ---

## Something that leaves his blade and flies: made here, moved by the rules in duel.gd. The node stays where it began, its child "head" moves.
func flying(kind: String, at: Vector3, dir: Vector3, info := {}) -> Node3D:
	if _quiet():
		return null
	var root := Node3D.new()
	root.position = at
	root.basis = Basis.looking_at(dir if dir.length() > 0.1 else Vector3.FORWARD)
	add_child(root)
	root.set_meta("kind", kind)
	root.set_meta("info", info)
	root.set_meta("life", 1.0)
	var head := Node3D.new()
	head.name = "head"
	root.add_child(head)
	var w: float = info.get("width", 1.5)
	var red := {"edge": DANGER, "edge_wide": 0.10}
	var ground: float = -at.y + 0.03
	match kind:
		"crescent":
			var lean := Basis(Vector3.BACK, 0.42 * (-1.0 if info.get("turned", false) else 1.0)) * Basis(Vector3.RIGHT, 0.88)
			for i in 3:
				var m := _stroke(head, "moon", [MOON, MOON_DEEP, MOON_DEEP][i], [{"core_wide": 0.17, "dry": 0.45}, {"core_wide": 0.0, "dry": 0.9, "edge_wide": 0.0}, {"core_wide": 0.0, "dry": 1.0, "edge_wide": 0.0}][i])
				m.basis = lean * Basis.from_scale(Vector3(w, 1, w) * (1.32 - 0.13 * i) * Vector3(1, 1, 1.0 if i == 0 else 0.55))
				m.position = Vector3(0, -0.10 * i, 0.34 * i)
		"sliver":
			var m := _stroke(head, "moon", MOON, {"core_wide": 0.20, "dry": 0.5})
			m.basis = (Basis(Vector3.BACK, randf_range(-0.7, 0.7)) * Basis(Vector3.RIGHT, 0.95)) * Basis.from_scale(Vector3(0.72, 1, 0.62))
			var tail := _stroke(head, "cut", MOON_DEEP, {"along": 1.0, "core_wide": 0.0, "edge_wide": 0.0, "dry": 0.9})
			tail.basis = Basis(Vector3.UP, -PI / 2) * Basis.from_scale(Vector3(0.7, 0.35, 1))
			tail.position.z = 0.55
		"moonlight":           # the dearest skill: a wall of moonlight three men high, and the evening goes dark round it
			var high: float = float(info.get("height", [0.0, 3.2])[1]) * 1.75
			var wall := _stroke(head, "door", MOON, {"along": 1.0, "core_at": 0.5, "core_wide": 0.34, "edge": MOON_DEEP, "edge_wide": 0.10, "dry": 0.35})
			wall.scale = Vector3(w * 1.25, high, 1)
			wall.position.y = ground
			for side in ["bow_left", "bow_right"]:
				var m := _stroke(head, side, MOON, {"edge": DANGER, "edge_wide": 0.07, "core_at": 0.44, "core_wide": 0.34, "dry": 0.24, "hairs": 16.0})
				m.scale = Vector3(w * 1.5, high * 0.96, 2.6)
				m.position.y = ground
			_trail(root, w * 0.95, ground, MOON, {"edge": DANGER, "edge_wide": 0.045, "core_at": 0.45, "core_wide": 0.36, "dry": 0.18, "hairs": 14.0})
			_dusk(0.75, 0.52)
		"leaves":
			var m := _stroke(head, "wave", SEASON[3], {"core_wide": 0.08, "core_at": 0.30, "dry": 0.75, "hairs": 18.0})
			m.scale = Vector3(w, 1.5, 1.6)
			_many(head, "leaf", 22, SEASON, 0.11)
		"leaf_gust":           # a breaker of wind and leaves, as wide as it cuts, rolling over itself
			var roll := Node3D.new()
			roll.name = "roll"
			roll.position.y = ground + 0.98
			head.add_child(roll)
			for i in 7:
				var arm := Node3D.new()
				arm.rotation.x = -TAU * i / 7.0
				roll.add_child(arm)
				var m := _stroke(arm, "wave", [SEASON[3], SEASON[2], SEASON[4], SEASON[1], SEASON[3], SEASON[2], SEASON[4]][i], {"core_wide": 0.10 if i % 2 else 0.0, "core_at": 0.32, "dry": 0.55, "hairs": 14.0})
				m.scale = Vector3(w * (1.02 - 0.04 * (i % 3)), 2.7, 1.5)
				m.position = Vector3(0.05 * (i % 3 - 1), -0.25, -0.80)
			_many(head, "leaf", 150, SEASON, 0.125)
		"leaf_storm", "leaf_fall":
			var storm := kind == "leaf_storm"
			for i in (4 if storm else 2):
				var m := _stroke(head, "swirl", [SEASON[3], SEASON[1], SEASON[4], SEASON[2]][i], {"core_wide": 0.10, "core_at": 0.32, "dry": 0.55, "hairs": 16.0})
				m.scale = Vector3(w * 0.5 * (1.0 - 0.12 * i), 2.5 if storm else 1.4, w * 0.5 * (1.0 - 0.12 * i))
				m.position.y = (0.05 + 0.36 * i) if storm else (0.1 + 0.42 * i)
				m.rotation.y = i * 1.7
			var edge_ := _stroke(head, "ring", DANGER if info.get("red", false) else SEASON[3], {"core_wide": 0.0, "edge": DANGER if info.get("red", false) else INK, "edge_wide": 0.16, "dry": 1.0, "hairs": 80.0})
			edge_.scale = Vector3(w * 0.5, 1, w * 0.5)
			edge_.position.y = 0.03
			_many(head, "leaf", 210 if storm else 46, SEASON, 0.165 if storm else 0.11)
			if not storm:
				_many(head, "leaf", 5, SEASON, 0.40).name = "great"
		"ground_echo":
			for i in 3:
				var m := _stroke(head, "arch", [BRONZE, BRONZE.darkened(0.25), BRONZE.darkened(0.4)][i], {"edge": DANGER if i == 0 else INK, "edge_wide": 0.14 if i == 0 else 0.06, "core_wide": 0.14 if i == 0 else 0.0, "core_at": 0.42, "dry": 0.5, "hairs": 14.0})
				m.scale = Vector3.ONE * (w * (1.45 - 0.33 * i))
				m.position = Vector3(0, ground, 0.42 * i)
			_many(head, "clod", 28, [Color("a8987a"), Color("8a795c"), Color("6b5a42")], 0.135)
			var c := _stroke(root, "crack", INK, {"core_wide": 0.0, "edge": INK, "dry": 0.0, "reach": 0.0, "along": 1.0})
			c.name = "crack"
			c.scale = Vector3(1.7, 1, info.get("range", 10.0))
			c.position.y = ground - 0.01
		"bell_ring":
			var great: bool = info.get("great", false)
			for i in (2 if great else 1):
				var m := _stroke(head, "fence", [BRONZE, BRONZE.darkened(0.3)][i], {"edge": DANGER, "edge_wide": 0.13, "core_at": 0.36, "core_wide": 0.09, "dry": 0.75, "hairs": 90.0})
				m.name = "fence%d" % i
			var m := _stroke(head, "ring", BRONZE.darkened(0.25), {"core_wide": 0.0, "edge": DANGER, "edge_wide": 0.10, "dry": 1.0, "hairs": 90.0})
			m.name = "flat"
			m.position.y = 0.03
	fly(root, at, 1.0)
	return root

func _trail(root: Node3D, wide: float, ground: float, color: Color, how := {}) -> void:
	var t := _stroke(root, "trail", color, how)
	t.name = "trail"
	t.scale = Vector3(wide, 1, 0.01)
	t.position.y = ground

func fly(node: Node3D, at: Vector3, life: float) -> void:      # life: 1 = just left, 0 = spent
	if node == null:
		return
	node.set_meta("life", life)
	var kind: String = node.get_meta("kind")
	var info: Dictionary = node.get_meta("info")
	var head: Node3D = node.get_node("head")
	var gone := node.position.distance_to(at)
	if info.get("shape", "front") == "front":
		head.position = Vector3(0, 0, -gone)
	var show := clampf(minf(life * 6.0, gone * 3.0 + 0.5), 0.0, 1.0)
	var w: float = info.get("width", 1.5)
	var many: Array = head.get_children().filter(func(c): return c is MultiMeshInstance3D)
	match kind:
		"crescent", "sliver":
			_live(head, show)
		"moonlight":
			_live(head, show)
			var t: Node3D = node.get_node("trail")
			t.scale.z = maxf(gone, 0.01)
		"leaves":
			_live(head, show)
			_blow(many[0], func(q): return Vector3((q[0] - 0.5) * w * 1.08, (q[1] - 0.5) * 0.9 + 0.16 * sin(gone * 2.4 + q[2] * TAU), (q[3] * 1.7 - 0.35) * minf(gone * 0.7 + 0.2, 1.0)), gone * 0.9, clampf(life * 5.0, 0.0, 1.0))
		"leaf_gust":
			_live(head, show)
			var rises := clampf(gone * 0.8 + 0.35, 0.0, 1.0) * lerpf(0.75, 1.0, clampf(life * 3.0, 0.0, 1.0))
			var roll: Node3D = head.get_node("roll")
			roll.rotation.x = -gone * 1.5
			roll.scale = Vector3.ONE * rises
			_blow(many[0], func(q): var a: float = q[1] * TAU - gone * (1.5 + q[2]); var r: float = 0.55 + 0.50 * q[3]; return Vector3((q[0] - 0.5) * w * 1.05, -node.position.y + 1.0 * rises + sin(a) * r * rises, -cos(a) * r * rises + 0.7 * q[2] * q[2]), gone * 0.9, clampf(life * 5.0, 0.0, 1.0))
		"leaf_storm", "leaf_fall":
			var t := 1.0 - life
			var in_ := clampf(t * 8.0, 0.0, 1.0)
			_live(head, minf(clampf(life * 4.0, 0.0, 1.0), in_ + 0.2))
			for c in head.get_children():
				if c is MeshInstance3D and c.mesh == _shape("swirl"):
					c.rotation.y += 0.17
			if kind == "leaf_storm":
				_blow(many[0], func(q): var a: float = q[0] * TAU + t * (9.0 + 5.0 * q[1]); var r: float = w * 0.5 * (0.35 + 0.65 * sqrt(q[2])) * (1.0 - 0.25 * t); return Vector3(sin(a) * r, fposmod(q[3] * 3.7 - t * 4.5, 3.7) * (1.0 if life > 0.15 else life / 0.15) + 0.04, cos(a) * r), t * 5.0, in_)
			else:
				_blow(many[0], func(q): var a: float = q[0] * TAU + t * 4.0; var r: float = w * 0.5 * sqrt(q[2]); return Vector3(sin(a) * r, maxf(2.6 * (1.0 - t * 1.15) + (q[3] - 0.5) * 1.2, 0.04), cos(a) * r), t * 3.0, in_)
				_blow(many[1], func(q): var a: float = q[0] * TAU + t * 2.0; var r: float = w * 0.36 * (0.5 + 0.5 * q[2]); return Vector3(sin(a) * r, maxf(2.9 * (1.0 - t * 1.1) + (q[3] - 0.5) * 0.7, 0.06), cos(a) * r), t * 1.5, in_)
		"ground_echo":
			_live(head, show)
			_put(node.get_node("crack"), "reach", clampf(gone / float(info.get("range", 10.0)) + 0.04, 0.0, 1.0))
			_blow(many[0], func(q): var h := fposmod(q[0] + gone * 0.55, 1.0); return Vector3((q[1] - 0.5) * w * 0.9, -node.position.y + 0.05 + 1.5 * h * (1.0 - h) * (0.5 + q[2]), h * 1.1 - 0.15), gone * 1.3, clampf(life * 5.0, 0.0, 1.0))
		"bell_ring":
			var r := maxf(float(info.get("range", 6.5)) * (1.0 - life), 0.6)
			var high: float = info.get("height", [0.0, 1.4])[1] * 0.26 * lerpf(0.7, 1.0, life)      # low, so it never hides anybody
			for c in head.get_children():
				if c.name == "flat":
					c.scale = Vector3(r, 1, r)
				else:
					var k := 1.0 if c.name == "fence0" else 0.86
					c.scale = Vector3(r * k, high * k, r * k)
				_put(c, "life", clampf(life * 3.5, 0.0, 1.0))

func fly_ends(node: Node3D, hit: bool) -> void:
	if node == null:
		return
	var kind: String = node.get_meta("kind")
	var head: Node3D = node.get_node("head")
	var from := clampf(float(node.get_meta("life")) * 6.0, 0.0, 1.0)
	if hit and kind in ["crescent", "sliver", "moonlight"]:
		_slash(head.global_position, randf_range(-0.9, -0.3), 1.0 if kind == "sliver" else 2.0, MOON)
	if hit and kind == "ground_echo":
		_toll(head.global_position * Vector3(1, 0, 1), 1.5, 1.2)
	var stays := kind in ["ground_echo", "moonlight"]          # what it did to the ground is seen a second longer
	_mark(node, 1.15 if stays else 0.22, func(p: float):
		_live(node, from * (1.0 - clampf(p * (4.5 if stays else 1.0), 0.0, 1.0)))
		if node.has_node("crack"):
			_put(node.get_node("crack"), "life", 1.0 - maxf(p * 2.0 - 1.0, 0.0))
		if node.has_node("trail"):
			_put(node.get_node("trail"), "life", 1.0 - maxf(p * 1.8 - 0.8, 0.0))
		for c in head.get_children():
			if c is MultiMeshInstance3D:
				c.visible = p < 0.5)

# --- marks that stay where they are made ---

const DUSK := "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled;\nuniform float dark = 0.0;\nvoid vertex() { POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0); }\nvoid fragment() { ALBEDO = vec3(0.035, 0.055, 0.10); ALPHA = dark; }"
static var dusk_shader: Shader

## For a moment it is night. It lies under every other effect, so only the light stays light.
func _dusk(seconds: float, dark: float) -> void:
	if dusk_shader == null:
		dusk_shader = Shader.new()
		dusk_shader.code = DUSK
	var n := MeshInstance3D.new()
	n.mesh = QuadMesh.new()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-500, -500, -500), Vector3(1000, 1000, 1000))
	var mat := ShaderMaterial.new()
	mat.shader = dusk_shader
	mat.render_priority = -20
	n.material_override = mat
	add_child(n)
	_mark(n, seconds, func(p: float): mat.set_shader_parameter("dark", dark * clampf(minf(p * 9.0, (1.0 - p) * 2.4), 0.0, 1.0)))

const SHADE := "shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 ink : source_color;
uniform float life = 1.0;
uniform float turn = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float limb(vec2 p, vec2 a, vec2 b, float ra, float rb) { vec2 d = b - a; float t = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0); return length(p - a - d * t) - mix(ra, rb, t); }
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 2.0 * turn, (1.0 - UV.y) * 2.0);
	float torn = (noise(p * vec2(9.0, 5.0)) - 0.5) * 0.06;
	p.x += (1.0 - life) * 0.55 * noise(vec2(p.y * 15.0, 3.0));
	float d = length((p - vec2(0.05, 1.60)) * vec2(1.0, 0.86)) - 0.115;
	d = min(d, limb(p, vec2(0.02, 1.36), vec2(-0.03, 0.98), 0.20, 0.13));
	d = min(d, limb(p, vec2(0.20, 1.38), vec2(0.36, 1.08), 0.075, 0.055));
	d = min(d, limb(p, vec2(-0.18, 1.36), vec2(-0.32, 1.10), 0.075, 0.055));
	d = min(d, limb(p, vec2(-0.32, 1.10), vec2(-0.14, 0.98), 0.055, 0.045));
	d = min(d, limb(p, vec2(0.06, 0.92), vec2(0.27, 0.50), 0.14, 0.085));
	d = min(d, limb(p, vec2(0.27, 0.50), vec2(0.25, 0.06), 0.075, 0.05));
	d = min(d, limb(p, vec2(-0.10, 0.92), vec2(-0.30, 0.48), 0.14, 0.085));
	d = min(d, limb(p, vec2(-0.30, 0.48), vec2(-0.42, 0.06), 0.075, 0.05));
	d = min(d, limb(p, vec2(-0.10, 0.98), vec2(-0.60, 0.66), 0.022, 0.018));
	d = min(d, limb(p, vec2(-0.06, 1.44), vec2(-0.44, 1.32), 0.05, 0.012));
	float hairs = noise(vec2(p.x * 3.0 + p.y * 2.0, p.y * 46.0));
	float gone = smoothstep(0.0, 1.0, 1.0 - life);
	ALBEDO = ink.rgb;
	ALPHA = step(d + torn, 0.0) * step(gone * 1.15 + 0.10 * noise(p * 5.0), 0.12 + hairs);
}"
static var shade_shader: Shader

## Where he stood a moment ago: a man of wet ink, who is drawn off sideways until only bristles are left
func _ghost(at: Vector3) -> void:
	if shade_shader == null:
		shade_shader = Shader.new()
		shade_shader.code = SHADE
	var n := MeshInstance3D.new()
	n.mesh = QuadMesh.new()
	n.mesh.size = Vector2(2, 2)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = shade_shader
	mat.set_shader_parameter("ink", INK)
	n.material_override = mat
	add_child(n)
	n.position = at + Vector3(0, 1.0, 0)
	_mark(n, 0.95, func(p: float):
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			n.basis = Basis.looking_at(-cam.global_basis.z * Vector3(1, 0, 1))
		mat.set_shader_parameter("life", 1.0 - clampf(p * 1.25 - 0.2, 0.0, 1.0)))

func _mark(node: Node3D, seconds: float, run: Callable) -> void:
	marks.append([node, 0.0, seconds, run])
	run.call(0.0)

func _here(at: Vector3) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = at
	return n

## One cut of the brush across somebody, seen flat by the camera
func _slash(at: Vector3, lean: float, long: float, color: Color, how := {}, wait := 0.0, stay := 0.0) -> void:
	var n := _here(at)
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		n.basis = cam.global_basis * Basis(Vector3.BACK, lean)
		n.position += cam.global_basis.z * 0.45
	var m := _stroke(n, "cut", color, {"along": 1.0, "core_at": 0.5, "core_wide": 0.20, "edge_wide": 0.13, "dry": 0.8}.merged(how, true))
	m.scale = Vector3(long, long * 0.85, 1)
	_mark(n, 0.34 + wait + stay, func(p: float):
		var t := p * (0.34 + wait + stay) - wait
		_put(m, "reach", clampf(t / 0.07, 0.0, 1.0))
		_put(m, "life", 1.0 - clampf((t - 0.12) / (0.20 + stay), 0.0, 1.0)))

## A ring of bronze over the ground: something was struck that rings
func _toll(at: Vector3, wide: float, high: float, color := BRONZE) -> void:
	var n := _here(Vector3(at.x, 0.03, at.z))
	var m := _stroke(n, "fence", color, {"core_wide": 0.10, "core_at": 0.36, "dry": 0.8, "hairs": 50.0})
	_mark(n, 0.42, func(p: float):
		var r := wide * (0.25 + 0.75 * sqrt(p))
		m.scale = Vector3(r, high * 0.30 * (1.0 - 0.6 * p), r)
		_put(m, "life", 1.0 - p * p))

## Rings on still water round his feet
func _ripples(at: Vector3, wide: float, seconds: float) -> void:
	var n := _here(Vector3(at.x, 0.03, at.z))
	var rings := []
	for i in 3:
		rings.append(_stroke(n, "ring", MOON_DEEP if i else MOON, {"core_wide": 0.14, "core_at": 0.35, "edge_wide": 0.08, "dry": 0.8, "hairs": 46.0}))
	_mark(n, seconds, func(p: float):
		for i in 3:
			var t := fposmod(p * seconds / 0.9 + i / 3.0, 1.0)
			var r := wide * (0.15 + 0.85 * t)
			rings[i].scale = Vector3(r, 1, r)
			_put(rings[i], "life", clampf(minf(minf(t * 6.0, (1.0 - t) * 2.0), (1.0 - p) * 8.0), 0.0, 1.0)))

## Leaves that leap away from a spot and fall
func _scatter(at: Vector3, count: int, wide: float, colors: Array = SEASON, shape_ := "leaf") -> void:
	var n := _here(at)
	var m := _many(n, shape_, count, colors, 0.08)
	_mark(n, 0.7, func(p: float):
		_blow(m, func(q): var a: float = q[0] * TAU; var r: float = wide * (0.3 + 0.7 * q[1]) * sqrt(p); return Vector3(sin(a) * r, maxf((q[2] * 1.4 + 0.2) * sin(minf(p * 1.6, 1.0) * PI) * 0.8 - p * 0.9, -at.y + 0.04), cos(a) * r), p * 2.6, clampf((1.0 - p) * 4.0, 0.0, 1.0)))

## The way he came: a stroke along the ground and at the height of the hip, painted while he runs
func _dash(who: Node3D, wait: float, seconds: float, color: Color) -> void:
	var n := _here(Vector3.ZERO)
	var lines := []
	for i in 3:
		lines.append(_stroke(n, "trail", [color, color.darkened(0.3), color][i], {"along": 1.0, "core_at": 0.5, "core_wide": [0.20, 0.0, 0.0][i], "edge_wide": 0.10, "dry": 0.8}))
	n.visible = false
	var from := [who.position]
	_mark(n, wait + seconds + 0.28, func(p: float):
		var t := p * (wait + seconds + 0.28) - wait
		if t < 0.0:
			from[0] = who.position
			return
		var way: Vector3 = who.position - from[0]
		if t < seconds and way.length() > 0.05:
			n.visible = true
			way = way.limit_length(2.4)
			n.position = who.position - way
			n.basis = Basis.looking_at(way.normalized())
			for i in 3:
				lines[i].position = Vector3([0.0, -0.28, 0.25][i], [0.95, 0.55, 1.35][i], 0)
				lines[i].basis = Basis(Vector3.BACK, PI / 2 * 0.86) * Basis.from_scale(Vector3([0.17, 0.07, 0.05][i], 1, maxf(way.length() - 0.3, 0.05)))
		for l in lines:
			_put(l, "life", 1.0 - clampf((t - seconds) / 0.26, 0.0, 1.0)))

## A circle drawn in the air in one sweep
func _sweep(who: Node3D, high: float, wide: float, wait: float, seconds: float, color: Color, how := {}) -> void:
	var n := _here(who.position + Vector3(0, high, 0))
	var m := _stroke(n, "circle", color, {"along": 1.0, "core_at": 0.42, "core_wide": 0.26, "edge_wide": 0.10, "dry": 0.6, "reach": 0.0}.merged(how, true))
	m.scale = Vector3.ONE * wide
	_mark(n, wait + seconds + 0.45, func(p: float):
		var t := p * (wait + seconds + 0.45) - wait
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			n.basis = Basis.looking_at(-cam.global_basis.z * Vector3(1, 0.4, 1))
		n.position = who.position + Vector3(0, high, 0)
		_put(m, "reach", clampf(t / seconds, 0.0, 1.0))
		_put(m, "life", 1.0 - clampf((t - seconds) / 0.42, 0.0, 1.0)))

## stage: "start" (he begins) and "hit" (it reached who)
func cast(id: String, who: Node3D, stage: String, info := {}) -> void:
	if _quiet():
		return
	var chest: Vector3 = who.position + Vector3(0, 1.25, 0)
	if stage == "start":
		match id:
			"first_leaf":
				_dash(who, 0.10, 0.36, SEASON[3])
				_scatter(who.position + Vector3(0, 0.3, 0), 10, 0.9)
			"scattering_wind":
				_scatter(who.position + Vector3(0, 0.8, 0), 14, 1.2)
			"red_gust":
				_scatter(who.position + Vector3(0, 0.4, 0), 14, 1.3)
			"last_fall":
				_gather(who, 1.0)
			"moon_water":
				_ripples(who.position, 1.7, 1.05)
			"crescent":
				_ripples(who.position, 0.9, 0.4)
			"moonlit_edge":
				_sweep(who, 1.35, 0.80, 0.05, 0.45, MOON)
			"full_moon":
				_sweep(who, 1.55, 1.25, 0.10, 0.95, MOON)
			"long_echo", "falling_bell", "night_bell":
				_toll(who.position, 0.8, 0.35)
	elif stage == "hit":
		var flew: bool = info.get("flying", "") != ""
		match id:
			"first_leaf":
				_slash(chest, 0.35, 2.3, SEASON[3])
				_scatter(chest, 12, 1.2)
			"scattering_wind":
				_slash(chest, 0.75, 1.7, SEASON[2])
				_slash(chest, -0.75, 1.7, SEASON[3], {}, 0.06)
				_scatter(chest, 10, 1.1)
			"red_gust", "last_fall":
				if not flew:
					_slash(chest, -0.25 if id == "red_gust" else 1.25, 2.4, SEASON[3])
				_scatter(chest, 6, 0.9)
			"moon_water":
				_slash(chest, 1.35, 2.5, MOON)
				_ripples(who.position, 1.6, 0.5)
			"crescent", "moonlit_edge", "full_moon":
				if not flew:
					_slash(chest, 0.6, 1.8, MOON)
			"first_toll":
				_toll(who.position, 1.1, 1.0)
				for i in 5:
					_slash(chest, TAU * i / 5.0 + 0.3, 0.75, BRONZE, {"core_wide": 0.10})
			"falling_bell":
				_slash(chest, 1.45, 2.7, BRONZE)
				_toll(who.position, 1.9, 0.9)
				_scatter(who.position + Vector3(0, 0.1, 0), 12, 1.5, [Color("a8987a"), Color("8a795c")], "clod")
			"long_echo", "night_bell":
				if not flew:
					_slash(chest, 1.2, 2.0, BRONZE)

## Before Last Fall every leaf in the ring comes to him
func _gather(who: Node3D, seconds: float) -> void:
	var n := _here(who.position)
	var m := _many(n, "leaf", 46, SEASON, 0.09)
	_mark(n, seconds, func(p: float):
		n.position = who.position
		_blow(m, func(q): var a: float = q[0] * TAU + p * 7.0; var r: float = lerpf(3.2, 0.7, p * p) * (0.6 + 0.6 * q[1]); return Vector3(sin(a) * r, 0.1 + 2.4 * p * q[2] + 0.1 * sin(p * 9.0 + q[3] * TAU), cos(a) * r), p * 5.0, clampf(minf(p * 6.0, (1.0 - p) * 6.0), 0.0, 1.0)))

## What the style of an armor does: the events "style" of the duel. duel.gd: effects.style(who, info)
func style(who: Node3D, info: Dictionary) -> void:
	if _quiet():
		return
	var chest: Vector3 = who.position + Vector3(0, 1.25, 0)
	match info.get("what", ""):
		"full_red":
			_scatter(chest, 26, 1.6)
			_sweep(who, 1.25, 0.95, 0.0, 0.25, SEASON[3])
		"ring":
			_toll(who.position, 2.3, 1.1)
		"grudge":
			_sweep(who, 1.2, 0.75, 0.0, 0.18, Color("c0752f"), {"core_wide": 0.0})
		"blood":
			_slash(chest, 1.1, 1.0, SEASON[4], {"core_wide": 0.0})
		"tide":
			_ripples(who.position, 1.4, 0.4)

# --- every frame ---

func _process(dt: float) -> void:
	if _quiet():
		return
	var duel := get_parent()
	if duel != null and duel.get("phase") != null and duel.phase == duel.Phase.CALM:
		dt *= duel.S.PAUSE_TIME_SCALE
	advance(dt)

func advance(dt: float) -> void:
	clock += dt
	for m in marks:
		m[1] += dt
		if is_instance_valid(m[0]):
			if m[1] >= m[2]:
				m[0].queue_free()
			else:
				m[3].call(m[1] / m[2])
	marks = marks.filter(func(m): return is_instance_valid(m[0]) and m[1] < m[2])
	var duel := get_parent()
	if duel != null and duel.get("player") != null and duel.get("rival") != null:
		_watch(duel.player, duel.rival)

## What lasts: moonlight on the blade, five red leaves round him, an opponent who sees nothing
func _watch(p: Node3D, r: Node3D) -> void:
	var shines: bool = p.edge_left > 0.0
	if shines or lit:
		var k := clampf(p.edge_left * 2.0, 0.0, 1.0)
		for m in p.model.drawn:
			if is_instance_valid(m) and str(m.name).contains("steel") and m.material_override is ShaderMaterial:
				m.material_override.set_shader_parameter("glow", Color(0.30, 0.52, 0.72) * k * (0.9 + 0.1 * sin(clock * 5.0)))
		lit = shines
	var full: bool = p.style.has("leaves") and p.leaves >= int(p.style.leaves.most)
	if full and red_leaves == null:
		red_leaves = _many(self, "leaf", 14, [SEASON[3], SEASON[4], Color("c23a24")], 0.075)
	if red_leaves != null:
		red_leaves.visible = full
		if full:
			red_leaves.position = p.position
			_blow(red_leaves, func(q): var a: float = q[0] * TAU + clock * (1.3 + q[1]); var h := fposmod(q[2] - clock * 0.22, 1.0); return Vector3(sin(a), 0, cos(a)) * (0.62 + 0.28 * q[3]) + Vector3(0, 0.15 + 1.6 * h, 0), clock * 0.5)
	var lost: bool = r.blind > 0.0 and r.blind < 50.0
	if lost and not was_lost:
		_ghost(p.position)
	was_lost = lost
	if lost and smudge == null:          # a stroke of ink over his eyes, and he sees nothing
		smudge = Node3D.new()
		add_child(smudge)
		for i in 2:
			var s := _stroke(smudge, "cut", INK, {"along": 1.0, "core_wide": 0.0, "edge_wide": 0.0, "dry": 0.55})
			s.scale = Vector3(0.78 - 0.14 * i, 1.75, 1)
			s.rotation.z = -0.10 + 0.22 * i
	if smudge != null:
		smudge.visible = lost
		if lost:
			var cam := get_viewport().get_camera_3d()
			var bones: Skeleton3D = r.model.skeleton
			smudge.position = bones.global_transform * bones.get_bone_global_pose(bones.find_bone("head")).origin + Vector3(0, 0.13, 0)
			if cam != null:
				smudge.basis = cam.global_basis
				smudge.position += cam.global_basis.z * 0.24
			for c in smudge.get_children():
				_put(c, "reach", clampf((1.3 - r.blind) * 9.0 + 0.3, 0.0, 1.0))
			_live(smudge, clampf(r.blind * 3.0, 0.0, 1.0))
