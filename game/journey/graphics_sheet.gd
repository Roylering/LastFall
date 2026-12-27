extends Control
## The picture sheet in the pause menu: quality, vertical sync, frame limit. Mouse: click a row. Keys: the letter in red.

const Brush = preload("res://scripts/brush.gd")
const Graphics = preload("res://scripts/graphics.gd")
const ROW := 44.0

var journey: Node3D
var font: Font

func setup(j: Node3D) -> void:
	journey = j
	font = ThemeDB.fallback_font
	size = Vector2(338, 62 + ROW * 3 + 34)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 28)
	position.y -= 44.0
	visible = false

func rows() -> Array:
	return [["Q", "Quality", Graphics.LEVELS[Graphics.level]], ["V", "Vertical sync", "On" if Graphics.sync else "Off"],
		["L", "Frame limit", "None" if Graphics.limit == 0 else str(Graphics.limit)]]

func change(i: int) -> void:
	match i:
		0:
			Graphics.level = (Graphics.level + 1) % 3
			Graphics.apply(journey.world)
		1:
			Graphics.sync = not Graphics.sync
			Graphics.pace()
		2:
			Graphics.limit = Graphics.LIMITS[(Graphics.LIMITS.find(Graphics.limit) + 1) % Graphics.LIMITS.size()]
			Graphics.pace()
	Graphics.note_down()
	journey.duel.sounds.play("select")
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		var i := floori((e.position.y - 52.0) / ROW)
		if i >= 0 and i < 3:
			change(i)

func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not e is InputEventKey or not e.pressed or e.echo:
		return
	var i := [KEY_Q, KEY_V, KEY_L].find(e.keycode)
	if i >= 0:
		change(i)
		get_viewport().set_input_as_handled()

func _draw() -> void:
	Brush.paper(self, Rect2(Vector2.ZERO, size), 1.0, 15)
	draw_string(Brush.WORDS, Vector2(20, 38), "Picture", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Brush.INK)
	var y := 52.0 + ROW * 0.5
	for r: Array in rows():
		draw_string(font, Vector2(20, y + 6), r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Brush.RED)
		draw_string(font, Vector2(46, y + 6), r[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Brush.INK)
		Brush.stroke(self, Vector2(190, y + 14), Vector2(310, y + 14), 4.0, Color(Brush.INK, 0.35), int(y), 0.2)
		draw_string(font, Vector2(190, y + 6), r[2], HORIZONTAL_ALIGNMENT_CENTER, 120, 17, Brush.RED)
		y += ROW
	draw_string(font, Vector2(20, y + 6), "F4 in the game: speed test, one minute", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(Brush.INK, 0.8))
