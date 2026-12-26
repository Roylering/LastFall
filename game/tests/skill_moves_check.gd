extends "res://tests/animation_check.gd"
## The same check as animation_check, for his skills and the light blows of single armors: alone, as they follow one another,
## linked (quicker wind-up), and cut off halfway.
##   godot --headless res://tests/skill_moves_check.tscn [-- --quick] [wear=temple_bell] [--pictures=<folder> --only=full_moon,crescent] [small]

const Skills = preload("res://scripts/skills.gd")
var swift := false          # the first move of the clip is linked

func play(title: String, steps: Array, interrupted := false) -> void:
	if folder != "":
		if interrupted or (only != "" and not title in only.split(",")):
			return
		var keep := only
		only = ""
		await super(title, steps)
		only = keep
		return
	await super(title, steps, interrupted)

func _all() -> void:
	_check_faces()
	for id: String in Skills.ALL:
		if id == "moon_water":
			continue
		var k: Dictionary = Skills.ALL[id]
		await _skill(id, k.moves, false)
		await _skill(id + "_linked", k.linked.get("moves", k.moves), true)
	await play("moon_water_nothing_came", [["moon_water", 0], ["IDLE", 0.3]])
	await play("moon_water_answer", [["moon_water", 0.5], ["moon_answer", 0], ["IDLE", 0.3]])
	# The strings
	await play("string_night_tide", [["light1", 0.27], ["light2", 0.27], ["tide_third", 0], ["IDLE", 0.3]])
	await play("string_out_of_dodge", [["DODGE", 0.45, Vector3(0, 0, 7)], ["tide_dash", 0.28], ["light2", 0.27], ["tide_third", 0], ["IDLE", 0.3]])
	await play("string_temple_bell", [["bell_one", 0.45], ["bell_two", 0], ["IDLE", 0.3]])
	await play("string_red_maple", [["light1", 0.27], ["light2", 0.27], ["light3", 0.40], ["maple_fourth", 0], ["IDLE", 0.3]])
	await play("string_moon_bear", [["light1", 0.27], ["light2", 0.27], ["bear_third", 0], ["IDLE", 0.3]])
	await play("heron_out_of_dodge", [["DODGE", 0.45, Vector3(5, 0, 0)], ["heron_stab", 0], ["IDLE", 0.3]])
	await play("paper_out_of_parry", [["GUARD", 0.12], ["PARRY", 0.10], ["paper_cut", 0], ["IDLE", 0.3]])
	await play("paper_then_string", [["GUARD", 0.12], ["PARRY", 0.10], ["paper_cut", 0.22], ["light2", 0.27], ["light3", 0], ["IDLE", 0.3]])
	# Skill after skill: any order can happen
	var singles := []
	for id: String in Skills.ALL:
		singles.append(Skills.ALL[id].moves[-1])
	for a: String in singles + ["moon_answer", "scatter_three", "crescent_back", "maple_fourth", "light1", "light3"]:
		var m: Dictionary = p.S.MOVES[a]
		var from: float = m.windup + m.active + m.recover * 0.10
		for id: String in Skills.ALL:
			await play("%s_then_%s_cut_off" % [a, id], [[a, from], [Skills.ALL[id].moves[0], 0], ["IDLE", 0.2]], true)
	for a in singles + ["moon_answer", "scatter_one", "scatter_three", "crescent_back", "night_bell_one", "night_bell_two", "tide_dash", "tide_third", "bell_one", "bell_two", "heron_stab", "maple_fourth", "bear_third", "paper_cut"]:
		var length: float = p.S.MOVES[a].windup + p.S.MOVES[a].active
		for cut in [0.35, 0.7, 1.0, 1.3]:
			for then in [["HIT", 0.4], ["STAGGERED", 3.0], ["DODGE", 0.45], ["GUARD", 0.3], ["KO", 0.8]]:
				await play("%s_cut_off_by_%s" % [a, then[0].to_lower()], [[a, length * cut], then, ["IDLE", 0.3]], true)

## Film strips without the arena and in small: many times quicker, and the silhouette is easier to judge
func _picture(time: float) -> void:
	if not OS.get_cmdline_user_args().has("small"):
		await super(time)
		return
	if get_window().size.x != 480:
		get_window().size = Vector2i(480, 480)
		for c in duel.get_node("Arena").find_children("*", "GeometryInstance3D", true, false):
			c.visible = false
		duel.effects.visible = false
		for l in duel.find_children("*", "DirectionalLight3D", true, false):
			l.shadow_enabled = false
	var pair: Array = []
	for view in [25.0, 100.0]:
		var forward: Vector3 = p.forward().rotated(Vector3.UP, deg_to_rad(view))
		var target: Vector3 = p.position + Vector3(0, 1.10, 0)
		duel.camera.fov = 32
		duel.camera.position = target + forward * 4.3 + Vector3(0, 0.45, 0)
		duel.camera.look_at(target)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.resize(300, 300, Image.INTERPOLATE_LANCZOS)
		pair.append(img)
	shots.append(pair)

func _save() -> void:
	if shots.is_empty() or shots[0][0].get_width() != 300:
		super()
		return
	var sheet := Image.create(300 * shots.size(), 600, false, shots[0][0].get_format())
	for i in shots.size():
		for v in 2:
			sheet.blit_rect(shots[i][v], Rect2i(0, 0, 300, 300), Vector2i(i * 300, v * 300))
	sheet.save_jpg(folder.path_join(clip + ".jpg"), 0.88)

func _skill(title: String, moves: Array, linked: bool) -> void:
	var steps := []
	for i in moves.size():
		var m: Dictionary = p.S.MOVES[moves[i]]
		steps.append([moves[i], 0 if i == moves.size() - 1 else m.windup + m.active])
	if linked:
		var m: Dictionary = p.S.MOVES[moves[0]]
		steps[0][1] = m.windup * p.S.LINK_SWIFT + m.active + (m.recover if moves.size() == 1 else 0.0)
	swift = linked
	steps.append(["IDLE", 0.3])
	await play(title, steps)
	swift = false

func _enter(s: Array, length: float) -> void:
	super(s, length)
	if p.state == st.ATTACK and swift:
		p.move = p.move.duplicate()
		p.move.windup *= p.S.LINK_SWIFT
		swift = false
	if p.state == st.ATTACK and s[1] > 0 and absf(length - p.move.windup - p.move.active) < 0.001:
		p.move = p.move.duplicate()
		p.move.recover = 0.0
