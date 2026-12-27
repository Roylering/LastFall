extends "res://scripts/ronin_body.gd"
## Ganzo's build: thicker limbs, bigger hands, an iron club instead of a sword, no scabbard.
## All sizes are at the ronin's scale; the model is then enlarged to 198 cm.

func _init() -> void:
	right_on_handle = 0.085
	left_on_handle = -0.100
	fist = Vector2(0.092, 0.0215) * 1.10
	bulk = 1.12
	has_scabbard = false
	guards = {"sode": "L", "sodeR": "R"}
	handle_points = [-0.20, -0.05, 0.12]
	weapon_points = [0.26, 0.38, 0.50, 0.62, 0.74, 0.86, 0.98]
	weapon_start = -0.20
	weapon_step = 0.0515
	lean_hands = Vector2(-0.040, -0.150)

func weapon_radius(t: float) -> float:
	return 0.016 if t < 0.16 else lerpf(0.030, 0.056, clampf((t - 0.16) / 0.8, 0.0, 1.0))

func _build_boxes() -> void:
	b_count = 0
	_box("head", "head", Vector3(0, 0.040, 0.030), Vector3(0, 0.090, 0.008), 0.102, 0.100)
	_box("neck", "neck", Vector3(0, 0.0, 0.0), Vector3(0, 0.07, 0.02), 0.105, 0.095)
	_box("chest", "chest", Vector3(-0.095, 0.115, 0.0), Vector3(0.095, 0.115, 0.0), 0.142, 0.142)
	_box("ribs", "chest", Vector3(-0.060, 0.0, 0.0), Vector3(0.060, 0.0, 0.0), 0.138, 0.138)
	_box("sash", "hips", Vector3(-0.050, 0.105, 0.0), Vector3(0.050, 0.105, 0.0), 0.165, 0.165)
	_box("hips", "hips", Vector3(-0.065, -0.02, 0.0), Vector3(0.065, -0.02, 0.0), 0.165, 0.165)
	_box("coat tails", "hips", Vector3(-0.075, -0.12, 0.0), Vector3(0.075, -0.12, 0.0), 0.155, 0.155)
	for k: int in [1, 0]:
		var hip := pos[T[k]]
		var knee := pos[N[k]]
		_solid(THIGH_L if k else THIGH_R, "thighL" if k else "thighR", hip, knee - hip, 0.140, 0.125)
		_solid(TROUSER_L if k else TROUSER_R, "trouserL" if k else "trouserR", knee, (pos[A[k]] - knee) * 0.80, 0.120, 0.085)

func arm_boxes() -> Array:
	var o: Array = []
	for k in ["L", "R"]:
		var s: Vector3 = pos[id["upperarm" + k]]
		var e: Vector3 = pos[id["forearm" + k]]
		var h: Vector3 = pos[id["hand" + k]]
		o.append([s, s.lerp(e, 0.5), 0.095, 0.070, "upper arm " + k])
		o.append([s.lerp(e, 0.5), e, 0.065, 0.060, "upper arm " + k])
		o.append([e, e.lerp(h, 0.75), 0.066, 0.048, "forearm " + k])
	return o
