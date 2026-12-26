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

const DEEP := {"L": [0.16, -0.44, 47], "R": [-0.10, 0.45, -4]}
const PAPER_LEFT := {"at": [0.34, -0.10, 0.20], "dir": [0.35, -0.55, 0.75], "thumb": [-0.4, 0.8, 0.3], "pole": [0.8, -0.6, -0.6]}

const POSE := {
	"idle": {"hip": [0, -0.085, 0], "hyaw": 16, "twist": -8, "lean": 4, "nod": 2, "feet": STAND, "grip": [0.0, -0.13, 0.40], "blade": [0.02, 0.56, 0.83], "edge": [0, -0.83, 0.56]},
	"idle_turned": {"hip": [0, -0.085, 0], "hyaw": 16, "twist": -8, "lean": 4, "nod": 2, "poleR": [-1, -0.8, -0.1], "poleL": [1, -0.8, -0.1], "feet": STAND, "grip": [0.0, -0.13, 0.40], "blade": [0.02, 0.56, 0.83], "edge": [0, -0.83, 0.56], "spin": 360},      # the same, after a full turn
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

	# ======== SKILLS ========
	# First Leaf: low under everything, the sword held back at his left, one flat cut as he arrives
	"leaf_set": {"hip": [0, -0.20, -0.08], "hyaw": 26, "twist": 30, "lean": 14, "nod": -6, "feet": STAND, "grip": [0.11, -0.10, 0.38], "blade": [0.88, 0.22, -0.10], "edge": [0.08, -0.20, 0.97]},
	"leaf_run": {"hip": [0, -0.22, 0.12], "hyaw": 24, "twist": 28, "lean": 24, "nod": -14, "feet": {"L": [0.15, -0.46, 40, 0.03, 34], "R": [-0.10, 0.36, -4, 0.05, -8]}, "grip": [0.11, -0.08, 0.40], "blade": [0.88, 0.20, -0.04], "edge": [0.05, -0.20, 0.97]},
	"leaf_hit": {"hip": [0, -0.20, 0.14], "hyaw": 0, "twist": 0, "lean": 21, "nod": -8, "feet": DEEP, "grip": [0.0, -0.02, 0.52], "blade": [0.0, -0.02, 1], "edge": [-1, 0.05, 0]},
	"leaf_end": {"hip": [0, -0.20, 0.14], "hyaw": -22, "twist": -32, "lean": 17, "nod": -6, "feet": DEEP, "grip": [-0.14, 0.02, 0.45], "blade": [-0.90, 0.10, 0.42], "edge": [-0.42, 0.04, -0.90]},

	# Scattering Wind: upright and light, hips lead; right to left, back again, then a full turn
	"scatter_a": {"hip": [0, -0.10, -0.02], "hyaw": -18, "twist": -28, "lean": 2, "nod": 3, "feet": STAND, "grip": [-0.13, 0.08, 0.38], "blade": [-0.80, 0.52, -0.20], "edge": [0.20, 0.10, 0.97]},
	"scatter_a_hit": {"hip": [0, -0.13, 0.05], "hyaw": 4, "twist": 0, "lean": 6, "feet": WIDE, "grip": [0.0, 0.04, 0.51], "blade": [0.02, 0.10, 0.99], "edge": [0.96, -0.26, 0]},
	"scatter_a_end": {"hip": [0, -0.14, 0.08], "hyaw": 34, "twist": 46, "lean": 8, "nod": -1, "feet": WIDE, "grip": [0.04, -0.05, 0.41], "blade": [0.4, 0.05, 0.9], "edge": [0.81, -0.17, -0.43], "poleR": [-0.6, 0.62, 0.01], "poleL": [0.45, -0.58, -0.55]},
	"scatter_b": {"hip": [0, -0.14, 0.03], "hyaw": 24, "twist": 30, "lean": 6, "nod": 1, "feet": WIDE, "grip": [0.11, -0.02, 0.41], "blade": [0.90, 0.26, 0.05], "edge": [0.0, -0.30, 0.95]},
	"scatter_b_hit": {"hip": [0, -0.13, 0.08], "hyaw": 2, "twist": 0, "lean": 7, "feet": WIDE, "grip": [0.0, 0.05, 0.51], "blade": [0.0, 0.12, 0.99], "edge": [-0.97, 0.22, 0]},
	"scatter_b_end": {"hip": [0, -0.11, 0.07], "hyaw": -20, "twist": -30, "lean": 3, "nod": 0, "feet": WIDE, "grip": [-0.14, 0.10, 0.42], "blade": [-0.86, 0.36, 0.30], "edge": [-0.35, 0.05, -0.93]},
	"scatter_c": {"hip": [0, -0.15, -0.01], "hyaw": -30, "twist": -34, "lean": 5, "nod": 2, "feet": STAND, "grip": [-0.14, 0.02, 0.41], "blade": [-0.93, 0.12, -0.02], "edge": [0.02, 0.02, 1], "spin": -15},
	"scatter_turn": {"hip": [0, -0.09, 0], "hyaw": 0, "twist": -10, "lean": 1, "nod": 0, "feet": {"L": [0.12, 0.04, 20], "R": [-0.12, 0.05, -10, 0.12, 20]}, "grip": [-0.05, 0.02, 0.48], "blade": [-0.40, 0.08, 0.91], "edge": [0.91, 0.02, 0.40], "spin": 175},
	"scatter_c_hit": {"hip": [0, -0.17, 0.06], "hyaw": 4, "twist": 4, "lean": 6, "feet": WIDE, "grip": [0.0, -0.01, 0.51], "blade": [0.05, -0.01, 0.96], "edge": [0.98, -0.13, -0.06], "spin": 360, "poleR": [-0.95, -1.31, 0.02], "poleL": [0.74, -1.16, -0.24]},
	"scatter_c_end": {"hip": [0, -0.19, 0.09], "hyaw": 42, "twist": 52, "lean": 9, "nod": -3, "feet": WIDE, "grip": [0.05, -0.01, 0.4], "blade": [0.34, 0.08, 0.99], "edge": [1.01, -0.03, -0.38], "spin": 360, "poleR": [-0.76, -0.23, 0.28], "poleL": [0.53, -1.33, -0.54]},
	"scatter_c_mid": {"hip": [0, -0.18, 0.07], "hyaw": 20, "twist": 24, "lean": 7, "nod": -1, "feet": WIDE, "grip": [0.02, 0.0, 0.47], "blade": [0.16, 0.05, 0.99], "edge": [0.98, -0.10, -0.16], "spin": 360, "poleR": [-0.85, -0.40, 0.15], "poleL": [0.65, -1.25, -0.40]},
	"scatter_c_back": {"hip": [0, -0.13, 0.04], "hyaw": 24, "twist": 14, "lean": 6, "nod": 0, "feet": WIDE, "grip": [0.02, -0.07, 0.43], "blade": [0.16, 0.30, 0.94], "edge": [0.62, -0.75, 0.13], "spin": 360},

	# Red Gust: the blade comes from far behind and below, and lifts the whole hillside
	"gust_low": {"hip": [0, -0.25, -0.08], "hyaw": -32, "twist": -38, "lean": 12, "nod": -2, "feet": WIDE, "grip": [-0.18, -0.12, 0.37], "blade": [-0.86, -0.30, -0.22], "edge": [0.10, 0.25, 0.96]},
	"gust_hit": {"hip": [0, -0.20, 0.08], "hyaw": 2, "twist": 0, "lean": 10, "nod": -2, "feet": WIDE, "grip": [0.0, 0.04, 0.48], "blade": [-0.09, 0.11, 0.94], "edge": [0.82, 0.45, 0.02], "poleR": [-0.5, -0.99, 0.45], "poleL": [1.2, -0.79, -0.19]},
	"gust_end": {"hip": [0, -0.12, 0.12], "hyaw": 42, "twist": 50, "lean": 2, "nod": -2, "feet": WIDE, "grip": [0.05, 0.10, 0.48], "blade": [0.29, 0.59, 0.75], "edge": [0.81, 0.22, -0.56], "poleR": [-0.9, 0.1, 0.1], "poleL": [0.42, -0.99, -0.53]},

	# Last Fall: he gathers it slowly, holds it over his shoulder, and lets it go once
	"fall_gather": {"hip": [0, -0.16, -0.04], "hyaw": -22, "twist": -26, "lean": 6, "nod": 12, "feet": STAND, "grip": [-0.16, -0.18, 0.34], "blade": [-0.70, -0.42, 0.40], "edge": [-0.15, -0.70, -0.60]},
	"fall_high": {"hip": [0, -0.05, -0.08], "hyaw": -26, "twist": -32, "lean": -7, "nod": 4, "feet": STAND, "grip": [-0.10, 0.44, 0.27], "blade": [-0.46, 0.70, -0.55], "edge": [0.20, 0.62, 0.75], "poleR": [-1, -0.2, 0.3], "poleL": [1, -0.3, 0.6]},
	"fall_hit": {"hip": [0, -0.20, 0.12], "hyaw": 2, "twist": -2, "lean": 14, "nod": -4, "feet": DEEP, "grip": [0.0, 0.08, 0.54], "blade": [0.02, 0.18, 0.98], "edge": [0.70, -0.70, 0.12]},
	"fall_end": {"hip": [0, -0.22, 0.14], "hyaw": 38, "twist": 48, "lean": 20, "nod": 4, "feet": DEEP, "grip": [0.04, -0.16, 0.47], "blade": [0.33, -0.37, 0.85], "edge": [0.75, -0.44, -0.48], "poleR": [-0.74, 0.49, -0.04], "poleL": [0.87, -1.17, -0.13]},

	# Moon in Water: the point sinks as if into a pond, and he does not look. The answer rises from it
	"water": {"hip": [0, -0.09, -0.03], "hyaw": 14, "twist": -6, "lean": 3, "nod": 9, "feet": STAND, "grip": [0.0, -0.25, 0.38], "blade": [0.02, -0.50, 0.86], "edge": [0, -0.86, -0.50]},
	"answer_low": {"hip": [0.06, -0.19, 0.02], "hyaw": -16, "twist": -22, "lean": 12, "roll": 5, "nod": -4, "feet": WIDE, "grip": [-0.12, -0.20, 0.42], "blade": [-0.62, -0.40, 0.66], "edge": [0.62, 0.20, 0.72]},
	"answer_hit": {"hip": [0.04, -0.15, 0.10], "hyaw": 4, "twist": 2, "lean": 6, "nod": -2, "feet": DEEP, "grip": [-0.02, -0.03, 0.59], "blade": [-0.17, 0.52, 0.91], "edge": [0.85, 0.57, -0.09], "poleR": [-0.57, 0.09, -0.12], "poleL": [1.29, -1.13, -0.77]},
	"answer_end": {"hip": [0, -0.08, 0.12], "hyaw": 30, "twist": 36, "lean": -3, "nod": 2, "feet": WIDE, "grip": [0.06, 0.12, 0.47], "blade": [0.30, 0.80, 0.52], "edge": [0.74, 0.20, -0.62], "poleR": [-0.9, -0.3, 0.1], "poleL": [0.8, -1, -0.4]},

	# Moonlit Edge: the blade upright before his face, then laid across his eyes until the moon lies in it
	"moon_raise": {"hip": [0, -0.06, -0.01], "hyaw": 10, "twist": -4, "lean": 0, "nod": 4, "feet": STAND, "grip": [-0.02, 0.0, 0.37], "blade": [0.0, 0.99, 0.10], "edge": [0, -0.10, 0.99]},
	"moon_lay": {"hip": [0, -0.07, -0.03], "hyaw": 2, "twist": -10, "lean": -2, "nod": 0, "feet": STAND, "grip": [-0.21, 0.24, 0.36], "blade": [0.95, 0.20, 0.22], "edge": [-0.18, 0.97, -0.10], "poleR": [-1, -0.2, 0.1], "poleL": [0.7, -1, 0.3]},

	# Crescent: from low at his left up over his right shoulder, and for the second one down again
	"crescent_low": {"hip": [0, -0.21, -0.04], "hyaw": 28, "twist": 34, "lean": 11, "nod": -2, "feet": STAND, "grip": [0.12, -0.10, 0.39], "blade": [0.84, 0.16, -0.02], "edge": [0.03, -0.20, 0.97], "poleL": [1, -0.6, -0.6], "poleR": [-0.9, -0.6, 0.1]},
	"crescent_hit": {"hip": [0, -0.15, 0.06], "hyaw": 4, "twist": 0, "lean": 6, "feet": WIDE, "grip": [-0.01, 0.02, 0.52], "blade": [-0.07, 0.25, 0.95], "edge": [-0.78, 0.57, -0.1], "poleR": [-0.45, -1.16, -0.71], "poleL": [0.87, -0.77, -0.02]},
	"crescent_high": {"hip": [0, -0.07, 0.08], "hyaw": -20, "twist": -28, "lean": -4, "nod": 3, "feet": WIDE, "grip": [-0.13, 0.33, 0.38], "blade": [-0.58, 0.80, 0.02], "edge": [-0.10, -0.05, -0.99], "poleR": [-1, -0.4, 0.1], "poleL": [1, -0.6, 0.3]},
	"crescent_over": {"hip": [0, -0.08, 0.04], "hyaw": -20, "twist": -30, "lean": -4, "nod": 3, "feet": WIDE, "grip": [-0.13, 0.34, 0.34], "blade": [-0.50, 0.80, -0.32], "edge": [0.20, 0.30, 0.93], "poleR": [-1, -0.4, 0.1], "poleL": [1, -0.6, 0.3]},
	"crescent_back_end": {"hip": [0, -0.21, 0.11], "hyaw": 32, "twist": 42, "lean": 13, "nod": -2, "feet": WIDE, "grip": [0.04, -0.13, 0.48], "blade": [0.35, -0.35, 0.9], "edge": [0.74, -0.5, -0.51], "poleR": [-0.66, -0.01, 0.37], "poleL": [0.99, -1.05, -0.54]},

	# Full Moon: the point draws one slow circle, then everything comes straight down
	"moon_down": {"hip": [0, -0.13, -0.02], "hyaw": 10, "twist": -4, "lean": 4, "nod": 6, "feet": STAND, "grip": [0.0, -0.22, 0.42], "blade": [0.0, -0.45, 0.89], "edge": [0, -0.89, -0.45]},
	"moon_left": {"hip": [0, -0.12, -0.01], "hyaw": 14, "twist": 8, "lean": 3, "nod": 3, "feet": STAND, "grip": [0.10, 0.02, 0.45], "blade": [0.72, 0.22, 0.66], "edge": [0.20, -0.97, 0.10]},
	"moon_up": {"hip": [0, -0.08, -0.02], "hyaw": 10, "twist": -4, "lean": 0, "nod": 0, "feet": STAND, "grip": [0.0, 0.22, 0.43], "blade": [0.0, 0.95, 0.30], "edge": [0, -0.30, 0.95]},
	"moon_right": {"hip": [0, -0.12, -0.01], "hyaw": 6, "twist": -14, "lean": 3, "nod": 3, "feet": STAND, "grip": [-0.12, 0.02, 0.44], "blade": [-0.72, 0.22, 0.66], "edge": [-0.20, -0.97, 0.10]},
	"moon_end": {"hip": [0, -0.20, 0.16], "hyaw": 8, "twist": -4, "lean": 14, "nod": -6, "feet": DEEP, "grip": [0.0, 0.02, 0.55], "blade": [0.0, 0.0, 1], "edge": [0, -1, 0]},

	# First Toll: the end of the handle, driven forward from his shoulder
	"toll_ready": {"hip": [0, -0.16, -0.07], "hyaw": -26, "twist": -32, "lean": 3, "nod": 3, "feet": STAND, "grip": [-0.19, 0.04, 0.24], "blade": [-0.50, 0.50, -0.70], "edge": [0.10, 0.80, 0.55]},
	"toll_hit": {"hip": [0, -0.20, 0.15], "hyaw": 16, "twist": 22, "lean": 14, "nod": -4, "feet": DEEP, "grip": [-0.03, 0.10, 0.54], "blade": [-0.66, 0.34, -0.66], "edge": [0.10, 0.90, 0.36]},

	# Falling Bell: all his weight goes up, waits, and drops
	"bell_lift": {"hip": [0, -0.12, -0.04], "hyaw": -8, "twist": -16, "lean": 2, "nod": 0, "feet": STAND, "grip": [-0.08, 0.20, 0.40], "blade": [-0.22, 0.94, 0.10], "edge": [0, -0.10, 0.99]},
	"bell_top": {"hip": [0, 0.00, -0.07], "hyaw": 0, "twist": -8, "lean": -13, "nod": 6, "feet": {"L": [0.13, -0.26, 38], "R": [-0.10, 0.20, -4, 0.07, -6]}, "grip": [0.0, 0.58, 0.29], "blade": [0.0, 0.50, -0.87], "edge": [0, 0.87, 0.50], "poleR": [-1, -0.1, 0.5], "poleL": [1, -0.1, 0.5]},
	"bell_drop": {"hip": [0, -0.22, 0.12], "hyaw": 6, "twist": -3, "lean": 16, "nod": -4, "feet": DEEP, "grip": [0.0, 0.10, 0.54], "blade": [0.0, 0.16, 0.99], "edge": [0, -0.99, 0.16]},
	"bell_down": {"hip": [0, -0.22, 0.13], "hyaw": 8, "twist": -4, "lean": 26, "nod": -12, "feet": DEEP, "grip": [0.0, -0.16, 0.47], "blade": [0.0, -0.22, 0.97], "edge": [0, -0.97, -0.22]},

	# Long Echo: the blade goes into the ground in front of him
	"echo_ready": {"hip": [0, -0.09, -0.07], "hyaw": -20, "twist": -26, "lean": -3, "nod": 3, "feet": STAND, "grip": [-0.19, 0.17, 0.30], "blade": [-0.12, 0.96, -0.24], "edge": [0.05, 0.24, 0.97]},
	"echo_over": {"hip": [0, -0.04, -0.02], "hyaw": -4, "twist": -8, "lean": -5, "nod": 3, "feet": STAND, "grip": [-0.02, 0.56, 0.28], "blade": [0.0, 0.70, -0.71], "edge": [0, 0.71, 0.70], "poleR": [-1, -0.1, 0.5], "poleL": [1, -0.1, 0.5]},
	"echo_fall": {"hip": [0, -0.22, 0.08], "hyaw": 4, "twist": -2, "lean": 14, "nod": 0, "feet": DEEP, "grip": [0.0, 0.24, 0.52], "blade": [0.0, 0.40, 0.92], "edge": [0, -0.92, 0.40], "poleR": [-1, -0.5, 0.2], "poleL": [1, -0.5, 0.2]},
	"echo_ground": {"hip": [0, -0.20, 0.12], "hyaw": 6, "twist": -2, "lean": 42, "nod": -8, "feet": DEEP, "ground": 1, "grip": [0.0, 0.66, 0.68], "blade": [0.0, -0.70, 0.71], "edge": [0, -0.71, -0.70]},

	# The 108th Bell: a stroke from the right, one from the left, and the last with both feet off the ground
	"night_right": {"hip": [0, -0.10, -0.06], "hyaw": -24, "twist": -32, "lean": -2, "nod": 4, "feet": STAND, "grip": [-0.19, 0.20, 0.31], "blade": [-0.30, 0.90, -0.32], "edge": [0.22, 0.38, 0.90]},
	"night_stop": {"hip": [0, -0.24, 0.09], "hyaw": 4, "twist": -2, "lean": 13, "nod": -4, "feet": WIDE, "grip": [0.0, -0.08, 0.50], "blade": [0.0, 0.04, 1], "edge": [0, -1, 0.04]},
	"night_left": {"hip": [0, -0.10, -0.03], "hyaw": 26, "twist": 30, "lean": 0, "nod": 3, "feet": STAND, "grip": [0.13, 0.19, 0.34], "blade": [0.40, 0.86, -0.30], "edge": [-0.18, 0.40, 0.90], "poleR": [-1, -0.6, 0.2], "poleL": [1, -0.5, 0.0]},
	"night_crouch": {"hip": [0, -0.27, 0.02], "hyaw": 0, "twist": -10, "lean": 18, "nod": -8, "feet": STAND, "grip": [-0.10, -0.02, 0.42], "blade": [-0.35, 0.86, 0.36], "edge": [0.10, -0.36, 0.92]},
	"night_leap": {"hip": [0, 0.20, 0.02], "hyaw": 2, "twist": -4, "lean": -8, "nod": 10, "feet": {"L": [0.13, -0.24, 30, 0.22, 46], "R": [-0.12, 0.12, -6, 0.30, 16]}, "grip": [0.0, 0.57, 0.27], "blade": [0.0, 0.62, -0.78], "edge": [0, 0.78, 0.62], "poleR": [-1, -0.1, 0.5], "poleL": [1, -0.1, 0.5]},
	"night_fall": {"hip": [0, -0.06, 0.08], "hyaw": 4, "twist": -2, "lean": 12, "nod": 2, "feet": {"L": [0.16, -0.30, 40, 0.06, 20], "R": [-0.12, 0.34, -4, 0.07, -6]}, "grip": [0.0, 0.34, 0.50], "blade": [0.0, 0.58, 0.81], "edge": [0, -0.81, 0.58], "poleR": [-1, -0.5, 0.2], "poleL": [1, -0.5, 0.2]},

	# ======== LIGHT BLOWS OF SINGLE ARMORS ========
	# Night Tide: rushes in low out of a dodge; the third blow sweeps the legs and he slips away behind his blade
	"tide_in": {"hip": [0, -0.22, 0.14], "hyaw": 2, "twist": 0, "lean": 18, "nod": -8, "feet": DEEP, "grip": [0.0, -0.03, 0.52], "blade": [0.02, 0.02, 1], "edge": [0.98, -0.18, 0]},
	"tide_in_end": {"hip": [0, -0.22, 0.13], "hyaw": 36, "twist": 46, "lean": 15, "nod": -5, "feet": DEEP, "grip": [0.07, -0.08, 0.49], "blade": [0.25, -0.11, 0.98], "edge": [0.88, -0.15, -0.4], "poleR": [-1.12, 0.15, 0.36], "poleL": [0.88, -1.04, -0.32]},
	"tide_sweep_end": {"hip": [0, -0.25, 0.08], "hyaw": 36, "twist": 48, "lean": 12, "nod": -4, "feet": WIDE, "grip": [0.07, -0.12, 0.45], "blade": [0.23, -0.16, 0.94], "edge": [0.93, -0.11, -0.42], "poleR": [-1.06, 0.19, 0.67], "poleL": [1.0, -0.92, -0.58]},
	"tide_away": {"hip": [0, -0.20, -0.12], "hyaw": 22, "twist": 6, "lean": 13, "nod": -6, "feet": {"L": [0.16, -0.36, 44, 0.02, 10], "R": [-0.10, 0.20, -4, 0.03, -10]}, "grip": [0.05, -0.10, 0.42], "blade": [0.36, 0.30, 0.88], "edge": [0.10, -0.95, 0.28]},
	# Red Maple: one full turn, and the blade goes up like wind under leaves
	"maple_wind": {"hip": [0, -0.20, 0.0], "hyaw": -26, "twist": -34, "lean": 9, "nod": 0, "feet": STAND, "grip": [-0.15, -0.10, 0.40], "blade": [-0.90, -0.16, 0.10], "edge": [0.10, 0.10, 0.99], "spin": -12},
	"maple_spin": {"hip": [0, -0.12, 0], "hyaw": 0, "twist": -10, "lean": 3, "nod": 0, "feet": {"L": [0.12, 0.04, 20], "R": [-0.12, 0.05, -10, 0.14, 20]}, "grip": [-0.05, -0.06, 0.49], "blade": [-0.40, -0.06, 0.91], "edge": [0.91, 0.10, 0.40], "spin": 170},
	"maple_hit": {"hip": [0, -0.16, 0.07], "hyaw": 4, "twist": 2, "lean": 6, "nod": -1, "feet": WIDE, "grip": [0.0, 0.08, 0.47], "blade": [-0.04, 0.06, 0.95], "edge": [0.88, 0.48, -0.06], "spin": 360, "poleR": [-0.81, -1.19, 0.52], "poleL": [0.92, -1.23, 0.06]},
	"maple_end": {"hip": [0, -0.08, 0.10], "hyaw": 36, "twist": 42, "lean": -2, "nod": 0, "feet": WIDE, "grip": [0.08, 0.11, 0.44], "blade": [0.41, 0.69, 0.65], "edge": [0.75, 0.05, -0.63], "spin": 360, "poleR": [-0.82, 0.41, 0.21], "poleL": [1.41, -0.58, -0.6]},
	# Moon Bear: up on one leg with the sword over his shoulder, and down with all of him
	"maul_up": {"hip": [0, 0.02, -0.02], "hyaw": -26, "twist": -34, "lean": -8, "nod": 6, "feet": {"L": [0.13, -0.24, 38, 0.0, 14], "R": [-0.11, 0.24, -4, 0.20, 10]}, "grip": [-0.14, 0.38, 0.29], "blade": [-0.52, 0.70, -0.50], "edge": [0.22, 0.58, 0.78], "poleR": [-1, -0.2, 0.3], "poleL": [1, -0.3, 0.6]},
	"maul_down": {"hip": [0, -0.22, 0.14], "hyaw": 34, "twist": 44, "lean": 28, "nod": -8, "feet": DEEP, "grip": [0.05, -0.15, 0.47], "blade": [0.32, -0.39, 0.84], "edge": [0.74, -0.49, -0.48], "poleR": [-0.94, 0.18, 0.06], "poleL": [1.0, -0.82, -0.18]},
	# Paper Names: out of the parry with the bare arm alone, as far as it reaches
	"paper_hit": {"hip": [0, -0.16, 0.13], "hyaw": -14, "twist": -10, "lean": 8, "nod": -2, "feet": DEEP, "grip": [-0.13, 0.08, 0.56], "blade": [-0.12, 0.06, 0.99], "edge": [-0.98, 0.10, -0.12], "poleR": [-1, -0.7, 0], "free": 1, "left": PAPER_LEFT},
	"paper_end": {"hip": [0, -0.15, 0.13], "hyaw": -28, "twist": -24, "lean": 5, "nod": 0, "feet": DEEP, "grip": [-0.36, 0.12, 0.40], "blade": [-0.88, 0.20, 0.42], "edge": [-0.42, 0.05, -0.90], "poleR": [-1, -0.8, -0.2], "free": 1, "left": PAPER_LEFT},
}

## Each attack is a list of [when, pose]. "when" is [part of the wind-up, seconds, part of the recovery]:
## [0.6, 0, 0] is 60% into the wind-up, [1, 0.05, 0] is 0.05 s after the blade can hit.
const ATTACK := {
	"slash": [[[0.62, 0, 0], "slash_ready"], [[1, 0.015, 0], "slash_hit"], [[1, 0.085, 0], "slash_end"], [[1, 0.1, 0.45], "slash_end"], [[1, 0.1, 1.0], "idle"]],
	"backslash": [[[0.62, 0, 0], "backslash_ready"], [[1, 0.015, 0], "backslash_hit"], [[1, 0.085, 0], "backslash_end"], [[1, 0.1, 0.45], "backslash_end"], [[1, 0.1, 1.0], "idle"]],
	"overhead": [[[0.34, 0, 0], "over_lift"], [[0.70, 0, 0], "over_ready"], [[1, -0.055, 0], "over_ready"], [[1, -0.018, 0], "over_fall"], [[1, 0.025, 0], "over_hit"], [[1, 0.085, 0], "over_end"], [[1, 0.1, 0.45], "over_end"], [[1, 0.1, 1.0], "idle"]],
	"thrust": [[[0.62, 0, 0], "thrust_ready"], [[1, -0.05, 0], "thrust_ready"], [[1, 0.03, 0], "thrust_hit"], [[1, 0.1, 0.35], "thrust_hit"], [[1, 0.1, 1.0], "idle"]],
	"sweep": [[[0.62, 0, 0], "sweep_ready"], [[1, -0.06, 0], "sweep_ready"], [[1, 0.02, 0], "sweep_hit"], [[1, 0.10, 0], "sweep_end"], [[1, 0.1, 0.45], "sweep_end"], [[1, 0.1, 1.0], "idle"]],

	# Skills
	"first_leaf": [[[0.24, 0, 0], "leaf_set"], [[1, -0.20, 0], "leaf_set"], [[1, -0.05, 0], "leaf_run"], [[1, 0.02, 0], "leaf_hit"], [[1, 0.09, 0], "leaf_end"], [[1, 0.1, 0.50], "leaf_end"], [[1, 0.1, 1.0], "idle"]],
	"scatter_one": [[[0.62, 0, 0], "scatter_a"], [[1, 0.015, 0], "scatter_a_hit"], [[1, 0.075, 0], "scatter_a_end"], [[1, 0.09, 0.40], "scatter_a_end"], [[1, 0.09, 1.0], "idle"]],
	"scatter_two": [[[0.55, 0, 0], "scatter_b"], [[1, 0.015, 0], "scatter_b_hit"], [[1, 0.075, 0], "scatter_b_end"], [[1, 0.09, 0.40], "scatter_b_end"], [[1, 0.09, 1.0], "idle"]],
	"scatter_three": [[[0.36, 0, 0], "scatter_c"], [[0.72, 0, 0], "scatter_turn"], [[1, 0.015, 0], "scatter_c_hit"], [[1, 0.05, 0], "scatter_c_mid"], [[1, 0.10, 0], "scatter_c_end"], [[1, 0.1, 0.42], "scatter_c_end"], [[1, 0.1, 0.70], "scatter_c_back"], [[1, 0.1, 1.0], "idle_turned"]],
	"red_gust": [[[0.52, 0, 0], "gust_low"], [[1, -0.075, 0], "gust_low"], [[1, 0.015, 0], "gust_hit"], [[1, 0.10, 0], "gust_end"], [[1, 0.1, 0.50], "gust_end"], [[1, 0.1, 1.0], "idle"]],
	"last_fall": [[[0.26, 0, 0], "fall_gather"], [[0.36, 0, 0], "fall_gather"], [[0.72, 0, 0], "fall_high"], [[1, -0.075, 0], "fall_high"], [[1, 0.015, 0], "fall_hit"], [[1, 0.10, 0], "fall_end"], [[1, 0.1, 0.62], "fall_end"], [[1, 0.1, 1.0], "idle"]],
	"moon_water": [[[0.17, 0, 0], "water"], [[1, 0, 0], "water"], [[1, 0, 1.0], "idle"]],
	"moon_answer": [[[0.45, 0, 0], "answer_low"], [[1, 0.02, 0], "answer_hit"], [[1, 0.09, 0], "answer_end"], [[1, 0.1, 0.50], "answer_end"], [[1, 0.1, 1.0], "idle"]],
	"moonlit_edge": [[[0.34, 0, 0], "moon_raise"], [[0.44, 0, 0], "moon_raise"], [[0.78, 0, 0], "moon_lay"], [[1, 0, 0], "moon_lay"], [[1, 0, 1.0], "idle"]],
	"crescent": [[[0.60, 0, 0], "crescent_low"], [[1, -0.055, 0], "crescent_low"], [[1, 0.015, 0], "crescent_hit"], [[1, 0.09, 0], "crescent_high"], [[1, 0.1, 0.45], "crescent_high"], [[1, 0.1, 1.0], "idle"]],
	"crescent_back": [[[0.45, 0, 0], "crescent_over"], [[1, -0.05, 0], "crescent_over"], [[1, 0.015, 0], "slash_hit"], [[1, 0.09, 0], "crescent_back_end"], [[1, 0.1, 0.48], "crescent_back_end"], [[1, 0.1, 1.0], "idle"]],
	"full_moon": [[[0.12, 0, 0], "moon_down"], [[0.24, 0, 0], "moon_left"], [[0.37, 0, 0], "moon_up"], [[0.50, 0, 0], "moon_right"], [[0.62, 0, 0], "moon_down"], [[0.72, 0, 0], "moon_up"], [[0.84, 0, 0], "over_ready"], [[1, -0.06, 0], "over_ready"], [[1, -0.018, 0], "over_fall"], [[1, 0.025, 0], "over_hit"], [[1, 0.09, 0], "moon_end"], [[1, 0.1, 0.58], "moon_end"], [[1, 0.1, 1.0], "idle"]],
	"first_toll": [[[0.56, 0, 0], "toll_ready"], [[1, 0.02, 0], "toll_hit"], [[1, 0.09, 0.30], "toll_hit"], [[1, 0.09, 1.0], "idle"]],
	"falling_bell": [[[0.32, 0, 0], "bell_lift"], [[0.66, 0, 0], "bell_top"], [[1, -0.06, 0], "bell_top"], [[1, -0.018, 0], "over_fall"], [[1, 0.025, 0], "bell_drop"], [[1, 0.095, 0], "bell_down"], [[1, 0.1, 0.52], "bell_down"], [[1, 0.1, 1.0], "idle"]],
	"long_echo": [[[0.36, 0, 0], "echo_ready"], [[0.48, 0, 0], "echo_ready"], [[0.80, 0, 0], "echo_over"], [[1, -0.065, 0], "echo_over"], [[1, -0.015, 0], "echo_fall"], [[1, 0.045, 0], "echo_ground"], [[1, 0.1, 0.55], "echo_ground"], [[1, 0.1, 1.0], "idle"]],
	"night_bell_one": [[[0.50, 0, 0], "night_right"], [[1, -0.075, 0], "night_right"], [[1, 0.0, 0], "over_hit"], [[1, 0.045, 0], "night_stop"], [[1, 0.1, 0.50], "night_stop"], [[1, 0.1, 1.0], "idle"]],
	"night_bell_two": [[[0.20, 0, 0], "night_stop"], [[0.66, 0, 0], "night_left"], [[1, -0.075, 0], "night_left"], [[1, 0.0, 0], "over_hit"], [[1, 0.045, 0], "night_stop"], [[1, 0.1, 0.50], "night_stop"], [[1, 0.1, 1.0], "idle"]],
	"night_bell_three": [[[0.28, 0, 0], "night_crouch"], [[0.36, 0, 0], "night_crouch"], [[0.70, 0, 0], "night_leap"], [[1, -0.09, 0], "night_leap"], [[1, -0.02, 0], "night_fall"], [[1, 0.045, 0], "echo_ground"], [[1, 0.1, 0.58], "echo_ground"], [[1, 0.1, 1.0], "idle"]],

	# Light blows of single armors
	"tide_dash": [[[0.40, 0, 0], "scatter_a"], [[1, 0.015, 0], "tide_in"], [[1, 0.085, 0], "tide_in_end"], [[1, 0.1, 0.42], "tide_in_end"], [[1, 0.1, 1.0], "idle"]],
	"tide": [[[0.60, 0, 0], "sweep_ready"], [[1, 0.015, 0], "sweep_hit"], [[1, 0.09, 0], "tide_sweep_end"], [[1, 0.1, 0.38], "tide_away"], [[1, 0.1, 0.60], "tide_away"], [[1, 0.1, 1.0], "idle"]],
	"bell_one": [[[0.55, 0, 0], "slash_ready"], [[1, -0.055, 0], "slash_ready"], [[1, 0.015, 0], "slash_hit"], [[1, 0.095, 0], "crescent_back_end"], [[1, 0.1, 0.45], "crescent_back_end"], [[1, 0.1, 1.0], "idle"]],
	"bell_two": [[[0.30, 0, 0], "bell_lift"], [[0.66, 0, 0], "over_ready"], [[1, -0.055, 0], "over_ready"], [[1, -0.018, 0], "over_fall"], [[1, 0.025, 0], "bell_drop"], [[1, 0.095, 0], "bell_down"], [[1, 0.1, 0.48], "bell_down"], [[1, 0.1, 1.0], "idle"]],
	"maple_turn": [[[0.34, 0, 0], "maple_wind"], [[0.70, 0, 0], "maple_spin"], [[1, 0.015, 0], "maple_hit"], [[1, 0.10, 0], "maple_end"], [[1, 0.1, 0.52], "maple_end"], [[1, 0.1, 1.0], "idle_turned"]],
	"maul": [[[0.62, 0, 0], "maul_up"], [[1, -0.065, 0], "maul_up"], [[1, 0.0, 0], "fall_hit"], [[1, 0.085, 0], "maul_down"], [[1, 0.1, 0.48], "maul_down"], [[1, 0.1, 1.0], "idle"]],
	"paper_cut": [[[1, 0.012, 0], "paper_hit"], [[1, 0.08, 0], "paper_end"], [[1, 0.09, 0.40], "paper_end"], [[1, 0.09, 1.0], "idle"]],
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
