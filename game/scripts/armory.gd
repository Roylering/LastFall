extends RefCounted
## EVERY NUMBER OF HIS ARMOR LIVES HERE. The plan behind it: docs/Armor_plan.md
##
## weight: kilograms with everything on. It sets how fast he is (see pace_of).
## cut, thrust, crush: share of that damage that never reaches him. Negative = he is hurt more.
## through_guard: share of the damage that still gets through when he blocks (road clothes: settings.gd GUARD_DAMAGE).
## steady: share of stagger he shrugs off.
## files: one per style, in characters/armor. keeps: pieces of his road clothes he keeps on. hair: hair that still shows.
## fit: how much larger the armor makes his hitboxes, in metres (see ronin_outfit.gd).

const NEUTRAL := 4.0           # kilograms: his road clothes
const SLOWER := 0.0103         # speed lost for each kilogram above that
const FASTER := 0.03            # speed won for each kilogram below it

const QUICKEST := 1.08         # more than this, and his feet cannot keep up in corners

const ORDER := ["road", "night_tide", "temple_bell", "heron", "red_maple", "moon_bear", "paper_names", "bare"]
const ALL := {
	"bare": {"name": "Bare", "kanji": "裸", "story": "Nothing to hide behind. Every mark on him was earned.", "weight": 0.5, "cut": -0.25, "thrust": -0.25, "crush": -0.25, "through_guard": 0.35, "steady": -0.15,
		"files": ["bare"], "hides": ["sageo"], "fit": {"belt": Vector3(0.004, 0.0, -0.016), "gourd": Vector3(0.0, -0.045, -0.032), "boxes": {"chest": -0.018, "ribs": -0.020}, "shoulders": -0.040, "slide": 0.07, "skirt": {"skFL": [0.25, 0.016], "skFR": [0.25, 0.016]}}},
	"night_tide": {"name": "Night Tide", "kanji": "夜潮", "story": "A dock worker's quilted jacket. Someone painted the sea on it, at night.", "weight": 5.5, "cut": 0.05, "thrust": 0.03, "crush": 0.04, "through_guard": 0.24, "steady": 0.04,
		"files": ["night_tide"], "keeps": ["feet", "sandals"], "fit": {"slide": 0.05, "shoulders": 0.026, "arms": 0.014, "boxes": {"sash": 0.012, "hips": 0.012}, "belt": Vector3(0.010, 0.0, 0.012)}},
	"temple_bell": {"name": "Temple Bell", "kanji": "釣鐘", "styles": ["With the hat", "Without the hat"], "weight": 31.0, "cut": 0.45, "thrust": 0.42, "crush": 0.3, "through_guard": 0.12, "steady": 0.2,
		"story": "Bent from a bell that burned with its temple. The rope says nobody may ring it. Ganzo will try.",
		"files": ["temple_bell"], "keeps": ["feet", "sandals"], "style_hides": [["_"], ["helmet"]], "style_hair": [["cap", "strands"], ["cap", "strands", "knot"]],
		"fit": {"wide": 14.0, "slide": 0.11, "shoulders": 0.05, "arms": 0.020, "guards": {"sode": "L", "sodeR": "R"}, "flare": [0.172, 0.190], "boxes": {"chest": 0.074, "ribs": 0.082, "sash": 0.052, "hips": 0.060, "coat tails": 0.05, "neck": 0.035, "head": 0.02}, "belt": Vector3(0.062, 0.0, 0.076), "gourd": Vector3(-0.02, 0.0, 0.080),
			"more": [["helmet", "head", Vector3(-0.02, 0.125, -0.008), Vector3(0.02, 0.125, -0.008), 0.192, 0.192], ["rope", "hips", Vector3(-0.05, 0.08, 0), Vector3(0.05, 0.08, 0), 0.205, 0.205]],
			"skirt": {"skFL": [0.43, 0.046, 0.47, 0.44], "skFR": [0.43, 0.046, 0.47, 0.44], "skSL": [0.40, 0.034, 1.18, 0.52], "skSR": [0.40, 0.046, 1.18, 0.52], "skBL": [0.43, 0.036, 2.52, 0.56], "skBR": [0.43, 0.046, 2.52, 0.56]}}},
	"heron": {"name": "Heron", "kanji": "白鷺", "styles": ["Heron", "Thorn"], "styles_rename": true, "kanji_of": ["白鷺", "茨"], "weight": 8.5, "cut": 0.16, "thrust": 0.12, "crush": 0.1, "through_guard": 0.22, "steady": 0.04,
		"story": "Two nights out of one cloth. White for the snow, black for the names nobody says.",
		"files": ["heron", "thorn"], "keeps": ["feet", "sandals"], "hair": ["cap", "strands"], "fit": {"wide": 5.0, "slide": 0.05, "shoulders": 0.03, "arms": 0.012, "boxes": {"chest": 0.018, "ribs": 0.012, "sash": 0.032, "hips": 0.036, "thighR": 0.035, "coat tails": 0.040, "neck": 0.03, "head": 0.022}, "belt": Vector3(0.012, 0.0, 0.016)}},
	"red_maple": {"name": "Red Maple", "kanji": "紅葉", "styles": ["With the helmet", "Without the helmet"], "weight": 19.5, "cut": 0.4, "thrust": 0.24, "crush": 0.25, "through_guard": 0.16, "steady": 0.12, "while_staggered": 0.5,
		"story": "His own armor, from the years when people knew his name. The one good shoulder guard he still has is half of this pair.",
		"files": ["red_maple"], "keeps": ["feet", "sandals"], "style_hides": [["_"], ["helmet"]], "style_hair": [["cap", "strands"], ["cap", "back", "side", "strands", "knot"]],
		"fit": {"wide": 8.0, "slide": 0.06, "shoulders": 0.04, "arms": 0.010, "guards": {"sode": "L", "sodeR": "R"}, "boxes": {"chest": 0.040, "ribs": 0.034, "sash": 0.023, "hips": 0.030, "coat tails": 0.03, "neck": 0.02, "head": 0.03}, "more": [["helmet", "head", Vector3(0, 0.02, -0.03), Vector3(0, 0.05, -0.01), 0.182, 0.160]], "belt": Vector3(0.034, 0.0, 0.046), "gourd": Vector3(0.0, 0.0, 0.034),
			"skirt": {"skFL": [0.40, 0.030, 0.47, 0.40], "skFR": [0.40, 0.030, 0.47, 0.40], "skSL": [0.34, 0.030, 1.18, 0.50], "skSR": [0.34, 0.030, 1.18, 0.50], "skBL": [0.37, 0.030, 2.52, 0.52], "skBR": [0.37, 0.030, 2.52, 0.52]}}},
	"moon_bear": {"name": "Moon Bear", "kanji": "月の輪", "weight": 13.0, "cut": 0.14, "thrust": 0.16, "crush": 0.2, "through_guard": 0.22, "steady": 0.16,
		"story": "The bear came down from the snow, hungry. They were alike. He asked its pardon before he took its coat.",
		"files": ["moon_bear"], "hair": ["cap", "strands", "knot"],
		"fit": {"wide": 9.0, "slide": 0.06, "shoulders": 0.045, "arms": 0.026, "guards": {}, "boxes": {"chest": 0.060, "ribs": 0.062, "sash": 0.046, "hips": 0.054, "coat tails": 0.060, "neck": 0.03, "thighR": 0.045, "thighL": 0.02}, "belt": Vector3(0.034, 0.0, 0.044), "gourd": Vector3(-0.01, 0.0, 0.050)}},
	"paper_names": {"name": "Paper Names", "kanji": "紙衣", "weight": 1.5, "cut": -0.15, "thrust": -0.15, "crush": -0.15, "through_guard": 0.32, "steady": -0.1,
		"story": "Letters that never arrived, oiled and glued into a coat. He can read every name on it without looking.",
		"files": ["paper_names"], "keeps": ["feet", "sandals"],
		"fit": {"wide": 2.0, "slide": 0.05, "shoulders": 0.02, "arms": 0.022, "guards": {}, "boxes": {"coat tails": 0.03, "hips": 0.024, "sash": 0.026, "ribs": 0.018}, "belt": Vector3(0.012, 0.0, 0.016), "gourd": Vector3(0.0, 0.0, 0.020)}},
	"road": {"name": "Road Clothes", "kanji": "旅装", "story": "What is left of a soldier's clothes. One shoulder guard, one crest, cut through.", "weight": 4.0, "cut": 0.0, "thrust": 0.0, "crush": 0.0, "through_guard": 0.25, "steady": 0.0, "files": []},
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
