extends RefCounted
## EVERY NUMBER IN THE DUEL LIVES HERE.
## Change a value, save, press F5 to play. Times are seconds, distances are metres.

# --- Fighters ---
const PLAYER_HP := 100.0
const RIVAL_HP := 480.0            # was 320 before the skills
const WALK_SPEED := 4.2
const GUARD_WALK_SPEED := 1.6
const RIVAL_WALK_SPEED := 2.7
const ARENA_RADIUS := 11.0

# --- Gauge: 100 = one segment ---
const SEGMENT := 100.0
const SEGMENTS := 3
const GAUGE_PASSIVE := 1.5        # per second; kept tiny so waiting is not rewarded
const GAUGE_PERFECT_DODGE := 20.0 # dodging through a hit

# --- Parry: press Guard just before a hit lands ---
const PARRY_WINDOW := 0.20        # raise to make parrying easier
const PARRY_SPAM_LOCK := 0.45     # pressing Guard again sooner than this only guards
const PARRY_GAUGE := 60.0
const PARRY_STAGGER := 24.0       # added to the attacker's stagger meter
const PARRY_STUN := 0.95          # how long the attacker is thrown open
const RIPOSTE_TIME := 1.3         # after a parry, your next hit is a riposte
const RIPOSTE_DAMAGE := 1.75      # riposte damage multiplier

# --- Guard and dodge ---
const GUARD_DAMAGE := 0.25        # share of damage that gets through
const GUARD_STAGGER := 0.8        # guarding fills your own stagger meter
const DODGE_TIME := 0.45
const DODGE_INVINCIBLE := 0.30
const DODGE_DISTANCE := 3.2

# --- Stagger ---
const STAGGER_MAX := 100.0
const STAGGER_TIME := 3.0
const STAGGER_DAMAGE := 1.5       # damage multiplier while staggered
const STAGGER_DECAY := 8.0        # per second...
const STAGGER_DECAY_DELAY := 2.5  # ...after this long without pressure

# --- The calm look (Tab): time crawls, it never stops ---
const PAUSE_TIME_SCALE := 0.06    # how fast the duel runs on while he looks
const CALM_BREATH := 6.0          # real seconds he can hold the look. Then it closes by itself
const CALM_LEAST := 1.0           # it opens only with this much breath left
const CALM_RETURNS := 0.6         # breath won back per second of fighting
const CALM_LOCK := 0.25           # Guard pressed this soon after the look closes only guards: the look is no parry aid

# --- Skills: which skills there are is in skills.gd. Beats: 1 = Open, 2 = Break, 3 = Close ---
const CAST_BUFFER := 0.35         # a skill key is remembered this long
const OPEN_TIME := 1.5            # a third light blow, a parry or a clean dodge counts as Open for this long
const LINK_TIME := 2.2            # after a skill that landed: time to start the next beat
const LINK_SWIFT := 0.75          # the first wind-up of a linked skill is this much of the usual one
const THIRD_BEAT_CHEAPER := 1     # Open, Break, Close in a row: the Close costs this many segments less
const NEXT_SKILL_HIT := {1: 0.10, 2: 0.20, 3: 0.40}     # share of its recovery after which a skill that landed gives way to another skill
const NEXT_SKILL_MISS := 0.75                           # the same, if it did not land
const DEFEND_AFTER := {1: 0.35, 2: 0.50, 3: 0.70}       # share of its recovery after which he can guard, dodge or strike again
const INTERRUPT_REFUND := 0.5     # knocked out of the wind-up: this share of the price comes back

# --- How Ganzo answers skills ---
const RIVAL_SKILL_AVOID := 0.15   # chance to guard or step out of a skill he has not seen lately
const RIVAL_SKILL_LEARN := 0.40   # added each time he saw this same skill in the last...
const RIVAL_SKILL_FORGET := 14.0  # ...seconds
const RIVAL_SKILL_AVOID_MOST := 0.80
const RIVAL_BRACED := 0.25        # a skill he has seen in that time does this much less for each time, damage and stagger...
const RIVAL_BRACED_LEAST := 0.4   # ...but never less than this share
const RIVAL_LINK_SURPRISE := 0.5  # a linked skill comes out of the flow: his chance is this much of the usual one, and so is his bracing
const POTIONS := 2
const POTION_HEAL := 30.0
const POTION_TIME := 0.8

# --- Ganzo, the first opponent ---
const RIVAL_NAME := "GANZO"
const RIVAL_TITLE := "GANZO, THE WALL BREAKER"
const RIVAL_GAUGE_START := 60.0              # his skills cost one segment each
const RIVAL_GAUGE_PASSIVE := 7.0             # per second
const RIVAL_REACH := 2.8                     # he likes to stay about this far away
const RIVAL_SKILLS := ["g_quake", "g_storm1"]
const DEFLECT_SHARE := 0.5                   # parrying a blow that does not stop him: this share of the usual gauge and stagger
const RIVAL_WAIT := Vector2(0.6, 1.3)        # shortest and longest pause between attacks
const RIVAL_WAIT_ANGRY := Vector2(0.3, 0.9)  # used below half health
const RIVAL_GUARD_CHANCE := 0.30             # against each of your attacks
const RIVAL_GUARD_LEARN := 0.20              # added for each recent attack, so mashing stops working
const RIVAL_PATIENCE := 3                    # hits it takes in a row before it breaks away or hits back
const RIVAL_PARRY_CHANCE := 0.10             # the rival can parry light attacks too
const RIVAL_DODGE_HEAVY_CHANCE := 0.25

# --- Moves ---
# windup: time before it can hit      active: time it can hit    recover: time after
# reach / arc: distance and angle     lunge: distance stepped forward
# armor: light hits do not interrupt it      red: cannot be guarded or parried, only dodged
# stop: he keeps this far away, so his weapon meets you instead of passing through you
# lunge_time: seconds the step takes         chain: the move that follows by itself
# unbroken: parrying it deflects the blow but does not stop him
# wave: a ring that runs along the ground from where he lands. Dodge as it reaches you
# light: a light blow. Any skill may break into it at any moment          opens: if it lands, it counts as an Open
# back: metres he slips back during the first 0.22 s of the recovery
# guard_break: a guard does not stop it, it breaks: full damage, and the guard is thrown open for its "stun"
# quiet: nothing to defend against, so the rival does not react
# stance: {"from", "until"} seconds. A blow, even a red one or a wave, that would land in that time does nothing: he answers with "answer"
#         "back": gauge returned if nothing came      edge: a blade that sends light with every light blow, see moonlit_edge
# flying: something that leaves his blade "after" seconds after the wind-up. All its keys: docs/Combat_design.md, "Things that fly"
const MOVES := {
	# Player light combo
	"light1": {"name": "Light 1", "windup": 0.16, "active": 0.08, "recover": 0.24, "damage": 4.0, "stagger": 4.0, "gauge": 8.0, "reach": 2.3, "arc": 70.0, "lunge": 0.7, "stun": 0.35, "pose": "slash", "next": "light2", "light": true},
	"light2": {"name": "Light 2", "windup": 0.16, "active": 0.08, "recover": 0.26, "damage": 4.0, "stagger": 4.0, "gauge": 8.0, "reach": 2.3, "arc": 70.0, "lunge": 0.7, "stun": 0.35, "pose": "backslash", "next": "light3", "light": true},
	"light3": {"name": "Light 3", "windup": 0.24, "active": 0.10, "recover": 0.46, "damage": 7.0, "stagger": 7.0, "gauge": 11.0, "reach": 2.4, "arc": 60.0, "lunge": 0.9, "stun": 0.45, "pose": "overhead", "light": true, "opens": true},

	# The gourd: an item, it takes time and no gauge
	"potion": {"name": "Gourd", "item": true, "damage": 0.0, "hint": "Restores 30 health. Two per duel."},

	# Light blows that belong to one armor (armory.gd says which, in "style")
	"tide_dash": {"name": "Undertow", "windup": 0.13, "active": 0.09, "recover": 0.24, "damage": 4.0, "stagger": 5.0, "gauge": 10.0, "reach": 2.3, "arc": 70.0, "lunge": 2.8, "stun": 0.35, "pose": "tide_dash", "light": true},
	"tide_third": {"name": "Ebb", "windup": 0.20, "active": 0.10, "recover": 0.40, "damage": 5.5, "stagger": 5.0, "gauge": 12.0, "reach": 2.5, "arc": 90.0, "lunge": 0.7, "back": 2.2, "stun": 0.45, "pose": "tide", "light": true, "opens": true},
	"bell_one": {"name": "Bronze 1", "windup": 0.32, "active": 0.10, "recover": 0.32, "damage": 7.0, "stagger": 8.0, "gauge": 10.0, "reach": 2.4, "arc": 80.0, "lunge": 0.7, "stun": 0.45, "pose": "bell_one", "armor": true, "light": true},
	"bell_two": {"name": "Bronze 2", "windup": 0.46, "active": 0.10, "recover": 0.50, "damage": 10.0, "stagger": 12.0, "gauge": 13.0, "reach": 2.5, "arc": 70.0, "lunge": 0.9, "stun": 0.55, "pose": "bell_two", "armor": true, "light": true, "opens": true},
	"heron_stab": {"name": "Beak", "windup": 0.15, "active": 0.10, "recover": 0.34, "damage": 8.0, "stagger": 9.0, "gauge": 10.0, "reach": 2.5, "arc": 60.0, "lunge": 4.5, "lunge_time": 0.15, "stun": 0.55, "pose": "thrust", "light": true, "opens": true},
	"maple_fourth": {"name": "Turning Leaf", "windup": 0.44, "active": 0.10, "recover": 0.48, "damage": 5.0, "stagger": 5.0, "gauge": 10.0, "reach": 2.5, "arc": 120.0, "lunge": 0.8, "stun": 0.45, "pose": "maple_turn", "light": true, "opens": true,
		"flying": {"kind": "leaves", "shape": "front", "speed": 8.0, "range": 4.5, "width": 1.6, "height": [0.7, 1.6], "after": 0.02, "damage": 3.0, "stagger": 2.0, "gauge": 4.0, "stun": 0.12}},
	"bear_third": {"name": "Maul", "windup": 0.36, "active": 0.12, "recover": 0.50, "damage": 9.0, "stagger": 13.0, "gauge": 12.0, "reach": 2.5, "arc": 90.0, "lunge": 1.3, "stun": 0.55, "pose": "maul", "armor": true, "light": true, "opens": true},
	"paper_cut": {"name": "Paper Cut", "windup": 0.09, "active": 0.08, "recover": 0.22, "damage": 6.0, "stagger": 7.0, "gauge": 10.0, "reach": 2.6, "arc": 90.0, "lunge": 1.6, "lunge_time": 0.09, "stun": 0.45, "pose": "paper_cut", "light": true},

	# --- Skills (skills.gd: which move belongs to which skill, what it costs, how it links) ---
	# The Falling Leaf
	"first_leaf": {"name": "First Leaf", "windup": 0.36, "active": 0.12, "recover": 0.36, "damage": 14.0, "stagger": 14.0, "gauge": 0.0, "reach": 2.5, "arc": 60.0, "lunge": 6.0, "lunge_time": 0.26, "stun": 0.6, "pose": "first_leaf", "heavy": true},
	"scatter_one": {"name": "Scattering Wind", "windup": 0.22, "active": 0.08, "recover": 0.40, "damage": 5.0, "stagger": 5.0, "gauge": 7.0, "reach": 2.5, "arc": 100.0, "lunge": 0.9, "stun": 0.40, "pose": "scatter_one", "heavy": true},
	"scatter_two": {"name": "Scattering Wind", "windup": 0.18, "active": 0.08, "recover": 0.40, "damage": 5.0, "stagger": 5.0, "gauge": 7.0, "reach": 2.5, "arc": 100.0, "lunge": 0.7, "stun": 0.40, "pose": "scatter_two", "heavy": true},
	"scatter_three": {"name": "Scattering Wind", "windup": 0.28, "active": 0.10, "recover": 0.46, "damage": 9.0, "stagger": 9.0, "gauge": 10.0, "reach": 2.6, "arc": 140.0, "lunge": 0.8, "stun": 0.50, "pose": "scatter_three", "heavy": true},
	"red_gust": {"name": "Red Gust", "windup": 0.50, "active": 0.10, "recover": 0.48, "damage": 8.0, "stagger": 8.0, "gauge": 0.0, "reach": 2.3, "arc": 120.0, "lunge": 0.3, "stun": 0.4, "pose": "red_gust", "heavy": true,
		"flying": {"kind": "leaf_gust", "shape": "front", "speed": 10.0, "range": 9.5, "width": 2.8, "height": [0.0, 2.0], "after": 0.03, "damage": 9.0, "stagger": 8.0, "gauge": 0.0, "stun": 0.45, "hits": 3, "every": 0.13, "push": 5.0, "heavy": true}},
	"last_fall": {"name": "Last Fall", "windup": 1.05, "active": 0.12, "recover": 0.90, "damage": 12.0, "stagger": 10.0, "gauge": 0.0, "reach": 2.8, "arc": 140.0, "lunge": 0.6, "stun": 0.6, "pose": "last_fall", "armor": true, "heavy": true,
		"flying": {"kind": "leaf_storm", "shape": "storm", "speed": 0.0, "range": 9.0, "width": 4.4, "height": [0.0, 3.0], "after": 0.30, "damage": 6.0, "stagger": 5.0, "gauge": 0.0, "stun": 0.35, "hits": 8, "every": 0.14, "push": 0.0, "heavy": true, "red": true,
			"last": {"damage": 24.0, "stagger": 14.0, "stun": 0.7, "push": 6.0}}},
	# The Still Moon
	"moon_water": {"name": "Moon in Water", "windup": 0.95, "active": 0.0, "recover": 0.30, "damage": 0.0, "stagger": 0.0, "gauge": 0.0, "reach": 0.0, "arc": 0.0, "lunge": 0.0, "stun": 0.0, "pose": "moon_water", "quiet": true, "stance": {"from": 0.10, "until": 0.95, "answer": "moon_answer", "back": 60.0}},
	"moon_answer": {"name": "Moon in Water", "windup": 0.12, "active": 0.12, "recover": 0.42, "damage": 18.0, "stagger": 26.0, "gauge": 0.0, "reach": 3.4, "arc": 180.0, "lunge": 2.4, "lunge_time": 0.12, "stun": 0.8, "pose": "moon_answer", "armor": true, "heavy": true, "guard_break": true},
	"moonlit_edge": {"name": "Moonlit Edge", "windup": 0.60, "active": 0.0, "recover": 0.26, "damage": 0.0, "stagger": 0.0, "gauge": 0.0, "reach": 0.0, "arc": 0.0, "lunge": 0.0, "stun": 0.0, "pose": "moonlit_edge", "quiet": true,
		"edge": {"seconds": 10.0, "flying": {"kind": "sliver", "shape": "front", "speed": 13.0, "range": 7.0, "width": 1.0, "height": [0.9, 1.5], "after": 0.02, "damage": 3.5, "stagger": 3.0, "gauge": 2.0, "stun": 0.30}}},
	"crescent": {"name": "Crescent", "windup": 0.36, "active": 0.08, "recover": 0.38, "damage": 5.0, "stagger": 6.0, "gauge": 0.0, "reach": 2.3, "arc": 80.0, "lunge": 0.2, "stun": 0.4, "pose": "crescent", "heavy": true,
		"flying": {"kind": "crescent", "shape": "front", "speed": 15.0, "range": 11.0, "width": 1.8, "height": [0.6, 2.0], "after": 0.02, "damage": 9.0, "stagger": 12.0, "gauge": 0.0, "stun": 0.55, "push": 3.0, "heavy": true}},
	"crescent_back": {"name": "Crescent", "windup": 0.26, "active": 0.08, "recover": 0.42, "damage": 4.0, "stagger": 4.0, "gauge": 0.0, "reach": 2.3, "arc": 80.0, "lunge": 0.2, "stun": 0.4, "pose": "crescent_back", "heavy": true,
		"flying": {"kind": "crescent", "shape": "front", "speed": 15.0, "range": 11.0, "width": 1.8, "height": [0.6, 2.0], "after": 0.02, "damage": 6.0, "stagger": 8.0, "gauge": 0.0, "stun": 0.55, "push": 3.0, "heavy": true, "turned": true}},
	"full_moon": {"name": "Full Moon", "windup": 1.20, "active": 0.12, "recover": 0.85, "damage": 24.0, "stagger": 8.0, "gauge": 0.0, "reach": 2.6, "arc": 60.0, "lunge": 0.4, "stun": 0.6, "pose": "full_moon", "armor": true, "heavy": true,
		"flying": {"kind": "moonlight", "shape": "front", "speed": 26.0, "range": 16.0, "width": 1.5, "height": [0.0, 3.2], "after": 0.03, "damage": 60.0, "stagger": 14.0, "gauge": 0.0, "stun": 0.9, "push": 8.0, "heavy": true, "red": true}},
	# The Temple Bell
	"first_toll": {"name": "First Toll", "windup": 0.20, "active": 0.09, "recover": 0.30, "damage": 6.0, "stagger": 24.0, "gauge": 0.0, "reach": 2.0, "arc": 70.0, "lunge": 1.5, "stun": 1.0, "pose": "first_toll", "heavy": true, "guard_break": true},
	"falling_bell": {"name": "Falling Bell", "windup": 0.52, "active": 0.12, "recover": 0.52, "damage": 18.0, "stagger": 22.0, "gauge": 0.0, "reach": 2.7, "arc": 80.0, "lunge": 0.9, "stun": 0.6, "pose": "falling_bell", "armor": true, "heavy": true},
	"long_echo": {"name": "Long Echo", "windup": 0.60, "active": 0.10, "recover": 0.60, "damage": 8.0, "stagger": 12.0, "gauge": 0.0, "reach": 2.4, "arc": 60.0, "lunge": 0.5, "stun": 0.5, "pose": "long_echo", "armor": true, "heavy": true,
		"flying": {"kind": "ground_echo", "shape": "front", "speed": 9.0, "range": 10.0, "width": 1.4, "height": [0.0, 0.7], "after": 0.04, "damage": 18.0, "stagger": 42.0, "gauge": 0.0, "stun": 0.7, "push": 2.0, "heavy": true, "red": true}},
	"night_bell_one": {"name": "108th Bell", "windup": 0.80, "active": 0.10, "recover": 0.60, "damage": 5.0, "stagger": 6.0, "gauge": 0.0, "reach": 2.4, "arc": 80.0, "lunge": 0.4, "stun": 0.6, "pose": "night_bell_one", "armor": true, "heavy": true,
		"flying": {"kind": "bell_ring", "shape": "ring", "speed": 9.0, "range": 6.5, "width": 0.6, "height": [0.0, 1.4], "after": 0.02, "damage": 13.0, "stagger": 23.0, "gauge": 0.0, "stun": 0.7, "heavy": true, "red": true}},
	"night_bell_two": {"name": "108th Bell", "windup": 0.52, "active": 0.10, "recover": 0.60, "damage": 5.0, "stagger": 6.0, "gauge": 0.0, "reach": 2.4, "arc": 80.0, "lunge": 0.4, "stun": 0.6, "pose": "night_bell_two", "armor": true, "heavy": true,
		"flying": {"kind": "bell_ring", "shape": "ring", "speed": 9.0, "range": 6.5, "width": 0.6, "height": [0.0, 1.4], "after": 0.02, "damage": 13.0, "stagger": 23.0, "gauge": 0.0, "stun": 0.7, "heavy": true, "red": true}},
	"night_bell_three": {"name": "108th Bell", "windup": 0.72, "active": 0.12, "recover": 0.95, "damage": 8.0, "stagger": 10.0, "gauge": 0.0, "reach": 2.6, "arc": 80.0, "lunge": 0.7, "stun": 0.8, "pose": "night_bell_three", "armor": true, "heavy": true,
		"flying": {"kind": "bell_ring", "shape": "ring", "speed": 9.0, "range": 8.0, "width": 0.8, "height": [0.0, 2.2], "after": 0.02, "damage": 20.0, "stagger": 42.0, "gauge": 0.0, "stun": 0.9, "push": 5.0, "heavy": true, "red": true, "great": true}},

	# Ganzo
	"g_swing": {"name": "Club Swing", "windup": 0.66, "active": 0.10, "recover": 0.62, "damage": 11.0, "stagger": 17.0, "gauge": 12.0, "reach": 2.5, "arc": 100.0, "lunge": 1.4, "stop": 2.1, "stun": 0.45, "pose": "g_swing"},
	"g_back": {"name": "Return Swing", "windup": 0.56, "active": 0.10, "recover": 0.72, "damage": 11.0, "stagger": 17.0, "gauge": 12.0, "reach": 2.5, "arc": 100.0, "lunge": 1.4, "stop": 2.1, "stun": 0.45, "pose": "g_back"},
	"g_smash": {"name": "Overhead Smash", "windup": 0.95, "active": 0.10, "recover": 0.95, "damage": 20.0, "stagger": 30.0, "gauge": 16.0, "reach": 2.45, "arc": 45.0, "lunge": 1.6, "stop": 2.05, "stun": 0.6, "pose": "g_smash", "armor": true, "heavy": true},
	"g_ram": {"name": "Ram", "windup": 0.72, "active": 0.12, "recover": 0.74, "damage": 13.0, "stagger": 20.0, "gauge": 12.0, "reach": 2.5, "arc": 35.0, "lunge": 4.6, "stop": 2.15, "stun": 0.5, "pose": "g_ram"},
	"g_kick": {"name": "Stomp Kick", "windup": 0.62, "active": 0.12, "recover": 0.70, "damage": 9.0, "stagger": 24.0, "gauge": 10.0, "reach": 1.75, "arc": 60.0, "lunge": 1.0, "stop": 1.4, "stun": 0.6, "pose": "g_kick", "heavy": true, "red": true},
	# Ganzo's two skills
	"g_quake": {"name": "Earthbreaker", "windup": 1.25, "active": 0.10, "recover": 1.25, "damage": 28.0, "stagger": 36.0, "gauge": 0.0, "reach": 2.45, "arc": 360.0, "lunge": 4.2, "lunge_time": 0.62, "stop": 2.15, "stun": 0.8, "pose": "g_quake", "armor": true, "heavy": true, "red": true,
		"wave": {"name": "Shockwave", "speed": 8.5, "range": 8.0, "damage": 12.0, "stagger": 20.0, "gauge": 0.0, "stun": 0.55, "heavy": true, "red": true}},
	"g_storm1": {"name": "Iron Storm", "windup": 0.98, "active": 0.08, "recover": 0.0, "damage": 9.0, "stagger": 13.0, "gauge": 0.0, "reach": 2.6, "arc": 150.0, "lunge": 1.6, "stop": 2.15, "stun": 0.35, "pose": "g_storm_start", "armor": true, "unbroken": true, "chain": "g_storm2"},
	"g_storm2": {"name": "Iron Storm", "windup": 0.54, "active": 0.08, "recover": 0.0, "damage": 9.0, "stagger": 13.0, "gauge": 0.0, "reach": 2.6, "arc": 150.0, "lunge": 1.6, "stop": 2.15, "stun": 0.35, "pose": "g_storm", "armor": true, "unbroken": true, "chain": "g_storm3"},
	"g_storm3": {"name": "Iron Storm", "windup": 0.62, "active": 0.10, "recover": 1.15, "damage": 16.0, "stagger": 26.0, "gauge": 0.0, "reach": 2.7, "arc": 150.0, "lunge": 1.8, "stop": 2.15, "stun": 0.6, "pose": "g_storm_last", "armor": true, "heavy": true},
}
