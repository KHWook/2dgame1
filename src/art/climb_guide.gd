## The heart's climb at dawn shown on the road itself (src/sim/climb.gd): while the keeper carries the torch up to the
## next outpost, a dotted way runs from the keeper along the road's points to the next stand, marching toward it;
## round that stand the ring of where the torch is set down (Config.CLIMB.reach: inside it, or past the stand's line
## up the road, the night begins there) pulses out, and a bobbing arrow stands over it. The words that go with it
## (the stand's name, "다 왔다" close by, "횃불을 들었다" for a moment as it sets out) are src/ui.gd's Label, placed by label().
## Drawn in the world's pixels on the layer the night does not shade (src/art/painter.gd's paint_overlay), so it
## scrolls with the road; whole pixels only (A8: Pixels' rings, squares of pixels, the arrow a sprite with its
## outline). Reads the world, never writes to it (D4).
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Sprites := preload("res://src/art/sprites.gd")
const Pixels := preload("res://src/art/pixels.gd")
const C := Config.CLIMB

const COLOUR := "Y" # the way, the ring and the arrow's tint: the same yellow as the arrow on the view's edge
const SHADE := "k" # the pixel row under each dot, so the way reads on the pale road
const DOT := 2 # a dot's side, in pixels
const DOT_GAP := 8 # pixels along the way from one dot to the next
const DOT_MARCH := 4 # steps for the dots to move on a pixel toward the stand
const DOT_FROM := 10.0 # pixels past the keeper before the first dot (not under its feet)
const RING_DASHES := 20
const RING_TURN := 0.6 # radians a second the ring of dashes turns
const PULSE_STEPS := 45 # steps a ripple takes to run out from the stand to the ring
const ARROW := "coach_arrow" # the arrow over the stand: the step guide's, pointing down
const ARROW_ABOVE := 12.0 # pixels from the stand up to the arrow's tip
const ARROW_BOB := 2.0
const ARROW_BOB_STEPS := 20
const NEAR := 70.0 # within this of the stand the words say it is close: "다 왔다"
const SET_OUT := 3.0 # seconds from setting out the words over the keeper say the torch is in hand (src/ui.gd counts)
const WORD_GAP := 2.0 # pixels between the arrow (or the keeper's head) and the words over it
const UNDER := 8.0 # pixels below the feet (or the stand) the words go when they cannot go over
const KEEPER_HEAD := 20.0 # pixels from the keeper's feet up past its head and the flame it carries
const WORD_STAND := "초소"
const WORD_NEAR := "다 왔다"
const WORD_SET_OUT := "횃불을 들었다"


## Whether the climb's guide is up: on the road at dawn, the keeper standing.
static func up(w) -> bool:
	return w.travel and not w.climb.is_empty() and w.climb.leg >= 0 and not w.player.dead


## The stand the keeper is carrying the torch to.
static func stand(w) -> Vector2:
	return w.climb.stands[w.climb.leg + 1]


## The way on from the keeper: its place, the points of the leg's way still above it (as Climb.heading takes them,
## one after another), and the stand.
static func way(w) -> Array:
	var from: Vector2 = w.player.pos
	var out := [from]
	for p in w.climb.legs[w.climb.leg]:
		if p.y < out[-1].y - 6.0 and p != stand(w):
			out.append(p)
	out.append(stand(w))
	return out


## The dots of the way, as their top-left pixels: every DOT_GAP pixels along it from DOT_FROM past the keeper, moved
## on by march pixels, stopping at the ring round the stand.
static func dots(way: Array, march: int) -> Array:
	var out := []
	var length := 0.0
	for i in way.size() - 1:
		length += way[i].distance_to(way[i + 1])
	var last := length - C.reach
	var to := DOT_FROM + float(posmod(march, DOT_GAP)) # how far along the way the next dot is
	var along := 0.0
	var i := 0
	while to <= last and i < way.size() - 1:
		var d: float = way[i].distance_to(way[i + 1])
		if to > along + d:
			along += d
			i += 1
			continue
		var p: Vector2 = way[i].lerp(way[i + 1], (to - along) / maxf(d, 0.001))
		out.append((p - Vector2(DOT, DOT) / 2.0).round())
		to += DOT_GAP
	return out


## The way, the ring and the arrow, in the world's pixels (the canvas carries the camera).
static func paint(c: CanvasItem, w) -> void:
	if not up(w):
		return
	var yellow: Color = Sprites.PALETTE[COLOUR]
	var dark := Color(Sprites.PALETTE[SHADE], 0.5)
	for d in dots(way(w), w.steps / DOT_MARCH):
		c.draw_rect(Rect2(d + Vector2(0.0, DOT), Vector2(DOT, 1.0)), dark)
		c.draw_rect(Rect2(d, Vector2(DOT, DOT)), yellow)
	var s := stand(w)
	var t: float = w.steps * Config.STEP
	Pixels.dashed_ring(c, s, C.reach, Color(yellow, 0.85), RING_DASHES, t * RING_TURN)
	var k := float(w.steps % PULSE_STEPS) / PULSE_STEPS # a ripple runs out from the stand to the ring, fading
	Pixels.ring(c, s, lerpf(4.0, C.reach - 2.0, k), Color(yellow, 0.7 * (1.0 - k)), 1, k > 0.5)
	var arrow := Sprites.texture(ARROW)
	c.draw_texture(arrow, arrow_at(w), yellow.lerp(Color.WHITE, 0.6))


## The arrow over the stand's top-left, bobbing.
static func arrow_at(w) -> Vector2:
	var arrow := Sprites.texture(ARROW)
	var bob := -ARROW_BOB if (w.steps / ARROW_BOB_STEPS) % 2 == 0 else 0.0
	return (stand(w) - Vector2(arrow.get_width() / 2.0, ARROW_ABOVE + arrow.get_height() - bob)).round()


## The words of the guide and the world's point their bottom middle sits on: just set out (fresh: the ui's count of
## SET_OUT seconds since dawn), the torch in hand over the keeper, wherever dawn found it (the torch leaves its stand
## for the keeper's shoulder at once); close to the stand, "다 왔다" over the arrow; else the stand's name over it. under: how far
## down from that point the words' top goes when the HUD is over it (below the keeper's feet or the stand). {} when
## the guide is not up.
static func words(w, fresh := false) -> Dictionary:
	if not up(w):
		return {}
	var p: Vector2 = w.player.pos
	if fresh:
		return { "text": WORD_SET_OUT, "at": p - Vector2(0.0, KEEPER_HEAD + WORD_GAP), "under": KEEPER_HEAD + UNDER }
	var top := Vector2(stand(w).x, arrow_at(w).y - WORD_GAP)
	return { "text": WORD_NEAR if p.distance_to(stand(w)) < NEAR else WORD_STAND, "at": top, "under": stand(w).y + UNDER - top.y }


## Where the words' box goes on the view (cam: the view's top-left in the world), size big: centred over its point,
## kept on the view; under its stand (or the keeper's feet: under pixels down from the point) when over it would be
## off the top of the view or on one of the rects to keep clear of (the HUD's panels and the hint); null when there is
## no room either way, or its thing is off the view (the arrow on the view's edge points the way then).
static func place(at: Vector2, size: Vector2, cam: Vector2, view: Vector2, clear: Array, under := 0.0):
	var p := at - cam
	if p.x < 0.0 or p.x > view.x or p.y + under < 0.0 or p.y > view.y:
		return null
	var lo := Vector2(2.0, 2.0)
	var hi := view - size - Vector2(2.0, 2.0)
	var r := Rect2((p - Vector2(size.x / 2.0, size.y)).round(), size)
	r.position.x = clampf(r.position.x, lo.x, hi.x)
	if r.position.y < lo.y or clear.any(func(o): return o.intersects(r)):
		r.position.y = roundf(p.y + under)
		if r.position.y > hi.y or clear.any(func(o): return o.intersects(r)):
			return null
	return r.position
