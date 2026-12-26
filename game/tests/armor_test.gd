extends "res://tests/tests.gd"
## Checks what the armor does in numbers, and plays 100 simulated duels in each.
##   godot --headless res://tests/armor_test.tscn [-- duels=100] [only=night_tide]

const Armory = preload("res://scripts/armory.gd")

func _ready() -> void:
	duel = load("res://main.tscn").instantiate()
	add_child(duel)
	duel.set_physics_process(false)
	p = duel.player
	r = duel.rival
	p.use_input = false
	var n := 100
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("duels="):
			n = int(a.trim_prefix("duels="))
		if a.begins_with("only="):
			only = a.trim_prefix("only=")
	for id: String in Armory.ORDER:
		if only != "" and id != only:
			continue
		var style := 0
		p.wear(id, 0)
		var gear: Dictionary = Armory.ALL[id]
		var pace: float = Armory.pace_of(gear.weight)
		# --- walking and dodging ---
		fresh(12.0)
		p.move_dir = Vector2(1, 0)
		var from: Vector3 = p.position
		var way := 0.0
		for i in 60:
			duel.step(DT)
			way += p.position.distance_to(from)
			from = p.position
		check("%s: walks %.2f m in a second" % [id, way], absf(way - S.WALK_SPEED * pace) < 0.12)
		fresh(12.0)
		p.start_dodge(Vector2(0, -1))
		var t := 0.0
		from = p.position
		while p.state == p.State.DODGE:
			duel.step(DT)
			t += DT
		check("%s: dodges %.2f m in %.2f s" % [id, p.position.distance_to(from), t], absf(p.position.distance_to(from) - S.DODGE_DISTANCE * pace) < 0.2 and absf(t - S.DODGE_TIME / sqrt(pace)) < 0.03)
		# --- a blow, a blocked blow ---
		fresh(); rival_attack("g_swing", func(): pass, 0.1)
		var want: float = S.MOVES.g_swing.damage * (1.0 - gear.crush)
		check("%s: a club swing costs %.1f health" % [id, 100.0 - p.hp], absf(100.0 - p.hp - want) < 0.05)
		fresh()
		if gear.style.get("guard", {}).has("lasts"):       # his guard drops by itself: raised after the parry window, before it falls
			rival_attack("g_swing", func(): p.press_age = 9.0; p.press_guard(false), 0.34)
		else:
			rival_attack("g_swing", func(): p.press_age = 9.0; p.press_guard(false), 0.4)
		check("%s: blocked, it costs %.2f" % [id, 100.0 - p.hp], absf(100.0 - p.hp - S.MOVES.g_swing.damage * gear.through_guard) < 0.05)
		# --- simulated duels ---
		seed(5)
		r.rng.seed = 5
		var line := "SIM  %-12s" % id
		for skill: float in [0.0, 0.35, 0.6]:
			var wins := 0
			for i in n:
				duel.restart()
				while duel.phase != duel.Phase.OVER and duel.clock < 600:
					bot(skill)
					duel.step(DT)
				if duel.phase == duel.Phase.OVER and duel.player_won:
					wins += 1
			line += "   defends %d%%: %d of %d" % [roundi(skill * 100), wins, n]
		print(line)
	print("FAILED: %d" % failed)
	get_tree().quit(1 if failed else 0)
