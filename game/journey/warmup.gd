extends Node
## While the title is on the screen, everything that will be needed later is drawn once where nobody can see it: far under the ground,
## in a picture of 64 points. So no blow, skill or word makes the game stop for a moment the first time.

const Skills = preload("res://scripts/skills.gd")
const Brush = preload("res://scripts/brush.gd")
const UNDER := Vector3(0, -300, 0)
const EACH := 3000                     # microseconds of work in one picture

var journey: Node3D
var view: SubViewport
var words: Control
var jobs: Array = []
var done := false

func setup(j: Node3D) -> void:
	journey = j
	var fx: Node3D = j.duel.effects
	view = SubViewport.new()
	view.size = Vector2i(64, 64)
	view.world_3d = j.get_world_3d()
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var cam := Camera3D.new()
	view.add_child(cam)
	cam.position = UNDER + Vector3(0, 3, 9)
	cam.look_at_from_position(cam.position, UNDER)
	cam.make_current()
	words = Control.new()
	words.modulate.a = 0.0
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	j.guide.add_child(words)
	var info := {"width": 2.0, "range": 8.0, "height": [0.0, 2.0], "shape": "front"}
	for kind in ["crescent", "sliver", "moonlight", "leaves", "leaf_gust", "leaf_storm", "leaf_fall", "ground_echo", "bell_ring"]:
		jobs.append(func():
			var n: Node3D = fx.flying(kind, UNDER, Vector3.FORWARD, info)
			if n != null:
				_soon_gone(n))
	jobs.append(func(): fx._dusk(0.2, 0.0))
	jobs.append(func(): fx._ghost(UNDER))
	jobs.append(func(): fx.burst(UNDER, Color.WHITE, 2))
	jobs.append(func(): fx.ring(UNDER))
	jobs.append(func(): _soon_gone(fx.wave(UNDER)))
	jobs.append(func():
		fx._slash(UNDER, 0.3, 1.0, Color.WHITE)
		fx._toll(UNDER, 1.0, 1.0)
		fx._ripples(UNDER, 1.0, 0.3)
		fx._scatter(UNDER, 4, 1.0)
		fx._scatter(UNDER, 4, 1.0, [Color.WHITE], "clod"))
	jobs.append(func(): _glint())
	# Letters are drawn into a picture the first time each size is used
	var plain := ThemeDB.fallback_font
	var abc := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.,:%+-'"
	for size in [13, 14, 15, 16, 17, 18, 19, 20, 22]:
		for halo in [0, 5, 6, 7, 8]:
			_say(plain, abc, size, halo)
	for size in [27, 40]:
		_say(plain, "0123456789", size, 8)
		_say(plain, "0123456789", size, 0)
	for size in range(38, 53):             # what is called out grows for a moment
		_say(plain, "ABCDEFGHIKLNOPRSTUYZ", size, 12)
		_say(plain, "ABCDEFGHIKLNOPRSTUYZ", size, 0)
	for size in [23, 24, 30, 34]:
		for halo in [0, 10]:
			_say(Brush.WORDS, abc, size, halo)
	var signs := "序破急"
	for id in Skills.ALL:
		signs += Skills.ALL[id].kanji
	for size in [[13, 0], [13, 5], [27, 0], [56, 0], [56, 12]]:
		_say(Brush.KANJI, signs, size[0], size[1])
	for id in Skills.ALL:
		jobs.append(func(): preload("res://scripts/skill_sign.gd").icon(id))

func _say(font: Font, text: String, size: int, halo: int) -> void:
	jobs.append(func():
		var c := Control.new()
		c.draw.connect(func():
			if halo > 0:
				c.draw_string_outline(font, Vector2(0, 100), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, halo)
			else:
				c.draw_string(font, Vector2(0, 100), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size))
		words.add_child(c)
		_soon_gone(c))

func _glint() -> void:
	for f in [journey.player, journey.rival]:
		if f.model.glint != null:
			var g: MeshInstance3D = f.model.glint.duplicate()
			add_child(g)
			g.visible = true
			g.global_position = UNDER
			_soon_gone(g)

func _soon_gone(n: Node) -> void:
	if n != null:
		get_tree().create_timer(0.35).timeout.connect(func():
			if is_instance_valid(n):
				n.queue_free())

func _process(_dt: float) -> void:
	if Engine.get_process_frames() < 4:
		return
	var from := Time.get_ticks_usec()
	while not jobs.is_empty() and Time.get_ticks_usec() - from < EACH:
		jobs.pop_front().call()
	if jobs.is_empty() and not done:
		done = true
		get_tree().create_timer(0.5).timeout.connect(func():
			words.queue_free()
			queue_free())
