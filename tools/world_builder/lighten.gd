extends SceneTree
## Run after bake.gd: gives every world mesh cheaper versions for far away and one that only casts its shadow.
##   godot --headless --path game -s ../tools/world_builder/lighten.gd [-- slab,fern_a]
## Nothing here may be seen:
##   solid shapes   lose only what is smaller than about half a pixel (1080 lines) at the distance where the version begins
##   brush lines    lose only lines that stroke.gdshader already draws without any width at that distance
##   leaves, grass  every dab gets a place in a queue (CUSTOM0). thin.gdshaderinc lets the last ones shrink to nothing as he walks
##                  away while the others grow, so a clump keeps its weight and nothing pops; a version only leaves out what is gone
## Writes world/kit/<name>.res (dabs numbered), <name>_t1.res ... and <name>_shade.res, and world/kit/tiers.json, which crowd.gd reads.

const KIT := "res://world/kit/"
const STEPS := [4.0, 7.0, 10.0, 13.0, 17.0, 22.0, 28.0, 36.0, 47.0, 62.0, 90.0]          # metres at which a cheaper version may begin
const TREE_STEPS := [42.0, 66.0, 100.0]           # the same for the light trees, as in crowd.gd
const MISS := 0.0008                             # metres of error for each metre of distance: less than a pixel at its very worst corner
const WORTH := 0.75                              # a version that keeps more than this of the one before is left out
const LINE := 0.0089                             # a line shorter than this times its distance has no width (stroke.gdshader)
## From where on a plant thins out: class 1 = 10 metres, 2 = 14, 3 = 19, 4 = 27, 5 = 38 (FROM * STEP ^ class, as in thin.gdshaderinc).
## Negative: blades, which only grow wider, not taller
const THIN := {"grass_dry": -3, "grass_green": -2, "pampas": -3, "fern_a": 2, "fern_b": 2, "bush_a": 2, "bush_b": 2, "leaves_red": 2, "leaves_brown": 2, "radish": 2,
	"cedar_a": 1, "cedar_b": 1, "cedar_c": 1, "cedar_d": 1, "great_cedar": 2, "pine_a": 1, "pine_b": 1, "maple_a": 1, "maple_b": 1, "bamboo_a": 1,
	"cedar_a_far": 4, "cedar_b_far": 4, "cedar_c_far": 4, "cedar_d_far": 4, "great_cedar_far": 5, "pine_a_far": 4, "pine_b_far": 4, "maple_a_far": 4, "maple_b_far": 4, "bamboo_a_far": 4}
const FROM := 7.0
const STEP := 1.4
const SEEN := {"cedar": 17.0, "pine": 17.0, "maple": 17.0, "bamboo": 17.0, "dead": 17.0, "great": 30.0, "grass": 45.0, "fern": 45.0, "bush": 45.0, "leaves": 38.0, "pampas": 66.0, "radish": 60.0}      # nothing of it is drawn beyond (crowd.gd, build_map.gd)
const LEAST := 0.10                              # the same in thin.gdshaderinc
const SHADE_MISS := 0.012                        # shadows: about one dot of the shadow map near him
const SHADE_KEEP := 0.75                         # three of four dabs, each larger, cast the shadow of a clump
const NO_SHADE := ["land", "hills"]
const TILE := 34.0                               # the ground is cut into squares of this size

var Lighter: GDScript = load(get_script().resource_path.get_base_dir().path_join("../lighter.gd"))
var shade: Material
var index := {}

func _init() -> void:
	shade = load("res://world/look/shade.tres")
	var only: PackedStringArray = OS.get_cmdline_user_args()[0].split(",") if OS.get_cmdline_user_args().size() > 0 else PackedStringArray()
	if FileAccess.file_exists(KIT + "tiers.json") and not only.is_empty():
		index = JSON.parse_string(FileAccess.get_file_as_string(KIT + "tiers.json"))
	for f in DirAccess.get_files_at(KIT):
		var id := f.get_basename()
		if not f.ends_with(".res") or id.ends_with("_low") or id.ends_with("_dot") or id.ends_with("_shade") or id.get_slice("_", id.get_slice_count("_") - 1) in ["t1", "t2", "t3", "t4", "t5", "t6", "t7", "t8", "t9"] or id.begins_with("land_") or id.begins_with("v_"):
			continue
		if not only.is_empty() and not id in only:
			continue
		if id == "land":
			_land()
		elif id != "hills":
			_piece(id)
	FileAccess.open(KIT + "tiers.json", FileAccess.WRITE).store_string(JSON.stringify(index, "\t"))
	print("lighter versions: ", index.size(), " pieces")
	quit()

func _piece(id: String) -> void:
	var mesh: ArrayMesh = load(KIT + id + ".res")
	var parts: Array = []                         # [kind, arrays, material, for leaves: the place in the queue of every triangle]
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var kind := mesh.surface_get_name(s)
		if kind == "":
			kind = str(mesh.surface_get_material(s).resource_path.get_file().get_basename())
		var ranks := PackedFloat32Array()
		if kind == "leaf" and THIN.has(id):
			ranks = _queue(a, THIN[id])
		parts.append([kind, a, mesh.surface_get_material(s), ranks])
	if THIN.has(id):
		_save(parts, id)
	var tiers: Array = []
	var last := _tris(parts)
	var full := last
	var n := 0
	for d: float in (TREE_STEPS if id.ends_with("_far") else STEPS):
		if not id.ends_with("_far") and d >= float(SEEN.get(id.get_slice("_", 0), 999.0)):
			break
		var less: Array = []
		for p in parts:
			var a: Array = p[1]
			match p[0]:
				"paint", "cloth", "skin":
					a = Lighter.simple(a, d * MISS, 0.03, 0.15)
				"stroke":
					a = _long_lines(a, LINE * d * 0.9, d * MISS * 0.8)
				"leaf":
					if not p[3].is_empty():
						a = _straighter(a, d * MISS * 1.2)
						a = _front_of_queue(a, maxf(FROM * pow(STEP, absf(THIN[id])) / d, LEAST))
			if a[Mesh.ARRAY_INDEX].size() > 0:
				less.append([p[0], a, p[2], []])
		var t := _tris(less)
		if t < last * WORTH:
			n += 1
			_save(less, "%s_t%d" % [id, n])
			tiers.append([d, "%s_t%d" % [id, n]])
			last = t
	index[id] = {"tiers": tiers}
	if not id in NO_SHADE and not ResourceLoader.exists(KIT + id + "_far.res") and _shade(parts, id):      # a tree always casts the shadow of its light shape
		index[id].shade = id + "_shade"
	print("%-18s %7d triangles, then %s, shadow %s" % [id, full, tiers.map(func(x): return [x[0], _count(x[1])]), _count(id + "_shade") if index[id].has("shade") else "none"])

func _count(id: String) -> int:
	var m: ArrayMesh = ResourceLoader.load(KIT + id + ".res", "", ResourceLoader.CACHE_MODE_IGNORE)
	var t := 0
	for s in m.get_surface_count():
		t += m.surface_get_array_index_len(s) / 3
	return t

func _tris(parts: Array) -> int:
	var t := 0
	for p in parts:
		t += p[1][Mesh.ARRAY_INDEX].size() / 3 * (1 if p[0] in ["stroke", "glow"] else 2)      # ink twins count too
	return t

func _save(parts: Array, id: String) -> void:
	var m := ArrayMesh.new()
	for p in parts:
		var flags := 0
		var a: Array = p[1].duplicate()
		if a[Mesh.ARRAY_CUSTOM0] != null:
			flags = Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
			var half := PackedByteArray()
			half.resize(a[Mesh.ARRAY_CUSTOM0].size() * 2)
			for i in a[Mesh.ARRAY_CUSTOM0].size():
				half.encode_half(i * 2, a[Mesh.ARRAY_CUSTOM0][i])
			a[Mesh.ARRAY_CUSTOM0] = half
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
		m.surface_set_material(m.get_surface_count() - 1, p[2])
		m.surface_set_name(m.get_surface_count() - 1, p[0])
	m.resource_name = id
	ResourceSaver.save(m, KIT + id + ".res", ResourceSaver.FLAG_COMPRESS)

# --- leaves: one dab after the other ---

## Finds the dabs (triangles that hang together) and numbers them. Returns the place of every triangle, 0 to 1, and writes CUSTOM0
func _queue(a: Array, from: int) -> PackedFloat32Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var f: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var up := PackedInt32Array()
	for i in v.size():
		up.append(i)
	var top := func(i: int) -> int:
		while up[i] != i:
			up[i] = up[up[i]]
			i = up[i]
		return i
	for i in range(0, f.size(), 3):
		var x: int = top.call(f[i])
		up[top.call(f[i + 1])] = x
		up[top.call(f[i + 2])] = x
	var order := {}                       # dab -> [number, middle, corners]
	for i in v.size():
		var r: int = top.call(i)
		if not order.has(r):
			order[r] = [order.size(), Vector3.ZERO, 0]
		order[r][1] += v[i]
		order[r][2] += 1
	var custom := PackedFloat32Array()
	var place := PackedFloat32Array()
	for i in v.size():
		var o: Array = order[top.call(i)]
		var c: Vector3 = o[1] / o[2]
		var rank := fposmod(o[0] * 0.6180339887, 1.0) * 0.98 + 0.005
		place.append(rank)
		custom.append_array([c.x, c.y, c.z, (absf(from) + rank) * signf(from)])
	a[Mesh.ARRAY_CUSTOM0] = custom
	var ranks := PackedFloat32Array()
	for i in range(0, f.size(), 3):
		ranks.append(place[f[i]])
	return ranks

func _front_of_queue(a: Array, keep: float) -> Array:
	var f: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var dab: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var g := PackedInt32Array()
	for i in range(0, f.size(), 3):
		if fmod(absf(dab[f[i] * 4 + 3]), 1.0) * 0.92 < keep:
			g.append_array([f[i], f[i + 1], f[i + 2]])
	return Lighter.pick(a, g)

## The outline of every dab with fewer corners, never further off than error. A dab is a fan: a middle and a ring of corners
func _straighter(a: Array, error: float) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var f: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var dabs := {}                                  # middle of the dab as written in CUSTOM0 -> its triangles
	for i in range(0, f.size(), 3):
		var c := f[i] * 4
		dabs.get_or_add(Vector4(a[Mesh.ARRAY_CUSTOM0][c], a[Mesh.ARRAY_CUSTOM0][c + 1], a[Mesh.ARRAY_CUSTOM0][c + 2], a[Mesh.ARRAY_CUSTOM0][c + 3]), PackedInt32Array()).append(i)
	var g := PackedInt32Array()
	for dab: PackedInt32Array in dabs.values():
		var rim := {}                              # edges that belong to one triangle only
		for i in dab:
			for k in 3:
				var way := Vector2i(f[i + k], f[i + (k + 1) % 3])
				if rim.has(Vector2i(way.y, way.x)):
					rim.erase(Vector2i(way.y, way.x))
				else:
					rim[way] = true
		var next := {}
		for way: Vector2i in rim:
			next[way.x] = way.y
		var twice := next.size() != rim.size()
		var ring := PackedInt32Array()
		if not twice and next.size() > 3:
			var x: int = next.keys()[0]
			while next.has(x) and not x in ring:
				ring.append(x)
				x = next[x]
		if ring.size() != next.size() or ring.size() <= 3:      # not a simple ring: as it is
			for i in dab:
				g.append_array([f[i], f[i + 1], f[i + 2]])
			continue
		# From the two corners furthest apart, keep every corner that sticks out more than error
		var one := 0
		var two := 0
		for x in ring.size():
			for y in x:
				if v[ring[x]].distance_squared_to(v[ring[y]]) > v[ring[one]].distance_squared_to(v[ring[two]]):
					one = y
					two = x
		if one > two:
			var t := one
			one = two
			two = t
		var keep := {one: true, two: true}
		_sticks_out(v, ring, one, two, error, keep)
		_sticks_out(v, ring, two, one + ring.size(), error, keep)
		if keep.size() == 2:                      # never thinner than a triangle
			var best := -1
			var most := -1.0
			for x in ring.size():
				var off := v[ring[x]].distance_to(Geometry3D.get_closest_point_to_segment(v[ring[x]], v[ring[one]], v[ring[two]]))
				if off > most and not keep.has(x):
					most = off
					best = x
			keep[best] = true
		var left := PackedInt32Array()
		for x in ring.size():
			if keep.has(x):
				left.append(ring[x])
		var middle := -1
		for i in dab:
			for k in 3:
				if not f[i + k] in ring:
					middle = f[i + k]
		if left.size() <= 4 or middle < 0:
			for x in range(1, left.size() - 1):
				g.append_array([left[0], left[x], left[x + 1]])
		else:
			for x in left.size():
				g.append_array([middle, left[x], left[(x + 1) % left.size()]])
	return Lighter.pick(a, g) if g.size() < f.size() else a

func _sticks_out(v: PackedVector3Array, ring: PackedInt32Array, from: int, to: int, error: float, keep: Dictionary) -> void:
	var n := ring.size()
	var best := -1
	var most := error
	for x in range(from + 1, to):
		var p := v[ring[x % n]]
		var off := p.distance_to(Geometry3D.get_closest_point_to_segment(p, v[ring[from % n]], v[ring[to % n]]))
		if off > most:
			most = off
			best = x
	if best >= 0:
		keep[best % n] = true
		_sticks_out(v, ring, from, best, error, keep)
		_sticks_out(v, ring, best, to, error, keep)

## Brush lines: the short ones have no width any more at this distance, and the long ones need fewer bends
func _long_lines(a: Array, least: float, error: float) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var f: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var g := PackedInt32Array()
	# wkit.py, line(): a line is a row of pairs of corners, first 0 1, then 2 3, ... Triangles that share corners follow each other
	var i := 0
	while i < f.size():
		var from := mini(f[i], mini(f[i + 1], f[i + 2]))
		var to := from
		while i < f.size() and mini(f[i], mini(f[i + 1], f[i + 2])) <= to and mini(f[i], mini(f[i + 1], f[i + 2])) >= from:
			to = maxi(to, maxi(f[i], maxi(f[i + 1], f[i + 2])))
			i += 3
		if (c[from].r + 0.004) * 4.0 <= least:
			continue
		var pairs := (to - from + 1) / 2
		var keep := {0: true, pairs - 1: true}
		if pairs > 4:                              # its swelling needs two points between the ends
			keep[int(pairs * 0.15) if pairs > 7 else 1] = true
			keep[pairs - 1 - pairs / 4] = true
		var row := keep.keys()
		row.sort()
		for k in row.size() - 1:
			_bends(v, from, row[k], row[k + 1], error, keep)
		row = keep.keys()
		row.sort()
		for k in row.size() - 1:
			var x: int = from + row[k] * 2
			var y: int = from + row[k + 1] * 2
			g.append_array([x, x + 1, y, x + 1, y + 1, y])
	return Lighter.pick(a, g)

func _bends(v: PackedVector3Array, from: int, one: int, two: int, error: float, keep: Dictionary) -> void:
	var best := -1
	var most := error
	for x in range(one + 1, two):
		var off := v[from + x * 2].distance_to(Geometry3D.get_closest_point_to_segment(v[from + x * 2], v[from + one * 2], v[from + two * 2]))
		if off > most:
			most = off
			best = x
	if best >= 0:
		keep[best] = true
		_bends(v, from, one, best, error, keep)
		_bends(v, from, best, two, error, keep)

# --- shadows ---

func _shade(parts: Array, id: String) -> bool:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var f := PackedInt32Array()
	for p in parts:
		var a: Array = p[1]
		var off := v.size()
		if p[0] in ["paint", "cloth", "skin"]:
			var s: Array = Lighter.simple(a, SHADE_MISS)
			v.append_array(s[Mesh.ARRAY_VERTEX])
			for i in s[Mesh.ARRAY_VERTEX].size():
				c.append(Color(0, 0, 0, 0))
			for i in s[Mesh.ARRAY_INDEX]:
				f.append(i + off)
		elif p[0] == "leaf":
			var s: Array = a if p[3].is_empty() else _front_of_queue(_straighter(a, SHADE_MISS * 1.5), SHADE_KEEP * 0.92)
			var at: PackedVector3Array = s[Mesh.ARRAY_VERTEX]
			for i in at.size():
				var q := at[i]
				if s[Mesh.ARRAY_CUSTOM0] != null:
					var m := Vector3(s[Mesh.ARRAY_CUSTOM0][i * 4], s[Mesh.ARRAY_CUSTOM0][i * 4 + 1], s[Mesh.ARRAY_CUSTOM0][i * 4 + 2])
					q = m + (q - m) / sqrt(SHADE_KEEP)
				v.append(q)
				c.append(Color(0, 0, 0, s[Mesh.ARRAY_COLOR][i].a))
			for i in s[Mesh.ARRAY_INDEX]:
				f.append(i + off)
	if f.is_empty():
		return false
	var o: Array = []
	o.resize(Mesh.ARRAY_MAX)
	o[Mesh.ARRAY_VERTEX] = v
	o[Mesh.ARRAY_COLOR] = c
	o[Mesh.ARRAY_INDEX] = f
	_save([["shade", o, shade, []]], id + "_shade")
	return true

# --- the ground ---

## Cut into squares, each with its own versions. A strip hangs down round every square, so no light shows between two that differ
func _land() -> void:
	var mesh: ArrayMesh = load(KIT + "land.res")
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var f: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var squares := {}
	for i in range(0, f.size(), 3):
		var m := (v[f[i]] + v[f[i + 1]] + v[f[i + 2]]) / 3.0
		var k := "%d_%d" % [floori(m.x / TILE) + 9, floori(m.z / TILE) + 9]
		squares.get_or_add(k, PackedInt32Array()).append_array([f[i], f[i + 1], f[i + 2]])
	var list: Array = []
	for k in squares:
		var id := "land_" + str(k)
		var whole: Array = Lighter.pick(a, squares[k])
		var tiers: Array = []
		_save([["ground", _skirt(whole), mesh.surface_get_material(0), []]], id)
		var last: int = whole[Mesh.ARRAY_INDEX].size()
		for n in STEPS.size():
			var less: Array = Lighter.simple(whole, STEPS[n] * MISS * 0.8)
			if less[Mesh.ARRAY_INDEX].size() < last * WORTH:
				last = less[Mesh.ARRAY_INDEX].size()
				_save([["ground", _skirt(less), mesh.surface_get_material(0), []]], "%s_t%d" % [id, n + 1])
				tiers.append([STEPS[n], "%s_t%d" % [id, n + 1]])
		index[id] = {"tiers": tiers}
		list.append(id)
		print("%-18s %7d triangles, then %s" % [id, whole[Mesh.ARRAY_INDEX].size() / 3, tiers.map(func(x): return [x[0], _count(x[1])])])
	index["land"] = {"tiles": list, "tiers": []}

func _skirt(a: Array) -> Array:
	var f: PackedInt32Array = a[Mesh.ARRAY_INDEX].duplicate()
	var edges := {}
	for i in range(0, f.size(), 3):
		for k in 3:
			var x := f[i + k]
			var y := f[i + (k + 1) % 3]
			if edges.has(Vector2i(y, x)):
				edges.erase(Vector2i(y, x))
			else:
				edges[Vector2i(x, y)] = true
	var o: Array = a.duplicate(true)
	var low := {}
	for e: Vector2i in edges:
		for x: int in [e.x, e.y]:
			if not low.has(x):
				low[x] = o[Mesh.ARRAY_VERTEX].size()
				for k in Mesh.ARRAY_MAX:
					if a[k] == null or k == Mesh.ARRAY_INDEX:
						continue
					var each: int = a[k].size() / a[Mesh.ARRAY_VERTEX].size()
					for j in each:
						o[k].append(a[k][x * each + j] + (Vector3(0, -0.25, 0) if k == Mesh.ARRAY_VERTEX else Vector3.ZERO) if a[k] is PackedVector3Array else a[k][x * each + j])
		f.append_array([e.x, low[e.x], e.y, e.y, low[e.x], low[e.y]])
	o[Mesh.ARRAY_INDEX] = f
	return o
