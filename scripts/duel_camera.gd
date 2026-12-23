extends Camera3D
## Lock-on camera: sits behind the player and keeps both fighters in frame.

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
	var back := 3.9 + gap * 0.16
	var out := 2.7
	var up := 2.75
	if planning:
		back = 2.6 + gap * 0.2
		out = 3.9
		up = 1.9
	return [p - ahead * back + side * out + Vector3(0, up, 0), p.lerp(r, 0.55) + Vector3(0, 1.05, 0)]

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
	fov = lerpf(fov, 52.0 if duel.phase == duel.Phase.PLANNING else 62.0, 1.0 - exp(-dt * 7.0))
