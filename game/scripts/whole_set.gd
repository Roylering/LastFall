extends Resource
## All looks of one outfit as whole bodies, packed together: most of a Heron without his mask is the same Heron.
## tools/armor_builder/whole.gd makes it, scripts/whole_body.gd puts one look of it on.

const BLOCKS := ["vertex_data", "attribute_data", "skin_data", "index_data"]

@export var looks: Array = []                 # each: skin, parts (names of what it stands for), from (model file -> fingerprint), versions and shade (their surfaces)
@export var size := 0                         # bytes when unpacked
@export var data: PackedByteArray             # the corners and triangles of all looks

func unpack() -> PackedByteArray:             # may run beside the game
	return data.decompress(size, FileAccess.COMPRESSION_ZSTD)

## One look, ready to be put on: skin, parts, from, versions, shade
func look(k: int, raw: PackedByteArray) -> Dictionary:
	var l: Dictionary = looks[k].duplicate()
	l.versions = l.versions.map(func(v): return _mesh(v, raw))
	l.shade = _mesh(l.shade, raw)
	return l

func _mesh(surfaces: Array, raw: PackedByteArray) -> ArrayMesh:
	var full: Array = []
	for s: Dictionary in surfaces:
		var f := s.duplicate()
		for b: String in BLOCKS:
			if f.has(b):
				f[b] = raw.slice(f[b].x, f[b].x + f[b].y)      # where it begins, how long it is
		full.append(f)
	var m := ArrayMesh.new()
	m.set("_surfaces", full)
	return m

## Called by the workshop. bodies: one for each look, with real meshes in versions and shade
static func pack(bodies: Array) -> Resource:
	var o: Resource = load("res://scripts/whole_set.gd").new()
	var raw := PackedByteArray()
	for b: Dictionary in bodies:
		o.looks.append({"skin": b.skin, "parts": b.parts, "from": b.from, "versions": b.versions.map(func(v): return []), "shade": []})
	var order := range(bodies.size())         # looks made of the same models next to each other, and the same version of them: that is where they repeat each other
	order.sort_custom(func(a, b): return [str(bodies[a].from.keys()), a] < [str(bodies[b].from.keys()), b])
	for v in bodies[0].versions.size() + 1:
		for s in 2:
			var all: Array = []
			for k: int in order:
				var m: ArrayMesh = bodies[k].versions[v] if v < bodies[k].versions.size() else bodies[k].shade
				if s >= m.get_surface_count():
					continue
				var d: Dictionary = m.get("_surfaces")[s]
				var corners: PackedByteArray = d.vertex_data
				var at: PackedFloat32Array = corners.slice(0, d.vertex_count * 12).to_float32_array()
				for i in at.size():
					at[i] = roundf(at[i] * 65536.0) / 65536.0       # 0.008 mm at most, and the numbers pack far better
				var even := at.to_byte_array()
				even.append_array(corners.slice(d.vertex_count * 12))
				d.vertex_data = even
				all.append(d)
				(o.looks[k].versions[v] if v < bodies[k].versions.size() else o.looks[k].shade).append(d)
			for b: String in BLOCKS:
				for d: Dictionary in all:
					if d.has(b):
						var from := raw.size()
						raw.append_array(d[b])
						d[b] = Vector2i(from, raw.size() - from)
	o.size = raw.size()
	o.data = raw.compress(FileAccess.COMPRESSION_ZSTD)
	return o
