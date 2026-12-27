extends SceneTree
## Turns layout.json into game/world/world.tscn: a normal scene. Open it in Godot and move, turn or duplicate anything.
## Every piece is its own small scene in world/pieces, so changing one changes all its copies.
## godot --headless --path game -s ../tools/world_builder/build_map.gd -- <out folder>

const NEAR := 17.0          # metres: closer than this a tree has all its leaves

# What stops him walking through a piece, at size 1: circles [x, z, radius] and boxes [x, z, half width, half depth, turn]
const SOLID := {
	"cedar_a": [[0, 0, 0.42]], "cedar_b": [[0, 0, 0.36]], "cedar_c": [[0, 0, 0.5]], "cedar_d": [[0, 0, 0.45]], "pine_a": [[0, 0, 0.36]], "pine_b": [[0, 0, 0.4]], "maple_a": [[0, 0, 0.28]], "maple_b": [[0, 0, 0.3]], "dead_a": [[0, 0, 0.36]], "dead_b": [[0, 0, 0.36]],
	"bamboo_a": [[0, 0, 1.0]], "great_cedar": [[0, 0, 1.5]], "stump": [[0, 0, 0.45]], "log": [[0, 0, 2.25, 0.3, 0]],
	"farm_a": [[0, 0, 4.1, 2.75, 0], [5.1, -0.4, 1.1, 1.9, 0], [-1.7, 3.1, 2.4, 0.5, 0]], "farm_b": [[0, 0, 3.25, 2.4, 0], [-4.2, -0.4, 1.1, 1.8, 0], [-0.4, 2.8, 2.2, 0.5, 0]], "farm_c": [[0, 0, 3.7, 2.8, 0], [0.1, 3.2, 2.0, 0.5, 0]],
	"town_a": [[0, 0, 2.8, 2.2, 0]], "town_b": [[0, 0, 2.5, 2.3, 0], [-3.3, 0, 0.95, 1.8, 0]], "town_c": [[0, 0, 3.4, 2.1, 0]],
	"gate": [[-2.35, 0, 0.36], [2.35, 0, 0.36]], "lantern": [[0, 0, 0.38]], "well": [[0, 0, 0.95]], "jizo": [[0, 0, 0.7]], "signpost": [[0, 0, 0.25]], "tub": [[0, 0, 0.47]], "jars": [[0.2, 0.15, 0.6]], "bales": [[0, 0, 0.45, 0.7, 0]],
	"baskets": [[0.2, 0.05, 0.5]], "bench": [[0, 0, 0.8, 0.24, 0]], "woodpile": [[0, 0, 0.42, 1.15, 0]], "cart": [[0, 0.1, 0.7, 1.4, 0]], "washing": [[0, 0, 1.5, 0.2, 0]], "rice_rack": [[0, 0, 1.8, 0.45, 0]], "fence": [[1, 0, 1.0, 0.09, 0]], "fence_b": [[1, 0, 1.0, 0.09, 0]],
	"fort_a": [[0, 0, 2.6, 0.45, 0]], "fort_b": [[0, 0, 2.0, 0.45, 0]], "gate_wreck": [[0, 0.4, 2.1, 1.2, 0]], "banner_a": [[0, 0, 0.15]], "banner_b": [[0, 0, 0.15]], "clubs": [[0, 0.1, 1.2, 0.4, 0]], "campfire": [[0, 0, 0.7]],
}
const ROCKS := ["slab", "block", "split"]

func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(out.path_join("layout.json")))
	DirAccess.make_dir_recursive_absolute("res://world/pieces")
	var pieces := {}
	var people: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(out.path_join("villagers.json")))
	for who in people:
		pieces[who] = _person(who, people[who])
	for f in DirAccess.get_files_at("res://world/kit"):
		if f.ends_with(".res") and not f.begins_with("v_") and not f.contains("_far") and not f.contains("_dot") and not f.contains("_low") and not f.contains("_shade") and not f.contains("_t") and not f.begins_with("land_") and f not in ["land.res", "hills.res"]:
			pieces[f.get_basename()] = _piece(f.get_basename())
	var world := Node3D.new()
	world.name = "World"
	world.set_script(load("res://world/world.gd"))
	var land := MeshInstance3D.new()
	land.name = "Land"
	land.mesh = load("res://world/kit/land.res")
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(world, world, land)
	var far := MeshInstance3D.new()
	far.name = "Hills"
	far.mesh = load("res://world/kit/hills.res")
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(world, world, far)
	var groups := {}
	var count := {}
	for o in data.items:
		if not groups.has(o.group):
			var g := Node3D.new()
			g.name = o.group
			_own(world, world, g)
			groups[o.group] = g
		var n: Node3D = pieces[o.piece].instantiate()
		count[o.piece] = count.get(o.piece, 0) + 1
		n.name = "%s %d" % [str(o.piece).capitalize(), count[o.piece]]
		n.transform = Transform3D(_basis(o.basis), Vector3(o.at[0], o.at[1], o.at[2]))
		if o.has("step") or o.has("flat"):
			n.set_meta("walk_over", true)
		groups[o.group].add_child(n)
		n.owner = world
	var beasts := Node3D.new()
	beasts.name = "Animals"
	_own(world, world, beasts)
	for o in data.animals:
		var a := Node3D.new()
		a.name = "%s %d" % [str(o.kind).capitalize(), beasts.get_child_count() + 1]
		a.set_script(load("res://world/animal.gd"))
		a.kind = o.kind
		a.position = Vector3(o.at[0], o.at[1], o.at[2])
		a.rotation_degrees.y = o.yaw
		a.stroked = o.has("stroked")
		if o.has("to"):
			var way := PackedVector2Array()
			for q in o.to:
				way.append(Vector2(q[0], q[1]))
			a.flees_to = way
		_own(world, beasts, a)
	# Small plants: hundreds of copies drawn at once, cut into squares so far ones are skipped
	var plants := Node3D.new()
	plants.name = "Plants"
	_own(world, world, plants)
	for kind in data.small:
		var cells := {}
		for t in data.small[kind]:
			cells.get_or_add(Vector2i(floori(t[9] / 16.0), floori(t[11] / 16.0)), []).append(t)
		for cell in cells:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = load("res://world/kit/%s.res" % kind)
			mm.instance_count = cells[cell].size()
			var middle := Vector3(cell.x * 16.0 + 8.0, 0, cell.y * 16.0 + 8.0)
			for i in cells[cell].size():
				var t: Array = cells[cell][i]
				mm.set_instance_transform(i, Transform3D(_basis(t), Vector3(t[9], t[10], t[11]) - middle))
			var node := MultiMeshInstance3D.new()
			node.name = "%s %d %d" % [str(kind).capitalize(), cell.x, cell.y]
			node.position = middle
			node.multimesh = mm
			node.visibility_range_end = 60.0 if kind == "pampas" else (30.0 if str(kind).begins_with("leaves") else 38.0)
			node.visibility_range_end_margin = 3.0
			if str(kind).begins_with("leaves") or str(kind).begins_with("grass") or str(kind).begins_with("roots") or kind == "pampas":
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_own(world, plants, node)
	var scene := PackedScene.new()
	scene.pack(world)
	ResourceSaver.save(scene, "res://world/world.tscn")
	FileAccess.open("res://world/path.json", FileAccess.WRITE).store_string(JSON.stringify(data.path))
	FileAccess.open("res://world/stairs.json", FileAccess.WRITE).store_string(JSON.stringify(data.stairs))      # the even lines over the steps
	print("world: ", data.items.size(), " pieces")
	quit()

func _own(root: Node, parent: Node, child: Node) -> void:
	parent.add_child(child)
	child.owner = root

func _basis(b: Array) -> Basis:
	return Basis(Vector3(b[0], b[1], b[2]), Vector3(b[3], b[4], b[5]), Vector3(b[6], b[7], b[8]))

func _piece(id: String) -> PackedScene:
	var root := Node3D.new()
	root.name = id.to_pascal_case()
	if SOLID.has(id):
		root.set_meta("solid", SOLID[id])
	elif id in ROCKS:
		root.set_meta("hull", _hull(load("res://world/kit/%s.res" % id)))
	var near := MeshInstance3D.new()
	near.name = "Shape"
	near.mesh = load("res://world/kit/%s.res" % id)
	_own(root, root, near)
	if ResourceLoader.exists("res://world/kit/%s_far.res" % id):
		near.visibility_range_end = NEAR if id != "great_cedar" else 30.0
		var far := MeshInstance3D.new()
		far.name = "FarShape"
		far.mesh = load("res://world/kit/%s_far.res" % id)
		far.visibility_range_begin = near.visibility_range_end
		_own(root, root, far)
		near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # the light version casts the shadow
		var shade := MeshInstance3D.new()
		shade.name = "NearShadow"
		shade.mesh = far.mesh
		shade.visibility_range_end = near.visibility_range_end
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		_own(root, root, shade)
	if id == "campfire":             # flames, and a column of smoke that can be seen over the rim
		for f in [["Flames", "flame", Vector2(1.0, 1.35), Vector3(0, 0.08, 0)], ["Smoke", "smoke", Vector2(7.5, 19.0), Vector3(0, 0.8, 0)]]:
			var q := QuadMesh.new()
			q.size = f[2]
			q.center_offset = Vector3(0, f[2].y * 0.5, 0)
			var m := ShaderMaterial.new()
			m.shader = load("res://world/look/%s.gdshader" % f[1])
			if f[1] == "smoke":
				m.set_shader_parameter("color", Color("5f5b59"))
				m.set_shader_parameter("strength", 0.88)
				m.set_shader_parameter("speed", 0.05)
			q.material = m
			var sheet := MeshInstance3D.new()
			sheet.name = f[0]
			sheet.mesh = q
			sheet.position = f[3]
			sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_own(root, root, sheet)
	if id in ["lantern", "campfire"]:
		var lamp := OmniLight3D.new()
		lamp.name = "Light"
		lamp.position = Vector3(0, 1.3, 0) if id == "lantern" else Vector3(0, 0.5, 0)
		lamp.light_color = Color("ffb765") if id == "lantern" else Color("ff8a48")
		lamp.light_energy = 1.1 if id == "lantern" else 2.4
		lamp.omni_range = 4.5 if id == "lantern" else 8.0
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 30.0
		_own(root, root, lamp)
	var s := PackedScene.new()
	s.pack(root)
	var path := "res://world/pieces/%s.tscn" % id
	ResourceSaver.save(s, path)
	return load(path)

## A villager: a still base, an upper body that turns at the hips, and a head and arms that hang on it
func _person(who: String, joints: Dictionary) -> PackedScene:
	var root := Node3D.new()
	root.name = who.to_pascal_case()
	root.set_script(load("res://world/villager.gd"))
	root.who = who
	root.set_meta("solid", {"old_man": [], "woman": [[0, 0.1, 0.42]], "farmer": [[0, 0.3, 0.6]], "child": [[0, 0.05, 0.32]]}[who])
	var hip := Vector3(joints.top[0], joints.top[1], joints.top[2])
	var base := _part(root, root, who, "base", Vector3.ZERO)
	base.name = "Base"
	var top := _part(root, root, who, "top", hip)
	top.name = "Top"
	root.hip = hip
	root.head_rest = joints.head_pitch
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(joints.head[0], joints.head[1], joints.head[2]) - hip
	_own(root, top, head)
	_part(root, head, who, "head", Vector3.ZERO).name = "Work"
	if ResourceLoader.exists("res://world/kit/v_%s_look.res" % who):      # the same head with open eyes
		var look := _part(root, head, who, "look", Vector3.ZERO)
		look.name = "Look"
		look.visible = false
	if ResourceLoader.exists("res://world/kit/v_%s_tool.res" % who):
		_part(root, root, who, "tool", Vector3.ZERO).name = "Tool"
	var limbs := {}
	for h in joints.arms:
		var l: Dictionary = joints.arms[h]
		limbs[h] = {"s": Vector3(l.s[0], l.s[1], l.s[2]), "a": l.a, "b": l.b, "k": l.k}
		_part(root, root, who, "upper", Vector3.ZERO).name = "Upper" + h.to_upper()
		_part(root, root, who, "fore", Vector3.ZERO).name = "Fore" + h.to_upper()
		_part(root, root, who, "hand_" + h, Vector3.ZERO).name = "Hand" + h.to_upper()
	root.limbs = limbs
	var s := PackedScene.new()
	s.pack(root)
	ResourceSaver.save(s, "res://world/pieces/%s.tscn" % who)
	return load("res://world/pieces/%s.tscn" % who)

func _part(root: Node, parent: Node, who: String, part: String, at: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = load("res://world/kit/v_%s_%s.res" % [who, part])
	m.position = at
	_own(root, parent, m)
	return m

## A few points that wrap a rock, enough to bump into
func _hull(mesh: ArrayMesh) -> PackedVector3Array:
	var v: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var out := PackedVector3Array()
	for i in 26:
		var y := 1.0 - 2.0 * (i + 0.5) / 26.0
		var d := Vector3(cos(i * 2.4) * sqrt(1.0 - y * y), y, sin(i * 2.4) * sqrt(1.0 - y * y))
		var best := v[0]
		for p in v:
			if p.dot(d) > best.dot(d):
				best = p
		if not out.has(best):
			out.append(best)
	return out
