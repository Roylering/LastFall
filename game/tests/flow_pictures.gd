extends "res://tests/flow_test.gd"
## Films how he moves. Needs a screen:  godot res://tests/flow_pictures.tscn -- <folder> <film> [<film> ...] [every=3] [view=side|own|above|front|back|quarter|hand|handfront|handback|handtop] [size=360x480]
## Films: house runhouse walk run start stop run_start run_stop walk_run run_walk turn_a turn_d turn_s run_a run_d run_s taps hold_a tap_a tap_s tap_d spin up1 down1 up2 down2 runup1 ... half1 cycle runcycle
## Beside every picture it notes where hips, head, feet and their directions are, so the curves can be drawn over the strip.

var folder := ""
var every := 3
var view := "side"
var cam: Camera3D
var notes := []
var count := 0
var film := ""
var filming := false
var fixed_yaw := 0.0

func _ready() -> void:
	game = load("res://last_fall.tscn").instantiate()
	game.use_input = false
	add_child(game)
	game.set_process(false)
	for f in [game.player, game.rival]:
		f.model.set_process(false)
	m = game.player.model
	cam = Camera3D.new()
	cam.fov = 30.0
	cam.near = 0.06
	cam.far = 500.0
	add_child(cam)
	game.guide.visible = false
	var films := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("every="):
			every = int(a.trim_prefix("every="))
		elif a.begins_with("view="):
			view = a.trim_prefix("view=")
		elif a.begins_with("size="):
			var s := a.trim_prefix("size=").split("x")
			get_window().size = Vector2i(int(s[0]), int(s[1]))
		elif a.contains("="):
			pass                          # wear=
		elif folder == "":
			folder = a
		else:
			films.append(a)
	DirAccess.make_dir_recursive_absolute(folder)
	await get_tree().physics_frame
	await get_tree().physics_frame
	game.stage = game.Stage.ROAD
	for f: String in films:
		film = f + "_" + view
		notes = []
		count = 0
		await _shoot_film(f)
		FileAccess.open(folder.path_join(film + ".json"), FileAccess.WRITE).store_string(JSON.stringify(notes))
	get_tree().quit()

## Goes on for so many seconds; takes a picture every few frames
func go(wish: Vector2, seconds: float, fixed := true) -> void:
	for i in int(round(seconds / EVEN)):
		game.wish = wish
		if fixed:
			game.eye.yaw = fixed_yaw
			game.eye.untouched = 0.0
		step()
		if filming:
			if count % every == 0:
				await picture()
			count += 1

func picture() -> void:
	var o: Dictionary = log_[-1]
	var at := Vector3(o.spot.x, o.spot.y + (0.84 if not view.begins_with("close") else 1.02), o.spot.z)
	if view.begins_with("hand"):
		pass
	elif view == "own":
		cam.global_transform = game.eye.global_transform
		cam.fov = game.eye.fov
	else:
		var turn_ := Basis(Vector3.UP, fixed_yaw)
		var away: Vector3 = {"side": Vector3(4.3, 0.15, 0), "left": Vector3(-4.3, 0.15, 0), "front": Vector3(0.4, 0.2, -4.3), "back": Vector3(0.0, 0.2, 4.3), "above": Vector3(0, 4.6, 0.02), "quarter": Vector3(2.6, 0.9, 3.4), "quarterleft": Vector3(-2.6, 0.9, 3.4), "frontleft": Vector3(-2.0, 0.5, -3.7), "far": Vector3(1.0, 1.6, 7.0), "close": Vector3(3.0, 0.25, -0.2), "closefront": Vector3(0.7, 0.25, -3.0), "closeback": Vector3(0.5, 0.3, 3.0), "closeleft": Vector3(-3.0, 0.25, -0.4), "closefrontleft": Vector3(-1.9, 0.35, -2.2)}[view]
		cam.look_at_from_position(at + turn_ * away, at, Vector3.UP if view != "above" else turn_ * Vector3.FORWARD)
	if view.begins_with("hand"):          # his left hand on the scabbard: from the left, the front, the back, above
		at = m.root.global_transform * (m.body.pos[m.body.id.handL] + m.body.rot[m.body.id.handL] * m.body.hand_c.L)
		var away: Vector3 = {"hand": Vector3(-0.8, 0.1, -0.35), "handfront": Vector3(-0.35, 0.1, -0.85), "handback": Vector3(-0.5, 0.15, 0.75), "handtop": Vector3(-0.35, 0.8, -0.15)}[view]
		cam.look_at_from_position(at + Basis(Vector3.UP, fixed_yaw) * away, at)
	cam.near = 2.9 if view in ["side", "left"] else 0.06      # looks past lanterns that stand in the way
	cam.make_current()
	game.world.look(cam.global_position)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var k := Vector2(img.get_size()) / get_viewport().get_visible_rect().size      # the picture may be smaller than the game thinks
	img.save_jpg(folder.path_join("%s_%03d.jpg" % [film, count / every]), 0.92)
	var n := {"t": o.t, "speed": o.speed}
	for q in ["hip", "head"]:
		var c := cam.unproject_position(o[q]) * k
		n[q] = [c.x, c.y]
	for q: Array in [["pelvis_to", o.hip, o.pelvis], ["left_to", o.L.ankle, o.L.yaw], ["right_to", o.R.ankle, o.R.yaw]]:
		var a := cam.unproject_position(q[1]) * k
		var b := cam.unproject_position((q[1] as Vector3) + Vector3(sin(q[2]), 0, cos(q[2])) * 0.35) * k
		n[q[0]] = [a.x, a.y, b.x, b.y]
	notes.append(n)

func _shoot_film(f: String) -> void:
	fixed_yaw = 0.0
	filming = false
	var w := Vector2(0, 1)
	var still := Vector2.ZERO
	var fast := f.begins_with("run")
	begin(HERE, 0.0)
	game.hurry = fast
	match f:
		"looks":                              # one step of his walk, in every armor named with looks=road,heron:1
			await go(w, 1.75)
			for a in OS.get_cmdline_user_args():
				if a.begins_with("looks="):
					for one in a.trim_prefix("looks=").split(","):
						game.player.wear(one.get_slice(":", 0), int(one.get_slice(":", 1)) if one.contains(":") else 0)
						step()
						for v in ["back", "quarter", "quarterleft", "far", "frontleft"]:
							view = v
							film = "looks_%s_%s" % [one.replace(":", ""), v]
							count = 0
							await picture()
		"walk", "run":
			await go(w, 1.6)
			filming = true
			await go(w, 1.9 if not fast else 1.45)
		"hands":                              # his left hand close by, in every armor of looks=: walking, then running, from three sides
			for a in OS.get_cmdline_user_args():
				if a.begins_with("looks="):
					for one in a.trim_prefix("looks=").split(","):
						game.player.wear(one.get_slice(":", 0), int(one.get_slice(":", 1)) if one.contains(":") else 0)
						for quick in [false, true]:
							game.hurry = quick
							await go(w, 1.1 if not quick else 0.9)
							for v in ["hand", "handfront", "handback"]:
								view = v
								film = "hands_%s_%d_%s" % [one.replace(":", ""), int(quick), v]
								count = 0
								await picture()
						begin(HERE, 0.0)
		"start", "run_start":
			await go(still, 0.3)
			filming = true
			await go(w, 1.3)
		"stop", "run_stop":
			await go(w, 1.6)
			filming = true
			await go(w, 0.15)
			await go(still, 1.1)
		"walk_run", "run_walk":
			game.hurry = f == "run_walk"
			await go(w, 1.6)
			filming = true
			await go(w, 0.15)
			game.hurry = f == "walk_run"
			await go(w, 1.2)
		"turn_a", "turn_d", "turn_s", "run_a", "run_d", "run_s":
			await go(w, 1.3)
			filming = true
			await go(w, 0.1)
			await go({"a": Vector2(-1, 0), "d": Vector2(1, 0), "s": Vector2(0, -1)}[f.right(1)], 1.0)
		"tap_a", "tap_d", "tap_s":
			await go(still, 0.3)
			filming = true
			await go({"a": Vector2(-1, 0), "d": Vector2(1, 0), "s": Vector2(0, -1)}[f.right(1)], 0.12)
			await go(still, 0.9)
		"taps":
			filming = true
			for i in 8:
				await go(Vector2(-1, 0) if i % 2 == 0 else Vector2(1, 0), 0.16)
		"spin":
			filming = true
			for i in 8:
				await go([Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0), Vector2(0, 1)][i % 4], 0.24)
		"hold_a", "hold_d":
			filming = true
			await go(Vector2(-1 if f == "hold_a" else 1, 0), 3.0, false)
		"house", "runhouse":                 # straight into a wall
			begin(Vector3(-2, 0, 112.5), PI * 0.5)
			game.hurry = f == "runhouse"
			await go(Vector2(-1, 0), 0.55 if game.hurry else 1.9)
			fixed_yaw = PI * 0.5
			filming = true
			for i in 78:
				fixed_yaw = 0.0
				game.eye.yaw = 0.0
				game.eye.untouched = 0.0
				game.wish = Vector2(-1, 0)
				step()
				fixed_yaw = PI * 0.5
				if count % every == 0:
					await picture()
				count += 1
		"cycle", "runcycle":
			game.hurry = fast
			await go(w, 1.6)
			filming = true
			await go(w, 0.98 if not fast else 0.72)
		_:
			await _stairs_film(f)

## up1 down1 up2 down2, with "run" in front of them for running, "half" for stopping halfway
func _stairs_film(f: String) -> void:
	var tops: Array = _flights()[int(f.right(1)) - 1].duplicate()
	if "down" in f:
		tops.reverse()
	for p in tops.size():
		tops[p].y = 0.0
	var first: Vector3 = (tops[0] - tops[1]).normalized()
	var last: Vector3 = (tops[-1] - tops[-2]).normalized()
	tops.push_front(tops[0] + first * 1.2)
	tops.append(tops[-1] + last * 1.2)
	begin(tops[0] + first * 1.5, atan2(first.x, first.z))
	game.hurry = f.begins_with("run")
	var next := 0
	filming = true
	while next < tops.size() and count < 1500:
		var to: Vector3 = tops[next]
		fixed_yaw = atan2(-(to.x - game.spot.x), -(to.z - game.spot.z))
		game.eye.yaw = lerp_angle(game.eye.yaw, fixed_yaw, 0.1)
		fixed_yaw = game.eye.yaw
		if f.begins_with("half") and next == tops.size() / 2 and not has_meta("stood"):   # stands still for a moment
			set_meta("stood", true)
			await go(Vector2.ZERO, 0.8)
		await go(Vector2(0, 1), EVEN)
		if Vector2(to.x - game.spot.x, to.z - game.spot.z).length() < 0.4:
			next += 1
