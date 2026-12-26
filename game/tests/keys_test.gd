extends Node
## Plays the start of the game with real key presses and mouse moves, through the same door a player uses.
var game: Node3D
var failed := 0
const Armory = preload("res://scripts/armory.gd")
const Skills = preload("res://scripts/skills.gd")

## With shots=<folder> and a screen: pictures of what the player sees
func shot(name_: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(a.trim_prefix("shots=").path_join(name_ + ".jpg"), 0.9)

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
	# The wardrobe
	var kept := FileAccess.get_file_as_bytes(Armory.NOTE) if FileAccess.file_exists(Armory.NOTE) else PackedByteArray()
	game.player.wear("road")
	await tap(KEY_C)
	await seconds(0.6)
	say(game.wardrobe.open and get_viewport().get_camera_3d() == game.wardrobe.view, "C opens the wardrobe")
	await shot("wardrobe_road")
	await tap(KEY_D)
	await seconds(0.6)
	say(Armory.worn == Armory.ORDER[1] and game.player.pace < 1.0, "D puts on the next armor (%s, speed %d %%)" % [Armory.worn, roundi(game.player.pace * 100.0)])
	await shot("wardrobe_next")
	from = game.spot
	await seconds(0.4)
	say(game.spot.distance_to(from) < 0.01, "he stands still meanwhile")
	await tap(KEY_A)
	await tap(KEY_A)
	await seconds(0.4)
	say(Armory.worn == Armory.ORDER[-1] and game.player.pace > 1.0, "A goes back, past the first to the last (%s, speed %d %%)" % [Armory.worn, roundi(game.player.pace * 100.0)])
	await shot("wardrobe_last")
	await tap(KEY_D)
	await tap(KEY_C)
	say(not game.wardrobe.open and get_viewport().get_camera_3d() == game.eye and Armory.worn == "road", "C closes it")
	if kept.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Armory.NOTE))
	else:
		FileAccess.open(Armory.NOTE, FileAccess.WRITE).store_buffer(kept)
	# The tree of his skills
	var skills := FileAccess.get_file_as_bytes(Skills.NOTE) if FileAccess.file_exists(Skills.NOTE) else PackedByteArray()
	Skills.chosen = Skills.FIRST.duplicate()
	await tap(KEY_T)
	await seconds(0.4)
	say(game.loadout.open and game.loadout.at == "first_leaf", "T opens the tree")
	await shot("tree")
	from = game.spot
	await tap(KEY_D)
	say(game.loadout.at != "first_leaf" and game.spot.distance_to(from) < 0.01, "D goes to the next skill (%s), he himself stands still" % Skills.ALL[game.loadout.at].name)
	game.loadout.at = "crescent"
	await tap(KEY_2)
	say(game.loadout.picked[1] == "crescent", "2 puts it into the second slot")
	await tap(KEY_ESCAPE)
	say(not game.loadout.open and not get_tree().paused and Skills.chosen[1] == "scattering_wind", "Esc leaves everything as it was")
	await tap(KEY_T)
	await click(game.loadout._where("falling_bell"))
	say(game.loadout.picked.size() == 2, "a click puts one back")
	await click(game.loadout._where("red_gust"))
	await click(game.loadout._ready_button().get_center())
	say(not game.loadout.open and Skills.chosen == ["first_leaf", "scattering_wind", "red_gust"], "another click takes one, Ready closes the tree")
	await tap(KEY_C)
	await tap(KEY_T)
	say(game.loadout.open and not game.wardrobe.open, "T goes from the wardrobe to the tree")
	await tap(KEY_ENTER)
	say(not game.loadout.open, "Enter closes it")
	Skills.chosen = Skills.FIRST.duplicate()
	if skills.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Skills.NOTE))
	else:
		FileAccess.open(Skills.NOTE, FileAccess.WRITE).store_buffer(skills)
	await tap(KEY_F3)
	say(game.guide.counter, "F3 shows the frame counter")
	await tap(KEY_F3)
	say(not game.guide.counter, "F3 hides it")
	await tap(KEY_ESCAPE)
	say(get_tree().paused and game.guide.box.visible, "Esc pauses")
	var sounds: Node = game.duel.sounds
	var loud: float = sounds.volume("Master")
	sounds.set_volume("Master", 0.8)
	await tap(KEY_A)
	say(absf(sounds.volume("Master") - 0.7) < 0.01 and game.guide.volume.visible, "A turns the sound down in the pause menu")
	await shot("pause")
	var sheet: Control = game.guide.volume
	await click(sheet.global_position + Vector2(sheet.FROM + sheet.LONG * 0.5, 52.0 + sheet.ROW * 1.5))
	say(absf(sounds.volume("World") - 0.5) < 0.02, "a click sets a stroke")
	sounds.set_volume("World", 1.0)
	sounds.set_volume("Master", loud)
	await tap(KEY_ESCAPE)
	say(not get_tree().paused and not game.guide.box.visible, "Esc goes on")
	game.place(Vector3(1.0, 0, 12.0), 0.08)
	key(KEY_W, true)
	await seconds(1.5)
	key(KEY_W, false)
	say(game.stage == game.Stage.FACING, "stepping onto the ground: the two face each other")
	await seconds(3.0)
	say(game.stage == game.Stage.FACING and game.player.hp == game.player.max_hp, "nobody moves until he is ready")
	await tap(KEY_C)
	await seconds(0.5)
	say(game.wardrobe.open, "before the duel he can still change")
	await shot("wardrobe_duel")
	await tap(KEY_ENTER)
	say(not game.wardrobe.open and game.stage == game.Stage.FACING, "Enter only closes the wardrobe")
	await tap(KEY_ENTER)
	say(game.stage == game.Stage.DUEL and game.duel.phase == game.duel.Phase.FIGHT, "Enter begins the duel")
	from = game.player.position
	key(KEY_W, true)
	await seconds(0.8)
	key(KEY_W, false)
	say(game.player.position.distance_to(from) > 1.0, "W moves him in the duel")
	var me: Node3D = game.player
	game.rival.blind = 99.0
	me.gauge = 300.0
	await tap(KEY_1)
	await seconds(0.1)
	say(me.skill == "first_leaf" and me.gauge < 220.0, "1 casts the first skill, at once")
	await seconds(1.2)
	await tap(KEY_TAB)
	say(game.duel.phase == game.duel.Phase.CALM, "Tab: the calm look")
	await shot("calm")
	var clock: float = game.duel.clock
	await seconds(1.0)
	say(game.duel.clock - clock > 0.02 and game.duel.clock - clock < 0.15, "in one second the fight goes on by %.2f seconds" % (game.duel.clock - clock))
	await tap(KEY_3)
	await seconds(0.1)
	say(game.duel.phase == game.duel.Phase.FIGHT and me.skill == "falling_bell", "3 casts out of it")
	await seconds(1.6)
	await tap(KEY_TAB)
	await tap(KEY_TAB)
	say(game.duel.phase == game.duel.Phase.FIGHT, "Tab closes it too")
	me.hp = 50.0
	await tap(KEY_4)
	await seconds(1.2)
	say(me.potions == 1 and me.hp > 70.0, "4 drinks from the gourd")
	# The pad: right shoulder held, X Y A are skills; tapped, it is the calm look
	me.gauge = 300.0
	button(JOY_BUTTON_RIGHT_SHOULDER, true)
	await wait(4)
	button(JOY_BUTTON_Y, true)
	await wait(4)
	button(JOY_BUTTON_Y, false)
	button(JOY_BUTTON_RIGHT_SHOULDER, false)
	await wait(4)
	say(me.skill == "scattering_wind" and game.duel.phase == game.duel.Phase.FIGHT, "pad: right shoulder and Y cast the second skill")
	await seconds(1.6)
	button(JOY_BUTTON_RIGHT_SHOULDER, true)
	await wait(3)
	button(JOY_BUTTON_RIGHT_SHOULDER, false)
	await wait(4)
	say(game.duel.phase == game.duel.Phase.CALM, "pad: a tap of the shoulder is the calm look")
	await tap(KEY_TAB)
	game.rival.blind = 0.0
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

func button(b: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = down
	Input.parse_input_event(e)

func click(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = get_viewport().get_screen_transform() * at
		e.global_position = e.position
		e.pressed = down
		Input.parse_input_event(e)
		await wait(3)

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
