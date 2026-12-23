extends RefCounted
## Keyboard, mouse and gamepad bindings. Change keys here.

const KEYS := {
	"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
	"attack": [KEY_J], "guard": [KEY_K], "dodge": [KEY_SPACE],
	"pause_queue": [KEY_TAB], "command_1": [KEY_1], "command_2": [KEY_2], "command_3": [KEY_3],
	"undo": [KEY_BACKSPACE, KEY_Q], "start": [KEY_ENTER], "restart": [KEY_R],
}
const MOUSE := {"attack": MOUSE_BUTTON_LEFT, "guard": MOUSE_BUTTON_RIGHT}
const PAD := {
	"attack": JOY_BUTTON_X, "guard": JOY_BUTTON_LEFT_SHOULDER, "dodge": JOY_BUTTON_B,
	"pause_queue": JOY_BUTTON_RIGHT_SHOULDER, "command_1": JOY_BUTTON_X, "command_2": JOY_BUTTON_Y,
	"command_3": JOY_BUTTON_A, "undo": JOY_BUTTON_B, "start": JOY_BUTTON_START, "restart": JOY_BUTTON_BACK,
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
