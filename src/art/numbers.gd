## Health in numbers on the field (docs/DECISIONS.md, 체력을 숫자로): what each blow took rising off what it struck,
## the keeper's own hurts and heals over its head, and a small bar over an enemy that has been struck, while it lives
## and for a while after its last hurt. A view and nothing more: it reads the world's events and the world after each
## step and never changes them (D4, E1). It draws on the field's overlay in world pixels (Painter.paint_overlay), so it
## scrolls with the heart's climb, in whole pixels like the rest (A8).
## The digits are the HUD's pixel font, pixel for pixel (Sprites num_ and numb_), white in a ring of k; a number is
## tinted by what it says: white a plain blow, gold and in the bigger digits a blow with a bonus on it (the event's
## big: the light's, a staggered lord's, the spear's tip...), red what the keeper lost, green what it got back.
## At most MOST show at once; a new one takes the place of the oldest, so a crowd costs no more than a few.
extends RefCounted

const Sprites := preload("res://src/art/sprites.gd")
const Looks := preload("res://src/art/looks.gd")
const Config := preload("res://src/sim/config.gd")

const MOST := 16 # numbers on the field at once (the pool)
const STEPS := 42 # steps a number lives
const RISE := 9.0 # pixels it rises, slowing, over RISE_STEPS
const RISE_STEPS := 24
const FADE_FROM := 30 # from this step it fades out
const GAP := 2.0 # pixels between the top of what it rose off and its bottom
const NUDGE := [0.0, -4.0, 4.0, -2.0, 2.0] # pixels to the side, in turn, so blows in a row do not stack exactly
const STACK_MOST := 4 # how many rising numbers a new one climbs over to start clear of them
const COLOURS := { "hit": "W", "big": "Y", "hurt": "i", "heal": "g" } # Sprites.PALETTE keys
const KEEPER_TOP := 10.0 # the keeper's sprite starts this far above its position (Painter.BODY)
## The bar over a struck enemy: as wide as its body (BAR_WIDTH: least, most), BAR_HIGH pixels of health in a ring of
## k, BAR_GAP above its picture; it shows while the enemy lives hurt, until BAR_STEPS after its last hurt. A boss has
## its own big bar (the HUD), and one that one blow fells never shows one.
const BAR_STEPS := 150
const BAR_WIDTH := [8, 16]
const BAR_HIGH := 2.0
const BAR_GAP := 2.0
const BAR_FILL := "i" # the bosses' bars' colour
const BAR_BACK := "K"

var shown := true # whether numbers rise at all (the "피해 숫자" setting, src/records.gd); the bars show either way
var live: Array = [] # the pool: { on, pos (its bottom middle when it starts), text, kind, age }
var _turn := 0 # where the next number goes in the pool and which NUDGE it takes
var _world = null # the world last seen, and its steps then: anything else and nothing is told
var _steps := -1
var _hp := 0 # the keeper's hp after the last step
var _hurt := {} # enemy -> [its hp, the step it last changed]: the struck ones still living
var _tops := {} # enemy kind -> how far above its position its picture starts
static var _pictures := {} # "<n or b><text>" -> its picture


func _init() -> void:
	for i in MOST:
		live.append({ "on": false, "pos": Vector2.ZERO, "text": "", "kind": "hit", "age": 0 })


## Call once after each world.step(): a number for each blow the step told of and for the keeper's hp, if it moved;
## the struck enemies' bars kept up to date; the numbers already up grow older.
func step(w) -> void:
	var fresh: bool = w != _world or w.steps != _steps + 1 # a new run, or a jump (begin_at): nothing to tell
	_world = w
	_steps = w.steps
	for n in live:
		if n.on:
			n.age += 1
			n.on = n.age < STEPS
	if fresh:
		_hurt = {}
		for n in live:
			n.on = false
	elif shown:
		for ev in w.events:
			if (ev.kind == "hit" or ev.kind == "kill") and ev.get("dmg", 0) > 0:
				add(ev.pos + Vector2(0.0, -top(ev.enemy) - GAP), str(ev.dmg), "big" if ev.get("big", false) else "hit")
		var change: int = w.player.hp - _hp
		if change != 0:
			add(w.player.pos + Vector2(0.0, -KEEPER_TOP - GAP), ("+%d" if change > 0 else "%d") % change, "heal" if change > 0 else "hurt")
	_hp = w.player.hp
	var still := {}
	for e in w.enemies:
		if e.dead or e.hp >= e.full_hp or e.decoy or e.T.get("boss", false):
			continue
		var was: Array = _hurt.get(e, [])
		still[e] = was if not was.is_empty() and was[0] == e.hp else [e.hp, _steps]
	_hurt = still


## Puts a number up at at (its bottom middle), taking the place of the oldest when MOST are up. Where it would cover
## or touch one already up (two blows on one spot, two enemies on top of each other), it starts just above that one
## (over at most STACK_MOST of them), so each reads on its own.
func add(at: Vector2, text: String, kind: String) -> void:
	var n: Dictionary = live[_turn % MOST]
	n.on = false
	var pos: Vector2 = at + Vector2(NUDGE[_turn % NUDGE.size()], 0.0)
	var size: Vector2 = picture(text, kind == "big").get_size()
	for i in STACK_MOST:
		var under = null
		for o in live:
			if o.on and rect(o).intersects(Rect2(pos - Vector2(size.x / 2.0, size.y), size).grow(1.0)):
				under = o
				break
		if under == null:
			break
		pos.y = rect(under).position.y - 1.0
	n.on = true
	n.pos = pos
	n.text = text
	n.kind = kind
	n.age = 0
	_turn += 1


## Where a number up is drawn now: it rises, slowing, for RISE_STEPS, then stays where it got to.
func rect(n: Dictionary) -> Rect2:
	var size: Vector2 = picture(n.text, n.kind == "big").get_size()
	var k: float = minf(1.0, float(n.age) / RISE_STEPS)
	var rise: float = RISE * (1.0 - (1.0 - k) * (1.0 - k))
	return Rect2((n.pos - Vector2(size.x / 2.0, size.y + rise)).round(), size)


## How many numbers are up.
func count() -> int:
	return live.filter(func(n): return n.on).size()


## How far above an enemy's position its picture starts: the first row of its first frame with anything in it.
func top(kind: String) -> float:
	if not _tops.has(kind):
		var grid: Array = Sprites.rows(kind + "_a")
		var first := 0
		while first < grid.size() - 1 and grid[first].replace(".", "") == "":
			first += 1
		_tops[kind] = Looks.enemy(kind).anchor.y - first
	return _tops[kind]


## Whether e's bar shows now: it lives, hurt, and was hurt within BAR_STEPS.
func bar_shows(e) -> bool:
	return _hurt.has(e) and _steps - _hurt[e][1] <= BAR_STEPS


## Where e's bar is drawn: its health's full width over its picture.
func bar_rect(e) -> Rect2:
	var width: float = clampf(roundf(e.T.radius * 2.0), BAR_WIDTH[0], BAR_WIDTH[1])
	var bottom: float = e.pos.y - top(e.kind) - BAR_GAP - 1.0 # under the bar's ring
	return Rect2(Vector2(roundf(e.pos.x - width / 2.0), roundf(bottom - BAR_HIGH)), Vector2(width, BAR_HIGH))


## The bars, then the numbers over them.
func paint(c: CanvasItem, w) -> void:
	for e in w.enemies:
		if not bar_shows(e):
			continue
		var r := bar_rect(e)
		c.draw_rect(r.grow(1.0), Sprites.PALETTE["k"])
		c.draw_rect(r, Sprites.PALETTE[BAR_BACK])
		c.draw_rect(Rect2(r.position, Vector2(ceilf(r.size.x * float(e.hp) / e.full_hp), r.size.y)), Sprites.PALETTE[BAR_FILL])
	if not shown:
		return
	for n in live:
		if not n.on:
			continue
		var alpha: float = 1.0 if n.age < FADE_FROM else 1.0 - float(n.age - FADE_FROM) / (STEPS - FADE_FROM)
		c.draw_texture(picture(n.text, n.kind == "big"), rect(n).position, Color(Sprites.PALETTE[COLOURS[n.kind]], alpha))


## A number's picture: its digits (and sign) side by side a pixel apart, white, in a ring of k a pixel wide all round
## (corners too, as the HUD's words are ringed). Made once for each text, into the sprites' atlas.
static func picture(text: String, big := false) -> Texture2D:
	var key := ("b" if big else "n") + text
	if not _pictures.has(key):
		var glyphs := []
		var width := 0
		for ch in text:
			var grid: Array = Sprites.rows(("numb_" if big else "num_") + { "+": "plus", "-": "minus" }.get(ch, ch))
			glyphs.append(grid)
			width += grid[0].length() + 1
		var high: int = glyphs[0].size()
		var img := Image.create_empty(width + 1, high + 2, false, Image.FORMAT_RGBA8)
		var ink := []
		var x := 1
		for grid in glyphs:
			for gy in grid.size():
				for gx in grid[gy].length():
					if grid[gy][gx] != ".":
						ink.append(Vector2i(x + gx, 1 + gy))
			x += grid[0].length() + 1
		for p in ink:
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					img.set_pixelv(p + Vector2i(dx, dy), Sprites.PALETTE["k"])
		for p in ink:
			img.set_pixelv(p, Color.WHITE)
		var id := "#num/" + key
		Sprites.pack({ id: img })
		_pictures[key] = Sprites.picture(id)
	return _pictures[key]
