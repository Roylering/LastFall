extends RefCounted
## Fewer triangles for the same shape. Used by world_builder/lighten.gd and armor_builder/whole.gd.

## Keeps only the corners that are still used
static func pick(a: Array, f: PackedInt32Array) -> Array:
	var new := {}
	var old := PackedInt32Array()
	var g := PackedInt32Array()
	for i in f:
		if not new.has(i):
			new[i] = old.size()
			old.append(i)
		g.append(new[i])
	var o: Array = []
	o.resize(Mesh.ARRAY_MAX)
	for k in Mesh.ARRAY_MAX:
		if a[k] == null or k == Mesh.ARRAY_INDEX:
			continue
		var each: int = a[k].size() / a[Mesh.ARRAY_VERTEX].size()
		var list = a[k].duplicate()
		list.resize(old.size() * each)
		for i in old.size():
			for j in each:
				list[i * each + j] = a[k][old[i] * each + j]
		o[k] = list
	o[Mesh.ARRAY_INDEX] = g
	return o

## The same shape with fewer triangles, never further off than about this many metres. Corners that lie on one spot are treated as one.
## Of the old corners on a spot every new triangle takes those that face its way and lie together in the cloth's own directions (UV):
## flat boards stay flat, round stones round, and a weave is never dragged across a seam.
## paint > 0: a change of colour counts as a bump this high, so dye, dirt and drawn edges keep their triangles.
## torn > 0: the same for the places where a second surface shows through (UV of the world's solid shapes, see paint.gdshader).
## Thin things (a cord, a board, a sunken paving stone) could vanish within the error: a version that loses more than KEEP of the surface is made again, finer.
const KEEP := 0.85
## And no more than this share of the surface may turn from one side to another (a flat strap that shows its back). Bodies only: whole.gd sets it.
static var turn := 1.0
const WAYS := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]

static func simple(a: Array, error: float, paint := 0.0, torn := 0.0) -> Array:
	var whole := area(a)
	var sides := seen(a) if turn < 1.0 else []
	for share: float in [1.0, 0.6, 0.36, 0.2, 0.1]:
		var less := _simple(a, error * share, paint, torn)
		if less[Mesh.ARRAY_INDEX].size() == 0 or area(less) < whole * KEEP:
			continue
		if turn < 1.0:
			var now := seen(less)
			if range(6).any(func(i): return absf(now[i] - sides[i]) > whole * turn):
				continue
		return less
	return a

## How much surface can be seen from each of the six sides
static func seen(a: Array) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var f: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var out := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for i in range(0, f.size(), 3):
		var n := (v[f[i + 2]] - v[f[i]]).cross(v[f[i + 1]] - v[f[i]]) * 0.5
		for w in 6:
			out[w] += maxf(n.dot(WAYS[w]), 0.0)
	return out

static func area(a: Array) -> float:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var f: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var sum := 0.0
	for i in range(0, f.size(), 3):
		sum += (v[f[i + 1]] - v[f[i]]).cross(v[f[i + 2]] - v[f[i]]).length()
	return sum * 0.5

static func _simple(a: Array, error: float, paint := 0.0, torn := 0.0) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var f: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var c = a[Mesh.ARRAY_COLOR]
	var uv = a[Mesh.ARRAY_TEX_UV]
	var spot := {}
	var spots := PackedVector3Array()
	var where := PackedInt32Array()
	var there: Array = []
	for i in v.size():
		var key := (v[i] * 20000.0).round()
		if not spot.has(key):
			spot[key] = spots.size()
			spots.append(v[i])
			there.append(PackedInt32Array())
		where.append(spot[key])
		there[spot[key]].append(i)
	if (paint > 0.0 and c != null) or (torn > 0.0 and uv != null):
		for k in spots.size():
			var out_ := Vector3.ZERO
			var high := 0.0
			for i: int in there[k]:
				out_ += n[i]
				if paint > 0.0 and c != null:
					high += paint * (c[i].get_luminance() + 1.5 * c[i].a)
				if torn > 0.0 and uv != null and uv[i].y > 0.1:
					high += torn * uv[i].x
			if out_.length_squared() > 0.01:
				spots[k] += out_.normalized() * high / there[k].size()
	var g := PackedInt32Array()
	for i in range(0, f.size(), 3):
		var x := where[f[i]]
		var y := where[f[i + 1]]
		var z := where[f[i + 2]]
		if x != y and y != z and x != z:
			g.append(x)
			g.append(y)
			g.append(z)
	var fewer := collapse(spots, g, error)
	if fewer.size() >= f.size():
		return a
	var out := PackedInt32Array()
	for i in range(0, fewer.size(), 3):
		var one: PackedInt32Array = there[fewer[i]]
		var two: PackedInt32Array = there[fewer[i + 1]]
		var three: PackedInt32Array = there[fewer[i + 2]]
		if one.size() * two.size() * three.size() == 1:
			out.append(one[0])
			out.append(two[0])
			out.append(three[0])
			continue
		var facing := -(v[two[0]] - v[one[0]]).cross(v[three[0]] - v[one[0]]).normalized()
		var best := [one[0], two[0], three[0]]
		var least := 1e9
		for x in one.slice(0, 6):
			for y in two.slice(0, 6):
				for z in three.slice(0, 6):
					var cost := 3.0 - n[x].dot(facing) - n[y].dot(facing) - n[z].dot(facing)
					if uv != null:
						cost += (uv[x].distance_to(uv[y]) + uv[y].distance_to(uv[z]) + uv[z].distance_to(uv[x])) * 2.0
					if cost < least:
						least = cost
						best = [x, y, z]
		out.append_array(best)
	return pick(a, out)

static func collapse(v: PackedVector3Array, f: PackedInt32Array, error: float) -> PackedInt32Array:
	if f.is_empty():
		return f
	var o: Array = []
	o.resize(Mesh.ARRAY_MAX)
	o[Mesh.ARRAY_VERTEX] = v
	o[Mesh.ARRAY_INDEX] = f
	var st := SurfaceTool.new()
	st.create_from_arrays(o)
	var box := AABB(v[0], Vector3.ZERO)
	for p in v:
		box = box.expand(p)
	var best := f
	for share: float in [1.0, 0.7, 0.5, 0.35]:          # with too much freedom it sometimes gives up and returns nearly everything
		var fewer := st.generate_lod(error * share / maxf(box.get_longest_axis_size(), 0.001), 3)      # it counts in shares of the whole size
		if fewer.size() < best.size():
			best = fewer
		elif share < 1.0:
			break
	return best
