extends RefCounted
## Keyboard, mouse and gamepad bindings. Change keys here.

const KEYS := {
	"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
	"attack": [KEY_J], "guard": [KEY_K], "dodge": [KEY_SPACE],
	"calm": [KEY_TAB], "skill_1": [KEY_1], "skill_2": [KEY_2], "skill_3": [KEY_3], "gourd": [KEY_4],
	"shoulder": [], "pad_skill_1": [], "pad_skill_2": [], "pad_skill_3": [], "pad_gourd": [], "start": [KEY_ENTER], "restart": [KEY_R],
}
const MOUSE := {"attack": MOUSE_BUTTON_LEFT, "guard": MOUSE_BUTTON_RIGHT}
const PAD := {
	"attack": JOY_BUTTON_X, "guard": JOY_BUTTON_LEFT_SHOULDER, "dodge": JOY_BUTTON_B,
	# Right shoulder: a tap is the calm look; held, X Y A are the three skills and B the gourd (player.gd)
	"shoulder": JOY_BUTTON_RIGHT_SHOULDER, "pad_skill_1": JOY_BUTTON_X, "pad_skill_2": JOY_BUTTON_Y,
	"pad_skill_3": JOY_BUTTON_A, "pad_gourd": JOY_BUTTON_B, "start": JOY_BUTTON_START, "restart": JOY_BUTTON_BACK,
}
const STICK := {
	"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
	"move_forward": [JOY_AXIS_LEFT_Y, -1.0], "move_back": [JOY_AXIS_LEFT_Y, 1.0],
}

static func setup() -> void:
	for action in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.3)
		for key in KEYS[action]:
			var e := InputEventKey.new()
			e.physical_keycode = key
			InputMap.action_add_event(action, e)
		if MOUSE.has(action):
			var m := InputEventMouseButton.new()
			m.button_index = MOUSE[action]
			InputMap.action_add_event(action, m)
		if PAD.has(action):
			var b := InputEventJoypadButton.new()
			b.button_index = PAD[action]
			InputMap.action_add_event(action, b)
		if STICK.has(action):
			var s := InputEventJoypadMotion.new()
			s.axis = STICK[action][0]
			s.axis_value = STICK[action][1]
			InputMap.action_add_event(action, s)
