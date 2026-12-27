extends Node
## Pictures of the ronin in his armor, in the light of the duel.
##   godot res://tests/armor_pictures.tscn -- <folder> wear=heron:1 [pose=relaxed,idle] [view=25,90,155,270] [zoom=2.2] [at=1.0] [name=file] [face=calm] [plain]
## wear: names from armory.gd, more than one separated by commas, with a style after ":". zoom: metres of height you see. at: height of the middle.

const Armory = preload("res://scripts/armory.gd")
const Outfit = preload("res://scripts/ronin_outfit.gd")
var opt := {"wear": "road", "pose": "relaxed", "view": "25,90,155,270", "zoom": "2.05", "at": "0.93", "name": "", "size": "480x720", "t": "0"}

func _ready() -> void:
	var folder := ""
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
		else:
			folder = a
	var duel = load("res://main.tscn").instantiate()
	add_child(duel)
	duel.begin()
	duel.set_physics_process(false)
	duel.hud.visible = false
	duel.camera.set_process(false)
	var p = duel.player
	var m = p.model
	m.set_process(false)
	duel.rival.model.set_process(false)
	duel.rival.position = Vector3(0, 0, -30)
	duel.rival.visible = false
	p.position = Vector3.ZERO
	p.rotation.y = 0.0
	var w := int(opt.size.get_slice("x", 0))
	var h := int(opt.size.get_slice("x", 1))
	var rows: Array = []
	for wear: String in opt.wear.split(","):
		var id := wear.get_slice(":", 0)
		var style := int(wear.get_slice(":", 1)) if wear.contains(":") else 0
		Outfit.wear(m, Armory.ALL[id], style)
		for pose: String in opt.pose.split(","):
			var row: Array = []
			m.now = m.library[pose].duplicate()
			for n in m.drawn:
				n.visible = m.now[m.Body.SHEATHED] < 0.98
			for n in m.sheathed:
				n.visible = m.now[m.Body.SHEATHED] >= 0.98
			m.pace = 0.0
			m.last_pos = p.position
			m.hair_swing = Vector2.ZERO
			m._apply_pose(0.0)
			for o in m.body.overlaps(m.now):
				if o[2] > 0.006:
					print("touching: ", wear, " ", pose, ": ", o[0], " in ", o[1], " ", roundi(o[2] * 1000), " mm")
			for v: String in opt.view.split(","):
				var a := deg_to_rad(float(v))
				var forward: Vector3 = p.forward().rotated(Vector3.UP, a)
				var target := Vector3(0, float(opt.at), 0)
				duel.camera.fov = 24
				duel.camera.position = target + forward * (float(opt.zoom) / 2.0 / tan(deg_to_rad(12.0))) + Vector3(0, 0.25, 0)
				duel.camera.look_at(target)
				for l in duel.find_children("*", "DirectionalLight3D", true, false):
					l.rotation_degrees = Vector3(-42, rad_to_deg(p.rotation.y) + 180 + float(v) + 30, 0)
				await get_tree().process_frame
				if duel.player.model.whole != null:      # posed before the camera came: choose his version now
					duel.player.model.whole.look_from(get_viewport().get_camera_3d())
				await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image()
				var ih := img.get_height()
				var iw := int(float(ih) * w / h)
				img = img.get_region(Rect2i((img.get_width() - iw) / 2, 0, iw, ih))
				img.resize(w, h, Image.INTERPOLATE_LANCZOS)
				row.append(img)
			rows.append(row)
	var sheet := Image.create(w * rows[0].size(), h * rows.size(), false, rows[0][0].get_format())
	for y in rows.size():
		for x in rows[y].size():
			sheet.blit_rect(rows[y][x], Rect2i(0, 0, w, h), Vector2i(x * w, y * h))
	DirAccess.make_dir_recursive_absolute(folder)
	sheet.save_jpg(folder.path_join((opt.name if opt.name != "" else opt.wear.replace(",", "_").replace(":", "")) + ".jpg"), 0.9)
	print("saved")
	get_tree().quit()
