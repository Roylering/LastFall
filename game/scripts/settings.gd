extends RefCounted
## EVERY NUMBER IN THE DUEL LIVES HERE.
## Change a value, save, press F5 to play. Times are seconds, distances are metres.

# --- Fighters ---
const PLAYER_HP := 100.0
const RIVAL_HP := 320.0
const WALK_SPEED := 4.2
const GUARD_WALK_SPEED := 1.6
const RIVAL_WALK_SPEED := 3.0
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

# --- Rival behaviour ---
const RIVAL_WAIT := Vector2(0.7, 1.5)        # shortest and longest pause between attacks
const RIVAL_WAIT_ANGRY := Vector2(0.3, 0.9)  # used below half health
const RIVAL_GUARD_CHANCE := 0.30             # against each of your attacks
const RIVAL_GUARD_LEARN := 0.20              # added for each recent attack, so mashing stops working
const RIVAL_PATIENCE := 3                    # hits it takes in a row before it breaks away or hits back
const RIVAL_PARRY_CHANCE := 0.10             # the rival can parry light attacks too
const RIVAL_DODGE_HEAVY_CHANCE := 0.25
const RIVAL_POTIONS := 1

# --- Moves ---
# windup: time before it can hit      active: time it can hit    recover: time after
# reach / arc: distance and angle     lunge: distance stepped forward
# armor: light hits do not interrupt it      red: cannot be guarded or parried, only dodged
const MOVES := {
	# Player light combo
	"light1": {"name": "Light 1", "windup": 0.16, "active": 0.08, "recover": 0.24, "damage": 4.0, "stagger": 4.0, "gauge": 8.0, "reach": 2.3, "arc": 70.0, "lunge": 0.7, "stun": 0.35, "pose": "slash", "next": "light2"},
	"light2": {"name": "Light 2", "windup": 0.16, "active": 0.08, "recover": 0.26, "damage": 4.0, "stagger": 4.0, "gauge": 8.0, "reach": 2.3, "arc": 70.0, "lunge": 0.7, "stun": 0.35, "pose": "backslash", "next": "light3"},
	"light3": {"name": "Light 3", "windup": 0.24, "active": 0.10, "recover": 0.46, "damage": 7.0, "stagger": 7.0, "gauge": 11.0, "reach": 2.4, "arc": 60.0, "lunge": 0.9, "stun": 0.45, "pose": "overhead"},

	# Queued commands (both fighters use these)
	"heavy_cut": {"name": "Heavy Cut", "windup": 0.50, "active": 0.12, "recover": 0.50, "damage": 20.0, "stagger": 28.0, "gauge": 0.0, "reach": 2.7, "arc": 80.0, "lunge": 0.8, "stun": 0.6, "pose": "overhead", "armor": true, "heavy": true, "hint": "Big damage and stagger. Short reach."},
	"dash_strike": {"name": "Dash Strike", "windup": 0.38, "active": 0.12, "recover": 0.34, "damage": 11.0, "stagger": 14.0, "gauge": 0.0, "reach": 2.4, "arc": 50.0, "lunge": 6.0, "stun": 0.6, "pose": "thrust", "heavy": true, "hint": "Closes up to 6 m, then hits."},
	"potion": {"name": "Potion", "item": true, "damage": 0.0, "hint": "Restores 30 health. Two per duel."},

	# Rival attacks
	"r_slash": {"name": "Slash", "windup": 0.50, "active": 0.10, "recover": 0.45, "damage": 9.0, "stagger": 14.0, "gauge": 14.0, "reach": 2.5, "arc": 60.0, "lunge": 1.0, "stun": 0.4, "pose": "slash"},
	"r_slash2": {"name": "Back Slash", "windup": 0.42, "active": 0.10, "recover": 0.60, "damage": 9.0, "stagger": 14.0, "gauge": 14.0, "reach": 2.5, "arc": 60.0, "lunge": 1.0, "stun": 0.4, "pose": "backslash"},
	"r_overhead": {"name": "Overhead", "windup": 0.85, "active": 0.12, "recover": 0.80, "damage": 18.0, "stagger": 28.0, "gauge": 18.0, "reach": 2.7, "arc": 45.0, "lunge": 1.3, "stun": 0.6, "pose": "overhead", "armor": true, "heavy": true},
	"r_thrust": {"name": "Long Thrust", "windup": 0.65, "active": 0.12, "recover": 0.70, "damage": 12.0, "stagger": 18.0, "gauge": 14.0, "reach": 2.6, "arc": 35.0, "lunge": 4.0, "stun": 0.5, "pose": "thrust"},
	"r_sweep": {"name": "Red Sweep", "windup": 0.90, "active": 0.14, "recover": 0.85, "damage": 20.0, "stagger": 30.0, "gauge": 14.0, "reach": 3.1, "arc": 150.0, "lunge": 0.5, "stun": 0.7, "pose": "sweep", "armor": true, "heavy": true, "red": true},
}
