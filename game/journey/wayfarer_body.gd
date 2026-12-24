extends "res://scripts/ronin_body.gd"
## The ronin's body, with one door left open: a listener may change the pose just before the bones are placed.

var before := Callable()

func solve(v: PackedFloat32Array, hair: Basis = Basis()) -> void:
	if before.is_valid():
		before.call(v)
	super(v, hair)
