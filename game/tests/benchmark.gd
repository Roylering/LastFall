extends Node
## Runs the speed test (journey/benchmark.gd, F4 in the game) without a player:  godot res://tests/benchmark.tscn -- [seconds=6] [level=2] [shot=<file.png>] [size=1920x1080]

func _ready() -> void:
	var seconds := 6.0
	var level := 2
	var shot := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seconds="):
			seconds = float(a.trim_prefix("seconds="))
		elif a.begins_with("level="):
			level = int(a.trim_prefix("level="))
		elif a.begins_with("shot="):
			shot = a.trim_prefix("shot=")
		elif a.begins_with("size="):
			get_window().size = Vector2i(int(a.trim_prefix("size=").get_slice("x", 0)), int(a.get_slice("x", 1)))
	var game: Node3D = load("res://last_fall.tscn").instantiate()
	add_child(game)
	var Graphics: GDScript = load("res://scripts/graphics.gd")
	Graphics.level = level
	Graphics.apply(game.world)
	var warm := game.get_children().filter(func(c): return c.get_script() == load("res://journey/warmup.gd"))
	while not warm.is_empty() and is_instance_valid(warm[0]):
		await get_tree().process_frame
	print("warmed up after picture ", Engine.get_process_frames())
	var bench: CanvasLayer = load("res://journey/benchmark.gd").new()
	bench.settle = minf(1.2, seconds)
	bench.measure = seconds
	game.add_child(bench)
	bench.setup(game)
	while not bench.over:
		await get_tree().process_frame
	if shot != "":
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot)
	bench._leave()
	for i in 3:
		await get_tree().process_frame
	print("back in the village: ", game.stage == game.Stage.TITLE)
	get_tree().quit()
