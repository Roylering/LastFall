extends Node
## Stills of the duel through the real fight camera, in any armor.
##   godot res://tests/duel_pictures.tscn -- <folder> wear=red_maple,temple_bell [size=800x450]

const Armory = preload("res://scripts/armory.gd")
var duel

func _ready() -> void:
	var folder := ""
	var wear := "road"
	var size := Vector2i(800, 450)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("wear="):
			wear = a.trim_prefix("wear=")
		elif a.begins_with("size="):
			size = Vector2i(int(a.trim_prefix("size=").get_slice("x", 0)), int(a.get_slice("x", 1)))
		elif not a.contains("="):
			folder = a
	DirAccess.make_dir_recursive_absolute(folder)
	get_window().size = size
	duel = load("res://main.tscn").instantiate()
	add_child(duel)
	duel.set_physics_process(false)
	duel.camera.set_process(false)
	for f in [duel.player, duel.rival]:
		f.model.set_process(false)
	for one in wear.split(","):
		var id := one.get_slice(":", 0)
		var style := int(one.get_slice(":", 1)) if one.contains(":") else 0
		for shot: Array in [["stand", "", 0.0, "", 0.0, 4.2], ["club", "g_swing", 0.50, "", 0.0, 3.2], ["leap", "", 0.0, "", 0.0, 3.2], ["heavy", "", 0.0, "falling_bell", 0.42, 2.6], ["guard", "g_smash", 0.55, "GUARD", 0.4, 2.6]]:
			duel.begin()
			duel.player.wear(id, style)
			duel.player.position = Vector3(0, 0, shot[5] * 0.5)
			duel.rival.position = Vector3(0, 0, -shot[5] * 0.5)
			for f in [duel.player, duel.rival]:
				f.model.last_pos = f.position
			_run(duel.rival, "", 0.4)
			_run(duel.player, "", 0.4)
			if shot[0] == "leap":
				for name_ in duel.rival.S.MOVES:
					if duel.rival.S.MOVES[name_].has("wave"):
						_run(duel.rival, name_, duel.rival.S.MOVES[name_].windup * 0.6)
						break
			elif shot[1] != "" and duel.rival.S.MOVES.has(shot[1]):
				_run(duel.rival, shot[1], shot[2])
			if shot[3] != "":
				_run(duel.player, shot[3], shot[4])
			duel.camera.snap()
			duel.camera.h_offset = 0.0
			duel.camera.v_offset = 0.0
			for i in 3:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(folder.path_join("%s_%s.jpg" % [one.replace(":", ""), shot[0]]), 0.92)
	get_tree().quit()

func _run(f, what: String, seconds: float) -> void:
	if what == "GUARD":
		f.set_state(f.State.GUARD)
	elif what != "":
		f.start_move(what)
	else:
		f.set_state(f.State.IDLE)
	var dt := 1.0 / 60.0
	for i in int(seconds / dt):
		f.t += dt
		f.model._process(dt)
