## How the night lord's fight looks (src/sim/boss.gd): every pattern's mark on the ground, drawn at the very shapes
## that hurt (slam circles, the sweep's sector, the charge's band), the drain wave and the lit rings that are safe
## from it, the snuff's line to its brazier, the stars of a stagger; the lights of the dark (the lantern, the
## braziers, its core, its marks, spilled embers); and its bar across the top with the phases marked on it.
## Reads the world, never writes to it (D4). src/art/painter.gd calls it.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Sprites := preload("res://src/art/sprites.gd")
const Boss := preload("res://src/sim/boss.gd")
const Realm := preload("res://src/sim/realm.gd")
const R := Config.REIGN

const MARK := Color("#ff7a5c") # what is about to land: the same warm red as the other bosses' marks
const MARK_FILL := [0.08, 0.3] # how solid a mark's fill is: as it is drawn, as it lands
const MARK_EDGE := 0.85
const WAVE := Color("#9a7cff") # the drain wave, cold
const SAFE := Color("#ffd84a") # a lit ring while the wave gathers: stand here
const SNUFF := Color("#3a2c5a")
const SECTOR_STEPS := 18 # points along the sweep's arc
const ROUND := 8 # points on each round end of the charge's band
const BLINK_STEPS := 4
const STARS_AT := Vector2(-3.0, -40.0) # the stagger's stars, from its position
const BAR := Rect2(176.0, 46.0, 128.0, 5.0) # its bar along the top, under the clock's panel and right of the HUD's widest left panel; the ui writes its name above it (tools/touch_test.gd lays them out)
const BAR_COLOUR := "i"
const BAR_PANEL := Color(0.08, 0.06, 0.12, 0.62)
## Lights in the dark, as main.gd's ember lights take them: [middle, radius, energy].
const LANTERN_ENERGY := 1.0
const BRAZIER_ENERGY := 1.1
const CORE_ENERGY := 0.8
const MARK_LIGHT := 0.45
const GLOW_ENERGY := 0.9


## The lord on the field, or null.
static func lord(w):
	for e in w.enemies:
		if e.T.get("final", false) and not e.dead:
			return e
	return null


static func overlay(c: CanvasItem, w) -> void:
	var e = lord(w)
	if e == null:
		return
	var blink: bool = (w.steps / BLINK_STEPS) % 2 == 0
	var k := _progress(e)
	var fill := Color(MARK, lerpf(MARK_FILL[0], MARK_FILL[1], k))
	var edge := Color(MARK, MARK_EDGE if blink else MARK_EDGE * 0.6)
	if e.move in ["slam", "slam_sweep"]:
		for m in e.marks:
			c.draw_circle(m.round(), R.slam.radius, fill)
			c.draw_arc(m.round(), R.slam.radius, 0.0, TAU, 32, edge, 1.0)
	if e.move in ["sweep", "slam_sweep"]:
		var pts := sector(e)
		c.draw_colored_polygon(pts, fill)
		pts.append(pts[0])
		c.draw_polyline(pts, edge, 1.0)
	if e.move in ["charge_warn", "charge"]:
		var band := band(e)
		c.draw_colored_polygon(band, fill)
		band.append(band[0])
		c.draw_polyline(band, edge, 1.0)
	if e.move == "drain" or e.move == "wave":
		for b in w.braziers:
			if b.lit > 0.0:
				c.draw_arc(b.pos.round(), Realm.brazier_radius(w, b), 0.0, TAU, 32, Color(SAFE, 0.9 if blink else 0.5), 2.0)
		var r: float = e.wave_r if e.move == "wave" else e.T.radius + 4.0 + 8.0 * k
		c.draw_arc(e.pos.round(), r, 0.0, TAU, 64, Color(WAVE, 0.85), 3.0)
		c.draw_arc(e.pos.round(), maxf(1.0, r - 4.0), 0.0, TAU, 64, Color(WAVE, 0.35), 2.0)
	if e.move == "snuff" and e.target >= 0 and e.target < w.braziers.size():
		var to: Vector2 = w.braziers[e.target].pos
		c.draw_line(e.pos.round(), to.round(), Color(SNUFF, 0.9 if blink else 0.6), 3.0)
		c.draw_line(e.pos.round(), to.round(), Color(WAVE, 0.7), 1.0)
	if e.move == "stagger":
		c.draw_texture(Sprites.texture("dazed", (w.steps / 8) % 2 == 1), (e.pos + STARS_AT).round())


## How far a mark is toward landing, 0 drawn to 1 landing.
static func _progress(e) -> float:
	var whole := 1.0
	match e.move:
		"slam":
			whole = R.slam.warn[e.phase_n]
		"sweep", "slam_sweep":
			whole = R.sweep.warn[e.phase_n]
		"charge_warn":
			whole = R.charge.warn[e.phase_n]
		"drain":
			whole = R.drain.warn
		"snuff":
			whole = R.snuff.warn
		"charge", "wave":
			return 1.0
	return clampf(1.0 - e.move_t / whole, 0.0, 1.0)


## The sweep's marked sector as a polygon: from its middle out to the radius, half each side of its line. What it
## covers is Boss.sweep_hits' sector (the keeper's body touching it).
static func sector(e) -> PackedVector2Array:
	var pts := PackedVector2Array([e.pos])
	for i in SECTOR_STEPS + 1:
		var a: float = e.aim.angle() - R.sweep.half + 2.0 * R.sweep.half * i / SECTOR_STEPS
		pts.append(e.pos + Vector2.from_angle(a) * R.sweep.radius)
	return pts


## The charge's band: Boss.band_half() each side of its line from where it stands to its end, round at both ends.
static func band(e) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var h: float = Boss.band_half(e)
	var along: Vector2 = (e.move_to - e.pos).normalized() if e.move_to != e.pos else e.aim
	var base: float = along.angle()
	for i in ROUND + 1:
		pts.append(e.move_to + Vector2.from_angle(base - PI / 2.0 + PI * i / ROUND) * h)
	for i in ROUND + 1:
		pts.append(e.pos + Vector2.from_angle(base + PI / 2.0 + PI * i / ROUND) * h)
	return pts


## The lights of the dark, while the torch is swallowed.
static func lights(w) -> Array:
	if not w.dark:
		return []
	var out := [[w.player.pos, Realm.lantern_radius(w), LANTERN_ENERGY]]
	for b in w.braziers:
		if b.lit > 0.0:
			out.append([b.pos, Realm.brazier_radius(w, b), BRAZIER_ENERGY])
	var e = lord(w)
	if e != null:
		out.append([e.pos, Config.FINALE.core, CORE_ENERGY])
		for m in e.marks:
			out.append([m, R.slam.radius, MARK_LIGHT])
	for g in w.glows:
		out.append([g.pos, Config.FINALE.glow.radius, GLOW_ENERGY * g.life / Config.FINALE.glow.life])
	return out


## Its bar along the top: its hp, with the shares where its phases begin marked.
static func bar(c: CanvasItem, w) -> void:
	var e = lord(w)
	if e == null:
		return
	c.draw_rect(BAR.grow(2.0), BAR_PANEL)
	c.draw_rect(BAR.grow(1.0), Sprites.PALETTE["k"])
	c.draw_rect(BAR, Sprites.PALETTE["K"])
	c.draw_rect(Rect2(BAR.position, Vector2(ceilf(BAR.size.x * Boss.share(e)), BAR.size.y)), Sprites.PALETTE[BAR_COLOUR])
	for s in R.phases:
		c.draw_rect(Rect2(BAR.position + Vector2(roundf(BAR.size.x * s), -1.0), Vector2(1.0, BAR.size.y + 2.0)), Sprites.PALETTE["Y"])
