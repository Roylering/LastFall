extends RefCounted
## Draws a fighter as one whole body instead of up to sixty single parts (tools/bodies.py makes them).
## In the wardrobe and very close up the single parts are drawn, exactly as they were made; further away a version that differs by less than a pixel.

const FOLDER := "res://characters/whole/"
const FROM := [2.0, 5.5, 14.0]                # metres from the camera at which each version begins
const SLACK := 0.25                           # it changes back a little nearer, so nothing flickers between two

static var prints := {}                       # model file -> its fingerprint now, worked out once
static var single := false                    # the wardrobe is open: single parts
static var sooner := 1.0                      # more than 1: simpler versions begin that much nearer (graphics.gd)

var model: Node3D
var data: Dictionary
var nodes: Array = []                         # one for each version
var shade: MeshInstance3D
var coats: Array = []                         # its materials
var parts: Array = []                         # the single parts it stands for
var others: Array = []                        # his face: always a part of its own, but its shadow is in the whole one
var now := -9                                 # -1 = single parts

static var raws := {}                         # outfit -> its unpacked corners, while the wardrobe is open
static var jobs := {}                         # outfit -> the thread that unpacks them
static var lock := Mutex.new()

static func file_of(id: String) -> String:
	return FOLDER + id + ".res"

## Unpacks an outfit beside the game, so that putting it on does not stop the picture
static func ahead(id: String) -> void:
	if not raws.has(id) and not jobs.has(id) and ResourceLoader.exists(file_of(id)):
		jobs[id] = WorkerThreadPool.add_task(func():
			var bytes: PackedByteArray = load(file_of(id)).unpack()
			lock.lock()
			raws[id] = bytes
			lock.unlock())

static func forget() -> void:
	for id: String in jobs:
		WorkerThreadPool.wait_for_task_completion(jobs[id])
	jobs.clear()
	raws.clear()

static func _raw(id: String, d: Resource) -> PackedByteArray:
	if jobs.has(id):
		WorkerThreadPool.wait_for_task_completion(jobs[id])
		jobs.erase(id)
	return raws[id] if raws.has(id) else d.unpack()

## One look of an outfit, or an empty dictionary
static func find(id: String, look: int) -> Dictionary:
	if not ResourceLoader.exists(file_of(id)):
		return {}
	var d: Resource = load(file_of(id))
	if look >= d.looks.size():
		return {}
	var from: Dictionary = d.looks[look].from
	for f: String in from:                     # was a model changed since? Then its parts are drawn as before, only slower
		if not prints.has(f):
			prints[f] = FileAccess.get_md5(f) if FileAccess.file_exists(f) else ""      # the finished game does not carry the source files
		if prints[f] != "" and prints[f] != from[f]:
			push_warning("%s was changed. Run tools/bodies.py, or the game stays slower than it need be." % f)
			return {}
	return d.look(look, _raw(id, d))

func put_on(m: Node3D, d: Dictionary) -> void:
	model = m
	data = d
	for n in m.skeleton.get_children():
		if n is MeshInstance3D and n.visible and n.get_blend_shape_count() > 0:
			others.append(n)
		elif n is MeshInstance3D and str(n.name) in d.parts and n.visible:
			parts.append(n)
	for v: ArrayMesh in d.versions:
		var n := _node(v)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in v.get_surface_count():
			if nodes.is_empty():
				var c: ShaderMaterial = v.surface_get_material(i).duplicate()
				c.set_shader_parameter("room", m.room_picture)
				coats.append(c)
				if i == 0:
					m.painted.append(c)       # the ink does not glow
			n.set_surface_override_material(i, coats[i])
		nodes.append(n)
	shade = _node(d.shade)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var dark: ShaderMaterial = d.shade.surface_get_material(0).duplicate()
	dark.set_shader_parameter("room", m.room_picture)
	dark.next_pass = dark.next_pass.duplicate()
	dark.next_pass.set_shader_parameter("room", m.room_picture)
	shade.set_surface_override_material(0, dark)
	for n in parts + others:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	show_version(0)

func _node(mesh: ArrayMesh) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.skin = data.skin
	n.custom_aabb = AABB(Vector3(-2.5, -1.0, -2.5), Vector3(5, 5, 5))
	model.skeleton.add_child(n)
	n.skeleton = NodePath("..")
	return n

func take_off() -> void:
	for n in parts + others:
		if is_instance_valid(n):
			n.visible = true
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for c in coats:
		model.painted.erase(c)
	for n in nodes + [shade]:
		n.get_parent().remove_child(n)
		n.queue_free()

## zoom: 1 = the lens of the duel and the road; a longer lens brings him nearer
func look_from(cam: Camera3D) -> void:
	var zoom := tan(deg_to_rad(28.0)) / maxf(tan(deg_to_rad(cam.fov * 0.5)), 0.01) if cam.projection == Camera3D.PROJECTION_PERSPECTIVE else 1000.0
	var d: float = cam.global_position.distance_to(model.skeleton.global_position + Vector3(0, 1.0 * model.size, 0)) / model.size / zoom
	var want := -1
	for i in FROM.size():
		var near := d * (sooner if i > 1 else 1.0)       # the first simpler version never comes sooner: patterns like the Heron's back must stay whole
		if not single and near > FROM[i] - (SLACK if now >= i else 0.0):
			want = i
	show_version(want)

func show_version(which: int) -> void:
	if which == now:
		return
	now = which
	for i in nodes.size():
		nodes[i].visible = i == which
	for n in parts:
		n.visible = which < 0
