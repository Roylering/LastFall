extends Node
## Plays the start of the game with real key presses and mouse moves, through the same door a player uses.
var game: Node3D
var failed := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	game = load("res://last_fall.tscn").instantiate()
	add_child(game)
	await wait(5)
	say(game.stage == game.Stage.TITLE, "the game opens on the title")
	await tap(KEY_ENTER)
	say(game.stage == game.Stage.ROAD, "Enter sets out")
	var from: Vector3 = game.spot
	key(KEY_W, true)
	await seconds(1.5)
	var slow: float = game.spot.distance_to(from)
	key(KEY_SHIFT, true)
	from = game.spot
	await seconds(1.5)
	var fast: float = game.spot.distance_to(from)
	key(KEY_W, false)
	key(KEY_SHIFT, false)
	await seconds(1.0)
	say(slow > 1.5 and fast > slow * 1.5, "W walks (%.1f m), Shift runs (%.1f m) in one and a half seconds" % [slow, fast])
	say(game.velocity.length() < 0.05, "he stops when the keys are let go")
	var yaw: float = game.eye.yaw
	var m := InputEventMouseMotion.new()
	m.relative = Vector2(200, 0)
	m.screen_relative = Vector2(200, 0)
	Input.parse_input_event(m)
	await wait(3)
	say(absf(angle_difference(game.eye.yaw, yaw)) > 0.3, "the mouse turns the camera")
	await tap(KEY_F3)
	say(game.guide.counter, "F3 shows the frame counter")
	await tap(KEY_F3)
	say(not game.guide.counter, "F3 hides it")
	await tap(KEY_ESCAPE)
	say(get_tree().paused and game.guide.box.visible, "Esc pauses")
	await tap(KEY_ESCAPE)
	say(not get_tree().paused and not game.guide.box.visible, "Esc goes on")
	game.place(Vector3(1.0, 0, 12.0), 0.08)
	key(KEY_W, true)
	await seconds(1.5)
	key(KEY_W, false)
	say(game.stage == game.Stage.FACING, "stepping onto the ground: the two face each other")
	await seconds(3.0)
	say(game.stage == game.Stage.FACING and game.player.hp == game.player.max_hp, "nobody moves until he is ready")
	await tap(KEY_ENTER)
	say(game.stage == game.Stage.DUEL and game.duel.phase == game.duel.Phase.FIGHT, "Enter begins the duel")
	from = game.player.position
	key(KEY_W, true)
	await seconds(0.8)
	key(KEY_W, false)
	say(game.player.position.distance_to(from) > 1.0, "W moves him in the duel")
	await tap(KEY_H)
	say(get_tree().paused, "H pauses and lists the keys")
	await tap(KEY_H)
	say(not get_tree().paused, "H goes on")
	game.player.hp = 1.0
	var time := 0.0
	while game.duel.phase != game.duel.Phase.OVER and time < 40.0:
		await seconds(0.25)
		time += 0.25
	await seconds(1.5)
	say(game.duel.phase == game.duel.Phase.OVER, "Ganzo ends it when he only stands there")
	await tap(KEY_R)
	say(game.duel.phase == game.duel.Phase.FIGHT and game.player.hp == game.player.max_hp and game.stage == game.Stage.DUEL, "R fights again in the arena")
	game.guide._again()
	await wait(3)
	say(game.stage == game.Stage.TITLE and game.spot.z > 120.0, "back to the village")
	print("KEYS: ", "all fine" if failed == 0 else "%d problems" % failed)
	get_tree().quit(0 if failed == 0 else 1)

func say(ok: bool, what: String) -> void:
	print("  OK   " if ok else "  BUG  ", what)
	if not ok:
		failed += 1

func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)

func tap(code: Key) -> void:
	key(code, true)
	await wait(4)
	key(code, false)
	await wait(4)

func wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
		await get_tree().physics_frame

func seconds(s: float) -> void:
	await get_tree().create_timer(s, true).timeout
