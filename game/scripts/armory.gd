extends RefCounted
## EVERY NUMBER OF HIS ARMOR LIVES HERE. The plan behind it: docs/Armor_plan.md
##
## weight: kilograms with everything on. It sets how fast he is (see pace_of).
## cut, thrust, crush: share of that damage that never reaches him. Negative = he is hurt more.
## through_guard: share of the damage that still gets through when he blocks (road clothes: settings.gd GUARD_DAMAGE).
## steady: share of stagger he shrugs off.
## files: one per style, in characters/armor. keeps: pieces of his road clothes he keeps on. hair: hair that still shows.
## fit: how much larger the armor makes his hitboxes, in metres (see ronin_outfit.gd).

##
## style: how he fights in it. Every key below is one small rule; what is not there works as in his road clothes.
##   name, kanji, hint: shown in the wardrobe and when a duel begins      how: two or three sentences for the wardrobe
##   string: his light blows in order (ids in settings.gd MOVES). Road: light1, light2, light3
##   after: {"dodge" / "clean_dodge" / "parry": [move, seconds]}: a light blow started within that time is this move,
##          and counts as the first of the string
##   dodge_anytime: a dodge breaks off a light blow at any moment, also in its wind-up
##   dodge: {"invincible": seconds}
##   parry: {"window", "gauge", "riposte": numbers instead of the ones in settings.gd, "opens": false = it only deflects}
##   clean: what a clean dodge gives: {"gauge", "riposte": seconds, "blind": seconds in which the rival sees nothing: no guard, no dodge, no parry, no new attack}
##   guard: {"gauge": won per blocked blow, "stagger": given to the attacker, "push": m/s he is thrown back, "lasts": seconds, then it drops by itself}
##   leaves, grudge, blood: see the armor that has them
##   start_gauge: gauge when a duel begins      link_time: instead of settings.gd LINK_TIME
##   year_turns: after a Close, an Open is linked again
##
## stamina: only for running on the road. The formula is under breath_of, at the end of this file. trait: one small habit, at most one

const NEUTRAL := 4.0           # kilograms: his road clothes
const SLOWER := 0.0103         # speed lost for each kilogram above that
const FASTER := 0.03            # speed won for each kilogram below it

const QUICKEST := 1.08         # more than this, and his feet cannot keep up in corners

const ORDER := ["road", "night_tide", "temple_bell", "heron", "red_maple", "moon_bear", "paper_names", "bare"]
const ALL := {
	"bare": {"style": {"name": "Nothing Left", "kanji": "裸一貫", "hint": "He pays with himself. No gauge? Health will do.",
			"how": "A skill may be used without enough gauge: every missing segment costs a little health. It can never take the last of it. He begins with two segments.",
			"start_gauge": 200.0, "blood": {"health": 8.0}},
		"stamina": {"trait": "Nothing to carry", "says": "Gets his breath back much faster when he walks or stands.", "rest": 1.6},
		"name": "Bare", "kanji": "裸", "story": "Nothing to hide behind. Every mark on him was earned.", "weight": 0.5, "cut": -0.14, "thrust": -0.14, "crush": -0.14, "through_guard": 0.35, "steady": -0.15,
		"files": ["bare"], "hides": ["sageo"], "fit": {"belt": Vector3(0.004, 0.0, -0.016), "gourd": Vector3(0.0, -0.045, -0.032), "boxes": {"chest": -0.018, "ribs": -0.020}, "shoulders": -0.040, "slide": 0.07, "skirt": {"skFL": [0.25, 0.016], "skFR": [0.25, 0.016]}}},
	"night_tide": {"style": {"name": "In and Out", "kanji": "引き潮", "hint": "Every blow can end in a dodge, and every dodge in a blow.",
			"how": "A dodge breaks off any light blow, even before it lands. A light blow right after a dodge rushes in from far away. The third blow of the string cuts low and slips two metres back.",
			"string": ["light1", "light2", "tide_third"], "after": {"dodge": ["tide_dash", 0.55]}, "dodge_anytime": true},
		"stamina": {"trait": "Quiet breath", "says": "His breath returns the moment he slows down.", "delay": 0.0, "dry_delay": 0.2},
		"name": "Night Tide", "kanji": "夜潮", "story": "A dock worker's quilted jacket. Someone painted the sea on it, at night.", "weight": 5.5, "cut": 0.05, "thrust": 0.03, "crush": 0.04, "through_guard": 0.24, "steady": 0.04,
		"files": ["night_tide"], "keeps": ["feet", "sandals"], "fit": {"slide": 0.05, "shoulders": 0.026, "arms": 0.014, "boxes": {"sash": 0.012, "hips": 0.012}, "belt": Vector3(0.010, 0.0, 0.012)}},
	"temple_bell": {"style": {"name": "The Bell Stands", "kanji": "不動", "hint": "Do not step back. Strike through him, and let him ring on your guard.",
			"how": "Two slow, heavy light blows instead of three. Nothing light interrupts them. Every blow he blocks rings: it fills the gauge, throws the attacker back and shakes his balance.",
			"string": ["bell_one", "bell_two"], "guard": {"gauge": 14.0, "stagger": 7.0, "push": 4.0}},
		"stamina": {"trait": "Rolling stone", "says": "After three seconds of running, the weight carries itself.", "roll_after": 3.0, "roll": 0.75},
		"name": "Temple Bell", "kanji": "釣鐘", "styles": ["With the hat", "Without the hat"], "weight": 31.0, "cut": 0.36, "thrust": 0.33, "crush": 0.12, "through_guard": 0.14, "steady": 0.15,
		"story": "Bent from a bell that burned with its temple. The rope says nobody may ring it. Ganzo will try.",
		"files": ["temple_bell"], "style_hides": [["_"], ["helmet"]], "style_hair": [["cap", "strands"], ["cap", "strands", "knot"]],
		"fit": {"wide": 14.0, "slide": 0.11, "shoulders": 0.05, "arms": 0.020, "guards": {"sode": "L", "sodeR": "R"}, "flare": [0.172, 0.190], "boxes": {"chest": 0.074, "ribs": 0.082, "sash": 0.052, "hips": 0.060, "coat tails": 0.05, "neck": 0.035, "head": 0.02}, "belt": Vector3(0.062, 0.0, 0.076), "gourd": Vector3(-0.02, 0.0, 0.080),
			"more": [["helmet", "head", Vector3(-0.02, 0.125, -0.008), Vector3(0.02, 0.125, -0.008), 0.192, 0.192], ["rope", "hips", Vector3(-0.05, 0.08, 0), Vector3(0.05, 0.08, 0), 0.205, 0.205]],
			"skirt": {"skFL": [0.43, 0.046, 0.47, 0.44], "skFR": [0.43, 0.046, 0.47, 0.44], "skSL": [0.40, 0.034, 1.18, 0.52], "skSR": [0.40, 0.046, 1.18, 0.52], "skBL": [0.43, 0.036, 2.52, 0.56], "skBR": [0.43, 0.046, 2.52, 0.56]}}},
	"heron": {"style": {"name": "Unseen", "kanji": "残影", "hint": "Let the blow pass through you. For a moment he does not know where you are.",
			"how": "A clean dodge makes him lose sight of you: he neither guards nor strikes, and your next light blow crosses the gap as a riposte. A parry only turns the blow aside.",
			"after": {"clean_dodge": ["heron_stab", 1.5]}, "dodge": {"invincible": 0.34}, "clean": {"gauge": 45.0, "riposte": 1.5, "blind": 1.3}, "parry": {"opens": false}},
		"stamina": {"trait": "Long glide", "says": "The last quarter of his breath lasts twice as long.", "last": 25.0, "last_drain": 0.5},
		"name": "Heron", "kanji": "白鷺", "styles": ["Heron", "Thorn", "Heron, mask down", "Thorn, mask down"], "styles_rename": true, "kanji_of": ["白鷺", "茨", "白鷺", "茨"], "weight": 8.5, "cut": 0.16, "thrust": 0.12, "crush": 0.1, "through_guard": 0.22, "steady": 0.04,
		"story": "Two nights out of one cloth. White for the snow, black for the names nobody says.",
		"files": ["heron", "thorn"], "hair": ["cap"], "style_hides": [["_"], ["_"], ["mask"], ["mask"]], "fit": {"wide": 5.0, "slide": 0.05, "shoulders": 0.03, "arms": 0.012, "boxes": {"chest": 0.018, "ribs": 0.012, "sash": 0.032, "hips": 0.036, "thighR": 0.035, "coat tails": 0.040, "neck": 0.03, "head": 0.022}, "belt": Vector3(0.012, 0.0, 0.016)}},
	"red_maple": {"style": {"name": "The Year Turns", "kanji": "紅葉", "hint": "Never strike the same way twice. Five leaves turn the armor red.",
			"how": "His string has a fourth, turning blow that throws leaves. Every blow that lands and is not the same as the one before adds a leaf, a parry adds two, a blow he takes costs three. At five he is Full Red: the next skill that lands lets them all fall, five cuts and gauge back. And after a Close, an Open links again.",
			"string": ["light1", "light2", "light3", "maple_fourth"], "link_time": 2.8, "year_turns": true,
			"leaves": {"most": 5, "blow": 1, "parry": 2, "hurt": -3, "gauge": 12.0,
				"flying": {"kind": "leaf_fall", "shape": "storm", "speed": 0.0, "range": 12.0, "width": 3.6, "height": [0.0, 2.6], "after": 0.10, "damage": 2.0, "stagger": 1.5, "gauge": 0.0, "stun": 0.20, "hits": 5, "every": 0.11, "red": true}}},
		"stamina": {"trait": "Second wind", "says": "The first time he runs dry, half his breath comes back at once. Again after 45 seconds.", "second": 50.0, "second_after": 45.0},
		"name": "Red Maple", "kanji": "紅葉", "styles": ["With the helmet", "Without the helmet"], "weight": 19.5, "cut": 0.3, "thrust": 0.16, "crush": 0.06, "through_guard": 0.18, "steady": 0.06, "while_staggered": 0.5,
		"story": "His own armor, from the years when people knew his name. The one good shoulder guard he still has is half of this pair.",
		"files": ["red_maple"], "style_hides": [["_"], ["helmet"]], "style_hair": [["cap", "strands"], ["cap", "back", "side", "strands", "knot"]],
		"fit": {"wide": 8.0, "slide": 0.06, "shoulders": 0.04, "arms": 0.010, "guards": {"sode": "L", "sodeR": "R"}, "boxes": {"chest": 0.040, "ribs": 0.034, "sash": 0.023, "hips": 0.030, "coat tails": 0.03, "neck": 0.02, "head": 0.03}, "more": [["helmet", "head", Vector3(0, 0.02, -0.03), Vector3(0, 0.05, -0.01), 0.182, 0.160]], "belt": Vector3(0.034, 0.0, 0.046), "gourd": Vector3(0.0, 0.0, 0.034),
			"skirt": {"skFL": [0.40, 0.030, 0.47, 0.40], "skFR": [0.40, 0.030, 0.47, 0.40], "skSL": [0.34, 0.030, 1.18, 0.50], "skSR": [0.34, 0.030, 1.18, 0.50], "skBL": [0.37, 0.030, 2.52, 0.52], "skBR": [0.37, 0.030, 2.52, 0.52]}}},
	"moon_bear": {"style": {"name": "The Wounded Bear", "kanji": "手負い", "hint": "What he does to you, you give back. Hit soon after you are hit.",
			"how": "Health he loses stays warm for two and a half seconds. If the third blow of his string or a skill lands in that time, a part of it comes back, and the blow hits harder. Pain also fills the gauge. The third blow is a leaping cut that light blows do not stop.",
			"string": ["light1", "light2", "bear_third"],
			"grudge": {"seconds": 2.6, "most": 24.0, "back": {"light": 0.0, "opens": 0.18, "skill": 0.20}, "harder": 0.5, "gauge": 1.2}},
		"stamina": {"trait": "Hunter's trot", "says": "Out of breath he still jogs well, and gets his breath back while he does.", "jog": 4.0, "jog_rest": 20.0},
		"name": "Moon Bear", "kanji": "月の輪", "weight": 13.0, "cut": 0.08, "thrust": 0.1, "crush": 0.06, "through_guard": 0.23, "steady": 0.08,
		"story": "The bear came down from the snow, hungry. They were alike. He asked its pardon before he took its coat.",
		"files": ["moon_bear"], "hair": ["cap", "strands", "knot"],
		"fit": {"wide": 9.0, "slide": 0.06, "shoulders": 0.045, "arms": 0.026, "guards": {}, "boxes": {"chest": 0.060, "ribs": 0.062, "sash": 0.046, "hips": 0.054, "coat tails": 0.060, "neck": 0.03, "thighR": 0.045, "thighL": 0.02}, "belt": Vector3(0.034, 0.0, 0.044), "gourd": Vector3(-0.01, 0.0, 0.050)}},
	"paper_names": {"style": {"name": "By a Sheet of Paper", "kanji": "紙一重", "hint": "A guard will not hold. Parry, and answer at once.",
			"how": "The time to parry is half as long again, and a parry fills a whole segment. The blow after it comes in a blink and cuts deep. But a guard drops by itself after a moment: there is nothing here to hide behind.",
			"after": {"parry": ["paper_cut", 1.3]}, "parry": {"window": 0.30, "gauge": 100.0, "riposte": 2.4}, "guard": {"lasts": 0.36}},
		"stamina": {"trait": "On the wind", "says": "Fully rested, the first three seconds cost nothing.", "free": 3.0},
		"name": "Paper Names", "kanji": "紙衣", "weight": 1.5, "cut": -0.1, "thrust": -0.1, "crush": -0.1, "through_guard": 0.32, "steady": -0.1,
		"story": "Letters that never arrived, oiled and glued into a coat. He can read every name on it without looking.",
		"files": ["paper_names"], "keeps": ["feet"],
		"fit": {"wide": 2.0, "slide": 0.05, "shoulders": 0.02, "arms": 0.022, "guards": {}, "boxes": {"coat tails": 0.03, "hips": 0.024, "sash": 0.026, "ribs": 0.018}, "belt": Vector3(0.012, 0.0, 0.016), "gourd": Vector3(0.0, 0.0, 0.020)}},
	"road": {"style": {"name": "Old Habits", "kanji": "平生", "hint": "No tricks. A string of three, a guard that holds, a parry that opens.", "how": "How he fights when nothing helps and nothing hinders him."},
		"stamina": {"trait": "", "says": "Fourteen seconds, then a jog until his breath is back."},
		"name": "Road Clothes", "kanji": "旅装", "story": "What is left of a soldier's clothes. One shoulder guard, one crest, cut through.", "weight": 4.0, "cut": 0.0, "thrust": 0.0, "crush": 0.0, "through_guard": 0.25, "steady": 0.0, "files": []},
}

static var worn := "road"      # what he wears now, and in which style
static var style := 0

const TRY_ALL := true          # true: he may wear everything, so all of it can be tried. false: only what the story gave him
static var owned := ["road", "bare"]
const NOTE := "user://armor.cfg"

## The story and the finds along the way call this.
static func unlock(id: String) -> void:
	if ALL.has(id) and not owned.has(id):
		owned.append(id)
		note_down()

static func may_wear(id: String) -> bool:
	return TRY_ALL or owned.has(id)

static func note_down() -> void:
	var f := ConfigFile.new()
	f.set_value("armor", "owned", owned)
	f.set_value("armor", "worn", worn)
	f.set_value("armor", "style", style)
	f.save(NOTE)

static func remember() -> void:
	var f := ConfigFile.new()
	if f.load(NOTE) != OK:
		return
	for id in f.get_value("armor", "owned", []):
		if ALL.has(id) and not owned.has(id):
			owned.append(id)
	var id: String = f.get_value("armor", "worn", worn)
	if ALL.has(id) and may_wear(id):
		worn = id
		style = int(f.get_value("armor", "style", 0))

static func _static_init() -> void:
	for a in OS.get_cmdline_user_args():          # tests: wear=heron:1
		if a.begins_with("wear=") and not a.contains(","):
			worn = a.trim_prefix("wear=").get_slice(":", 0)
			style = int(a.get_slice(":", 1)) if a.contains(":") else 0

## 1.0 in his road clothes, less when he is heavier, more when he is lighter.
static func pace_of(weight: float) -> float:
	return minf(1.0 - (weight - NEUTRAL) * (SLOWER if weight > NEUTRAL else FASTER), QUICKEST)

# --- Breath: running on the road (nothing in a duel uses it) ---
## One bar of 100. It is spent while he runs, and comes back while he jogs, walks or stands.
## A light man is fast and soon out of breath; a heavy man is slow and hardly stops: running costs pace x pace, distance only pace.
## Out of breath he falls back to a jog, and runs on by himself (if Run is still held) at BREATH_AGAIN.
const RUN := 5.0               # metres per second x pace_of(weight), as in journey.gd
const JOG := 3.6               # the same, out of breath
const BREATH := 100.0
const BREATH_COST := 7.0       # per second x pace x pace
const BREATH_REST := 20.0      # won back per second x pace, walking or standing
const BREATH_JOG := 12.0       # the same, jogging
const BREATH_DELAY := 0.25     # seconds before it starts to come back, if he stops running by himself
const BREATH_DRY := 1.0        # the same, if he ran dry: stopping in time is worth it
const BREATH_AGAIN := 35.0     # out of breath, he can run again from here

## Everything the road needs to know about one armor
static func breath_of(id: String) -> Dictionary:
	var g: Dictionary = ALL[id]
	var p := pace_of(g.weight)
	var b := {"run": RUN * p, "jog": g.stamina.get("jog", JOG) * p, "cost": BREATH_COST * p * p, "rest": BREATH_REST * p * g.stamina.get("rest", 1.0),
		"jog_rest": g.stamina.get("jog_rest", BREATH_JOG) * p, "delay": g.stamina.get("delay", BREATH_DELAY), "dry_delay": g.stamina.get("dry_delay", BREATH_DRY),
		"roll_after": 0.0, "roll": 1.0,           # after so many seconds of running without a stop, the cost is x roll
		"last": 0.0, "last_drain": 1.0,           # below this much breath, the cost is x last_drain
		"second": 0.0, "second_after": 0.0,       # the moment he runs dry: this much comes back, and again after so many seconds
		"free": 0.0}                              # started with a full bar, the first so many seconds cost nothing
	for k in ["roll_after", "roll", "last", "last_drain", "second", "second_after", "free"]:
		b[k] = g.stamina.get(k, b[k])
	return b
