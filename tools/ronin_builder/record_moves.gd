extends "res://tests/animation_check.gd"
## Records the ronin's bones for the viewer page.
var out := {}
var rec: Array = []
var names: Array = []
var tick := 0
func _all() -> void:
	for i in m.skeleton.get_bone_count(): names.append(m.skeleton.get_bone_name(i))
	var L := {"At rest": [["REST", 2.2]], "Draw": [["REST", 0.05], ["IDLE", 0.85]], "Stance": [["IDLE", 2.85]], "Sheathe": [["IDLE", 0.05], ["WIN", 1.5]],
		"Walk": [["IDLE", 1.52, Vector3(0, 0, -1) * 4.2], ["IDLE", 0.35]], "Slash": [["light1", 0.27], ["light2", 0.0], ["IDLE", 0.3]], "Combo": [["light1", 0.27], ["light2", 0.27], ["light3", 0], ["IDLE", 0.3]],
		"Guard": [["GUARD", 1.1], ["IDLE", 0.45]], "Parry": [["GUARD", 0.25], ["PARRY", 0.35], ["IDLE", 0.35]],
		"Dodge": [["DODGE", 0.45, Vector3(1, 0, 0) * 0.01], ["IDLE", 0.35]], "Drink": [["ITEM", 0.8], ["IDLE", 0.35]], "Hit": [["HIT", 0.4], ["IDLE", 0.35]], "Staggered": [["STAGGERED", 3.0], ["IDLE", 0.35]], "Beaten": [["KO", 3.2]]}
	if who != "ganzo":          # the twelve skills, as they come
		var S = load("res://scripts/skills.gd")
		for id: String in S.ALL:
			var steps := []
			for one: String in S.ALL[id].moves: steps.append([one, 0.5 if one == "moon_water" else 0.0])
			if id == "moon_water": steps.append(["moon_answer", 0])
			L[S.ALL[id].name] = steps + [["IDLE", 0.3]]
	if who == "ganzo":
		L = {"At rest": [["REST", 2.2]], "Draw": [["REST", 0.05], ["IDLE", 0.95]], "Stance": [["IDLE", 2.85]], "Sheathe": [["IDLE", 0.05], ["WIN", 1.3]],
			"Walk": [["IDLE", 1.80, Vector3(0, 0, -1) * 2.7], ["IDLE", 0.35]], "Club swing": [["g_swing", 0], ["IDLE", 0.3]], "Two swings": [["g_swing", 0.90], ["g_back", 0], ["IDLE", 0.3]],
			"Overhead smash": [["g_smash", 0], ["IDLE", 0.3]], "Ram": [["g_ram", 0], ["IDLE", 0.3]], "Stomp kick": [["g_kick", 0], ["IDLE", 0.3]],
			"Earthbreaker": [["g_quake", 0], ["IDLE", 0.3]], "Iron Storm": [["g_storm1", 0], ["g_storm2", 0], ["g_storm3", 0], ["IDLE", 0.3]],
			"Guard": [["GUARD", 1.1], ["IDLE", 0.45]], "Hit": [["HIT", 0.4], ["IDLE", 0.35]], "Parried": [["PARRIED", 0.95], ["IDLE", 0.3]], "Staggered": [["STAGGERED", 3.0], ["IDLE", 0.35]], "Beaten": [["KO", 3.2]]}
	for k in L:
		rec = []; tick = 0
		await play(k, L[k])
		out[k] = rec
	var f := FileAccess.open("@OUT@", FileAccess.WRITE)
	var mixes := {}
	for id in (m.book.all() if who == "ganzo" else m.book.EXPRESSIONS.keys()):
		mixes[id] = m.book.mix(id)
	f.store_string(JSON.stringify({"names": names, "clips": out, "expressions": mixes})); f.close()
func _look(frame: int) -> void:
	super(frame)
	if tick % 4 == 0:
		var q: Array = []
		for i in names.size():
			var r: Quaternion = m.skeleton.get_bone_pose_rotation(i)
			q.append([r.x, r.y, r.z, r.w])
		var h: Vector3 = m.skeleton.get_bone_pose_position(m.body.id.hips)
		var turn := Quaternion(Vector3.UP, deg_to_rad(m.now[m.body.SPIN]))      # whole-body turns go into the hips
		var hq: Quaternion = turn * m.skeleton.get_bone_pose_rotation(m.body.id.hips)
		q[m.body.id.hips] = [hq.x, hq.y, hq.z, hq.w]
		h = turn * h
		var T: Array = []
		for b in ["sword", "saya", "gourd", "sode"] + ["sodeR"]:
			var o: Vector3 = m.skeleton.get_bone_pose_position(m.body.id[b])
			T.append([o.x, o.y, o.z])
		var hp: Vector4 = m.body.scabbard_mouth(m.now)
		rec.append([q, [h.x, h.y, h.z], T, 1 if m.now[m.body.SHEATHED] > 0.985 else 0, 1 if hp != Vector4.ZERO else 0, 1 if m.now[m.body.GOURD] >= 0.15 else 0, _face()])
	tick += 1
## What the face shows this instant, blinks included.
func _face() -> Dictionary:
	var out := {}
	for shape in m.face_parts:
		var p: Array = m.face_parts[shape][0]
		var v: float = p[0].get_blend_shape_value(p[1])
		if v > 0.004:
			out[shape] = snappedf(v, 0.001)
	return out
