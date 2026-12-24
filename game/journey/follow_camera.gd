extends Camera3D
## The camera on the road: behind his right shoulder. The mouse or the right stick turns it, and left alone it settles
## behind him again. It never goes through walls, rock or the ground, and at the arena it glides over to the duel camera.

const BACK := 3.3
const PIVOT := 1.60              # metres above his feet
const ASIDE := 0.42
const SKIN := 0.24               # room it keeps from everything
const LOOK_SPEED := 0.0024       # radians for each pixel of mouse travel
const STICK_SPEED := 2.6

var world: Node3D
var traveller: Node3D            # journey.gd
var yaw := 0.0
var pitch := -0.09
var arm := BACK
var space_behind := BACK         # the most room it could find, for the tests
var bowed := 0.0                 # metres the pivot has come down because a low eave is over his head
var aside := ASIDE               # metres beside his head; negative = over the left shoulder
var lifted := 0.0                # radians it has climbed because there was no room behind him
var centre := Vector3.ZERO
var untouched := 9.0             # seconds since he last turned the camera himself
var blend := -1.0                # 0 to 1 while it hands over to the duel camera
var blend_from := Transform3D()
var ball := SphereShape3D.new()

func setup(j: Node3D) -> void:
	traveller = j
	world = j.world
	ball.radius = SKIN
	fov = 56.0
	near = 0.06
	far = 500.0

func snap(facing: float) -> void:
	yaw = facing
	pitch = -0.09
	arm = BACK
	blend = -1.0
	centre = traveller.feet_at() + Vector3(0, PIVOT, 0)
	untouched = 9.0
	follow(0.0)

func turn_by(pixels: Vector2) -> void:
	yaw = wrapf(yaw - pixels.x * LOOK_SPEED, -PI, PI)
	pitch = clampf(pitch - pixels.y * LOOK_SPEED, -0.85, 0.55)
	untouched = 0.0

func follow(dt: float) -> void:
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if stick.length() > 0.18:
		turn_by(stick * STICK_SPEED * dt / LOOK_SPEED)
	untouched += dt
	var pace: float = traveller.velocity.length()
	if untouched > 1.4 and pace > 0.5:      # settles behind him, faster the faster he goes
		var off := angle_difference(yaw, traveller.facing)
		if absf(off) < 2.5:                 # not when he walks toward you
			yaw += off * (1.0 - exp(-dt * 0.55 * pace * smoothstep(1.4, 2.6, untouched)))
		pitch = lerpf(pitch, -0.09, 1.0 - exp(-dt * 0.8))
	# Under a low eave the pivot comes down until it is free of the roof
	var bow := 0.0
	while bow < 0.85 and _touches(traveller.feet_at() + Vector3(0, PIVOT - bow, 0)):
		bow += 0.12
	bowed = bow if dt <= 0.0 or bow > bowed else lerpf(bowed, bow, 1.0 - exp(-dt * 3.0))
	var goal: Vector3 = traveller.feet_at() + Vector3(0, PIVOT - bowed, 0)
	centre.x = goal.x
	centre.z = goal.z
	centre.y = goal.y if dt <= 0.0 or bow > 0.0 else lerpf(centre.y, goal.y, 1.0 - exp(-dt * 9.0))
	# First choice: over his right shoulder. With a corner in the way it looks straight over his head, then over
	# the left shoulder. With a wall close behind him it climbs and looks down instead of creeping into it.
	var across := Basis(Vector3.UP, yaw).x
	var right := maxf(_clear(centre, across, ASIDE) - 0.03, 0.0)      # not quite touching, or the look backward would start blocked
	var left := maxf(_clear(centre, -across, ASIDE) - 0.03, 0.0)
	var pick := right
	var best := 0.0
	var most := -1.0
	for side: float in [right, 0.0, -left]:
		for climb: float in [0.0, -0.22, 0.3, 0.6, 0.9, 1.15]:
			var free := _clear(centre + across * side, Basis.from_euler(Vector3(maxf(pitch - climb, -1.35), yaw, 0)).z, BACK)
			if free > most + 0.4:
				most = free
				best = climb
				pick = side
			if most > 1.7:
				break
		if most > 1.7:
			break
	if dt <= 0.0:
		aside = pick
		lifted = best
	else:
		aside = clampf(lerpf(aside, pick, 1.0 - exp(-dt * 7.0)), -left, right)
		lifted = lerpf(lifted, best, 1.0 - exp(-dt * ((22.0 if arm < 1.0 else 9.0) if best > lifted else 2.5)))
	var turned := Basis.from_euler(Vector3(maxf(pitch - lifted, -1.35), yaw, 0))
	var hub := centre + across * aside
	var room := _clear(hub, turned.z, BACK)
	if room < 1.0 and most > room + 0.5:                          # on the way there it would get stuck: go there at once
		aside = pick
		lifted = best
		turned = Basis.from_euler(Vector3(maxf(pitch - lifted, -1.35), yaw, 0))
		hub = centre + across * aside
		room = _clear(hub, turned.z, BACK)
	space_behind = most
	if dt <= 0.0 or room < arm:
		arm = room                          # at once when something comes between
	else:
		arm = lerpf(arm, room, 1.0 - exp(-dt * 3.0))
	while arm > 0.3 and _touches(hub + turned.z * arm, 4):        # a trunk or a person stands exactly here: a little closer
		arm -= 0.15
	global_transform = Transform3D(turned, hub + turned.z * arm)
	var him: Node3D = traveller.player.model
	him.visible = arm > (0.46 if him.visible else 0.75)         # no room at all: better not to see him than to see into his head

func _touches(p: Vector3, what := 2) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.transform.origin = p
	q.exclude = traveller.own_shapes()
	q.collision_mask = what
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

## How far a ball can go this way before it meets a wall or the ground
func _clear(from: Vector3, way: Vector3, length: float) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.transform.origin = from
	q.motion = way * length
	q.exclude = traveller.own_shapes()
	q.collision_mask = 3                    # walls, and the roofs that only the camera feels
	var space := get_world_3d().direct_space_state
	if not space.intersect_shape(q, 1).is_empty():      # already touching: an eave right beside his head
		return 0.0
	var free := space.cast_motion(q)
	var far_ := length * free[0]
	var d := 0.0
	while d < far_:
		d = minf(d + 0.18, far_)
		var p := from + way * d
		if p.y < world.height(p.x, p.z) + SKIN + 0.06:
			return maxf(d - 0.18, 0.0)
	return far_

## Glides to where the duel camera is. Returns true when it has arrived.
func hand_over(dt: float, to: Camera3D) -> bool:
	if blend < 0.0:
		blend = 0.0
		traveller.player.model.visible = true
		blend_from = global_transform
	blend = minf(blend + dt / 1.7, 1.0)
	var e := smoothstep(0.0, 1.0, blend)
	global_transform = Transform3D(Basis(blend_from.basis.get_rotation_quaternion().slerp(to.global_basis.get_rotation_quaternion(), e)), blend_from.origin.lerp(to.global_position, e))
	h_offset = to.h_offset * e
	v_offset = to.v_offset * e
	return blend >= 1.0
