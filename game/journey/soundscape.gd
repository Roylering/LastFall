extends Node3D
## Everything you hear on the road: places, weather, people, animals, his own steps and clothes. journey.gd makes one of these.
## The sounds themselves are played by scripts/sounds.gd. The wind is one for the whole map: when it rises, leaves, cloth and bamboo answer.

const BEDS := ["air_village", "air_forest", "air_yard", "insects"]
const EARSHOT := 45.0

var game: Node3D
var sounds: Node
var beds := {}                            # id -> [player, how much of it is heard now]
var fire: AudioStreamPlayer3D
var wind := 0.4                           # 0 = still, 1 = a gust
var weather := FastNoiseLite.new()
var t := 0.0
var blowing := false
var waits := {}                           # what comes next, and in how many seconds
var spots := {}                           # kind -> where such a thing stands
var leaf_beds: Array = []                 # [x, z, radius]
var flagstones: Array = []
var last_stage := -1
var later: Array = []                     # [seconds, what to do]
var beat := {}                            # person -> where they are in their work
var ran := {}
var dressed := ""
var turned := 0.0
var next_breath := 0.0
var was_dry := false
var last_gift := 0.0

func setup(g: Node3D) -> void:
	game = g
	sounds = game.duel.sounds
	process_mode = Node.PROCESS_MODE_ALWAYS
	weather.seed = randi()
	weather.frequency = 0.045
	game.player.model.stepped.connect(_on_step)
	for k in ["Bamboo", "Banner", "Washing", "Farm", "Town", "Gate", "Campfire", "Cedar", "Great", "Dead"]:
		spots[k] = []
	for group in ["Village", "Path", "Forest", "Arena"]:
		for piece in game.world.get_node(group).get_children():
			var kind := str(piece.name).get_slice(" ", 0)
			if spots.has(kind):
				spots[kind].append(piece.global_position)
			elif kind == "Flagstone":
				flagstones.append([piece.global_position.x, piece.global_position.z, 0.75 * piece.transform.basis.x.length()])
	for piece in game.world.get_node("Plants").get_children():
		if str(piece.name).begins_with("Leaves"):
			leaf_beds.append([piece.global_position.x, piece.global_position.z, 1.3 * piece.transform.basis.x.length()])
	for id in ["bird", "crow", "bamboo", "tree", "flap", "banner", "house", "life", "far_bell", "leaf", "cough", "snuffle"]:
		waits[id] = randf_range(1.0, 7.0)
	waits.far_bell = randf_range(14.0, 30.0)      # one of the first things he hears, once
	if sounds.silent:
		return
	for id in BEDS:
		var p := AudioStreamPlayer.new()
		p.stream = sounds.endless(id)
		p.bus = "World"
		p.volume_db = -80.0
		add_child(p)
		p.play(randf() * p.stream.get_length() * 0.8)
		beds[id] = [p, 0.0]
	fire = AudioStreamPlayer3D.new()
	fire.stream = sounds.endless("fire")
	fire.bus = "World"
	fire.unit_size = sounds.Bank.ALL.fire.near
	fire.max_distance = sounds.Bank.ALL.fire.reach
	fire.volume_db = sounds.Bank.ALL.fire.level
	fire.max_db = 0.0
	add_child(fire)
	if spots.Campfire.size() > 0:
		fire.global_position = spots.Campfire[0] + Vector3(0, 0.3, 0)
		fire.play()

# --- Where he is ---

## How much of each place he hears here: village, forest, yard. The same lines along which the light changes (world.gd, mood).
func places(at: Vector3) -> Array:
	var wood := smoothstep(100.0, 76.0, at.z)
	var yard := smoothstep(33.0, 20.0, Vector2(at.x, at.z).length())
	return [(1.0 - wood) * (1.0 - yard), wood * (1.0 - yard), yard]

func _process(dt: float) -> void:
	if game == null or game.player == null:
		return
	var here: Vector3 = game.player.global_position
	var p := places(here)
	var fight: float = 1.0 if game.stage == game.Stage.DUEL else 0.0
	t += dt
	wind = clampf(0.45 + weather.get_noise_1d(t * 6.0) * 1.1, 0.0, 1.0)
	_hear_beds(p, fight, dt)
	if get_tree().paused:
		return
	_stage_changes()
	for i in range(later.size() - 1, -1, -1):
		later[i][0] -= dt
		if later[i][0] <= 0.0:
			var what: Callable = later[i][1]
			later.remove_at(i)
			what.call()
	_weather(here, p, fight, dt)
	_people(here, dt)
	_breath(dt)
	turned = maxf(turned - dt, 0.0)
	if turned <= 0.0 and absf(game.player.model.turning) > 3.2 and game.stage == game.Stage.ROAD:
		turned = randf_range(1.2, 2.5)
		sounds.rustle(here + Vector3(0, 1.0, 0), 0.8)
	_wardrobe()

func _hear_beds(p: Array, fight: float, dt: float) -> void:
	# Before and in the duel the yard holds its breath
	var want := {"air_village": p[0] * lerpf(0.75, 1.0, wind), "air_forest": p[1] * lerpf(0.6, 1.0, wind) + p[0] * 0.18, "air_yard": p[2] * lerpf(1.0, 0.7, fight), "insects": p[1] * 0.9 + p[0] * 0.35 * (1.0 - wind)}
	for id in beds:
		var b: Array = beds[id]
		b[1] = lerpf(b[1], want[id], 1.0 - exp(-dt * 0.9))
		b[0].volume_db = linear_to_db(maxf(sqrt(b[1]), 0.0001)) + float(sounds.Bank.ALL[id].level)

# --- Weather and beasts ---

func _due(id: String, dt: float, least: float, most: float) -> bool:
	waits[id] -= dt
	if waits[id] > 0.0:
		return false
	waits[id] = randf_range(least, most)
	return true

func _around(here: Vector3, near: float, far: float, up: float) -> Vector3:
	var a := randf() * TAU
	var d := randf_range(near, far)
	return here + Vector3(cos(a) * d, up, sin(a) * d)

func _nearest(kind: String, here: Vector3, reach: float) -> Variant:
	var some: Array = spots[kind].filter(func(q): return q.distance_to(here) < reach)
	return some.pick_random() if some.size() > 0 else null

func _weather(here: Vector3, p: Array, fight: float, dt: float) -> void:
	var life := 1.0 - fight               # in the duel the world keeps still
	if not blowing and wind > 0.74:       # a gust sets in: leaves run, and what hangs, moves
		blowing = true
		sounds.play("gust", _around(here, 5.0, 11.0, 0.3), (0.9 if p[1] > 0.4 else 0.6) * lerpf(1.0, 0.6, fight))
		waits.flap = minf(waits.flap, randf_range(0.3, 1.2))
		waits.banner = minf(waits.banner, randf_range(0.3, 1.2))
		waits.bamboo = minf(waits.bamboo, randf_range(0.6, 1.6))
		waits.tree = minf(waits.tree, randf_range(1.0, 3.0))
	elif wind < 0.45:
		blowing = false
	if _due("flap", dt, 2.5, lerpf(12.0, 5.0, wind)):
		var at = _nearest("Washing", here, 28.0) if randf() < 0.6 else _nearest("Town", here, 22.0)
		if at != null:
			sounds.play("flap", at + Vector3(0, 1.6, 0), lerpf(0.35, 0.9, wind))
	if _due("banner", dt, 1.6, lerpf(9.0, 4.0, wind)):
		var at = _nearest("Banner", here, 45.0)
		if at != null:
			sounds.play("flap", at + Vector3(0, 3.0, 0), lerpf(0.5, 1.2, wind) * lerpf(1.0, 0.6, fight), -3.0)
	if _due("bamboo", dt, 2.0, lerpf(14.0, 5.0, wind)):
		var at = _nearest("Bamboo", here, 34.0)
		if at != null:
			sounds.play("bamboo", at + Vector3(0, 2.5, 0), lerpf(0.5, 1.0, wind))
	if _due("tree", dt, 9.0, 26.0) and p[1] > 0.3:
		var at = _nearest("Cedar", here, 24.0)
		if at != null:
			sounds.play("tree", at + Vector3(0, 5.0, 0), lerpf(0.4, 0.9, wind))
	if _due("bird", dt, 2.5, 11.0) and life > 0.5:
		var many: float = p[0] * 0.8 + p[1] * 0.75 + p[2] * 0.12
		if randf() < many:
			sounds.play("bird", _around(here, 9.0, 26.0, randf_range(3.0, 9.0)), randf_range(0.5, 1.0))
	if _due("crow", dt, 13.0, 38.0) and life > 0.5:
		if randf() < p[0] * 0.35 + p[1] * 0.6 + p[2] * 0.9:
			sounds.play("crow", _around(here, 18.0, 42.0, randf_range(8.0, 16.0)), randf_range(0.6, 1.0))
	if _due("house", dt, 5.0, 17.0):
		var at = _nearest("Farm" if randf() < 0.5 else "Town", here, 16.0)
		if at != null:
			sounds.play("house", at + Vector3(0, 1.8, 0), randf_range(0.5, 1.0))
	if _due("life", dt, 6.0, 19.0) and p[0] > 0.25:
		var far := Vector3(randf_range(-32.0, 32.0), 1.5, randf_range(122.0, 142.0))
		if randf() < 0.25:
			sounds.play("dog", far, 1.1)
		else:
			sounds.play("life", far, randf_range(0.6, 1.0) * p[0])
	if _due("far_bell", dt, 95.0, 190.0) and life > 0.5:
		sounds.play("far_bell", here + Vector3(-60.0, 25.0, 60.0), 1.0)

# --- The people keep to their work, and you hear it ---

func _people(here: Vector3, dt: float) -> void:
	for who in game.world.get_node("People").get_children():
		var at: Vector3 = who.global_position
		if at.distance_to(here) > EARSHOT:
			continue
		match who.who:
			"woman":                      # villager.gd, _sweep: the stroke begins with each round of 2.5 s
				var u := fposmod(who.t, 2.5) / 2.5
				if u < beat.get(who, 0.0) and who.work > 0.6:
					sounds.play("broom", at + who.global_basis * Vector3(0.1, 0.1, 0.66), lerpf(0.5, 1.0, who.work))
				beat[who] = u
			"farmer":                     # _hoe: the blade falls at 0.52 of 3.1 s
				var u := fposmod(who.t, 3.1) / 3.1
				if u >= 0.515 and beat.get(who, 1.0) < 0.515 and who.work > 0.6:
					sounds.play("hoe", at + who.global_basis * Vector3(0, 0.05, 0.9))
				beat[who] = u
			"old_man":
				if who.puffing > 0.95 and beat.get(who, 0.0) <= 0.95:
					sounds.play("pipe", at + Vector3(0, 0.9, 0))
				beat[who] = who.puffing
				if _due("cough", dt, 16.0, 48.0) and who.puffing < 0.1:
					sounds.play("old_cough", at + Vector3(0, 0.9, 0))
	for a in game.world.get_node("Animals").get_children():
		var at: Vector3 = a.global_position
		if a.kind == "shiba" and at.distance_to(here) < 12.0 and _due("snuffle", dt, 6.0, 17.0):
			sounds.play("dog_snuffle", at + Vector3(0, 0.45, 0))
		if a.running and not ran.get(a, false):
			sounds.play("deer_run", a)
		ran[a] = a.running

# --- What he does ---

func _on_step(_foot: String, at: Vector3, run: float, on_stairs: bool) -> void:
	sounds.step(at, "stone" if on_stairs or _on(flagstones, at) else ("yard" if Vector2(at.x, at.z).length() < 21.0 else "earth"), leaves_at(at), run)

func _on(list: Array, at: Vector3) -> bool:
	for q in list:
		if (q[0] - at.x) * (q[0] - at.x) + (q[1] - at.z) * (q[1] - at.z) < q[2] * q[2]:
			return true
	return false

## Leaves lie in heaps under the maples, and thinly all over the forest floor
func leaves_at(at: Vector3) -> float:
	if _on(leaf_beds, at):
		return 1.0
	return places(at)[1] * randf_range(0.15, 0.55)

func _stage_changes() -> void:
	var now: int = game.stage
	if now == last_stage:
		return
	if last_stage >= 0:
		match now:
			game.Stage.ROAD:
				if last_stage == game.Stage.TITLE:
					sounds.play("confirm")
			game.Stage.FACING:            # he draws; Ganzo breathes out through his nose
				sounds.play("draw", game.player.position + Vector3(0, 1.1, 0))
				later.append([1.3, func(): if game.stage == game.Stage.FACING: sounds.play("ganzo_scoff", game.rival.position + Vector3(0, 1.8, 0))])
			game.Stage.DUEL:
				sounds.play("begin")
			game.Stage.TITLE:
				sounds.play("sheathe", game.player.position + Vector3(0, 1.1, 0))
	last_stage = now

## His breath (journey/breath.gd): the emptier he is, the quicker and louder; empty, he pants; then it comes back
func _breath(dt: float) -> void:
	if game.stage != game.Stage.ROAD or not "breath" in game:
		return
	var b = game.breath
	var mouth: Vector3 = game.player.position + Vector3(0, 1.55, 0)
	var spent: float = b.winded()
	if b.dry and not was_dry:
		sounds.play("breath_dry", mouth)
		next_breath = 2.3
	elif was_dry and not b.dry:
		sounds.play("breath_back", mouth)
		next_breath = 1.6
	if b.gift > 0.9 and last_gift < 0.5:
		sounds.play("second_wind", mouth)
		next_breath = 1.4
	was_dry = b.dry
	last_gift = b.gift
	next_breath -= dt
	if next_breath <= 0.0 and (b.running or spent > 0.35):
		next_breath = lerpf(1.35, 0.82, spent) * randf_range(0.94, 1.06)
		sounds.play("breath_run", mouth, lerpf(0.35, 1.25, spent) if b.running else spent)

func _wardrobe() -> void:
	var worn: String = "%s %d" % [sounds.wearing.worn, sounds.wearing.style]
	if dressed != "" and worn != dressed:
		sounds.play("dress")
		var w: String = sounds.WEAR.get(sounds.wearing.worn, "")
		if w != "":
			later.append([0.45, func(): sounds.play(w, game.player.position + Vector3(0, 1.1, 0), 2.0)])
	dressed = worn
