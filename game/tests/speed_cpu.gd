extends Node
## What each script costs per picture, in microseconds: a real duel (he strikes, parries, dodges, casts) or the walk.
##   godot --headless res://tests/speed_cpu.tscn -- [wear=red_maple,temple_bell] [walk] [frames=900]
## Every system is run by hand, one after the other, with a clock around it. Headless leaves out what the renderer does with it.

const DT := 1.0 / 60.0
var game: Node3D
var spent := {}
var worst := {}
var frames := 900
var canvas_time := {}

func _ready() -> void:
	var wear := "red_maple"
	var walk := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("wear="):
			wear = a.trim_prefix("wear=")
		elif a.begins_with("frames="):
			frames = int(a.trim_prefix("frames="))
		elif a == "walk":
			walk = true
	seed(11)
	game = load("res://last_fall.tscn").instantiate()
	game.use_input = false
	add_child(game)
	game.set_process(false)
	for n in [game.player.model, game.rival.model, game.duel.effects, game.duel.hud, game.duel.sounds, game.guide, game.soundscape, game.duel.camera, game.duel]:
		n.set_process(false)
		n.set_physics_process(false)
	for n in ["People", "Animals"]:
		for c in game.world.get_node(n).get_children():
			c.set_process(false)
	for c in (game.duel.hud.root.get_children() if "root" in game.duel.hud else [game.duel.hud.canvas]):
		_clock_canvas(c, "hud: drawing")
	_clock_canvas(game.guide.canvas, "guide: drawing")
	await get_tree().physics_frame
	await get_tree().physics_frame
	for one in wear.split(","):
		spent.clear()
		worst.clear()
		game.player.wear(one, 0)
		if walk:
			await _walk()
		else:
			await _duel()
		_tell(one + (", walking" if walk else ", duel"))
	get_tree().quit()

func _clock_canvas(c: Control, name_: String) -> void:
	for link in c.draw.get_connections():
		var draw: Callable = link.callable
		c.draw.disconnect(draw)
		c.draw.connect(func():
			var t := Time.get_ticks_usec()
			draw.call()
			_add(name_, Time.get_ticks_usec() - t))

func _add(k: String, us: int) -> void:
	spent[k] = spent.get(k, 0) + us
	worst[k] = maxi(worst.get(k, 0), us)

func clock(k: String, what: Callable) -> void:
	var t := Time.get_ticks_usec()
	what.call()
	_add(k, Time.get_ticks_usec() - t)

func _duel() -> void:
	var d = game.duel
	var p = game.player
	game.player.model.stop_roaming()
	game.player.model.set_process(false)
	game.stage = game.Stage.DUEL
	game.eye_done = true
	d.restart()
	d.hud.visible = true
	d.hud.begins()
	d.camera.make_current()
	p.use_input = false
	var next := 0.0
	for i in frames:
		var t := i * DT
		if t > next:
			next = t + randf_range(0.25, 0.7)
			p.hp = p.max_hp
			d.rival.hp = d.rival.max_hp
			p.gauge = 300.0
			match randi() % 7:
				0, 1, 2: p.attack_buffer = 0.2
				3: p.press_guard()
				4: p.dodge_buffer = 0.2
				_: p.want(p.Skills.chosen[randi() % 3])
			p.guard_held = false
			p.move_dir = Vector2(randf_range(-1, 1), randf_range(-0.5, 1))
		clock("rules (duel.gd)", func(): d._physics_process(DT))
		clock("his body", func(): p.model._process(DT))
		clock("Ganzo's body", func(): d.rival.model._process(DT))
		_rest()
		clock("camera", func(): d.camera._process(DT))
		await get_tree().process_frame

func _walk() -> void:
	game.duel.phase = game.duel.Phase.INTRO
	game.duel.hud.visible = false
	game.stage = game.Stage.ROAD
	game.guide.road()
	game.place(Vector3(0, 0, 112), 0.0)
	game.eye.make_current()
	var way := 0
	for i in frames:
		var to: Vector2 = game.world.path[mini(way, game.world.path.size() - 1)] - Vector2(game.spot.x, game.spot.z)
		if to.length() < 1.5:
			way += 1
		game.eye.yaw = atan2(-to.x, -to.y)
		game.wish = Vector2(0, 1)
		game.hurry = i > frames / 2
		if Vector2(game.spot.x, game.spot.z).length() < 14.0:
			break
		clock("journey: he moves", func(): game._travel(DT))
		clock("his body", func(): game.pose_him(DT))
		clock("Ganzo's body", func(): game.rival.model._process(DT))
		clock("camera", func(): game.eye.follow(DT))
		_rest()
		await get_tree().process_frame

func _rest() -> void:
	clock("sounds", func(): game.duel.sounds._process(DT))
	clock("soundscape", func(): game.soundscape._process(DT))
	clock("effects", func(): game.duel.effects._process(DT))
	clock("hud: counting", func(): game.duel.hud._process(DT))
	clock("guide: counting", func(): game.guide._process(DT))
	clock("world: look", func(): game.world.look(get_viewport().get_camera_3d().global_position))
	clock("world: mood", func(): game.world.mood(game.player.position, 1.0 - exp(-DT * 0.9)))
	for n in ["People", "Animals"]:
		clock(n, func():
			for c in game.world.get_node(n).get_children():
				if c.can_process() and c.is_visible_in_tree() or n == "Animals":
					c._process(DT))

func _tell(title: String) -> void:
	var all := 0
	var rows := spent.keys()
	rows.sort_custom(func(a, b): return spent[a] > spent[b])
	print("== ", title, ", microseconds a picture (mean, worst)")
	for k in rows:
		all += spent[k]
		print("   %-22s %7.0f %7d" % [k, float(spent[k]) / frames, worst[k]])
	print("   %-22s %7.0f" % ["together", float(all) / frames])
