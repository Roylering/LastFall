extends "res://scripts/ronin_model.gd"
## The ronin on the road. Walks and runs with long strides, and every planted foot stays exactly where it was put,
## also on slopes and stairs. The moment the duel begins he moves exactly as ronin_model.gd says.

const WayBody = preload("res://journey/wayfarer_body.gd")
const BALL := Vector2(-0.075, 0.095)      # under the ankle: height, forward. He rolls over this at the end of a step
const HEEL := Vector2(-0.075, -0.050)
const TREAD := 0.70                       # depth of a laid step
const RELEASE := 0.35                     # seconds to pass from the road stance to the fighting stance

var roaming := false
var ground: Node3D                        # the world: knows how high the ground is
var speed := 0.0                          # metres per second, set by the traveller
var heading := Vector3.FORWARD            # the way he goes
var turning := 0.0                        # radians per second
var gait := 0.0                           # one full cycle (two steps) = 1
var effort := 0.0                         # 0 = standing, 1 = walking
var running := 0.0                        # 0 = walking, 1 = running
var ride := 0.0                           # smooth height of his body
var going := false
var climbing := 0.0                       # 1 = on stairs: one step at a time
var feet := {}
var step_dt := 0.0
var last_pose := PackedFloat32Array()
var letting_go := 0.0

func setup(owner_: Node3D, a: Color, b: Color, c: Color, d: bool) -> void:
	body_script = WayBody
	super(owner_, a, b, c, d)
	body.before = _adjust

## Puts him on the road at the spot where he stands now
func start_roaming(world: Node3D) -> void:
	ground = world
	roaming = true
	letting_go = 0.0
	speed = 0.0
	effort = 0.0
	running = 0.0
	going = false
	last_pos = fighter.position
	var turn_ := _frame()
	for k in ["L", "R"]:
		var home := _home(k)
		var at: Vector3 = fighter.position + turn_ * Vector3(home.x, 0, home.y)
		var g := _sole(at, turn_, home.z)
		feet[k] = {"at": Vector3(at.x, g[0], at.z), "yaw": _yaw() + home.z, "tilt": g[1], "swing": -1.0, "from": {}, "roll": [0.0, 0.0, 0.0], "now": Vector3.ZERO, "stance": 0.5}
	ride = (feet.L.at.y + feet.R.at.y) * 0.5

func stop_roaming() -> void:
	if roaming:
		roaming = false
		letting_go = RELEASE

func _apply_pose(dt: float) -> void:
	step_dt = dt
	if roaming:
		_plan_steps(dt)
		fighter.position.y = minf(feet.L.now.y, feet.R.now.y)
	super(dt)

func _walk_cycle(v: PackedFloat32Array) -> void:
	if not roaming:
		super(v)

func _yaw() -> float:
	return fighter.rotation.y + PI

func _frame() -> Basis:
	return Basis(Vector3.UP, _yaw())

## Where a foot rests when he stands: x, z, and how far it points outward
func _home(k: String) -> Vector3:
	var p: PackedFloat32Array = library.relaxed
	var f: int = Body.FOOT_L if k == "L" else Body.FOOT_R
	return Vector3(p[f], p[f + 1], deg_to_rad(p[f + 2] - (13.0 if k == "L" else -13.0)))      # his feet are modelled 13 degrees outward

## Lowest and highest spot under a whole foot that points this way
func _under(at: Vector3, way: Vector3) -> Vector2:
	var low := 99.0
	var high := -99.0
	var aside := Vector3(way.z, 0, -way.x) * 0.045
	for q: Vector3 in [way * 0.18, way * 0.14 + aside, way * 0.14 - aside, way * 0.05 + aside, way * 0.05 - aside, way * -0.06 + aside * 0.8, way * -0.06 - aside * 0.8, way * -0.105]:
		var h: float = ground.height(at.x + q.x, at.z + q.z)
		low = minf(low, h)
		high = maxf(high, h)
	return Vector2(low, high)

## Height of the ground under a whole foot, and how it tilts (degrees, toes down). On an edge the foot lies flat on the higher side.
func _sole(at: Vector3, turn_: Basis, out: float) -> Array:
	var way := turn_ * Vector3(sin(out), 0, cos(out))
	if climbing > 0.0 or on_stairs(at) or on_stairs(at + way * 0.18):
		var u := _under(at, way)
		if u.y - u.x > 0.06 or on_stairs(at):
			return [u.y, 0.0]
	var toe: float = ground.height(at.x + way.x * 0.13, at.z + way.z * 0.13)
	var heel: float = ground.height(at.x - way.x * 0.05, at.z - way.z * 0.05)
	return [lerpf(heel, toe, 0.28), rad_to_deg(atan2(heel - toe, 0.18))]

## On stairs he sets the whole foot on a step, not on its edge: how far forward or back it has to go for that
func _onto_a_step(at: Vector3, yaw: float, from_y: float) -> float:
	var way := Vector3(sin(yaw), 0, cos(yaw))
	if climbing <= 0.0:
		return 0.0
	var best := 0.0
	var least := 99.0
	for i in 19:
		var s := (i + 1) / 2 * 0.04 * (1.0 if i % 2 == 0 else -1.0)
		var u := _under(at + way * s, way)
		var cost := maxf(u.y - u.x - 0.03, 0.0) * 5.0 + absf(s) * 0.12
		if cost < least:
			least = cost
			best = s
	return best

func on_stairs(p: Vector3) -> bool:
	return absf(ground.height(p.x, p.z) - ground.soil(p.x, p.z)) > 0.015

func _duty() -> float:                    # share of a cycle that a foot is on the ground
	return lerpf(lerpf(0.61, 0.34, running), 0.53, climbing)

func _stride() -> float:                  # metres for a whole cycle
	return lerpf(lerpf(0.80 + 0.31 * speed, 1.25 + 0.31 * speed, running), TREAD * 2.0, climbing)

## The foot rolls: heel first, flat, then over the ball. Returns how the ankle moves (forward, up) and the tilt.
func _roll(s: float) -> Array:
	var land := lerpf(-17.0, -5.0, running) * (1.0 - smoothstep(0.0, 0.16, s))
	var push := lerpf(46.0, 58.0, running) * smoothstep(lerpf(0.52, 0.30, running), 1.0, s)
	var tilt := (land + push) * effort
	var pivot := HEEL if tilt < 0.0 else BALL
	var a := deg_to_rad(tilt)
	return [pivot.y - (pivot.x * sin(a) + pivot.y * cos(a)), pivot.x - (pivot.x * cos(a) - pivot.y * sin(a)), tilt]

func _plan_steps(dt: float) -> void:
	effort = move_toward(effort, clampf(speed / 1.5, 0.0, 1.0), dt * 5.0)
	running = move_toward(running, smoothstep(2.7, 3.9, speed), dt * 3.5)
	var turn_ := _frame()
	var ahead := turn_ * Vector3.BACK
	var near := false
	for q: float in [-0.3, 0.0, 0.4, 0.8, 1.2, 1.6]:
		near = near or on_stairs(fighter.position + ahead * q)
	climbing = move_toward(climbing, 1.0 if near else 0.0, dt * 4.0)
	var duty := _duty()
	var stride_ := _stride()
	var moving := speed > 0.22
	if moving and not going:              # the foot that is further behind goes first
		var l: float = (feet.L.at - fighter.position).dot(heading)
		var r: float = (feet.R.at - fighter.position).dot(heading)
		if feet.L.swing >= 0.0:
			gait = duty + feet.L.swing * (1.0 - duty)
		elif feet.R.swing >= 0.0:
			gait = duty + feet.R.swing * (1.0 - duty) - 0.5
		else:
			gait = duty if l < r else duty - 0.5
	going = moving
	if moving:
		var strayed := 0.0                # in a sharp turn a planted foot is left behind: then he steps sooner
		for k in ["L", "R"]:
			if feet[k].swing < 0.0:
				strayed = maxf(strayed, Vector2(feet[k].at.x - fighter.position.x, feet[k].at.z - fighter.position.z).length() - duty * stride_ * 0.62)
		gait += dt * speed / stride_ * (1.0 + 9.0 * clampf(strayed, 0.0, 0.35))
	for k in ["L", "R"]:
		var f: Dictionary = feet[k]
		var side := 1.0 if k == "L" else -1.0
		var home := _home(k)
		var goal: Vector3
		var goal_yaw: float
		if moving:
			var u := fposmod(gait + (0.0 if k == "L" else 0.5), 1.0)
			if u >= duty:
				if f.swing < 0.0:
					_lift(f)
				f.swing = (u - duty) / (1.0 - duty)
			elif f.swing >= 0.0:
				_plant(f)
			f.stance = u / duty
			var left: float = (1.0 - maxf(f.swing, 0.0)) * (1.0 - duty) * stride_        # how far he still travels before it lands
			var reach := duty * stride_ * lerpf(0.42, 0.37, running)
			goal = fighter.position + ahead * (left + reach) + turn_ * Vector3(side * lerpf(0.095, 0.060, running), 0, 0)
			goal_yaw = _yaw() + side * deg_to_rad(7.0) + clampf(turning * 0.10, -0.35, 0.35)
		else:
			goal = fighter.position + turn_ * Vector3(home.x, 0, home.y)
			goal_yaw = _yaw() + home.z
			f.stance = move_toward(f.stance, 0.4, dt * 3.0)
			if f.swing >= 0.0:
				f.swing += dt / 0.27
				if f.swing >= 1.0:
					_plant(f)
			else:
				var other: Dictionary = feet["R" if k == "L" else "L"]
				var off := Vector2(goal.x - f.at.x, goal.z - f.at.z).length()
				if other.swing < 0.0 and (off > 0.09 or absf(angle_difference(f.yaw, goal_yaw)) > 0.42):
					_lift(f)
					f.swing = 0.0
		if f.swing >= 0.0:
			var w: float = clampf(f.swing, 0.0, 1.0)
			var e := smoothstep(0.0, 1.0, w)
			var way_ := Vector3(sin(goal_yaw), 0, cos(goal_yaw))
			if climbing <= 0.0 or w < 0.70 or not f.has("aim"):
				goal += way_ * _onto_a_step(goal, goal_yaw, f.from.at.y)
				f.final = goal
				f.final_yaw = goal_yaw
			else:                             # by now he has chosen his spot
				goal_yaw = f.final_yaw
			f.aim = f.final if w < 0.05 or not f.has("aim") else (f.aim as Vector3).move_toward(f.final, dt * (speed + 6.0))
			goal = f.aim
			var g := _sole(goal, turn_, goal_yaw - _yaw())
			f.goal = Vector3(goal.x, g[0], goal.z)
			f.goal_yaw = goal_yaw
			f.goal_tilt = g[1]
			var climb := clampf((f.goal.y - f.from.at.y) / 0.16, 0.0, 1.0)
			var p: Vector3 = f.from.at.lerp(f.goal, lerpf(e, smoothstep(0.16, 1.0, w), climb))       # up a step: first up, then forward
			if f.goal.y < f.from.at.y:
				p.y = lerpf(f.from.at.y, f.goal.y, lerpf(e, smoothstep(0.52, 1.0, w), clampf((f.from.at.y - f.goal.y) / 0.16, 0.0, 1.0)))
			var land := _roll(0.0)
			var up := lerpf(0.045, 0.17, running) * sin(PI * pow(w, 0.8)) * maxf(effort, 0.75)
			f.roll = [lerpf(f.from.roll[0], land[0], e), lerpf(f.from.roll[1], land[1], e) + up, lerpf(f.from.roll[2], land[2], e) + lerpf(6.0, 42.0, running) * sin(PI * pow(w, 0.75)) * effort]
			# Toes and heel pass over the edge of a step, never through it
			var bend := deg_to_rad(f.roll[2] + lerpf(f.from.tilt, g[1], e))
			var way := Vector3(sin(goal_yaw), 0, cos(goal_yaw))
			var short := 0.0
			for q: Array in [[0.145, 0.0], [0.145, 0.07], [0.145, 0.15], [-0.055, 0.0], [-0.09, 0.0], [-0.09, -0.05]]:
				var z: float = f.roll[0] - 0.075 * sin(bend) + q[0] * cos(bend) + q[1]
				var y: float = p.y + f.roll[1] + 0.085 - 0.075 * cos(bend) - q[0] * sin(bend)
				short = maxf(short, ground.height(p.x + way.x * z, p.z + way.z * z) + 0.008 - y)
			f.clear = move_toward(f.get("clear", 0.0) if w > 0.0 else 0.0, short * (1.0 - smoothstep(0.95, 1.0, w)), dt * 7.0)
			p.y += f.clear
			f.now = p
			f.yaw_now = lerp_angle(f.from.yaw, goal_yaw, e)
			f.tilt = lerpf(f.from.tilt, g[1], e)
		else:
			f.roll = _roll(f.stance)
			f.now = f.at
			f.yaw_now = f.yaw
	ride = lerpf(ride, (feet.L.now.y + feet.R.now.y) * 0.5, 1.0 - exp(-dt * lerpf(10.0, 13.0, climbing)))
	ride = clampf(ride, minf(feet.L.now.y, feet.R.now.y), maxf(feet.L.now.y, feet.R.now.y) + 0.05)

func _lift(f: Dictionary) -> void:
	f.from = {"at": f.at, "yaw": f.yaw, "tilt": f.tilt, "roll": f.roll.duplicate()}

func _plant(f: Dictionary) -> void:
	f.clear = 0.0
	f.swing = -1.0
	if f.has("aim"):
		var g := _sole(f.aim, _frame(), f.final_yaw - _yaw())
		f.goal = Vector3(f.aim.x, g[0], f.aim.z)
		f.goal_tilt = g[1]
	f.at = f.goal
	f.yaw = f.goal_yaw
	f.tilt = f.goal_tilt

## Called with the pose of the moment, just before the bones are placed
func _adjust(v: PackedFloat32Array) -> void:
	if not roaming:
		if letting_go > 0.0 and last_pose.size() == v.size():
			letting_go -= step_dt
			var k := smoothstep(0.0, 1.0, 1.0 - letting_go / RELEASE)
			var m := Body.mix_pose(last_pose, v, k)
			for i in v.size():
				v[i] = m[i]
		return
	var back := _frame().inverse()
	var swing := cos(gait * TAU) * effort                 # 1 when his left foot is in front
	var beat := cos((gait - _duty() * 0.5) * TAU * 2.0) * effort      # 1 when a leg is straight under him
	var run := running * effort
	# --- body ---
	v[Body.HYAW] = lerpf(v[Body.HYAW], 0.0, effort) - swing * lerpf(6.5, 9.0, run)
	v[Body.TWIST] = lerpf(v[Body.TWIST], 0.0, effort) + swing * lerpf(12.0, 21.0, run)
	v[Body.LEAN] += effort * lerpf(3.0, 13.0, run) + beat * lerpf(0.8, -1.5, run)
	v[Body.ROLL] += clampf(-turning * speed * 0.9, -9.0, 9.0) + cos((gait - _duty() * 0.5) * TAU) * 1.6 * effort
	v[Body.LOOK] = lerpf(v[Body.LOOK], clampf(rad_to_deg(turning) * 0.10, -22.0, 22.0), effort)
	v[Body.NOD] += effort * lerpf(1.0, 3.0, run) - beat * 0.8
	v[Body.HIP] += cos((gait - _duty() * 0.5) * TAU) * lerpf(0.022, 0.010, run) * effort
	v[Body.HIP + 1] += (ride - fighter.position.y) + beat * lerpf(0.014, -0.034, run) - effort * lerpf(0.020, 0.055, run)
	v[Body.HIP + 2] += run * 0.02
	# --- arms: the right one swings, the left one keeps the scabbard still ---
	v[Body.RIGHT + 2] += swing * lerpf(0.15, 0.20, run) + run * 0.13 + effort * 0.02
	v[Body.RIGHT + 1] += absf(swing) * 0.025 + run * (0.15 + 0.06 * swing)
	v[Body.RIGHT] += run * 0.02 - effort * 0.015
	if effort > 0.01:
		var bent := Body.get_q(v, Body.RIGHT_Q)
		var walk_hand := Body.frame(Vector3(-0.06, -1.0, 0.24 + swing * 0.32), Vector3(0.22, 0.2, 1.0))
		var run_hand := Body.frame(Vector3(0.10, -0.22 + 0.45 * swing, 1.0), Vector3(0.25, 1.0, 0.1))
		var want := walk_hand.slerp(run_hand, run)
		Body._put_q(v, Body.RIGHT_Q, bent.slerp(want, effort))
	v[Body.LEFT + 2] -= swing * 0.018
	v[Body.LEFT + 1] += run * 0.02
	# --- feet: from the world into his own directions ---
	var hip := Vector3(v[Body.HIP], 0, v[Body.HIP + 2])
	var highest := 9.0
	for k in ["L", "R"]:
		var f: Dictionary = feet[k]
		var i: int = Body.FOOT_L if k == "L" else Body.FOOT_R
		var at: Vector3 = back * (f.now - fighter.position)
		var yaw: float = angle_difference(_yaw(), f.yaw_now)
		var tilt := deg_to_rad(f.tilt)
		at += Vector3(sin(yaw), 0, cos(yaw)) * (f.roll[0] + 0.0)
		v[i] = at.x
		v[i + 1] = at.z
		v[i + 2] = rad_to_deg(yaw) + (13.0 if k == "L" else -13.0)
		v[i + 3] = at.y + f.roll[1] + absf(sin(tilt)) * 0.02
		v[i + 4] = f.roll[2] + f.tilt
		# A leg can only be so long: the hips come down until both feet reach the ground
		var th: int = body.id["thigh" + k]
		var joint: Vector3 = body.rest[body.id.hips] + Body.turn(v[Body.HYAW], v[Body.HPITCH], 0) * (body.rest[th] - body.rest[body.id.hips]) + hip
		var leg: float = (body.rest[body.id["shin" + k]] - body.rest[th]).length() + (body.rest[body.id["foot" + k]] - body.rest[body.id["shin" + k]]).length()
		var flat := Vector2(at.x - joint.x, at.z - joint.z).length()
		var top := 0.085 + v[i + 3] + sqrt(maxf(leg * leg * 0.988 - flat * flat, 0.05)) - joint.y
		if f.swing >= 0.0:
			top += 0.10 * (1.0 - smoothstep(0.55, 1.0, f.swing))
		else:                             # on stairs the lower foot leaves early instead of pulling him down
			top += 0.025 * smoothstep(0.70, 1.0, f.stance) * climbing
		highest = minf(highest, top)
	v[Body.HIP + 1] = minf(v[Body.HIP + 1], maxf(highest, ride - fighter.position.y - 0.48))
	last_pose = v.duplicate()
