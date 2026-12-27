extends Node
## Where do the triangles and draw calls go? Stands in the places of Ömer's screenshots and hides one group after the other.
##   godot res://tests/speed_census.tscn -- [only=duel_red_maple] [size=1342x614] [shots=<folder>] [table] [parts] [level=0] [outfits]
## Needs a screen (or xvfb). "table" prints the groups; without it only the sums.

const PLACES := {      # name: [what he wears, style, where he stands, which way he and the camera look (degrees)]
	"village": ["road", 0, Vector3(0, 0, 122), 0.0],
	"forest": ["paper_names", 0, Vector3(20.0, 0, 70.0), -35.0],
	"gate": ["heron", 1, Vector3(1.0, 0, 95.0), 0.0],
	"duel_paper": ["paper_names", 0, Vector3(0, 0, 3.5), 0.0],
	"duel_thorn": ["heron", 1, Vector3(3.0, 0, 1.0), 90.0],
	"duel_temple_bell": ["temple_bell", 0, Vector3(1.0, 0, -3.0), 160.0],
	"duel_red_maple": ["red_maple", 0, Vector3(-2.0, 0, -2.5), 200.0],
}
var game: Node3D

func _ready() -> void:
	var only := ""
	var folder := ""
	var table := false
	var size := Vector2i(1342, 614)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.trim_prefix("only=")
		elif a.begins_with("shots="):
			folder = a.trim_prefix("shots=")
		elif a.begins_with("size="):
			size = Vector2i(int(a.trim_prefix("size=").get_slice("x", 0)), int(a.get_slice("x", 1)))
		elif a == "table":
			table = true
		elif a == "parts":
			load("res://scripts/ronin_outfit.gd").whole = false       # single parts, to compare with the whole bodies
	get_window().size = size
	seed(7)
	var clock: GDScript = load("res://scripts/ronin_model.gd")
	if "held_clock" in clock:
		clock.set("held_clock", 0.0)
	game = load("res://last_fall.tscn").instantiate()
	game.use_input = false
	add_child(game)
	game.set_process(false)
	still(game)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("level="):
			var g: GDScript = load("res://scripts/graphics.gd")
			g.level = int(a.trim_prefix("level="))
			g.apply(game.world)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	if folder != "":
		DirAccess.make_dir_recursive_absolute(folder)
	await get_tree().physics_frame
	await get_tree().physics_frame
	if "outfits" in OS.get_cmdline_user_args():
		await _outfits(folder, only)
		get_tree().quit()
		return
	for id: String in PLACES:
		if only != "" and not id in only.split(","):
			continue
		stand(id)
		await drawn(3)
		var all := count()
		print("%-18s draws %5d + shadow %5d + canvas %4d   triangles %6.2f M + shadow %5.2f M   total %5d draws %6.2f M" % [id, all[0], all[2], all[4], all[1] / 1e6, all[3] / 1e6, all[0] + all[2] + all[4], (all[1] + all[3]) / 1e6])
		if folder != "":
			get_viewport().get_texture().get_image().save_png(folder.path_join(id + ".png"))
		if table:
			await _table(all)
	get_tree().quit()

## Every outfit from the front and from behind, once as single parts and once as each whole body it has, at the distance where that begins
func _outfits(folder: String, only: String) -> void:
	stand("duel_paper")
	game.duel.hud.visible = false
	game.rival.visible = false
	var all: Array = load("res://scripts/armory.gd").ORDER
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 56.0
	cam.make_current()
	for id: String in all:
		if only != "" and not id in only.split(","):
			continue
		game.player.wear(id, 0)
		for i in 40:
			game.player.model.animate(1.0 / 60.0)
			game.player.model._apply_pose(1.0 / 60.0)
		var w: RefCounted = game.player.model.whole
		if w == null:
			print(id, " has no whole body")
			continue
		for side in [1.0, -1.0]:
			for v in 3:
				var way: Vector3 = game.player.global_basis * Vector3(0.45, 0.0, side).normalized()
				cam.look_at_from_position(game.player.global_position + Vector3.UP * 1.3 + way * w.FROM[v], game.player.global_position + Vector3.UP * 0.95)
				for which in [-1, v]:
					w.show_version(which)
					for i in 3:
						await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(folder.path_join("%s_%s_%d_%s.png" % [id, "front" if side > 0.0 else "back", v, "parts" if which < 0 else "whole"]))
		print(id, " pictures")

## Everything holds still, so two pictures of the same place are the same picture
static func still(g: Node3D) -> void:
	for f in [g.player, g.rival]:
		f.model.set_process(false)
	for n in ["People", "Animals"]:
		for c in g.world.get_node(n).get_children():
			c.set_process(false)
			if "player" in c and c.player is AnimationPlayer:
				c.player.active = false
	g.duel.effects.set_process(false)
	g.duel.hud.set_process(false)
	g.guide.set_process(false)

func stand(id: String) -> void:
	var p: Array = PLACES[id]
	game.player.wear(p[0], p[1])
	var duel := id.begins_with("duel")
	if not duel:
		game.stage = game.Stage.ROAD
		game.duel.hud.visible = false
		game.place(p[2], deg_to_rad(p[3]))
		game.eye.make_current()
		for i in 40:
			game.pose_him(1.0 / 60.0)
		game.eye.snap(deg_to_rad(p[3]))
		game.world.mood(game.spot, 1.0)
		game.world.look(game.eye.global_position, true)
		return
	game.player.model.stop_roaming()
	game.player.model.set_process(false)
	game.stage = game.Stage.DUEL
	game.duel.restart()
	game.player.position = p[2]
	var way := Vector3(-sin(deg_to_rad(p[3])), 0, -cos(deg_to_rad(p[3])))
	game.rival.position = p[2] + way * 3.0
	game.player.face_opponent(1.0)
	game.rival.face_opponent(1.0)
	for f in [game.player, game.rival]:
		f.model.last_pos = f.position
		for i in 40:
			f.model.animate(1.0 / 60.0)
			f.model._apply_pose(1.0 / 60.0)
	game.duel.camera.h_offset = 0.0
	game.duel.camera.v_offset = 0.0
	game.duel.camera.fov = 56.0
	game.duel.camera.snap()
	game.duel.camera.make_current()
	game.duel.hud.visible = true
	game.duel.hud.age = 30.0
	if game.duel.hud.has_method("refresh"):
		game.duel.hud.refresh(true)
	else:
		game.duel.hud.canvas.queue_redraw()
	game.world.mood(game.player.position, 1.0)
	game.world.look(game.duel.camera.global_position, true)

func drawn(n := 2) -> void:
	for f in [game.player, game.rival]:                # which version of a body is drawn is chosen while it is posed, and the camera has moved since
		if "whole" in f.model and f.model.whole != null:
			f.model.whole.look_from(get_viewport().get_camera_3d())
	for i in n:
		await RenderingServer.frame_post_draw

## [draws, triangles, shadow draws, shadow triangles, canvas draws]
func count() -> Array:
	var v := get_viewport().get_viewport_rid()
	var R := RenderingServer
	return [R.viewport_get_render_info(v, R.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, R.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), R.viewport_get_render_info(v, R.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, R.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		R.viewport_get_render_info(v, R.VIEWPORT_RENDER_INFO_TYPE_SHADOW, R.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), R.viewport_get_render_info(v, R.VIEWPORT_RENDER_INFO_TYPE_SHADOW, R.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		R.viewport_get_render_info(v, R.VIEWPORT_RENDER_INFO_TYPE_CANVAS, R.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)]

func groups() -> Dictionary:
	var g := {}
	var put := func(k: String, n: Node):
		if n is GeometryInstance3D and n.is_visible_in_tree():
			g.get_or_add(k, []).append(n)
	for who in [["ronin", game.player], ["ganzo", game.rival]]:
		for n in who[1].find_children("*", "GeometryInstance3D", true, false):
			put.call(who[0], n)
	for n in game.world.crowd.get_children():
		var file: String = (n.multimesh.mesh if n is MultiMeshInstance3D else n.mesh).resource_path.get_file().get_basename()
		var first := file.get_slice("_", 0)
		var kind := "together: others"
		if file.contains("_shade"):
			kind = "shadows of trees" if file.contains("_far") else "shadows of the rest"
		elif first == "land":
			kind = "Land"
		elif file.contains("_far") or file.contains("_dot"):
			kind = "trees light"
		elif first in ["slab", "block", "split", "cluster", "stair", "flagstone"]:
			kind = "rocks"
		put.call(kind, n)
	for area in game.world.get_children():
		if area == game.world.crowd:
			continue
		for n in area.find_children("*", "GeometryInstance3D", true, false):
			var piece: Node = n
			while piece.get_parent() != area:
				piece = piece.get_parent()
			var name_ := str(piece.name).get_slice(" ", 0).rstrip("0123456789")
			var k := str(area.name)
			if name_ in ["Cedar", "Pine", "Maple", "Dead", "Bamboo", "Great"]:
				k = "trees near" if n.name != "NearShadow" else "trees near, shadow"
			elif name_ in ["Fern", "Bush", "Grass", "Leaves", "Pampas", "Reeds"] or name_.begins_with("Fern") or name_.begins_with("Grass") or name_.begins_with("Bush") or name_.begins_with("Leaves") or name_.begins_with("Pampas"):
				k = "small plants"
			elif name_.begins_with("Farm") and k == "Village" or name_.begins_with("Town"):
				k = "houses"
			put.call(k, n)
		if area is GeometryInstance3D:
			put.call(str(area.name), area)
	return g

func _table(all: Array) -> void:
	var g := groups()
	for k in g:
		for n in g[k]:
			n.set_meta("layers", n.layers)
			n.layers = 0
			n.set_meta("cast", n.cast_shadow)
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		await drawn(1)
		var c := count()
		for n in g[k]:
			n.layers = n.get_meta("layers")
			n.cast_shadow = n.get_meta("cast")
		print("    %-20s %4d nodes   draws %5d  shadow %4d   triangles %7d k  shadow %7d k" % [k, g[k].size(), all[0] - c[0], all[2] - c[2], (all[1] - c[1]) / 1000, (all[3] - c[3]) / 1000])
	await drawn(1)
