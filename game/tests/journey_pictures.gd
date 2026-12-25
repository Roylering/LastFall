extends Node3D
## Film strips of the journey, stepped frame by frame.  -- <folder> <strip> [...]
const DT := 1.0 / 60.0
var game: Node3D
var cam: Camera3D
var folder := ""
var line: Array = JSON.parse_string(FileAccess.get_file_as_string("res://world/path.json"))

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	game = load("res://last_fall.tscn").instantiate()
	game.use_input = false
	add_child(game)
	game.set_process(false)
	game.guide.visible = false
	for f in [game.player, game.rival]:
		f.model.set_process(false)
	for g in ["People", "Animals"]:
		for n in game.world.get_node(g).get_children():
			n.set_process(false)
	game.stage = game.Stage.ROAD
	cam = Camera3D.new()
	cam.fov = 34.0
	add_child(cam)
	await get_tree().physics_frame
	await get_tree().physics_frame
	for a in args.slice(1):
		game.to_village()
		game.stage = game.Stage.ROAD
		game.guide.road()
		await call("strip_" + a)
	get_tree().quit()

func step(n := 1) -> void:
	for i in n:
		game.advance(DT)
		if not game.player.model.roaming:
			game.player.model.set_process(false)
			game.player.model._process(DT)
		game.rival.model._process(DT)

func shoot(label: String, view: Camera3D = null) -> void:
	(view if view else cam).make_current()
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join(label + ".png"))

## from: where the camera is, seen from him: x = to his left, y = up, z = ahead
func beside(from: Vector3) -> void:
	var b := Basis(Vector3.UP, game.facing + PI)
	var p := Vector3(game.spot.x, game.player.model.ride, game.spot.z)
	var mid := p + Vector3(0, 0.85, 0)
	cam.look_at_from_position(p + b * from, mid)

func at(m: float) -> Array:                # a spot on the path and the way it goes there
	var s := 0.0
	for i in line.size() - 1:
		var a := Vector2(line[i][0], line[i][1])
		var b := Vector2(line[i + 1][0], line[i + 1][1])
		s += a.distance_to(b)
		if s >= m:
			var j := mini(i + 5, line.size() - 1)
			var d := Vector2(line[j][0], line[j][1]) - a
			return [Vector3(a.x, 0, a.y), atan2(-d.x, -d.y)]
	return [Vector3(line[-1][0], 0, line[-1][1]), 0.0]

func along(name_: String, m: float, back: bool, fast: bool, from: Vector3, frames: int, every: int, warm := 90) -> void:
	var p := at(m)
	game.place(p[0], p[1] + (PI if back else 0.0))
	game.wish = Vector2(0, 1)
	game.hurry = fast
	for i in warm:
		game.eye.yaw = game.facing
		_steer(back)
		step()
	for i in frames:
		beside(from)
		await shoot("%s_%02d" % [name_, i])
		for k in every:
			_steer(back)
			step()
	game.wish = Vector2.ZERO

func _steer(back: bool) -> void:           # keeps him on the path
	var best := 0
	var here := Vector2(game.spot.x, game.spot.z)
	for i in line.size():
		if here.distance_to(Vector2(line[i][0], line[i][1])) < here.distance_to(Vector2(line[best][0], line[best][1])):
			best = i
	var j := clampi(best + (-3 if back else 3), 0, line.size() - 1)
	var d := Vector2(line[j][0], line[j][1]) - here
	game.eye.yaw = atan2(-d.x, -d.y)

func strip_walk() -> void:
	await along("walk", 6.0, false, false, Vector3(-4.2, 1.1, 0.6), 12, 4)
func strip_walkback() -> void:
	await along("walkback", 6.0, false, false, Vector3(-0.5, 1.3, -4.4), 8, 6)
func strip_run() -> void:
	await along("run", 6.0, false, true, Vector3(-4.6, 1.1, 0.6), 12, 3)
func strip_runfront() -> void:
	await along("runfront", 6.0, false, true, Vector3(1.6, 1.3, 4.6), 8, 5)
func strip_stairs_up() -> void:
	await along("stairsup", 28.0, false, false, Vector3(1.1, 1.9, -3.4), 6, 14, 60)
	await along("stairsupf", 28.0, false, false, Vector3(-1.0, 1.7, 3.6), 6, 14, 60)
func strip_stairs_down() -> void:
	await along("stairsdown", 151.0, false, false, Vector3(0.9, 1.5, 3.6), 6, 14, 60)
	await along("stairsdownb", 151.0, false, false, Vector3(0.2, 2.0, -3.4), 6, 14, 60)
func strip_stairs_run() -> void:
	await along("stairsrun", 146.0, false, true, Vector3(0.9, 1.5, 3.6), 6, 11, 60)

## standing, setting off, running, stopping, turning round
func strip_change() -> void:
	game.place(Vector3(0, 0, 122), 0.0)
	game.wish = Vector2.ZERO
	step(30)
	var n := 0
	for part in [[Vector2.ZERO, false, 1], [Vector2(0, 1), false, 5], [Vector2(0, 1), true, 5], [Vector2.ZERO, false, 5], [Vector2(0, -1), false, 6], [Vector2(1, 0), false, 4], [Vector2.ZERO, false, 4]]:
		game.wish = part[0]
		game.hurry = part[1]
		for i in part[2]:
			game.eye.untouched = 0.0
			step(9)
			var mid: Vector3 = game.spot + Vector3(0, 0.85, 0)
			cam.look_at_from_position(mid + Vector3(4.4, 0.5, 0.8), mid)
			await shoot("change_%02d" % n)
			n += 1

func eye_view(name_: String, guide := false) -> void:
	game.guide.visible = guide
	await shoot(name_, game.eye)
	game.guide.visible = false

## what the player sees, once every second and a half, at a run
func strip_road() -> void:
	game.place(game.START, 0.0)
	game.wish = Vector2(0, 1)
	game.hurry = true
	for i in 24:
		await eye_view("road_%02d" % i)
		for k in 90:
			_steer(false)
			step()
	game.wish = Vector2.ZERO

## trees changing from light to full while he runs past: every tenth of a second
func strip_trees() -> void:
	var p := at(66.0)
	game.place(p[0], p[1])
	game.wish = Vector2(0, 1)
	game.hurry = true
	for k in 60:
		_steer(false)
		step()
	for i in 16:
		await eye_view("trees_%02d" % i)
		for k in 6:
			_steer(false)
			step()
	game.wish = Vector2.ZERO

func strip_narrow() -> void:
	var n := 0
	for s in [[Vector3(-6.4, 0, 113.5), -PI / 2], [Vector3(-6.4, 0, 113.5), PI / 2], [Vector3(6.6, 0, 122.0), PI / 2], [Vector3(7.0, 0, 126.6), PI], [Vector3(10.2, 0, 107.4), 0.6], [Vector3(-8.0, 0, 106.6), 2.4]]:
		game.place(s[0], s[1])
		step(2)
		await eye_view("narrow_%02d" % n)
		n += 1
	for m in [46.0, 100.0, 146.0, 156.0, 161.0]:
		var p := at(m)
		game.place(p[0], p[1] + (2.4 if m in [146.0, 161.0] else 0.0))
		step(2)
		await eye_view("narrow_%02d" % n)
		n += 1

func strip_screens() -> void:
	game.to_village()
	game.guide._process(1.0)
	await eye_view("screen_title", true)
	game.stage = game.Stage.ROAD
	game.guide.road()
	game.guide._process(1.0)
	await eye_view("screen_road", true)
	game.guide.counter = true
	game.walked = 99.0
	game.guide.shown = 0.0
	for i in 40:
		game.guide._process(0.02)
	await eye_view("screen_counter", true)
	game.guide.counter = false
	get_tree().paused = true
	game.guide.menu(true)
	await eye_view("screen_menu", true)
	game.guide.menu(false)
	get_tree().paused = false

## the duel takes over: every fifth of a second, from three sides
func strip_duel() -> void:
	for a in [12, 100, 250]:
		game.to_village()
		game.stage = game.Stage.ROAD
		game.guide.road()
		game.walked = 99.0
		var from := Vector3(0, 0, 14.2).rotated(Vector3.UP, deg_to_rad(a))
		game.place(from, atan2(from.x, from.z))
		for k in 400:                         # the mist has settled
			game.world.mood(from, 0.05)
		game.wish = Vector2(0, 1)
		var n := 0
		for i in 192:
			if game.stage == game.Stage.FACING and i > 120:
				game.strike_up()
			if game.stage == game.Stage.DUEL:
				game.player.use_input = false
				game.duel.step(DT)
			game.duel.camera._process(DT)
			step()
			if i >= 48 and i % 12 == 0:
				game.guide._process(0.2)
				var view: Camera3D = game.eye if not (game.stage >= game.Stage.FACING and game.eye_done) else game.duel.camera
				game.guide.visible = true
				await shoot("duel%d_%02d" % [a, n], view)
				n += 1
		game.guide.visible = false

## the first twenty seconds of the duel, one picture a second, against a player who just stands there
func strip_fight() -> void:
	game.place(Vector3(2.4, 0, 12.4), atan2(2.4, 12.4))
	for k in 400:
		game.world.mood(game.spot, 0.05)
	game.wish = Vector2(0, 1)
	game.guide.visible = true
	for i in 1200:
		if game.stage == game.Stage.FACING and i > 240:
			game.strike_up()
		if game.stage == game.Stage.DUEL:
			game.player.use_input = false
			game.duel.step(DT)
		game.duel.camera._process(DT)
		step()
		game.guide._process(DT)
		if i % 60 == 0:
			await shoot("fight_%02d" % (i / 60), game.eye if not (game.stage >= game.Stage.FACING and game.eye_done) else game.duel.camera)
	game.guide.visible = false

## close on his feet, on both stairs, up and down
func strip_feet() -> void:
	for r in [["feet_gate_up", 28.0, false], ["feet_gate_down", 37.5, true], ["feet_yard_down", 157.0, false], ["feet_yard_up", 166.0, true]]:
		var p := at(r[1])
		game.place(p[0], p[1] + (PI if r[2] else 0.0))
		game.wish = Vector2(0, 1)
		for i in 40:
			_steer(r[2])
			step()
		for i in 8:
			var b := Basis(Vector3.UP, game.facing + PI)
			var mid := Vector3(game.spot.x, game.player.model.ride + 0.12, game.spot.z)
			cam.look_at_from_position(mid + b * Vector3(-0.75, 1.05, 1.35), mid)
			await shoot("%s_%02d" % [r[0], i])
			for k in 11:
				_steer(r[2])
				step()
	game.wish = Vector2.ZERO

## at every corner of every house, the camera turned toward it and away from it
func strip_round() -> void:
	var n := 0
	for h in game.world.get_node("Village").get_children():
		if not (str(h.name).begins_with("Farm") or str(h.name).begins_with("Town")):
			continue
		for c in [Vector3(5.4, 0, 4.4), Vector3(-5.4, 0, 4.4)]:
			var s: Vector3 = h.transform * c
			for turn in [0.0, PI]:
				var d: Vector3 = h.position - s
				game.place(s, atan2(-d.x, -d.z) + turn)
				step(3)
				await eye_view("round_%02d" % n)
				n += 1

func strip_leaves() -> void:
	var tree: Node3D = null
	for t in game.world.get_node("Village").get_children():
		if str(t.name).begins_with("Maple"):
			tree = t
			break
	for i in 4:
		var s := tree.position + Vector3(1.6, 0, 0).rotated(Vector3.UP, i * PI / 2 + 0.3)
		game.place(s, i * PI / 2 + 2.0)
		step(3)
		print(i, " ", game.spot, " eye ", game.eye.global_position, " arm ", game.eye.arm, " bowed ", game.eye.bowed, " lifted ", game.eye.lifted)
		await eye_view("leaves_%02d" % i)

## the same five views, to compare two versions of Godot
func strip_compare() -> void:
	game.to_village()
	game.guide._process(1.0)
	await eye_view("compare_1", true)
	game.stage = game.Stage.ROAD
	for v in [["compare_2", 74.0], ["compare_3", 161.0]]:
		var p := at(v[1])
		game.place(p[0], p[1])
		game.world.mood(game.spot, 1.0)
		await eye_view(v[0])
	game.place(Vector3(0, 0, 11.4), 0.0)
	game.world.mood(game.spot, 1.0)
	game.wish = Vector2(0, 1)
	step(40)
	game.strike_up()
	game.player.use_input = false
	for i in 200:
		game.duel.step(DT)
		game.duel.camera._process(DT)
		step()
	await shoot("compare_4", game.duel.camera)
	var head: Vector3 = game.player.model.root.global_transform * game.player.model.body.pos[game.player.model.body.id.head]
	cam.look_at_from_position(head + game.player.forward() * 0.75 + Vector3(0, 0.06, 0), head + Vector3(0, 0.03, 0))
	await shoot("compare_5")

## what the player does: W, then suddenly A, S, D, and circles. Camera stays put, as when only keys are pressed
func strip_keys() -> void:
	var plan := {"d": [Vector2(0, 1), Vector2(1, 0)], "a": [Vector2(0, 1), Vector2(-1, 0)], "s": [Vector2(0, 1), Vector2(0, -1)]}
	for fast in [false, true]:
		for k in plan:
			game.place(Vector3(0, 0, 118), 0.0)
			game.wish = plan[k][0]
			game.hurry = fast
			for i in 70:
				game.eye.yaw = 0.0
				game.eye.untouched = 0.0
				step()
			game.wish = plan[k][1]
			for i in 10:
				var p := Vector3(game.spot.x, game.player.model.ride + 0.85, game.spot.z)
				cam.look_at_from_position(p + Vector3(2.2, 0.9, 3.4), p)
				await shoot("key%s%s_%02d" % ["run" if fast else "walk", k, i])
				for q in 4:
					game.eye.yaw = 0.0
					game.eye.untouched = 0.0
					step()
	game.wish = Vector2.ZERO

## the right arm through one whole cycle, from his right side and from the front, no other thing in the way
func strip_arm() -> void:
	var m: Node3D = game.player.model
	for fast in [false, true]:
		game.place(Vector3(0, 0, 118), 0.0)
		game.wish = Vector2(0, 1)
		game.hurry = fast
		for i in 90:
			game.eye.yaw = 0.0
			step()
		var from: float = m.gait
		for i in 8:
			while m.gait < from + i / 8.0:
				game.eye.yaw = 0.0
				step()
			for a in ["side", "front"]:
				var p := Vector3(game.spot.x, m.ride + 0.95, game.spot.z)
				cam.look_at_from_position(p + (Vector3(2.7, 0.1, -0.35) if a == "side" else Vector3(0.9, 0.1, -2.6)), p)
				await shoot("arm%s%s_%02d" % ["run" if fast else "walk", a, i])
	game.wish = Vector2.ZERO
