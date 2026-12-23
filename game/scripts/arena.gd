extends Node3D
## A round, ruined duelling ground. Everything here is placeholder.

const S = preload("res://scripts/settings.gd")
const Kit = preload("res://scripts/draw_kit.gd")

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("e4d8bd")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bfc0c8")
	env.ambient_light_energy = 0.42
	env.fog_enabled = true
	env.fog_light_color = Color("e4d8bd")
	env.fog_density = 0.012
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -38, 0)
	sun.light_color = Color("fff3da")
	sun.light_energy = 0.60
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)

	var r := S.ARENA_RADIUS
	_put(Kit.tube(60, 60, 0.2, Color("cbb994"), 0.0), Vector3(0, -0.45, 0))
	_put(Kit.tube(r + 1.2, r + 1.4, 0.3, Color("bfae8c"), 0.04), Vector3(0, -0.15, 0))
	_ring(r + 0.35, 0.10)
	_ring(r * 0.55, 0.05)
	_ring(1.0, 0.04)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 14:
		var a := TAU * i / 14.0
		var out := Vector3(sin(a), 0, cos(a))
		var h := rng.randf_range(0.9, 4.6)
		_put(Kit.box(Vector3(1.3, 0.4, 1.3), Color("a8987a"), 0.035), out * (r + 3.0) + Vector3(0, -0.1, 0), a)
		_put(Kit.tube(0.42, 0.48, h, Color("d6c8aa"), 0.035), out * (r + 3.0) + Vector3(0, h * 0.5, 0), a)
		if i % 3 == 0:
			var pole := out * (r + 2.0) + Vector3(sin(a + 1.5), 0, cos(a + 1.5)) * 2.0
			_put(Kit.tube(0.05, 0.05, 4.4, Color("4a3728"), 0.02), pole + Vector3(0, 2.2, 0))
			_put(Kit.box(Vector3(0.95, 2.0, 0.04), Color("8d3a32"), 0.025), pole + Vector3(0, 3.1, 0), a)
	for i in 22:
		var a := rng.randf() * TAU
		var size := rng.randf_range(0.15, 0.55)
		var rock := _put(Kit.box(Vector3(size, size * 0.6, size * 0.8), Color("a8987a"), 0.02),
			Vector3(sin(a), 0, cos(a)) * rng.randf_range(r + 1.8, r + 7.0) + Vector3(0, -0.2, 0), rng.randf() * TAU)
		rock.rotation.x = rng.randf_range(-0.3, 0.3)
	# Distant hills
	for i in 9:
		var a := TAU * i / 9.0 + 0.2
		var hill := Kit.ball(rng.randf_range(9, 15), Color("cdbf9f"), 0.0)
		_put(hill, Vector3(sin(a), 0, cos(a)) * 52 + Vector3(0, -6, 0))

func _put(node: MeshInstance3D, at: Vector3, turn := 0.0) -> MeshInstance3D:
	node.position = at
	node.rotation.y = turn
	add_child(node)
	return node

func _ring(radius: float, width: float) -> void:
	var m := TorusMesh.new()
	m.inner_radius = radius - width
	m.outer_radius = radius + width
	m.rings = 72
	m.ring_segments = 6
	var ring := Kit.paint(m, Color("6e5f49"), 0.0)
	ring.scale.y = 0.12
	_put(ring, Vector3(0, 0.0, 0))
