extends Node3D
## Pictures of the world and its pieces, with the ronin beside them for size.
## godot --path game res://tests/world_pictures.tscn -- <folder> <shot> [<shot> ...]
var duel: Node
var ronin: Node3D
var folder := ""
var stage: Node3D
var cam: Camera3D

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	duel = load("res://main.tscn").instantiate()
	add_child(duel)
	duel.set_physics_process(false)
	for c in duel.get_children():
		c.set_process(false)
	duel.get_node("Arena").queue_free()
	duel.get_node("HUD").visible = false
	duel.rival.visible = false
	ronin = duel.player
	ronin.model.set_process(false)
	cam = Camera3D.new()
	cam.fov = 56.0
	add_child(cam)
	cam.make_current()
	_light()
	for shot in args.slice(1):
		if stage:
			stage.free()
		stage = Node3D.new()
		add_child(stage)
		await call("shot_" + shot)
	get_tree().quit()

func _light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("d9d2bf")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bfc0c8")
	env.ambient_light_energy = 0.56
	env.fog_enabled = true
	env.fog_light_color = Color("d9d2bf")
	env.fog_density = 0.010
	var w := WorldEnvironment.new()
	w.environment = env
	add_child(w)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -38, 0)
	sun.light_color = Color("fff3da")
	sun.light_energy = 0.60
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)

func stand(at: Vector3, yaw := 0.0) -> void:      # yaw 0: he faces the camera side (+z)
	ronin.position = at
	ronin.rotation.y = PI + deg_to_rad(yaw)
	for i in 30:
		ronin.model._process(1.0 / 30.0)

func put(piece: String, at: Vector3, turn := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = load("res://world/kit/%s.res" % piece)
	m.position = at
	m.rotation_degrees = turn
	m.scale = size
	stage.add_child(m)
	return m

func floor_(color := Color("7d7360"), at := Vector3.ZERO, tilt := Vector3.ZERO, size := 160.0) -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(size, size)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/toon.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("hatch", 0.0)
	p.material = m
	var n := MeshInstance3D.new()
	n.mesh = p
	n.position = at
	n.rotation_degrees = tilt
	stage.add_child(n)

func take(label: String, from: Vector3, to: Vector3, fov := 56.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(from, to)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join(label + ".png"))

# --- Rocks ---

func shot_rocks() -> void:
	floor_()
	stand(Vector3(0, 0, 0.6), 15)
	put("slab", Vector3(-4.2, 0.30, 0), Vector3(0, 18, 0))
	put("block", Vector3(-1.5, 0.42, -0.2), Vector3(0, 30, 0))
	put("split", Vector3(1.9, 1.0, -0.2), Vector3(0, -15, 0))
	put("cluster", Vector3(4.0, 0.0, 0.6), Vector3(0, 10, 0))
	await take("rocks_front", Vector3(0, 1.9, 6.6), Vector3(0, 0.75, 0))
	stand(Vector3(0, 0, -0.9), 195)
	await take("rocks_back", Vector3(0, 1.9, -6.8), Vector3(0, 0.75, 0))

func shot_sizes() -> void:
	floor_()
	stand(Vector3(0.1, 0, 0.9), 0)
	put("block", Vector3(-3.4, 0.22, 0.6), Vector3(0, 20, 0), Vector3.ONE * 0.57)
	put("block", Vector3(-1.7, 0.40, 0.0), Vector3(0, 20, 0), Vector3.ONE * 1.1)
	put("block", Vector3(2.1, 0.62, -0.6), Vector3(0, 20, 0), Vector3.ONE * 1.7)
	put("block", Vector3(4.6, 0.42, 0.3), Vector3(0, 20, 0), Vector3(-1.2, 1.2, 1.2))
	put("block", Vector3(6.9, 0.40, -0.3), Vector3(0, 20, 0), Vector3(1.75, 1.0, 1.25))
	await take("sizes", Vector3(1.6, 2.0, 7.6), Vector3(1.6, 0.7, 0))

func shot_turned() -> void:       # on forest ground, so there is moss
	if not FileAccess.file_exists("user://rocks.json"):      # a sample of placed rocks, written by hand when the rocks were made
		return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://rocks.json"))
	put("land", Vector3.ZERO)
	var y: float = data.at[1]
	var at := Vector3(data.at[0], y, data.at[2])
	stand(at + Vector3(-4.6, 0.0, 0.8), 10)
	ronin.position.y = data.stand
	put("split", at + Vector3(-2.4, 0.75, 0), Vector3(0, 0, 0))
	put("split", at + Vector3(0.9, 0.35, 0), Vector3(20, 60, 90))
	put("split", at + Vector3(4.2, 0.35, 0), Vector3(-75, 150, 12))
	await take("turned", at + Vector3(0, 3.0, 7.4), at + Vector3(0, 0.4, 0))

func layout(list: Array) -> void:
	for o in list:
		var m := put(o.piece, Vector3(o.at[0], o.at[1], o.at[2]))
		var b: Array = o.basis
		m.basis = Basis(Vector3(b[0], b[1], b[2]), Vector3(b[3], b[4], b[5]), Vector3(b[6], b[7], b[8]))

func shot_cliff() -> void:
	if not FileAccess.file_exists("user://rocks.json"):      # a sample of placed rocks, written by hand when the rocks were made
		return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://rocks.json"))
	put("land", Vector3.ZERO)
	layout(data.cliff)
	layout(data.group)
	duel.rival.visible = true
	duel.rival.model.set_process(false)
	duel.rival.position = Vector3(0, 0, -3.5)
	duel.rival.rotation.y = PI
	for i in 30:
		duel.rival.model._process(1.0 / 30.0)
	stand(Vector3(0, 0, 3.5), 180)
	for k in 6:             # the fight camera, the two men facing six ways
		var way := Vector3.BACK.rotated(Vector3.UP, k * PI / 3.0)
		duel.rival.position = -way * 3.5
		duel.rival.rotation.y = atan2(-way.x, -way.z)
		duel.rival.model._process(0.03)
		stand(way * 3.5, rad_to_deg(atan2(-way.x, -way.z)))
		var g: Array = duel.camera._goal()
		await take("fight_%d" % (k * 60), g[0], g[1])
	duel.rival.visible = false
	await take("wall_north", Vector3(0, 2.0, -3), Vector3(0, 2.6, -20))
	await take("wall_east", Vector3(3, 2.0, 0), Vector3(20, 2.6, 0))
	duel.rival.visible = false
	var at := Vector3(data.at[0], data.at[1], data.at[2])
	stand(at + Vector3(-3.4, 0, 1.6), 0)
	ronin.position.y = data.stand
	await take("group", at + Vector3(-1.0, 1.9, 7.6), at + Vector3(-0.4, 0.7, 0))
	var c: Array = data.group.filter(func(o): return o.piece == "cluster")[0].at
	var spot := Vector3(c[0], c[1], c[2])
	await take("cluster_low", spot + Vector3(0.4, 0.55, 2.0), spot)

# --- Animals ---

func animal(kind: String, at: Vector3, yaw: float, clip: String, when: float, size: float) -> void:
	var a: Node3D = load("res://world/animals/%s.glb" % kind).instantiate()
	stage.add_child(a)
	a.position = at
	a.rotation_degrees.y = yaw
	a.scale = Vector3.ONE * size
	for m in a.find_children("*", "MeshInstance3D", true, false):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/toon.gdshader")
		mat.set_shader_parameter("color", Color.WHITE)
		mat.set_shader_parameter("hatch", 0.0)
		mat.set_shader_parameter("brush", 1.0)
		var ink := ShaderMaterial.new()
		ink.shader = load("res://shaders/ink.gdshader")
		ink.set_shader_parameter("width", 0.0055 / size / 100.0)
		mat.next_pass = ink
		m.material_override = mat
	var p: AnimationPlayer = a.find_children("*", "AnimationPlayer", true, false)[0]
	p.play(clip)
	p.advance(when)

func shot_animals() -> void:
	floor_()
	stand(Vector3(0, 0, 0), 0)
	animal("shiba", Vector3(-1.6, 0, 0.7), 35, "Idle", 0.4, 0.20)
	animal("deer", Vector3(2.0, 0, 0.2), -40, "Idle", 0.4, 0.28)
	await take("animals", Vector3(0.3, 1.5, 4.6), Vector3(0.3, 0.8, 0), 50)

# --- Village kit ---

func shot_farm() -> void:
	floor_(Color("8f8060"))
	put("farm_a", Vector3.ZERO)
	stand(Vector3(1.05, 0, 3.55), 10)
	await take("farm_front", Vector3(3.5, 2.0, 13.5), Vector3(0.3, 2.6, 0))
	await take("farm_close", Vector3(-1.6, 1.7, 7.4), Vector3(0.4, 1.55, 2.4))
	await take("farm_back", Vector3(-9.0, 2.2, -10.0), Vector3(0, 2.4, 0))
	await take("farm_side", Vector3(12.5, 2.0, 5.0), Vector3(0.5, 2.3, 0))

func shot_town() -> void:
	floor_(Color("8f8060"))
	put("town_a", Vector3.ZERO)
	stand(Vector3(-0.1, 0, 3.0), 10)
	await take("town_front", Vector3(3.0, 2.0, 10.5), Vector3(0.0, 1.8, 0))
	await take("town_close", Vector3(-2.2, 1.7, 6.0), Vector3(0.2, 1.6, 2.0))
	await take("town_back", Vector3(-7.0, 2.4, -7.5), Vector3(0, 1.7, 0))
	await take("town_above", Vector3(5.5, 5.5, 6.5), Vector3(0, 2.2, 0))

func shot_houses() -> void:
	floor_(Color("8f8060"))
	stand(Vector3(0.4, 0, 6.2), 0)
	put("farm_a", Vector3(-11.5, 0, 0), Vector3(0, 14, 0))
	put("farm_b", Vector3(0, 0, -1.5), Vector3(0, -6, 0))
	put("farm_c", Vector3(11.5, 0, 0), Vector3(0, -20, 0))
	await take("farms", Vector3(0, 3.0, 19), Vector3(0, 2.6, 0))
	for c in stage.get_children().slice(1):
		c.free()
	put("town_a", Vector3(-8.5, 0, 0), Vector3(0, 14, 0))
	put("town_b", Vector3(0, 0, -1.0), Vector3(0, -6, 0))
	put("town_c", Vector3(8.5, 0, 0), Vector3(0, -20, 0))
	await take("towns", Vector3(0, 2.6, 15), Vector3(0, 1.8, 0))

func shot_gate() -> void:
	floor_(Color("8f8060"))
	put("gate", Vector3.ZERO)
	put("lantern", Vector3(-3.6, 0, 1.2))
	put("lantern", Vector3(3.6, 0, 1.2), Vector3(0, 90, 0))
	stand(Vector3(0.6, 0, 2.0), 0)
	await take("gate_front", Vector3(0.8, 1.8, 9.5), Vector3(0, 2.8, 0))
	await take("gate_close", Vector3(-3.2, 1.7, 5.0), Vector3(0.6, 3.6, 0))
	stand(Vector3(0, 0, 33), 180)
	await take("gate_36m", Vector3(0, 2.0, 36), Vector3(0, 1.9, 0))

func shot_props() -> void:
	floor_(Color("8f8060"))
	stand(Vector3(0.2, 0, 1.2), 0)
	put("well", Vector3(-2.2, 0, 0))
	put("lantern", Vector3(-4.2, 0, 0.6))
	put("jars", Vector3(-0.6, 0, -0.4))
	put("bales", Vector3(1.7, 0, -0.4), Vector3(0, 30, 0))
	put("cart", Vector3(4.2, 0, -0.6), Vector3(0, 60, 0))
	for i in 5:
		put("fence" if i != 3 else "fence_b", Vector3(-5 + i * 2, 0, -2.4))
	await take("props_1", Vector3(0, 1.9, 6.8), Vector3(0, 0.7, -0.5))
	for c in stage.get_children().slice(1):
		c.free()
	put("woodpile", Vector3(-4.6, 0, 0), Vector3(0, 60, 0))
	put("rice_rack", Vector3(-1.9, 0, -1.2))
	put("tub", Vector3(-1.2, 0, 0.7))
	put("baskets", Vector3(1.3, 0, 0.5))
	put("bench", Vector3(2.0, 0, -0.9))
	put("jizo", Vector3(3.6, 0, 0.0))
	put("signpost", Vector3(4.9, 0, 0.2))
	put("washing", Vector3(1.6, 0, -2.6))
	put("tools", Vector3(-3.4, 0, 0.8))
	await take("props_2", Vector3(0, 1.9, 6.8), Vector3(0, 0.7, -0.5))

func shot_yard() -> void:
	floor_(Color("837b6e"))
	stand(Vector3(0.3, 0, 1.6), 0)
	put("fort_a", Vector3(-3.6, 0, -1.5), Vector3(0, 8, 0))
	put("gate_wreck", Vector3(0.6, 0, -2.2))
	put("fort_b", Vector3(4.6, 0, -1.6), Vector3(0, -12, 0))
	put("banner_a", Vector3(-1.9, 0, 0.0))
	put("banner_b", Vector3(5.6, 0, 0.6), Vector3(0, -15, 0))
	put("swords", Vector3(1.9, 0, 0.8))
	put("clubs", Vector3(3.6, 0, 0.6), Vector3(0, -10, 0))
	put("campfire", Vector3(-3.2, 0, 1.8))
	await take("yard", Vector3(0.4, 1.9, 8.2), Vector3(0.5, 1.4, 0))

func shot_corner() -> void:
	put("land", Vector3.ZERO)
	put("farm_a", Vector3(-9, 1.0, 112), Vector3(0, 60, 0))
	put("block", Vector3(-4.9, 1.25, 114.9), Vector3(10, 40, 0), Vector3.ONE * 0.9)
	put("cluster", Vector3(-4.6, 1.05, 116.0), Vector3(0, 40, 0))
	stand(Vector3(-3.4, 1.0, 113.4), 60)
	ronin.position.y = 1.0
	await take("corner", Vector3(-1.2, 2.7, 118.2), Vector3(-6.0, 2.2, 112.6))

func shot_uneven() -> void:
	floor_(Color("8f8060"), Vector3.ZERO, Vector3(0, 0, 2.2), 60)
	put("farm_b", Vector3.ZERO, Vector3(0, 12, 0))
	stand(Vector3(3.6, 0.14, 4.0), 20)
	ronin.position.y = 0.14
	await take("uneven", Vector3(4.5, 1.6, 9.5), Vector3(-0.6, 1.3, 0))
	await take("uneven_low", Vector3(-6.6, 0.9, 7.0), Vector3(-1.5, 0.5, 1.0))

func shot_near() -> void:
	floor_(Color("8f8060"))
	put("well", Vector3(-1.6, 0, 0), Vector3(0, 20, 0))
	put("jizo", Vector3(1.6, 0, -0.2), Vector3(0, -15, 0))
	put("lantern", Vector3(0.1, 0, -0.6))
	stand(Vector3(0.5, 0, 0.9), 10)
	await take("near_1", Vector3(0.0, 1.55, 3.9), Vector3(0, 0.95, 0))
	for c in stage.get_children().slice(1):
		c.free()
	put("clubs", Vector3(-1.5, 0, 0), Vector3(0, 15, 0))
	put("swords", Vector3(1.3, 0, 0.3))
	put("banner_b", Vector3(2.0, 0, -0.8))
	put("fort_a", Vector3(0.5, 0, -2.4))
	stand(Vector3(0.2, 0, 0.9), 10)
	await take("near_2", Vector3(0.0, 1.6, 4.4), Vector3(0, 1.15, 0))

func shot_mended() -> void:       # what the checker asked to see again
	floor_(Color("8f8060"))
	put("farm_a", Vector3.ZERO)
	stand(Vector3(5.2, 0, 3.4), 40)
	await take("m_shed", Vector3(8.5, 1.8, 7.5), Vector3(4.6, 1.9, 0.5))
	for c in stage.get_children().slice(1):
		c.free()
	put("fort_a", Vector3(-3.4, 0, -1.5), Vector3(0, 6, 0))
	put("gate_wreck", Vector3(1.4, 0, -1.8))
	put("fort_b", Vector3(5.6, 0, -1.6), Vector3(0, -8, 0))
	put("banner_a", Vector3(-1.2, 0, 0.6))
	stand(Vector3(3.8, 0, 1.2), -10)
	await take("m_fort", Vector3(1.4, 1.8, 7.6), Vector3(1.0, 1.4, 0))
	await take("m_wreck", Vector3(4.8, 1.0, 3.2), Vector3(1.2, 0.8, -0.6))
	for c in stage.get_children().slice(1):
		c.free()
	put("bales", Vector3(-1.2, 0, 0.2), Vector3(0, 25, 0))
	put("signpost", Vector3(1.2, 0, 0), Vector3(0, -15, 0))
	stand(Vector3(0.2, 0, 0.2), 0)
	await take("m_small", Vector3(0, 1.3, 3.6), Vector3(0, 0.8, 0))

# --- Forest kit ---

func shot_trees() -> void:
	floor_(Color("6b6248"))
	stand(Vector3(0.0, 0, 2.6), 0)
	put("cedar_a", Vector3(-9.0, 0, -1))
	put("cedar_b", Vector3(-4.6, 0, -1.5))
	put("pine_a", Vector3(0.6, 0, -2.0))
	put("maple_a", Vector3(5.6, 0, -0.5))
	put("bamboo_a", Vector3(10.4, 0, -1.5))
	put("dead_a", Vector3(14.2, 0, -1.0))
	await take("trees", Vector3(2.0, 3.2, 17.5), Vector3(2.0, 5.2, 0), 58)
	await take("trees_near", Vector3(1.0, 1.7, 6.2), Vector3(4.4, 3.4, -0.5))
	await take("cedar_near", Vector3(-6.4, 1.7, 5.0), Vector3(-6.8, 4.6, -1.2))

func shot_ten() -> void:
	floor_(Color("6b6248"))
	stand(Vector3(0.0, 0, 5.0), 180)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 12:
		var s := rng.randf_range(0.8, 1.2)
		put("cedar_a" if i % 2 else "cedar_b", Vector3((i % 6) * 4.4 - 11 + rng.randf_range(-1.2, 1.2), 0, -6.5 * (i / 6) - 2 + rng.randf_range(-1.5, 1.5)),
			Vector3(rng.randf_range(-3, 3), rng.randf() * 360, rng.randf_range(-3, 3)), Vector3(s * (-1 if rng.randf() < 0.5 else 1), s * rng.randf_range(0.9, 1.12), s))
	await take("ten_cedars", Vector3(0.5, 1.9, 13.0), Vector3(0, 4.6, 0), 60)

func shot_growth() -> void:
	floor_(Color("6b6248"))
	stand(Vector3(0.0, 0, 0.9), 0)
	var names := ["fern_a", "fern_b", "grass_dry", "grass_green", "pampas", "bush_a", "bush_b", "stump", "log", "radish", "leaves_red", "leaves_brown", "roots_a"]
	for i in names.size():
		put(names[i], Vector3((i % 7) * 1.7 - 5.1, 0, -2.6 if i < 7 else 1.6))
	await take("growth", Vector3(0, 2.1, 6.4), Vector3(0, 0.5, -0.6))
	await take("growth_near", Vector3(-2.6, 1.0, 0.2), Vector3(-2.2, 0.45, -2.6))

func shot_great() -> void:
	floor_(Color("6b6248"))
	put("great_cedar", Vector3.ZERO)
	stand(Vector3(1.8, 0, 2.6), 20)
	await take("great_near", Vector3(-1.8, 1.8, 8.2), Vector3(0.2, 3.2, 0))
	put("gate", Vector3(0, 0, 20))
	put("lantern", Vector3(-3.6, 0, 21))
	put("lantern", Vector3(3.6, 0, 21))
	stand(Vector3(0, 0, 53), 180)
	await take("great_far", Vector3(0.9, 1.9, 56), Vector3(0, 6.0, 0))

# --- Villagers ---

func person(who: String, at: Vector3, yaw := 0.0) -> Node3D:
	var n: Node3D = load("res://world/pieces/%s.tscn" % who).instantiate()
	stage.add_child(n)
	n.set_process(false)
	n.position = at
	n.rotation_degrees.y = yaw
	n.t = 0.0
	n.live(0.01)
	return n

func shot_people() -> void:
	floor_(Color("9a907a"))
	for side in [["front", 0.0], ["side", 90.0], ["back", 180.0]]:
		stand(Vector3(0.15, 0, 0), side[1])
		var all := [person("old_man", Vector3(-2.5, 0, 0), side[1]), person("woman", Vector3(-1.15, 0, 0), side[1]), person("farmer", Vector3(1.6, 0, 0), side[1]), person("child", Vector3(2.9, 0, 0), side[1])]
		put("bench", Vector3(-2.5, 0, 0), Vector3(0, side[1], 0))
		await take("people_" + side[0], Vector3(0.1, 1.35, 5.3), Vector3(0.1, 0.85, 0), 50)
		for c in stage.get_children().slice(1):
			c.free()

func shot_faces() -> void:
	floor_(Color("9a907a"))
	stand(Vector3(9, 0, 0))
	for w in [["old_man", 1.17, 0.12], ["woman", 1.40, 0.12], ["farmer", 1.45, 0.24], ["child", 0.70, 0.06]]:
		var n := person(w[0], Vector3.ZERO, 0.0)
		n.head.rotation_degrees.x = 0.0
		await take("face_" + w[0], Vector3(0.28, w[1] + 0.02, w[2] + 0.80), Vector3(0, w[1], w[2]), 38)
		n.free()

func _live(n: Node, seconds: float) -> void:
	for k in int(seconds / 0.05):
		n.live(0.05)

## every hand from two sides, in the hardest moments of the work
func shot_hands() -> void:
	floor_(Color("9a907a"))
	stand(Vector3(0, 0, 40))
	for w in [["woman", [0.1, 1.2, 1.9]], ["farmer", [0.2, 1.24, 1.7, 2.35]], ["old_man", [1.0, 8.0]], ["child", [0.2, 1.5]]]:
		var n := person(w[0], Vector3.ZERO, 0.0)
		for i in w[1].size():
			n.free()
			n = person(w[0], Vector3.ZERO, 0.0)
			_live(n, w[1][i])
			for h in ["R", "L"]:
				var at: Vector3 = n.get_node("Hand" + h).global_position
				for side in [["a", Vector3(-0.42, 0.12, 0.34)], ["b", Vector3(0.40, 0.16, 0.30)]]:
					await take("hand_%s%d%s%s" % [w[0], i, h, side[0]], at + side[1] * (0.8 if w[0] == "child" else 1.0), at, 40)
		n.free()

## how far each wrist bends and whether an arm comes up short, over a whole round of work
func shot_wrists() -> void:
	for w in ["woman", "farmer", "old_man", "child"]:
		var n := person(w, Vector3.ZERO, 0.0)
		var worst := {"r": [0.0, 0.0], "l": [0.0, 0.0]}
		for k in 1200:
			n.live(0.02)
			if n.strain.l[1] > 0.001 and k < 160:
				print(k * 0.02, n.strain)
			for h in worst:
				worst[h] = [maxf(worst[h][0], n.strain[h][0]), maxf(worst[h][1], n.strain[h][1] * 1000.0)]
		print(w, "  wrist bend in degrees, arm short by mm: ", worst)
		n.free()

## Writes down where forearms, hands and tools are over a whole round of work; tools/world_builder/inside.py then
## checks that none of these points lies inside a body, a head or a leg.
func shot_inside() -> void:
	var all := {}
	for w in ["woman", "farmer", "old_man", "child"]:
		var n := person(w, Vector3.ZERO, 0.0)
		var out := {"base": [], "top": [], "head": []}
		for k in 64:
			_live(n, 0.2)
			var pts := []
			for h in ["R", "L"]:
				var fore: Transform3D = n.get_node("Fore" + h).global_transform
				var l: Dictionary = n.limbs[h.to_lower()]
				for q in 5:
					var x: float = l.b * lerpf(0.45, 1.0, q / 4.0)
					for a in 8:
						pts.append(["forearm " + h, fore * (Vector3(x, 0, 0) + Vector3(0, cos(a * PI / 4), sin(a * PI / 4)) * 0.022 * l.k)])
				var hand: Transform3D = n.get_node("Hand" + h).global_transform
				for x in [-0.05, -0.02, 0.01]:
					for z in [0.03, -0.03]:
						pts.append(["hand " + h, hand * (Vector3(x, 0.01, z) * l.k)])
			if n.tool:
				var reach: Array = {"woman": [Vector3(0, 0.3, 0), Vector3(0, 1.33, 0)], "farmer": [Vector3(0, 0, -0.075), Vector3(0, 0, 1.2)], "old_man": [Vector3(0, 0, -0.03), Vector3(0, 0.02, -0.27)]}[w]
				for q in 15:
					pts.append(["tool", n.tool.global_transform * (reach[0] as Vector3).lerp(reach[1], q / 14.0)])
			for m in [["base", "Base"], ["top", "Top"], ["head", "Top/Head/Work"]]:
				var back: Transform3D = n.get_node(m[1]).global_transform.affine_inverse()
				for p in pts:
					var at: Vector3 = back * p[1]
					out[m[0]].append([p[0], snappedf(n.t, 0.1), at.x, at.y, at.z])
		all[w] = out
		n.free()
	FileAccess.open(folder.path_join("inside.json"), FileAccess.WRITE).store_string(JSON.stringify(all))

func shot_pet() -> void:
	floor_(Color("9a907a"))
	stand(Vector3(0, 0, 40))
	var d := Node3D.new()
	d.set_script(load("res://world/animal.gd"))
	d.stroked = true
	stage.add_child(d)
	d.set_process(false)
	d.position = Vector3(-0.13, 0, 0.385)
	d.rotation_degrees.y = 90
	d.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	d.player.advance(0.6)
	var n := person("child", Vector3.ZERO, 0.0)
	n.friend = d
	_live(n, 2.8)
	for i in 3:
		await take("pet_%d_a" % i, Vector3(-1.05, 0.95, 0.75), Vector3(-0.05, 0.40, 0.22), 44)
		await take("pet_%d_b" % i, Vector3(0.95, 0.80, -0.35), Vector3(-0.05, 0.40, 0.25), 44)
		await take("pet_%d_c" % i, Vector3(-0.2, 0.75, 1.55), Vector3(-0.05, 0.40, 0.25), 44)
		_live(n, 0.85)

func shot_pipe() -> void:
	floor_(Color("9a907a"))
	for m in [["work", 7.9, false], ["held", 2.0, false], ["look", 2.0, true]]:
		stand(Vector3(0, 0, 40))
		var n := person("old_man", Vector3.ZERO, 0.0)
		put("bench", Vector3.ZERO, Vector3.ZERO)
		if m[2]:
			_live(n, 7.9)
			n.stranger = ronin
			ronin.position = Vector3(-2.2, 0, 3.6)
		_live(n, m[1])
		await take("pipe_%s_side" % m[0], Vector3(-1.15, 1.18, 0.55), Vector3(0, 1.0, 0.22), 46)
		await take("pipe_%s_front" % m[0], Vector3(-0.35, 1.18, 1.35), Vector3(0, 1.0, 0.2), 46)
		ronin.position = Vector3(0, 0, 40)
		for c in stage.get_children().slice(1):
			c.free()

func shot_eyes() -> void:
	floor_(Color("9a907a"))
	for w in ["old_man", "woman", "farmer", "child"]:
		var n := person(w, Vector3.ZERO, 0.0)
		n.stranger = ronin
		ronin.position = Vector3(-1.2, 0, 4.2)
		_live(n, 2.4)
		ronin.position = Vector3(0, 0, 40)
		var at: Vector3 = n.head.global_transform * Vector3(0, 0.11, 0.05)
		await take("eyes_" + w, at + Vector3(-0.24, 0.05, 0.72), at, 32)
		n.free()

func shot_strips() -> void:
	floor_(Color("9a907a"))
	stand(Vector3(0, 0, 40))
	for w in [["woman", 3.0], ["farmer", 2.9], ["old_man", 6.0], ["child", 2.4]]:
		var n := person(w[0], Vector3.ZERO, 55.0)
		if w[0] == "old_man":
			put("bench", Vector3.ZERO, Vector3(0, 55, 0))
		var size := 0.62 if w[0] == "child" else 1.0
		for i in 6:
			for k in 10:
				n.live(w[1] / 60.0)
			await take("strip_%s_%d" % [w[0], i], Vector3(0.2, 1.15 * size, 3.5 * size), Vector3(0.2, 0.85 * size, 0), 46)
		n.stranger = ronin          # he walks up from the front
		ronin.position = Vector3(1.0, 0, 5.0)
		for k in 40:
			n.live(0.05)
		await take("strip_%s_look" % w[0], Vector3(0.2, 1.15 * size, 3.5 * size), Vector3(0.2, 0.85 * size, 0), 46)
		ronin.position = Vector3(0, 0, 40)
		for c in stage.get_children().slice(1):
			c.free()
	var d := Node3D.new()
	d.set_script(load("res://world/animal.gd"))
	d.kind = "deer"
	d.flees_to = PackedVector2Array([Vector2(9, 0)])
	stage.add_child(d)
	d.set_process(false)
	d.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	d.position = Vector3(-3.0, 0, 0)
	d.rotation_degrees.y = 60
	d.stranger = ronin
	ronin.position = Vector3(-4, 0, 1)
	for i in 8:
		for k in 4:
			d.live(0.0333)
			d.player.advance(0.0333)
		ronin.position = Vector3(0, 0, 40)
		await take("strip_deer_%d" % i, d.position + Vector3(0.6, 1.0, 3.1), d.position + Vector3(0.0, 0.62, 0), 46)
