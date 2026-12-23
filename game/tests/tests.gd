extends Node
## Rule checks and simulated duels. Run: godot --headless res://tests/tests.tscn

const S = preload("res://scripts/settings.gd")
const DT := 1.0 / 60.0
var duel
var p
var r
var failed := 0

func check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		failed += 1

func fresh(gap := 2.0) -> void:
	duel.restart()
	p.position = Vector3(0, 0, gap / 2)
	r.position = Vector3(0, 0, -gap / 2)
	p.face_opponent(1.0)
	r.face_opponent(1.0)
	r.wait = 999.0
	r.circle = 0.0
	r.circle_time = 999.0

func run(seconds: float) -> void:
	for i in int(round(seconds / DT)):
		duel.step(DT)

func rival_attack(id: String, act: Callable, before: float) -> void:
	r.start_move(id)
	while r.time_to_hit() > before and r.time_to_hit() < 90:
		duel.step(DT)
	act.call()
	run(0.4)

func _ready() -> void:
	duel = load("res://main.tscn").instantiate()
	add_child(duel)
	duel.set_physics_process(false)
	p = duel.player
	r = duel.rival
	p.use_input = false
	rules()
	simulate()
	print("FAILED: %d" % failed)
	get_tree().quit(1 if failed else 0)

func rules() -> void:
	fresh(); rival_attack("g_swing", func(): pass, 0.1)
	check("unguarded hit does full damage", is_equal_approx(p.hp, 89.0))
	fresh(); rival_attack("g_swing", p.press_guard, 0.1)
	check("guard just before the hit = parry, no damage", p.hp == 100.0 and p.stats.parries == 1)
	check("parry fills gauge", p.gauge > 60.0)
	check("parried rival is thrown open", r.state == r.State.PARRIED)
	p.attack_buffer = 0.2; run(0.4)
	check("riposte does bonus damage", is_equal_approx(r.max_hp - r.hp, 7.0))
	fresh(); rival_attack("g_swing", p.press_guard, 0.35)
	check("early guard only guards", p.stats.parries == 0 and is_equal_approx(p.hp, 100 - 11 * 0.25))
	fresh(); rival_attack("g_swing", func(): p.press_guard(); p.guard_held = false; p.press_age = 0.1; p.press_guard(), 0.1)
	check("mashing guard does not parry", p.stats.parries == 0)
	fresh(); rival_attack("g_kick", p.press_guard, 0.1)
	check("red attack goes through guard", is_equal_approx(p.hp, 91.0))
	fresh(); rival_attack("g_kick", func(): p.dodge_buffer = 0.2, 0.1)
	check("dodge avoids red attack", p.hp == 100.0)

	# Ganzo's skills
	fresh(); r.start_move("g_storm1")
	var caught := 0
	for i in 400:
		if r.state == r.State.ATTACK and r.time_to_hit() < 0.1 and p.state == p.State.IDLE:
			p.press_guard(); p.guard_held = false
			caught += 1
		duel.step(DT)
		if r.state != r.State.ATTACK: break
	check("Iron Storm keeps coming until the third parry", p.stats.parries == 3 and r.move_id == "g_storm3" and r.state == r.State.PARRIED and p.hp == 100.0)
	fresh(); r.start_move("g_storm1"); run(3.0)
	check("Iron Storm hits three times if you do nothing", is_equal_approx(p.hp, 100.0 - 9 - 9 - 16))
	fresh(7.0); r.start_move("g_quake"); p.move_dir = Vector2.ZERO; run(1.3)
	var after: float = p.hp
	run(0.9)
	check("the shockwave reaches you after he lands", after == 100.0 and is_equal_approx(p.hp, 88.0))
	fresh(7.6); r.start_move("g_quake")
	for i in 200:
		if not duel.waves.is_empty() and p.state == p.State.IDLE and p.hp == 100.0:
			var w: Dictionary = duel.waves[0]
			if Vector2(p.position.x - w.at.x, p.position.z - w.at.z).length() - w.radius < 0.9 and duel.event_counts.get("player_perfect_dodge", 0) == 0: p.start_dodge(Vector2(0, 1))
		duel.step(DT)
	check("dodging through the shockwave avoids it", p.hp == 100.0 and duel.event_counts.get("player_perfect_dodge", 0) >= 1)
	fresh(); r.gauge = 120.0; r.wait = 0.0; r.last_skill = "g_quake"; r.rng.seed = 1
	for i in 40:
		if r.state == r.State.IDLE: r.wait = 0.0; r.gauge = maxf(r.gauge, 120.0)
		if r.move_id == "g_storm1": break
		duel.step(DT)
	check("skills cost him a segment", r.move_id != "g_storm1" or r.gauge < 40.0)

	fresh(5.0); p.gauge = 300.0
	duel.open_plan()
	var before: Vector3 = r.position
	check("pause opens with gauge", duel.phase == duel.Phase.PLANNING)
	for id in ["dash_strike", "heavy_cut", "potion", "heavy_cut"]: duel.add_command(id)
	check("queue stops at three", duel.plan.size() == 3)
	p.hp = 50.0
	duel.release_plan(); r.state = r.State.PARRIED; r.state_length = 5.0
	run(3.5)
	check("queue ran in order and hit", duel.event_counts.get("rival_hit", 0) == 2)
	check("potion healed", duel.event_counts.get("player_heal", 0) == 1 and p.potions == 1)
	check("gauge was spent", p.gauge < 20.0)
	fresh(); duel.open_plan()
	check("pause needs a segment", duel.phase == duel.Phase.FIGHT)
	fresh(); p.gauge = 300; p.release_queue(["heavy_cut", "heavy_cut"]); run(0.1); p.receive(r, S.MOVES.g_smash)
	check("heavy hit breaks the queue, unused gauge kept", p.queue.is_empty() and p.gauge > 190)
	fresh(); r.stagger = 98; r.receive(p, S.MOVES.light1)
	check("full meter staggers", r.state == r.State.STAGGERED)
	run(2.9); check("stagger lasts 3 seconds", r.state == r.State.STAGGERED)
	run(0.4); check("then ends and resets", r.state != r.State.STAGGERED and r.stagger == 0.0)
	fresh(); r.hp = 1; r.receive(p, S.MOVES.light1)
	check("zero health ends the duel", duel.phase == duel.Phase.OVER and duel.player_won)

## A stand-in player. skill = chance to answer an attack correctly.
var answered := false
var answer := ""
func bot(skill: float, use_queue: bool) -> void:
	var warn: float = r.time_to_hit()
	p.guard_held = p.guard_held and p.press_age < 0.4
	p.move_dir = Vector2(0, 1.0 if p.distance() > 2.1 else 0.0)
	if r.state != r.State.ATTACK or r.hit_done:
		answered = false
	elif not answered and warn < 0.13 and p.distance() < 5.0:
		answered = true
		if randf() < skill:
			if r.move.has("red"):
				p.dodge_buffer = 0.2
			else:
				p.press_guard()
	for w in duel.waves:
		var gap: float = Vector2(p.position.x - w.at.x, p.position.z - w.at.z).length() - w.radius
		if not w.done and gap > 0.0 and gap < 1.0 and not w.has("seen"):
			w.seen = true
			if randf() < skill:
				p.dodge_buffer = 0.2
	if use_queue and p.segments() >= 2 and p.state == p.State.IDLE and warn > 90:
		duel.open_plan()
		if p.hp < 45 and p.potions > 0: duel.add_command("potion")
		if p.distance() > 3: duel.add_command("dash_strike")
		for i in 3: duel.add_command("heavy_cut")
		duel.release_plan()
	var safe: bool = r.state != r.State.ATTACK or r.in_recovery()
	if safe and p.distance() < 2.8 and randf() < 0.12:
		p.attack_buffer = 0.1

func simulate() -> void:
	seed(5)
	r.rng.seed = 5
	for setup in [["never defends", 0.0, true], ["beginner 35%", 0.35, true], ["decent 60%", 0.6, true], ["good 80%", 0.8, true], ["good, never pauses", 0.8, false]]:
		var wins := 0
		var time := 0.0
		var parries := 0
		var stuck := 0
		var n := 30
		for i in n:
			duel.restart()
			while duel.phase != duel.Phase.OVER and duel.clock < 600:
				bot(setup[1], setup[2])
				duel.step(DT)
			if duel.phase != duel.Phase.OVER: stuck += 1
			elif duel.player_won: wins += 1
			time += duel.clock
			parries += p.stats.parries
		print("SIM  %-20s wins %d/%d  avg %.0f s  parries %.1f  stuck %d" % [setup[0], wins, n, time / n, float(parries) / n, stuck])
