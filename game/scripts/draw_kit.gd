extends RefCounted
## Makes toon-shaded shapes with an ink outline.

const TOON = preload("res://shaders/toon.gdshader")
const INK = preload("res://shaders/ink.gdshader")

static func paint(mesh: PrimitiveMesh, color: Color, outline := 0.022) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = TOON
	mat.set_shader_parameter("color", color)
	if outline > 0.0:
		var ink := ShaderMaterial.new()
		ink.shader = INK
		ink.set_shader_parameter("width", outline)
		ink.set_shader_parameter("shape", 1 if mesh is BoxMesh else (2 if mesh is CylinderMesh else 0))
		mat.next_pass = ink
	mesh.material = mat
	var node := MeshInstance3D.new()
	node.mesh = mesh
	return node

static func box(size: Vector3, color: Color, outline := 0.022) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return paint(m, color, outline)

static func ball(radius: float, color: Color, outline := 0.022) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 24
	m.rings = 12
	return paint(m, color, outline)

static func capsule(radius: float, height: float, color: Color, outline := 0.022) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 16
	m.rings = 6
	return paint(m, color, outline)

static func tube(top: float, bottom: float, height: float, color: Color, outline := 0.022) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = 24
	return paint(m, color, outline)
