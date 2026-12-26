extends "res://tests/journey_test.gd"
## Measures how he MOVES, not only where his feet are:
##   godot --headless res://tests/flow_test.tscn [-- pace turns stairs arm] [uneven] [trace=/folder]
## He is moved exactly as in the game: same order, once with 60 even frames a second and once with uneven ones (8 to 33 ms).
## Everything that is printed with a limit is also judged. trace= writes the curves, for drawing them.

const Record = preload("res://tests/pose_record.gd")
const EVEN := 1.0 / 60.0
var uneven := false
var chance := RandomNumberGenerator.new()
var traces := ""
var clock := 0.0
var log_ := []                        # one entry for each frame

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
	Record.start(load("res://scripts/ronin_model.gd"))
	var which := []
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("trace="):
			traces = a.trim_prefix("trace=")
		elif a.contains("="):
			pass                          # wear= and record=, read elsewhere
		elif a in ["even", "uneven"]:
			only = a
		else:
			which.append(a)
	for beat in ["even", "uneven"]:
		if only != "" and beat != only:
			continue
		uneven = beat == "uneven"
		print("=== %s frames ===" % beat)
		for t in ["pace", "turns", "stairs", "arm", "bumps", "duel"]:
			if which.is_empty() or t in which:
				game.stage = game.Stage.ROAD
				chance.seed = 7
				Record.label = t
				held = [0.0, 0.0, 9.0, -9.0]
				left_jolt = 0.0
				call("test_" + t)
				_judge_left_hand(t)
	print("FLOW: ", "all fine" if failed == 0 else "%d problems" % failed)
	get_tree().quit(0 if failed == 0 else 1)

# ---------- moving him and writing down what is seen ----------

func begin(at: Vector3, face: float) -> void:
	game.wish = Vector2.ZERO
	game.place(at, face)
	log_ = []
	left_seen = []
	clock = 0.0

func step() -> void:
	var dt := EVEN
	if uneven:
		dt = chance.randf_range(0.008, 0.033)
	if game.has_method("pose_him"):      # moves him, then poses him
		game.advance(dt)
	else:                                 # v4: posed first, moved afterwards, so the legs were drawn one frame late
		m._process(dt)
		game.advance(dt)
	clock += dt
	log_.append(_see(dt))

func hold(wish: Vector2, seconds: float, fixed := true) -> void:
	var until := clock + seconds
	while clock < until - 0.0001:
		game.wish = wish
		if fixed:                         # the camera stays where it is, as if he had just moved the mouse
			game.eye.yaw = 0.0
			game.eye.untouched = 0.0
		step()

func _to(b: String) -> Vector3:
	return m.root.global_transform * (m.body.pos[m.body.id[b]] as Vector3)

func _way(b: String) -> float:
	var f: Vector3 = m.root.global_transform.basis * ((m.body.rot[m.body.id[b]] as Basis) * Vector3(0, 0, 1))
	return atan2(f.x, f.z)

## His left hand holds the scabbard all the way: palm on it, the fist closed around it, thumb toward the guard, always at the same place.
var held := [0.0, 0.0, 9.0, -9.0]                        # worst since the test began: palm from the scabbard's axis, tilt of the fist against it, lowest and highest place along it

var left_seen := []
var left_jolt := 0.0

func _watch_left_hand() -> void:
	var b: Object = m.body
	var line_: Array = b.scabbard_line()
	var hand: Basis = b.rot[b.id.handL]
	var palm: Vector3 = b.pos[b.id.handL] + hand * b.hand_c.L - line_[0]
	var along := palm.dot(line_[1])
	var from_chest: Vector3 = (b.rot[b.id.chest] as Basis).inverse() * (b.pos[b.id.handL] - b.pos[b.id.chest])
	left_seen.append(from_chest)
	if left_seen.size() > 2 and not uneven:
		left_jolt = maxf(left_jolt, (left_seen[-1] - 2.0 * left_seen[-2] + left_seen[-3]).length() / EVEN / EVEN)
	held = [maxf(held[0], (palm - line_[1] * along).length()), maxf(held[1], rad_to_deg((hand * b.hand_z.L).angle_to(-line_[1]))), minf(held[2], along), maxf(held[3], along)]

## From the road onto the duelling ground, where he draws: the left hand stays on the scabbard until the blade is out, and never jumps
func test_duel() -> void:
	print("INTO THE DUEL")
	for fast in [false, true]:
		game.to_village()
		m.animate(9.0)
		game.stage = game.Stage.ROAD
		begin(Vector3(0, 0, game.RING + 3.0), 0.0)
		game.hurry = fast
		var guard := 0
		while game.stage == game.Stage.ROAD and guard < 400:
			guard += 1
			game.wish = Vector2(0, 1)
			game.eye.yaw = 0.0
			step()
		var before: Array = held.duplicate()
		var most := left_jolt
		left_jolt = 0.0
		var let_go := 0.0
		var away := 0.0
		for i in 75:
			held = [0.0, 0.0, 9.0, -9.0]
			_fight_step()
			if away == 0.0 and held[0] > 0.004:
				away = i * EVEN
				let_go = m.now[m.Body.PULLED]
		judge("running" if fast else "walking", [["the blade is out this far when his left hand lets go", let_go * 100.0, 45.0, 90.0, "%.0f cm"], ["after", away, 0.3, 0.8, "%.2f s"], ["left hand's hardest jolt until both hands hold the sword", left_jolt, 0.0, 120.0, "%.0f m/s2"], ["off the handle", m.body.off_handle * 1000.0, 0.0, 10.0, "%.1f mm"]])
		held = before
		left_jolt = most
	game.to_village()
	m.animate(9.0)                        # sword away at once
	game.stage = game.Stage.ROAD

func _fight_step() -> void:
	m.animate(EVEN)
	m._apply_pose(EVEN)
	_watch_left_hand()

func _judge_left_hand(where: String) -> void:
	judge("left hand on the scabbard (%s)" % where, [["hand's hardest jolt" + (" (not measured with uneven frames)" if uneven else ""), left_jolt, 0.0, 95.0, "%.0f m/s2"], ["palm from its axis at most", held[0] * 1000.0, 0.0, 4.0, "%.1f mm"], ["fist tilted against it", held[1], 0.0, 4.0, "%.1f deg"], ["slips along it", (held[3] - held[2]) * 1000.0, 0.0, 6.0, "%.1f mm"], ["below the guard", (held[2] - 0.137) * 100.0, 4.0, 9.0, "%.1f cm"]])

func _trunk(o: Dictionary) -> float:      # degrees his back leans forward, seen from the side
	var up: Vector3 = o.neck - o.hip
	return rad_to_deg(atan2(up.dot(Vector3(-sin(o.facing), 0, -cos(o.facing))), up.y))

func _see(dt: float) -> Dictionary:
	_watch_left_hand()
	var o := {"neck": _to("neck"), "t": clock, "dt": dt, "spot": game.spot, "hip": _to("hips"), "head": _to("head"), "eye": game.eye.global_position.y,
		"pelvis": _way("hips"), "chest": _way("chest"), "facing": game.facing, "speed": game.velocity.length(), "walked": game.walked, "gait": m.gait, "cam": game.eye.global_transform}
	var side := Vector3(cos(o.pelvis), 0, -sin(o.pelvis))
	for k in ["L", "R"]:
		var f: Dictionary = m.feet[k]
		o["knee" + k] = rad_to_deg(((m.body.pos[m.body.id["shin" + k]] - m.body.pos[m.body.id["thigh" + k]]) as Vector3).angle_to(m.body.pos[m.body.id["foot" + k]] - m.body.pos[m.body.id["shin" + k]]))
		o["mid" + k] = f.swing < 0.0 and f.stance > 0.35 and f.stance < 0.6
		var foot := _to("foot" + k)
		var marks := _foot(k)
		var d: Vector3 = foot - o.hip
		var toe: Vector3 = m.root.global_transform.basis * ((m.body.rot[m.body.id["foot" + k]] as Basis) * Vector3(0, 0, 1))
		o[k] = {"down": f.swing < 0.0, "pin": (f.at as Vector3) + Vector3(sin(f.yaw), 0, cos(f.yaw)) * 0.095, "ball": marks[0], "heel": marks[1], "toe": marks[2], "yaw": atan2(toe.x, toe.z) - deg_to_rad(13.0 if k == "L" else -13.0),
			"cross": -d.dot(side) * (1.0 if k == "L" else -1.0), "far": Vector2(d.x, d.z).length(), "ankle": foot}
	return o

# ---------- reading the curves ----------

## Values on an even 60 Hz clock, so uneven frames can be judged the same way
func _even(get_: Callable) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var j := 0
	var t: float = log_[0].t
	while t <= log_[-1].t:
		while j < log_.size() - 2 and log_[j + 1].t < t:
			j += 1
		var a: Dictionary = log_[j]
		var b: Dictionary = log_[j + 1]
		out.append(lerpf(get_.call(a), get_.call(b), clampf((t - a.t) / maxf(b.t - a.t, 0.0001), 0.0, 1.0)))
		t += EVEN
	return out

## Strongest acceleration, from a curve laid through 5 frames (7 when they are uneven)
func _jolt(y: PackedFloat32Array) -> float:
	var r := 3 if uneven else 2
	var n := 2 * r + 1
	var s2 := 0.0
	var s4 := 0.0
	for k in range(-r, r + 1):
		s2 += k * k
		s4 += k * k * k * k
	var most := 0.0
	for i in range(r, y.size() - r):
		var sy := 0.0
		var sky := 0.0
		for k in range(-r, r + 1):
			sy += y[i + k]
			sky += k * k * y[i + k]
		most = maxf(most, absf(2.0 * (n * sky - s2 * sy) / (n * s4 - s2 * s2)) / EVEN / EVEN)
	return most

func _knee() -> float:                    # the most it is bent while his weight is on it
	var most := 0.0
	for o in log_:
		for k in ["L", "R"]:
			if o["mid" + k]:
				most = maxf(most, o["knee" + k])
	return most

func _mean(y: PackedFloat32Array) -> float:
	var a := 0.0
	for v in y:
		a += v / y.size()
	return a

func _range(y: PackedFloat32Array) -> float:
	var lo := 1e9
	var hi := -1e9
	for v in y:
		lo = minf(lo, v)
		hi = maxf(hi, v)
	return hi - lo

func _from(t: float) -> void:             # forget everything before this moment
	log_ = log_.filter(func(o: Dictionary) -> bool: return o.t >= t)

func _keep(name_: String) -> void:
	if traces == "":
		return
	var out := []
	for o in log_:
		out.append([o.t, o.spot.x, o.spot.y, o.spot.z, o.hip.x, o.hip.y, o.hip.z, o.head.x, o.head.y, o.head.z, o.eye, o.pelvis, o.chest, o.speed, o.gait,
			o.L.ankle.x, o.L.ankle.y, o.L.ankle.z, o.L.yaw, int(o.L.down), o.R.ankle.x, o.R.ankle.y, o.R.ankle.z, o.R.yaw, int(o.R.down)])
	DirAccess.make_dir_recursive_absolute(traces)
	FileAccess.open(traces.path_join(name_.replace(" ", "_") + ("_uneven" if uneven else "") + ".json"), FileAccess.WRITE).store_string(JSON.stringify(out))

## Farthest that a planted foot slides while it is down (the ball, or the heel before the foot is flat)
func _slide() -> float:
	var worst := 0.0
	for k in ["L", "R"]:
		var run := []
		for o in log_:
			if o[k].down and minf(o[k].ball.y, o[k].heel.y) < o.spot.y + 0.5:
				run.append(o[k].ball)
			else:
				worst = maxf(worst, _wander(run))
				run = []
		worst = maxf(worst, _wander(run))
	return worst

## The ball of the foot from landing to lifting, nothing left out
func _drag() -> float:
	var worst := 0.0
	for k in ["L", "R"]:
		var from := Vector3.INF
		for o in log_:
			if not o[k].down:
				from = Vector3.INF
			elif from == Vector3.INF:
				from = o[k].pin
			else:
				worst = maxf(worst, Vector2(o[k].pin.x - from.x, o[k].pin.z - from.z).length())
	return worst

func _wander(run: Array) -> float:        # leaves out the first and last quarter: there he rolls over heel and toes
	var far := 0.0
	if run.size() < 6:
		return 0.0
	var a: Vector3 = run[run.size() / 4]
	for i in range(run.size() / 4, run.size() * 3 / 4):
		far = maxf(far, Vector2(run[i].x - a.x, run[i].z - a.z).length())
	return far

## Heavy armor makes him slower: limits on time and swing go with it (1 = road clothes)
func _quick() -> float:
	return game.player.pace

func _cadence() -> float:                 # steps a minute
	return (log_[-1].gait - log_[0].gait) * 2.0 / (log_[-1].t - log_[0].t) * 60.0

func judge(name_: String, limits: Array) -> void:      # [what, value, low, high, format]
	var ok := true
	var parts := []
	for l: Array in limits:
		var good: bool = l[1] >= l[2] and l[1] <= l[3]
		ok = ok and good
		parts.append(("%s " + l[4] + "%s") % [l[0], l[1], "" if good else " (!)"])
	say(ok, name_ + ": " + ", ".join(parts))

# ---------- the tests ----------

const HERE := Vector3(0, 0, 124)

func test_pace() -> void:
	print("PACE, level ground")
	for fast in [false, true]:
		begin(HERE, 0.0)
		game.hurry = fast
		hold(Vector2(0, 1), 1.6)
		_from(clock)
		hold(Vector2(0, 1), 2.0)
		_keep("running" if fast else "walking")
		var hip := _even(func(o: Dictionary) -> float: return o.hip.y - o.spot.y)
		judge("running" if fast else "walking", [
			["pelvis jolt", _jolt(hip), 0.0, 25.0 if fast else 8.0, "%.1f m/s2"], ["bob", _range(hip) * 100.0, 6.0 if fast else 3.0, 10.0 if fast else 5.0, "%.1f cm"],
			["steps a minute", _cadence(), (160.0 if fast else 115.0) * sqrt(minf(_quick(), 1.0)), (185.0 if fast else 135.0) * sqrt(maxf(_quick(), 1.0)), "%.0f"], ["speed", log_[-1].speed, 0.0, 9.0, "%.2f"],
			["planted foot slides", _slide() * 100.0, 0.0, 1.0, "%.1f cm"], ["hips at (standing 95.8)", _mean(hip) * 100.0, 86.0, 96.0, "%.1f cm"], ["knee of the standing leg", _knee(), 0.0, (65.0 if fast else 30.0) + 4.0 * m.heft, "%.0f deg"], ["sway", _range(_even(func(o: Dictionary) -> float: return o.hip.x)) * 100.0, 0.0, 5.0, "%.1f cm"],
			["back leans forward", _mean(_even(_trunk)), 15.0 - 3.0 * m.heft if fast else -3.0, 20.0 if fast else 7.0, "%.1f deg"], ["and sways by", _range(_even(_trunk)), 0.0, 5.0, "%.1f"]])
	for c: Array in [["start walking", 0.0, false, 1.0, false], ["stop walking", 1.0, false, 0.0, false], ["start running", 0.0, true, 1.0, true], ["stop running", 1.0, true, 0.0, true], ["walk to run", 1.0, false, 1.0, true], ["run to walk", 1.0, true, 1.0, false]]:
		var jolt := 0.0
		var pull := 0.0
		var jerk := 0.0
		var slide := 0.0
		var settle := 0.0
		for lead: float in [1.4, 1.5, 1.6, 1.7]:
			begin(HERE, 0.0)
			game.hurry = c[2]
			hold(Vector2(0, c[1]), lead)
			_from(clock - 0.08)
			var then := clock
			game.hurry = c[4]
			hold(Vector2(0, c[3]), 1.8)
			_keep(c[0])
			jolt = maxf(jolt, _jolt(_even(func(o: Dictionary) -> float: return o.hip.y - o.spot.y)))
			var v := _even(func(o: Dictionary) -> float: return o.speed)
			for i in range(2, v.size()):
				pull = maxf(pull, absf(v[i] - v[i - 1]) / EVEN)
				jerk = maxf(jerk, absf(v[i] - 2.0 * v[i - 1] + v[i - 2]) / EVEN / EVEN)
				if absf(v[i] - v[-1]) > 0.1 * maxf(absf(v[-1] - v[0]), 0.1):
					settle = maxf(settle, log_[0].t + i * EVEN - then)
			slide = maxf(slide, _slide())
		judge(c[0], [["pelvis jolt", jolt, 0.0, 12.0 if c[0] in ["start walking", "stop walking"] else 25.0, "%.1f m/s2"], ["pull", pull, 0.0, 14.0 * maxf(_quick(), 1.0), "%.1f m/s2"], ["change of pull", jerk, 0.0, 200.0 if not uneven else 500.0, "%.0f m/s3"], ["there after", settle, 0.0, (0.40 if c[0] == "start walking" else 0.75) / minf(_quick(), 1.0), "%.2f s"], ["planted foot slides", slide * 100.0, 0.0, 4.0, "%.1f cm"]])

func _legs(name_: String, usual: Dictionary, more := []) -> Dictionary:
	var twist := []
	var cross := 0.0
	var far := 0.0
	var low := 9.0
	for o in log_:
		for k in ["L", "R"]:
			twist.append(rad_to_deg(absf(angle_difference(o.pelvis, o[k].yaw))))
			cross = maxf(cross, o[k].cross)
			far = maxf(far, o[k].far)
		low = minf(low, o.hip.y - o.spot.y)
	twist.sort()
	var out := {"far": far, "low": low}
	if name_ != "":
		judge(name_, [["foot against pelvis", twist[-1], 0.0, 45.0, "%.0f deg"], ["for 90%% of the time under", twist[twist.size() * 9 / 10], 0.0, 35.0, "%.0f"], ["crossed", cross * 100.0, -99.0, 10.0, "%.0f cm"],
			["foot from under him", far * 100.0, 0.0, usual.far * 100.0 + 10.0, "%.0f cm"], ["hips sink", (usual.low - low) * 100.0, -99.0, 6.0, "%.0f cm"],
			["pelvis jolt", _jolt(_even(func(o: Dictionary) -> float: return o.hip.y - o.spot.y)), 0.0, 25.0, "%.0f"], ["planted foot dragged", _drag() * 100.0, 0.0, (12.0 if "S" in name_ or "tap" in name_ or "round" in name_ else 5.0) * maxf(_quick(), 1.0), "%.0f cm"]] + more)
	return out

func test_turns() -> void:
	print("TURNS, begun at every moment of a step")
	for fast in [false, true]:
		begin(HERE, 0.0)
		game.hurry = fast
		hold(Vector2(0, 1), 1.5)
		_from(0.7)
		var usual := _legs("", {})
		for c: Array in [["W then A", Vector2(-1, 0), 0.35], ["W then D", Vector2(1, 0), 0.35], ["W then S", Vector2(0, -1), 0.6], ["W then W+D", Vector2(1, 1), 0.3], ["W then S+A", Vector2(-1, -1), 0.5]]:
			var all := []
			var there := 0.0
			for lead: float in [1.0, 1.1, 1.2, 1.3, 1.4, 1.5]:
				begin(HERE, 0.0)
				game.hurry = fast
				hold(Vector2(0, 1), lead)
				var then := clock
				hold(c[1], 1.0)
				_from(then)
				_keep(("run " if fast else "walk ") + c[0])
				for o in log_:
					if absf(angle_difference(o.facing, atan2(-(c[1] as Vector2).x, (c[1] as Vector2).y))) > 0.15:
						there = maxf(there, o.t - then)
					o.t += all.size() * 0.0
				all.append(log_)
			var worst := failed
			var said := []
			for one in all:               # judged one by one, only the worst is printed
				log_ = one
				said.append(_quiet(str(c[0]), usual, there, c[2]))
			said.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
			say(said[0][0] == 0, ("run,  " if fast else "walk, ") + str(c[0]) + ": " + said[0][1])
			worst = failed
	var usual := {"far": 0.55, "low": 0.88}
	for c: Array in [["tapping A and D", [Vector2(-1, 0), Vector2(1, 0)], 0.13], ["round and round", [Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0), Vector2(0, 1)], 0.24], ["W S W S", [Vector2(0, 1), Vector2(0, -1)], 0.4]]:
		begin(HERE, 0.0)
		game.hurry = false
		for i in int(6.0 / c[2]):
			hold(c[1][i % (c[1] as Array).size()], c[2])
		_keep(c[0])
		_legs(c[0], usual)
	for key: Array in [["A held 3 s, camera follows", Vector2(-1, 0)], ["D held 3 s, camera follows", Vector2(1, 0)]]:
		begin(HERE, 0.0)
		hold(key[1], 3.0, false)
		_keep(key[0])
		_legs(key[0], usual)
	for key: Array in [["one tap of A", Vector2(-1, 0)], ["one tap of S", Vector2(0, -1)]]:
		begin(HERE, 0.0)
		hold(Vector2.ZERO, 0.3)
		hold(key[1], 0.12)
		hold(Vector2.ZERO, 1.2)
		_keep(key[0])
		_legs(key[0], usual)

func _quiet(name_: String, usual: Dictionary, there: float, most: float) -> Array:
	var before := failed
	silent = true
	_legs(name_, usual, [["turned after", there, 0.0, most / minf(_quick(), 1.0), "%.2f s"]])
	silent = false
	var bad := last_line.count("(!)")
	failed = before
	return [bad, last_line.trim_prefix(name_ + ": ")]

var silent := false
var last_line := ""

func say(ok: bool, what: String) -> void:
	last_line = what
	if silent:
		return
	super(ok, what)

## Whole stairs, from 1 m before to 1 m after, against the even line that his body should follow
func test_stairs() -> void:
	print("STAIRS, from 1 m before to 1 m after")
	var flights := _flights()
	for i in flights.size():
		for down in [false, true]:
			for how in ["walking", "running", "stopping halfway", "turning round halfway", "at an angle"]:
				_one_stair(i, flights[i], down, how)
	game.hurry = false

## Into a house, straight and at an angle: does he come to rest, or do legs and hand jump?
func test_bumps() -> void:
	print("BUMPS: walking and running into a house")
	for fast in [false, true]:
		var worst := [0.0, 0.0, 0.0]
		var stopped := 0
		for c: Array in [[Vector3(-2, 0, 112.5), 1.0], [Vector3(-2, 0, 102), 1.0], [Vector3(5, 0, 101.5), -1.0], [Vector3(7, 0, 111.5), -1.0]]:
			for slant: float in [-0.7, -0.35, 0.0, 0.35, 0.7]:
				for lead: float in [0.0, 0.17]:
					begin(c[0] + Vector3(lead, 0, 0), c[1] * PI * 0.5)
					game.hurry = fast
					var feet := {}
					var hand := []
					var quickest := 0.0
					var blocked := false
					for i in 190:
						game.wish = Vector2(-c[1], slant).normalized()
						game.eye.yaw = 0.0
						game.eye.untouched = 0.0
						step()
						quickest = maxf(quickest, m.speed)
						blocked = blocked or (quickest > 1.4 and m.speed < quickest * 0.6)
						for k in ["L", "R"]:
							var at := _to("foot" + k)
							if feet.has(k):
								worst[0] = maxf(worst[0], at.distance_to(feet[k]) * EVEN / maxf(log_[-1].dt, EVEN))
							feet[k] = at
						var h := _to("handR") - _to("chest")
						if not hand.is_empty():
							worst[1] = maxf(worst[1], h.distance_to(hand[-1]) * EVEN / maxf(log_[-1].dt, EVEN))
						hand.append(h)
					stopped += int(blocked)
		judge("running" if fast else "walking", [["of 40 tries stopped by something", float(stopped), 12.0 if _quick() > 0.9 else 0.0, 40.0, "%.0f"], ["biggest move of a foot in one picture", worst[0] * 100.0, 0.0, 25.0, "%.0f cm"], ["of the hand, seen from his chest", worst[1] * 100.0, 0.0, 14.0, "%.0f cm"]])
	game.wish = Vector2.ZERO

## Each stair: [foot of it, head of it], on the path
func _flights() -> Array:
	var tops: Array = game.world.stairs.map(func(s: Array) -> Vector3: return (s[0] as Transform3D).affine_inverse().origin)
	var out := []
	for group in [tops.filter(func(p: Vector3) -> bool: return p.z > 60.0), tops.filter(func(p: Vector3) -> bool: return p.z < 60.0)]:
		group.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)
		out.append(group)
	return out

func _one_stair(n: int, tops: Array, down: bool, how: String) -> void:
	var points := tops.duplicate()
	if down:
		points.reverse()
	for p in points.size():
		points[p].y = 0.0
	var first: Vector3 = (points[0] - points[1]).normalized()
	var last: Vector3 = (points[-1] - points[-2]).normalized()
	points.push_front(points[0] + first * 1.4)
	points.append(points[-1] + last * 1.4)
	var go: Vector3 = points[1] - points[0]
	begin(points[0] + first * 2.2, atan2(-go.x, -go.z))
	game.hurry = how == "running"
	var aside := 0.0
	var next := 0
	var half := points.size() / 2
	var turned := false
	var guard := 0
	while next < points.size() and guard < 1600:
		guard += 1
		if how == "at an angle":
			aside = lerpf(-0.8, 0.8, float(next) / points.size())
		var to: Vector3 = points[next]
		if next > 0:
			var d: Vector3 = (to - points[next - 1]).normalized()
			to += Vector3(d.z, 0, -d.x) * aside
		game.eye.yaw = atan2(-(to.x - game.spot.x), -(to.z - game.spot.z))
		if next == half and how == "stopping halfway" and not turned:
			turned = true
			for q in 60:
				game.wish = Vector2.ZERO
				step()
		if next == half and how == "turning round halfway" and not turned:
			turned = true
			points = points.slice(0, half)
			points.reverse()
			next = 0
			continue
		game.wish = Vector2(0, 1)
		step()
		if Vector2(to.x - game.spot.x, to.z - game.spot.z).length() < 0.35:
			next += 1
	game.wish = Vector2.ZERO
	var name_: String = "stair %d %s, %s" % [n + 1, "down" if down else "up", how]
	_keep(name_)
	if guard >= 1600:
		say(false, name_ + ": he got stuck at %s" % game.spot)
		return
	_from(0.8)
	var line_: Callable = _even_line(tops)
	var usual := 0.0
	var hips := _even(func(o: Dictionary) -> float: return o.hip.y - line_.call(o.spot))
	var eye := _even(func(o: Dictionary) -> float: return o.eye - line_.call(o.spot))
	var rise := _even(func(o: Dictionary) -> float: return o.hip.y)
	# The bob of a step is no fault: the mean over one step must stay on the line
	var w := roundi((26 if how != "running" else 21) / _quick())      # one step; slower in heavy armor
	var off := 0.0
	var mean := 0.0
	for v in hips:
		mean += v / hips.size()
	for i in range(0, hips.size() - w):
		var a := 0.0
		for q in w:
			a += hips[i + q] / w
		off = maxf(off, absf(a - mean))
	var dir := -1.0 if down else 1.0
	var ramp := _even(func(o: Dictionary) -> float: return line_.call(o.spot))
	var way := _even(func(o: Dictionary) -> float: return o.walked)
	var eyes := _even(func(o: Dictionary) -> float: return o.eye)
	var wrong := _backward(rise, ramp, way, dir)
	var eye_wrong := _backward(eyes, ramp, way, dir)
	# A heavy man dips a little more on the first step down: up to 3 mm more in the heaviest armor. Do not raise this again.
	var limits := [["pelvis off the even line", off * 100.0, 0.0, 3.0 + 0.3 * m.heft if how in ["walking", "running", "at an angle"] else 7.0, "%.1f cm"], ["camera moves against that line", _range(eye) * 100.0, 0.0, 14.0, "%.0f cm"], ["pelvis jolt", _jolt(rise), 0.0, 25.0 * maxf(1.0, _quick() * _quick()), "%.1f m/s2"], ["bob", _range(hips) * 100.0, 0.0, 16.0, "%.0f cm"], ["planted foot slides", _slide() * 100.0, 0.0, 4.0 if how != "turning round halfway" else 12.0, "%.1f cm"]]
	if how in ["walking", "running", "at an angle"]:
		limits.append(["pelvis goes the wrong way", wrong * 100.0, 0.0, 2.0, "%.1f cm"])
		limits.append(["camera too", eye_wrong * 100.0, 0.0, 2.0, "%.1f cm"])
	judge(name_, limits)

## Farthest it goes down while he climbs, or up while he comes down. On the stair itself: on level ground everybody bobs.
func _backward(y: PackedFloat32Array, ramp: PackedFloat32Array, way: PackedFloat32Array, dir: float) -> float:
	var best := -99.0
	var wrong := 0.0
	for i in range(3, y.size() - 3):
		if (ramp[i + 3] - ramp[i - 3]) * dir < 0.12 * maxf(way[i + 3] - way[i - 3], 0.02):      # not steep: before or after the stair
			best = -99.0
			continue
		best = maxf(best, y[i] * dir)
		wrong = maxf(wrong, best - y[i] * dir)
	return wrong

## The line from the ground before the stair, over the middle of every step, to the ground after it, corners rounded
func _even_line(tops: Array) -> Callable:
	var along: Array = tops.duplicate()
	return func(p: Vector3) -> float:
		if game.world.has_method("slope"):
			return game.world.slope(p.x, p.z)
		var sum := 0.0
		for i in 9:                       # v4 has no such line: the mean ground over one step length around him
			var dir: Vector3 = (along[-1] - along[0]).normalized()
			sum += game.world.soil(p.x + dir.x * (i - 4) * 0.1, p.z + dir.z * (i - 4) * 0.1) / 9.0
		return sum

## The right arm, against his chest and against his legs
func test_arm() -> void:
	print("RIGHT ARM")
	for fast in [false, true]:
		begin(HERE, 0.0)
		game.hurry = fast
		hold(Vector2(0, 1), 1.6)
		var a := []
		while a.size() < 150:
			game.wish = Vector2(0, 1)
			game.eye.yaw = 0.0
			step()
			a.append(_arm())
		var swing := [999.0, -999.0]
		var bend := [999.0, -999.0]
		var hand_y := -9.0
		var elbow_back := 9.0
		var out := 0.0
		var with_left := 0.0
		var thumb := [999.0, -999.0]
		var ends := 0.0
		var hit := 0.0
		for i in a.size():
			var q: Dictionary = a[i]
			swing = [minf(swing[0], q.swing), maxf(swing[1], q.swing)]
			bend = [minf(bend[0], q.bend), maxf(bend[1], q.bend)]
			hand_y = maxf(hand_y, q.hand)
			elbow_back = minf(elbow_back, q.elbow)
			out = maxf(out, q.out)
			thumb = [minf(thumb[0], q.thumb), maxf(thumb[1], q.thumb)]
			hit = maxf(hit, q.hit)
			if i > 1 and not uneven:
				ends = maxf(ends, absf(q.swing - 2.0 * a[i - 1].swing + a[i - 2].swing) / EVEN / EVEN)
		for q in a:
			with_left += signf(q.swing - (swing[0] + swing[1]) * 0.5) * signf(q.left_leg)
		judge("running" if fast else "walking", [["upper arm swings", swing[1] - swing[0], (55.0 if fast else 26.0) * lerpf(1.0, 0.78, m.heft), 95.0 if fast else 45.0, "%.0f deg"], ["elbow bent from", bend[0], 70.0 if fast else 8.0, 100.0 if fast else 30.0, "%.0f"], ["to", bend[1], 90.0 if fast else 18.0, 122.0 if fast else 50.0, "%.0f deg"],
			["elbow behind the back", -elbow_back * 100.0, (20.0 if fast else 5.0) * lerpf(1.0, 0.70, m.heft), 40.0, "%.0f cm"], ["hand at its highest above the navel", hand_y * 100.0, 14.0 if fast else -60.0, 45.0, "%.0f cm"], ["elbow out to the side", out, 0.0, 25.0 + 10.0 * m.heft + 0.5 * m.body.fit.get("wide", 0.0), "%.0f deg"],
			["forward with the left leg", with_left / a.size(), 0.6, 1.0, "%.2f"], ["thumb turned in from a handshake by", thumb[0], 8.0, 50.0, "%.0f"], ["to", thumb[1], 8.0, 50.0, "%.0f deg"], ["hardest change of the swing" + (" (not measured with uneven frames)" if uneven else ""), ends, 0.0, 6500.0 if fast else 1900.0, "%.0f deg/s2"], ["inside clothes or body", hit * 100.0, 0.0, 0.5, "%.1f cm"]])
	for c: Array in [["walk to run", false, 1.0, true, 1.0], ["run to walk", true, 1.0, false, 1.0], ["run to standing", true, 1.0, true, 0.0], ["standing to run", true, 0.0, true, 1.0]]:
		begin(HERE, 0.0)
		game.hurry = c[1]
		hold(Vector2(0, c[2]), 1.4)
		game.hurry = c[3]
		var last := []
		var jump := 0.0
		var hit := 0.0
		for i in 90:
			game.wish = Vector2(0, c[4])
			game.eye.yaw = 0.0
			step()
			var q := _arm()
			hit = maxf(hit, q.hit)
			if last.size() > 1 and not uneven:
				jump = maxf(jump, (q.at - 2.0 * last[-1] + last[-2]).length() / EVEN / EVEN)
			last.append(q.at)
		judge(c[0], [["hand's hardest jolt" + (" (not measured with uneven frames)" if uneven else ""), jump, 0.0, 95.0, "%.0f m/s2"], ["inside clothes or body", hit * 100.0, 0.0, 0.5, "%.1f cm"]])
	for c: Array in [["W then D, walking", false, Vector2(1, 0)], ["W then A, walking", false, Vector2(-1, 0)], ["W then S, walking", false, Vector2(0, -1)], ["W then D, running", true, Vector2(1, 0)], ["W then A, running", true, Vector2(-1, 0)], ["W then S, running", true, Vector2(0, -1)]]:
		var jump := 0.0
		var hit := 0.0
		for lead: float in [1.0, 1.1, 1.2, 1.3, 1.4, 1.5]:
			begin(HERE, 0.0)
			game.hurry = c[1]
			hold(Vector2(0, 1), lead)
			var last := []
			for i in 60:
				game.wish = c[2]
				game.eye.yaw = 0.0
				game.eye.untouched = 0.0
				step()
				var q := _arm()
				hit = maxf(hit, q.hit)
				if last.size() > 1 and not uneven:
					jump = maxf(jump, (q.at - 2.0 * last[-1] + last[-2]).length() / EVEN / EVEN)
				last.append(q.at)
		judge(c[0], [["hand's hardest jolt" + (" (not measured with uneven frames)" if uneven else ""), jump, 0.0, 95.0, "%.0f m/s2"], ["inside clothes or body", hit * 100.0, 0.0, 0.5, "%.1f cm"]])
	game.wish = Vector2.ZERO

func _arm() -> Dictionary:
	var b: Object = m.body
	var chest: Basis = b.rot[b.id.chest]
	var inv := chest.inverse()
	var sh: Vector3 = b.pos[b.id.upperarmR]
	var el: Vector3 = b.pos[b.id.forearmR]
	var ha: Vector3 = b.pos[b.id.handR]
	var up: Vector3 = (inv * (el - sh)).normalized()
	var lo: Vector3 = (inv * (ha - el)).normalized()
	var hand: Basis = b.rot[b.id.handR]
	var thumb: Vector3 = (inv * (hand * (b.hand_z.R as Vector3))).normalized()
	var deep := 0.0
	for p: Vector3 in [ha, ha + hand * b.hand_c.R * 0.8, el.lerp(ha, 0.5), el]:
		deep = maxf(deep, b._out(p, 0.03).length())
	return {"swing": rad_to_deg(atan2(up.z, -up.y)), "bend": rad_to_deg(up.angle_to(lo)), "hand": (inv * (ha - b.pos[b.id.spine])).y, "elbow": (inv * (el - sh)).z, "out": rad_to_deg(asin(clampf(-up.x, -1.0, 1.0))),
		"left_leg": b.pos[b.id.footL].z - b.pos[b.id.footR].z, "thumb": rad_to_deg((thumb - lo * thumb.dot(lo)).angle_to(lo * up.dot(lo) - up)), "hit": deep, "at": inv * (ha - sh)}
