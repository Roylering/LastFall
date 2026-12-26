extends "res://tests/tests.gd"
## Who wins how often: every armor, and many builds. For tuning; it judges only what must never happen.
##   godot --headless res://tests/balance.tscn [-- duels=40] [armors] [builds] [wear=red_maple] [good=0.6] [masher] [only=red_maple,road]

const Skills = preload("res://scripts/skills.gd")
const BUILDS := {
	"chain": ["first_leaf", "scattering_wind", "falling_bell"], "autumn": ["scattering_wind", "red_gust", "last_fall"], "leaf light": ["first_leaf", "red_gust", "falling_bell"],
	"moon hunter": ["moon_water", "crescent", "full_moon"], "lantern": ["moonlit_edge", "scattering_wind", "falling_bell"], "moon light": ["moon_water", "crescent", "falling_bell"],
	"toll": ["first_toll", "long_echo", "night_bell"], "guard breaker": ["first_toll", "scattering_wind", "falling_bell"], "echo": ["long_echo", "crescent", "falling_bell"],
	"echo and moon": ["long_echo", "crescent", "full_moon"], "wind and moon": ["scattering_wind", "crescent", "full_moon"], "wind and bells": ["scattering_wind", "falling_bell", "night_bell"]}

var total := {}
var masher := false

func _ready() -> void:
	duel = load("res://main.tscn").instantiate()
	add_child(duel)
	duel.set_physics_process(false)
	p = duel.player
	r = duel.rival
	p.use_input = false
	var args := Array(OS.get_cmdline_user_args())
	var n := 40
	var good := -1.0
	for a in args:
		if a.begins_with("duels="): n = int(a.trim_prefix("duels="))
		if a == "masher": masher = true
		if a.begins_with("good="): good = float(a.trim_prefix("good="))
	if args.has("armors") or not args.has("builds"):
		for id: String in p.Armory.ORDER:
			if args.any(func(a): return a.begins_with("only=") and not id in a.trim_prefix("only=").split(",")):
				continue
			p.wear(id, 0)
			_line(id, n, [0.0, 0.35, 0.6] if good < 0.0 else [good])
	if args.has("builds") or not args.has("armors"):
		for a in args:
			if a.begins_with("wear="): p.wear(a.trim_prefix("wear="), 0)
		if not args.any(func(a): return a.begins_with("wear=")): p.wear("road", 0)
		for id in BUILDS:
			Skills.chosen = BUILDS[id].duplicate()
			_line(id, n, [0.0, 0.35, 0.6] if good < 0.0 else [good])
	print("skill               used  reached him  segments paid  damage  stagger  worth per segment (damage + 0.4 stagger)")
	for id in Skills.ALL:
		if total.has(id):
			var e: Array = total[id]
			print("%-18s %5d  %9d%%  %13.2f  %6.1f  %7.1f  %7.1f" % [id, e[0], roundi(100.0 * e[4] / e[0]), e[1] / e[0], e[2] / e[0], e[3] / e[0], (e[2] + 0.4 * e[3]) / maxf(e[1], 0.5)])
	print("FAILED: %d" % failed)
	get_tree().quit(1 if failed else 0)

func _line(what: String, n: int, levels: Array) -> void:
	var line := "%-15s" % what
	if masher:
		seed(5)
		r.rng.seed = 5
		var m := duels(n, 0.0, "mash")
		line += "  mash: %3d%% %2.0fs" % [roundi(100.0 * m.wins / n), m.time]
		if m.wins > 0.1 * n: failed += 1
	for skill: float in levels:
		seed(5)
		r.rng.seed = 5
		var o := duels(n, skill)
		line += "  %d%%: %3d%% %2.0fs" % [roundi(skill * 100), roundi(100.0 * o.wins / n), o.time]
		if skill == 0.0 and o.wins > 0.15 * n:
			line += " !"
			failed += 1
	for id in pressed:              # all levels together
		var e: Array = total.get_or_add(id, [0, 0.0, 0.0, 0.0, 0])
		for i in 5: e[i] += pressed[id][i]
	print(line, "   ", uses())
