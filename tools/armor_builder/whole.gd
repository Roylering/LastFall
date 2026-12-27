extends SceneTree
## Makes whole bodies: everything he wears that never changes its face, in one mesh with one skin, so a man is two draw calls instead of a hundred.
## Run it after every change to a model in characters/ (after Godot has imported it):
##   python tools/bodies.py --godot <godot> [red_maple ganzo]        (it runs this script with the strongest packing)
## For each outfit it writes characters/whole/<id>.res: all its looks, with versions for three distances, and a light one that only casts the shadow.
## Closer than the first distance the single parts are drawn, exactly as they were made (scripts/whole_body.gd).
## A version keeps every corner that matters within so many metres; a change of colour counts as a corner too.

const VERSIONS := [[0.0011, 0.002], [0.0024, 0.004], [0.006, 0.008]]      # metres of error of the body, and of the ink round it. The distances are in scripts/whole_body.gd
## The body must keep every fold, because flat light shows each of them. The ink stands six millimetres off him, so it may be far simpler.
const SHADE := 0.0022
const TURN := [0.007, 0.007, 0.012]              # share of a part's surface that may face another way than before (tools/lighter.gd)
const DRAWN := 0.0009                           # crests, stitches and creases lie in layers a millimetre apart: never coarser than this
const INLAID := ["glass"]                      # thin fields of a pattern with an outline of their own (the Heron's window, the Thorn's): as fine as drawn lines, or the coat shows through
const PAINT := 0.010                            # a full change of colour is worth a bump this high
const FOLDER := "res://characters/whole/"
const APART := ["drawn", "sheathed", "stopper", "gourd_"]      # these come and go while he moves

var Lighter: GDScript = load(get_script().resource_path.get_base_dir().path_join("../lighter.gd"))

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var only: PackedStringArray = OS.get_cmdline_user_args()[0].split(",") if OS.get_cmdline_user_args().size() > 0 else PackedStringArray()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	var Armory: GDScript = load("res://scripts/armory.gd")
	var Outfit: GDScript = load("res://scripts/ronin_outfit.gd")
	Outfit.whole = false                        # we need the single parts here
	for id: String in Armory.ALL:
		if not only.is_empty() and not id in only:
			continue
		var looks: Array = []
		for look in maxi(Armory.ALL[id].get("styles", []).size(), 1):
			Armory.worn = id
			Armory.style = look
			var m: Node3D = load("res://scripts/ronin_model.gd").new()
			root.add_child(m)
			m.setup(Node3D.new(), Color.WHITE, Color.WHITE, Color.WHITE, false)
			var outfit: Dictionary = Armory.ALL[id]
			var from := ["res://characters/ronin.glb"]
			var files: Array = outfit.get("files", [])
			if not files.is_empty():
				for f in [files[look % files.size()]] + outfit.get("with", []):
					from.append("res://characters/armor/%s.glb" % f)
			looks.append(_make(m, "%s_%d" % [id, look], from))
			m.free()
		_save(id, looks)
	if only.is_empty() or "ganzo" in only:
		var g: Node3D = load("res://scripts/ganzo_model.gd").new()
		root.add_child(g)
		g.setup(Node3D.new(), Color.WHITE, Color.WHITE, Color.WHITE, false)
		_save("ganzo", [_make(g, "ganzo_0", ["res://characters/ganzo.glb"])])
		g.free()
	quit()

func _save(id: String, looks: Array) -> void:
	var o: Resource = load("res://scripts/whole_set.gd").pack(looks)
	ResourceSaver.save(o, FOLDER + id + ".res")
	print("%-16s %d looks, %.1f MB, packed %.1f MB" % [id, looks.size(), o.size / 1e6, o.data.size() / 1e6])

func _make(m: Node3D, id: String, from: Array) -> Dictionary:
	var s: Skeleton3D = m.skeleton
	var skin := Skin.new()
	for b in s.get_bone_count():
		skin.add_named_bind(s.get_bone_name(b), s.get_bone_global_rest(b).affine_inverse())
	var palette := Image.create_empty(64, 2, false, Image.FORMAT_RGBAF)
	var parts: Array = []                         # [arrays, has an ink outline, is a drawing or a pattern]
	var names := PackedStringArray()
	var faces: Array = []                         # his face stays a part of its own, but its shadow does not
	for n in s.get_children():
		if not n is MeshInstance3D or not n.visible or APART.any(func(x): return str(n.name).begins_with(x)):
			continue
		var a: Array = n.mesh.surface_get_arrays(0)
		var mat: ShaderMaterial = n.material_override
		_onto(a, n.skin, s)
		var kind: int = mat.get_shader_parameter("cloth") if mat.get_shader_parameter("cloth") != null else 0
		var i := parts.size()
		var mark := PackedByteArray()
		for v in a[Mesh.ARRAY_VERTEX].size():
			mark.append_array([i, kind, 0, 0])
		a[Mesh.ARRAY_CUSTOM0] = mark
		if n.get_blend_shape_count() > 0:
			if mat.next_pass != null:
				faces.append(a)
			continue
		var c: Color = mat.get_shader_parameter("color")
		var w = mat.get_shader_parameter("stain")
		w = w if w != null else Color.BLACK
		palette.set_pixel(i, 0, Color(c.r, c.g, c.b, mat.get_shader_parameter("hatch")))
		palette.set_pixel(i, 1, Color(w.r, w.g, w.b, mat.get_shader_parameter("brush")))
		parts.append([a, mat.next_pass != null, mat.next_pass == null or INLAID.any(func(x): return x in str(n.name))])
		names.append(str(n.name))
	var dyes := ImageTexture.create_from_image(palette)
	var ink := ShaderMaterial.new()
	ink.shader = load("res://shaders/ink_whole.gdshader")
	ink.set_shader_parameter("width", m.OUTLINE)
	ink.set_shader_parameter("vary", 1.0)
	var coat := ShaderMaterial.new()
	coat.shader = load("res://shaders/toon_whole.gdshader")
	coat.set_shader_parameter("palette", dyes)
	var out := {"skin": skin, "parts": names, "versions": [], "from": {}}
	for f: String in from:
		out.from[f] = FileAccess.get_md5(f)
	var said := []
	for e: Array in VERSIONS:
		Lighter.turn = TURN[out.versions.size()]
		var mesh := ArrayMesh.new()
		_surface(mesh, _one(parts.map(func(p): return Lighter.simple(p[0], e[0], PAINT) if not p[2] else _lifted(Lighter.simple(p[0], minf(e[0] * 0.5, DRAWN), PAINT), e[0] * 0.7))), coat)
		Lighter.turn = 1.0                       # the ink may
		_surface(mesh, _one(parts.filter(func(p): return p[1]).map(func(p): return _bare(Lighter.simple(p[0], e[1])))), ink)
		out.versions.append(mesh)
		said.append([mesh.surface_get_array_index_len(0) / 3, mesh.surface_get_array_index_len(1) / 3])
	Lighter.turn = 1.0
	var dark: Array = []
	for a in parts.filter(func(p): return p[1]).map(func(p): return p[0]) + faces:
		var less: Array = _bare(Lighter.simple(a, SHADE))
		if less[Mesh.ARRAY_INDEX].size() > 0:
			dark.append(less)
	var shade := ArrayMesh.new()
	var black := ShaderMaterial.new()
	black.shader = load("res://shaders/shade_whole.gdshader")
	black.next_pass = ink                      # his ink stands six millimetres off him and has always cast a shadow too: folds and layers get their dark edges from it
	_surface(shade, _one(dark), black)
	out.shade = shade
	print("%-16s %2d parts, %7d triangles; versions %s, shadow %d" % [id, parts.size(), parts.reduce(func(t, p): return t + p[0][Mesh.ARRAY_INDEX].size() / 3, 0), said, shade.surface_get_array_index_len(0) / 3])
	return out

## The bones of a part are numbers in its own skin; here they become the numbers of the skeleton
func _onto(a: Array, skin: Skin, s: Skeleton3D) -> void:
	var to := PackedInt32Array()
	for b in skin.get_bind_count():
		var bone := s.find_bone(skin.get_bind_name(b)) if skin.get_bind_name(b) != &"" else skin.get_bind_bone(b)
		to.append(bone)
		var off := (skin.get_bind_pose(b) * s.get_bone_global_rest(bone)).origin.length()
		if off > 0.0005:
			push_error("%s was bound %.1f mm away from where it rests" % [s.get_bone_name(bone), off * 1000.0])
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	for i in bones.size():
		bones[i] = to[bones[i]]
	a[Mesh.ARRAY_BONES] = bones

## What is drawn on the cloth (stitches, crests, creases) lies a hair above it. The coarser the cloth, the higher it must lie
func _lifted(a: Array, by: float) -> Array:
	a = a.duplicate(true)
	for i in a[Mesh.ARRAY_VERTEX].size():
		a[Mesh.ARRAY_VERTEX][i] += a[Mesh.ARRAY_NORMAL][i] * by
	return a

## Only what an outline or a shadow needs
func _bare(a: Array) -> Array:
	a = a.duplicate()
	for k in [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_TANGENT]:
		a[k] = null
	return a

func _one(list: Array) -> Array:
	# What one part has, all must have: white where nothing is painted, no weave where there are no threads
	for k: int in [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
		if list.any(func(a): return a[k] != null):
			for a in list:
				if a[k] == null:
					var n: int = a[Mesh.ARRAY_VERTEX].size()
					if k == Mesh.ARRAY_COLOR:
						a[k] = PackedColorArray()
						a[k].resize(n)
						a[k].fill(Color.WHITE)
					else:
						a[k] = PackedVector2Array()
						a[k].resize(n)
	for a in list:
		a[Mesh.ARRAY_TEX_UV2] = null
		a[Mesh.ARRAY_TANGENT] = null
	var o: Array = list[0].duplicate(true)
	for a in list.slice(1):
		var off: int = o[Mesh.ARRAY_VERTEX].size()
		for k in Mesh.ARRAY_MAX:
			if o[k] == null or k == Mesh.ARRAY_INDEX:
				continue
			o[k].append_array(a[k])
		var f: PackedInt32Array = a[Mesh.ARRAY_INDEX].duplicate()
		for i in f.size():
			f[i] += off
		o[Mesh.ARRAY_INDEX].append_array(f)
	return o

func _surface(mesh: ArrayMesh, a: Array, mat: Material) -> void:
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
