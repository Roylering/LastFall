extends RefCounted
## HIS BREATH ON THE ROAD: how long he can run, and how he gets it back. Nothing in a duel uses it.
## The numbers of every armor come from Armory.breath_of(id) in scripts/armory.gd.
## Out of breath he falls back to a jog, never to a crawl, and runs on by himself at Armory.BREATH_AGAIN.

const Armory = preload("res://scripts/armory.gd")

var rules := {}
var left := Armory.BREATH
var dry := false                 # he ran himself empty: a jog until enough has come back
var running := false
var ran := 0.0                   # seconds of running without a stop
var rested := 9.0                # seconds since he last ran
var free_left := 0.0             # seconds that cost nothing (Paper Names)
var second_in := 0.0             # seconds until the second wind can come again (Red Maple)
var gift := 0.0                  # 1 when breath was given to him just now, fades (for the bar)

func wear(id: String) -> void:
	rules = Armory.breath_of(id)

func fill() -> void:
	left = Armory.BREATH
	dry = false
	running = false
	ran = 0.0
	rested = 9.0
	second_in = 0.0

## One step. wants = Run is held and he is going somewhere, moves = metres per second right now.
## Returns the speed he runs or jogs at, in metres per second.
func step(dt: float, wants: bool, moves: float) -> float:
	second_in = maxf(second_in - dt, 0.0)
	gift = maxf(gift - dt * 1.4, 0.0)
	if dry and left >= Armory.BREATH_AGAIN:
		dry = false
	var was := running
	running = wants and not dry
	var spends: bool = running and moves > rules.jog * 0.6      # against a wall, or still setting off, costs nothing
	if running and not was and left >= Armory.BREATH:
		free_left = rules.free
	if not running:
		ran = 0.0
		free_left = 0.0
	if spends:
		ran += dt
		rested = 0.0
		if free_left > 0.0:
			free_left -= dt
		else:
			var cost: float = rules.cost
			if rules.roll_after > 0.0 and ran > rules.roll_after:
				cost *= rules.roll
			if left < rules.last:
				cost *= rules.last_drain
			left = maxf(left - cost * dt, 0.0)
		if left <= 0.0:
			if rules.second > 0.0 and second_in <= 0.0:
				left = rules.second
				second_in = rules.second_after
				gift = 1.0
			else:
				dry = true
				running = false
	else:
		rested += dt
		if rested > (rules.dry_delay if dry else rules.delay):
			left = minf(left + (rules.jog_rest if wants and moves > rules.jog * 0.6 else rules.rest) * dt, Armory.BREATH)
	return rules.run if running else rules.jog

## 0 = fresh, 1 = gasping: for his posture and his face
func winded() -> float:
	return clampf((55.0 - left) / 55.0, 0.0, 1.0)

## What an armor gives, for the wardrobe: seconds and metres of one breath, seconds until it is full again when he walks
static func worth(id: String) -> Dictionary:
	var b = new()
	b.wear(id)
	var out := {"seconds": 0.0, "metres": 0.0, "full": 0.0}
	b.second_in = 1.0 if b.rules.second <= 0.0 else 0.0
	while not b.dry and out.seconds < 300.0:
		out.metres += b.step(0.05, true, b.rules.run) * 0.05
		out.seconds += 0.05
	while b.left < Armory.BREATH and out.full < 300.0:
		b.step(0.05, false, 1.0)
		out.full += 0.05
	return out
