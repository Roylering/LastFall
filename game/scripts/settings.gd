extends RefCounted
## EVERY NUMBER IN THE DUEL LIVES HERE.
## Change a value, save, press F5 to play. Times are seconds, distances are metres.

# --- Fighters ---
const PLAYER_HP := 100.0
const RIVAL_HP := 320.0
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

# --- Pause and queue ---
const QUEUE_SIZE := 3
const PAUSE_TIME_SCALE := 0.0     # 0 = full stop. Try 0.05 for slow motion.
const COMMANDS := ["heavy_cut", "dash_strike", "potion"]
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
const RIVAL_WAIT := Vector2(0.7, 1.5)        # shortest and longest pause between attacks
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
const MOVES := {
	# Player light combo
	"light1": {"name": "Light 1", "windup": 0.16, "active": 0.08, "recover": 0.24, "damage": 4.0, "stagger": 4.0, "gauge": 8.0, "reach": 2.3, "arc": 70.0, "lunge": 0.7, "stun": 0.35, "pose": "slash", "next": "light2"},
	"light2": {"name": "Light 2", "windup": 0.16, "active": 0.08, "recover": 0.26, "damage": 4.0, "stagger": 4.0, "gauge": 8.0, "reach": 2.3, "arc": 70.0, "lunge": 0.7, "stun": 0.35, "pose": "backslash", "next": "light3"},
	"light3": {"name": "Light 3", "windup": 0.24, "active": 0.10, "recover": 0.46, "damage": 7.0, "stagger": 7.0, "gauge": 11.0, "reach": 2.4, "arc": 60.0, "lunge": 0.9, "stun": 0.45, "pose": "overhead"},

	# Queued commands (both fighters use these)
	"heavy_cut": {"name": "Heavy Cut", "windup": 0.50, "active": 0.12, "recover": 0.50, "damage": 20.0, "stagger": 28.0, "gauge": 0.0, "reach": 2.7, "arc": 80.0, "lunge": 0.8, "stun": 0.6, "pose": "overhead", "armor": true, "heavy": true, "hint": "Big damage and stagger. Short reach."},
	"dash_strike": {"name": "Dash Strike", "windup": 0.38, "active": 0.12, "recover": 0.34, "damage": 11.0, "stagger": 14.0, "gauge": 0.0, "reach": 2.4, "arc": 50.0, "lunge": 6.0, "stun": 0.6, "pose": "thrust", "heavy": true, "hint": "Closes up to 6 m, then hits."},
	"potion": {"name": "Potion", "item": true, "damage": 0.0, "hint": "Restores 30 health. Two per duel."},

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
