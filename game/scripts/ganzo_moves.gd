extends RefCounted
## HOW GANZO MOVES. Read ronin_moves.gd first: poses are written the same way. His weapon is an iron club,
## so "blade" is where the club points and "edge" is where his knuckles point.
## spin: degrees his whole body has turned (Iron Storm).

const STAND := {"L": [0.17, 0.26, 10.0], "R": [-0.18, -0.24, -42.0]}
const WIDE := {"L": [0.18, 0.38, 8.0], "R": [-0.20, -0.34, -48.0]}
const SQUARE := {"L": [0.24, 0.04, 22.0], "R": [-0.24, -0.02, -22.0]}

const POSE := {
	# Club over his right shoulder, ready to fall
	"idle": {"hip": [0, -0.10, 0], "hyaw": -8, "twist": -6, "lean": 7, "nod": 5, "feet": STAND, "grip": [-0.16, -0.08, 0.34], "blade": [-0.52, 0.80, -0.24], "edge": [0.10, 0.30, 1.0]},
	# Before the duel: club planted, both hands resting on it
	"relaxed": {"hip": [0, -0.02, 0], "hyaw": 0, "twist": 0, "lean": 3, "nod": 7, "feet": SQUARE, "ground": 1, "grip": [0.0, 1.060, 0.36], "blade": [0, -1, 0.015], "edge": [0, 0.015, 1], "flip": 1, "poleR": [-1, -0.3, -0.2], "poleL": [1, -0.3, -0.2]},
	"plant": {"hip": [0, -0.06, 0], "hyaw": -4, "twist": -4, "lean": 8, "nod": 8, "feet": SQUARE, "ground": 1, "grip": [-0.04, 1.075, 0.40], "blade": [-0.02, -1, 0.05], "edge": [0, 0.05, 1], "flip": 1, "poleR": [-1, -0.3, -0.2],
		"free": 1, "left": {"at": [0.30, -0.10, 0.34], "dir": [-0.35, -0.2, 0.9], "thumb": [-0.6, 0.8, 0.1], "pole": [1, -0.6, -0.3]}},
	"heft": {"hip": [0, -0.09, 0], "hyaw": -12, "twist": -10, "lean": 4, "nod": 4, "feet": STAND, "grip": [-0.16, -0.10, 0.42], "blade": [-0.30, 0.25, 0.92], "edge": [0.1, -0.9, 0.3],
		"free": 1, "left": {"at": [0.22, -0.16, 0.36], "dir": [-0.6, -0.1, 0.8], "thumb": [-0.4, 0.9, 0.1], "pole": [1, -0.6, -0.3]}},
	"guard": {"hip": [0, -0.13, -0.04], "hyaw": -14, "twist": -8, "lean": 4, "nod": 7, "feet": STAND, "grip": [-0.16, -0.04, 0.44], "blade": [0.66, 0.74, 0.12], "edge": [0.10, -0.25, 0.96]},
	"parry": {"hip": [0, -0.12, 0.05], "hyaw": -6, "twist": 10, "lean": 8, "nod": 4, "feet": STAND, "grip": [-0.10, 0.06, 0.50], "blade": [0.86, 0.46, 0.22], "edge": [0.0, -0.4, 0.92]},

	# Wide swing from his right to his left
	"swing_ready": {"hip": [0, -0.13, -0.07], "hyaw": -34, "twist": -38, "lean": 4, "nod": 3, "feet": STAND, "grip": [-0.15, 0.02, 0.38], "blade": [-0.84, 0.42, -0.26], "edge": [0.15, 0.20, 0.97]},
	"swing_hit": {"hip": [0, -0.17, 0.08], "hyaw": 2, "twist": 2, "lean": 9, "feet": WIDE, "grip": [0.0, -0.02, 0.50], "blade": [0.0, 0.05, 1], "edge": [1, 0, 0], "poleR": [-1, 0.3, 0], "poleL": [0.9, -1, -0.2]},
	"swing_end": {"hip": [0, -0.16, 0.10], "hyaw": 46, "twist": 58, "lean": 9, "nod": -2, "feet": WIDE, "grip": [0.02, 0.03, 0.49], "blade": [0.16, 0.30, 0.94], "edge": [0.98, 0.05, -0.18], "poleR": [-0.6, 0.9, 0.1], "poleL": [0.7, -1, -0.3]},
	# And back again
	"back_ready": {"hip": [0, -0.14, 0.02], "hyaw": 38, "twist": 46, "lean": 5, "nod": 2, "feet": WIDE, "grip": [0.11, 0.03, 0.43], "blade": [0.76, 0.42, 0.50], "edge": [0.20, -0.86, 0.45]},
	"back_hit": {"hip": [0, -0.17, 0.08], "hyaw": 2, "twist": -2, "lean": 9, "feet": WIDE, "grip": [0.0, 0.0, 0.50], "blade": [0.0, 0.06, 1], "edge": [-1, 0, 0]},
	"back_end": {"hip": [0, -0.13, 0.05], "hyaw": -26, "twist": -36, "lean": 5, "nod": -1, "feet": STAND, "grip": [-0.14, 0.04, 0.42], "blade": [-0.84, 0.42, 0.32], "edge": [-0.40, 0.05, -0.91]},

	# Overhead smash into the ground
	"smash_lift": {"hip": [0, -0.09, -0.03], "hyaw": -12, "twist": -8, "lean": 0, "nod": 1, "feet": STAND, "grip": [-0.04, 0.27, 0.47], "blade": [-0.18, 0.94, 0.26], "edge": [0, -0.26, 0.96]},
	"smash_ready": {"hip": [0, -0.05, -0.08], "hyaw": -8, "twist": -6, "lean": -10, "nod": 2, "feet": STAND, "grip": [0.0, 0.62, 0.24], "blade": [-0.05, 0.72, -0.69], "edge": [0, 0.69, 0.72], "poleR": [-1, -0.1, 0.5], "poleL": [1, -0.1, 0.5]},
	"smash_fall": {"hip": [0, -0.11, 0.05], "hyaw": -2, "twist": 0, "lean": 6, "feet": STAND, "grip": [0.0, 0.47, 0.46], "blade": [0.0, 0.86, 0.50], "edge": [0, -0.50, 0.86], "poleR": [-1, -0.5, 0.2], "poleL": [1, -0.5, 0.2]},
	"smash_hit": {"hip": [0, -0.20, 0.11], "hyaw": 2, "twist": 2, "lean": 18, "nod": -4, "feet": WIDE, "grip": [0.0, 0.10, 0.54], "blade": [0.0, 0.16, 0.98], "edge": [0, -0.98, 0.16]},
	"smash_end": {"hip": [0, -0.29, 0.14], "hyaw": 4, "twist": 2, "lean": 31, "nod": 2, "feet": WIDE, "ground": 1, "grip": [0.02, 0.62, 0.74], "blade": [0.0, -0.54, 0.84], "edge": [0, -0.84, -0.54]},

	# The end of the club, driven forward
	"ram_ready": {"hip": [0, -0.18, -0.12], "hyaw": -32, "twist": -24, "lean": 4, "nod": 3, "feet": STAND, "grip": [-0.13, -0.10, 0.36], "blade": [0.44, 0.10, 0.89], "edge": [0.10, -0.99, 0.06], "poleR": [-1, 0.0, -0.6], "poleL": [0.7, -1, 0]},
	"ram_hit": {"hip": [0, -0.24, 0.20], "hyaw": 4, "twist": 10, "lean": 19, "nod": -4, "feet": {"L": [0.16, 0.50, 6], "R": [-0.18, -0.42, -50]}, "grip": [-0.02, 0.03, 0.56], "blade": [-0.05, 0.05, 1], "edge": [0.15, -0.98, 0.05], "poleR": [-1, -0.3, 0], "poleL": [1, -0.7, 0]},

	# Kick: knee up, then the sole of his foot
	"kick_ready": {"hip": [0.05, -0.06, -0.04], "hyaw": -4, "twist": -16, "lean": 0, "nod": 8, "feet": {"L": [0.12, 0.06, 14], "R": [-0.10, 0.26, -4, 0.50, 8]}, "grip": [-0.17, -0.02, 0.32], "blade": [-0.56, 0.80, -0.18], "edge": [0.10, 0.25, 0.96]},
	"kick_hit": {"hip": [0.04, -0.07, 0.10], "hyaw": 14, "twist": -22, "lean": -20, "nod": 6, "feet": {"L": [0.12, 0.02, 20], "R": [-0.03, 0.84, 0, 0.66, -62]}, "grip": [-0.19, -0.06, 0.32], "blade": [-0.62, 0.76, -0.18], "edge": [0.10, 0.25, 0.96]},

	# EARTHBREAKER: he crouches, leaps with the club high, and comes down with all of it
	"quake_crouch": {"hip": [0, -0.36, -0.06], "hyaw": -24, "twist": -26, "lean": 26, "nod": -14, "feet": STAND, "grip": [-0.17, -0.06, 0.36], "blade": [-0.74, 0.26, -0.62], "edge": [0.20, 0.10, 0.97]},
	"quake_rise": {"hip": [0, 0.28, 0.02], "hyaw": -10, "twist": -8, "lean": 0, "nod": 8, "feet": {"L": [0.15, 0.10, 10, 0.24, 24], "R": [-0.15, -0.22, -20, 0.16, 48]}, "grip": [-0.02, 0.44, 0.42], "blade": [-0.12, 0.92, -0.36], "edge": [0, 0.36, 0.92], "poleR": [-1, -0.1, 0.5], "poleL": [1, -0.1, 0.5]},
	"quake_top": {"hip": [0, 0.60, 0.04], "hyaw": -4, "twist": -2, "lean": -14, "nod": 18, "feet": {"L": [0.16, 0.04, 8, 0.66, 30], "R": [-0.16, -0.34, -14, 0.52, 62]}, "grip": [0.0, 0.62, 0.22], "blade": [-0.04, 0.66, -0.75], "edge": [0, 0.75, 0.66], "poleR": [-1, -0.1, 0.5], "poleL": [1, -0.1, 0.5]},
	"quake_fall": {"hip": [0, 0.24, 0.08], "hyaw": 0, "twist": 0, "lean": 16, "nod": 4, "feet": {"L": [0.20, 0.22, 10, 0.26, 6], "R": [-0.20, -0.20, -30, 0.24, 26]}, "grip": [0.0, 0.42, 0.50], "blade": [0.0, 0.74, 0.67], "edge": [0, -0.67, 0.74], "poleR": [-1, -0.5, 0.2], "poleL": [1, -0.5, 0.2]},
	"quake_slam": {"hip": [0, -0.42, 0.10], "hyaw": 0, "twist": 0, "lean": 42, "nod": 6, "feet": {"L": [0.25, 0.26, 18], "R": [-0.25, -0.20, -40]}, "ground": 1, "grip": [0.0, 0.40, 0.80], "blade": [0.0, -0.31, 0.95], "edge": [0, -0.95, -0.31]},
	"quake_pull": {"hip": [0, -0.26, 0.02], "hyaw": -6, "twist": -4, "lean": 24, "nod": 6, "feet": WIDE, "grip": [-0.04, -0.14, 0.48], "blade": [-0.08, 0.10, 0.99], "edge": [0, -0.99, 0.10]},

	# IRON STORM: three full turns with the club at arm's length
	"storm_wind": {"hip": [0, -0.22, -0.06], "hyaw": -36, "twist": -40, "lean": 8, "nod": 2, "feet": STAND, "grip": [-0.14, -0.02, 0.40], "blade": [-0.93, 0.10, -0.10], "edge": [0.10, 0.10, 0.98], "spin": -20},
	"storm_turn": {"hip": [0, -0.14, 0], "hyaw": 0, "twist": -6, "lean": 0, "nod": 0, "feet": {"L": [0.13, 0.04, 20], "R": [-0.14, 0.06, -10, 0.16, 20]}, "grip": [-0.02, 0.04, 0.50], "blade": [-0.14, 0.06, 0.99], "edge": [0.99, 0.05, 0.14], "spin": 170},
	"storm_hit": {"hip": [0, -0.20, 0.05], "hyaw": 0, "twist": 4, "lean": 2, "nod": 2, "feet": {"L": [0.20, 0.26, 14], "R": [-0.20, -0.18, -34]}, "grip": [0.0, 0.02, 0.51], "blade": [0.06, 0.02, 1], "edge": [1, 0, -0.06], "spin": 360, "poleR": [-1, 0.3, 0], "poleL": [0.9, -1, -0.2]},
	"storm_end": {"hip": [0.02, -0.24, 0.08], "hyaw": 46, "twist": 58, "lean": 16, "nod": 0, "feet": WIDE, "grip": [0.02, -0.04, 0.49], "blade": [0.16, -0.16, 0.97], "edge": [0.98, -0.05, -0.18], "spin": 360, "poleR": [-0.6, 0.9, 0.1], "poleL": [0.7, -1, -0.3]},
	"storm_done": {"hip": [0, -0.10, 0], "hyaw": -8, "twist": -6, "lean": 7, "nod": 5, "feet": STAND, "grip": [-0.16, -0.08, 0.34], "blade": [-0.52, 0.80, -0.24], "edge": [0.10, 0.30, 1.0], "spin": 360},

	"dodge": {"hip": [0, -0.26, 0.0], "hyaw": -16, "twist": -10, "lean": 18, "nod": -6, "feet": {"L": [0.20, 0.30, 12], "R": [-0.20, -0.30, -40]}, "grip": [-0.15, -0.08, 0.38], "blade": [-0.50, 0.82, -0.05], "edge": [0.10, 0.10, 1.0]},
	"hit": {"hip": [0.03, -0.14, -0.20], "hyaw": -26, "twist": -24, "lean": -20, "roll": -9, "look": -26, "nod": -10, "feet": {"L": [0.17, 0.20, 10], "R": [-0.20, -0.36, -44]}, "grip": [-0.16, -0.10, 0.36], "blade": [-0.60, 0.78, 0.02], "edge": [0.10, 0.05, 1.0]},
	"parried": {"hip": [0, -0.09, -0.18], "hyaw": -26, "twist": -26, "lean": -18, "look": -6, "nod": -2, "feet": {"L": [0.18, 0.18, 12, 0.05, -12], "R": [-0.20, -0.42, -44]}, "grip": [-0.33, 0.30, 0.26], "blade": [-0.66, 0.66, -0.36], "edge": [0.10, 0.52, 0.85], "poleR": [-1, -0.6, 0],
		"free": 1, "left": {"at": [0.44, 0.06, 0.24], "dir": [0.62, 0.35, 0.70], "thumb": [-0.3, 1, 0], "pole": [0.6, -1, -0.3]}},
	"parried_late": {"hip": [-0.03, -0.20, -0.20], "hyaw": -30, "twist": -30, "lean": -2, "roll": 4, "look": -4, "nod": 12, "feet": {"L": [0.18, 0.12, 12], "R": [-0.22, -0.46, -48]}, "grip": [-0.40, -0.10, 0.28], "blade": [-0.74, 0.10, 0.66], "edge": [0.55, -0.45, 0.70], "poleR": [-1, -0.8, -0.2],
		"free": 1, "left": {"at": [0.42, -0.14, 0.26], "dir": [0.45, -0.25, 0.85], "thumb": [-0.3, 1, 0], "pole": [0.6, -1, -0.4]}},

	# Staggered: down on one knee, hanging on to the club
	"stagger_plant": {"hip": [0, -0.20, -0.02], "hyaw": -4, "twist": -4, "lean": 14, "nod": 14, "feet": {"L": [0.20, 0.20, 12], "R": [-0.20, -0.26, -24]}, "ground": 1, "grip": [-0.04, 1.075, 0.50], "blade": [-0.01, -1, 0.05], "edge": [0, 0.05, 1], "flip": 1, "poleR": [-1, -0.3, -0.2], "poleL": [1, -0.3, -0.2],
		"free": 1, "left": {"at": [0.30, -0.06, 0.36], "dir": [-0.35, -0.2, 0.9], "thumb": [-0.6, 0.8, 0.1], "pole": [1, -0.6, -0.3]}},
	"staggered": {"hip": [0, -0.46, -0.05], "hyaw": -6, "twist": -4, "lean": 20, "roll": 4, "nod": 36, "feet": {"L": [0.21, 0.20, 12], "R": [-0.17, -0.46, -8, 0.045, 72]}, "ground": 1, "grip": [-0.03, 1.060, 0.50], "blade": [0.0, -1, 0.03], "edge": [0, 0.03, 1], "flip": 1, "poleR": [-1, -0.5, -0.2], "poleL": [1, -0.5, -0.2]},
	"kneel": {"hip": [0, -0.44, -0.04], "hyaw": -4, "twist": -4, "lean": 2, "nod": 12, "feet": {"L": [0.18, -0.24, 16, 0.075, 62], "R": [-0.18, -0.26, -12, 0.075, 62]}, "grip": [-0.36, -0.30, 0.24], "blade": [-0.34, -0.20, 0.92], "edge": [0.4, -0.85, -0.05],
		"free": 1, "left": {"at": [0.40, -0.40, 0.14], "dir": [0.15, -1, 0.2], "thumb": [0, 0.2, 1], "pole": [0.8, 0, -1]}},
	"fallen": {"hip": [0, -0.590, -0.08], "hyaw": -4, "twist": -4, "lean": 36, "roll": 5, "nod": 48, "look": 5, "feet": {"L": [0.18, -0.20, 14, 0.0, 168], "R": [-0.18, -0.20, -14, 0.0, 168]}, "ground": 1, "grip": [-0.78, 0.060, 0.26], "blade": [0.30, 0.0, 0.95], "edge": [0.95, 0, -0.30], "right_free": 1,
		"right": {"fist": [-0.44, 0.085, 0.22], "dir": [-0.15, -0.90, 0.35], "thumb": [0.3, 0.35, 0.9], "floor": 1},
		"free": 1, "left": {"fist": [0.44, 0.085, 0.20], "dir": [0.15, -0.90, 0.35], "thumb": [-0.3, 0.35, 0.9], "floor": 1, "pole": [0.8, -0.2, -1]}},
}

const ATTACK := {
	"g_swing": [[[0.58, 0, 0], "swing_ready"], [[1, -0.10, 0], "swing_ready"], [[1, 0.02, 0], "swing_hit"], [[1, 0.13, 0], "swing_end"], [[1, 0.14, 0.45], "swing_end"], [[1, 0.14, 1.0], "idle"]],
	"g_back": [[[0.50, 0, 0], "back_ready"], [[1, -0.10, 0], "back_ready"], [[1, 0.02, 0], "back_hit"], [[1, 0.13, 0], "back_end"], [[1, 0.14, 0.40], "back_end"], [[1, 0.14, 1.0], "idle"]],
	"g_smash": [[[0.32, 0, 0], "smash_lift"], [[0.66, 0, 0], "smash_ready"], [[1, -0.10, 0], "smash_ready"], [[1, -0.035, 0], "smash_fall"], [[1, 0.015, 0], "smash_hit"], [[1, 0.055, 0], "smash_end"], [[1, 0.1, 0.55], "smash_end"], [[1, 0.1, 1.0], "idle"]],
	"g_ram": [[[0.60, 0, 0], "ram_ready"], [[1, -0.07, 0], "ram_ready"], [[1, 0.03, 0], "ram_hit"], [[1, 0.1, 0.35], "ram_hit"], [[1, 0.1, 1.0], "idle"]],
	"g_kick": [[[0.60, 0, 0], "kick_ready"], [[1, -0.05, 0], "kick_ready"], [[1, 0.03, 0], "kick_hit"], [[1, 0.1, 0.20], "kick_hit"], [[1, 0.1, 0.45], "kick_ready"], [[1, 0.1, 1.0], "idle"]],
	"g_quake": [[[0.26, 0, 0], "quake_crouch"], [[0.40, 0, 0], "quake_crouch"], [[0.56, 0, 0], "quake_rise"], [[0.76, 0, 0], "quake_top"], [[0.86, 0, 0], "quake_top"], [[1, -0.045, 0], "quake_fall"], [[1, 0.02, 0], "quake_slam"], [[1, 0.1, 0.55], "quake_slam"], [[1, 0.1, 0.78], "quake_pull"], [[1, 0.1, 1.0], "idle"]],
	"g_storm_start": [[[0.50, 0, 0], "storm_wind"], [[0.62, 0, 0], "storm_wind"], [[0.83, 0, 0], "storm_turn"], [[1, 0.02, 0], "storm_hit"]],
	"g_storm": [[[0.46, 0, 0], "storm_turn"], [[1, 0.02, 0], "storm_hit"]],
	"g_storm_last": [[[0.48, 0, 0], "storm_turn"], [[1, 0.01, 0], "storm_hit"], [[1, 0.12, 0], "storm_end"], [[1, 0.14, 0.60], "storm_end"], [[1, 0.14, 1.0], "storm_done"]],
}
const REACTION := {
	"DODGE": [[0.13, "dodge"], [-0.12, "dodge"], [-0.0, "idle"]],
	"HIT": [[0.09, "hit"], [-0.18, "hit"], [-0.0, "idle"]],
	"PARRIED": [[0.13, "parried"], [-0.36, "parried_late"], [-0.0, "idle"]],
	"DRAW": [[0.18, "plant"], [0.48, "heft"], [0.90, "idle"]],
	"SHEATHE": [[0.40, "heft"], [0.80, "plant"], [1.20, "relaxed"]],
	"KO": [[0.12, "hit"], [0.55, "kneel"], [0.80, "kneel"], [1.30, "fallen"]],
	"STAGGERED": [[0.22, "stagger_plant"], [0.55, "staggered"], [-0.60, "staggered"], [-0.28, "stagger_plant"], [-0.0, "idle"]],
	"PARRY": [[0.05, "parry"], [0.17, "parry"], [0.32, "idle"]],
}
