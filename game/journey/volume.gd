extends Control
## The sound sheet in the pause menu: one brush stroke for each group of sounds. Mouse: drag. Keys: W S choose, A D change.
## The groups and what they remember are in scripts/sounds.gd.

const Brush = preload("res://scripts/brush.gd")
const ROW := 44.0
const LONG := 150.0
const FROM := 132.0              # where the strokes begin

var sounds: Node
var font: Font
var at := 0
var held := -1

func setup(s: Node) -> void:
	sounds = s
	font = ThemeDB.fallback_font
	size = Vector2(338, 62 + ROW * sounds.GROUPS.size())
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_KEEP_SIZE, 28)
	position.y -= 44.0                 # clear of the list of keys
	visible = false

func group(i: int) -> String:
	return sounds.GROUPS.keys()[i]

func change(i: int, to: float) -> void:
	sounds.set_volume(group(i), to)
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		held = -1
		var i := int((e.position.y - 52.0) / ROW)
		if e.pressed and i >= 0 and i < sounds.GROUPS.size():
			at = i
			held = i
			change(i, (e.position.x - FROM) / LONG)
		elif not e.pressed:
			sounds.play("select")          # so he hears how loud it is now
	elif e is InputEventMouseMotion and held >= 0:
		change(held, (e.position.x - FROM) / LONG)

func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var n: int = sounds.GROUPS.size()
	if e.is_action_pressed("move_forward"):
		at = posmod(at - 1, n)
	elif e.is_action_pressed("move_back"):
		at = posmod(at + 1, n)
	elif e.is_action_pressed("move_left", true):
		change(at, sounds.volume(group(at)) - 0.1)
	elif e.is_action_pressed("move_right", true):
		change(at, sounds.volume(group(at)) + 0.1)
	else:
		return
	sounds.play("select")
	get_viewport().set_input_as_handled()
	queue_redraw()

func _draw() -> void:
	Brush.paper(self, Rect2(Vector2.ZERO, size), 1.0, 12)
	draw_string(Brush.WORDS, Vector2(20, 38), "Sound", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Brush.INK)
	for i in sounds.GROUPS.size():
		var y: float = 52.0 + ROW * (i + 0.5)
		var v: float = sounds.volume(group(i))
		var color := Brush.RED if i == at else Brush.INK
		draw_string(font, Vector2(20, y + 6), sounds.GROUPS[group(i)].replace(" and clothes", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color)
		Brush.stroke(self, Vector2(FROM, y), Vector2(FROM + LONG, y), 11.0, Color(Brush.INK, 0.15), i, 0.05)
		if v > 0.02:
			Brush.stroke(self, Vector2(FROM, y), Vector2(FROM + LONG, y), 11.0, color, i, 0.05, v)
		draw_circle(Vector2(FROM + LONG * v, y), 8.0, Brush.PAPER)
		Brush.ring(self, Vector2(FROM + LONG * v, y), 8.0, 3.5, color, 1.0, i)
		draw_string(font, Vector2(FROM + LONG + 16, y + 6), "%d" % roundi(v * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, color)
