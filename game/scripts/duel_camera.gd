extends Camera3D
## Lock-on camera: close over the player's shoulder, low enough that a tall opponent towers over you.

var duel: Node
var shake_amount := 0.0
var aside := 0.0
var look := Vector3.ZERO

func setup(d: Node) -> void:
	duel = d

func shake(amount: float) -> void:
	shake_amount = maxf(shake_amount, amount)

func _goal() -> Array:
	var p: Vector3 = duel.player.position
	var r: Vector3 = duel.rival.position
	var ahead: Vector3 = duel.player.to_opponent()
	var side := ahead.cross(Vector3.UP)
	var gap := p.distance_to(r)
	var planning: bool = duel.phase == duel.Phase.PLANNING
	var back := 2.25 + gap * 0.10
	var out := 1.55 + gap * 0.06
	var up := 1.40
	if planning:
		back = 1.9 + gap * 0.2
		out = 2.9
		up = 1.5
	return [p - ahead * back + side * out + Vector3(0, up, 0), p.lerp(r, 0.60) + Vector3(0, 1.12, 0) + _follow_leap()]

## Looks up a little when he leaps.
func _follow_leap() -> Vector3:
	var r: Node3D = duel.rival
	if r.state == r.State.ATTACK and r.move.has("wave") and r.t < r.move.windup:
		return Vector3(0, 0.40 * sin(PI * clampf(r.t / r.move.windup, 0.0, 1.0)), 0)
	return Vector3.ZERO

func snap() -> void:
	var g := _goal()
	position = g[0]
	look = g[1]
	look_at(look)

func _process(dt: float) -> void:
	if duel == null:
		return
	var g := _goal()
	position = position.lerp(g[0], 1.0 - exp(-dt * 6.0))
	look = look.lerp(g[1], 1.0 - exp(-dt * 9.0))
	look_at(look)
	shake_amount = move_toward(shake_amount, 0.0, dt * 1.1)
	# While planning, the fighters move right so the menu never covers them
	aside = lerpf(aside, -0.95 if duel.phase == duel.Phase.PLANNING else 0.0, 1.0 - exp(-dt * 7.0))
	h_offset = aside + randf_range(-1, 1) * shake_amount * 0.4
	v_offset = randf_range(-1, 1) * shake_amount * 0.4
	fov = lerpf(fov, 52.0 if duel.phase == duel.Phase.PLANNING else 56.0, 1.0 - exp(-dt * 7.0))
