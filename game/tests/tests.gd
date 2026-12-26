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

	fresh(); p.hp = 50.0; p.want("gourd"); run(1.0)
	check("the gourd heals", p.hp == 80.0 and p.potions == 1)
	fresh(); p.gauge = 300.0; p.cast("falling_bell"); run(0.1); p.receive(r, S.MOVES.g_smash)
	check("a heavy blow breaks a skill, half its price comes back", p.state == p.State.HIT and absf(p.gauge - 250.0) < 2.0)
	fresh(); r.stagger = 98; p.strike(S.MOVES.light1, p._blow("light1"))
	check("full meter staggers", r.state == r.State.STAGGERED)
	run(2.9); check("stagger lasts 3 seconds", r.state == r.State.STAGGERED)
	run(0.4); check("then ends and resets", r.state != r.State.STAGGERED and r.stagger == 0.0)
	fresh(); r.hp = 1; p.strike(S.MOVES.light1, p._blow("light1"))
	check("zero health ends the duel", duel.phase == duel.Phase.OVER and duel.player_won)

## A stand-in player. skill = chance to answer an attack correctly. He carries Skills.chosen and fights the way his armor asks for.
## plan "" uses skills as a sensible player would; "none" never; "spam" the first one whenever he can.
var answered := false
var seen := -1
var idea := 0.0
var pressed := {}               # which skills he used, for the report: id -> [times, segments paid, damage, stagger, times it reached him]
var wish := ""                  # the skill he is saving for now
var wish_age := 0.0
var last_paid := -1

func bot(skill: float, plan = "") -> void:
	if plan == "mash":              # a child with one button
		p.move_dir = Vector2(0, 1)
		p.attack_buffer = 0.1
		return
	var style: Dictionary = p.style
	p.guard_held = p.guard_held and p.press_age < 0.4
	var near := 2.1 if p.edge_left <= 0.0 else 3.6
	p.move_dir = Vector2(0, 1.0 if p.distance() > near else 0.0)
	_defend(skill, style)
	idea -= DT
	if plan is String and plan != "none" and idea <= 0.0:
		idea = 0.12                # he looks at his skills eight times a second
		var id := _choose(plan, skill)
		if id != "":
			var cost: float = p.offer(id).cost
			if p.cast(id):
				var e: Array = pressed.get_or_add(id, [0, 0.0, 0.0, 0.0, 0])
				e[0] += 1
				e[1] += cost
				if id == wish:
					wish = ""
	if p.hp < 40.0 and p.potions > 0 and p.can_cast() and duel.coming(p) > 1.0 and p.distance() > 3.0:
		p.want("gourd")
	var safe: bool = r.state != r.State.ATTACK or r.in_recovery()
	# Strong blows of the Bell and pain of the Bear invite a trade
	if style.has("grudge") and p.warm > 6.0 and duel.coming(p) > 0.3 and not r.move.has("red"):
		safe = true
	if safe and p.distance() < (2.8 if p.edge_left <= 0.0 else 6.0) and randf() < 0.12:
		p.attack_buffer = 0.1

func _defend(skill: float, style: Dictionary) -> void:
	var warn: float = duel.coming(p)
	if warn > 1.0:
		answered = false
		return
	if warn >= 0.13 or answered:
		return
	answered = true
	var red: bool = not duel.waves.filter(func(w): return w.to == p and not w.done).is_empty() or r.move.has("red")
	var dodges: bool = red or style.has("clean")                 # Heron lets everything pass through him
	# He is no machine: a longer moment to react helps him as it helps a person
	if randf() >= pow(skill, S.DODGE_INVINCIBLE / p.dodge_safe() if dodges else S.PARRY_WINDOW / p.parry_window()):
		return
	if dodges:
		p.dodge_buffer = 0.2
	else:
		p.press_guard()

## The best skill for this moment, or ""
func _choose(plan: String, skill: float) -> String:
	if not p.can_cast():
		return ""
	var K = p.Skills
	if plan == "spam":
		return K.chosen[0] if p.offer(K.chosen[0]).can else ""
	var warn: float = duel.coming(p)
	var open: bool = r.state in [r.State.PARRIED, r.State.STAGGERED, r.State.HIT] or (r.in_recovery() and r.move.windup + r.move.active + r.move.recover - r.t > 0.45)
	var long: float = r.state_length - r.t if r.state in [r.State.PARRIED, r.State.STAGGERED] else 0.0      # how long he stays open
	var d: float = p.distance()
	var best := ""
	var worth := 0.0
	wish_age += 0.12
	if wish == "" or wish_age > 12.0 or not K.chosen.has(wish):
		wish = K.chosen[randi() % K.chosen.size()]
		wish_age = 0.0
	for id: String in K.chosen:
		var o: Dictionary = p.offer(id)
		if not o.can or (o.health > 0.0 and p.hp < 45.0):
			continue
		var w := 0.0
		match id:
			"moon_water":
				if warn > 0.12 and warn < 0.60 and randf() < 0.9 * skill and (r.move.has("red") or p.style.has("clean") == false):
					w = 6.0
			"first_leaf":
				if d > 2.9 and d < 7.5 and warn > 0.6: w = 1.5
				elif o.linked: w = 2.0
			"first_toll":
				if d < 3.2 and r.state == r.State.GUARD: w = 5.0
				elif d < 3.0 and warn > 0.5 and p.gauge >= 200.0: w = 1.2
			"moonlit_edge":
				if p.edge_left < 0.5 and warn > 1.0: w = 2.5
			"scattering_wind":
				if d < 3.0 and (open or warn > 1.1): w = 2.0 + (2.0 if o.linked else 0.0)
			"crescent":
				if d < 9.0 and warn > 0.5: w = 1.4 + (2.0 if o.linked else 0.0) + (0.5 if d > 3.0 else 0.0)
			"red_gust":
				if d < 7.0 and warn > 0.65: w = 1.6 + (2.0 if o.linked else 0.0)
			"long_echo":
				if d < 7.0 and warn > 0.75: w = 1.6 + (2.0 if o.linked else 0.0) + (1.0 if r.stagger > 45.0 else 0.0)
			"falling_bell":
				if d < 3.2 and warn > 0.6: w = 1.3 + (2.5 if o.linked else 0.0) + (3.0 if o.cost == 0 else 0.0)
			"last_fall", "night_bell", "full_moon":
				var need: float = S.MOVES[K.ALL[id].moves[0]].windup * (S.LINK_SWIFT if o.linked else 1.0)
				if d < (3.4 if id == "night_bell" else 7.0) and (warn > need or long > need):
					w = 1.0 + (3.0 if o.beats == 3 else 1.5 if o.linked else 0.0) + (4.0 if long > need else 0.0)
					if id == "night_bell":
						w += (2.0 if r.stagger > 35.0 else -1.0) - (9.0 if r.state == r.State.STAGGERED else 0.0)
		if not _fits(id, o, w):
			w = 0.0
		if w > worth:
			worth = w
			best = id
	return best if worth > 0.0 and randf() < 0.75 else ""

## He saves for the skill he wishes for. Others he uses only if they are free, an answer to this very moment, or the step before it
func _fits(id: String, o: Dictionary, w: float) -> bool:
	var K = p.Skills
	if id == wish or o.cost == 0 or w >= 5.0:
		return true
	var step: Dictionary = K.ALL[id]
	var goal: Dictionary = K.ALL[wish]
	return step.beat < goal.beat and p.gauge >= (step.cost + goal.cost - (1 if step.beat == 2 and o.linked else 0)) * 100.0

## n duels. Returns {wins, time, stuck, share: of his skills, stagger}
func duels(n: int, skill: float, plan = "") -> Dictionary:
	var out := {"wins": 0, "time": 0.0, "stuck": 0, "parries": 0.0, "staggers": 0.0, "hp": 0.0}
	pressed = {}
	for i in n:
		duel.restart()
		answered = false
		idea = 0.0
		while duel.phase != duel.Phase.OVER and duel.clock < 400:
			bot(skill, plan)
			var before: Array = [p.stats.damage, r.stagger]
			duel.step(DT)
			var of: String = p.blow.get("skill", "")
			if p.stats.damage > before[0] and pressed.has(of):
				pressed[of][2] += p.stats.damage - before[0]
				pressed[of][3] += maxf(r.stagger - before[1], 0.0)
				if p.blow.serial != last_paid:
					pressed[of][4] += 1
				last_paid = p.blow.serial
		if duel.phase != duel.Phase.OVER: out.stuck += 1
		elif duel.player_won:
			out.wins += 1
			out.hp += p.hp
		out.time += duel.clock / n
		out.parries += float(p.stats.parries) / n
		out.staggers += float(p.stats.staggers) / n
	return out

func simulate() -> void:
	seed(5)
	r.rng.seed = 5
	for setup in [["never defends", 0.0, ""], ["beginner 35%", 0.35, ""], ["decent 60%", 0.6, ""], ["good 80%", 0.8, ""], ["good, no skills", 0.8, "none"], ["decent, one skill only", 0.6, "spam"], ["mashes light blows", 0.0, "mash"]]:
		var o := duels(40, setup[1], setup[2])
		print("SIM  %-22s wins %d/40  avg %.0f s  parries %.1f  staggers %.1f  stuck %d  %s" % [setup[0], o.wins, o.time, o.parries, o.staggers, o.stuck, uses()])
		if setup[1] == 0.0:
			check(setup[0] + ": loses", o.wins <= 2)
		check("no duel hangs", o.stuck == 0)

## "skill times/segments paid/damage per segment" of the last duels
func uses() -> String:
	var out := ""
	for id in pressed:
		out += "%s %d  " % [id, pressed[id][0]]
	return out
