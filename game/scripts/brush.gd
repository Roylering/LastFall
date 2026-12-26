extends RefCounted
## Brush and ink for everything drawn on the screen: strokes, rings, paper, seals. Nothing here has a straight machine edge.

const INK := Color("221d1a")
const PAPER := Color("f3ead5")
const RED := Color("a8322b")
const GOLD := Color("d99a22")
const BLUE := Color("37536b")
const WORDS := preload("res://journey/font/yuji_boku.woff2")            # Yuji Boku, free under the Open Font License
const KANJI := preload("res://journey/font/yuji_boku_kanji.woff2")      # only the characters the game uses: tools/ui/font.py

## A number from 0 to 1 that is always the same for the same i and seed: the edge of a stroke does not flicker
static func rough(i: int, seed_ := 0) -> float:
	return fposmod(sin(i * 12.9898 + seed_ * 78.233) * 43758.5453, 1.0)

## One stroke of the brush from a to b. It lands heavy, ends dry: dry = share of its length where the hairs come apart.
## part: how much of the stroke is painted (for bars). Its edge stays the same while that changes.
static func stroke(c: CanvasItem, a: Vector2, b: Vector2, width: float, color: Color, seed_ := 0, dry := 0.18, part := 1.0) -> void:
	var way := b - a
	var whole := way.length()
	var long := whole * clampf(part, 0.0, 1.0)
	if long < 1.0:
		return
	way /= whole
	var side := Vector2(-way.y, way.x)
	var tail := minf(whole * dry, long * 0.6)
	var body := long - tail
	var step := maxf(width * 0.55, whole / 26.0)
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	var at := 0.0
	var i := 0
	while true:
		var x := minf(at, body)
		var full := sqrt(clampf(1.0 - pow(1.0 - clampf(x / (width * 0.42), 0.0, 1.0), 2.0) + 0.10, 0.0, 1.0))      # a round beginning
		top.append(a + way * x - side * width * 0.5 * full * (0.88 + 0.16 * rough(i, seed_)))
		low.append(a + way * x + side * width * 0.5 * full * (0.86 + 0.18 * rough(i + 50, seed_)))
		if at >= body:
			break
		at += step if i > 3 else minf(step, width * 0.12)
		i += 1
	low.reverse()
	if body > 1.0:
		_fill(c, top + low, color)
	if tail <= 0.5:
		return
	var hairs := clampi(int(width / 3.0), 2, 6)
	for h in hairs:
		var y := (float(h) + 0.5) / hairs - 0.5
		var end := body + tail * (0.35 + 0.65 * rough(h, seed_ + 9))
		var w := width / hairs * (0.55 + 0.5 * rough(h, seed_ + 4))
		var from := a + way * (body - minf(2.0, body)) + side * width * 0.86 * y
		_fill(c, PackedVector2Array([from - side * w * 0.6, a + way * end + side * width * 0.9 * y, from + side * w * 0.6]), color)

static func _fill(c: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	c.draw_colored_polygon(points, color)
	var edge := points.duplicate()
	edge.append(points[0])
	c.draw_polyline(edge, color, 1.0, true)

## A circle in one sweep, begun below on the left. part: how much of it is painted
static func ring(c: CanvasItem, at: Vector2, radius: float, width: float, color: Color, part := 1.0, seed_ := 0) -> void:
	if part <= 0.01:
		return
	var from := PI * 0.70
	var sweep := TAU * 0.97 * clampf(part, 0.0, 1.0)
	var n := maxi(int(44 * part), 4)
	for i in n:
		var t := float(i) / n
		var u := float(i + 1) / n
		var p := at + Vector2.from_angle(from + sweep * t) * radius * (1.0 + 0.012 * sin(t * 9.0 + seed_))
		var q := at + Vector2.from_angle(from + sweep * u) * radius * (1.0 + 0.012 * sin(u * 9.0 + seed_))
		c.draw_line(p, q + (q - p) * 0.12, color, width * lerpf(1.0, 0.38, t) * (0.86 + 0.24 * rough(i, seed_)), true)

## A limb of a tree: one shape, thick below and thin above, bent a little
static func limb(c: CanvasItem, from: Vector2, to: Vector2, wide: float, bend: float, color: Color, seed_ := 0) -> void:
	var side := (to - from).orthogonal().normalized()
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 19:
		var t := i / 18.0
		var p := from.lerp(to, t) + side * bend * sin(PI * t) + side * (rough(i, seed_) - 0.5) * 2.5
		var half := wide * lerpf(0.5, 0.2, t)
		left.append(p - side * half * (0.85 + 0.3 * rough(i, seed_ + 5)))
		right.append(p + side * half * (0.85 + 0.3 * rough(i, seed_ + 6)))
	right.reverse()
	_fill(c, left + right, color)

## A sheet of paper with a hand-cut edge and a line of ink around it
static func paper(c: CanvasItem, r: Rect2, alpha := 1.0, seed_ := 0, line := 2.5) -> void:
	var p := PackedVector2Array()
	var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for k in 4:
		var a: Vector2 = corners[k]
		var b: Vector2 = corners[(k + 1) % 4]
		var out := (a - b).orthogonal().normalized()
		var n := maxi(int(a.distance_to(b) / 46.0), 1)
		for i in n:
			p.append(a.lerp(b, float(i) / n) + out * (rough(i + k * 31, seed_) - 0.5) * 3.0)
	c.draw_colored_polygon(p, Color(PAPER, 0.95 * alpha))
	if line > 0.0:
		p.append(p[0])
		for i in p.size() - 1:
			c.draw_line(p[i], p[i + 1], Color(INK, alpha), line * (0.85 + 0.3 * rough(i, seed_ + 3)), true)
			c.draw_circle(p[i + 1], line * 0.5, Color(INK, alpha))

## A stamped seal: characters in paper white on colour
static func seal(c: CanvasItem, at: Vector2, size: float, color: Color, text: String, alpha := 1.0) -> void:
	var p := PackedVector2Array()
	for i in 16:
		var side := i / 4
		var t := (i % 4) / 4.0 - 0.5
		var q: Vector2 = [Vector2(t, -0.5), Vector2(0.5, t), Vector2(-t, 0.5), Vector2(-0.5, -t)][side]
		p.append(at + q * size * (0.97 + 0.07 * rough(i, text.length())))
	_fill(c, p, Color(color, color.a * alpha))
	kanji(c, at, text, int(size * (0.78 if text.length() == 1 else 0.92 / text.length())), Color(PAPER, alpha))

## Characters centred on a spot
static func kanji(c: CanvasItem, at: Vector2, text: String, size: int, color: Color, halo := 0) -> void:
	var w := KANJI.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var o := at + Vector2(-w * 0.5, size * 0.36)
	if halo > 0:
		c.draw_string_outline(KANJI, o, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, halo, Color(PAPER, color.a * 0.9))
	c.draw_string(KANJI, o, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

## Characters under each other, as they are written
static func upright(c: CanvasItem, at: Vector2, text: String, size: int, color: Color, halo := 0) -> void:
	for i in text.length():
		kanji(c, at + Vector2(0, i * size * 1.02), text[i], size, color, halo)

## Words, with a paper halo so they can be read on anything
static func words(c: CanvasItem, font: Font, at: Vector2, text: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, halo := 0) -> void:
	if halo > 0:
		c.draw_string_outline(font, at, text, align, width, size, halo, Color(PAPER, color.a))
	c.draw_string(font, at, text, align, width, size, color)

## A maple leaf, stem down. turn in radians
static func leaf(c: CanvasItem, at: Vector2, size: float, color: Color, turn := 0.0, line := 1.1) -> void:
	var p := PackedVector2Array()
	for q: Array in [[0.0, 1.08], [0.17, 0.74], [0.30, 0.66], [0.42, 0.52], [0.66, 0.78], [0.88, 1.02], [0.99, 0.72], [1.22, 0.50], [1.48, 0.68], [1.80, 0.86], [1.98, 0.56], [2.45, 0.46], [2.75, 0.52]]:
		p.append(Vector2(sin(q[0]), -cos(q[0])) * q[1])
	for i in range(p.size() - 1, 0, -1):
		p.append(Vector2(-p[i].x, p[i].y))
	var turned := PackedVector2Array()
	for v in p:
		turned.append(at + v.rotated(turn) * size)
	c.draw_colored_polygon(turned, color)
	turned.append(turned[0])
	c.draw_polyline(turned, Color(INK, color.a), line, true)
	c.draw_line(at + Vector2(0, 0.25).rotated(turn) * size, at + Vector2(0.08, 0.95).rotated(turn) * size, Color(INK, color.a), line, true)
