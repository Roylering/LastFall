extends Node3D
## Small bursts and rings when blades meet.

func _flat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func burst(at: Vector3, color: Color, count: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mat := _flat(color)
	for i in count:
		var bit := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.05, 0.05, randf_range(0.15, 0.42))
		mesh.material = mat
		bit.mesh = mesh
		add_child(bit)
		var dir := Vector3(randf_range(-1, 1), randf_range(-0.4, 1), randf_range(-1, 1)).normalized()
		bit.position = at + dir * 0.1
		bit.look_at(at + dir * 2.0 + Vector3(0.001, 0, 0))
		var tw := create_tween()
		tw.tween_property(bit, "position", at + dir * randf_range(0.6, 1.5), 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.parallel().tween_property(bit, "scale", Vector3(0.05, 0.05, 0.05), 0.28)
		tw.tween_callback(bit.queue_free)

func ring(at: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var node := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.42
	mesh.outer_radius = 0.5
	var mat := _flat(Color("f2b632"))
	mesh.material = mat
	node.mesh = mesh
	node.position = at
	node.rotation.x = PI / 2
	add_child(node)
	node.scale = Vector3.ONE * 0.3
	var tw := create_tween()
	tw.tween_property(node, "scale", Vector3.ONE * 3.2, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tw.tween_callback(node.queue_free)
