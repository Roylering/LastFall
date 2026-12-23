extends RefCounted
## HOW THE RONIN MOVES. Everything here leads with the sword: say where the handle is and where the
## blade points, and scripts/ronin_body.gd works out the arms, keeps both hands on the handle and
## keeps everything outside his body.
##
## Directions are seen from his chest: +x his left, +y up, +z forward. Metres and degrees.
## hip: hips moved from standing      hyaw / twist / lean / roll: hips turn, torso turn, bend, tilt
## grip: middle of the handle, from the chest      blade / edge: where the tip and the cutting edge point
## feet: [x, z, toe angle, lift, pitch]      free: his left hand has let go   flip: hands turned to lean on the sword

const STAND := {"L": [0.13, -0.24, 38.0], "R": [-0.10, 0.26, -4.0]}
const NARROW := {"L": [0.14, -0.03, 26.0], "R": [-0.13, 0.08, -10.0]}
const WIDE := {"L": [0.17, -0.34, 45.0], "R": [-0.12, 0.34, -4.0]}

const POSE := {
	"idle": {"hip": [0, -0.085, 0], "hyaw": 16, "twist": -8, "lean": 4, "nod": 2, "feet": STAND, "grip": [0.0, -0.13, 0.40], "blade": [0.02, 0.56, 0.83], "edge": [0, -0.83, 0.56]},
	"relaxed": {"hip": [0, -0.012, 0], "hyaw": 6, "twist": 4, "look": -4, "nod": 3, "feet": {"L": [0.15, 0.02, 20], "R": [-0.15, 0.0, -16]},
		"sheathed": 1, "right": {"at": [-0.300, -0.335, 0.05], "dir": [-0.10, -1, 0.18], "thumb": [0.25, 0.1, 1]},
		"free": 1, "left": {"at": [0.285, -0.225, 0.200], "dir": [-0.35, -0.45, 0.75], "thumb": [-0.45, 0.8, 0.2], "pole": [1, -0.1, -0.7]}},
	"guard": {"hip": [0, -0.12, -0.03], "hyaw": 18, "twist": -6, "lean": 2, "nod": 4, "feet": STAND, "grip": [-0.08, -0.01, 0.42], "blade": [0.52, 0.83, 0.18], "edge": [0.20, -0.33, 0.92]},
	"parry": {"hip": [0.02, -0.11, 0.05], "hyaw": 8, "twist": 16, "lean": 5, "nod": 2, "feet": STAND, "grip": [0.05, 0.12, 0.47], "blade": [0.70, 0.66, 0.28], "edge": [0.35, -0.02, 0.94]},

	# Drawing: hand to the handle, pull along the line of the scabbard, then swing the blade free
	"draw_grab": {"hip": [0, -0.03, 0], "hyaw": -4, "twist": 14, "lean": 8, "nod": 6, "feet": NARROW, "sheathed": 1, "right_free": 0, "drawing": 1, "pulled": 0.0, "poleR": [-1, -0.5, 0.3],
		"free": 1, "left": {"at": [0.30, -0.26, 0.14], "dir": [-0.45, -0.55, 0.6], "thumb": [-0.45, 0.8, 0.3], "pole": [1, -0.1, -0.7]}},
	"draw_pull": {"hip": [0, -0.03, 0.01], "hyaw": 0, "twist": 20, "lean": 10, "nod": 2, "feet": NARROW, "drawing": 1, "pulled": 0.50, "poleR": [-1, -0.5, 0.2],
		"free": 1, "left": {"at": [0.30, -0.26, 0.14], "dir": [-0.45, -0.55, 0.6], "thumb": [-0.45, 0.8, 0.3], "pole": [1, -0.1, -0.7]}},
	"draw_free": {"hip": [0, -0.04, 0.01], "hyaw": 6, "twist": 26, "lean": 12, "nod": 2, "feet": NARROW, "drawing": 1, "pulled": 0.74, "poleR": [-1, -0.6, 0.1],
		"free": 1, "left": {"at": [0.27, -0.16, 0.26], "dir": [-0.45, -0.35, 0.8], "thumb": [-0.45, 0.8, 0.3], "pole": [1, -0.4, -0.5]}},

	# Cut from his right shoulder down to his left
	"slash_ready": {"hip": [0, -0.10, -0.05], "hyaw": -16, "twist": -30, "lean": 0, "nod": 3, "feet": STAND, "grip": [-0.13, 0.15, 0.34], "blade": [-0.28, 0.90, -0.34], "edge": [0.25, 0.40, 0.88]},
	"slash_hit": {"hip": [0, -0.14, 0.06], "hyaw": 4, "twist": -2, "lean": 7, "feet": WIDE, "grip": [0.01, 0.06, 0.50], "blade": [0.05, 0.36, 0.93], "edge": [0.68, -0.70, 0.24], "poleR": [-1, -0.1, 0], "poleL": [0.9, -0.9, -0.2]},
	"slash_end": {"hip": [0, -0.16, 0.10], "hyaw": 26, "twist": 34, "lean": 12, "nod": -2, "feet": WIDE, "grip": [0.05, -0.15, 0.47], "blade": [0.34, -0.42, 0.84], "edge": [0.70, -0.50, -0.50], "poleR": [-0.9, 0.35, 0.1], "poleL": [0.8, -1, -0.4]},

	# Rising cut from his left to his right
	"backslash_ready": {"hip": [0, -0.12, -0.02], "hyaw": 22, "twist": 30, "lean": 4, "nod": 3, "feet": STAND, "grip": [0.10, -0.08, 0.40], "blade": [0.80, 0.42, -0.10], "edge": [0.05, -0.30, 0.95]},
	"backslash_hit": {"hip": [0, -0.14, 0.07], "hyaw": 4, "twist": 2, "lean": 7, "feet": WIDE, "grip": [0.0, 0.0, 0.50], "blade": [0.02, 0.15, 0.99], "edge": [-0.96, 0.26, -0.02]},
	"backslash_end": {"hip": [0, -0.13, 0.10], "hyaw": -14, "twist": -24, "lean": 6, "nod": -1, "feet": WIDE, "grip": [-0.12, 0.08, 0.43], "blade": [-0.76, 0.42, 0.50], "edge": [-0.52, 0.10, -0.85]},

	# Overhead: hands rise in front of the face, stop above the forehead, then cut straight down
	"over_lift": {"hip": [0, -0.09, -0.02], "hyaw": 10, "twist": -6, "lean": 0, "nod": 1, "feet": STAND, "grip": [0.0, 0.26, 0.45], "blade": [0.0, 0.93, 0.36], "edge": [0, -0.36, 0.93]},
	"over_ready": {"hip": [0, -0.06, -0.05], "hyaw": 6, "twist": -4, "lean": -7, "nod": 2, "feet": STAND, "grip": [0.0, 0.60, 0.22], "blade": [0.0, 0.66, -0.75], "edge": [0, 0.75, 0.66], "poleR": [-1, -0.1, 0.5], "poleL": [1, -0.1, 0.5]},
	"over_fall": {"hip": [0, -0.09, 0.03], "hyaw": 6, "twist": -4, "lean": 4, "feet": STAND, "grip": [0.0, 0.46, 0.44], "blade": [0.0, 0.86, 0.50], "edge": [0, -0.50, 0.86], "poleR": [-1, -0.5, 0.2], "poleL": [1, -0.5, 0.2]},
	"over_hit": {"hip": [0, -0.15, 0.09], "hyaw": 6, "twist": -3, "lean": 13, "nod": -2, "feet": WIDE, "grip": [0.0, 0.12, 0.52], "blade": [0.0, 0.22, 0.98], "edge": [0, -0.98, 0.22]},
	"over_end": {"hip": [0, -0.20, 0.13], "hyaw": 8, "twist": -4, "lean": 20, "nod": -6, "feet": WIDE, "grip": [0.0, -0.17, 0.46], "blade": [0.0, -0.10, 0.99], "edge": [0, -0.99, -0.10]},

	"thrust_ready": {"hip": [0, -0.16, -0.10], "hyaw": -26, "twist": -26, "lean": 3, "nod": 2, "feet": STAND, "grip": [-0.09, -0.04, 0.39], "blade": [0.45, 0.05, 0.89], "edge": [0.10, -0.99, 0], "poleR": [-1, 0.1, -0.5], "poleL": [0.7, -1, 0]},
	"thrust_hit": {"hip": [0, -0.21, 0.17], "hyaw": 6, "twist": 6, "lean": 17, "nod": -4, "feet": {"L": [0.16, -0.42, 48], "R": [-0.10, 0.44, -4]}, "grip": [-0.01, 0.05, 0.54], "blade": [-0.05, 0.04, 1], "edge": [0.20, -0.98, 0], "poleR": [-1, -0.3, 0], "poleL": [1, -0.7, 0]},

	"sweep_ready": {"hip": [0, -0.22, -0.05], "hyaw": -26, "twist": -34, "lean": 6, "nod": 2, "feet": WIDE, "grip": [-0.12, -0.10, 0.40], "blade": [-0.92, 0.02, 0.10], "edge": [0.1, -0.2, 0.97]},
	"sweep_hit": {"hip": [0, -0.23, 0.04], "hyaw": 2, "twist": 0, "lean": 10, "feet": WIDE, "grip": [0.0, -0.06, 0.50], "blade": [0.0, -0.06, 1], "edge": [1, 0, 0]},
	"sweep_end": {"hip": [0, -0.24, 0.08], "hyaw": 26, "twist": 34, "lean": 11, "nod": -4, "feet": WIDE, "grip": [0.12, -0.10, 0.42], "blade": [0.92, 0.02, 0.34], "edge": [0.34, 0, -0.94]},

	"drink_take": {"hip": [0, -0.07, 0], "hyaw": 6, "twist": -20, "lean": 9, "nod": 12, "feet": STAND, "grip": [-0.33, -0.22, 0.25], "blade": [-0.35, -0.42, 0.84], "edge": [0, -0.85, -0.45], "poleR": [-1, -0.2, -0.8],
		"free": 1, "left": {"fist": [-0.055, 1.00, 0.235], "dir": [-0.75, -0.62, 0.0], "thumb": [-0.3, 0.55, 0.75], "floor": 1, "pole": [1, -0.5, 0.1]}},
	"drink_ready": {"hip": [0, -0.06, 0], "hyaw": 10, "twist": -4, "lean": 0, "nod": 0, "feet": STAND, "grip": [-0.33, -0.27, 0.25], "blade": [-0.35, -0.42, 0.84], "edge": [0, -0.85, -0.45], "poleR": [-1, -0.2, -0.8], "gourd": 1,
		"free": 1, "left": {"fist": [0.05, 0.12, 0.32], "dir": [-0.90, 0.40, 0.10], "thumb": [0.0, 0.85, -0.5], "pole": [1, -0.7, 0.2]}},
	"drink": {"hip": [0, -0.05, -0.02], "hyaw": 10, "twist": 0, "lean": -10, "nod": -22, "feet": STAND, "grip": [-0.33, -0.27, 0.25], "blade": [-0.35, -0.42, 0.84], "edge": [0, -0.85, -0.45], "poleR": [-1, -0.2, -0.8], "gourd": 1,
		"free": 1, "left": {"fist": [0.015, 0.330, 0.178], "dir": [-0.93, 0.34, 0.05], "thumb": [-0.02, -0.40, -0.92], "pole": [0.8, -1, 0.1]}},

	"dodge": {"hip": [0, -0.24, 0.03], "hyaw": 20, "twist": -6, "lean": 22, "nod": -8, "feet": {"L": [0.17, -0.34, 44], "R": [-0.13, 0.30, -6]}, "grip": [-0.07, -0.06, 0.42], "blade": [-0.45, 0.80, 0.40], "edge": [0.2, -0.35, 0.9]},
	"hit": {"hip": [0.02, -0.12, -0.20], "hyaw": -10, "twist": 26, "lean": -20, "roll": 9, "look": 24, "nod": -10, "feet": {"L": [0.15, -0.44, 44], "R": [-0.11, 0.08, -2, 0.02, -10]}, "grip": [-0.12, 0.00, 0.40], "blade": [-0.72, 0.62, 0.32], "edge": [0.25, -0.2, 0.95]},
	"parried": {"hip": [0, -0.09, -0.14], "hyaw": -18, "twist": -20, "lean": -14, "look": 8, "nod": 2, "feet": {"L": [0.15, -0.36, 42], "R": [-0.12, 0.14, -10]}, "grip": [-0.30, 0.30, 0.31], "blade": [-0.62, 0.76, -0.18], "edge": [0.1, 0.3, 0.95], "poleR": [-1, -0.6, 0],
		"free": 1, "left": {"at": [0.38, 0.04, 0.24], "dir": [0.55, 0.25, 0.75], "thumb": [-0.3, 1, 0], "pole": [0.6, -1, -0.3]}},
	"parried_late": {"hip": [-0.03, -0.14, -0.20], "hyaw": -26, "twist": -28, "lean": -8, "roll": -5, "look": 14, "nod": 10, "feet": {"L": [0.16, -0.42, 46], "R": [-0.12, 0.10, -12]}, "grip": [-0.38, 0.06, 0.28], "blade": [-0.86, 0.40, 0.10], "edge": [0.1, 0.0, 0.99], "poleR": [-1, -0.8, -0.2],
		"free": 1, "left": {"at": [0.36, -0.12, 0.26], "dir": [0.45, -0.25, 0.85], "thumb": [-0.3, 1, 0], "pole": [0.6, -1, -0.4]}},

	# Staggered: he turns the sword over in his right hand, drives the point into the ground,
	# then his left hand joins and he leans on it
	"stagger_plant": {"hip": [0, -0.16, 0.0], "hyaw": 6, "twist": 2, "lean": 18, "nod": 14, "feet": {"L": [0.18, -0.24, 36], "R": [-0.17, 0.10, -14]}, "ground": 1, "grip": [-0.03, 0.92, 0.56], "blade": [0.02, -0.98, 0.18], "edge": [0, 0.18, 0.98], "flip": 1, "poleR": [-1, -0.2, -0.4], "poleL": [1, -0.2, -0.4],
		"free": 1, "left": {"at": [0.27, -0.12, 0.34], "dir": [-0.25, -0.45, 0.85], "thumb": [-0.7, 0.7, 0.1], "pole": [1, -0.6, -0.3]}},
	"staggered": {"hip": [0, -0.25, -0.02], "hyaw": 6, "twist": 2, "lean": 30, "roll": 3, "nod": 34, "feet": {"L": [0.18, -0.24, 36], "R": [-0.17, 0.10, -14]}, "ground": 1, "grip": [-0.03, 0.81, 0.56], "blade": [0.02, -0.99, 0.12], "edge": [0, 0.12, 0.99], "flip": 1, "poleR": [-1, -0.2, -0.4], "poleL": [1, -0.2, -0.4]},
	"kneel": {"hip": [0, -0.42, -0.04], "hyaw": 4, "twist": 4, "lean": 6, "nod": 16, "feet": {"L": [0.13, -0.26, 16, 0.075, 60], "R": [-0.13, -0.12, -12, 0.055, 40]}, "grip": [-0.24, -0.24, 0.32], "blade": [-0.30, -0.25, 0.92], "edge": [0.5, -0.8, 0],
		"free": 1, "left": {"at": [0.33, -0.36, 0.16], "dir": [0.1, -1, 0.2], "thumb": [0, 0.2, 1], "pole": [0.8, 0, -1]}},
	"fallen": {"hip": [0, -0.585, -0.06], "hyaw": 4, "twist": 3, "lean": 34, "roll": -4, "nod": 46, "look": -6, "feet": {"L": [0.12, -0.165, 14, 0.0, 168], "R": [-0.12, -0.165, -14, 0.0, 168]}, "ground": 1, "grip": [-0.56, 0.042, 0.36], "blade": [0.35, 0.0, 0.94], "edge": [0.94, 0, -0.35], "right_free": 1,
		"right": {"fist": [-0.36, 0.075, 0.20], "dir": [-0.15, -0.90, 0.35], "thumb": [0.3, 0.35, 0.9], "floor": 1},
		"free": 1, "left": {"fist": [0.37, 0.075, 0.17], "dir": [0.15, -0.90, 0.35], "thumb": [-0.3, 0.35, 0.9], "floor": 1, "pole": [0.8, -0.2, -1]}},
}

## Each attack is a list of [when, pose]. "when" is [part of the wind-up, seconds, part of the recovery]:
## [0.6, 0, 0] is 60% into the wind-up, [1, 0.05, 0] is 0.05 s after the blade can hit.
const ATTACK := {
	"slash": [[[0.62, 0, 0], "slash_ready"], [[1, 0.015, 0], "slash_hit"], [[1, 0.085, 0], "slash_end"], [[1, 0.1, 0.45], "slash_end"], [[1, 0.1, 1.0], "idle"]],
	"backslash": [[[0.62, 0, 0], "backslash_ready"], [[1, 0.015, 0], "backslash_hit"], [[1, 0.085, 0], "backslash_end"], [[1, 0.1, 0.45], "backslash_end"], [[1, 0.1, 1.0], "idle"]],
	"overhead": [[[0.34, 0, 0], "over_lift"], [[0.70, 0, 0], "over_ready"], [[1, -0.055, 0], "over_ready"], [[1, -0.018, 0], "over_fall"], [[1, 0.025, 0], "over_hit"], [[1, 0.085, 0], "over_end"], [[1, 0.1, 0.45], "over_end"], [[1, 0.1, 1.0], "idle"]],
	"thrust": [[[0.62, 0, 0], "thrust_ready"], [[1, -0.05, 0], "thrust_ready"], [[1, 0.03, 0], "thrust_hit"], [[1, 0.1, 0.35], "thrust_hit"], [[1, 0.1, 1.0], "idle"]],
	"sweep": [[[0.62, 0, 0], "sweep_ready"], [[1, -0.06, 0], "sweep_ready"], [[1, 0.02, 0], "sweep_hit"], [[1, 0.10, 0], "sweep_end"], [[1, 0.1, 0.45], "sweep_end"], [[1, 0.1, 1.0], "idle"]],
}
## Other states: [seconds, pose]. A negative time counts back from the end of the state.
const REACTION := {
	"DODGE": [[0.12, "dodge"], [-0.13, "dodge"], [-0.0, "idle"]],
	"HIT": [[0.06, "hit"], [-0.20, "hit"], [-0.0, "idle"]],
	"PARRIED": [[0.13, "parried"], [-0.32, "parried_late"], [-0.0, "idle"]],
	"ITEM": [[0.15, "drink_take"], [0.19, "drink_take"], [0.29, "drink_ready"], [0.40, "drink"], [0.57, "drink"], [0.66, "drink_ready"], [0.80, "idle"]],
	"DRAW": [[0.20, "draw_grab"], [0.25, "draw_grab"], [0.43, "draw_pull"], [0.52, "draw_free"], [0.80, "idle"]],
	"SHEATHE": [[0.45, "draw_free"], [0.60, "draw_pull"], [0.95, "draw_grab"], [1.05, "draw_grab"], [1.45, "relaxed"]],
	"KO": [[0.10, "hit"], [0.45, "kneel"], [0.62, "kneel"], [1.05, "fallen"]],
	"STAGGERED": [[0.24, "stagger_plant"], [0.50, "staggered"], [-0.55, "staggered"], [-0.28, "stagger_plant"], [-0.0, "idle"]],
	"PARRY": [[0.05, "parry"], [0.17, "parry"], [0.32, "idle"]],
}
