extends Node3D
## Draws the world as cheaply as it can without anybody seeing it. It reads the pieces that stand in the scene, so anything moved
## in the editor is drawn where it now stands.
##   Copies of one shape in one square of the map are drawn together.
##   Everything has cheaper versions for far away, made by tools/world_builder/lighten.gd. They leave out only what is smaller than
##   half a pixel there, or what the shaders have already let shrink to nothing.
##   Trees have all their leaves only when he is close (NEAR); beyond that a light shape, the same one that also casts the shadow.
##   Shadows are cast by plain shapes of their own (<name>_shade): no ink, no brush lines, a tenth of the triangles.

const TOGETHER := ["Slab", "Block", "Split", "Cluster", "Fence", "Radish", "Flagstone", "Stair", "Lantern", "Bales", "Banner", "Log", "Stump"]
const KIT := "res://world/kit/"
const NEAR := 17.0
const TREE_STEPS := [42.0, 66.0, 100.0]     # where the light trees become lighter still (the same in lighten.gd)
const CELL := 40.0                   # squares for trees
const FAR_CELL := 80.0               # ... for those far away
const ROCK_CELL := 20.0              # ... for rocks and other things
const SHADE_CELL := 24.0
const GROUND_LAYER := 2
const AHEAD := 2.5                   # metres: the fuller version comes this much too early, because only a share is looked at each frame
const LOOKS := 45                    # how many things are looked at in one picture

var trees: Array = []        # [spot, close-up node, [[group, number] for each distance], state, near, size]
var things: Array = []       # [node, middle, half size, 1 / size of the largest copy, [distances], [meshes, the full one first], which one now]
var turn := 0
var turn2 := 0
var sooner := 1.0            # more than 1: simpler versions begin that much nearer (scripts/graphics.gd)
var changed := {}            # groups whose trees came or went
var tiers := {}              # name -> {tiers: [[metres, name], ...], shade: name}

func setup(world: Node3D) -> void:
	if FileAccess.file_exists(KIT + "tiers.json"):
		tiers = JSON.parse_string(FileAccess.get_file_as_string(KIT + "tiers.json"))
	else:
		push_warning("Run tools/world_builder/lighten.gd: without the light versions the world is drawn in full everywhere")
	var groups := {}
	var shades := {}
	for area in world.get_children():
		for piece in area.get_children():
			if piece is MultiMeshInstance3D and piece.multimesh != null:
				_plants(area, piece, shades)
			if not piece is Node3D or not piece.has_node("Shape"):
				continue
			var t: Transform3D = area.transform * piece.transform
			var shape: MeshInstance3D = piece.get_node("Shape")
			var id := _name_of(shape.mesh)
			if piece.has_node("FarShape"):
				var far: Mesh = piece.get_node("FarShape").mesh
				_shade_of(shades, _name_of(far), t)
				var levels: Array = [_join(groups, far, t, CELL)]
				for m in _versions(_name_of(far), TREE_STEPS):
					levels.append(_join(groups, m, t, CELL if levels.size() == 1 else FAR_CELL))
				for extra in ["FarShape", "NearShadow"]:
					if piece.has_node(extra):
						piece.get_node(extra).free()
				shape.visibility_range_end = 0.0
				var size: float = t.basis.x.length()
				trees.append([t.origin, piece, levels, -1, 30.0 if str(piece.name).begins_with("Great") else NEAR, size])
				_thing(shape, t * shape.mesh.get_aabb(), size, id, shape.mesh)
				continue
			var casts: bool = shape.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if casts and _shade_of(shades, id, t):
				shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if str(piece.name).get_slice(" ", 0).rstrip("0123456789") in TOGETHER:
				_join(groups, shape.mesh, t, ROCK_CELL)
				shape.queue_free()
			else:
				_thing(shape, t * shape.mesh.get_aabb(), t.basis.x.length(), id, shape.mesh)
	for key in groups:
		var g: Dictionary = groups[key]
		var node := _draw_together(g)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not g.tree:
			_thing(node, node.transform * node.custom_aabb, g.most, _name_of(g.mesh), g.mesh)
	for key in shades:
		var node := _draw_together(shades[key])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		node.visibility_range_end = shades[key].until
	_ground(world)
	for t in trees:
		_choose(t, Vector3(0, 0, 9999))
		for level in t[2]:                      # also groups in which nothing is wanted: a count of -1 would draw every tree
			changed[level[0].mm] = level[0]
	_refill()

func _name_of(mesh: Mesh) -> String:
	return mesh.resource_path.get_file().get_basename()

## The versions of a shape that begin at these distances; where there is none, the one before
func _versions(id: String, steps: Array) -> Array:
	var out: Array = []
	for d: float in steps:
		var pick := id
		for x: Array in tiers.get(id, {}).get("tiers", []):
			if float(x[0]) <= d:
				pick = x[1]
		out.append(load(KIT + pick + ".res"))
	return out

func _thing(node: GeometryInstance3D, box: AABB, size: float, id: String, full: Mesh) -> void:
	var steps := PackedFloat32Array()
	var meshes: Array = [full]
	for x: Array in tiers.get(id, {}).get("tiers", []):
		steps.append(x[0])
		meshes.append(load(KIT + str(x[1]) + ".res"))
	if steps.size() > 0:
		things.append([node, box.get_center(), box.size * 0.5, 1.0 / maxf(size, 0.01), steps, meshes, 0])

## Small plants stand in the scene as finished squares of copies already
func _plants(area: Node3D, piece: MultiMeshInstance3D, shades: Dictionary) -> void:
	var id := _name_of(piece.multimesh.mesh)
	var most := 0.0
	var box := AABB(area.transform * piece.transform * piece.multimesh.get_instance_transform(0).origin, Vector3.ZERO)
	var casts: bool = piece.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for i in piece.multimesh.instance_count:
		var t := piece.multimesh.get_instance_transform(i)
		var here: Transform3D = area.transform * piece.transform * t
		most = maxf(most, t.basis.x.length())
		box = box.merge(here * piece.multimesh.mesh.get_aabb())
		if casts:
			_shade_of(shades, id, here, piece.visibility_range_end)
	if casts and tiers.get(id, {}).has("shade"):
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_thing(piece, box, most, id, piece.multimesh.mesh)

func _shade_of(shades: Dictionary, id: String, t: Transform3D, until := 0.0) -> bool:
	if not tiers.get(id, {}).has("shade"):
		return false
	_join(shades, load(KIT + str(tiers[id].shade) + ".res"), t, SHADE_CELL, true)[0].until = until + SHADE_CELL * 0.5 if until > 0.0 else 0.0
	return true

## The ground in squares: near ones in full, far ones lighter
func _ground(world: Node3D) -> void:
	var land: MeshInstance3D = world.get_node_or_null("Land")
	if land == null or not tiers.has("land"):
		return
	# The ground is lit by the last eight lamps on the map only: more than eight never reached it while it was one piece, and so it was approved
	var lamps := world.find_children("*", "OmniLight3D", true, false)
	for i in lamps.size() - 8:
		lamps[i].light_cull_mask &= ~GROUND_LAYER
	for id: String in tiers.land.tiles:
		var node := MeshInstance3D.new()
		node.mesh = load(KIT + id + ".res")
		node.transform = land.transform
		node.layers = GROUND_LAYER
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_thing(node, land.transform * node.mesh.get_aabb(), 1.0, id, node.mesh)
	land.visible = false

func _draw_together(g: Dictionary) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = g.mesh
	mm.instance_count = g.list.size()
	for i in g.list.size():
		mm.set_instance_transform(i, g.list[i])
	g.mm = mm
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.transform = g.node
	node.custom_aabb = g.box.grow(1.0)
	g.at = node
	add_child(node)
	return node

## Puts one copy into the group for its shape and its square of the map. Mirrored copies get their own group (a shadow does not mind).
func _join(groups: Dictionary, mesh: Mesh, t: Transform3D, square: float, shade := false) -> Array:
	var mirrored := t.basis.determinant() < 0.0 and not shade
	var cell := Vector2i(floori(t.origin.x / square), floori(t.origin.z / square))
	var key := "%s %s %s" % [mesh.resource_path, cell, mirrored]
	if not groups.has(key):
		var home := Transform3D(Basis.from_scale(Vector3(-1, 1, 1)) if mirrored else Basis.IDENTITY, Vector3((cell.x + 0.5) * square, 0, (cell.y + 0.5) * square))
		groups[key] = {"mesh": mesh, "list": [], "node": home, "on": {}, "box": AABB(home.affine_inverse() * t.origin, Vector3.ZERO), "most": 0.0, "tree": square in [CELL, FAR_CELL]}
	var g: Dictionary = groups[key]
	var local: Transform3D = g.node.affine_inverse() * t
	g.list.append(local)
	g.box = g.box.merge(local * mesh.get_aabb())
	g.most = maxf(g.most, t.basis.x.length())
	return [g, g.list.size() - 1]

func _choose(tree: Array, eye: Vector3) -> void:
	var d := Vector2(tree[0].x - eye.x, tree[0].z - eye.z).length() * sooner
	var state: int = tree[3]
	var want := 0
	if d >= tree[4] + (1.2 if state == 0 else 0.0):
		want = 1
		for step: float in TREE_STEPS:
			if d > step * tree[5] + AHEAD + (1.2 if state <= want else 0.0):
				want += 1
	if want == state:
		return
	tree[3] = want
	tree[1].visible = want == 0
	for k in tree[2].size():
		var g: Dictionary = tree[2][k][0]
		if want == k + 1:
			g.on[tree[2][k][1]] = true
		elif g.on.erase(tree[2][k][1]) == false:
			continue
		changed[g.mm] = g

## Only the trees that are wanted in a group are drawn at all
func _refill() -> void:
	for g in changed.values():
		var i := 0
		for id in g.on:
			g.mm.set_instance_transform(i, g.list[id])
			i += 1
		g.mm.visible_instance_count = i
		g.at.visible = i > 0
	changed.clear()

func _pick_version(x: Array, eye: Vector3) -> void:
	var off: Vector3 = (eye - x[1]).abs() - x[2]
	var d: float = off.max(Vector3.ZERO).length() * x[3] * sooner
	var steps: PackedFloat32Array = x[4]
	var now: int = x[6]
	var want := 0
	for i in steps.size():
		if d > steps[i] + AHEAD + (1.0 if now <= i else 0.0):
			want = i + 1
	if want == now:
		return
	x[6] = want
	if x[0] is MultiMeshInstance3D:
		x[0].multimesh.mesh = x[5][want]
	else:
		x[0].mesh = x[5][want]

## For slower computers
func simpler(by: float) -> void:
	sooner = by
	var leaf: ShaderMaterial = load("res://world/look/leaf.tres")
	for m: ShaderMaterial in [leaf, leaf.next_pass]:
		m.set_shader_parameter("sooner", by)
	var eye := get_viewport().get_camera_3d()
	if eye != null:
		look(eye.global_position, true)

## Called every frame with where the camera is. Looks at a share of the trees and things each time.
func look(eye: Vector3, all := false) -> void:
	for i in (trees.size() if all else mini(trees.size(), LOOKS)):
		turn = (turn + 1) % maxi(trees.size(), 1)
		_choose(trees[turn], eye)
	if not changed.is_empty():
		_refill()
	for i in (things.size() if all else mini(things.size(), LOOKS)):
		turn2 = (turn2 + 1) % maxi(things.size(), 1)
		_pick_version(things[turn2], eye)
