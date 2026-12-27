extends RefCounted
## How one skill is drawn, everywhere the same: a ring of ink, its characters, and a dab for every segment it costs.

const Brush = preload("res://scripts/brush.gd")
const Skills = preload("res://scripts/skills.gd")
const ICONS := "res://art/skills/%s.png"      # drawn icons, one for each skill: large, with the characters small beside them
const LINKED := Color("a8740f")

static var icons := {}

static func icon(id: String) -> Texture2D:
	if not icons.has(id):
		icons[id] = load(ICONS % id) if ResourceLoader.exists(ICONS % id) else null
	return icons[id]

## how: can = he can use it, glow = 0 to 1 (gold light behind it), cost = what it costs now, have = segments he has, ring = colour of the ring, lit = the gold light is there, but drawn by somebody else
static func draw(c: CanvasItem, at: Vector2, id: String, r: float, how := {}) -> void:
	var it: Dictionary = Skills.ALL[id]
	var a: float = how.get("alpha", 1.0)
	var can: bool = how.get("can", true)
	var glow: float = how.get("glow", 0.0)
	var color := Color(Skills.WAYS[it.way].color, (1.0 if can else 0.40) * a)
	var lit: bool = how.get("lit", false)
	if glow > 0.0:
		Brush.dot(c, at, r + 9.0, Color(Brush.GOLD, 0.45 * glow * a))
	if not lit:
		Brush.dot(c, at, r, Color(Brush.PAPER.lerp(Color("ffe9b0"), glow), (0.95 if can else 0.72) * a))
	Brush.ring(c, at, r, 6.0 if can else 4.0, Color(how.get("ring", LINKED if glow > 0.5 or lit else Color(Brush.INK, 1.0 if can else 0.35)), a), 1.0, id.length())
	var n: int = it.kanji.length()
	var drawn := icon(id)
	if drawn != null:
		var s := r * 1.55
		Brush.flush(c)
		c.draw_texture_rect(drawn, Rect2(at - Vector2(s, s) * 0.5 - Vector2(0, 2), Vector2(s, s)), false, Color(1, 1, 1, (1.0 if can else 0.40) * a))
		Brush.upright(c, at + Vector2(r * 0.98, -r * 0.22), it.kanji, int(r * 0.36), color, 5)
	else:
		Brush.kanji(c, at + Vector2(0, -3), it.kanji, int(r * (1.12 if n == 1 else 0.86 if n == 2 else 0.60)), color)
	var cost: int = how.get("cost", it.cost)
	var have: int = how.get("have", 3)
	for k in it.cost:                     # a dab with a red line through it is one he saves
		var d: Vector2 = at + Vector2((k - (it.cost - 1) * 0.5) * 15.0, r + 6.0)
		Brush.dot(c, d, 6.5, Color(Brush.PAPER, a))
		Brush.dot(c, d, 4.8, Color(Brush.INK, 0.2 * a) if k >= cost else Color(Brush.GOLD if have > k else Color("9b9285"), a))
		Brush.hoop(c, d, 5.2, Color(Brush.INK, a), 1.2)
		if k >= cost:
			Brush.line(c, d + Vector2(-6, 5), d + Vector2(6, -5), Color(Brush.RED, a), 2.0)
