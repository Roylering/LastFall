extends Node
## Writes down every bone and every solid of both fighters through a long duel with fixed luck, in every armor, and a walk with stairs.
## Two versions of the code give two files; tests/same_pose.tscn -- compare=<a>,<b> says how far apart they are.
##   godot --headless res://tests/same_pose.tscn -- out=<file>

const DT := 1.0 / 60.0
const WEARS := [["road", 0], ["bare", 0], ["night_tide", 0], ["temple_bell", 0], ["heron", 0], ["heron", 1], ["red_maple", 0], ["moon_bear", 0], ["paper_names", 0]]
var game: Node3D
var file: FileAccess

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("compare="):
			_compare(a.trim_prefix("compare=").split(","))
			get_tree().quit()
			return
		if a.begins_with("out="):
			file = FileAccess.open(a.trim_prefix("out="), FileAccess.WRITE)
	game = load("res://last_fall.tscn").instantiate()
	game.use_input = false
	add_child(game)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for c in game.find_children("*", "CollisionObject3D", true, false):
		c.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	game.process_mode = Node.PROCESS_MODE_DISABLED      # nothing moves unless it is told to
	await get_tree().physics_frame
	await get_tree().physics_frame
	for w in WEARS:
		seed(5)
		game.player.wear(w[0], w[1])
		_duel(str(w[0], ":", w[1]))
	for w in [["road", 0], ["red_maple", 0]]:
		seed(5)
		game.player.wear(w[0], w[1])
		_walk(str(w[0], " walking"))
	get_tree().quit()

func _duel(title: String) -> void:
	var d = game.duel
	var p = game.player
	var r = game.rival
	p.model.stop_roaming()
	p.model.set_process(false)
	game.stage = game.Stage.DUEL
	d.restart()
	p.use_input = false
	r.rng.seed = 3
	var luck := RandomNumberGenerator.new()
	luck.seed = 9
	var next := 0.0
	for f in [p, r]:
		f.model.clip_name = ""
		f.model.now = f.model.library.relaxed.duplicate()
		f.model.last_pos = f.position
		f.model.pace = 0.0
		f.model.walk = 0.0
	for i in 1500:
		var t := i * DT
		if t > next:
			next = t + luck.randf_range(0.2, 0.7)
			p.hp = p.max_hp
			r.hp = r.max_hp
			p.gauge = 300.0
			match luck.randi() % 8:
				0, 1, 2: p.attack_buffer = 0.2
				3: p.press_guard()
				4: p.dodge_buffer = 0.2
				5: p.want("gourd" if p.potions > 0 else "first_leaf")
				_: p.want(p.Skills.ALL.keys()[luck.randi() % 12])
			p.guard_held = luck.randf() < 0.2
			p.move_dir = Vector2(luck.randf_range(-1, 1), luck.randf_range(-0.5, 1))
		load("res://scripts/ronin_model.gd").held_clock = t * 1000.0
		d.step(DT)
		for f in [p, r]:
			f.model._process(DT)
			_note(title, f.model)

func _walk(title: String) -> void:
	game.duel.phase = game.duel.Phase.INTRO
	game.stage = game.Stage.ROAD
	game.place(Vector3(0, 0, 112), 0.0)
	var way := 0
	for i in 3000:
		var to: Vector2 = game.world.path[mini(way, game.world.path.size() - 1)] - Vector2(game.spot.x, game.spot.z)
		if to.length() < 1.5:
			way += 1
		game.eye.yaw = atan2(-to.x, -to.y)
		game.wish = Vector2(0, 1)
		game.hurry = (i / 300) % 2 == 1
		if Vector2(game.spot.x, game.spot.z).length() < 14.0:
			break
		load("res://scripts/ronin_model.gd").held_clock = i * DT * 1000.0
		game._travel(DT)
		game.pose_him(DT)
		_note(title, game.player.model)

func _note(title: String, m: Node3D) -> void:
	var o := PackedFloat32Array()
	for i in m.body.pos.size():
		var p: Vector3 = m.body.pos[i]
		var b: Basis = m.body.rot[i]
		o.append_array([p.x, p.y, p.z, b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z])
	for b in m.body.boxes:
		o.append_array([b[0].x, b[0].y, b[0].z, b[1].x, b[1].y, b[1].z, b[2], b[3], 0.0])
	o.append_array([m.body.sword_at.x, m.body.sword_at.y, m.body.sword_at.z, 0, 0, 0, 0, 0, 0])
	file.store_var([title + (" him" if m == game.player.model else " Ganzo"), m.body.pos.size(), o])

func _compare(files: Array) -> void:
	var a := FileAccess.open(files[0], FileAccess.READ)
	var b := FileAccess.open(files[1], FileAccess.READ)
	var far := {}
	var frames := {}
	var over := {}
	while a.get_position() < a.get_length() and b.get_position() < b.get_length():
		var x: Array = a.get_var()
		var y: Array = b.get_var()
		var most := 0.0
		if x[0] != y[0] or x[2].size() != y[2].size():
			print("different shape at ", x[0], " / ", y[0], " ", x[2].size(), " ", y[2].size())
			break
		for i in range(0, x[2].size(), 9):
			most = maxf(most, Vector3(x[2][i], x[2][i + 1], x[2][i + 2]).distance_to(Vector3(y[2][i], y[2][i + 1], y[2][i + 2])))
			for j in range(i + 3, i + 9):
				most = maxf(most, absf(x[2][j] - y[2][j]) * 0.25)          # a turn, felt a quarter of a metre away
		far[x[0]] = maxf(far.get(x[0], 0.0), most)
		frames[x[0]] = frames.get(x[0], 0) + 1
		if most > 0.001:
			over[x[0]] = over.get(x[0], 0) + 1
	for k in far:
		print("%-26s %5d poses   farthest apart %8.4f mm   over 1 mm: %d" % [k, frames[k], far[k] * 1000.0, over.get(k, 0)])
	print("same length: ", a.get_length() == b.get_length())
