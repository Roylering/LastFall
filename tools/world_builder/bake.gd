extends SceneTree
## Turns the GLB pieces made by the builders into Godot meshes that wear the world's own materials.
## godot --headless --path game -s ../tools/world_builder/bake.gd -- <folder with .glb>
func _init() -> void:
	var from: String = OS.get_cmdline_user_args()[0]
	var kinds := {}
	if not DirAccess.get_files_at(from).has("maps.json"):      # only a few pieces: keep the materials as they are
		for k in ["paint", "leaf", "stroke", "ground", "glow", "distant", "cloth", "skin", "mark"]:
			if ResourceLoader.exists("res://world/look/%s.tres" % k):
				kinds[k] = load("res://world/look/%s.tres" % k)
		_pieces(from, kinds)
		quit()
		return
	var outline := ShaderMaterial.new()
	outline.shader = load("res://world/look/outline.gdshader")
	var maps := {}
	if FileAccess.file_exists(from.path_join("maps.json")):
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from.path_join("maps.json")))
		for m in ["ground_map", "area_map"]:
			var picture := Image.create_from_data(int(info.w), int(info.h), false, Image.FORMAT_RGBAF, FileAccess.get_file_as_bytes(from.path_join(m + ".bin")))
			ResourceSaver.save(ImageTexture.create_from_image(picture), "res://world/look/%s.res" % m, ResourceSaver.FLAG_COMPRESS)
			maps[m] = load("res://world/look/%s.res" % m)
		maps["map_rect"] = Vector4(info.rect[0], info.rect[1], info.rect[2], info.rect[3])
	for k in ["paint", "leaf", "stroke", "ground", "glow", "distant", "cloth", "skin", "mark"]:
		var path := "res://world/look/%s.gdshader" % k
		if k in ["cloth", "skin", "mark"]:        # people wear exactly what the ronin wears
			var worn := ShaderMaterial.new()
			worn.shader = load("res://shaders/toon.gdshader")
			worn.set_shader_parameter("color", Color.WHITE)
			worn.set_shader_parameter("hatch", 0.35 if k == "skin" else 0.0)
			worn.set_shader_parameter("brush", 1.0 if k == "cloth" else 0.0)
			if k != "mark":
				var pen := ShaderMaterial.new()
				pen.shader = load("res://shaders/ink.gdshader")
				pen.set_shader_parameter("width", 0.0052)
				pen.set_shader_parameter("vary", 1.0)
				worn.next_pass = pen
			ResourceSaver.save(worn, "res://world/look/%s.tres" % k)
			kinds[k] = load("res://world/look/%s.tres" % k)
			continue
		if not ResourceLoader.exists(path):
			continue
		var m := ShaderMaterial.new()
		m.shader = load(path)
		for u in maps:
			if k not in ["stroke", "glow", "distant", "cloth", "skin", "mark"]:
				m.set_shader_parameter(u, maps[u])
		if k == "paint":
			m.next_pass = outline
		elif k == "leaf":
			var plain: ShaderMaterial = m.duplicate()        # distant trees: no ink
			for u in maps:
				plain.set_shader_parameter(u, maps[u])
			ResourceSaver.save(plain, "res://world/look/leaf_plain.tres")
			var edge := ShaderMaterial.new()
			edge.shader = load("res://world/look/leaf_edge.gdshader")
			m.next_pass = edge
		ResourceSaver.save(m, "res://world/look/%s.tres" % k)
		kinds[k] = load("res://world/look/%s.tres" % k)
	_pieces(from, kinds)
	print("baked")
	quit()

func _pieces(from: String, kinds: Dictionary) -> void:
	for f in DirAccess.get_files_at(from):
		if not f.ends_with(".glb"):
			continue
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		doc.append_from_file(from.path_join(f), state)
		var scene := doc.generate_scene(state)
		for node in scene.find_children("*", "ImporterMeshInstance3D", true, false) + scene.find_children("*", "MeshInstance3D", true, false):
			var mesh: ArrayMesh = node.mesh.get_mesh() if node.mesh is ImporterMesh else node.mesh
			for i in mesh.get_surface_count():
				var kind := str(mesh.surface_get_material(i).resource_name)
				mesh.surface_set_material(i, kinds[kind])
				mesh.surface_set_name(i, kind)
			mesh.resource_name = str(node.name)
			ResourceSaver.save(mesh, "res://world/kit/%s.res" % str(node.name).to_snake_case(), ResourceSaver.FLAG_COMPRESS)
		scene.free()
