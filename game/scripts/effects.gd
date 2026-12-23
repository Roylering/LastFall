extends Node3D
## Small bursts and rings when blades meet, and shockwaves along the ground.

const Kit = preload("res://scripts/draw_kit.gd")
const ROCKS := 44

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

# --- Shockwave: broken ground thrown up in a widening ring, with a red edge so you know to dodge ---

func wave(at: Vector3) -> Node3D:
	if DisplayServer.get_name() == "headless":
		return null
	var node := Node3D.new()
	node.position = at
	add_child(node)
	var edge := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.95
	mesh.outer_radius = 1.0
	mesh.rings = 64
	mesh.ring_segments = 6
	mesh.material = _flat(Color("c8321e"))
	edge.mesh = mesh
	edge.name = "edge"
	node.add_child(edge)
	for i in ROCKS:
		var size := randf_range(0.08, 0.20)
		var rock := Kit.box(Vector3(size, size * randf_range(0.8, 1.6), size), Color("a8987a") if i % 3 else Color("8a795c"), 0.016)
		rock.rotation = Vector3(randf_range(-0.5, 0.5), randf() * TAU, randf_range(-0.5, 0.5))
		rock.set_meta("angle", TAU * (i + randf_range(-0.3, 0.3)) / ROCKS)
		rock.set_meta("back", randf_range(-0.15, 0.45))
		rock.set_meta("high", randf_range(0.05, 0.34))
		node.add_child(rock)
	for i in 9:                    # cracks where the club struck
		var crack := MeshInstance3D.new()
		var line := BoxMesh.new()
		var length := randf_range(0.7, 1.9)
		line.size = Vector3(randf_range(0.012, 0.030), 0.006, length)
		line.material = _flat(Color("2a211a"))
		crack.mesh = line
		var a := TAU * i / 9.0 + randf_range(-0.25, 0.25)
		crack.rotation.y = a
		crack.position = Vector3(sin(a), 0, cos(a)) * (length * 0.5 + 0.1) + Vector3(0, 0.012, 0)
		crack.name = "crack%d" % i
		node.add_child(crack)
	return node

func show_wave(node: Node3D, radius: float, part: float) -> void:
	if node == null:
		return
	var life := clampf((1.0 - part) * 3.0, 0.0, 1.0)
	for c in node.get_children():
		if c.name == "edge":
			c.scale = Vector3(radius, 1.6, radius)
			c.position.y = 0.03
			c.mesh.material.albedo_color.a = 0.9 * life
		elif c.has_meta("angle"):
			var a: float = c.get_meta("angle")
			var r: float = maxf(radius - c.get_meta("back"), 0.1)
			c.position = Vector3(sin(a) * r, c.get_meta("high") * life * (0.7 + 0.3 * sin(radius * 5.0 + a * 7.0)) - 0.05, cos(a) * r)
			c.scale = Vector3.ONE * lerpf(0.05, 1.0, life) * clampf(radius / 1.8, 0.25, 1.0)

func end_wave(node: Node3D) -> void:
	if node != null:
		for c in node.get_children():
			c.visible = str(c.name).begins_with("crack")
		var tw := create_tween()
		tw.tween_interval(1.2)          # the cracks stay a moment
		tw.tween_callback(node.queue_free)

func clear_waves() -> void:
	for c in get_children():
		if c.has_node("edge"):
			c.queue_free()
