extends RefCounted
## What the player may choose about the picture, and what it means. Remembered in user://graphics.cfg. High is the look as it was made.

const NOTE := "user://graphics.cfg"
const LEVELS := ["Low", "Medium", "High"]
const LIMITS := [0, 60, 90, 120, 144]                 # frames per second, 0 = none
## soft: smoothing of edges. shadow: size of the shadow picture, and how far shadows reach (metres). sooner: how much earlier far things
## become simpler (1 = never to be seen). scale: share of the window's points that are really worked out.
const MEANS := [
	{"soft": Viewport.MSAA_DISABLED, "shadow": 1536, "reach": 26.0, "sooner": 2.2, "scale": 0.8},
	{"soft": Viewport.MSAA_2X, "shadow": 2560, "reach": 36.0, "sooner": 1.45, "scale": 1.0},
	{"soft": Viewport.MSAA_4X, "shadow": 4096, "reach": 46.0, "sooner": 1.0, "scale": 1.0},
]

static var level := 2
static var sync := true
static var limit := 0

static func remember() -> void:
	var f := ConfigFile.new()
	if f.load(NOTE) != OK:
		return
	level = clampi(int(f.get_value("picture", "level", 2)), 0, 2)
	sync = bool(f.get_value("picture", "sync", true))
	limit = int(f.get_value("picture", "limit", 0))

static func note_down() -> void:
	var f := ConfigFile.new()
	f.set_value("picture", "level", level)
	f.set_value("picture", "sync", sync)
	f.set_value("picture", "limit", limit)
	f.save(NOTE)

static func apply(world: Node3D) -> void:
	var m: Dictionary = MEANS[level]
	var view := world.get_viewport()
	view.msaa_3d = m.soft
	view.scaling_3d_scale = m.scale
	RenderingServer.directional_shadow_atlas_set_size(m.shadow, true)
	world.sun.directional_shadow_max_distance = m.reach
	world.crowd.simpler(m.sooner)
	load("res://scripts/whole_body.gd").sooner = m.sooner
	pace()

static func pace() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if sync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = limit
