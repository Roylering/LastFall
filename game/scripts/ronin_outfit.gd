extends RefCounted
## Changes the ronin's clothes. His head, face, hair, hands and sword stay; the rest comes from
## characters/armor/<file>.glb, built on the same skeleton by tools/armor_builder.

const ALWAYS := ["head", "hands", "saya", "sageo", "gourd"]              # pieces of ronin.glb that no outfit replaces
const HAIR := ["cap", "back", "side", "strands", "knot"]
const FOLDER := "res://characters/armor/"

const Armory = preload("res://scripts/armory.gd")
const Whole = preload("res://scripts/whole_body.gd")
static var whole := true          # draw him in one piece where that looks the same (whole_body.gd); off while those pieces are made

static var ready_files := {}      # file name -> its scene, so changing clothes is quick the second time

## How an outfit sits on him (slide: how far the belt lets the scabbard give way), in metres. All of it is added to the road clothes' sizes in ronin_body.gd.
const PLAIN := {"boxes": {}, "arms": 0.0, "belt": Vector3.ZERO, "gourd": Vector3.ZERO, "shoulders": 0.0, "guards": {"sode": "L"}, "skirt": {}, "slide": 0.022}

static func wear(m: Node3D, outfit: Dictionary, style := 0) -> void:
	if m.whole != null:
		m.whole.take_off()
		m.whole = null
	for n in m.outfit_parts:
		var mat: ShaderMaterial = n.material_override
		m.painted.erase(mat)
		m.cloth_mats.erase(mat)
		m.cloth_mats.erase(mat.next_pass)
		n.get_parent().remove_child(n)
		n.queue_free()
	m.outfit_parts.clear()
	var files: Array = outfit.get("files", [])
	var own: bool = files.is_empty()                         # the clothes he came with
	var hair: Array = outfit.style_hair[style] if outfit.has("style_hair") else outfit.get("hair", HAIR)
	for n in m.skeleton.get_children():
		if not n is MeshInstance3D:
			continue
		var name_ := str(n.name)
		var piece := name_.get_slice("_", 2) if name_.get_slice_count("_") > 2 else ""
		if name_.begins_with("drawn") or name_.begins_with("sheathed") or name_.begins_with("stopper") or name_.begins_with("gourd_"):
			continue                                          # the sword and the gourd look after themselves
		if name_.begins_with("ink_") and piece == "":
			continue                                          # his face
		if piece in outfit.get("hides", []):
			n.visible = false
		elif piece in HAIR:
			n.visible = piece in hair
		elif not piece in ALWAYS:
			n.visible = own or piece in outfit.get("keeps", [])
	if not own:
		var hidden: Array = outfit.get("hides", []) + (outfit.style_hides[style] if outfit.has("style_hides") else [])
		for f in ([files[style % files.size()]] + outfit.get("with", [])):
			var scene := _load(f)
			for n in scene.find_children("*", "MeshInstance3D", true, false):
				var piece := str(n.name).get_slice("_", 2) if str(n.name).get_slice_count("_") > 2 else ""
				if piece != "" and piece in hidden:
					continue
				n.owner = null
				n.get_parent().remove_child(n)
				m.skeleton.add_child(n)
				n.skeleton = NodePath("..")
				m._paint(n)
				m.outfit_parts.append(n)
			scene.free()
	m.body.fit = PLAIN.merged(outfit.get("fit", {}), true)
	m.body.guards = m.body.fit.guards
	var id = Armory.ALL.find_key(outfit)
	if id != null:
		in_one_piece(m, "%s_%d" % [id, style])

static func in_one_piece(m: Node3D, id: String) -> void:
	var d := Whole.find(id) if whole else null
	if d != null:
		m.whole = Whole.new()
		m.whole.put_on(m, d)

## Everything that is loaded when he puts this on
static func files_of(id: String, style: int) -> PackedStringArray:
	var o := PackedStringArray()
	var files: Array = Armory.ALL[id].get("files", [])
	if not files.is_empty():
		for f in [files[style % files.size()]] + Armory.ALL[id].get("with", []):
			o.append(FOLDER + f + ".glb")
	var body := Whole.FOLDER + "%s_%d.res" % [id, style]
	if ResourceLoader.exists(body):
		o.append(body)
	return o

static func _load(file: String) -> Node:
	if file.is_absolute_path() and not file.begins_with("res://"):       # straight from the workshop, for pictures
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		doc.append_from_file(file, state)
		return doc.generate_scene(state)
	if not ready_files.has(file):
		ready_files[file] = load(FOLDER + file + ".glb")
	return ready_files[file].instantiate()
