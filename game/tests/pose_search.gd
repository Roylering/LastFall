extends "res://tests/animation_check.gd"
## Moves a pose slightly until nothing touches: godot --headless res://tests/pose_search.tscn -- "poses=before>name>after" n=200 [wear=temple_bell]
## It prints the numbers to put into ronin_moves.gd. free=grip,blade,edge,poleR,poleL says what may move
var near := []
func _all() -> void:
	var names := []; var n := 400; var keys := ["poleR", "poleL", "grip", "blade", "edge"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("poses="): names = Array(a.trim_prefix("poses=").split(","))
		if a.begins_with("n="): n = int(a.trim_prefix("n="))
		if a.begins_with("free="): keys = Array(a.trim_prefix("free=").split(","))
	var rng := RandomNumberGenerator.new(); rng.seed = 3
	p.state = st.GUARD
	for item: String in names:       # "before>name>after": the way in and the way out must be clean too
		var name := item
		near = []
		if item.contains(">"):
			name = item.get_slice(">", 1)
			for q in [item.get_slice(">", 0), item.get_slice(">", 2)]:
				if q != "": near.append(m.body.pack(m.moves.POSE[q]))
		var base: Dictionary = m.moves.POSE[name].duplicate(true)
		if not base.has("poleR"): base.poleR = [-0.9, -0.9, -0.1]
		if not base.has("poleL"): base.poleL = [0.9, -0.9, -0.1]
		var best := base.duplicate(true); var bs := score(base, base); var first := bs
		for i in n:
			var c := best.duplicate(true)
			var size: float = lerpf(1.0, 0.15, float(i) / n)
			for k in keys:
				if rng.randf() < 0.6:
					for j in 3:
						c[k][j] += rng.randfn() * size * ({"poleR": 0.5, "poleL": 0.5, "grip": 0.03, "blade": 0.12, "edge": 0.15}.get(k, 0.05))
			var s := score(c, base)
			if s < bs: bs = s; best = c
		var out := {}
		for k in keys:
			var v := []
			for x in best[k]: v.append(snappedf(x, 0.01))
			out[k] = v
		print("POSE '%s':dict(%s),  # %.3f -> %.3f" % [name, ", ".join(out.keys().map(func(k): return "%s='%s'" % [k, str(out[k])])), first, bs])
func score(c: Dictionary, base: Dictionary) -> float:
	var me: PackedFloat32Array = m.body.pack(c)
	var s := 0.0
	var all := [me]
	for q in near:
		for u in [0.25, 0.5, 0.75]: all.append(m.Body.mix_pose(me.duplicate(), q, u))
	for v in all:
		m.body.solve(v, Basis())
		for o in m.body.overlaps(v): s += maxf(o[2] + 0.004, 0.0) * 100.0
		s += maxf(m.body.off_handle - 0.004, 0.0) * 60.0
	for k in ["grip", "blade", "edge"]:
		for j in 3: s += pow(c[k][j] - base[k][j], 2) * (6.0 if k == "grip" else 0.6)
	for k in ["poleR", "poleL"]:
		for j in 3: s += pow(c[k][j] - base[k][j], 2) * 0.01
	return s
