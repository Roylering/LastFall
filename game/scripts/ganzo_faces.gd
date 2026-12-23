extends RefCounted
## GANZO'S FACE. Works like ronin_faces.gd. He is louder and prouder than the ronin: he grins when he hurts you.

const Shared = preload("res://scripts/ronin_faces.gd")

const EXPRESSIONS := {
	"calm": {"brow_angry": 0.35, "eye_half": 0.30},
	"proud": {"brow_up": 0.25, "eye_half": 0.50, "mouth_frown": 0.45},
	"glare": {"brow_angry": 0.75, "eye_squint": 0.35, "mouth_press": 0.7},
	"braced": {"brow_angry": 0.85, "eye_squint": 0.75, "mouth_grit": 0.45},
	"effort": {"brow_angry": 0.95, "eye_squint": 0.7, "mouth_grit": 0.9, "snarl": 0.8},
	"bark": {"brow_angry": 1.0, "eye_half": 0.15, "mouth_shout": 0.75, "snarl": 0.7},
	"bellow": {"brow_angry": 1.0, "eye_wide": 0.40, "mouth_shout": 1.0, "snarl": 1.0},
	"grin": {"brow_angry": 0.55, "eye_half": 0.30, "mouth_smile": 0.85, "mouth_grit": 0.55},
	"mad_grin": {"brow_angry": 0.60, "eye_wide": 0.75, "mouth_smile": 1.0, "mouth_grit": 0.95},
	"sneer": {"brow_up_L": 0.4, "brow_angry_R": 0.6, "eye_half": 0.45, "mouth_smile_R": 0.9, "snarl": 0.6},
	"shocked": {"brow_up": 0.9, "eye_wide": 1.0, "mouth_open": 1.0},
	"pain": {"brow_angry_L": 1.0, "brow_angry_R": 0.6, "eye_close_L": 1.0, "eye_squint_R": 0.8, "mouth_grit": 1.0, "snarl": 1.0},
	"agony": {"brow_sad": 0.6, "brow_angry": 0.5, "eye_close": 1.0, "mouth_shout": 0.9, "snarl": 0.7},
	"dazed": {"brow_sad": 0.9, "eye_half_L": 1.0, "eye_half_R": 0.75, "look_down": 0.3, "mouth_open": 1.0},
	"worn": {"brow_angry": 0.55, "eye_half": 0.35, "mouth_open": 0.7},
	"beaten": {"brow_sad": 0.8, "eye_close": 1.0, "mouth_open": 0.5, "mouth_frown": 0.3},
	"respect": {"brow_sad": 0.35, "eye_close": 1.0, "mouth_press": 0.5},
}
const MOVES := {
	"ATTACK g_swing": [[[0, 0, 0], "glare"], [[0.75, 0, 0], "effort"], [[1, 0.1, 0.6], "calm"]],
	"ATTACK g_back": [[[0, 0, 0], "grin"], [[0.7, 0, 0], "effort"], [[1, 0.1, 0.6], "calm"]],
	"ATTACK g_smash": [[[0, 0, 0], "effort"], [[0.88, 0, 0], "bark"], [[1, 0.1, 0.4], "effort"], [[1, 0.1, 0.8], "calm"]],
	"ATTACK g_ram": [[[0, 0, 0], "glare"], [[0.85, 0, 0], "bark"], [[1, 0.1, 0.6], "calm"]],
	"ATTACK g_kick": [[[0, 0, 0], "sneer"], [[0.8, 0, 0], "effort"], [[1, 0.1, 0.5], "sneer"]],
	"ATTACK g_quake": [[[0, 0, 0], "effort"], [[0.45, 0, 0], "mad_grin"], [[0.84, 0, 0], "bellow"], [[1, 0.1, 0.35], "effort"], [[1, 0.1, 0.8], "worn"]],
	"ATTACK g_storm1": [[[0, 0, 0], "mad_grin"], [[0.75, 0, 0], "effort"]],
	"ATTACK g_storm2": [[[0, 0, 0], "effort"], [[0.75, 0, 0], "bark"]],
	"ATTACK g_storm3": [[[0, 0, 0], "bark"], [[0.7, 0, 0], "bellow"], [[1, 0.1, 0.35], "worn"], [[1, 0.1, 0.9], "calm"]],
	"GUARD": [[0.0, "braced"]],
	"PARRY": [[0.0, "sneer"]],
	"DODGE": [[0.0, "glare"]],
	"HIT": [[0.0, "pain"], [-0.14, "glare"]],
	"PARRIED": [[0.0, "shocked"], [0.40, "effort"]],
	"STAGGERED": [[0.0, "pain"], [0.40, "dazed"], [-0.55, "effort"], [-0.10, "glare"]],
	"KO": [[0.0, "agony"], [0.65, "dazed"], [1.15, "beaten"]],
	"DRAW": [[0.0, "grin"], [0.6, "glare"]],
	"SHEATHE": [[0.0, "calm"], [0.6, "respect"], [1.5, "proud"]],
}
const WORN_BELOW := 0.3
const SPEED := {"pain": 45.0, "shocked": 45.0, "agony": 40.0, "bellow": 34.0, "bark": 34.0, "effort": 26.0, "calm": 6.0, "worn": 5.0, "beaten": 6.0, "respect": 6.0, "proud": 4.0, "grin": 10.0, "mad_grin": 14.0}

## Every expression he has: his own, plus the ronin's story faces.
static func all() -> Array:
	var out: Array = EXPRESSIONS.keys()
	for id in Shared.EXPRESSIONS:
		if not id in out:
			out.append(id)
	return out

static func mix(id: String) -> Dictionary:
	if not EXPRESSIONS.has(id):
		return Shared.mix(id)
	var out := {}
	for k in EXPRESSIONS[id]:
		for s in ([k + "_L", k + "_R"] if k in Shared.SIDED else [k]):
			out[s] = out.get(s, 0.0) + EXPRESSIONS[id][k]
	return out
