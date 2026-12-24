extends Node3D
## Draws the many copies of trees and rocks together, which is far quicker than one by one, and gives each tree
## all its leaves only when he is close: full, light, then a hint of a tree.
## It reads the pieces that stand in the scene, so anything moved in the editor is drawn where it now stands.

const TOGETHER := ["Slab", "Block", "Split", "Cluster", "Fence", "Radish", "Flagstone", "Stair"]
const NEAR := 17.0
const MID := 44.0
const CELL := 40.0           # squares for trees
const ROCK_CELL := 20.0      # smaller squares for rocks, so far ones can switch to their light version
const ROCK_NEAR := 40.0

var trees: Array = []        # [spot, close-up node, [light group, number, transform], [hint group, number, transform], state]
var turn := 0
var changed := {}            # groups whose trees came or went

func setup(world: Node3D) -> void:
	var groups := {}
	for area in world.get_children():
		for piece in area.get_children():
			if not piece is Node3D or not piece.has_node("Shape"):
				continue
			var t: Transform3D = area.transform * piece.transform
			var shape: MeshInstance3D = piece.get_node("Shape")
			if piece.has_node("FarShape"):
				var light := _join(groups, piece.get_node("FarShape").mesh, t, CELL, true, false)
				var dot_path: String = piece.get_node("FarShape").mesh.resource_path.replace("_far", "_dot")
				var hint := _join(groups, load(dot_path), t, CELL, false, true)
				piece.get_node("FarShape").queue_free()
				shape.visibility_range_end = 0.0
				trees.append([t.origin, piece, light, hint, -1, 30.0 if str(piece.name).begins_with("Great") else NEAR])
			elif str(piece.name).get_slice(" ", 0) in TOGETHER:
				var low: String = shape.mesh.resource_path.replace(".res", "_low.res")
				if ResourceLoader.exists(low):
					_join(groups, shape.mesh, t, ROCK_CELL, true, false)[0].range = [0.0, ROCK_NEAR]
					_join(groups, load(low), t, ROCK_CELL, true, false)[0].range = [ROCK_NEAR, 0.0]
				else:
					_join(groups, shape.mesh, t, ROCK_CELL, true, false)
				shape.queue_free()
	for key in groups:
		var g: Dictionary = groups[key]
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
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if g.shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if g.plain:
			node.material_override = load("res://world/look/leaf_plain.tres")
		node.custom_aabb = g.box.grow(1.0)
		node.visibility_range_begin = g.range[0]
		node.visibility_range_end = g.range[1]
		add_child(node)
	for i in trees.size():
		_choose(trees[i], Vector3(0, 0, 9999))
	_refill()

## Puts one copy into the group for its shape and its square of the map. Mirrored copies get their own group.
func _join(groups: Dictionary, mesh: Mesh, t: Transform3D, square: float, shadow: bool, plain: bool) -> Array:
	var mirrored := t.basis.determinant() < 0.0
	var cell := Vector2i(floori(t.origin.x / square), floori(t.origin.z / square))
	var key := "%s %s %s" % [mesh.resource_path, cell, mirrored]
	if not groups.has(key):
		var home := Transform3D(Basis.from_scale(Vector3(-1, 1, 1)) if mirrored else Basis.IDENTITY, Vector3((cell.x + 0.5) * square, 0, (cell.y + 0.5) * square))
		groups[key] = {"mesh": mesh, "list": [], "node": home, "shadow": shadow, "plain": plain, "range": [0.0, 0.0], "on": {}, "box": AABB(home.affine_inverse() * t.origin, Vector3.ZERO)}
	var g: Dictionary = groups[key]
	var local: Transform3D = g.node.affine_inverse() * t
	g.list.append(local)
	g.box = g.box.merge(local * mesh.get_aabb())
	return [g, g.list.size() - 1, local]

func _choose(tree: Array, eye: Vector3) -> void:
	var d := Vector2(tree[0].x - eye.x, tree[0].z - eye.z).length()
	var slack: float = 1.2
	var state: int = tree[4]
	var want := 0 if d < tree[5] + (slack if state == 0 else 0.0) else (1 if d < MID + (slack if state == 1 else 0.0) else 2)
	if want == state:
		return
	tree[4] = want
	tree[1].visible = want == 0
	for k in [1, 2]:
		var g: Dictionary = tree[k + 1][0]
		if want == k:
			g.on[tree[k + 1][1]] = true
		elif g.on.erase(tree[k + 1][1]) == false:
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
	changed.clear()

## Called every frame with where the camera is. Looks at a share of the trees each time.
func look(eye: Vector3, all := false) -> void:
	var n := trees.size() if all else mini(trees.size(), 90)
	for i in n:
		turn = (turn + 1) % maxi(trees.size(), 1)
		_choose(trees[turn], eye)
	_refill()
