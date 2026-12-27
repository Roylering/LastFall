extends Node
## The sound engine. Which sounds exist, and how loud each is: audio/bank.gd (written by tools/sound_builder/build.py).
## play(id, where, loud) plays one; event() turns what the fighters report into sound; calm(true) lets time sink.
## The road, its people and the weather are in journey/soundscape.gd, which plays through this node.

const Bank = preload("res://audio/bank.gd")

## The groups the player can turn up and down, with the names a menu can show. volume(), set_volume()
const GROUPS := {"Master": "Everything", "World": "Nature", "Steps": "Steps and clothes", "Fight": "Fight", "Voices": "Voices", "Menu": "Menus"}
const NOTE := "user://sound.cfg"
const VOICES_3D := 30
const VOICES_FLAT := 8
const ALIAS := {"heavy": "hit_heavy", "undo": "back", "wear": "dress"}

const WEAR := {"road": "wear_cloth", "night_tide": "wear_cloth", "temple_bell": "wear_bronze", "heron": "wear_cloth", "red_maple": "wear_lacquer", "moon_bear": "wear_straw", "paper_names": "wear_paper", "bare": ""}
const SOLE := {"road": "sole_straw", "night_tide": "sole_straw", "temple_bell": "sole_iron", "heron": "sole_bare", "red_maple": "sole_boot", "moon_bear": "sole_boot", "paper_names": "sole_straw", "bare": "sole_bare"}
const STRUCK := {"road": ["on_lacquer", 0.45], "night_tide": ["wear_cloth", 1.0], "temple_bell": ["on_bronze", 1.0], "heron": ["wear_cloth", 1.0], "red_maple": ["on_lacquer", 1.0], "moon_bear": ["on_straw", 1.0], "paper_names": ["on_paper", 1.0], "bare": ["", 0.0]}

## Which swing belongs to a move: [sound, seconds from its beginning to its strongest moment]. Moves not named here go by weight.
const SWING := {"g_kick": ["swing_foot", 0.14], "g_ram": ["swing_foot", 0.14], "first_toll": ["swing_foot", 0.14], "bell_one": ["swing_heavy", 0.150], "bell_two": ["swing_heavy", 0.150], "bear_third": ["swing_heavy", 0.150],
	"moon_answer": ["moon_answer", 0.09], "crescent": ["swing_light", 0.085], "crescent_back": ["swing_light", 0.085]}
## Leaves fly along with these
const LEAFY := ["first_leaf", "scatter_one", "scatter_two", "scatter_three", "red_gust", "last_fall", "maple_fourth"]
## What gathers before the blow: [sound, seconds until it is full]. It is full exactly when the blow falls.
const GATHER := {"red_gust": ["leaf_gather", 0.84], "last_fall": ["leaf_gather", 0.84], "moonlit_edge": ["moon_draw", 1.10], "full_moon": ["moon_draw", 1.10], "moon_water": ["moon_still", 0.0],
	"falling_bell": ["bell_rope", 0.62], "long_echo": ["bell_rope", 0.62], "night_bell_one": ["bell_rope", 0.62], "night_bell_two": ["bell_rope", 0.62], "night_bell_three": ["bell_rope", 0.62]}
## What flies: [its sound, the sound when it meets someone, how loud that is]
const FLYING := {"leaves": ["leaf_cut", "leaf_touch", 0.8], "leaf_gust": ["leaf_gust", "leaf_touch", 1.0], "leaf_storm": ["leaf_storm", "leaf_touch", 1.0], "leaf_fall": ["leaf_storm", "leaf_touch", 0.9],
	"sliver": ["sliver", "moon_hit", 0.45], "crescent": ["crescent", "moon_hit", 0.9], "moonlight": ["moonlight", "moon_hit", 1.4], "ground_echo": ["ground_echo", "bell_hit", 1.2], "bell_ring": ["bell_ring", "bell_hit", 1.0], "quake": ["quake_run", "crush", 0.8]}
const MET := {"falling_bell": "bell_fall", "first_toll": "toll"}      # skills whose own voice is heard when they land
const NO_SWING := ["", 0.0]
const LIGHT := ["swing_light", 0.085]
const HEAVY := ["swing_heavy", 0.150]
const CLUB := ["swing_club", 0.255]
const TO_GROUND := ["g_smash"]            # moves whose weapon ends on the earth
## How far nature steps back, and for how long, when something great happens
const DUCK := {"parry": [-10.0, 0.30], "deflect": [-6.0, 0.18], "stagger": [-10.0, 0.45], "ko": [-16.0, 2.4], "quake": [-9.0, 0.45], "hit_heavy": [-5.0, 0.12], "crush": [-5.0, 0.12], "begin": [-8.0, 0.8],
	"moonlight": [-12.0, 0.7], "leaf_storm": [-9.0, 1.2], "bell_ring": [-10.0, 0.6], "bell_fall": [-9.0, 0.35], "moon_answer": [-8.0, 0.3]}

var loudness := {}                        # group -> 0 to 1, as the player set it

var wearing: GDScript                      # armory.gd: what he wears. Loaded, not preloaded, or it is still in memory when the game ends
var silent := false                       # headless: nothing is loaded and nothing sounds, but everything is decided as usual
var diary = null                          # tests put an array here and find every sound in it: [seconds, id, file, dB, semitones, place]
var clock := 0.0
var streams := {}
var pool: Array = []                      # {node, rank, since, id, db, rate}
var flat: Array = []
var last_file := {}                       # id -> which variation came last
var last_time := {}                       # id -> when
var quiet_until := {}                     # a voice needs time between two cries
var cues := {}                            # fighter -> what his blow still has to say
var feet := {}                            # fighter -> phase of his steps
var soon: Array = []                      # [when, id, who]: a man cries out a moment after he is struck
var flights: Array = []                   # what is in the air: [duel.gd wave, the player that sounds with it]
var duck := 0.0                           # dB, now
var duck_to := 0.0
var duck_time := 0.0
var sunk := 0.0                           # 0 = time runs, 1 = the calm look
var calm_on := false
var calm_voice: AudioStreamPlayer
var hush := 0.0                           # 0 to 1: the pause menu lies over everything
var streak := 0                           # parries in a row: each sings one step higher
var streak_age := 99.0
var applied := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	wearing = load("res://scripts/armory.gd")
	silent = DisplayServer.get_name() == "headless" and not OS.get_cmdline_user_args().has("sound=on")
	remember()
	_make_buses()
	if silent:
		return
	for id in Bank.ALL:
		for f in Bank.ALL[id].files:
			ResourceLoader.load_threaded_request("res://audio/" + f, "AudioStream", false, ResourceLoader.CACHE_MODE_REUSE)
	for i in VOICES_3D:
		var p := AudioStreamPlayer3D.new()
		p.panning_strength = 0.75
		p.max_db = 0.0
		p.attenuation_filter_db = -14.0
		p.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(p)
		pool.append({"node": p, "rank": 0, "since": 0.0, "id": "", "db": 0.0, "rate": 1.0, "follow": null})
	for i in VOICES_FLAT:
		var p := AudioStreamPlayer.new()
		add_child(p)
		flat.append({"node": p, "rank": 0, "since": 0.0, "id": "", "db": 0.0, "rate": 1.0, "follow": null})
	calm_voice = AudioStreamPlayer.new()
	calm_voice.bus = "Menu"
	add_child(calm_voice)

# --- Buses and volume ---

func _make_buses() -> void:
	for b in ["World", "Steps", "Fight", "Voices", "Menu"]:
		if AudioServer.get_bus_index(b) >= 0:
			continue
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, b)
		AudioServer.set_bus_send(i, "Master")
		if b != "Menu":
			var low := AudioEffectLowPassFilter.new()
			low.cutoff_hz = 20000.0
			low.resonance = 0.4
			AudioServer.add_bus_effect(i, low)
			AudioServer.set_bus_effect_enabled(i, 0, false)
	var master := AudioServer.get_bus_index("Master")
	if AudioServer.get_bus_effect_count(master) == 0:
		var end := AudioEffectHardLimiter.new()          # many blows at once must never crack
		end.ceiling_db = -1.0
		AudioServer.add_bus_effect(master, end)

## For the settings: group is a key of GROUPS, amount 0 to 1. It is remembered.
func set_volume(group: String, amount: float) -> void:
	loudness[group] = clampf(amount, 0.0, 1.0)
	applied.clear()
	var f := ConfigFile.new()
	for g in loudness:
		f.set_value("volume", g, loudness[g])
	f.save(NOTE)

func volume(group: String) -> float:
	return loudness.get(group, 1.0)

func remember() -> void:
	var f := ConfigFile.new()
	if silent or f.load(NOTE) != OK:
		return
	for g in GROUPS:
		loudness[g] = clampf(float(f.get_value("volume", g, 1.0)), 0.0, 1.0)

func _set_bus(b: String, db: float, cutoff: float) -> void:
	var v := volume(b)
	db = -80.0 if v <= 0.001 else db + linear_to_db(v * v)      # squared: the middle of the slider sounds like the middle
	var last: Array = applied.get(b, [999.0, 0.0])
	if absf(last[0] - db) < 0.02 and absf(last[1] - cutoff) < cutoff * 0.01:
		return
	applied[b] = [db, cutoff]
	var i := AudioServer.get_bus_index(b)
	AudioServer.set_bus_volume_db(i, db)
	if AudioServer.get_bus_effect_count(i) > 0 and b != "Master":
		AudioServer.set_bus_effect_enabled(i, 0, cutoff < 19000.0)
		(AudioServer.get_bus_effect(i, 0) as AudioEffectLowPassFilter).cutoff_hz = cutoff

# --- Playing ---

func _stream(f: String) -> AudioStream:
	if not streams.has(f):
		var path := "res://audio/" + f
		var s: AudioStream = ResourceLoader.load_threaded_get(path) if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE else load(path)
		streams[f] = s
	return streams[f]

## A stream that never ends, for the soundscape
func endless(id: String) -> AudioStream:
	if silent or not Bank.ALL.has(id):
		return null
	var s := _stream(Bank.ALL[id].files[0])
	if s is AudioStreamOggVorbis:
		s.loop = true
	return s

## Plays one sound. at: a place in the world, or a node it stays with; null = no place, for menus.
## loud: 1 = as it was made. semis: higher or lower. which: a certain variation; -1 = any but the last one. from: seconds to skip.
func play(id: String, at: Variant = null, loud := 1.0, semis := 0.0, which := -1, from := 0.0) -> Node:
	id = ALIAS.get(id, id)
	if not Bank.ALL.has(id) or loud <= 0.01:
		return null
	var b: Dictionary = Bank.ALL[id]
	var rank: int = b.get("rank", 2)
	if rank < 2 and clock - last_time.get(id, -9.0) < 0.035:
		return null
	last_time[id] = clock
	var n: int = b.files.size()
	if which < 0:
		which = randi() % n
		if n > 1 and which == last_file.get(id, -1):
			which = (which + 1 + randi() % (n - 1)) % n
	which = which % n
	last_file[id] = which
	semis += randf_range(-1.0, 1.0) * float(b.get("vary", 0.0))
	var db: float = b.level + linear_to_db(loud) + (randf_range(-1.5, 1.0) if rank < 2 else randf_range(-0.5, 0.5))
	var spot = at.global_position if at is Node3D and at.is_inside_tree() else (at if at is Vector3 else null)
	if diary != null:
		diary.append([clock, id, b.files[which], db, semis, spot])
	if DUCK.has(id) and loud > 0.6:
		_step_back(DUCK[id][0], DUCK[id][1])
	if silent:
		return null
	var v = _free_voice(flat if spot == null else pool, rank)
	if v == null:
		return null
	var p: Node = v.node
	p.stop()
	p.stream = _stream(b.files[which])
	p.bus = b.bus
	p.volume_db = db
	v.rate = pow(2.0, semis / 12.0)
	v.rank = rank
	v.since = clock
	v.id = id
	v.follow = at if at is Node3D else null
	p.pitch_scale = v.rate * (1.0 if b.bus == "Menu" else lerpf(1.0, 0.55, sunk))
	if spot != null:
		p.unit_size = b.get("near", 4.0)
		p.max_distance = b.get("reach", 40.0) * (1.0 if b.get("far", false) else 1.4)
		p.attenuation_filter_cutoff_hz = 5000.0 if b.get("reach", 40.0) < 35.0 else 9000.0
		p.global_position = spot
	p.play(from)
	return p

## A player that is free; else the least important one that has run longest; else none
func _free_voice(from: Array, rank: int) -> Variant:
	var pick = null
	for v in from:
		if not v.node.playing:
			return v
		if v.rank <= rank and (pick == null or v.rank < pick.rank or (v.rank == pick.rank and v.since < pick.since)):
			pick = v
	return pick

func _step_back(db: float, time: float) -> void:
	if db <= duck_to or duck_time <= 0.0:
		duck_to = db
	duck_time = maxf(duck_time, time)

## The calm look: time crawls, everything goes deep and soft, one low held sound lies under it.
## Works by itself while the duel plans (Phase.CALM); call it only from places the duel does not know.
func calm(on: bool) -> void:
	if on == calm_on:
		return
	calm_on = on
	if calm_voice and on:
		calm_voice.stream = endless("calm")
		calm_voice.volume_db = -60.0
		calm_voice.play()

func _process(dt: float) -> void:
	clock += dt
	streak_age += dt
	var duel := get_parent()
	if duel and "phase" in duel and "Phase" in duel:
		calm(duel.phase == duel.Phase.get("CALM", duel.Phase.get("PLANNING", -1)))
		if not get_tree().paused and "player" in duel and duel.player:
			for who in [duel.player, duel.rival]:
				_speak_blow(who)
				_steps_in_duel(who)
			if "waves" in duel:
				_what_flies(duel.waves)
	for i in range(soon.size() - 1, -1, -1):
		if clock >= soon[i][0]:
			var c: Array = soon[i]
			soon.remove_at(i)
			if is_instance_valid(c[2]):
				play(c[1], c[2].position + Vector3(0, 1.75 if c[2].name == "Rival" else 1.5, 0))
	sunk = move_toward(sunk, 1.0 if calm_on else 0.0, dt / (0.35 if calm_on else 0.22))
	hush = move_toward(hush, 1.0 if get_tree().paused else 0.0, dt * 4.0)
	duck_time -= dt
	duck = lerpf(duck, duck_to if duck_time > 0.0 else 0.0, 1.0 - exp(-dt * (45.0 if duck_time > 0.0 else 2.6)))
	if silent:
		return
	var deep := sunk * sunk * (3.0 - 2.0 * sunk)
	var cut := 20000.0 * pow(650.0 / 20000.0, maxf(deep, hush * 0.75))
	_set_bus("Master", 0.0, 20000.0)
	_set_bus("World", 3.0 + duck - 7.0 * deep - 6.0 * hush, cut)
	_set_bus("Steps", 3.0 + duck * 0.5 - 5.0 * deep, cut)
	_set_bus("Fight", -4.0 * deep, cut)
	_set_bus("Voices", -4.0 * deep, cut)
	_set_bus("Menu", 0.0, 20000.0)
	for v in pool:
		if v.node.playing:
			v.node.pitch_scale = v.rate * lerpf(1.0, 0.55, deep)
			if v.follow != null and is_instance_valid(v.follow) and v.follow.is_inside_tree():
				v.node.global_position = v.follow.global_position
	if calm_voice.playing:
		calm_voice.volume_db = linear_to_db(maxf(deep, 0.001)) + float(Bank.ALL.calm.level)
		if deep <= 0.0 and not calm_on:
			calm_voice.stop()

# --- His feet and what he wears ---

## One step. ground: earth, yard, stone, wood. leaves: 0 to 1. run: 0 = he walks, 1 = he runs.
func step(at: Vector3, ground: String, leaves: float, run: float, loud := 1.0) -> void:
	var worn: String = wearing.worn
	var hard := lerpf(0.72, 1.25, run) * loud
	play("step_" + ground, at, hard, lerpf(0.0, -0.6, run))
	if leaves > 0.05:
		play("step_leaves", at, hard * leaves)
	play(SOLE.get(worn, "sole_straw"), at, hard)
	_clothes_move(at + Vector3(0, 0.9, 0), run, loud)

## His clothes speak every few steps, never in time with his feet, or they would wear the player down.
## TOUCH: steps until the next touch, least and most, walking and then running.
const TOUCH := {"wear_bronze": [3.5, 7.5, 2.0, 4.5], "wear_lacquer": [2.5, 6.0, 1.6, 3.6], "wear_cloth": [1.4, 3.2, 1.0, 2.2], "wear_straw": [1.6, 3.6, 1.0, 2.4], "wear_paper": [2.4, 5.5, 1.4, 3.2]}
var until_touch := 2.0
var until_rattle := 6.0
var until_gourd := 9.0

func _clothes_move(at: Vector3, run: float, loud: float) -> void:
	var w: String = WEAR.get(wearing.worn, "wear_cloth")
	until_touch -= 1.0
	until_rattle -= 1.0
	until_gourd -= 1.0
	if until_touch <= 0.0 and w != "":
		var t: Array = TOUCH[w]
		until_touch += randf_range(lerpf(t[0], t[2], run), lerpf(t[1], t[3], run))
		play(w, at, lerpf(0.75, 1.1, run) * loud * randf_range(0.7, 1.0))
	if until_rattle <= 0.0:
		until_rattle = randf_range(5.0, 14.0)
		play("rattle", at, lerpf(0.7, 1.0, run) * loud)
	if until_gourd <= 0.0:
		until_gourd = randf_range(9.0, 24.0)
		play("gourd", at, loud)

## One sure touch of what he wears: a dodge, a sharp turn, a swing. Not more than one every quarter of a second
func rustle(at: Vector3, loud := 1.0) -> void:
	var w: String = WEAR.get(wearing.worn, "wear_cloth")
	if w != "" and clock - last_time.get(w, -9.0) > 0.25:
		play(w, at, loud)
		until_touch = maxf(until_touch, 1.5)

## In the duel the legs follow the ground he covers (ronin_model.gd, _walk_cycle): a foot lands at every half turn
func _steps_in_duel(who: Node3D) -> void:
	var m = who.model
	if m == null or not "walk" in m or ("roaming" in m and m.roaming):
		feet.erase(who)
		return
	var now := floori(m.walk * 2.0)
	if feet.has(who) and now != feet[who] and m.pace > 0.18 and who.visible:
		if who.name == "Rival":
			play("step_ganzo", who.position, clampf(m.pace * 1.3, 0.4, 1.0))
		else:
			step(who.position, "yard", 0.0, 0.0, clampf(m.pace * 1.2, 0.35, 0.9))
	feet[who] = now

# --- The duel ---

## Everything the fighters report comes through here (duel.gd, on_event): which sound belongs to it
func event(kind: String, who: Node3D, info: Dictionary) -> void:
	var theirs := who.name == "Rival"
	var chest: Vector3 = who.position + Vector3(0, 1.2, 0)
	var clash: Vector3 = chest + who.to_opponent() * 0.7
	if kind in ["hit", "guard", "parry"] and cues.has(who.opponent):
		cues[who.opponent].met = true
	match kind:
		"move":
			_begin_blow(who, info.id)
		"hit":
			var hard: bool = info.heavy or info.riposte
			var by: Dictionary = who.opponent.blow if "blow" in who.opponent else {}
			var fly: Array = FLYING.get(by.get("flying", ""), [])
			var cut: int = info.get("cut", 1)
			var middle: bool = cut > 1 and cut < int(info.get("of", 1))      # of many cuts only the first and the last weigh
			if not fly.is_empty():
				play(fly[1], chest, fly[2] * (0.7 if middle else 1.0))
				if middle:
					return
				hard = hard and cut == int(info.get("of", 1)) and by.flying != "sliver"
			elif MET.has(by.get("skill", "")):
				play(MET[by.skill], chest)
			if info.get("broke", false):
				play("stagger", chest, 0.6)
			if theirs:
				if fly.is_empty() or hard:
					play("hit_heavy" if hard else "hit", chest)
				if info.riposte:
					play("deflect", chest, 0.5)
				_cry(who, "ganzo_hurt", 0.85 if hard else 0.30, 0.9, 0.05)
			else:
				play("crush" if hard else "hit", chest)
				if not hard:
					play("crush", chest, 0.55)
				var s: Array = STRUCK.get(wearing.worn, ["", 0.0])
				if s[0] != "":
					play(s[0], chest, s[1])
				_cry(who, "ronin_hurt", 0.95 if hard else 0.6, 0.6, 0.06)
		"guard":
			play("guard_iron" if theirs else "guard", clash)
			if not theirs:
				rustle(chest, 1.0)
				_cry(who, "ronin_effort", 0.4, 1.0)
		"parry":
			if theirs:
				play("guard_iron", clash)
				play("deflect", clash, 0.7)
			else:
				streak = streak + 1 if streak_age < 5.0 else 0
				streak_age = 0.0
				play("parry" if info.get("stops", true) else "deflect", clash, 1.0, 0.0, streak)
				if info.get("stops", true):
					_cry(who.opponent, "ganzo_effort", 0.6, 0.6)
		"skill":
			_cry(who, "ronin_strong" if info.cost >= 3 else "ronin_effort", 0.5, 0.8)
		"chain":
			play("mark", chest, 0.7 if info.get("free", false) else 1.0, 0.0, clampi(info.beat - 1, 0, 2))
		"style":
			match info.what:
				"leaf": play("leaf_count", chest, 1.0, 0.0, clampi(int(info.get("count", 1)) - 1, 0, 4))
				"ring": play("on_bronze", chest, 1.1)
				"full_red", "blind", "grudge", "blood", "tide": play(info.what, chest)
		"refused":
			play("refuse")
		"dodge":
			play("dodge", who.position, 1.2 if theirs else 1.0, -4.0 if theirs else 0.0)
			if not theirs:
				rustle(chest, 1.2)
		"perfect_dodge":
			play("clean_dodge", chest, 0.5 if theirs else 1.0)
		"heal":
			play("heal", chest)
		"stagger":
			play("stagger", chest)
			_cry(who, "ganzo_strong" if theirs else "ronin_hurt", 1.0, 0.0)
		"ko":
			play("ko")
			play("fall", who.position, 1.3 if theirs else 1.0, -2.0 if theirs else 0.0)
			_cry(who, "ganzo_down" if theirs else "ronin_down", 1.0, 0.0)

## A cry, with a chance, and never two on top of each other
func _cry(who: Node3D, id: String, chance: float, pause: float, wait := 0.0) -> void:
	if pause > 0.0 and (clock < quiet_until.get(who, 0.0) or randf() > chance):
		return
	quiet_until[who] = clock + 0.35 + pause
	if wait > 0.0:
		soon.append([clock + wait, id, who])
		return
	play(id, who.position + Vector3(0, 1.75 if who.name == "Rival" else 1.5, 0))

func _begin_blow(who: Node3D, id: String) -> void:
	var m: Dictionary = who.move
	if not m.has("windup"):
		return
	var theirs := who.name == "Rival"
	var heavy: bool = m.get("heavy", false)
	var quiet: bool = m.get("quiet", false)       # he only stands, or turns the blade
	var swing: Array = NO_SWING if quiet else SWING.get(id, CLUB if theirs else (HEAVY if heavy else LIGHT))
	if GATHER.has(id):
		var g: Array = GATHER[id]
		play(g[0], who.position + Vector3(0, 1.2, 0), 1.0, 0.0, -1, maxf(g[1] - m.windup, 0.0))
	cues[who] = {"id": id, "swing": swing, "at": maxf(m.windup - swing[1], 0.0), "cry": -1.0 if quiet else maxf(m.windup - (float(Bank.ALL.ganzo_strong.peak) if theirs and heavy else 0.10), 0.0), "land": m.windup + 0.045 if id in TO_GROUND else -1.0, "met": false}
	if theirs and m.get("red", false):
		play("red_warning", who.position + Vector3(0, 1.4, 0))
	if theirs and m.has("wave"):
		cues[who].cry = maxf(m.windup - float(Bank.ALL.ganzo_roar.peak), 0.05)      # his great effort ends when the club comes down
	elif not theirs and heavy and m.windup > 0.3 and not GATHER.has(id):
		play("ready", who.position + Vector3(0, 1.1, 0))

## A blow speaks by the fighter's own clock, so it is right in the hit-stop and in slow time too
func _speak_blow(who: Node3D) -> void:
	if not cues.has(who):
		return
	var c: Dictionary = cues[who]
	if who.state != who.State.ATTACK or who.move_id != c.id:
		cues.erase(who)
		return
	var chest: Vector3 = who.position + Vector3(0, 1.3, 0) + who.forward() * 0.6
	var theirs := who.name == "Rival"
	var heavy: bool = who.move.get("heavy", false)
	if c.cry >= 0.0 and who.t >= c.cry:
		c.cry = -1.0
		if theirs:
			if who.move.has("wave"):
				_cry(who, "ganzo_roar", 1.0, 0.0)
			else:
				_cry(who, "ganzo_strong" if heavy else "ganzo_effort", 0.9 if heavy else 0.55, 0.7)
		else:
			_cry(who, "ronin_strong" if heavy else "ronin_effort", 0.85 if heavy else 0.35, 0.7)
	if c.at >= 0.0 and who.t >= c.at:
		c.at = -1.0
		play(c.swing[0], chest)
		if c.id in LEAFY:
			play("leaf_cut", chest)
		if not theirs:
			if heavy or randf() < 0.3:
				rustle(who.position + Vector3(0, 1.0, 0), 0.8)
	if c.land >= 0.0 and who.t >= c.land:
		c.land = -1.0
		if not c.met:                     # the club found nobody: it finds the earth
			play("club_ground", who.position + who.forward() * 1.8)

## Waves, light and leaves sound when they leave the blade, and their sound travels with them (duel.gd, waves)
func _what_flies(waves: Array) -> void:
	for w in waves:
		if w.has("heard"):
			continue
		w.heard = true
		var kind: String = w.blow.get("flying", "")
		if not FLYING.has(kind):
			continue
		var which := -1
		if kind == "bell_ring":            # three strokes, each larger
			which = {"night_bell_one": 0, "night_bell_two": 1}.get(w.from.move_id, 2)
		var p = play(FLYING[kind][0], w.at + Vector3(0, 0.8, 0), 0.85 if kind == "leaf_fall" else 1.0, 0.0, which)
		if p != null and w.shape == "front":
			flights.append([w, p, p.stream])
	for i in range(flights.size() - 1, -1, -1):
		var f: Array = flights[i]
		if not f[1].playing or f[1].stream != f[2] or f[0].life <= 0.0:
			flights.remove_at(i)
		else:
			f[1].global_position = f[0].at + Vector3(0, 0.8, 0)
