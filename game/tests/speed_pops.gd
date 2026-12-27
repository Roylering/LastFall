extends "res://tests/speed_census.gd"
## Would anybody see a version change? Time stands still; each place is drawn as it is chosen, and again with everything one version finer.
## The difference between the two is all that a change could ever show, and in the game it never comes all at once.
##   godot --fixed-fps 60 res://tests/speed_pops.tscn -- shots=<folder> [only=village] [size=1920x1080]

func _table(_all: Array) -> void:
	pass

func drawn(n := 2) -> void:
	super(n)
	if n != 3:
		return
	Engine.time_scale = 0.0
	for i in 3:
		await RenderingServer.frame_post_draw
	var a := get_viewport().get_texture().get_image()
	await RenderingServer.frame_post_draw
	var still_ := get_viewport().get_texture().get_image()
	var c: Node3D = game.world.crowd
	var other := 0
	for x in c.things:
		if x[6] > 0 and x[0].is_visible_in_tree():
			other += 1
			var m: Mesh = x[5][x[6] - 1]
			if x[0] is MultiMeshInstance3D:
				x[0].multimesh.mesh = m
			else:
				x[0].mesh = m
			x[6] -= 1
	for t in c.trees:                            # the light trees further out, one step fuller
		if t[3] >= 2:
			var was: int = t[3]
			t[3] = was - 1
			t[2][was - 1][0].on.erase(t[2][was - 1][1])
			t[2][was - 2][0].on[t[2][was - 2][1]] = true
			for k in [was - 1, was - 2]:
				c.changed[t[2][k][0].mm] = t[2][k][0]
			other += 1
	c._refill()
	for f in [game.player, game.rival]:
		if f.model.whole != null and f.model.whole.now >= 0:
			f.model.whole.show_version(f.model.whole.now - 1)
	for i in 3:
		await RenderingServer.frame_post_draw
	var b := get_viewport().get_texture().get_image()
	print("  pictures of the same thing: %s    %d things one version finer: %s" % [_far(a, still_), other, _far(a, b)])
	for a_ in OS.get_cmdline_user_args():
		if a_.begins_with("shots="):
			a.save_png(a_.trim_prefix("shots=").path_join("pop_chosen_%d.png" % count_))
			b.save_png(a_.trim_prefix("shots=").path_join("pop_finer_%d.png" % count_))
	count_ += 1
	Engine.time_scale = 1.0

var count_ := 0

func _far(a: Image, b: Image) -> String:
	var x := a.get_data()
	var y := b.get_data()
	var each := x.size() / (a.get_width() * a.get_height())
	var some := 0
	var much := 0
	for i in range(0, x.size(), each):
		var d := absi(x[i + 1] - y[i + 1])
		some += int(d > 16)
		much += int(d > 48)
	var n: float = x.size() / each / 100.0
	return "%.2f %% of the points differ, %.2f %% clearly" % [some / n, much / n]
