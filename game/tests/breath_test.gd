extends Node
## His breath on the road (journey/breath.gd):  godot --headless res://tests/breath_test.tscn
## The rules, the sweet spot of every armor, and the real thing: he runs in the village until he is spent.

const Armory = preload("res://scripts/armory.gd")
const Breath = preload("res://journey/breath.gd")
const DT := 1.0 / 60.0
var failed := 0

func _ready() -> void:
	rules()
	balance()
	await on_the_road()
	print("BREATH: ", "all fine" if failed == 0 else "%d problems" % failed)
	get_tree().quit(0 if failed == 0 else 1)

func say(ok: bool, what: String) -> void:
	print("  OK   " if ok else "  BUG  ", what)
	if not ok:
		failed += 1

func fresh(id: String) -> RefCounted:
	var b = Breath.new()
	b.wear(id)
	b.fill()
	return b

func go(b: RefCounted, seconds: float, wants: bool, moves := -1.0) -> float:
	var v := 0.0
	for i in roundi(seconds / DT):
		v = b.step(DT, wants, (b.rules.run if b.running else b.rules.jog) if moves < 0.0 else moves)
	return v

func rules() -> void:
	print("RULES")
	var b := fresh("road")
	say(is_equal_approx(go(b, 1.0, false, 1.7), Armory.JOG) and b.left == 100.0, "walking costs nothing")
	say(go(b, 5.0, true) == Armory.RUN and absf(b.left - 65.0) < 1.0, "five seconds of running cost 35 (left %.0f)" % b.left)
	var before: float = b.left
	go(b, 0.2, false, 1.7)
	say(b.left == before, "it comes back after a moment, not at once")
	go(b, 1.0, false, 1.7)
	say(absf(b.left - before - 20.0) < 2.0, "then 20 a second (%.0f)" % (b.left - before))
	b = fresh("road")
	var v := go(b, 15.0, true)
	say(b.dry and is_equal_approx(v, Armory.JOG) and v > 1.7 * 2.0, "out of breath he jogs, twice as fast as walking (%.1f m/s)" % v)
	go(b, 5.0, true)
	say(b.running, "and runs on by himself when enough has come back")
	b = fresh("road")
	go(b, 3.0, true, 0.0)
	say(b.left == 100.0, "against a wall it costs nothing")
	b = fresh("red_maple")
	var t := 0.0
	while not b.dry and b.gift == 0.0 and t < 60.0:
		go(b, DT, true)
		t += DT
	say(not b.dry and b.left > 45.0 and b.gift > 0.0, "Red Maple: the first time he runs dry half of it comes back (%.0f)" % b.left)
	go(b, 14.0, true)
	say(b.dry, "but not again so soon")
	b = fresh("paper_names")
	go(b, 2.9, true)
	say(b.left == 100.0, "Paper Names: the first three seconds cost nothing")
	b = fresh("temple_bell")
	go(b, 3.0, true)
	before = b.left
	go(b, 3.0, true)
	say(before - b.left < (100.0 - before) * 0.8, "Temple Bell: once it rolls it costs less")
	b = fresh("heron")
	go(b, 40.0, true)
	say(b.left <= 40.0, "Heron: his last quarter lasts longer, but it ends")

## Nobody may be bad at both. Slow must buy something
func balance() -> void:
	print("ONE BREATH, and 120 m with Run held all the way")
	var road := {}
	for id in Armory.ORDER:
		var w := Breath.worth(id)
		var b := fresh(id)
		var far := 0.0
		var time := 0.0
		while far < 120.0:
			far += b.step(DT, true, b.rules.run if b.running else b.rules.jog) * DT
			time += DT
		w.time = time
		if road.is_empty():
			road = w
		say((w.metres >= road.metres * 1.05 or b.rules.run >= Armory.RUN * 0.97) and b.rules.jog >= 1.7 * 1.5 and time < road.time * 1.35,
			"%-12s runs %.1f m/s for %4.1f s = %3.0f m, jogs %.1f m/s, fresh after %.1f s, 120 m in %.0f s" % [id, b.rules.run, w.seconds, w.metres, b.rules.jog, w.full, time])

func on_the_road() -> void:
	print("IN THE VILLAGE")
	var game: Node3D = load("res://last_fall.tscn").instantiate()
	game.use_input = false
	add_child(game)
	game.set_process(false)
	for f in [game.player, game.rival]:
		f.model.set_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	game.stage = game.Stage.ROAD
	for id in ["road", "temple_bell", "red_maple"]:
		game.player.wear(id)
		game.place(Vector3(0, 0, 124), 0.0)
		game.hurry = true
		var last := 0.0
		var pull := 0.0
		var slowest := 9.0
		var went_dry := false
		var again := false
		var turn := 0
		var straight := 0.0
		for i in 60 * 60:                 # up and down the village street
			if game.spot.z < 104.0: turn = 1
			if game.spot.z > 124.0: turn = 0
			game.wish = Vector2(0, 1) if turn == 0 else Vector2(0, -1)
			game.eye.yaw = 0.0
			game.eye.untouched = 0.0
			game.advance(DT)
			var v: float = game.velocity.length()
			straight = straight + DT if absf(angle_difference(game.facing, game.aim)) < 0.02 else 0.0      # after a turn he needs a moment to be quick again
			if game.breath.dry and straight > 0.8:
				if went_dry:
					slowest = minf(slowest, v)
				if absf(v - game.breath.rules.jog) < 0.15:
					went_dry = true
				pull = maxf(pull, absf(v - last) / DT)
			elif went_dry and not game.breath.dry:
				again = true
				break
			last = v
		say(went_dry and again and slowest > game.breath.rules.jog * 0.9, "%s: spent, he jogs at %.1f m/s, never slower, then runs again" % [id, slowest])
		say(pull < 14.0, "%s: the change of pace is soft (%.1f m/s2)" % [id, pull])
	game.player.wear("road")
