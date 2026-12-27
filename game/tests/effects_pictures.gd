extends Node
## Every skill effect once, in the ruined yard, through the camera of the duel:  godot res://tests/effects_pictures.tscn -- <folder> [only=crescent,full_moon] [size=640x400]
const S = preload("res://scripts/settings.gd")
const DT := 1.0 / 60.0
var duel
var folder := ""

func _ready() -> void:
	var only := []
	var size := Vector2i(640, 400)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = Array(a.trim_prefix("only=").split(","))
		elif a.begins_with("size="):
			size = Vector2i(int(a.trim_prefix("size=").get_slice("x", 0)), int(a.get_slice("x", 1)))
		elif not a.contains("="):
			folder = a
	DirAccess.make_dir_recursive_absolute(folder)
	get_window().size = size
	var game: Node3D = load("res://last_fall.tscn").instantiate()
	game.use_input = false
	add_child(game)
	game.set_process(false)
	game.guide.visible = false
	game.place(Vector3(0, 0, 4), 0.0)
	for k in 400:
		game.world.mood(game.spot, 0.05)
	duel = game.duel
	game.stage = game.Stage.DUEL
	duel.set_physics_process(false)
	duel.effects.set_process(false)
	duel.player.use_input = false
	duel.hud.visible = true
	duel.camera.make_current()
	for n in [duel.player.model, duel.rival.model, duel.camera]:
		n.set_process(false)
	# name, skill, metres between them, seconds after the start of the skill, armor
	for one: Array in [["first_leaf", 5.5, 0.62], ["scattering_wind", 2.4, 0.42], ["red_gust", 6.0, 0.86], ["last_fall", 4.2, 0.75], ["leaf_storm", 4.2, 1.95],
			["moon_water", 3.2, 0.55], ["crescent", 7.0, 0.60], ["moonlit_edge", 5.0, 0.45], ["sliver", 6.0, 0.36], ["full_moon", 8.0, 0.95], ["moonlight", 8.0, 1.42],
			["first_toll", 2.6, 0.30], ["falling_bell", 2.6, 0.66], ["long_echo", 6.5, 1.0], ["night_bell", 5.0, 1.12], ["bell_great", 6.0, 0.98], ["leaf_fall", 3.0, 0.28], ["full_red", 3.6, 0.5], ["blind", 3.4, 0.3], ["bell_guard", 2.6, 0.12]]:
		if not only.is_empty() and not one[0] in only:
			continue
		await _one(one[0], one[1], one[2])
	get_tree().quit()

func _go(seconds: float) -> void:
	for i in int(seconds / DT):
		duel.step(DT)
		duel.effects.advance(DT)
		for f in [duel.player, duel.rival]:
			f.model.animate(DT)
			f.model._apply_pose(DT)

func _one(name_: String, apart: float, seconds: float) -> void:
	RenderingServer.render_loop_enabled = false
	duel.restart()
	var p = duel.player
	var r = duel.rival
	p.wear("red_maple" if name_ in ["full_red", "leaf_fall"] else "temple_bell" if name_ == "bell_guard" else "heron" if name_ == "blind" else "road")
	p.position = Vector3(0, 0, apart * 0.5)
	r.position = Vector3(0, 0, -apart * 0.5)
	for f in [p, r]:
		f.model.last_pos = f.position
	r.wait = 99.0
	r.circle_time = 99.0
	r.circle = 0.0
	r.blind = 99.0
	p.gauge = 300.0
	duel.hud.age = 9.0
	_go(0.3)
	duel.camera.snap()
	match name_:
		"leaf_storm": p.cast("last_fall")
		"moonlight": p.cast("full_moon")
		"sliver":
			p.edge = S.MOVES.moonlit_edge.edge.flying; p.edge_left = 6.0; p.edge_whole = 10.0
			p.attack_buffer = 0.3
		"bell_great": p.start_move("night_bell_three")
		"leaf_fall": duel.launch(p, {"kind": "leaf_fall", "shape": "storm", "speed": 0.0, "range": 9.0, "width": 3.6, "height": [0.0, 3.0], "hits": 5, "every": 0.12, "damage": 1.0, "stagger": 1.0, "gauge": 0.0, "stun": 0.2}, p._blow("leaf_fall"))
		"full_red": p.leaves = 4; p._count_leaves(1); duel.effects.style(p, {"what": "full_red"})
		"blind": r.blind = 1.2
		"bell_guard": duel.effects.style(p, {"what": "ring"})
		_: p.cast(name_)
	_go(seconds)
	duel.camera.snap()
	duel.effects.advance(0.0)
	duel.hud._process(DT)
	RenderingServer.render_loop_enabled = true
	duel.get_parent().world.look(duel.camera.global_position, true)
	for i in 2:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(folder.path_join(name_ + ".jpg"), 0.92)
