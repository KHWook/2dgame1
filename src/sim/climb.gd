## The heart's climb up the castle road (Config.CLIMB): a map taller than the view. Each torch night is kept at an
## outpost (화톳불 초소) further up the road, the first at the foot in the ruined village, and the last night in the
## throne room through the castle gate, where the finale is as it always was (the throne room is the one-screen field,
## the torch at TORCH.pos). At each dawn the keeper carries the torch up the road to the next outpost (World.travel):
## no clock runs and nothing burns, a few foes wait on the way, logs (each goes into the carried torch) and a berry lie
## by the road, and a fissure across the road must be walked round. Coming to the next stand, the night begins there.
## The world holds the state (World.climb: stands, legs, leg); these are static functions over it. Pure data (S1).
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Enemy := preload("res://src/sim/enemy.gd")
const C := Config.CLIMB
const T := Config.TORCH
const ROAD_X := 240.0 # the road's middle where nothing moves it: the throne room's torch and the gate


## The whole climb from the run's seed: the stands (each outpost's, then the throne's), each leg's way up between
## two of them (through the gap of its block, through the gate for the last), the walls (gate, blocks, the village's
## houses, crystals and fissures off the road), and the first night at the first outpost.
static func lay(w) -> void:
	w.map_size = C.map
	var stands := []
	for y in C.outposts:
		stands.append(Vector2(roundf(ROAD_X + w.rng.range_f(-C.sway, C.sway)), y))
	stands.append(T.pos)
	var legs := []
	var gate: Dictionary = C.gate
	w.walls.append(Rect2(-40.0, gate.y, ROAD_X - gate.gap / 2.0 + 40.0, gate.depth))
	w.looks.append("rampart")
	w.walls.append(Rect2(ROAD_X + gate.gap / 2.0, gate.y, C.map.x + 40.0 - ROAD_X - gate.gap / 2.0, gate.depth))
	w.looks.append("rampart")
	for i in stands.size() - 1:
		var a: Vector2 = stands[i]
		var b: Vector2 = stands[i + 1]
		if i == stands.size() - 2: # up through the gate
			legs.append([Vector2(ROAD_X, gate.y + gate.depth + 22.0), Vector2(ROAD_X, gate.y - 22.0), b])
			continue
		var B: Dictionary = C.block
		var y: float = roundf((a.y + b.y) / 2.0)
		var left: bool = w.rng.chance(0.5) # which end of the block is open
		var open_x: float = w.field.position.x + B.open / 2.0 if left else w.field.end.x - B.open / 2.0
		var r := Rect2(w.field.position.x + B.open, y - B.depth / 2.0, C.map.x + 40.0 - B.open, B.depth) if left else Rect2(-40.0, y - B.depth / 2.0, C.map.x + 40.0 - B.open, B.depth)
		w.walls.append(r)
		w.looks.append(B.kind)
		legs.append([Vector2(open_x, y + B.depth + 18.0), Vector2(open_x, y - B.depth - 18.0), b])
	w.climb = { "stands": stands, "legs": legs, "leg": -1 }
	w.field = Rect2(Config.FIELD.position, C.map - Config.FIELD.position * 2.0)
	_village(w, stands[0])
	for i in stands.size() - 1:
		_off_road(w, i)
	settle(w, 1)


## Where tonight is played: at the stand of night n (the throne's on the last), the arena the field's size round it.
## The throne room's night is the one-screen field itself: its gate is shut behind the keeper.
static func settle(w, n: int) -> void:
	var stands: Array = w.climb.stands
	var k: int = clampi(n - 1, 0, stands.size() - 1)
	w.torch = stands[k]
	w.travel = false
	if k == stands.size() - 1:
		w.field = Config.FIELD
		w.arena = Config.FIELD
	else:
		w.field = Rect2(Config.FIELD.position, C.map - Config.FIELD.position * 2.0)
		w.arena = arena_at(stands[k])


## The arena round a stand: the one-screen field, moved so the stand is where TORCH.pos is on it.
static func arena_at(stand: Vector2) -> Rect2:
	return Rect2(Vector2(Config.FIELD.position.x, stand.y - (T.pos.y - Config.FIELD.position.y)), Config.FIELD.size)


## Dawn on the climb (World._dawn, the night already moved on): the keeper takes the torch up the leg to the next
## stand. Tonight's arena is the whole leg; what waits on it is put there now.
static func depart(w) -> void:
	var leg: int = w.night - 2
	var a: Vector2 = w.climb.stands[leg]
	var b: Vector2 = w.climb.stands[leg + 1]
	w.climb.leg = leg
	w.travel = true
	w.torch = w.player.pos
	var top: float = b.y - (T.pos.y - Config.FIELD.position.y)
	w.arena = Rect2(Config.FIELD.position.x, top, Config.FIELD.size.x, a.y + T.pos.y - Config.FIELD.position.y - top)
	var V: Dictionary = C.travel
	var way: Array = [a] + w.climb.legs[leg]
	for i in V.count[mini(leg, V.count.size() - 1)]:
		var at := _beside_road(w, way, w.rng.range_f(V.from, V.to), 30.0, 90.0)
		w.enemies.append(Enemy.new(w._who(V.kinds), at, w._tier()))
	for i in V.logs:
		w.logs.append(_beside_road(w, way, w.rng.range_f(V.from * 0.5, V.to), 8.0, 30.0))
	for i in V.berries:
		w.berries.append(_beside_road(w, way, w.rng.range_f(V.from, V.to), 8.0, 30.0))
	w.events.append({ "kind": "climb", "pos": a, "to": b })


## A travel step (World.step, while travel): the torch goes where the keeper carries it; at the next stand the night
## begins there: within reach of it (the ring src/art/climb_guide.gd draws round it), or anywhere past its line up
## the road, so a keeper who walks by it to one side has still come to it and cannot walk on up past it.
static func walk(w) -> void:
	w.torch = w.player.pos
	if arrived(w.player.pos, w.climb.stands[w.climb.leg + 1]):
		arrive(w)


## Whether a keeper at p has come to the stand: within reach of it, or level with it or above it.
static func arrived(p: Vector2, stand: Vector2) -> bool:
	return p.distance_to(stand) < C.reach or p.y <= stand.y


## At the next stand: what still followed is driven off by the fire, the torch set down, the night planned and offered
## as at any dusk. Wood and berries left outside the new arena are left behind.
static func arrive(w) -> void:
	for e in w.enemies + w.born:
		w.events.append({ "kind": "banished", "pos": e.pos, "dir": Vector2.UP, "enemy": e.kind, "tier": e.tier })
	w.enemies = []
	w.born = []
	w.schedule = []
	w.fresh_night()
	settle(w, w.night)
	w.logs = w.logs.filter(func(l): return w.arena.has_point(l))
	w.berries = w.berries.filter(func(b): return w.arena.has_point(b))
	w.events.append({ "kind": "arrived", "pos": w.torch })
	w.dusk()
	w.offer_now()


## Where the keeper heads next on the leg under way: the first point of its way still above it, else the stand.
static func heading(w, from: Vector2) -> Vector2:
	if w.climb.is_empty() or w.climb.leg < 0:
		return w.torch
	for p in w.climb.legs[w.climb.leg]:
		if p.y < from.y - 6.0:
			return p
	return w.climb.stands[w.climb.leg + 1]


## A spot at share of the way up a leg's way (its points from the stand below), off it by from near to far either
## side, on the field and off every wall.
static func _beside_road(w, way: Array, share: float, near: float, far: float) -> Vector2:
	var at := _along(way, share)
	var f: Rect2 = w.field.grow(-12.0)
	for t in 12:
		var off: float = w.rng.range_f(near, far) * (1.0 if w.rng.chance(0.5) else -1.0)
		var p: Vector2 = (at + Vector2(off, w.rng.range_f(-12.0, 12.0))).clamp(f.position, f.end)
		if w.walls.all(func(r): return gap(r, p) > 14.0):
			return p.round()
	return at.round()


## The point share of the way along a polyline, by length.
static func _along(way: Array, share: float) -> Vector2:
	var total := 0.0
	for i in way.size() - 1:
		total += way[i].distance_to(way[i + 1])
	var left: float = total * clampf(share, 0.0, 1.0)
	for i in way.size() - 1:
		var d: float = way[i].distance_to(way[i + 1])
		if left <= d:
			return way[i].lerp(way[i + 1], left / maxf(d, 0.001))
		left -= d
	return way[-1]


## How far a point is from the road (every leg's way from its stand), in pixels.
static func off_road(w, p: Vector2) -> float:
	var best := INF
	for i in w.climb.legs.size():
		var way: Array = [w.climb.stands[i]] + w.climb.legs[i]
		for j in way.size() - 1:
			best = minf(best, Geometry2D.get_closest_point_to_segment(p, way[j], way[j + 1]).distance_to(p))
	return best


static func gap(r: Rect2, p: Vector2) -> float:
	return p.distance_to(p.clamp(r.position, r.end))


## The ruined village round the foot: its houses' broken walls (rubble) in the first arena, clear of the torch and
## the road.
static func _village(w, stand: Vector2) -> void:
	var V: Dictionary = C.village
	var f: Rect2 = arena_at(stand).grow(-16.0)
	for i in V.count:
		var size: Vector2 = V.sizes[w.rng.index(V.sizes.size())]
		if w.rng.chance(0.5):
			size = Vector2(size.y, size.x)
		for t in 30:
			var at := Vector2(w.rng.range_f(f.position.x, f.end.x - size.x), w.rng.range_f(f.position.y, f.end.y - size.y)).round()
			var r := Rect2(at, size)
			if _clear(w, r, 50.0):
				w.walls.append(r)
				w.looks.append("rubble")
				break


## Crystals and fissures beside leg i (and round its stand), clear of the road, the stands and every other wall.
static func _off_road(w, i: int) -> void:
	var a: Vector2 = w.climb.stands[i]
	var b: Vector2 = w.climb.stands[i + 1]
	var f := Rect2(w.field.position.x + 10.0, b.y + 40.0, w.field.size.x - 20.0, a.y - b.y)
	if i == w.climb.legs.size() - 1:
		f = Rect2(w.field.position.x + 10.0, C.gate.y + C.gate.depth + 30.0, w.field.size.x - 20.0, a.y - C.gate.y)
	var kinds := []
	for n in C.crystals:
		kinds.append("crystal")
	for n in C.fissures:
		kinds.append("fissure")
	for kind in kinds:
		var size: Vector2 = Config.TERRAIN.kinds.crystal.size if kind == "crystal" else C.fissure[w.rng.index(C.fissure.size())]
		for t in 30:
			var at := Vector2(w.rng.range_f(f.position.x, f.end.x - size.x), w.rng.range_f(f.position.y, f.end.y - size.y)).round()
			var r := Rect2(at, size)
			if _clear(w, r, 46.0):
				w.walls.append(r)
				w.looks.append(kind)
				break


## Whether a rect stands clear: keep from every stand, off the road by its half width and a body more, apart from
## every wall.
static func _clear(w, r: Rect2, keep: float) -> bool:
	for s in w.climb.stands:
		if gap(r, s) < keep:
			return false
	for corner in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y), r.get_center()]:
		if off_road(w, corner) < C.road + 10.0:
			return false
	for o in w.walls:
		if o.grow(Config.TERRAIN.apart).intersects(r):
			return false
	return true
