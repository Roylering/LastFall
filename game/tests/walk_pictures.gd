extends Node3D
## Pictures along the way, from behind his shoulder.  -- <folder> <metres along the path> [...]   or a name from SPOTS
const SPOTS := {"oldman": [Vector3(3.2, 2.5, 127.0), Vector3(6.6, 1.7, 122.4)], "sweep": [Vector3(0.4, 2.6, 113.2), Vector3(-4.6, 1.7, 109.0)], "field": [Vector3(4.6, 2.7, 109.4), Vector3(10.6, 1.7, 107.0)], "petting": [Vector3(2.6, 2.3, 114.0), Vector3(5.5, 1.35, 116.2)], "deer": [Vector3(6.5, 5.0, 48.5), Vector3(9.0, 3.4, 40.0)], "fire": [Vector3(4.5, 2.4, -8.0), Vector3(-2.0, 1.8, -18.5)], "above": [Vector3(30, 46, 150), Vector3(0, 0, 80)], "top": [Vector3(0, 125, 62), Vector3(0, 0, 40)], "street": [Vector3(-2.5, 3.0, 131.5), Vector3(1.0, 2.4, 108)], "square": [Vector3(4.2, 3.0, 104.8), Vector3(-6.0, 2.4, 113)], "back": [Vector3(0.6, 4.4, 95.5), Vector3(0.5, 2.0, 116)]}
var duel: Node
var world: Node3D
var cam: Camera3D
var line: Array
var folder: String

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	duel = load("res://main.tscn").instantiate()
	add_child(duel)
	duel.set_physics_process(false)
	for c in duel.get_children():
		c.set_process(false)
	duel.get_node("Arena").free()
	duel.get_node("HUD").visible = false
	duel.player.model.set_process(false)
	duel.rival.model.set_process(false)
	duel.rival.position = Vector3(0, 0, -3.5)
	duel.rival.rotation.y = PI
	for i in 30:
		duel.rival.model._process(0.033)
	world = load("res://world/world.tscn").instantiate()
	add_child(world)
	world.meet(duel.player)
	for g in ["People", "Animals"]:
		for n in world.get_node(g).get_children():
			n.set_process(false)
	cam = Camera3D.new()
	cam.fov = 56.0
	cam.far = 500.0
	add_child(cam)
	cam.make_current()
	line = JSON.parse_string(FileAccess.get_file_as_string("res://world/path.json"))
	for a in args.slice(1):
		if SPOTS.has(a):
			world.mood(Vector3(0, 0, 110), 1.0)
			_stand(1.0 * 15.0, 0.0)
			if a in ["deer", "fire"]:
				world.mood(SPOTS[a][1], 1.0)
			for g in ["People", "Animals"]:
				for n in world.get_node(g).get_children():
					n.stranger = null
					n.live(0.6)
			await _take(a, SPOTS[a][0], SPOTS[a][1])
		elif a.begins_with("fight"):
			world.mood(Vector3.ZERO, 1.0)
			var way := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(float(a.trim_prefix("fight"))))
			duel.rival.position = -way * 3.5
			duel.rival.rotation.y = atan2(-way.x, -way.z)
			duel.rival.model._process(0.03)
			duel.player.position = way * 3.5
			duel.player.rotation.y = atan2(way.x, way.z)
			for i in 30:
				duel.player.model._process(0.033)
			var g: Array = duel.camera._goal()
			await _take(a, g[0], g[1])
		else:
			var m := float(a)
			_stand(m, 0.0)
			var p: Vector3 = duel.player.position
			var ahead: Vector3 = duel.player.forward()
			world.mood(p, 1.0)
			var back := p - ahead * 3.4 + ahead.cross(Vector3.UP) * 0.55
			back.y = maxf(p.y + 2.05, world.height(back.x, back.z) + 0.6)
			await _take("walk_%03d" % int(m), back, p + ahead * 4.0 + Vector3(0, 1.62, 0))
	get_tree().quit()

func _stand(m: float, _off: float) -> void:
	var s := 0.0
	for i in line.size() - 1:
		var a := Vector2(line[i][0], line[i][1])
		var b := Vector2(line[i + 1][0], line[i + 1][1])
		s += a.distance_to(b)
		if s >= m:
			var j := mini(i + 5, line.size() - 1)
			var d := Vector2(line[j][0], line[j][1]) - a
			duel.player.position = Vector3(a.x, world.height(a.x, a.y), a.y)
			duel.player.rotation.y = atan2(-d.x, -d.y)
			break
	for i in 30:
		duel.player.model._process(0.033)

func _take(label: String, from: Vector3, to: Vector3) -> void:
	cam.look_at_from_position(from, to)
	world.look(from, true)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join(label + ".png"))
	print(label, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
