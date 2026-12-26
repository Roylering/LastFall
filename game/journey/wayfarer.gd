extends "res://scripts/ronin_model.gd"
## The ronin on the road. Walks and runs with long strides, and every planted foot stays exactly where it was put,
## also on slopes and stairs. The moment the duel begins he moves exactly as ronin_model.gd says.

const WayBody = preload("res://journey/wayfarer_body.gd")
const BALL := Vector2(-0.075, 0.095)      # under the ankle: height, forward. He rolls over this at the end of a step
const HEEL := Vector2(-0.075, -0.050)
const TREAD := 0.78                       # depth of a laid step: one walking step; running he takes two
const GRADE := 0.25                       # how steep the stairs are
const LEASH := Vector3(0.235, 0.30, 0.30)  # how far a planted foot may be from its place under him: aside, turned (radians), along
const LEASH_BEHIND := 0.20                # ... and behind it
const RUSH := 8.0                         # how briskly he leans into a sprint and comes out of it
const RELEASE := 0.35                     # seconds to pass from the road stance to the fighting stance

signal stepped(foot: String, at: Vector3, run: float, on_stairs: bool)      # a foot comes down on the road

var roaming := false
var ground: Node3D                        # the world: knows how high the ground is
var quickness := 1.0                      # how quick his armor lets him be
var speed := 0.0                          # metres per second, set by the traveller
var heading := Vector3.FORWARD            # the way he goes
var turning := 0.0                        # radians per second
var gait := 0.0                           # one full cycle (two steps) = 1
var effort := 0.0                         # 0 = standing, 1 = walking
var running := 0.0                        # 0 = walking, 1 = running
var ride := 0.0                           # smooth height of his body
var going := false                         # is he taking steps?
var haste := 0.0                          # 0 to 1: the next step comes sooner
var sink := 0.0                           # how far the hips come down when a leg is too short
var sinking := 0.0
var making_room := 0.0                    # 0 to 1: he turns right, the right arm swings wider
var falling := 0.0                        # metres the ground drops before his next step
var settled := 0.0                        # metres his body has settled toward the step he stands on
var lag := Vector3.ZERO                   # his weight, still over the feet while he turns
var pull := 0.0                           # how hard he speeds up (m/s2), smoothed: he leans into it
var last_speed := 0.0
var climbing := 0.0                       # 1 = on stairs
var rising := 0.0                         # the same with its direction: 1 = up, -1 = down
var in_step := 0.0                        # metres his feet had to reach further to find a tread: a little slower and he falls in with the stairs
var steps_near := false                   # laid steps under or before him: his feet choose their spot
var feet := {}
var winded := 0.0                         # 0 = fresh, 1 = out of breath: his chest works, his mouth opens (set by journey.gd)
var heave := 0.0
var bank := 0.0                           # degrees he leans into a curve
var rush := 0.0                           # 0 = upright, 1 = he throws himself forward into the sprint; comes and goes softer than his feet
var rushing := 0.0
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
	set_process(false)                    # journey.gd poses him, right after it has moved him
	letting_go = 0.0
	speed = 0.0
	effort = 0.0
	running = 0.0
	rush = 0.0
	rushing = 0.0
	bank = 0.0
	rising = 0.0
	climbing = 0.0
	going = false
	haste = 0.0
	sink = 0.0
	sinking = 0.0
	lag = Vector3.ZERO
	settled = 0.0
	falling = 0.0
	making_room = 0.0
	pull = 0.0
	last_speed = 0.0
	turning = 0.0
	last_pos = fighter.position
	var turn_ := _frame()
	for k in ["L", "R"]:
		var home := _home(k)
		var at: Vector3 = fighter.position + turn_ * Vector3(home.x, 0, home.y)
		var g := _sole(at, turn_, home.z)
		feet[k] = {"at": Vector3(at.x, g[0], at.z), "yaw": _yaw() + home.z, "tilt": g[1], "swing": -1.0, "from": {}, "roll": [0.0, 0.0, 0.0], "now": Vector3.ZERO, "yaw_now": 0.0, "stance": 0.5, "pull": 0.0, "off": Vector3.ZERO}
	ride = ground.slope(fighter.position.x, fighter.position.z)

func stop_roaming() -> void:
	if roaming:
		roaming = false
		winded = 0.0
		if story_face == "worn":
			express("")
		set_process(true)
		letting_go = RELEASE

func _apply_pose(dt: float) -> void:
	step_dt = dt
	if roaming:
		pull = lerpf(pull, (speed - last_speed) / maxf(dt, 0.0001), 1.0 - exp(-dt * 9.0))
		last_speed = speed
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
func _under(at: Vector3, way: Vector3, spare := 0.0) -> Vector2:
	var low := 99.0
	var high := -99.0
	var aside := Vector3(way.z, 0, -way.x) * 0.045
	for q: Vector3 in [way * (0.18 + spare), way * 0.14 + aside, way * 0.14 - aside, way * 0.05 + aside, way * 0.05 - aside, way * -0.06 + aside * 0.8, way * -0.06 - aside * 0.8, way * (-0.12 - spare)]:
		var h: float = ground.height(at.x + q.x, at.z + q.z)
		low = minf(low, h)
		high = maxf(high, h)
	return Vector2(low, high)

## Height of the ground under a whole foot, and how it tilts (degrees, toes down). On an edge the foot lies flat on the higher side.
func _sole(at: Vector3, turn_: Basis, out: float) -> Array:
	var way := turn_ * Vector3(sin(out), 0, cos(out))
	if steps_near or on_stairs(at) or on_stairs(at + way * 0.18):
		var u := _under(at, way)
		if u.y - u.x > 0.06 or on_stairs(at):
			return [u.y, 0.0]
	var toe: float = ground.height(at.x + way.x * 0.13, at.z + way.z * 0.13)
	var heel: float = ground.height(at.x - way.x * 0.05, at.z - way.z * 0.05)
	return [lerpf(heel, toe, 0.28), rad_to_deg(atan2(heel - toe, 0.18))]

## On stairs he sets the whole foot on a step, not on its edge: how far forward or back it has to go for that
func _onto_a_step(at: Vector3, yaw: float, from_y: float) -> float:
	var way := Vector3(sin(yaw), 0, cos(yaw))
	if not steps_near:
		return 0.0
	var best := 0.0
	var least := 99.0
	for i in 19:
		var s := (i + 1) / 2 * 0.04 * (1.0 if i % 2 == 0 else -1.0)
		var u := _under(at + way * s, way, 0.035)
		# going down better a short step than a long one, going up better a long one: so no leg is left hanging
		var cost := maxf(u.y - u.x - 0.03, 0.0) * 5.0 + absf(s) * (0.30 if (s > 0.0) != (rising > 0.02) else 0.12)
		if cost < least:
			least = cost
			best = s
	return best

func on_stairs(p: Vector3) -> bool:
	return absf(ground.height(p.x, p.z) - ground.soil(p.x, p.z)) > 0.015

# --- The gait: how often, how long, how high. Numbers from real people of his size (docs/Movement_plan.md) ---

func _duty() -> float:                    # share of a cycle that a foot is on the ground; under 0.5 he flies for a moment
	return lerpf(lerpf(0.585, 0.29, running), lerpf(0.565, 0.28, running), climbing)

func _rate() -> float:                    # cycles (two steps) a second
	var level := lerpf(0.62 + 0.27 * speed, 1.18 + 0.047 * speed, running)
	return lerpf(level, maxf(speed, 0.7) / (TREAD * lerpf(2.0, 4.0, smoothstep(0.35, 0.65, running))), climbing)

## How quickly he steps right now. In a turn on the spot he needs quick small steps; a foot at the end of its leash hurries him too.
func _beat() -> float:
	return maxf(_rate(), lerpf(1.55, 0.0, clampf(speed / 1.2, 0.0, 1.0))) * (1.0 + haste * lerpf(1.3, 0.35, running)) * (1.0 - 0.9 * in_step)

func _stride() -> float:                  # metres for a whole cycle: quicker steps are shorter
	return speed / _beat()

func _reach() -> float:                   # how much of the ground contact lies in front of him
	return lerpf(0.36, 0.36, running) + (0.09 * rising if rising > 0.0 else 0.12 * rising)

## Where the ankle is in the course of a step, forward of his middle. On the ground it goes back as fast as he goes forward;
## in the air it leaves and arrives at that same speed, so there is no jerk.
func _path(u: float, duty: float, stride_: float) -> float:
	var length := duty * stride_
	var front := _reach() * length
	if u < duty:
		return front - stride_ * u
	var w := (u - duty) / (1.0 - duty)
	var push := -stride_ * (1.0 - duty)
	var w2 := w * w
	var w3 := w2 * w
	return (2.0 * w3 - 3.0 * w2 + 1.0) * (front - length) + (w3 - 2.0 * w2 + w) * push * lerpf(0.8, 0.42, running) + (3.0 * w2 - 2.0 * w3) * front + (w3 - w2) * push * lerpf(1.0, 0.75, running)

## The foot rolls: heel first, flat, then over the ball. Returns how the ankle moves (forward, up) and the tilt.
func _roll(s: float) -> Array:
	# On level ground the heel comes first, up a stair the whole foot, down a stair the ball
	var first := lerpf(-17.0, -6.0, running)
	first = lerpf(first, -3.0, rising) if rising > 0.0 else lerpf(first, 24.0, -rising)
	var land := first * (1.0 - smoothstep(0.0, 0.18, s))
	var push := lerpf(50.0, 60.0, running) * smoothstep(lerpf(0.50, 0.30, running), 1.0, s)
	return _rolled((land + push) * effort)

func _rolled(tilt: float) -> Array:
	var pivot := HEEL if tilt < 0.0 else BALL
	var a := deg_to_rad(tilt)
	return [pivot.y - (pivot.x * sin(a) + pivot.y * cos(a)), pivot.x - (pivot.x * cos(a) - pivot.y * sin(a)), tilt]

func _plan_steps(dt: float) -> void:
	effort = lerpf(effort, clampf(speed / 1.35, 0.0, 1.0), 1.0 - exp(-dt * 14.0))
	running = lerpf(running, smoothstep(2.0 * quickness, 3.7 * quickness, speed), 1.0 - exp(-dt * 12.0))
	var turn_ := _frame()
	var ahead := turn_ * Vector3.BACK
	var back := turn_.inverse()
	steps_near = false
	for q: float in [-0.5, 0.0, 0.5, 1.0, 1.5, 2.0]:
		steps_near = steps_near or on_stairs(fighter.position + ahead * q)
	var here := fighter.position + ahead * 0.12
	var grade := 0.0
	if steps_near:
		grade = clampf((ground.slope(here.x + ahead.x * 0.45, here.z + ahead.z * 0.45) - ground.slope(here.x - ahead.x * 0.45, here.z - ahead.z * 0.45)) / 0.9 / GRADE, -1.0, 1.0)
	rising = lerpf(rising, grade, 1.0 - exp(-dt * 10.0))
	climbing = absf(rising)
	if not steps_near:
		in_step = lerpf(in_step, 0.0, 1.0 - exp(-dt * 8.0))
	var duty := _duty()
	var stride_ := _stride()
	var moving := speed > 0.14 or absf(turning) > 0.9
	var in_air := ""
	for k in ["L", "R"]:
		if feet[k].swing >= 0.0:
			in_air = k
	# --- does he need a step? ---
	if not going:
		var first := ""
		if in_air != "":
			first = in_air
		else:
			var need := {}
			for k in ["L", "R"]:
				var e := _off_spot(k, back, duty, stride_)
				need[k] = maxf(Vector2(e.x, e.z).length() / 0.085, absf(e.y) / 0.40)
				if moving:                # setting off: the foot that is further behind; turning: the one that is more in the way
					need[k] = 2.0 + need[k] * 0.2 - (feet[k].at - fighter.position).dot(ahead)
			first = "L" if need.L >= need.R else "R"
			if need[first] > 1.0:
				gait = duty - (0.0 if first == "L" else 0.5)
			else:
				first = ""
		going = first != ""
	elif not moving and in_air == "":
		going = false                     # both feet are down: he stands
	if going:
		var pulled := clampf((absf(turning) - 2.0) / 3.0, 0.0, 1.0)      # a sharp turn, or a foot at the end of its leash: the next step comes sooner
		for k in ["L", "R"]:
			pulled = maxf(pulled, feet[k].get("pull", 0.0))
		haste = lerpf(haste, pulled, 1.0 - exp(-dt * (22.0 if pulled > haste else 10.0)))
		gait += dt * _beat()
	else:
		haste = lerpf(haste, 0.0, 1.0 - exp(-dt * 12.0))
	for k in ["L", "R"]:
		_one_foot(k, dt, turn_, back, ahead, duty, stride_)
	# The ground his body rides on: the mean over the length of a step, so nothing small shakes him
	var ground_ := 0.0
	for i in 7:
		ground_ += ground.slope(fighter.position.x + ahead.x * (i - 3) * 0.13, fighter.position.z + ahead.z * (i - 3) * 0.13) / 7.0
	# Where he stops on a stair, his body settles over the step he stands on
	var stood: float = (feet.L.now.y + feet.R.now.y) * 0.5 - ground_
	var drop: float = ground_ - ground.slope(fighter.position.x + ahead.x * 0.42, fighter.position.z + ahead.z * 0.42)
	falling = lerpf(falling, clampf(drop, 0.0, 0.10) * (1.0 - climbing) * effort, 1.0 - exp(-dt * 9.0))
	settled = lerpf(settled, stood * (1.0 - smoothstep(0.0, 0.5, effort)) if steps_near else 0.0, 1.0 - exp(-dt * 6.0))
	ride = ground_ + settled - falling * 0.8 * minf(pow(quickness, 3.0), 1.0)      # downhill the leading foot lands lower: he goes a little lower too

## The place of a foot in his own directions, if nothing held it: x, turn, z
func _place_of(k: String, u: float, duty: float, stride_: float) -> Vector3:
	var side := 1.0 if k == "L" else -1.0
	var home := _home(k)
	return Vector3(lerpf(home.x, side * lerpf(0.094, 0.068, running), effort), lerpf(home.z, side * deg_to_rad(6.0), effort), home.y * (1.0 - effort) + _path(u, duty, stride_))

func _phase(k: String) -> float:
	return fposmod(gait + (0.0 if k == "L" else 0.5), 1.0)

func _off_spot(k: String, back: Basis, duty: float, stride_: float) -> Vector3:
	var f: Dictionary = feet[k]
	var here: Vector3 = back * (f.at - fighter.position)
	var want := _place_of(k, minf(_phase(k), duty - 0.001) if going else duty * _reach(), duty, stride_)
	return Vector3(here.x - want.x, angle_difference(want.y, angle_difference(_yaw(), f.yaw)), here.z - want.z)

func _one_foot(k: String, dt: float, turn_: Basis, back: Basis, ahead: Vector3, duty: float, stride_: float) -> void:
	var f: Dictionary = feet[k]
	var u := _phase(k)
	if going:
		if u >= duty:
			if f.swing < 0.0:
				_lift(k, back, duty, stride_)
			f.swing = (u - duty) / (1.0 - duty)
		elif f.swing >= 0.0:              # it came down between two pictures: exactly where, says its path
			var p := _place_of(k, u, duty, stride_)
			var o: Vector3 = f.get("land", Vector3.ZERO)
			_plant(f, fighter.position + turn_ * Vector3(p.x + o.x, 0, p.z + o.z), _yaw() + p.y + o.y)
	f.stance = u / duty if going and f.swing < 0.0 else move_toward(f.stance, 0.3, dt * 3.0)
	if f.swing < 0.0:
		# --- on the ground: it stays where it is, but on a leash. At the end of it the foot turns on its ball ---
		var e := _off_spot(k, back, duty, stride_)
		var fast := clampf(maxf(running, absf(pull) / 6.0), 0.0, 1.0)
		var behind := LEASH_BEHIND + 0.15 * fast * (1.0 - climbing) - 0.06 * climbing
		var most := Vector3(LEASH.x, LEASH.y, maxf(LEASH.z + 0.24 * fast, f.get("set_out", 0.0) + 0.12))
		behind = maxf(behind, f.get("set_out", 0.0) + 0.06)
		var about := climbing * smoothstep(1.7, 4.0, absf(turning)) * (1.0 - running)      # turning round on a stair he pivots over the foot he just set down
		most += Vector3(0.16, 0.0, 0.10) * about
		behind += 0.10 * about
		var held := Vector3(clampf(e.x, -most.x, most.x), clampf(e.y, -most.y, most.y), clampf(e.z, -behind, most.z))
		f.pull = clampf(maxf(absf(e.y) / most.y - 0.55, maxf(absf(e.x) / most.x, maxf(e.z / most.z, -e.z / behind)) - 0.6) * 2.2, 0.0, 1.0) if going else 0.0
		if held != e:
			var way := Vector3(sin(f.yaw), 0, cos(f.yaw))
			var ball: Vector3 = f.at + way * BALL.y
			f.yaw = wrapf(f.yaw + held.y - e.y, -PI, PI)
			var at: Vector3 = ball - Vector3(sin(f.yaw), 0, cos(f.yaw)) * BALL.y
			f.at = Vector3(at.x, f.at.y, at.z)
			e = _off_spot(k, back, duty, stride_)
			f.at += turn_ * Vector3(clampf(e.x, -most.x, most.x) - e.x, 0, clampf(e.z, -behind, most.z) - e.z)
			var g := _sole(f.at, turn_, f.yaw - _yaw())
			f.at.y = g[0]
			f.tilt = g[1]
		f.roll = _roll(f.stance)
		f.now = f.at
		f.yaw_now = f.yaw
		return
	# --- in the air: it follows his body, and what it was off its place fades away ---
	var w: float = clampf(f.swing, 0.0, 1.0)
	var e := smoothstep(0.0, 1.0, w)
	var lead := clampf(turning * duty / _beat() * 0.45, -0.40, 0.40)      # in a curve it lands turned into the curve
	var place := _place_of(k, u, duty, stride_)
	var land_ := _place_of(k, 0.0, duty, stride_)
	var left := (1.0 - w) * (1.0 - duty) * stride_                                    # how far he still goes before it lands
	var goal: Vector3 = fighter.position + turn_ * Vector3(land_.x, 0, land_.z + left)
	var goal_yaw: float = _yaw() + land_.y + lead
	var shift := 0.0
	if steps_near:
		var way_ := Vector3(sin(goal_yaw), 0, cos(goal_yaw))
		if w < 0.84 or not f.has("shift"):
			f.shift_to = _onto_a_step(goal, goal_yaw, f.from.at.y)
		f.shift = f.shift_to if w < 0.05 or not f.has("shift") else move_toward(f.shift, f.shift_to, dt * 4.0)
		shift = f.shift
		in_step = lerpf(in_step, clampf(f.shift_to, -0.22, 0.22) * climbing, 1.0 - exp(-dt * 6.0))
		goal += way_ * shift
	else:
		f.erase("shift")
	f.land = Vector3(0, lead, shift)
	var off: Vector3 = f.off.lerp(f.land, e)
	var here: Vector3 = fighter.position + turn_ * Vector3(place.x + off.x, 0, place.z + off.z)
	var yaw_: float = _yaw() + place.y + off.y
	var g := _sole(goal, turn_, goal_yaw - _yaw())
	f.goal = Vector3(goal.x, g[0], goal.z)
	f.goal_tilt = g[1]
	var climb := clampf((f.goal.y - f.from.at.y) / 0.16, 0.0, 1.0)
	here.y = lerpf(f.from.at.y, f.goal.y, lerpf(e, smoothstep(0.10, 0.80, w), climb))
	if f.goal.y < f.from.at.y:
		here.y = lerpf(f.from.at.y, f.goal.y, lerpf(e, smoothstep(lerpf(0.45, 0.22, running), 1.0, w), clampf((f.from.at.y - f.goal.y) / 0.16, 0.0, 1.0)))
	var land := _roll(0.0)
	var small := clampf(effort + 0.45, 0.0, 1.0)
	var up := lerpf(0.030, 0.20 - 0.14 * maxf(-rising, 0.0), running) * pow(sin(PI * pow(w, 0.80)), 1.5) * small
	var kick := lerpf(14.0, 34.0 - 16.0 * maxf(-rising, 0.0), running) * sin(PI * pow(w, 0.62)) * maxf(effort, 0.35)
	f.roll = [lerpf(f.from.roll[0], land[0], e), lerpf(f.from.roll[1], land[1], e) + up, lerpf(f.from.roll[2], land[2], smoothstep(0.0, 0.92, w)) + kick * (1.0 - smoothstep(0.75, 1.0, w))]
	# Toes and heel pass over the edge of a step, never through it
	var bend := deg_to_rad(f.roll[2] + lerpf(f.from.tilt, g[1], e))
	var way := Vector3(sin(yaw_), 0, cos(yaw_))
	var short := 0.0
	for q: Array in [[0.145, 0.0], [0.145, 0.07], [0.145, 0.15], [-0.055, 0.0], [-0.09, 0.0], [-0.09, -0.05]]:
		var z: float = f.roll[0] - 0.075 * sin(bend) + q[0] * cos(bend) + q[1]
		var y: float = here.y + f.roll[1] + 0.085 - 0.075 * cos(bend) - q[0] * sin(bend)
		short = maxf(short, ground.height(here.x + way.x * z, here.z + way.z * z) + 0.008 - y)
	f.clear = move_toward(f.get("clear", 0.0) if w > 0.0 else 0.0, short * (1.0 - smoothstep(0.95, 1.0, w)), dt * 7.0)
	here.y += f.clear
	f.now = here
	f.yaw_now = yaw_
	f.tilt = lerpf(f.from.tilt, g[1], e)

func _lift(k: String, back: Basis, duty: float, stride_: float) -> void:
	var f: Dictionary = feet[k]
	f.off = _off_spot(k, back, duty, stride_)
	f.from = {"at": f.at, "yaw": f.yaw, "tilt": f.tilt, "roll": f.roll.duplicate()}
	f.erase("shift")

func _plant(f: Dictionary, at: Vector3, yaw: float) -> void:
	f.clear = 0.0
	f.swing = -1.0
	f.pull = 0.0
	f.set_out = absf((f.get("land", Vector3.ZERO) as Vector3).z)      # he put it there on purpose, to meet a tread: no tug on the leash
	f.yaw = wrapf(yaw, -PI, PI)
	var g := _sole(at, _frame(), f.yaw - _yaw())
	f.at = Vector3(at.x, g[0], at.z)
	f.tilt = g[1]
	stepped.emit("L" if f == feet.get("L") else "R", f.at, running, on_stairs(f.at))

## Called with the pose of the moment, just before the bones are placed
func _adjust(v: PackedFloat32Array) -> void:
	# The scabbard has a little weight on the road; it fades while he takes his fighting stance
	body.scabbard_lag = lerpf(1.0, 1.0 - exp(-step_dt * 26.0), 1.0 if roaming else clampf(letting_go / RELEASE, 0.0, 1.0))
	if not roaming:
		if letting_go > 0.0 and last_pose.size() == v.size():
			letting_go -= step_dt
			var k := smoothstep(0.0, 1.0, 1.0 - letting_go / RELEASE)
			var m := Body.mix_pose(last_pose, v, k)
			for i in v.size():
				v[i] = m[i]
		return
	var back := _frame().inverse()
	var swing := cos(gait * TAU + 0.35 * running) * effort                 # 1 when his left foot is in front
	var beat := cos((gait - _duty() * 0.5) * TAU * 2.0) * effort      # 1 when a leg is straight under him
	var run := running * effort
	# --- body ---
	bank = lerpf(bank, clampf(-turning * speed * 0.8, -9.0, 9.0), 1.0 - exp(-step_dt * 9.0))
	# Sprinting he leans from the ankles up: hips ahead of the feet, pelvis tipped, back following, eyes on the road
	var want := run * lerpf(0.35, 1.0, smoothstep(3.7, 4.7, speed / quickness)) * lerpf(1.0, 0.72, heft) * (1.0 - 0.35 * maxf(-rising, 0.0))
	var chase := rushing + RUSH * (rush - want)
	var ease_ := exp(-RUSH * step_dt)
	rush = want + (rush - want + chase * step_dt) * ease_
	rushing = (rushing - RUSH * chase * step_dt) * ease_
	v[Body.HPITCH] += 7.0 * rush
	heave = fmod(heave + step_dt * lerpf(3.0, 5.6, winded), TAU)
	var gasp := winded * (1.0 - run)                  # while he runs the stride hides it
	v[Body.LEAN] += gasp * (3.0 + 1.8 * sin(heave))
	v[Body.NOD] += gasp * (2.0 - 1.4 * sin(heave - 0.8))
	v[Body.HIP + 1] += gasp * 0.005 * sin(heave)
	if story_face in ["", "worn"]:                    # an expression of the story wins
		express("worn" if winded > 0.55 or (winded > 0.2 and story_face == "worn") else "")
	v[Body.HYAW] = lerpf(v[Body.HYAW], 0.0, effort) - swing * lerpf(6.0, 9.0, run)
	v[Body.TWIST] = lerpf(v[Body.TWIST], 0.0, effort) + swing * lerpf(11.0, 20.0, run)
	v[Body.LEAN] += effort * (lerpf(2.0, 15.0, run) + 6.0 * rush + lerpf(6.0, 4.0, run) * maxf(rising, 0.0) - 2.0 * maxf(-rising, 0.0)) + clampf(pull * 0.9, -7.0, 7.0) - beat * lerpf(-0.6, 1.2, run)
	v[Body.ROLL] += bank + cos((gait - _duty() * 0.5) * TAU) * 1.5 * effort
	v[Body.LOOK] = lerpf(v[Body.LOOK], clampf(rad_to_deg(turning) * 0.08, -20.0, 20.0), effort)
	v[Body.NOD] += effort * lerpf(0.5, -3.0, run) - beat * 0.6
	v[Body.HIP] += cos((gait - _duty() * 0.5) * TAU) * lerpf(0.017, 0.010, run) * effort
	v[Body.HIP + 1] += (ride - fighter.position.y) + beat * lerpf(0.0195, -0.038, run) * (1.0 - 0.45 * climbing) - effort * (lerpf(0.004, 0.045, run) + climbing * 0.028)
	v[Body.HIP + 2] += run * 0.03 + rush * 0.04
	# When his feet are held back in a turn, the hips stay over them for a moment: his weight moves last
	var behind := Vector3.ZERO
	for k in ["L", "R"]:
		if feet[k].swing < 0.0 and going:
			var e := _off_spot(k, back, _duty(), _stride())
			behind += Vector3(e.x, 0, e.z) * 0.5
	lag = lag.lerp(behind.limit_length(0.22) * 0.9, 1.0 - exp(-step_dt * 12.0))
	v[Body.HIP] += lag.x
	v[Body.HIP + 2] += lag.z
	# --- arms: the right one swings from the shoulder, the left one keeps the scabbard still ---
	if effort > 0.001:
		_swing_arm(v, run)
	v[Body.LEFT + 2] -= swing * 0.018
	v[Body.LEFT + 1] += run * 0.02
	# --- feet: from the world into his own directions ---
	var need := 0.0
	for k in ["L", "R"]:
		var f: Dictionary = feet[k]
		var i: int = Body.FOOT_L if k == "L" else Body.FOOT_R
		var at: Vector3 = back * (f.now - fighter.position)
		var yaw: float = angle_difference(_yaw(), f.yaw_now)
		var way := Vector3(sin(yaw), 0, cos(yaw))
		var joint := _hip_joint(v, k)
		var leg := _leg_length(k) * 0.992
		var roll: Array = f.roll
		# A leg that is too short for the step lifts its heel, as everybody does; the hips do not drop for it
		var reach := _short_by(at, way, roll, f.tilt, joint, leg)
		f.loose = 0.0                     # it has let go of the ground, a moment before its step
		if f.swing >= 0.0:                # in the air it is simply held as low as the leg allows
			if reach > 0.0:
				roll = [roll[0], roll[1] + reach, roll[2]]
				reach *= smoothstep(0.85, 1.0, f.swing)
		elif reach > 0.0 and roll[2] > -1.0:
			for n in 16:
				roll = _rolled(roll[2] + 2.0)
				reach = _short_by(at, way, roll, f.tilt, joint, leg)
				if reach <= 0.0 or roll[2] > 76.0:
					break
			if reach > 0.0:               # at the very end of a step the foot lets go a moment earlier, rather than pull him down
				var go := smoothstep(0.62, 0.86, f.stance) * maxf(maxf(climbing, running), 0.8)
				roll = [roll[0], roll[1] + reach * go, roll[2]]
				f.loose = reach * go
				reach *= 1.0 - go
		need = maxf(need, reach)
		at += way * roll[0]
		v[i] = at.x
		v[i + 1] = at.z
		v[i + 2] = rad_to_deg(yaw) + (13.0 if k == "L" else -13.0)
		v[i + 3] = at.y + roll[1] + absf(sin(deg_to_rad(f.tilt))) * 0.02
		v[i + 4] = roll[2] + f.tilt
	# What is still missing the hips give, softly
	var stiff := 24.0 if need > sink else 13.0
	var c := sinking + stiff * (sink - need)
	var fade := exp(-stiff * step_dt)
	sink = need + (sink - need + c * step_dt) * fade
	sinking = (sinking - stiff * c * step_dt) * fade
	v[Body.HIP + 1] -= sink
	last_pose = v.duplicate()

## The right arm, joint by joint: the upper arm swings with the left leg, the elbow follows a little later, the hand last.
## Walking it hangs and swings loosely; running the elbow is bent and goes back past his back, the fist comes up to his chest.
func _swing_arm(v: PackedFloat32Array, run: float) -> void:
	var beat := gait * TAU + 0.45 * run        # running, the legs turn round a little before the foot lands
	var hard := lerpf(1.0, 0.85, climbing) * clampf(lerpf(speed / 1.5, 1.0, run), 0.35, 1.0) * lerpf(1.0, 0.82, heft)      # slow steps and heavy sleeves, small swing
	var upper := deg_to_rad(lerpf(4.0, -13.0, run) + lerpf(17.0, 38.0, run) * hard * cos(beat - 0.10))
	var front := (1.0 + cos(beat - 0.10)) * 0.5                                                   # 1 = far in front, 0 = far behind
	var passing := sin(beat - 0.10) * sin(beat - 0.10)                                           # 1 = beside his hip: there the fist goes a little higher and outside, clear of coat and knee
	var bend := deg_to_rad(lerpf(19.0, 95.0, run) + lerpf(8.0, 9.0, run) * hard * cos(beat - lerpf(0.55, 0.35, run)) + run * 9.0 * passing)
	var aside := deg_to_rad(lerpf(17.0 - 2.0 * front, 18.0 - 6.0 * front + 1.5 * passing, run))
	var inward := lerpf(-0.20 + 0.20 * front, -0.24 + 0.52 * front * front, run)                  # in front the fist comes toward the middle
	making_room = lerpf(making_room, clampf(-turning / 4.0, 0.0, 1.0), 1.0 - exp(-step_dt * 14.0))
	var right := making_room                                                 # turning right, his hip comes toward the hand: a little more room
	aside += deg_to_rad(9.0) * right
	inward -= 0.16 * right
	var wide: float = body.fit.get("wide", 0.0) * lerpf(1.0, 0.90, run)          # wide plates at his hips: the whole swing goes past outside them
	aside += deg_to_rad(wide)
	inward -= 0.022 * wide * (1.0 - run)
	var a := Vector3(-sin(aside), -cos(aside) * cos(upper), cos(aside) * sin(upper))             # down the upper arm
	var ahead := Vector3(0, sin(upper), cos(upper)) + Vector3(inward, 0, 0)
	ahead = (ahead - a * ahead.dot(a)).normalized()                                               # the way the elbow bends
	var b := a * cos(bend) + ahead * sin(bend)                                                   # down the forearm
	var rest: Array = [body.rest[body.id.upperarmR], body.rest[body.id.forearmR], body.rest[body.id.handR]]
	var shoulder: Vector3 = rest[0] - body.rest[body.id.chest]
	var elbow := Vector3.ZERO
	var wrist: Vector3 = shoulder + Vector3(0, -0.5, 0)
	var collar: Vector3 = body.rest[body.id.shoulderR] - body.rest[body.id.chest]
	for i in 4:                           # the collarbone gives a little toward the hand (ronin_body.gd, _arm), so the shoulder is not quite where it was
		var to := (rest[0] - body.rest[body.id.shoulderR]) as Vector3
		var axis := to.normalized().cross((wrist - collar).normalized())
		var at := collar + Basis(axis.normalized(), minf(to.angle_to(wrist - collar) * 0.30, 0.42)) * to
		elbow = at + a * ((rest[1] - rest[0]) as Vector3).length()
		wrist = elbow + b * ((rest[2] - rest[1]) as Vector3).length()
		shoulder = at
	var pole := elbow - (shoulder + wrist) * 0.5
	var line := (wrist - shoulder).normalized()
	pole = (pole - line * pole.dot(line)).normalized()
	# A loose fist: thumb up and a little in; the wrist gives way at both ends
	var up := ahead * cos(bend) - a * sin(bend)
	var over := up.cross(b).normalized()                                                          # toward his other hand
	if over.x < 0.0:
		over = -over
	var roll := deg_to_rad(lerpf(24.0, 23.0, run))
	var flop := lerpf(0.10, 0.13, run) * sin(beat - 0.6)
	var hand := Body.frame(b + up * flop, up * cos(roll) + over * sin(roll))
	for i in 3:
		v[Body.RIGHT + i] = lerpf(v[Body.RIGHT + i], wrist[i], effort)
		v[Body.POLE_R + i] = lerpf(v[Body.POLE_R + i], pole[i], effort)
	Body._put_q(v, Body.RIGHT_Q, Body.get_q(v, Body.RIGHT_Q).orthonormalized().slerp(hand.orthonormalized(), effort))

func _hip_joint(v: PackedFloat32Array, k: String) -> Vector3:
	var hips: Vector3 = body.rest[body.id.hips]
	return hips + Vector3(v[Body.HIP], v[Body.HIP + 1], v[Body.HIP + 2]) + Body.turn(v[Body.HYAW], v[Body.HPITCH], 0) * (body.rest[body.id["thigh" + k]] - hips)

func _leg_length(k: String) -> float:
	return (body.rest[body.id["shin" + k]] - body.rest[body.id["thigh" + k]]).length() + (body.rest[body.id["foot" + k]] - body.rest[body.id["shin" + k]]).length()

## How much lower the hips would have to be for this foot to be reached
func _short_by(at: Vector3, way: Vector3, roll: Array, tilt: float, joint: Vector3, leg: float) -> float:
	var p: Vector3 = at + way * roll[0]
	var flat := Vector2(p.x - joint.x, p.z - joint.z).length()
	return joint.y - (0.085 + at.y + roll[1] + absf(sin(deg_to_rad(tilt))) * 0.02 + sqrt(maxf(leg * leg - flat * flat, 0.05)))
