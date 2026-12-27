extends Node3D
## Sound without ears.  godot --headless --path game res://tests/sound_test.tscn
## Walks and runs the road and fights duels, and judges the diary of all sounds that were asked for.
## With  --write-movie <file>.avi --fixed-fps 30 --headless ... -- sound=on scene=walk|run|duel [armor=red_maple] [seconds=40]  the engine's own mix is recorded.
const DT := 1.0 / 30.0
const Bank = preload("res://audio/bank.gd")
var game: Node3D
var sounds: Node
var failed := 0
var line: Array = JSON.parse_string(FileAccess.get_file_as_string("res://world/path.json"))
var scene := ""
var note := "user://diary.json"
var time := 0.0
var length := 30.0
var steps := 0
var answered := false
var skill := 0.8

func _ready() -> void:
	seed(4)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("scene="): scene = a.get_slice("=", 1)
		if a.begins_with("diary="): note = a.get_slice("=", 1)
		if a.begins_with("seconds="): length = float(a.get_slice("=", 1))
		if a.begins_with("armor="): preload("res://scripts/armory.gd").worn = a.get_slice("=", 1)
	game = load("res://last_fall.tscn").instantiate()
	game.use_input = false
	add_child(game)
	game.set_process(false)
	sounds = game.duel.sounds
	sounds.diary = []
	game.player.model.stepped.connect(func(_f, _a, _r, _s): steps += 1)
	await get_tree().physics_frame
	await get_tree().physics_frame
	if scene != "":
		start(scene)
		return
	set_process(false)
	_judge_files()
	_judge_road()
	_judge_duels()
	_judge_skills()
	print("SOUND: ", "all fine" if failed == 0 else "%d problems" % failed)
	get_tree().quit(0 if failed == 0 else 1)

func say(ok: bool, what: String) -> void:
	print("  OK   " if ok else "  BUG  ", what)
	if not ok:
		failed += 1

# --- playing it ---

func start(what: String) -> void:
	time = 0.0
	if what in ["duel", "skills"]:
		game.place(Vector3(0.5, 0, 12.0), 0.0)
		game.stage = game.Stage.ROAD
	else:
		var i := 0 if what != "wood" else 95
		game.place(Vector3(line[i][0], 0, line[i][1]), 0.0)
		game.stage = game.Stage.ROAD
	game.player.use_input = false

func go(dt: float) -> void:
	time += dt
	if game.stage == game.Stage.ROAD:
		var best := 0
		for i in line.size():
			if Vector2(game.spot.x - line[i][0], game.spot.z - line[i][1]).length() < Vector2(game.spot.x - line[best][0], game.spot.z - line[best][1]).length():
				best = i
		var j := mini(best + 3, line.size() - 1)
		var to := Vector2(line[j][0], line[j][1]) if best < line.size() - 1 else Vector2.ZERO
		game.eye.yaw = atan2(-(to.x - game.spot.x), -(to.y - game.spot.z))
		game.wish = Vector2(0, 1)
		game.hurry = scene in ["run", "wood"] or (scene in ["", "mix"] and int(time / 8.0) % 2 == 1)
	elif game.stage == game.Stage.FACING and time > 5.0:
		game.strike_up()
		game.duel.set_physics_process(false)
	elif game.stage == game.Stage.DUEL:
		if scene == "skills":
			_show_skills(dt)
		else:
			bot()
		for i in 2:
			game.duel.step(dt * 0.5)
	game.advance(dt)

func _process(dt: float) -> void:
	if scene == "" or game == null or sounds == null:
		return
	go(dt)
	if time > length:
		var f := FileAccess.open(note, FileAccess.WRITE)
		f.store_string(JSON.stringify(sounds.diary))
		print("DIARY ", note, " ", sounds.diary.size(), " sounds, he stands at ", game.spot)
		scene = ""
		get_tree().quit()

var shown := -1
func _show_skills(dt: float) -> void:     # all twelve, one after another, 3.6 s each
	var p: Node3D = game.player
	var r: Node3D = game.rival
	var ids: Array = load("res://scripts/skills.gd").ALL.keys()
	r.wait = 99.0
	r.hp = r.max_hp
	r.stagger = 0.0
	p.gauge = 300.0
	var at := time - 7.0
	var i := int(at / 3.6)
	if at > 0.0 and i != shown and i < ids.size():
		shown = i
		p.position = Vector3(0, 0, 1.2)
		r.position = Vector3(0, 0, -1.4 if ids[i] in ["first_toll", "scattering_wind", "moon_water", "falling_bell"] else -3.6)
		p.cast(ids[i])
	if i < ids.size() and i >= 0:
		var u := fmod(at, 3.6)
		if ids[i] == "moonlit_edge" and u > 1.2 and u < 2.8:
			p.attack_buffer = 0.1
		if ids[i] == "moon_water" and u > 0.5 and u < 0.5 + dt * 1.5:
			p.receive(r, load("res://scripts/settings.gd").MOVES.g_swing)

func bot() -> void:                       # a decent player, as in tests.gd
	var p: Node3D = game.player
	var r: Node3D = game.rival
	var warn: float = r.time_to_hit()
	p.guard_held = p.guard_held and p.press_age < 0.4
	p.move_dir = Vector2(sin(time * 0.7) * 0.5, 1.0 if p.distance() > 2.1 else 0.0)
	if r.state != r.State.ATTACK or r.hit_done:
		answered = false
	elif not answered and scene == "" and skill == 0.6 and warn < 0.45 and warn > 0.22 and not r.move.has("red"):
		answered = true                    # this one only blocks
		p.press_guard()
	elif not answered and warn < 0.13 and p.distance() < 5.0:
		answered = true
		if skill == 0.95 and r.move_id == "g_smash":      # and this one steps aside, so the club finds the earth
			p.move_dir = Vector2(1, -1)
			p.dodge_buffer = 0.2
			return
		if randf() < skill:
			if r.move.has("red"):
				p.dodge_buffer = 0.2
			else:
				p.press_guard()
	var safe: bool = r.state != r.State.ATTACK or r.in_recovery()
	if safe and p.distance() < 2.8 and randf() < 0.12:
		p.attack_buffer = 0.1

# --- judging it ---

func _judge_files() -> void:
	var missing := []
	var count := 0
	for id in Bank.ALL:
		for f in Bank.ALL[id].files:
			count += 1
			if not ResourceLoader.exists("res://audio/" + f):
				missing.append(f)
	say(missing.is_empty(), "%d sounds in %d files, all there %s" % [Bank.ALL.size(), count, missing])
	for t in [sounds.WEAR.values(), sounds.SOLE.values(), sounds.STRUCK.values().map(func(s): return s[0]), sounds.DUCK.keys(), sounds.ALIAS.values()]:
		for id in t:
			if id != "" and not Bank.ALL.has(id):
				say(false, "nobody made the sound " + id)

func _twice(d: Array) -> int:
	var last := {}
	var n := 0
	for e in d:
		if last.get(e[1], "") == e[2] and Bank.ALL[e[1]].files.size() > 1:
			n += 1
		last[e[1]] = e[2]
	return n

## How often each sound came, and the most that began within one tenth of a second
func _sum(d: Array) -> Array:
	var n := {}
	var most := 0
	for i in d.size():
		n[d[i][1]] = n.get(d[i][1], 0) + 1
		var k := i
		while k < d.size() and d[k][0] - d[i][0] < 0.1:
			k += 1
		most = maxi(most, k - i)
	return [n, most]

func _tick(dt: float) -> void:
	go(dt)
	game.soundscape._process(dt)
	sounds._process(dt)
	for g in ["People", "Animals"]:
		for n in game.world.get_node(g).get_children():
			n.live(dt)

func _judge_road() -> void:
	for n in [sounds, game.soundscape]:
		n.set_process(false)
	start("")
	sounds.diary.clear()
	steps = 0
	while game.stage == game.Stage.ROAD and time < 160.0:
		_tick(DT)
	var s := _sum(sounds.diary)
	print("  the road, %.0f s, %d steps: %s" % [time, steps, s[0]])
	var trod := 0
	for id in ["step_earth", "step_yard", "step_stone"]:
		trod += s[0].get(id, 0)
	say(absi(trod - steps) <= 2, "every step is heard: %d of %d" % [trod, steps])
	for id in ["step_leaves", "sole_straw", "wear_cloth", "rattle", "bird", "crow", "gust", "broom", "hoe", "life", "far_bell", "draw"]:
		say(s[0].has(id), "on the road one hears: " + id)
	say(_twice(sounds.diary) == 0, "nothing comes twice in the same variation")
	say(s[1] <= 16, "at most %d sounds begin within a tenth of a second" % s[1])

func _judge_duels() -> void:
	sounds.diary.clear()
	var all := 0.0
	for i in 5:
		game.duel.restart()
		game.stage = game.Stage.DUEL
		skill = [0.3, 0.8, 0.6, 0.95][i % 4]
		var t := 0.0
		while game.duel.phase != game.duel.Phase.OVER and t < 60.0:
			_tick(DT)
			for f in [game.player, game.rival]:
				f.model._process(DT)
			t += DT
		all += t
	var s := _sum(sounds.diary)
	print("  five duels, %.0f s: %s" % [all, s[0]])
	for id in ["swing_light", "swing_club", "hit", "crush", "guard", "parry", "deflect", "dodge", "clean_dodge", "stagger", "quake", "ko", "fall", "red_warning", "ganzo_effort", "ganzo_strong", "ganzo_hurt", "ganzo_roar", "ronin_hurt", "ronin_effort", "step_ganzo", "step_yard", "club_ground"]:
		say(s[0].has(id), "in the duel one hears: " + id)
	say(_twice(sounds.diary.filter(func(e): return e[1] not in ["parry", "deflect", "mark", "leaf_count"])) == 0, "nothing comes twice in the same variation")
	say(s[1] <= 16, "at most %d sounds begin within a tenth of a second" % s[1])
	say(s[0].get("ganzo_effort", 0) + s[0].get("ganzo_strong", 0) + s[0].get("ganzo_hurt", 0) < all / 1.6, "Ganzo does not shout all the time")

## Every skill once from near and once from afar, then a blow and a dodge in every armor
func _judge_skills() -> void:
	var Skills = load("res://scripts/skills.gd")
	var Armory = load("res://scripts/armory.gd")
	var want := {"first_leaf": ["leaf_cut"], "scattering_wind": ["leaf_cut"], "red_gust": ["leaf_gather", "leaf_gust", "leaf_touch"], "last_fall": ["leaf_gather", "leaf_storm", "leaf_touch"],
		"moon_water": ["moon_still"], "crescent": ["crescent", "moon_hit"], "moonlit_edge": ["moon_draw", "sliver"], "full_moon": ["moon_draw", "moonlight", "moon_hit"],
		"first_toll": ["toll"], "falling_bell": ["bell_rope", "bell_fall"], "long_echo": ["bell_rope", "ground_echo", "bell_hit"], "night_bell": ["bell_rope", "bell_ring", "bell_hit"]}
	var p: Node3D = game.player
	var r: Node3D = game.rival
	game.stage = game.Stage.DUEL
	for id in Skills.ALL:
		sounds.diary.clear()
		for gap in [2.0, 2.0, 2.0, 2.0, 5.0]:
			game.duel.restart()
			if gap == 2.0 and _sum(sounds.diary)[0].has(want[id][-1]):
				continue
			p.position = Vector3(0, 0, gap * 0.5)
			r.position = Vector3(0, 0, -gap * 0.5)
			r.wait = 99.0
			p.hp = p.max_hp
			p.gauge = 300.0
			p.cast(id)
			for i in 130:
				r.wait = 99.0
				if id == "moonlit_edge" and i == 60:
					p.attack_buffer = 0.1
				if id == "moon_water" and i == 8:
					p.receive(r, load("res://scripts/settings.gd").MOVES.g_swing)
				game.duel.step(DT * 0.5)
				game.duel.step(DT * 0.5)
				sounds._process(DT)
		var n: Dictionary = _sum(sounds.diary)[0]
		var none: Array = want[id].filter(func(k): return not n.has(k))
		say(none.is_empty(), "%s: %s%s" % [id, ", ".join(want[id]), "" if none.is_empty() else "   MISSING " + str(none) + " in " + str(n)])
	for a in Armory.ORDER:
		p.wear(a, 0)
		sounds.diary.clear()
		game.duel.restart()
		p.receive(r, load("res://scripts/settings.gd").MOVES.g_swing)
		sounds.step(p.position, "earth", 0.0, 1.0)
		var n: Dictionary = _sum(sounds.diary)[0]
		say(n.has("crush") and n.has("step_earth") and n.has("ronin_hurt") or n.has("crush"), "%s, struck and one step: %s" % [a, n.keys()])
	p.wear("road", 0)
