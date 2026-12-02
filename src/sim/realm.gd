## What the last two regions of the journey add to the world, kept out of world.gd: the ruins' rubble (walls that
## block what walks), the archers' arrows, and the heart's finale (the torch swallowed, the keeper's lantern, the
## braziers, the embers a blow on the night lord spills). Static functions over the world; the world holds the state
## (World.walls, arrows, dark, lantern, braziers, glows). Pure data, like the rest of the simulation (S1).
## Nothing here runs in endless, the forest or the swamp: every caller asks first whether there is anything to do.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const T := Config.TORCH


## How far a point is from a rect's nearest edge (0 inside it).
static func _rect_gap(r: Rect2, p: Vector2) -> float:
	return p.distance_to(p.clamp(r.position, r.end))


## Whether a body of radius r at p overlaps a wall.
static func in_wall(walls: Array, p: Vector2, r: float) -> bool:
	for wall in walls:
		if wall.has_point(p) or _rect_gap(wall, p) < r:
			return true
	return false


## A body of radius r at p, put back outside every wall it overlaps: out along the nearest way, so a body walking
## into a wall's face slides along it.
static func push_out(walls: Array, p: Vector2, r: float) -> Vector2:
	for wall in walls:
		var near: Vector2 = p.clamp(wall.position, wall.end)
		var d: float = p.distance_to(near)
		if d >= r:
			continue
		if d > 0.0:
			p = near + (p - near) / d * r
		else: # its middle is inside: out through the nearest side
			var left: float = p.x - wall.position.x
			var right: float = wall.end.x - p.x
			var up: float = p.y - wall.position.y
			var down: float = wall.end.y - p.y
			var least: float = minf(minf(left, right), minf(up, down))
			if least == left:
				p.x = wall.position.x - r
			elif least == right:
				p.x = wall.end.x + r
			elif least == up:
				p.y = wall.position.y - r
			else:
				p.y = wall.end.y + r
	return p


## Whether the straight way from a to b passes through rect r (Liang-Barsky).
static func crosses(r: Rect2, a: Vector2, b: Vector2) -> bool:
	var t0 := 0.0
	var t1 := 1.0
	var d := b - a
	for axis in 2:
		for side in [[-d[axis], a[axis] - r.position[axis]], [d[axis], r.end[axis] - a[axis]]]:
			var p: float = side[0]
			var q: float = side[1]
			if p == 0.0:
				if q < 0.0:
					return false
			else:
				var t: float = q / p
				if p < 0.0:
					t0 = maxf(t0, t)
				else:
					t1 = minf(t1, t)
				if t0 > t1:
					return false
	return true


## Where something of radius r walking from from to to heads next: to itself when no wall stands in the way, else a
## corner of the first wall in the way (its body and RUBBLE.around past it) that it can walk to straight and does not
## stand on already, the one that makes the shorter way (one with the wall still between it and to counts as long;
## thorough, as the bot asks, one with another wall on the way to it as well). Never a corner past bounds (the field).
static func detour(walls: Array, from: Vector2, to: Vector2, r: float, bounds := Rect2(), thorough := false) -> Vector2:
	var best = null
	var best_t := INF
	for wall in walls:
		var grown: Rect2 = wall.grow(r)
		if not crosses(grown, from, to):
			continue
		var t: float = _rect_gap(grown, from)
		if t < best_t:
			best_t = t
			best = wall
	if best == null:
		return to
	var box: Rect2 = best.grow(r + Config.RUBBLE.around)
	var inner: Rect2 = best.grow(r + Config.RUBBLE.skin)
	var against: bool = inner.has_point(from) # pressed against it: any corner along its face will do
	var pick := to
	var length := INF
	for c in [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]:
		if from.distance_to(c) < Config.RUBBLE.there or (not against and crosses(inner, from, c)):
			continue # it stands there already, or cannot walk there straight
		if bounds.has_area() and not bounds.has_point(c):
			continue # past the field's edge: no way round there
		var l: float = from.distance_to(c) + c.distance_to(to)
		if crosses(inner, c, to):
			l += Config.FIELD.size.length() # from there the wall is still in the way: a corner further round is better
		if thorough: # the bot: a corner another wall stands in front of is long too (walkers do not look that far)
			for o in walls:
				if o != best and crosses(o.grow(r + Config.RUBBLE.skin), from, c):
					l += Config.FIELD.size.length()
					break
		if l < length:
			length = l
			pick = c
	return pick


## The archers' arrows fly straight along their lines; one is gone at the end of its line, at the field's edge or
## on a wall. One that touches the keeper hurts it; one that reaches the flame knocks its fuel out of the torch.
static func step_arrows(w) -> void:
	for a in w.arrows:
		var go: float = minf(a.speed * Config.STEP, a.left)
		a.pos += a.dir * go
		a.left -= go
		if not w.field.has_point(a.pos) or in_wall(w.high_walls(), a.pos, a.radius):
			a.left = 0.0
		elif a.pos.distance_to(w.player.pos) < a.radius + w.stats.radius and w.player.hurt(a.pos - a.dir):
			a.left = 0.0
			w.events.append({ "kind": "splat", "pos": a.pos, "hurt": true })
		elif not w.dark and not w.travel and w.fuel > 0.0 and a.pos.distance_to(w.torch) < T.reach:
			a.left = 0.0
			w.fuel -= a.fuel
			w.events.append({ "kind": "burned", "pos": a.pos, "enemy": "archer", "tier": 1 })
	w.arrows = w.arrows.filter(func(a): return a.left > 0.0)


## Cut by a blow: every arrow the blow under way reaches breaks.
static func cut_arrows(w) -> void:
	for a in w.arrows:
		if a.left > 0.0 and w.in_blow(a.pos, a.radius):
			a.left = 0.0
			w.events.append({ "kind": "splat", "pos": a.pos, "hurt": false })


## Whether tonight is the finale (the region's last night, and it has one; on its endless, each time that night comes
## round again: Config.REGION_ENDLESS).
static func finale_night(w) -> bool:
	return w.R.get("finale", false) and (w.last_night() or (w.endless and w.region_night() == w.R.nights))


## Dusk of a night: the braziers stand unlit on the finale's night, and there are none on any other.
static func dusk(w) -> void:
	w.dark = false
	w.braziers = []
	w.glows = []
	w.lit_ever = 0
	w.lantern = 1.0
	w.starve_t = 0.0
	if finale_night(w):
		for at in Config.FINALE.braziers:
			w.braziers.append({ "pos": at, "lit": 0.0 })


## The night lord swallows the torch: from now the night is dark and only the keeper's lantern, the braziers, its
## core and the embers light it.
static func swallow(w) -> void:
	w.dark = true
	w.fuel = 0.0
	w.lantern = 1.0
	w.events.append({ "kind": "swallowed", "pos": w.torch })


## The lord fell: the torch comes back out of it at its starting fuel, and the journey is won.
static func relight(w) -> void:
	w.dark = false
	w.fuel = maxf(T.start_fuel, w.fuel)
	w.finale_won = true
	w.events.append({ "kind": "relit", "pos": w.torch })


## The finale's stand-ins. With the torch swallowed, what the run holds for the torch would sit idle; instead each
## kind of it carries over onto the lantern or the braziers, one rule each (docs/DECISIONS.md has the table):
## - the torch's tank and burn (big_torch's fuel_bonus, slow_burn's burn_mult and tonight's omen, the camp's kindling):
##   the lantern lasts as much longer (lantern_time); the camp's banked embers: for their first seconds of every
##   night it burns at their mult (step_dark);
## - the torch's light (light_mult: bright, tonight's omen): the lantern's and the braziers' light grow as much
##   (lantern_radius, brazier_radius); the mage's hand lamp: the lantern's light grows by half its reach;
## - a log's fuel (log_bonus: big_logs, the woodcutter's dry wood, gear): a drain wave dims a brazier as much less
##   as the log would have fed the torch more (drain_dim);
## - fuel put on the fire (the kindling filler, the woodcutter's ember axe): the lantern fills by the same share of
##   it as of the torch's tank (World._fill, World._kill);
## - the camp's near wood: logs fall nearer the brazier nearest them, not the torch (wood_anchor).
## The torch's ring, its sparks and what a log put on it does (by_torch) have no stand-in: they are not offered.


## How many seconds a full lantern lasts outside every ring: FINALE.lantern.time, longer by the torch's tank over its
## least (max_fuel), the camp's kindling share, and the burn's multiplier (burn_mult) taken off.
static func lantern_time(w) -> float:
	return Config.FINALE.lantern.time * w.max_fuel() / T.max_fuel * (1.0 + w.camp_value(w.meta, "kindling")) / w.mod("burn_mult", 1.0)


## How far the lantern lights round the keeper now: its share between radius[0] and radius[1] grown by the torch's
## light (light_mult), grow more for each brazier lit this night, and half the mage's hand lamp.
static func lantern_radius(w) -> float:
	var L: Dictionary = Config.FINALE.lantern
	return lerpf(L.radius[0], L.radius[1], clampf(w.lantern, 0.0, 1.0)) * w.mod("light_mult", 1.0) + L.grow * w.lit_ever + w.stats.get("lamp", 0.0) / 2.0


## How far a brazier lights round it: its ring at its strength, grown by the torch's light (light_mult); nothing unlit.
static func brazier_radius(w, b: Dictionary) -> float:
	return Config.FINALE.brazier.ring * b.lit * w.mod("light_mult", 1.0)


## How much of a lit brazier's strength a drain wave takes (REIGN.drain.dim): less by the share a log's bonus fuel
## (log_bonus) would have added to it on the torch.
static func drain_dim(w) -> float:
	return Config.REIGN.drain.dim * T.log_fuel / (T.log_fuel + w.mod("log_bonus", 0.0) + w.stats.get("log_bonus", 0.0))


## Where a log the camp's near wood pulls in falls toward: the torch, or on the finale's night the brazier nearest it.
static func wood_anchor(w, spot: Vector2) -> Vector2:
	var best: Vector2 = w.torch
	for i in w.braziers.size():
		if i == 0 or spot.distance_to(w.braziers[i].pos) < spot.distance_to(best):
			best = w.braziers[i].pos
	return best


## Whether a point is lit in the dark: in the lantern's light, a brazier's, the lord's core or a spilled ember's.
static func dark_lit(w, p: Vector2) -> bool:
	if p.distance_to(w.player.pos) <= lantern_radius(w):
		return true
	for b in w.braziers:
		if b.lit > 0.0 and p.distance_to(b.pos) <= brazier_radius(w, b):
			return true
	for g in w.glows:
		if p.distance_to(g.pos) <= Config.FINALE.glow.radius:
			return true
	for e in w.enemies:
		if e.T.get("final", false) and not e.dead and p.distance_to(e.pos) <= Config.FINALE.core:
			return true
	return false


## Whether a point is inside a lit brazier's ring.
static func in_ring(w, p: Vector2) -> bool:
	for b in w.braziers:
		if b.lit > 0.0 and p.distance_to(b.pos) <= brazier_radius(w, b):
			return true
	return false


## The dark's step: the lantern burns down over lantern_time (at the camp's banked mult early in the night, as the
## torch would; refilled inside a lit ring), an empty one starves the keeper of starve_hp every starve seconds,
## spilled embers fade.
static func step_dark(w) -> void:
	var L: Dictionary = Config.FINALE.lantern
	if in_ring(w, w.player.pos):
		w.lantern = minf(1.0, w.lantern + L.ring * Config.STEP)
	else:
		var banked: float = w.camp_row(w.meta, "banked").mult if w.camp_level(w.meta, "banked") > 0 and w.time < w.camp_value(w.meta, "banked") else 1.0
		w.lantern = maxf(0.0, w.lantern - Config.STEP / lantern_time(w) * banked)
	if w.lantern <= 0.0 and not w.player.dead:
		w.starve_t += Config.STEP
		if w.starve_t >= L.starve:
			w.starve_t = 0.0
			w.player.hp -= L.starve_hp
			w.events.append({ "kind": "starved", "pos": w.player.pos })
			if w.player.hp <= 0:
				w.player.dead = true
	else:
		w.starve_t = 0.0
	for g in w.glows:
		g.life -= Config.STEP
	w.glows = w.glows.filter(func(g): return g.life > 0.0)


## A blow landed on the lord at at: embers spill there (a glow for a while) and the lantern takes some up.
static func spill(w, at: Vector2) -> void:
	w.glows.append({ "pos": at, "life": Config.FINALE.glow.life })
	w.lantern = minf(1.0, w.lantern + Config.FINALE.lantern.hit)


## The keeper carrying logs into a brazier's reach: it is lit (or fed full again), the lantern filled, the logs gone,
## and the lord staggers. Whether a brazier took them.
static func feed_brazier(w) -> bool:
	var p = w.player
	for b in w.braziers:
		if p.pos.distance_to(b.pos) < Config.FINALE.brazier.reach + w.stats.radius:
			if b.lit <= 0.0:
				w.lit_ever += 1
			b.lit = 1.0
			w.lantern = 1.0
			p.held = 0
			p.carrying = false
			w.events.append({ "kind": "kindled", "pos": b.pos })
			for e in w.enemies:
				if e.T.get("final", false) and not e.dead:
					e.stagger(w, Config.FINALE.stagger)
			return true
	return false


## A drain wave or a snuff dims a lit brazier by share of full; at nothing it is out.
static func dim_brazier(w, b: Dictionary, share: float) -> void:
	b.lit = maxf(0.0, b.lit - share)
	if b.lit <= 0.0:
		w.events.append({ "kind": "faded", "pos": b.pos, "enemy": "night_lord" })
