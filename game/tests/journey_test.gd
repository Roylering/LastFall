extends Node3D
## Checks the journey without anyone at the keyboard:  godot --headless res://tests/journey_test.tscn [-- feet body walls camera duel pushes]
const DT := 1.0 / 60.0
var game: Node3D
var m: Node3D
var failed := 0
var reach := {}                        # every square he can get to
var line: Array = JSON.parse_string(FileAccess.get_file_as_string("res://world/path.json"))

func _ready() -> void:
	game = load("res://last_fall.tscn").instantiate()
	game.use_input = false
	add_child(game)
	game.set_process(false)
	for f in [game.player, game.rival]:
		f.model.set_process(false)
	for g in ["People", "Animals"]:
		for n in game.world.get_node(g).get_children():
			n.set_process(false)
	m = game.player.model
	await get_tree().physics_frame
	await get_tree().physics_frame
	var which := OS.get_cmdline_user_args()
	for t in ["feet", "body", "camera", "seen", "flicker", "walls", "pushes", "duel"]:
		if which.is_empty() or t in which:
			game.stage = game.Stage.ROAD
			await call("test_" + t)
	print("JOURNEY: ", "all fine" if failed == 0 else "%d problems" % failed)
	get_tree().quit(0 if failed == 0 else 1)

func say(ok: bool, what: String) -> void:
	print("  OK   " if ok else "  BUG  ", what)
	if not ok:
		failed += 1

func step() -> void:
	game.advance(DT)                  # on the road this poses him too
	if not m.roaming:
		m.set_process(false)
		m._process(DT)

func _nearest(p: Vector3) -> int:
	var best := 0
	var d := 1e9
	for i in line.size():
		var e: float = Vector2(p.x - line[i][0], p.z - line[i][1]).length_squared()
		if e < d:
			d = e
			best = i
	return best

func _steer(back := false) -> void:
	var j := clampi(_nearest(game.spot) + (-3 if back else 3), 0, line.size() - 1)
	var to := Vector2(line[j][0], line[j][1])
	if j == line.size() - 1:
		to = Vector2.ZERO
	game.eye.yaw = atan2(-(to.x - game.spot.x), -(to.y - game.spot.z))

## the whole road: [name, start, face, running, back]
func _roads() -> Array:
	return [["walking there", 0, 0.0, false, false], ["running there", 0, 0.0, true, false], ["walking back", line.size() - 30, PI, false, true], ["running back", line.size() - 30, PI, true, true]]

func _on_road(r: Array, each: Callable) -> float:
	var s: Array = line[r[1]]
	game.place(Vector3(s[0], 0, s[1]), r[2])
	game.wish = Vector2(0, 1)
	game.hurry = r[3]
	var time := 0.0
	var still := 0.0
	var last_spot: Vector3 = game.spot
	while time < 140.0:
		still = still + DT if game.spot.distance_to(last_spot) < 0.005 else 0.0
		last_spot = game.spot
		if still > 2.0:
			var n := _nearest(game.spot)
			var hit: KinematicCollision3D = game.trunk.move_and_collide(Vector3(0, 0, -1).rotated(Vector3.UP, game.eye.yaw) * 0.3, true, 0.004, true)
			say(false, "%s: stuck at %s, %.1f m beside the path, against %s" % [r[0], game.spot, Vector2(game.spot.x - line[n][0], game.spot.z - line[n][1]).length(), "nothing" if hit == null else "%s at %s" % [hit.get_collider_shape().shape.get_class(), hit.get_collider_shape().position]])
			break
		_steer(r[4])
		step()
		each.call(time)
		time += DT
		if (not r[4] and Vector2(game.spot.x, game.spot.z).length() < 12.0) or (r[4] and _nearest(game.spot) < 3):
			break
	game.wish = Vector2.ZERO
	if time >= 139.0:
		say(false, "stuck on the road at %s, metre %d" % [game.spot, _nearest(game.spot) / 5])
	return time

func _foot(k: String) -> Array:            # the ball, the heel and the toes, in the world
	var t: Transform3D = m.root.global_transform
	var i: int = m.body.id["foot" + k]
	var out := []
	for q in [Vector3(0, -0.075, 0.095), Vector3(0, -0.075, -0.05), Vector3(0, -0.075, 0.14)]:
		out.append(t * (m.body.pos[i] + m.body.rot[i] * q))
	return out

func test_feet() -> void:
	print("FEET: do planted feet stay put, and do they stand on the ground?")
	# First: is the map of heights the same as the stones themselves? Rays onto the real shapes of the steps.
	var stones := StaticBody3D.new()
	stones.collision_layer = 8
	game.world.add_child(stones)
	for piece in game.world.get_node("Path").get_children():
		if str(piece.name).begins_with("Stair"):
			var c := CollisionShape3D.new()
			c.shape = load("res://world/kit/stair.res").create_trimesh_shape()
			c.shape.backface_collision = true
			c.transform = piece.transform
			stones.add_child(c)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var off := []
	for piece in game.world.get_node("Path").get_children():
		if str(piece.name).begins_with("Stair"):
			for i in 60:
				var p: Vector3 = piece.transform * Vector3(-1.2 + 2.4 * (i % 15) / 14.0, 0, -0.34 + 0.68 * (i / 15) / 3.0)
				var ray := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.5, 0), p - Vector3(0, 0.6, 0), 8)
				var hit := space.intersect_ray(ray)
				off.append(absf(game.world.height(p.x, p.z) - maxf(game.world.soil(p.x, p.z), hit.position.y if not hit.is_empty() else -99.0)))
	off.sort()
	say(off[int(off.size() * 0.97)] < 0.02, "the map of heights against the real stones, %d spots: 97 of 100 within %.0f mm, worst %.0f mm (at a broken edge)" % [off.size(), off[int(off.size() * 0.97)] * 1000.0, off[-1] * 1000.0])
	for r in _roads():
		var w := {"slide": 0.0, "slide_at": 0.0, "deep_how": "", "above_how": "", "deep": 0.0, "deep_at": 0.0, "above": 0.0, "above_at": 0.0, "jump": 0.0, "jump_at": 0.0, "n": 0, "bad": 0, "all": 0, "sunk": 0, "sunk_planted": 0}
		var last := {}
		var time := _on_road(r, func(t):
			if not m.roaming:
				return
			for k in ["L", "R"]:
				var f: Dictionary = m.feet[k]
				var p := _foot(k)
				var gaps := p.map(func(q): return q.y - game.world.height(q.x, q.z))
				if f.swing < 0.0 and f.get("loose", 0.0) < 0.004:
					w.n += 1
					var touch: float = minf(minf(gaps[0], gaps[1]), gaps[2])
					if touch > w.above:
						w.above = touch
						w.above_at = t
						w.above_how = "at %s yaw %.3f toe %s along %s | " % [f.at, f.yaw, p[2], _along(f)] + "%s stance %.2f gaps %s tilt %.0f roll %s now %.3f leg short %.3f" % [k, f.stance, gaps, f.tilt, f.roll, f.now.y, f.now.y + f.roll[1] + 0.085 - (m.root.global_transform * m.body.pos[m.body.id["foot" + k]]).y]
					var way := 1 if f.roll[2] < 0.0 else 0
					if last.has(k) and last[k][1] == way:
						var s := Vector2(p[way].x - last[k][0][way].x, p[way].z - last[k][0][way].z).length() / DT
						if touch > 0.015:       # he is lifting it off already
							s = 0.0
						if s > 0.15:
							w.bad += 1
							if s > 0.4:
								print("        %.2f %s stance %.2f slide %.2f roll %.0f at %s climb %.2f haste %.2f spin %.1f sink %.3f" % [t, k, f.stance, s, f.roll[2], f.at, m.rising, m.haste, m.turning, m.sink])
						if s > w.slide:
							w.slide = s
							w.slide_at = t
					last[k] = [p, way]
				else:
					last.erase(k)
				var deep := -minf(minf(gaps[0], gaps[1]), gaps[2])
				w.all += 1
				if deep > 0.03:
					w.sunk += 1
					if f.swing < 0.0:
						w.sunk_planted += 1
				if deep > w.deep:
					w.deep = deep
					w.deep_at = t
					w.deep_how = "at %s yaw %.3f toe %s along %s | " % [f.at, f.yaw, p[2], _along(f)] + "%s swing %.2f gaps %s tilt %.0f roll %s now %.3f ride %.3f leg short %.3f" % [k, f.swing, gaps, f.tilt, f.roll, f.now.y, m.ride, f.now.y + f.roll[1] + 0.085 - (m.root.global_transform * m.body.pos[m.body.id["foot" + k]]).y]
				var ankle: Vector3 = m.root.global_transform * m.body.pos[m.body.id["foot" + k]]
				if last.has(k + "j"):
					var j: float = ankle.distance_to(last[k + "j"])
					if j > w.jump:
						w.jump = j
						w.jump_at = t
				last[k + "j"] = ankle)
		say(w.bad * 300 <= w.n and w.slide < 0.6, "%s (%.0f s): fastest slide of a planted foot %.2f m/s at %.1f s, %d of %d moments over 0.15" % [r[0], time, w.slide, w.slide_at, w.bad, w.n])
		say(w.sunk_planted == 0 and w.sunk * 200 <= w.all and w.deep < 0.12, "     more than 30 mm in ground or stone: %d moments standing, %d stepping, of %d; deepest %.0f mm at %.1f s  %s" % [w.sunk_planted, w.sunk - w.sunk_planted, w.all, w.deep * 1000.0, w.deep_at, w.deep_how if w.deep > 0.035 else ""])
		say(w.above < 0.10, "     highest planted foot above it %.0f mm at %.1f s  %s" % [w.above * 1000.0, w.above_at, w.above_how if w.above > 0.035 else ""])
		say(w.jump < 0.42, "     biggest move of a foot in one picture %.0f mm at %.1f s" % [w.jump * 1000.0, w.jump_at])

func test_body() -> void:
	print("BODY: does anything go into anything while he walks, runs, turns, starts and stops?")
	var worst := {}
	var watch := func(t):
		for o in m.body.overlaps(m.now):
			if o[2] > 0.006:
				var key := "%s in %s" % [o[0], o[1]]
				if not worst.has(key) or worst[key][0] < o[2]:
					worst[key] = [snappedf(o[2], 0.001), snappedf(t, 0.1)]
	for r in _roads():
		worst.clear()
		_on_road(r, watch)
		say(worst.is_empty(), "%s: %s" % [r[0], "nothing" if worst.is_empty() else str(worst)])
	worst.clear()
	game.place(Vector3(0, 0, 112), 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var last_pos: Array = []
	var jump := 0.0
	var what := ""
	for k in 60:                            # sudden changes of mind
		game.wish = Vector2.from_angle(rng.randf() * TAU) if rng.randf() < 0.75 else Vector2.ZERO
		game.hurry = rng.randf() < 0.5
		if game.spot.distance_to(Vector3(0, game.spot.y, 112)) > 5.0:
			var home: Vector3 = Vector3(0, 0, 112) - game.spot
			game.eye.yaw = 0.0
			game.wish = Vector2(home.x, -home.z).normalized()
		for i in 30:
			step()
			watch.call(k * 0.5)
			var now := [m.root.global_transform * m.body.pos[m.body.id.head], m.root.global_transform * m.body.pos[m.body.id.handR], m.root.global_transform * m.body.pos[m.body.id.handL]]
			if not last_pos.is_empty():
				for q in 3:
					if now[q].distance_to(last_pos[q]) > jump:
						jump = now[q].distance_to(last_pos[q])
						what = "%s, change %d, picture %d, going %.1f m/s, ride %.2f, feet %s" % [["head", "right hand", "left hand"][q], k, i, m.speed, m.ride, now[q] - last_pos[q]]
			last_pos = now
	say(worst.is_empty(), "sudden turns, starts and stops: %s" % ["nothing" if worst.is_empty() else str(worst)])
	say(jump < 0.20, "     biggest move of head or hands in one picture: %.0f mm (%s)" % [jump * 1000.0, what])
	game.wish = Vector2.ZERO

func test_camera() -> void:
	print("CAMERA: is it ever inside a wall, rock, tree, the ground or his head?")
	var space := get_world_3d().direct_space_state
	var w := {"hidden": 0, "head_how": "", "in": 0, "ground": 9.0, "head": 9.0, "jump": 0.0, "n": 0, "where": ""}
	var last := [Vector3.ZERO]
	var watch := func(_t):
		var e: Vector3 = game.eye.global_position
		var q := PhysicsPointQueryParameters3D.new()
		q.position = e
		q.exclude = game.own_shapes()
		w.n += 1
		q.position = game.eye.centre
		q.collision_mask = 2
		q.collision_mask = 5 if not space.intersect_point(q).is_empty() else 7      # under low eaves his own head is already in the roof's block
		q.position = e
		if not space.intersect_point(q).is_empty():
			w["in"] += 1
			w.where = "%s eye %s arm %.2f lifted %.2f in %s" % [game.spot, e, game.eye.arm, game.eye.lifted, space.intersect_point(q)[0].collider.name]
		w.ground = minf(w.ground, e.y - game.world.height(e.x, e.z))
		if m.visible:
			var d: float = e.distance_to(m.root.global_transform * m.body.pos[m.body.id.head])
			if d < w.head:
				w.head = d
				w.head_how = "at %s, arm %.2f, lifted %.2f, eye above feet %s" % [game.spot, game.eye.arm, game.eye.lifted, e - game.spot]
		else:
			w.hidden += 1
	for r in _roads():
		_on_road(r, watch)
	say(w["in"] == 0, "on the road, there and back: %d of %d moments inside something %s" % [w["in"], w.n, w.where if w["in"] > 0 else ""])
	say(w.ground > 0.15 and w.head > 0.35, "     nearest to the ground %.2f m, nearest to his head %.2f m, he is hidden for %d moments %s" % [w.ground, w.head, w.hidden, w.head_how])
	w["in"] = 0
	w.n = 0
	w.ground = 9.0
	w.head = 9.0
	var spots := []                          # narrow places: against every house, the well, the bank, the standing stones
	for n in game.world.get_node("Village").get_children():
		if n.has_meta("solid"):
			for a in 4:
				spots.append(n.position + Vector3(2.8, 0, 0).rotated(Vector3.UP, a * PI / 2 + 0.4))
	for k in [430, 445, 460, 470, 480, 490]:
		if k < line.size():
			spots.append(Vector3(line[k][0], 0, line[k][1]))
	spots = spots.filter(func(s):
		var q := PhysicsShapeQueryParameters3D.new()      # only places where he fits
		q.shape = game.trunk.get_child(0).shape
		q.transform.origin = Vector3(s.x, game.world.height(s.x, s.z) + 0.885, s.z)
		q.exclude = game.own_shapes()
		return space.intersect_shape(q, 1).is_empty())
	for s in spots:
		game.place(s, 0.0)
		for i in 24:                         # turn the camera all the way round, high and low
			game.eye.yaw = i * TAU / 24.0
			game.eye.pitch = [-0.6, -0.1, 0.4][i % 3]
			game.eye.untouched = 0.0
			game.eye.follow(DT)
			watch.call(0.0)
	say(w["in"] == 0, "turned round in %d narrow places: %d of %d moments inside something %s" % [spots.size(), w["in"], w.n, w.where if w["in"] > 0 else ""])
	say(w.ground > 0.15 and w.head > 0.35, "     nearest to the ground %.2f m, nearest to his head %.2f m, he is hidden for %d moments %s" % [w.ground, w.head, w.hidden, w.head_how])

## On every free square metre of the village, looking eight ways: is he drawn?
func test_seen() -> void:
	print("SEEN: does he ever vanish because the camera has no room?")
	var space := get_world_3d().direct_space_state
	var squares := 0
	var never := []
	var some := 0
	var views := 0
	var gone := 0
	for x in range(-26, 27):
		for z in range(94, 134):
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = game.trunk.get_child(0).shape
			q.transform.origin = Vector3(x, game.world.height(x, z) + 0.885, z)
			q.exclude = game.own_shapes()
			q.collision_mask = 5
			if not space.intersect_shape(q, 1).is_empty():
				continue
			squares += 1
			var hidden := 0
			for i in 8:
				game.place(Vector3(x, 0, z), i * TAU / 8.0)
				views += 1
				if not m.visible:
					hidden += 1
			gone += hidden
			if hidden == 8:
				never.append(Vector2(x, z))
			if hidden > 0:
				some += 1
	say(never.is_empty(), "%d squares: %d hide him in every direction %s, %d in at least one; %d of %d views" % [squares, never.size(), never.slice(0, 12), some, gone, views])

## Walks up to every villager, house and thing with the camera behind him: does he blink on and off?
func test_flicker() -> void:
	print("FLICKER: does he blink while he walks up to things?")
	var space := get_world_3d().direct_space_state
	var walks := 0
	var switches := 0
	var hidden := 0
	var frames := 0
	var worst := [0, ""]
	var needless := 0
	for g in ["People", "Village"]:
		for piece in game.world.get_node(g).get_children():
			for a in 5:
				var from: Vector3 = piece.position + Vector3(6.5, 0, 0).rotated(Vector3.UP, a * TAU / 5.0 + 0.35)
				if from.z < 94.0 or from.z > 134.0 or absf(from.x) > 26.0:
					continue
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = game.trunk.get_child(0).shape
				q.transform.origin = Vector3(from.x, game.world.height(from.x, from.z) + 0.885, from.z)
				q.exclude = game.own_shapes()
				q.collision_mask = 5
				if not space.intersect_shape(q, 1).is_empty():
					continue
				var way: Vector3 = piece.position - from
				game.place(from, atan2(-way.x, -way.z))
				game.eye.yaw = game.facing
				game.wish = Vector2(0, 1)
				game.hurry = false
				var here := 0
				var was: bool = m.visible
				for i in 75:
					game.advance(DT * 3.0)
					frames += 1
					if m.visible != was:
						here += 1
						was = m.visible
						if not was and game.eye.space_behind > 1.0:
							needless += 1
					if not m.visible:
						hidden += 1
				walks += 1
				switches += here
				if here > worst[0]:
					worst = [here, "%s from %s" % [piece.name, from]]
	game.wish = Vector2.ZERO
	say(needless == 0 and worst[0] <= 1, "%d walks: he appears or disappears %d times, never twice on one walk, %d times although there was room; hidden in %d of %d pictures" % [walks, switches, needless, hidden, frames])

## Fills the map with every place he can reach, half a metre at a time
func test_walls() -> void:
	print("WALLS: where can he go?")
	const C := 0.5
	var seen := {}
	var start := Vector2i(roundi(game.START.x / C), roundi(game.START.z / C))
	var todo: Array = [start]
	seen[start] = game.world.height(game.START.x, game.START.z)
	var tight := 0
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		var exits := 0
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var to: Vector2i = c + d
			game.trunk.position = Vector3(c.x * C, seen[c], c.y * C)
			for i in 5:
				game._move(Vector3(d.x, 0, d.y) * C / 5.0)
			if Vector2(game.spot.x - to.x * C, game.spot.z - to.y * C).length() < 0.16:
				exits += 1
				if not seen.has(to):
					seen[to] = game.spot.y
					todo.append(to)
		if exits == 0:                    # a corner: can he walk out of it in any direction at all?
			var out := false
			for a in 16:
				game.trunk.position = Vector3(c.x * C, seen[c], c.y * C)
				for i in 12:
					game._move(Vector3(0.1, 0, 0).rotated(Vector3.UP, a * TAU / 16.0))
				out = out or Vector2(game.spot.x - c.x * C, game.spot.z - c.y * C).length() > 0.6
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = game.trunk.get_child(0).shape
			q.transform.origin = Vector3(c.x * C, seen[c] + 0.885, c.y * C)
			q.exclude = game.own_shapes()
			if not out and get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():      # a square he only touched with his toes does not count
				tight += 1
				print("     stuck at ", Vector3(c.x * C, seen[c], c.y * C))
	reach = seen
	var lo := Vector2(999, 999)
	var hi := -lo
	var far := 0.0
	var far_at := Vector2.ZERO
	var picture := Image.create(280, 440, false, Image.FORMAT_RGB8)
	picture.fill(Color("e9e2d0"))
	for c in seen:
		var p := Vector2(c.x * C, c.y * C)
		lo = lo.min(p)
		hi = hi.max(p)
		var n := _nearest(Vector3(p.x, 0, p.y))
		var d := p.distance_to(Vector2(line[n][0], line[n][1]))
		if d > far and p.y < 95.0 and p.length() > 20.0:
			far = d
			far_at = p
		picture.set_pixel(clampi(c.x + 140, 0, 279), clampi(c.y + 110, 0, 439), Color("7a9a5a").lerp(Color("5a3a2a"), clampf(seen[c] / 10.0, 0, 1)))
	for q in line:
		picture.set_pixel(clampi(roundi(q[0] / C) + 140, 0, 279), clampi(roundi(q[1] / C) + 110, 0, 439), Color.RED)
	picture.resize(840, 1320, Image.INTERPOLATE_NEAREST)
	picture.save_png("user://reach.png")
	print("     map of it: ", ProjectSettings.globalize_path("user://reach.png"))
	print("     %d squares of half a metre, x %.0f to %.0f, z %.0f to %.0f, farthest from the path in the forest %.1f m at %s" % [seen.size(), lo.x, hi.x, lo.y, hi.y, far, far_at])
	say(lo.x > -58.0 and hi.x < 58.0 and lo.y > -48.0 and hi.y < 148.0, "he cannot come near the edge of the map")
	say(tight == 0, "places with no way out: %d" % tight)

## Runs at every solid thing from all sides
func test_pushes() -> void:
	print("PUSHES: can he run into anything?")
	var space := get_world_3d().direct_space_state
	var n := 0
	var bad := {}
	for g in ["Village", "People", "Animals", "Path", "Rocks", "Forest", "Arena", "Arena rocks"]:
		var group: Node = game.world.get_node_or_null(g)
		if group == null:
			continue
		for piece in group.get_children():
			if piece.has_meta("walk_over") or (g == "Animals" and not piece.stroked):
				continue
			var at: Vector3 = piece.position
			var k := _nearest(at)
			if Vector2(at.x - line[k][0], at.z - line[k][1]).length() > (30.0 if at.z > 95.0 or Vector2(at.x, at.z).length() < 26.0 else 7.0):
				continue
			for a in 6:
				var from := at + Vector3(4.5, 0, 0).rotated(Vector3.UP, a * TAU / 6.0)
				from.y = game.world.height(from.x, from.z)
				if not reach.is_empty():
					if not reach.has(Vector2i(roundi(from.x / 0.5), roundi(from.z / 0.5))):
						continue
					from = Vector3(roundi(from.x / 0.5) * 0.5, from.y, roundi(from.z / 0.5) * 0.5)
				var here := PhysicsPointQueryParameters3D.new()
				here.position = from + Vector3(0, 0.7, 0)
				here.exclude = game.own_shapes()
				if not space.intersect_point(here).is_empty():
					continue
				game.trunk.position = from
				var before := Vector3.ZERO
				for i in 60:
					var to: Vector3 = at - game.trunk.position
					to.y = 0.0
					if to.length() < 0.1:
						break
					game._move(to.normalized() * 0.12)
					if game.spot.distance_to(before) < 0.004:
						break
					before = game.spot
				n += 1
				here.position = game.spot + Vector3(0, 0.7, 0)
				if not space.intersect_point(here).is_empty():
					bad[str(piece.name)] = bad.get(str(piece.name), 0) + 1
	say(bad.is_empty(), "%d runs at things, inside something afterwards: %s" % [n, "never" if bad.is_empty() else str(bad)])

func test_duel() -> void:
	print("DUEL: does it take over without a jump, wherever he comes in?")
	for a in [12.0, 100.0, 180.0, 250.0]:
		game.to_village()
		game.stage = game.Stage.ROAD
		var from := Vector3(0, 0, 15.5).rotated(Vector3.UP, deg_to_rad(a))
		game.place(from, atan2(from.x, from.z))
		game.eye.yaw = game.facing
		game.wish = Vector2(0, 1)
		game.hurry = a == 100.0
		var last := []
		var most := [0.0, 0.0, 0.0, 0.0, 0.0]
		var began := -1.0
		var gap := 0.0
		for i in 420:
			if game.stage == game.Stage.FACING:
				if began < 0.0:
					began = i * DT
					gap = game.player.distance()
				if i * DT - began > 0.8:
					game.strike_up()
			if game.stage == game.Stage.DUEL:
				if began < 0.0:
					began = i * DT
					gap = game.player.distance()
				game.player.use_input = false
				game.player.move_dir = Vector2.ZERO
				game.duel.step(DT) if game.duel.phase == game.duel.Phase.FIGHT else null
			game.duel.camera._process(DT)
			game.advance(DT)
			for f in [game.player, game.rival]:
				f.model._process(DT)
			var cam: Camera3D = game.eye if not (game.stage >= game.Stage.FACING and game.eye_done) else game.duel.camera
			var t: Transform3D = m.root.global_transform
			var now := [game.player.position * Vector3(1, 0, 1), t * m.body.pos[m.body.id.head], t * m.body.pos[m.body.id.handR], cam.global_position, -cam.global_basis.z * 3.0, game.player.rotation.y]
			if not last.is_empty() and began >= 0.0 and i * DT - began < 2.5:
				for q in 5:
					most[q] = maxf(most[q], now[q].distance_to(last[q]))
			last = now
		say(began >= 0.0 and most[0] < 0.10 and most[1] < 0.12 and most[3] < 0.30 and most[4] < 0.35, "coming in at %d degrees: Ganzo %.1f m away; biggest move in one picture: feet %.0f mm, head %.0f, right hand %.0f, camera %.0f, camera turn %.1f degrees" % [a, gap, most[0] * 1000, most[1] * 1000, most[2] * 1000, most[3] * 1000, rad_to_deg(most[4] / 3.0)])
	# Fight on: he cannot leave, and "duel again" stays in the arena
	game.duel.phase = game.duel.Phase.FIGHT
	game.player.move_dir = Vector2(0, -1)
	for i in 600:
		if game.duel.hitstop <= 0.0:        # while a blow stops time nobody moves, so nobody is pushed either
			game.player.position += Vector3(0.2, 0, 0.2)
		game.duel.step(DT)
	say(Vector2(game.player.position.x, game.player.position.z).length() <= 11.01, "he cannot walk out during the fight (%.1f m from the middle)" % Vector2(game.player.position.x, game.player.position.z).length())
	game.duel.restart()
	game.advance(DT)
	say(game.stage == game.Stage.DUEL and game.player.position.is_equal_approx(Vector3(0, 0, 3.5)) and game.duel.camera.current, "duel again: both on their marks in the arena")
	game.to_village()
	say(game.stage == game.Stage.TITLE and game.player.position.distance_to(game.world.position + game.spot) < 0.3 and m.roaming, "back to the village")

func _along(f: Dictionary) -> Array:
	return range(-8, 24, 2).map(func(q): return snappedf(game.world.height(f.at.x + sin(f.yaw) * q * 0.01, f.at.z + cos(f.yaw) * q * 0.01), 0.01))

