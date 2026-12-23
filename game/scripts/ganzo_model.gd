extends "res://scripts/ronin_model.gd"
## Ganzo, the first opponent. Same skeleton and drawing style as the ronin; his own body, moves and faces.

func _init() -> void:
	scene_file = preload("res://characters/ganzo.glb")
	body_script = preload("res://scripts/ganzo_body.gd")
	moves = preload("res://scripts/ganzo_moves.gd")
	book = preload("res://scripts/ganzo_faces.gd")
	size = 1.13
