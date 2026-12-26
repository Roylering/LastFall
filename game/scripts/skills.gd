extends RefCounted
## HIS TWELVE SKILLS. Data only: names, prices, how they link, which moves they are made of.
## The moves themselves (seconds, metres, damage, what flies) are in settings.gd, MOVES, like every other move.
## Why each one exists and how they work together: docs/Combat_design.md
##
## way: which branch of the tree      tier: 1 root, 2 branch, 3 crown. A crown needs another skill of its own way
## beat: 1 Open, 2 Break, 3 Close. A skill that follows a lower beat in time is LINKED (settings.gd, OPEN_TIME, LINK_TIME)
## cost: segments of the gauge
## moves: ids in settings.gd MOVES, played one after the other. Of all but the last, the recovery is skipped
## linked: what is different when it is linked:
##     say: words for the tree and the calm look
##     moves: played instead of the usual ones
##     times: numbers of its moves AND of what flies from them, multiplied: {"stagger": 1.5}
## answer: what Ganzo does when he sees it coming: "guard" or "dodge"
## hint: one line for the calm look      job: when a good player picks it (tree screen)

const S = preload("res://scripts/settings.gd")

const BEATS := {1: {"name": "Open", "kanji": "序"}, 2: {"name": "Break", "kanji": "破"}, 3: {"name": "Close", "kanji": "急"}}

const WAY_ORDER := ["leaf", "moon", "bell"]
const WAYS := {
	"leaf": {"name": "The Falling Leaf", "kanji": "落葉", "color": Color("a8322b"),
		"hint": "Go in, cut, never stand still. One blow pays for the next.",
		"story": "The way of his own armor. He made it when men still followed him, and it was always autumn.",
		"skills": ["first_leaf", "scattering_wind", "red_gust", "last_fall"]},
	"moon": {"name": "The Still Moon", "kanji": "静月", "color": Color("37536b"),
		"hint": "Wait, then answer. Light travels where the blade cannot.",
		"story": "Learned on a road with no people on it, from the only light there was.",
		"skills": ["moon_water", "crescent", "moonlit_edge", "full_moon"]},
	"bell": {"name": "The Temple Bell", "kanji": "鐘声", "color": Color("7a5a2c"),
		"hint": "One heavy blow at a time. Break his guard, then his balance.",
		"story": "A monk let him strike the bell every evening for a winter. He never said what it was for.",
		"skills": ["first_toll", "falling_bell", "long_echo", "night_bell"]},
}

const ALL := {
	# --- The Falling Leaf ---
	"first_leaf": {"name": "First Leaf", "kanji": "一葉", "way": "leaf", "tier": 1, "beat": 1, "cost": 1, "moves": ["first_leaf"], "answer": "dodge",
		"hint": "Crosses six metres, low, and cuts.",
		"job": "To be there at once: when he backs off, or stands open far away. The surest way to begin.",
		"story": "One leaf falls, and everyone knows what month it is.",
		"linked": {"say": "Quicker.", "times": {"damage": 1.2}}},
	"scattering_wind": {"name": "Scattering Wind", "kanji": "散風", "way": "leaf", "tier": 2, "beat": 2, "cost": 1, "moves": ["scatter_one", "scatter_two"], "answer": "guard",
		"hint": "Two quick cuts that win gauge back.",
		"job": "When he is open and you are close. It pays back a part of its price, so a long chain stays possible. Against his armored blows it is a mistake.",
		"story": "The wind does not choose which leaves it takes.",
		"linked": {"say": "A third, turning cut. More gauge.", "moves": ["scatter_one", "scatter_two", "scatter_three"]}},
	"red_gust": {"name": "Red Gust", "kanji": "紅風", "way": "leaf", "tier": 2, "beat": 2, "cost": 2, "moves": ["red_gust"], "answer": "guard",
		"hint": "A wide wave of leaves. Three cuts, and it drives him back.",
		"job": "When you need room: it stops a charge and is too wide to step around. A guard takes the edge off it.",
		"story": "The whole hillside, at once.",
		"linked": {"say": "Wider, and five cuts instead of three.", "times": {"width": 1.3, "hits": 1.67}}},
	"last_fall": {"name": "Last Fall", "kanji": "終秋", "way": "leaf", "tier": 3, "beat": 3, "cost": 3, "moves": ["last_fall"], "answer": "dodge",
		"hint": "One great cut. Then every leaf comes down on him.",
		"job": "The storm holds him in place, so there is time to strike on after it. The best end for a chain, and it opens nothing by itself.",
		"story": "The last autumn he had a name. He remembers every tree.",
		"linked": {"say": "The last cut of the storm is far stronger.", "times": {"last": 1.5}}},

	# --- The Still Moon ---
	"moon_water": {"name": "Moon in Water", "kanji": "水月", "way": "moon", "tier": 1, "beat": 1, "cost": 1, "moves": ["moon_water"], "answer": "",
		"hint": "He waits. The next blow meets water, and he answers it.",
		"job": "Against what cannot be guarded: the kick, the Earthbreaker, its wave. If nothing comes, more than half the price returns.",
		"story": "Strike the moon in the water. It will be there when the water is still again.",
		"linked": {"say": "The answer hits harder.", "times": {"damage": 1.3}}},
	"crescent": {"name": "Crescent", "kanji": "三日月", "way": "moon", "tier": 2, "beat": 2, "cost": 1, "moves": ["crescent"], "answer": "guard",
		"hint": "A rising cut throws a crescent of light.",
		"job": "Cheap and far. It punishes long wind-ups from outside his reach. Less than Scattering Wind when you stand close.",
		"story": "Thin as a cut, and as clean.",
		"linked": {"say": "A second crescent crosses the first.", "moves": ["crescent", "crescent_back"]}},
	"moonlit_edge": {"name": "Moonlit Edge", "kanji": "月刃", "way": "moon", "tier": 2, "beat": 1, "cost": 2, "moves": ["moonlit_edge"], "answer": "",
		"hint": "For ten seconds every light blow throws a sliver of light.",
		"job": "Early, when there is time to use it all. Light blows then reach seven metres, and backing off does not help him.",
		"story": "He turns the blade until the moon lies in it, and carries it off.",
		"linked": {"say": "Lasts longer.", "times": {"seconds": 1.4}}},
	"full_moon": {"name": "Full Moon", "kanji": "満月", "way": "moon", "tier": 3, "beat": 3, "cost": 3, "moves": ["full_moon"], "answer": "dodge",
		"hint": "He draws a circle, and moonlight comes straight down the line.",
		"job": "The hardest single blow there is, from anywhere. Slow and narrow: wait until he is staggered or thrown open.",
		"story": "Nobody hides under a full moon. He tried.",
		"linked": {"say": "Much more damage.", "times": {"damage": 1.2}}},

	# --- The Temple Bell ---
	"first_toll": {"name": "First Toll", "kanji": "初鐘", "way": "bell", "tier": 1, "beat": 1, "cost": 1, "moves": ["first_toll"], "answer": "dodge",
		"hint": "A knock with the end of the handle. Breaks a guard.",
		"job": "When he hides behind his club. Quick, short, almost no damage, and he stands open for a second.",
		"story": "The first toll is only to say: listen.",
		"linked": {"say": "Quicker.", "times": {"stagger": 1.3}}},
	"falling_bell": {"name": "Falling Bell", "kanji": "落鐘", "way": "bell", "tier": 2, "beat": 3, "cost": 1, "moves": ["falling_bell"], "answer": "dodge",
		"hint": "One heavy cut from above. Damage and stagger.",
		"job": "The only cheap Close. As the third beat it costs nothing. Light blows do not stop it.",
		"story": "It takes thirty men to hang a bell, and nobody at all to drop it.",
		"linked": {"say": "A third more stagger.", "times": {"stagger": 1.33}}},
	"long_echo": {"name": "Long Echo", "kanji": "残響", "way": "bell", "tier": 2, "beat": 2, "cost": 2, "moves": ["long_echo"], "answer": "dodge",
		"hint": "The blade meets the ground, and the ground carries it to him.",
		"job": "The best stagger for its price, from afar, and no guard stops it. Narrow: he can step out of its line.",
		"story": "You hear it longest when you have stopped listening.",
		"linked": {"say": "Far more stagger.", "times": {"stagger": 1.35}}},
	"night_bell": {"name": "The 108th Bell", "kanji": "除夜", "way": "bell", "tier": 3, "beat": 3, "cost": 3, "moves": ["night_bell_one", "night_bell_two", "night_bell_three"], "answer": "dodge",
		"hint": "Three strokes. Each sends a ring over the ground.",
		"job": "Turns half a stagger meter into a full one, whichever way he runs. It does little to his health: be ready to use the opening.",
		"story": "On the last night of the year the bell is struck a hundred and eight times, once for each thing a man should put down.",
		"linked": {"say": "The strokes come quicker.", "times": {"windup": 0.85}}},
}

const SLOTS := 3
const NOTE := "user://skills.cfg"
const FIRST := ["first_leaf", "scattering_wind", "falling_bell"]      # one of each beat, one segment each
static var chosen: Array = FIRST.duplicate()

## Why he cannot carry these skills together, in words for the player. "" = he can. Fewer than three is allowed.
static func problem(list: Array) -> String:
	if list.size() > SLOTS:
		return "Three at most."
	for id in list:
		if not ALL.has(id) or list.count(id) > 1:
			return "Each skill once."
		if ALL[id].tier == 3 and not list.any(func(o): return o != id and ALL[o].way == ALL[id].way):
			return "%s needs another skill of %s." % [ALL[id].name, WAYS[ALL[id].way].name]
	return ""

## Segments it costs. beats = how many beats this one would be in the running chain (1 = no link, 2, 3)
static func price(id: String, beats := 1) -> int:
	return maxi(ALL[id].cost - (S.THIRD_BEAT_CHEAPER if beats >= 3 else 0), 0)

## The skill a move belongs to, or "" (sounds and effects start from the move)
static func of_move(move_id: String) -> String:
	if move_id == "moon_answer":
		return "moon_water"
	for id in ALL:
		if ALL[id].moves.has(move_id) or ALL[id].linked.get("moves", []).has(move_id):
			return id
	return ""

## A move with the numbers it has when its skill is linked. The first wind-up is also shortened by settings.gd LINK_SWIFT
static func linked_move(move_id: String, times: Dictionary) -> Dictionary:
	var m: Dictionary = S.MOVES[move_id].duplicate(true)
	_multiply(m, times)
	if m.has("flying"):
		_multiply(m.flying, times)
		if times.has("last"):
			_multiply(m.flying.last, {"damage": times["last"], "stagger": times["last"]})
	if m.has("edge"):
		_multiply(m.edge, times)
	return m

static func _multiply(d: Dictionary, times: Dictionary) -> void:
	for k in times:
		if d.has(k) and (d[k] is float or d[k] is int):
			d[k] = roundi(d[k] * times[k]) if d[k] is int else d[k] * times[k]

static func choose(list: Array) -> bool:
	if problem(list) != "":
		return false
	chosen = list.duplicate()
	var f := ConfigFile.new()
	f.set_value("skills", "chosen", chosen)
	f.save(NOTE)
	return true

static func remember() -> void:
	var f := ConfigFile.new()
	if f.load(NOTE) == OK:
		var list: Array = f.get_value("skills", "chosen", FIRST)
		if problem(list) == "":
			chosen = list

static func _static_init() -> void:
	for a in OS.get_cmdline_user_args():          # tests: skills=crescent,moon_water,full_moon
		if a.begins_with("skills="):
			var list := Array(a.trim_prefix("skills=").split(","))
			if problem(list) == "":
				chosen = list
