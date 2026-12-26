extends RefCounted
## HIS FACE. EXPRESSIONS mixes the shapes sculpted into characters/ronin.glb; MOVES says which one he wears, and when.
##
## Amounts go from 0 (not at all) to 1 (fully). Shapes ending in _L and _R are his left and right side;
## "brow_angry" without a side means both. Change any number, press F5 and look.
## In the story, call:  model.express("grief")        and he keeps it until  model.express("")
##                      model.express("surprised", 1.5)   shows it for 1.5 seconds

const SIDED := ["brow_angry", "brow_sad", "brow_up", "eye_close", "eye_half", "eye_squint", "eye_wide", "eye_smile", "mouth_smile"]

const EXPRESSIONS := {
	"calm": {},
	# Fighting
	"focused": {"brow_angry": 0.45, "eye_squint": 0.35, "mouth_press": 0.6},
	"braced": {"brow_angry": 0.70, "eye_squint": 0.65, "mouth_press": 1.0},
	"cold": {"brow_angry": 0.35, "eye_half": 0.7, "mouth_frown": 0.35},
	"exhale": {"brow_angry": 0.7, "eye_squint": 0.3, "mouth_open": 1.0},
	"fierce": {"brow_angry": 1.0, "eye_squint": 0.3, "mouth_grit": 0.7, "snarl": 0.8},
	"shout": {"brow_angry": 0.9, "eye_squint": 0.25, "mouth_shout": 0.7, "snarl": 0.5},
	"strain": {"brow_angry": 0.8, "eye_squint": 1.0, "mouth_grit": 1.0, "snarl": 0.6},
	"roar": {"brow_angry": 1.0, "eye_wide": 0.35, "mouth_shout": 1.0, "snarl": 0.8},
	"lunge": {"brow_angry": 1.0, "eye_half": 0.35, "mouth_open": 0.7, "mouth_grit": 0.35, "snarl": 0.6},
	"alert": {"brow_up": 0.6, "eye_wide": 0.7, "mouth_open": 0.35},
	"parry": {"brow_angry": 0.9, "eye_wide": 0.9, "mouth_grit": 0.55},
	# Hurt
	"pain": {"brow_angry_R": 1.0, "brow_angry_L": 0.5, "brow_sad_L": 0.5, "eye_close_R": 1.0, "eye_squint_L": 0.8, "mouth_grit": 1.0, "snarl": 0.9},
	"agony": {"brow_sad": 0.6, "brow_angry": 0.5, "eye_close": 1.0, "mouth_shout": 0.75, "snarl": 0.7},
	"dazed": {"brow_sad": 0.9, "eye_half_L": 0.75, "eye_half_R": 1.0, "look_down": 0.3, "mouth_open": 1.0},
	"worn": {"brow_sad": 0.35, "brow_angry": 0.30, "eye_half": 0.35, "mouth_open": 0.6},
	"beaten": {"brow_sad": 0.7, "eye_close": 1.0, "mouth_open": 0.5, "mouth_frown": 0.3},
	# Quiet moments
	"drinking": {"brow_up": 0.35, "eye_close": 1.0, "mouth_open": 0.5},
	"relief": {"brow_sad": 0.35, "eye_close": 0.9, "mouth_open": 0.45, "mouth_smile": 0.3},
	"at_peace": {"brow_up": 0.15, "eye_close": 1.0},
	# Story
	"warm": {"brow_up": 0.25, "eye_smile": 0.45, "mouth_smile": 0.8},
	"smirk": {"brow_up_L": 0.55, "eye_half": 0.35, "mouth_smile_L": 1.0, "mouth_smile_R": 0.15},
	"laugh": {"brow_up": 0.5, "eye_smile": 1.0, "mouth_shout": 0.5, "mouth_smile": 0.9},
	"surprised": {"brow_up": 1.0, "eye_wide": 1.0, "mouth_open": 1.0},
	"afraid": {"brow_sad": 1.0, "eye_wide": 0.8, "mouth_grit": 0.35, "mouth_frown": 0.6},
	"suspicious": {"brow_up_L": 0.7, "brow_angry_R": 0.8, "eye_half": 0.5, "look_left": 0.8, "mouth_press": 0.8},
	"disgust": {"brow_angry_L": 0.7, "brow_angry_R": 0.4, "eye_half": 0.4, "snarl": 1.0, "mouth_frown": 0.9},
	"weary": {"brow_sad": 0.45, "eye_half": 0.8, "mouth_frown": 0.35},
	"sad": {"brow_sad": 1.0, "eye_half": 0.45, "look_down": 0.7, "mouth_frown": 0.8},
	"grief": {"brow_sad": 1.0, "eye_close": 1.0, "mouth_grit": 0.6, "mouth_frown": 0.9},
}

## [when, expression]. Attacks: "when" is [part of the wind-up, seconds, part of the recovery], as in ronin_moves.gd.
## Other states: seconds; a negative time counts back from the end. What is not listed here keeps the calm face.
const MOVES := {
	"ATTACK light1": [[[0, 0, 0], "focused"], [[0.8, 0, 0], "exhale"], [[1, 0.1, 0.6], "focused"]],
	"ATTACK light2": [[[0, 0, 0], "focused"], [[0.6, 0, 0], "fierce"], [[1, 0.1, 0.6], "focused"]],
	"ATTACK light3": [[[0, 0, 0], "braced"], [[0.75, 0, 0], "shout"], [[1, 0.1, 0.5], "focused"]],
	# Skills
	"ATTACK first_leaf": [[[0, 0, 0], "cold"], [[0.80, 0, 0], "lunge"], [[1, 0.1, 0.4], "cold"], [[1, 0.1, 0.9], "focused"]],
	"ATTACK scatter_one": [[[0, 0, 0], "focused"], [[0.7, 0, 0], "exhale"]],
	"ATTACK scatter_two": [[[0, 0, 0], "exhale"], [[1, 0.1, 0.4], "focused"]],
	"ATTACK scatter_three": [[[0, 0, 0], "braced"], [[0.8, 0, 0], "fierce"], [[1, 0.1, 0.5], "focused"]],
	"ATTACK red_gust": [[[0, 0, 0], "braced"], [[0.85, 0, 0], "shout"], [[1, 0.1, 0.5], "focused"]],
	"ATTACK last_fall": [[[0, 0, 0], "at_peace"], [[0.42, 0, 0], "sad"], [[0.70, 0, 0], "strain"], [[0.92, 0, 0], "roar"], [[1, 0.1, 0.18], "grief"], [[1, 0.1, 0.80], "focused"]],
	"ATTACK moon_water": [[[0, 0, 0], "at_peace"], [[1, 0, 0.3], "focused"]],
	"ATTACK moon_answer": [[[0, 0, 0], "cold"], [[1, 0, 0], "fierce"], [[1, 0.1, 0.4], "cold"]],
	"ATTACK moonlit_edge": [[[0, 0, 0], "at_peace"], [[0.55, 0, 0], "cold"], [[1, 0, 0.5], "focused"]],
	"ATTACK crescent": [[[0, 0, 0], "cold"], [[0.85, 0, 0], "exhale"], [[1, 0.1, 0.4], "cold"]],
	"ATTACK crescent_back": [[[0, 0, 0], "cold"], [[0.8, 0, 0], "fierce"], [[1, 0.1, 0.4], "cold"]],
	"ATTACK full_moon": [[[0, 0, 0], "at_peace"], [[0.64, 0, 0], "cold"], [[0.93, 0, 0], "roar"], [[1, 0.1, 0.35], "cold"], [[1, 0.1, 0.85], "focused"]],
	"ATTACK first_toll": [[[0, 0, 0], "braced"], [[0.8, 0, 0], "lunge"], [[1, 0.1, 0.5], "focused"]],
	"ATTACK falling_bell": [[[0, 0, 0], "strain"], [[0.88, 0, 0], "roar"], [[1, 0.1, 0.45], "strain"], [[1, 0.1, 0.85], "focused"]],
	"ATTACK long_echo": [[[0, 0, 0], "braced"], [[0.88, 0, 0], "shout"], [[1, 0.1, 0.40], "strain"], [[1, 0.1, 0.85], "focused"]],
	"ATTACK night_bell_one": [[[0, 0, 0], "braced"], [[0.88, 0, 0], "exhale"], [[1, 0.1, 0.4], "focused"]],
	"ATTACK night_bell_two": [[[0, 0, 0], "strain"], [[0.86, 0, 0], "shout"], [[1, 0.1, 0.4], "focused"]],
	"ATTACK night_bell_three": [[[0, 0, 0], "strain"], [[0.88, 0, 0], "roar"], [[1, 0.1, 0.55], "worn"], [[1, 0.1, 0.9], "focused"]],
	# Light blows of single armors
	"ATTACK tide_dash": [[[0, 0, 0], "cold"], [[1, 0, 0], "lunge"], [[1, 0.1, 0.5], "cold"]],
	"ATTACK tide_third": [[[0, 0, 0], "cold"], [[0.7, 0, 0], "exhale"], [[1, 0.1, 0.3], "alert"], [[1, 0.1, 0.8], "focused"]],
	"ATTACK bell_one": [[[0, 0, 0], "braced"], [[0.85, 0, 0], "fierce"], [[1, 0.1, 0.5], "braced"]],
	"ATTACK bell_two": [[[0, 0, 0], "strain"], [[0.88, 0, 0], "shout"], [[1, 0.1, 0.5], "braced"]],
	"ATTACK heron_stab": [[[0, 0, 0], "cold"], [[0.9, 0, 0], "lunge"], [[1, 0.1, 0.4], "cold"]],
	"ATTACK maple_fourth": [[[0, 0, 0], "braced"], [[0.8, 0, 0], "fierce"], [[1, 0.1, 0.5], "focused"]],
	"ATTACK bear_third": [[[0, 0, 0], "fierce"], [[0.8, 0, 0], "roar"], [[1, 0.1, 0.5], "fierce"]],
	"ATTACK paper_cut": [[[0, 0, 0], "parry"], [[1, 0, 0], "exhale"], [[1, 0.1, 0.5], "cold"]],
	"GUARD": [[0.0, "braced"]],
	"PARRY": [[0.0, "parry"], [0.26, "focused"]],
	"DODGE": [[0.0, "alert"], [-0.12, "focused"]],
	"HIT": [[0.0, "pain"], [-0.14, "strain"]],
	"PARRIED": [[0.0, "surprised"], [0.32, "strain"]],
	"STAGGERED": [[0.0, "pain"], [0.38, "dazed"], [-0.50, "strain"], [-0.10, "focused"]],
	"KO": [[0.0, "agony"], [0.55, "dazed"], [0.95, "beaten"]],
	"ITEM": [[0.0, "focused"], [0.30, "drinking"], [0.62, "relief"]],
	"DRAW": [[0.0, "cold"], [0.62, "focused"]],
	"SHEATHE": [[0.0, "calm"], [0.45, "at_peace"], [1.25, "calm"]],
}
## Below this share of his health he breathes through his mouth while he waits.
const WORN_BELOW := 0.3
## How fast the face changes, per second. Pain and shock are sudden, sadness is slow.
const SPEED := {"pain": 45.0, "parry": 45.0, "agony": 40.0, "surprised": 40.0, "alert": 35.0, "roar": 34.0, "shout": 34.0, "exhale": 32.0, "fierce": 30.0, "lunge": 34.0,
	"calm": 6.0, "worn": 5.0, "beaten": 6.0, "at_peace": 7.0, "sad": 4.0, "grief": 5.0, "weary": 4.0, "warm": 6.0}

## An expression as {shape: amount}, with both sides filled in.
static func mix(id: String) -> Dictionary:
	var out := {}
	for k in EXPRESSIONS[id]:
		for s in ([k + "_L", k + "_R"] if k in SIDED else [k]):
			out[s] = out.get(s, 0.0) + EXPRESSIONS[id][k]
	return out
