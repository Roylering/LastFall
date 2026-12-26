extends Node
## Every rule of the skills, the chain, the calm look, what flies, and the armor styles:
##   godot --headless res://tests/skill_test.tscn [-- skills chain fly calm rival styles tree]

const S = preload("res://scripts/settings.gd")
const Skills = preload("res://scripts/skills.gd")
const Armory = preload("res://scripts/armory.gd")
const DT := 1.0 / 60.0
var duel
var p
var r
var failed := 0
var heard: Array = []

func _ready() -> void:
	duel = load("res://main.tscn").instantiate()
	add_child(duel)
	duel.set_physics_process(false)
	p = duel.player
	r = duel.rival
	p.use_input = false
	var which := Array(OS.get_cmdline_user_args()).filter(func(a): return not a.contains("="))
	for t in ["skills", "chain", "fly", "calm", "rival", "styles", "tree"]:
		if which.is_empty() or t in which:
			print(t.to_upper())
			call("test_" + t)
	print("SKILLS: ", "all fine" if failed == 0 else "%d problems" % failed)
	get_tree().quit(1 if failed else 0)

func check(what: String, ok: bool, more := "") -> void:
	print(("  OK   " if ok else "  BUG  ") + what + ("" if ok or more == "" else "   (" + more + ")"))
	if not ok:
		failed += 1

## Both stand still; he has a full gauge
func fresh(gap := 2.0, armor := "road", gauge := 300.0) -> void:
	p.wear(armor)
	duel.restart()
	p.position = Vector3(0, 0, gap / 2)
	r.position = Vector3(0, 0, -gap / 2)
	p.face_opponent(1.0)
	r.face_opponent(1.0)
	r.wait = 999.0
	r.circle = 0.0
	r.circle_time = 999.0
	r.rng.seed = 3
	p.gauge = gauge
	r.seen_skills = {}
	r.walk_speed = 0.0
	p.gauge_passive = 0.0

func deaf() -> void:                       # Ganzo does not answer skills or blows
	r.blind = 999.0

func run(seconds: float) -> void:
	for i in int(round(seconds / DT)):
		duel.step(DT)

func until(done: Callable, most := 6.0) -> float:
	var t := 0.0
	while t < most and not done.call():
		duel.step(DT)
		t += DT
	return t

func lost() -> float:
	return r.max_hp - r.hp

func count(kind: String) -> int:
	return duel.event_counts.get(kind, 0)

func open_up() -> void:                    # he stands staggered without end, so everything hits
	r.set_state(r.State.PARRIED, 99.0)

# ---------- one skill ----------

func test_skills() -> void:
	for id: String in Skills.ALL:
		var it: Dictionary = Skills.ALL[id]
		fresh(2.2)
		open_up()
		var ok: bool = p.cast(id)
		var spent: float = 300.0 - p.gauge
		if id == "moon_water":
			run(0.4)
			r.set_state(r.State.IDLE)
			p.receive(r, S.MOVES.g_kick)
		until(func(): return p.state == p.State.IDLE, 8.0)
		run(1.5)
		var does: bool = lost() > 0.0 or p.edge_left > 0.0
		check("%s costs %d, does its work (%.0f damage, %.0f stagger)" % [it.name, it.cost, lost(), r.stagger], ok and spent == it.cost * 100.0 and does and p.state == p.State.IDLE and p.beat in [it.beat, 0], "spent %.0f" % spent)
	fresh(2.0, "road", 90.0)
	check("without the gauge nothing happens", not p.cast("crescent") and p.state == p.State.IDLE and p.gauge == 90.0)
	fresh(); deaf(); p.attack_buffer = 0.2; run(0.06); p.want("falling_bell"); run(0.05)
	check("a skill breaks into a light blow at once", p.skill == "falling_bell")
	p.want("crescent"); run(0.3)
	check("but not into the wind-up of a skill", p.skill == "falling_bell")
	fresh(2.0); deaf(); p.cast("falling_bell"); until(func(): return p.in_recovery())
	var rest: float = p.move.recover
	p.want("first_leaf")
	var after := until(func(): return p.skill == "first_leaf") / rest
	check("a skill that landed gives way to the next after its share", absf(after - S.NEXT_SKILL_HIT[3]) < 0.06, "%.2f" % after)
	fresh(6.0); deaf(); p.cast("falling_bell"); until(func(): return p.in_recovery())
	p.cast_buffer = 9.0; p.cast_id = "first_leaf"
	after = until(func(): return p.skill == "first_leaf") / rest
	check("one that missed only much later", absf(after - S.NEXT_SKILL_MISS) < 0.06, "%.2f" % after)
	fresh(2.0); deaf(); p.cast("falling_bell"); until(func(): return p.in_recovery())
	p.dodge_buffer = 9.0
	after = until(func(): return p.state == p.State.DODGE) / rest
	check("a dodge has to wait for its share too", absf(after - S.DEFEND_AFTER[3]) < 0.06, "%.2f" % after)
	fresh(2.0); deaf(); p.cast("falling_bell"); until(func(): return p.in_recovery())
	p.attack_buffer = 9.0
	until(func(): return p.skill == "")
	check("then light blows flow out of it", p.move_id == "light1")
	fresh(); deaf(); p.cast("crescent"); run(0.1); p.receive(r, S.MOVES.g_swing)
	check("knocked out of the wind-up, half the price comes back", p.state == p.State.HIT and is_equal_approx(p.gauge, 250.0), "%.0f" % p.gauge)
	fresh(); deaf(); p.cast("falling_bell"); run(0.1); p.receive(r, S.MOVES.g_swing)
	check("an armored skill is not stopped by an ordinary blow", p.skill == "falling_bell")
	fresh(2.0); p.cast("moon_water"); run(1.4)
	check("Moon in Water: if nothing comes, more than half returns", is_equal_approx(p.gauge, 260.0), "%.0f" % p.gauge)
	fresh(2.6); r.start_move("g_kick"); run(0.3); p.cast("moon_water"); run(1.2)
	check("it answers what cannot be guarded, unhurt", p.hp == p.max_hp and lost() >= S.MOVES.moon_answer.damage, "hp %.0f, his loss %.0f" % [p.hp, lost()])
	fresh(2.0); r.press_guard(false); r.start_guard(); r.guard_time = 9.0; r.guard_held = true; p.cast("first_toll"); run(0.32)
	check("First Toll breaks a guard", r.state == r.State.HIT and is_equal_approx(lost(), 6.0), "%.1f" % lost())
	fresh(2.0); p.potions = 1; p.hp = 50.0; p.gauge = 0.0; p.want("gourd"); run(1.0)
	check("the gourd needs no gauge, only time", p.hp == 80.0 and p.potions == 0)
	fresh(2.0); deaf(); p.cast("moonlit_edge"); run(1.0); r.position.z = -3.5; p.attack_buffer = 0.2; run(1.0)
	check("Moonlit Edge: a light blow reaches him from afar", lost() == 3.5, "%.1f" % lost())

# ---------- one after the other ----------

func test_chain() -> void:
	fresh(); deaf()
	p.cast("first_leaf"); run(0.55)
	check("an Open that landed opens the chain", p.beat == 1 and p.link_left > 1.5)
	var o: Dictionary = p.offer("scattering_wind")
	check("a Break after it is linked", o.linked and o.beats == 2)
	check("another Open is not", not p.offer("first_toll").linked)
	run(0.2); p.cast("scattering_wind")
	check("linked, its first wind-up is a quarter shorter", is_equal_approx(p.move.windup, S.MOVES.scatter_one.windup * S.LINK_SWIFT))
	until(func(): return p.state == p.State.IDLE)
	check("and it has its third cut", is_equal_approx(lost(), S.MOVES.first_leaf.damage + S.MOVES.scatter_one.damage + S.MOVES.scatter_two.damage + S.MOVES.scatter_three.damage), "%.1f" % lost())
	o = p.offer("falling_bell")
	check("the Close is the third beat and costs one less", o.linked and o.beats == 3 and o.cost == 0)
	var g: float = p.gauge
	p.cast("falling_bell"); run(0.6)
	check("so Falling Bell is free, with half as much stagger again", p.gauge == g and p.beat == 3 and p.beats == 3)
	run(3.0)
	check("the chain ends when time runs out", p.beat == 0)
	fresh(); deaf(); p.cast("full_moon")
	check("a Close without a chain costs all of it", p.gauge == 0.0 and not p.linked)
	until(func(): return p.beat == 3)
	check("what flies counts as landed when it has left the blade", p.beat == 3 and not p.offer("crescent").linked)
	fresh(); deaf()
	for i in 90:
		p.attack_buffer = 0.1
		duel.step(DT)
	check("the end of a light string is a free Open", count("player_chain") >= 1 and p.offer("crescent").linked)
	fresh(); r.start_move("g_swing"); until(func(): return r.time_to_hit() < 0.1); p.press_guard(); run(0.3)
	check("a parry is a free Open", p.beat == 1 and p.link_left > 1.0)
	fresh(); r.start_move("g_kick"); until(func(): return r.time_to_hit() < 0.1); p.start_dodge(Vector2(0, -1)); run(0.3)
	check("a clean dodge is one too", p.beat == 1)
	fresh(); deaf(); p.cast("first_leaf"); run(0.6); p.receive(r, S.MOVES.g_swing)
	check("a blow he takes breaks the chain", p.beat == 0)
	fresh(); deaf(); p.cast("first_leaf"); run(0.6); p.set_state(p.State.GUARD); p.receive(r, S.MOVES.g_swing)
	check("one he blocks does not", p.beat == 1)

# ---------- what flies ----------

func test_fly() -> void:
	fresh(7.0); deaf(); p.cast("crescent"); run(0.45)
	check("a crescent is on its way", duel.waves.size() == 1 and lost() == 0.0)
	check("Ganzo could know when it arrives", duel.coming(r) < 0.5)
	run(0.6)
	check("and reaches him across the yard", is_equal_approx(lost(), S.MOVES.crescent.flying.damage) and duel.waves.is_empty(), "%.1f" % lost())
	fresh(7.0); deaf(); p.cast("crescent"); run(0.3); r.position.x = 2.0; run(1.2)
	check("beside its line nothing happens", lost() == 0.0)
	fresh(7.0); deaf(); p.cast("crescent"); until(func(): return duel.coming(r) < 0.10); r.start_dodge(Vector2(0, 1)); run(0.6)
	check("a dodge goes through it", lost() == 0.0 and count("rival_perfect_dodge") == 1)
	fresh(7.0); deaf(); p.cast("red_gust"); run(1.8)
	check("Red Gust cuts three times", is_equal_approx(lost(), 27.0) and count("rival_hit") == 3, "%.1f in %d" % [lost(), count("rival_hit")])
	check("and drives him back", r.position.z < -4.0, "%.1f" % r.position.z)
	fresh(5.0); deaf(); p.cast("last_fall"); run(4.0)
	check("Last Fall: eight cuts, the last one the hardest", count("rival_hit") == 8 and is_equal_approx(lost(), 7 * 6.0 + 24.0), "%.1f in %d" % [lost(), count("rival_hit")])
	check("one skill counts as one hit for his patience", r.hits_in_row <= 1)
	fresh(5.0); deaf(); p.cast("night_bell"); run(5.0)
	check("The 108th Bell: three rings", count("rival_hit") >= 2 and r.stats.damage == 0.0, "%d" % count("rival_hit"))
	fresh(6.0); deaf(); r.press_guard(false); r.blind = 0.0; r.start_guard(); r.guard_time = 9.0; r.guard_held = true; p.cast("crescent"); run(1.0)
	check("he can block light", is_equal_approx(lost(), S.MOVES.crescent.flying.damage * 0.25), "%.1f" % lost())
	fresh(6.0); r.press_guard(false); r.start_guard(); r.guard_time = 9.0; r.guard_held = true; p.cast("long_echo"); run(1.8)
	check("but not the echo in the ground", lost() >= 15.0)
	fresh(4.0); deaf(); p.cast("crescent"); run(0.2); p.receive(r, S.MOVES.g_kick); run(0.6)
	check("knocked out before it left, nothing flies", lost() == 0.0)
	fresh(6.0); r.press_guard(true); r.start_guard(); p.cast("crescent"); until(func(): return duel.coming(r) < 0.05); r.press_age = 0.0; r.parry_ok = true; run(0.3)
	check("parrying what flies never opens the one who sent it", p.state != p.State.PARRIED)

# ---------- the calm look ----------

func test_calm() -> void:
	fresh(3.0, "road", 0.0)
	duel.look_calmly()
	check("it opens without any gauge", duel.phase == duel.Phase.CALM)
	r.start_move("g_swing")
	for i in 60:
		duel.set("calm_breath", duel.calm_breath - DT)
		duel.step(DT * S.PAUSE_TIME_SCALE)
	check("time crawls, it does not stand still", r.t > 0.04 and r.t < 0.08, "%.3f" % r.t)
	p.gauge = 300.0
	p.want("falling_bell")
	duel.step(DT)
	check("a skill closes it and starts", duel.phase == duel.Phase.FIGHT and p.skill == "falling_bell")
	check("just after it Guard is no parry", duel.calm_lock > 0.2)
	fresh(); p.set_state(p.State.STAGGERED, 3.0); duel.look_calmly()
	check("not while he is staggered", duel.phase == duel.Phase.FIGHT)
	fresh(); duel.calm_breath = 0.5; duel.look_calmly()
	check("not without breath for it", duel.phase == duel.Phase.FIGHT)

# ---------- Ganzo learns ----------

func test_rival() -> void:
	var avoided := [0, 0]
	for round_ in 2:
		for i in 60:
			fresh(4.0)
			r.rng.seed = 100 + i
			if round_ == 1:
				r.seen_skills = {"crescent": [0.0, 0.0, 0.0]}
			p.cast("crescent")
			run(1.0)
			avoided[round_] += int(lost() < S.MOVES.crescent.flying.damage - 0.1)
	check("he rarely avoids a new skill, mostly one he has just seen three times (%d and %d of 60)" % avoided, avoided[0] < 18 and avoided[1] > 36)
	var out := 0
	for i in 40:
		fresh(4.0)
		r.rng.seed = 300 + i
		r.seen_skills = {"full_moon": [0.0, 0.0, 0.0]}
		p.cast("full_moon")
		run(2.0)
		out += int(count("rival_dodge") > 0 and lost() == 0.0)
	check("he steps out of moonlight at the right moment (%d of 40)" % out, out > 18)
	fresh(3.0); r.set_state(r.State.STAGGERED, 9.0); r.seen_skills = {"full_moon": [0.0, 0.0, 0.0, 0.0]}; p.cast("full_moon"); run(1.8)
	check("not when he is staggered", lost() > 80.0, "%.0f" % lost())

# ---------- the armor changes the fight ----------

func light(blows: int) -> Array:
	var ids := []
	for i in blows:
		p.attack_buffer = 9.0
		var last: int = p.serial
		until(func(): return p.serial != last, 3.0)
		p.attack_buffer = 0.0
		ids.append(p.move_id)
		until(func(): return p.in_recovery() or p.state != p.State.ATTACK, 3.0)
	return ids

func parry_now() -> void:
	r.start_move("g_swing")
	until(func(): return r.time_to_hit() < 0.1)
	p.press_guard()
	run(0.2)

func test_styles() -> void:
	fresh(); deaf()
	check("Road Clothes: three light blows, then again from the first", light(4) == ["light1", "light2", "light3", "light1"])
	# Night Tide
	fresh(2.0, "night_tide"); deaf(); p.attack_buffer = 0.2; run(0.08); p.dodge_buffer = 0.2; run(0.05)
	check("Night Tide: a dodge breaks off a blow before it lands", p.state == p.State.DODGE and lost() == 0.0)
	run(0.6)
	check("the next blow rushes in", light(1) == ["tide_dash"])
	fresh(2.0, "night_tide"); deaf(); open_up()
	var ids := light(3)
	var before: float = p.position.z
	run(0.4)
	check("the third slips back", ids[2] == "tide_third" and p.position.z - before > 1.5, "%s %.1f" % [ids, p.position.z - before])
	fresh(2.0, "road"); deaf(); p.attack_buffer = 0.2; run(0.08); p.dodge_buffer = 0.05; run(0.04)
	check("in Road Clothes he cannot", p.state == p.State.ATTACK)
	# Temple Bell
	fresh(2.0, "temple_bell", 0.0); deaf()
	check("Temple Bell: two slow blows", light(3) == ["bell_one", "bell_two", "bell_one"])
	fresh(2.0, "temple_bell", 0.0); p.press_guard(false); p.start_guard(); r.start_move("g_swing"); run(0.8)
	check("a blocked blow rings: gauge for him, stagger and a push for Ganzo", p.gauge >= p.style.guard.gauge and r.stagger >= p.style.guard.stagger - 1.0 and p.distance() > 2.2, "%.0f %.0f %.1f" % [p.gauge, r.stagger, p.distance()])
	fresh(2.0, "temple_bell"); deaf(); p.attack_buffer = 0.2; run(0.1); p.receive(r, S.MOVES.g_swing)
	check("a light blow of his is not stopped", p.state == p.State.ATTACK)
	# Heron
	fresh(2.0, "heron", 0.0); r.start_move("g_kick"); until(func(): return r.time_to_hit() < 0.1); p.start_dodge(Vector2(0, -1)); run(0.2)
	check("Heron: a clean dodge gives 45 gauge and blinds him", is_equal_approx(p.gauge, 45.0) and r.blind > 0.8, "%.0f %.1f" % [p.gauge, r.blind])
	r.wait = 0.0; run(0.3)
	check("the next light blow is a riposte across the gap", light(1) == ["heron_stab"] and p.riposte > 0.0 or lost() > 8.0)
	run(0.2)
	check("and it lands hard", lost() >= 13.9, "%.1f" % lost())
	fresh(2.0, "heron"); parry_now()
	check("a parry only deflects", p.stats.parries == 1 and r.state != r.State.PARRIED and p.riposte == 0.0)
	# Red Maple
	fresh(2.0, "red_maple"); deaf(); open_up()
	check("Red Maple: a fourth, turning blow", light(4) == ["light1", "light2", "light3", "maple_fourth"])
	run(0.5)
	check("four different blows, four leaves", p.leaves == 4, "%d" % p.leaves)
	var l: float = lost()
	p.cast("first_leaf"); run(0.6)
	check("a skill makes it five: Full Red", p.leaves == 5 and count("player_style") >= 5)
	p.cast("falling_bell")
	run(2.2)
	check("the next skill lets them all fall: five cuts more, gauge back", p.leaves == 0 and is_equal_approx(lost() - l, S.MOVES.first_leaf.damage + S.MOVES.falling_bell.damage + 5.0 * p.style.leaves.flying.damage) and p.gauge >= 99.0 + p.style.leaves.gauge, "%d %.0f %.0f" % [p.leaves, lost() - l, p.gauge])
	fresh(2.0, "red_maple"); parry_now()
	check("a parry brings two leaves", p.leaves == 2)
	p.receive(r, S.MOVES.g_swing)
	check("a blow he takes costs two", p.leaves == 0)
	fresh(2.0, "red_maple"); deaf(); open_up(); p.cast("falling_bell"); run(1.0)
	check("after a Close the year turns: an Open links again", p.offer("first_leaf").linked and p.offer("first_leaf").cost == 1 and not p.offer("falling_bell").linked)
	# Moon Bear
	fresh(2.0, "moon_bear", 0.0); r.blind = 9.0; p.receive(r, S.MOVES.g_swing)
	var hurt: float = p.max_hp - p.hp
	check("Moon Bear: pain fills the gauge", is_equal_approx(p.gauge, hurt * p.style.grudge.gauge) and is_equal_approx(p.warm, hurt), "%.0f" % p.gauge)
	run(0.3); light(3); run(0.2)
	check("the third blow wins a share back", p.hp > p.max_hp - hurt + 0.5 and p.hp < p.max_hp, "%.1f" % (p.hp - p.max_hp + hurt))
	run(p.style.grudge.seconds + 0.3)
	check("after a moment it is lost", p.warm == 0.0)
	fresh(2.0, "moon_bear"); deaf(); open_up()
	check("his third blow leaps", light(3)[2] == "bear_third")
	# Paper Names
	fresh(2.0, "paper_names", 0.0); r.start_move("g_swing"); until(func(): return r.time_to_hit() < 0.27); p.press_guard(); p.guard_held = true; run(0.35)
	check("Paper Names: an earlier Guard still parries, for a whole segment", p.stats.parries == 1 and p.gauge >= 100.0, "%.0f" % p.gauge)
	p.guard_held = false
	check("and is answered in a blink", light(1) == ["paper_cut"])
	run(0.1)
	check("which cuts deep", is_equal_approx(lost(), 6.0 * 2.4), "%.1f" % lost())
	fresh(2.0, "paper_names"); p.press_guard(); run(0.6)
	check("a guard he holds drops by itself", p.state == p.State.IDLE)
	p.press_guard(); run(0.1)
	check("until it is pressed again", p.state == p.State.GUARD)
	# Bare
	fresh(2.0, "bare", 0.0)
	duel.restart()
	check("Bare: he begins with two segments", p.gauge == p.style.start_gauge)
	p.gauge = 100.0
	check("a skill he cannot pay for costs health", p.cast("red_gust") and p.hp == p.max_hp - p.style.blood.health and p.gauge == 0.0, "%.0f" % p.hp)
	fresh(2.0, "bare", 0.0); p.hp = p.style.blood.health - 1.0
	check("never his last", not p.cast("crescent") and p.hp > 0.0)
	p.wear("road")

# ---------- the tree ----------

func test_tree() -> void:
	var kept := FileAccess.get_file_as_bytes(Skills.NOTE) if FileAccess.file_exists(Skills.NOTE) else PackedByteArray()
	var was := Skills.chosen.duplicate()
	var t: CanvasLayer = load("res://scripts/loadout.gd").new()
	add_child(t)
	t.setup(null)
	Skills.chosen = Skills.FIRST.duplicate()
	t.show_it(true)
	t.take("crescent")
	check("a fourth skill is refused, with a reason", t.picked.size() == 3 and t.says != "")
	t.take("full_moon", 0)
	check("a number puts it into that slot", t.picked == ["full_moon", "scattering_wind", "falling_bell"])
	check("a crown without its way cannot be finished", not t.finish() and t.open and t.says.contains("Full Moon"))
	t.take("crescent", 1)
	t.take("falling_bell")
	check("with one it can", t.finish() and not t.open and Skills.chosen == ["full_moon", "crescent"])
	Skills.chosen = []
	Skills.remember()
	check("it is remembered", Skills.chosen == ["full_moon", "crescent"])
	t.show_it(true)
	for way: Vector2 in [Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT, Vector2.RIGHT]:
		t._go(way)
	var all := {}
	for start: String in Skills.ALL:                    # every skill can be reached with the keys
		t.at = "first_leaf"
		var open_ := ["first_leaf"]
		all = {"first_leaf": true}
		while not open_.is_empty():
			var from: String = open_.pop_back()
			for way: Vector2 in [Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT]:
				t.at = from
				t._go(way)
				if not all.has(t.at):
					all[t.at] = true
					open_.append(t.at)
		break
	check("the keys reach all twelve", all.size() == 12, "%d" % all.size())
	t.show_it(false)
	Skills.chosen = was
	if kept.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Skills.NOTE))
	else:
		FileAccess.open(Skills.NOTE, FileAccess.WRITE).store_buffer(kept)
