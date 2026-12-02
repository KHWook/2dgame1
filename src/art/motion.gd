## How the keeper's body moves, drawn: the weight of a blow is in the body and the weapon, not in the view (Juice
## shakes the field only for a boss's fall and the slime king's landing). Each pose is an offset of the whole keeper
## in whole pixels and a rise of its head: the sprite is drawn in two parts, the head over the body (HEAD_ROWS), and
## the head sinks into the shoulders (rise -1, -2: a crouch, a heavy landing) or lifts off them, the row under it
## drawn twice (rise 1: a stretch). Hand-placed in whole pixels, like the art (A8): no sprite is scaled.
## As shares of the swing (painter.gd's SWING_WIND, attack_hit_at, attack_hit_until), with STRIKE_STEPS of the blow
## landing as its hardest moment:
##   a sword's swing: wind up (crouch, two pixels back), go into it, strike (lunge LUNGE px, stretch), follow through,
##     recover (settle a pixel, then stand); a blow that flows on from the last of the combo winds up without
##     drawing back (it is already out); the combo's finisher (Config.COMBO heavy) crouches deep, lands sunk and
##     stays planted a pixel forward through its follow-through; its thrust draws back low and still, then lunges
##     all the way out and stays out while the blade is driven home;
##   a chop: rise under the raised axe (two pixels back, stretched), fall into it, land (lunge CHOP_LUNGE px, the head
##     sunk two pixels: the heaviest), stay down while it bites, recover;
##   a cast: gather (crouch, a pixel back), throw (CAST_LUNGE px ahead, stretched), the kick (a pixel back), recover.
## And outside a swing: a bob while walking, a sink under the logs at each step while carrying, a crumple as a hit
## knocks it back, a low lunge in a dash, and a hop as it falls (Effects.dead_steps).
## View only (D4): it reads the world (and how long Effects has seen the keeper down) and never writes to it.
extends RefCounted

const Config := preload("res://src/sim/config.gd")

const HEAD_ROWS := 10 # sprite rows of the head, over the body (the keepers' grids put the chin on row 9)
const RISE := [-2, 1] # how far the head may sink and lift
const LUNGE := 3 # pixels toward the blow as a blade strikes
const CAST_LUNGE := 2 # and as an ember leaves the hand
const CHOP_LUNGE := 3 # and as an axe comes down, its head sinking deepest: the heaviest blow
const MOST := 3 # no pose takes the keeper further than this off its place
const STRIKE_STEPS := 3 # steps of the blow landing that are its hardest moment
const SETTLE := 0.5 # the first share of the recovery, settling a pixel before it stands
const WALK_STEPS := 8 # as painter.gd's: steps per frame of the walk
const HURT_CRUMPLE := 0.5 # the first share of the knockback the keeper is crumpled
const DEATH_HOP := [2, 2, 1, 1, 0, 0] # pixels up, a step at a time, as the keeper falls
const DEATH_FLASH := 4 # steps the fallen keeper flashes white


## The keeper's pose right now: { at: offset in whole pixels, rise: of the head, load: offset of what it carries
## overhead }. painter: for its swing stages (painter.gd's _swing_share, _blow, _hold, _chopping, _swingless).
static func keeper(painter, w, dead_steps := 0) -> Dictionary:
	var p = w.player
	var face: Vector2 = p.face
	var at := Vector2.ZERO
	var rise := 0
	if p.dead:
		at = Vector2(0.0, -DEATH_HOP[mini(dead_steps, DEATH_HOP.size() - 1)])
	elif painter._swinging(w):
		var k: float = painter._swing_share(w)
		var blow: float = painter._blow(w)
		var hold: float = painter._hold(w)
		var since: float = (p.attack_t - w.stat("attack_hit_at")) / Config.STEP # steps since the blow started landing
		var strike: bool = since >= -0.001 and since < STRIKE_STEPS
		var pose: Array
		if painter._chopping(w):
			pose = _chop(k, blow, hold, strike)
		elif painter._swingless(w):
			pose = _cast(k, blow, strike)
		elif w.combo_blow().heavy:
			pose = _sweep(k, blow, hold, strike, painter.SWING_WIND)
		elif painter._thrusting(w):
			pose = _thrust(k, blow, hold, strike)
		else:
			pose = _swing(k, blow, hold, strike, painter.SWING_WIND, painter._flows_in(w))
		at = face * pose[0]
		rise = pose[1]
	elif p.hurt_t > 0.0:
		rise = -1 if p.hurt_t / p.P.hurt_time > 1.0 - HURT_CRUMPLE else 0
	elif p.dash_t > 0.0:
		at = p.dash_dir
		rise = -1
	elif p.vel.length() > 1.0:
		var beat: int = (w.steps / WALK_STEPS) % 4
		if p.carrying:
			rise = -1 if beat % 2 == 1 else 0 # the legs apart take the weight: the logs press the head down
		else:
			at = Vector2(0.0, -1.0 if beat % 2 == 0 else 0.0) # up as the legs pass, down as they part
	at = at.round()
	rise = clampi(rise, RISE[0], RISE[1])
	return { "at": at, "rise": rise, "load": at + Vector2(0.0, -rise) }


## A sword's swing (and a spin): [pixels toward the facing, rise].
static func _swing(k: float, blow: float, hold: float, strike: bool, wind: float, flowing := false) -> Array:
	if strike:
		return [LUNGE, 1]
	if k < wind:
		return [0, -1] if flowing else [-2, -1] # wound up: drawn back, crouched (still forward when it flows on)
	if k < blow:
		return [1, 0]
	if k < hold:
		return [1, 0]
	return [0, -1] if k < hold + (1.0 - hold) * SETTLE else [0, 0]


## The combo's finisher, a wide sweep: [pixels toward the facing, rise]. It gathers lower and longer, and lands with
## its weight down rather than stretched up, as a chop does.
static func _sweep(k: float, blow: float, hold: float, strike: bool, wind: float) -> Array:
	if strike:
		return [LUNGE, -1]
	if k < wind:
		return [-2, -2] # gathered: drawn back, sunk deep
	if k < blow:
		return [1, -1]
	if k < hold:
		return [2, -1] # planted through the follow-through
	return [1, -1] if k < hold + (1.0 - hold) * SETTLE else [0, 0]


## The combo's thrust: [pixels toward the facing, rise]. Coiled back until the blow, then the longest reach of the body.
static func _thrust(k: float, blow: float, hold: float, strike: bool) -> Array:
	if strike:
		return [LUNGE, 1]
	if k < blow:
		return [-2, -1] # coiled: drawn back, low
	if k < hold:
		return [LUNGE, 0] # stretched out behind the blade
	return [1, 0] if k < hold + (1.0 - hold) * SETTLE else [0, 0]


## A chop: [pixels toward the facing, rise]. The raise takes CHOP_RAISE (painter.gd) of the time to the blow.
static func _chop(k: float, blow: float, hold: float, strike: bool) -> Array:
	if strike:
		return [CHOP_LUNGE, -2]
	if k < blow * 0.72:
		return [-2, 1] # rocked back under the raised axe
	if k < blow:
		return [1, 0]
	if k < hold:
		return [2, -1] # down in it while the axe bites
	return [0, -1] if k < hold + (1.0 - hold) * SETTLE else [0, 0]


## A cast (the mage, bare-handed or with a staff): [pixels toward the facing, rise].
static func _cast(k: float, blow: float, strike: bool) -> Array:
	if strike:
		return [CAST_LUNGE, 1]
	if k < blow:
		return [-1, -1]
	if k < 0.4:
		return [-1, 0] # the kick of the ember leaving
	return [0, 0]


## Draws a keeper sprite at top-left at, its head risen by rise (the head over the body: HEAD_ROWS).
static func draw(c: CanvasItem, tex: Texture2D, at: Vector2, tint: Color, rise: int) -> void:
	if rise == 0:
		c.draw_texture(tex, at, tint)
		return
	var size := tex.get_size()
	var body := Rect2(0.0, HEAD_ROWS, size.x, size.y - HEAD_ROWS)
	c.draw_texture_rect_region(tex, Rect2(at + body.position, body.size), body, tint)
	if rise > 0: # the row under the head, drawn again in the gap the head leaves
		var neck := Rect2(0.0, HEAD_ROWS, size.x, 1.0)
		for i in rise:
			c.draw_texture_rect_region(tex, Rect2(at + Vector2(0.0, HEAD_ROWS - 1 - i), neck.size), neck, tint)
	var head := Rect2(0.0, 0.0, size.x, HEAD_ROWS)
	c.draw_texture_rect_region(tex, Rect2(at + Vector2(0.0, -rise), head.size), head, tint)
