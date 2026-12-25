extends RefCounted
## Writes down where every bone of the ronin is while a test runs, so tools/armor_builder/cut_test.py can bend the
## real surfaces of his clothes and look for anything that cuts through. Add record=<file> to a test.

static var file: FileAccess
static var label := ""
static var every := 6
static var count := 0
static var labels := {}

static func start(model: GDScript) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("record="):
			file = FileAccess.open(a.trim_prefix("record="), FileAccess.WRITE)
		if a.begins_with("every="):
			every = int(a.trim_prefix("every="))
	if file:
		model.watch = _frame

static func _frame(m: Node3D) -> void:
	count += 1
	if count % every != 0:
		return
	if labels.is_empty():
		var bones: Array = []
		for i in m.skeleton.get_bone_count():
			bones.append(m.skeleton.get_bone_name(i))
		_write(3, ",".join(bones).to_utf8_buffer())
	if not labels.has(label):
		labels[label] = labels.size()
		_write(1, label.to_utf8_buffer())
	var o := PackedFloat32Array([labels[label], 1.0 if m.now[m.Body.SHEATHED] > 0.985 else 0.0, m.now[m.Body.GOURD]])
	var s: Skeleton3D = m.skeleton
	for i in s.get_bone_count():
		var t := s.get_bone_global_pose(i)
		o.append_array([t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z])
	var c: ShaderMaterial = m.cloth_mats[0]
	for k in ["arm_from", "arm_to", "body_from", "body_to"]:
		for q in c.get_shader_parameter(k):
			o.append_array([q.x, q.y, q.z, q.w])
	for k in ["hip_at", "chest_at"]:
		var q: Vector3 = c.get_shader_parameter(k)
		o.append_array([q.x, q.y, q.z])
	_write(2, o.to_byte_array())

static func _write(tag: int, raw: PackedByteArray) -> void:
	file.store_32(tag)
	file.store_32(raw.size())
	file.store_buffer(raw)
