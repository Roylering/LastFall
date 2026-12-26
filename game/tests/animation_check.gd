extends Node
## Plays every move of the ronin, or of Ganzo with --who=ganzo, at 120 frames per second and looks for bugs a player would notice:
##   touching: a hand, arm, the handle or the blade is inside his body, clothes or scabbard
##   lost grip: a hand is not where it should hold the sword
##   jump: a hand or the sword moves too far in one frame
##
## Numbers only:   godot --headless res://tests/animation_check.tscn
## With pictures:  godot res://tests/animation_check.tscn -- --pictures=C:/some/folder [--only=stagger]
## Close-ups of his face: add --faces to --pictures. The top row follows his face, the second row shows the whole move.
## Skip the interrupted moves with --quick. In an armor: wear=heron:1. For tools/armor_builder/cut_test.py: record=<file>.
##   Each picture is a film strip of one move: front view on top, side view below, time left to right.

const DT := 1.0 / 120.0
const TOUCH_LIMIT := 0.006      # metres
const GRIP_LIMIT := 0.010
const JUMP_LIMIT := 0.28        # metres in one 120th of a second (a sword tip moves fast)

const Record = preload("res://tests/pose_record.gd")
var duel
var p
var m
var st
var report := {}
var folder := ""
var only := ""
var quick := false
var faces := false
var who := "ronin"
var tall := 1.0
var clip := ""
var shots: Array = []
var last_hands: Array = []

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pictures="):
			folder = a.trim_prefix("--pictures=")
		if a == "--faces":
			faces = true
		if a.begins_with("--who="):
			who = a.trim_prefix("--who=")
		if a == "--quick":
			quick = true
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	duel = load("res://main.tscn").instantiate()
	add_child(duel)
	duel.begin()
	duel.set_physics_process(false)
	duel.hud.visible = false
	p = duel.player if who == "ronin" else duel.rival
	var other = duel.rival if who == "ronin" else duel.player
	m = p.model
	tall = m.size
	st = p.State
	if who == "ronin":
		Record.start(load("res://scripts/ronin_model.gd"))
	m.set_process(false)
	other.model.set_process(false)
	other.position = Vector3(0, 0, -30)
	other.visible = false
	p.position = Vector3.ZERO
	if folder != "":
		DirAccess.make_dir_recursive_absolute(folder)
		duel.camera.set_process(false)
	await _all()
	_print()
	get_tree().quit(0 if _failed() == 0 else 1)

func _all() -> void:
	_check_faces()
	if who == "ganzo":
		await _ganzo()
		return
	await play("draw_sword", [["REST", 0.1], ["IDLE", 0.85]])
	await play("idle", [["IDLE", 1.0]])
	for w in [["walk_forward", Vector3(0, 0, -1)], ["walk_back", Vector3(0, 0, 1)], ["walk_left", Vector3(-1, 0, 0)], ["walk_right", Vector3(1, 0, 0)]]:
		await play(w[0], [["IDLE", 1.0, w[1] * 4.2]])
	await play("guard", [["GUARD", 0.4], ["IDLE", 0.4]])
	await play("guard_walk", [["GUARD", 1.0, Vector3(1, 0, 0) * 1.6]])
	await play("parry", [["GUARD", 0.12], ["PARRY", 0.35], ["IDLE", 0.2]])
	await play("light_1", [["light1", 0], ["IDLE", 0.3]])
	await play("light_combo", [["light1", 0.27], ["light2", 0.27], ["light3", 0], ["IDLE", 0.3]])
	await play("falling_bell", [["falling_bell", 0], ["IDLE", 0.3]])
	await play("first_leaf", [["first_leaf", 0], ["IDLE", 0.3]])
	await play("potion", [["ITEM", 0.8], ["IDLE", 0.3]])
	for w in [["forward", Vector3(0, 0, -1)], ["back", Vector3(0, 0, 1)], ["left", Vector3(-1, 0, 0)], ["right", Vector3(1, 0, 0)]]:
		p.dodge_vector = w[1]
		await play("dodge_" + w[0], [["DODGE", 0.45, w[1] * 7.0], ["IDLE", 0.3]])
	p.dodge_vector = Vector3(1, 0, 0)
	await play("hit", [["HIT", 0.4], ["IDLE", 0.3]])
	await play("parried", [["PARRIED", 0.95], ["IDLE", 0.3]])
	await play("stagger", [["STAGGERED", 3.0], ["IDLE", 0.3]])
	await play("knocked_out", [["HIT", 0.1], ["KO", 1.4]])
	await play("win", [["IDLE", 0.1], ["WIN", 1.7]])
	# Real fights interrupt moves halfway
	for a in ["light1", "light2", "light3", "falling_bell", "first_leaf"]:
		var length: float = p.S.MOVES[a].windup + p.S.MOVES[a].active
		for cut in [0.35, 0.7, 1.0, 1.3]:
			for then in [["HIT", 0.4], ["PARRIED", 0.95], ["STAGGERED", 3.0], ["DODGE", 0.45], ["GUARD", 0.3], ["KO", 0.8]]:
				await play("%s_cut_off_by_%s" % [a, then[0].to_lower()], [[a, length * cut], then, ["IDLE", 0.3]], true)
	for a in ["PARRIED", "ITEM", "DODGE", "GUARD", "STAGGERED"]:
		for then in [["HIT", 0.4], ["STAGGERED", 3.0], ["light1", 0], ["falling_bell", 0], ["KO", 0.8]]:
			await play("%s_cut_off_by_%s" % [a.to_lower(), then[0].to_lower()], [[a, 0.3], then, ["IDLE", 0.3]], true)

func _ganzo() -> void:
	await play("ready_club", [["REST", 0.1], ["IDLE", 0.95]])
	await play("idle", [["IDLE", 1.0]])
	for w in [["walk_forward", Vector3(0, 0, -1)], ["walk_back", Vector3(0, 0, 1)], ["walk_left", Vector3(-1, 0, 0)], ["walk_right", Vector3(1, 0, 0)]]:
		await play(w[0], [["IDLE", 1.0, w[1] * p.S.RIVAL_WALK_SPEED]])
	await play("guard", [["GUARD", 0.4], ["IDLE", 0.4]])
	await play("parry", [["GUARD", 0.12], ["PARRY", 0.35], ["IDLE", 0.2]])
	await play("club_swing", [["g_swing", 0], ["IDLE", 0.3]])
	await play("swing_and_return", [["g_swing", 0.90], ["g_back", 0], ["IDLE", 0.3]])
	await play("smash", [["g_smash", 0], ["IDLE", 0.3]])
	await play("ram", [["g_ram", 0], ["IDLE", 0.3]])
	await play("kick", [["g_kick", 0], ["IDLE", 0.3]])
	await play("skill_earthbreaker", [["g_quake", 0], ["IDLE", 0.3]])
	await play("skill_iron_storm", [["g_storm1", 0], ["g_storm2", 0], ["g_storm3", 0], ["IDLE", 0.3]])
	p.dodge_vector = Vector3(0.5, 0, 0.8)
	await play("dodge", [["DODGE", 0.45, p.dodge_vector * 6.0], ["IDLE", 0.3]])
	await play("hit", [["HIT", 0.4], ["IDLE", 0.3]])
	await play("parried", [["PARRIED", 0.95], ["IDLE", 0.3]])
	await play("stagger", [["STAGGERED", 3.0], ["IDLE", 0.3]])
	await play("knocked_out", [["HIT", 0.1], ["KO", 1.7]])
	await play("win", [["IDLE", 0.1], ["WIN", 1.6]])
	for a in ["g_swing", "g_back", "g_smash", "g_ram", "g_kick", "g_quake", "g_storm1", "g_storm2", "g_storm3"]:
		var length: float = p.S.MOVES[a].windup + p.S.MOVES[a].active
		for cut in [0.35, 0.7, 1.0, 1.3]:
			for then in [["HIT", 0.4], ["PARRIED", 0.95], ["STAGGERED", 3.0], ["KO", 0.9]]:
				await play("%s_cut_off_by_%s" % [a, then[0].to_lower()], [[a, length * cut], then, ["IDLE", 0.3]], true)
	for a in ["PARRIED", "DODGE", "GUARD", "STAGGERED"]:
		for then in [["HIT", 0.4], ["STAGGERED", 3.0], ["g_swing", 0], ["g_kick", 0], ["KO", 0.9]]:
			await play("%s_cut_off_by_%s" % [a.to_lower(), then[0].to_lower()], [[a, 0.3], then, ["IDLE", 0.3]], true)

## Every expression must use shapes that exist in the model, and every move an expression that exists.
func _check_faces() -> void:
	for id in m.book.EXPRESSIONS:
		for shape in m.book.mix(id):
			if not m.face.has(shape):
				report["expression " + id] = {"touch": {}, "grip": 0.0, "jump": 0.0, "face": "the model has no shape called " + shape}
	for key in m.book.MOVES:
		for k in m.book.MOVES[key]:
			if not m.book.EXPRESSIONS.has(k[1]):
				report["face of " + key] = {"touch": {}, "grip": 0.0, "jump": 0.0, "face": "there is no expression called " + k[1]}

## steps: [state or move, seconds (0 = its full length), velocity]
func play(title: String, steps: Array, interrupted := false) -> void:
	if only != "" and not title.contains(only):
		return
	if interrupted and (quick or folder != "") and only == "":
		return
	clip = title
	Record.label = title
	shots.clear()
	last_hands.clear()
	duel.phase = duel.Phase.FIGHT
	p.hp = 50.0
	p.position = Vector3.ZERO
	p.rotation.y = 0.0
	p.state = st.IDLE
	m.parry_flash = 0.0
	m.fall = 0.0
	m.pace = 0.0
	m.now = m.library.idle.duplicate() if steps[0][0] != "REST" else m.library.relaxed.duplicate()
	m.clip_name = "IDLE" if steps[0][0] != "REST" else "REST"
	m.clip = []
	m.last_pos = p.position
	var total := 0.0
	for s in steps:
		total += _length(s)
	if folder != "" and steps[-1][0] == "IDLE" and steps.size() > 1 and title != "draw_sword":
		total -= _length(steps[-1]) * 0.8     # do not waste pictures on standing still
	var frames := int(total / DT)
	var picture_at: Array = []
	var count := 10
	for i in count:
		picture_at.append(int((i + 0.5) * frames / count))
	var f := 0
	for s in steps:
		var length := _length(s)
		_enter(s, length)
		for i in int(length / DT):
			p.t += DT
			if s.size() > 2:
				p.position += s[2] * DT
			if s[0] == "PARRY":
				m.parry_flash = maxf(0.28 - p.t, 0.0)
			m.fall = move_toward(m.fall, 1.0 if s[0] == "KO" else 0.0, DT * (2.2 if s[0] == "KO" else 20.0))
			m.animate(DT)
			m._apply_pose(DT)
			_look(f)
			if folder != "" and f in picture_at:
				await _picture(f * DT)
			f += 1
	if folder != "":
		_save()

func _length(s: Array) -> float:
	if s[1] > 0:
		return s[1]
	var mv: Dictionary = p.S.MOVES[s[0]]
	return mv.windup + mv.active + mv.recover

func _enter(s: Array, length: float) -> void:
	p.t = 0.0
	p.state_length = maxf(length, {"PARRIED": p.S.PARRY_STUN, "STAGGERED": p.S.STAGGER_TIME}.get(s[0], 0.0))
	duel.phase = duel.Phase.FIGHT
	if s[0] == "REST":
		p.state = st.IDLE
		duel.phase = duel.Phase.INTRO
	elif s[0] == "WIN":
		p.state = st.IDLE
		duel.phase = duel.Phase.OVER
		duel.over_time = 9.0
	elif s[0] == "PARRY":
		p.state = st.IDLE
	elif p.S.MOVES.has(s[0]):
		p.move_id = s[0]
		p.move = p.S.MOVES[s[0]]
		p.state = st.ATTACK
	else:
		p.state = st[s[0]]

func _look(frame: int) -> void:
	if not report.has(clip):
		report[clip] = {"touch": {}, "grip": 0.0, "jump": 0.0}
	var r: Dictionary = report[clip]
	var b = m.body
	for o in b.overlaps(m.now):
		if o[2] > TOUCH_LIMIT:
			var key := "%s in %s" % [o[0], o[1]]
			if not r.touch.has(key) or r.touch[key][0] < o[2]:
				r.touch[key] = [o[2], frame * DT]
	if b.off_handle > r.grip:
		r.grip = b.off_handle
		r["grip_at"] = frame * DT
	var hands: Array = [b.pos[b.id.handR], b.pos[b.id.handL], b.sword_at + b.sword_basis.x * 0.8]
	if not last_hands.is_empty():
		for i in 3:
			var d: float = hands[i].distance_to(last_hands[i]) * (1.0 if i < 2 else 0.4)
			if d > r.jump:
				r.jump = d
				r["jump_at"] = frame * DT
	last_hands = hands

func _failed() -> int:
	var n := 0
	for c in report:
		var r: Dictionary = report[c]
		if not r.touch.is_empty() or r.grip > GRIP_LIMIT or r.jump > JUMP_LIMIT or r.has("face"):
			n += 1
	return n

func _print() -> void:
	for c in report:
		var r: Dictionary = report[c]
		var bad: Array = []
		for k in r.touch:
			bad.append("%s %d mm (%.2f s)" % [k, roundi(r.touch[k][0] * 1000), r.touch[k][1]])
		if r.grip > GRIP_LIMIT:
			bad.append("lost grip %d mm (%.2f s)" % [roundi(r.grip * 1000), r.grip_at])
		if r.jump > JUMP_LIMIT:
			bad.append("jump %d mm (%.2f s)" % [roundi(r.jump * 1000), r.jump_at])
		if r.has("face"):
			bad.append(r.face)
		if bad.is_empty():
			if not c.contains("cut_off"):
				print("OK    ", c)
		else:
			print("BUG   ", c, ":  ", ",  ".join(bad))
	print("%d of %d moves have problems" % [_failed(), report.size()])

# --- Film strips ---

func _picture(time: float) -> void:
	var pair: Array = []
	var feet: Vector3 = p.position
	for view in ([0.0, 25.0] if faces else [25.0, 100.0]):
		var a := deg_to_rad(view)
		var forward: Vector3 = p.forward().rotated(Vector3.UP, a)
		var target := feet + Vector3(0, 0.98 * tall + (0.25 if who == "ganzo" else 0.0), 0)
		duel.camera.fov = 30
		duel.camera.position = target + forward * (3.9 if who == "ronin" else 5.4) + Vector3(0, 0.40, 0)
		duel.camera.look_at(target)
		if faces and view == 0.0:       # in front of his face, wherever his head is
			var i: int = m.body.id.head
			var head: Transform3D = m.skeleton.global_transform * m.skeleton.get_bone_global_pose(i)
			target = head * Vector3(0, 0.045, 0.03)
			duel.camera.fov = 26
			duel.camera.position = target + head.basis * Vector3(-0.22, 0.02, 1.0).normalized() * 0.80
			duel.camera.look_at(target, head.basis.y)
		for l in duel.find_children("*", "DirectionalLight3D", true, false):
			l.rotation_degrees = Vector3(-42, rad_to_deg(p.rotation.y) + 180 + view + 30, 0)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var h := img.get_height()
		var w := int(h * 0.82)
		img = img.get_region(Rect2i((img.get_width() - w) / 2, 0, w, h))
		img.resize(394, 480, Image.INTERPOLATE_LANCZOS)
		pair.append(img)
	shots.append(pair)

func _save() -> void:
	if shots.is_empty():
		return
	var sheet := Image.create(394 * shots.size(), 960, false, shots[0][0].get_format())
	for i in shots.size():
		for v in 2:
			sheet.blit_rect(shots[i][v], Rect2i(0, 0, 394, 480), Vector2i(i * 394, v * 480))
	sheet.save_jpg(folder.path_join(clip + ".jpg"), 0.88)
