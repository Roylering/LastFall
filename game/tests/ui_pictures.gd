extends Node
## What the screen shows, as pictures:  godot res://tests/ui_pictures.tscn -- <folder> [duel] [tree] [road] [wear=red_maple] [size=1280x720]
const Skills = preload("res://scripts/skills.gd")
const Armory = preload("res://scripts/armory.gd")
const DT := 1.0 / 60.0
var folder := ""
var duel

func _ready() -> void:
	var which := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("size="):
			get_window().size = Vector2i(int(a.trim_prefix("size=").get_slice("x", 0)), int(a.get_slice("x", 1)))
		elif a.contains("="):
			pass
		elif folder == "":
			folder = a
		else:
			which.append(a)
	DirAccess.make_dir_recursive_absolute(folder)
	for t in ["duel", "tree", "road"]:
		if which.is_empty() or t in which:
			await call("_" + t)
	get_tree().quit()

func shot(name_: String) -> void:
	for i in 2:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(folder.path_join(name_ + ".jpg"), 0.92)

func go(seconds: float) -> void:
	for i in int(seconds / DT):
		duel.step(DT)
		for f in [duel.player, duel.rival]:
			f.model.animate(DT)
			f.model._apply_pose(DT)
		duel.hud._process(DT)

func _duel() -> void:
	duel = load("res://main.tscn").instantiate()
	add_child(duel)
	duel.set_physics_process(false)
	duel.player.use_input = false
	for n in [duel.player.model, duel.rival.model, duel.camera]:
		n.set_process(false)
	var p = duel.player
	var r = duel.rival
	for step: Array in [["1_begin", 0.0, ""], ["2_linked", 0.0, ""], ["3_skill", 0.0, ""], ["4_calm", 0.0, ""], ["5_full", 0.0, ""], ["6_poor", 0.0, ""]]:
		duel.restart()
		p.position = Vector3(0, 0, 1.6)
		r.position = Vector3(0, 0, -1.6)
		r.wait = 99.0
		r.circle_time = 99.0
		r.circle = 0.0
		p.gauge = 240.0
		r.blind = 99.0
		match step[0]:
			"1_begin":
				go(1.2)
			"2_linked":
				duel.hud.age = 9.0
				p.attack_buffer = 0.3; go(0.3); p.attack_buffer = 0.3; go(0.3); p.attack_buffer = 0.3; go(0.45)
				duel.hud.age = 9.0
			"3_skill":
				duel.hud.age = 9.0
				p.cast("first_leaf"); go(0.62); p.cast("scattering_wind"); go(0.45)
			"4_calm":
				duel.hud.age = 9.0
				p.cast("first_leaf"); go(0.6)
				r.blind = 0.0
				duel.look_calmly()
				for i in 30: duel.hud._process(DT)
			"5_full":
				p.wear("red_maple")
				duel.hud.age = 9.0
				if p.style.has("leaves"): p.leaves = 4; p._count_leaves(1)
				p.hp = 61.0; p.warm = 18.0 if p.style.has("grudge") else 0.0; p.warm_left = 5.0
				p.edge = duel.S.MOVES.moonlit_edge.edge.flying; p.edge_left = 6.0; p.edge_whole = 10.0
				p.gauge = 300.0
				p.beat = 2; p.beats = 2; p.link_left = 1.6; p.link_whole = 2.2
				go(0.1)
			"6_poor":
				duel.hud.age = 9.0
				p.gauge = 70.0; p.potions = 0
				go(0.2)
				p.cast(Skills.chosen[0]); go(0.05)
		r.blind = 0.0                    # it only kept him from answering
		duel.camera.snap()
		await shot("duel_" + step[0])
		if duel.phase == duel.Phase.CALM:
			duel.end_calm()
	duel.queue_free()
	await get_tree().process_frame

func _tree() -> void:
	var t: CanvasLayer = load("res://scripts/loadout.gd").new()
	add_child(t)
	t.setup(null)
	for one: Array in [["first_leaf", ["first_leaf", "scattering_wind", "falling_bell"]], ["full_moon", ["full_moon", "red_gust"]], ["night_bell", ["crescent", "night_bell", "long_echo"]]]:
		t.show_it(true)
		t.picked = one[1].duplicate()
		t.at = one[0]
		if one[0] == "full_moon":
			t.finish()
			t.shake = 0.0
		t.shown = 1.0
		await shot("tree_" + one[0])
		t.show_it(false)
	t.queue_free()

func _road() -> void:
	var game: Node3D = load("res://last_fall.tscn").instantiate()
	game.use_input = false
	add_child(game)
	game.set_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	game.stage = game.Stage.ROAD
	game.guide.road()
	game.hurry = true
	for one: Array in [["spent", 16.0]]:
		for i in int(one[1] / DT):
			game.wish = Vector2(0, 1)
			game.eye.yaw = 0.0 if game.spot.z > 112.0 else 0.6
			game.advance(DT)
			game.guide._process(DT)
			if game.spot.z < 104.0:
				game.spot.z = 124.0
				game.trunk.position = game.spot
				game.eye.snap(game.facing)
		await shot("road_" + one[0])
	for id: String in ["red_maple", "heron"]:
		game.player.wear(id)
		game.wardrobe.show_it(true)
		game.wardrobe.shown = 1.0
		for i in 40: game.wardrobe._look(0.3)
		await shot("wardrobe_" + id)
		game.wardrobe.show_it(false)
	game.player.wear("red_maple")
	game.place(Vector3(0, 0, game.RING - 0.2), 0.0)
	game.advance(DT)
	for i in 200:
		game.advance(DT)
	game.guide.age = 2.0
	game.guide.shown = 1.0
	await shot("facing")
	game.guide.process_mode = Node.PROCESS_MODE_ALWAYS
	process_mode = Node.PROCESS_MODE_ALWAYS
	game.pause(true)
	await shot("pause")
	game.pause(false)
