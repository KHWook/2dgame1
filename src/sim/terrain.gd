## The ground a journey's region is laid out on (Config.TERRAIN): where the torch stands, and what blocks the way.
## At the start of a run one of the region's layouts is drawn from the run's seed and laid out from it: a glade, the
## forest's edge where the logs grow or a broken ridge; scattered pools, a river with fords or an isle of mud in the
## swamp; rubble and pillars, a colonnade or a broken court in the ruins. The heart is a climb up the castle road
## (src/sim/climb.gd). Every obstacle is a wall (World.walls, with what it is in World.looks): the keeper and what
## walks cannot pass it and go round it (src/sim/realm.gd's push_out, detour), what flies goes over it. The classic
## endless is laid out as it always was, and nothing here draws from the world's rng for it. A region's endless is
## laid out as its journey is, but the heart's: every night of it is in the throne room (World.throne), the one-screen
## field with the torch at TORCH.pos, no road and no walls. Pure data (S1).
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Climb := preload("res://src/sim/climb.gd")
const TR := Config.TERRAIN


## Lays the world's ground out for its region: torch, field, arena, map, walls and their looks, bogs, the grove, the
## keeper next to the torch. Endless: the one-screen field as it always was, no walls, no bogs.
static func lay(w) -> void:
	w.walls = []
	w.looks = []
	w.bogs = []
	w.torch = Config.TORCH.pos
	w.field = Config.FIELD
	w.arena = Config.FIELD
	w.map_size = Config.VIEW
	w.layout = ""
	w.grove = null
	w.climb = {}
	w.travel = false
	w.throne = false
	if w.R.is_empty():
		return
	if w.R.get("climb", false) and w.endless:
		w.throne = true # the field as it is: the throne room's
	elif w.R.get("climb", false):
		Climb.lay(w)
	else:
		var rows: Array = TR.layouts.get(w.region, [])
		if not rows.is_empty():
			_layout(w, rows[w.rng.index(rows.size())])
	w.player.pos = w.torch + TR.start


## Where the keeper starts a night at the torch (World.begin_at): beside it.
static func settle(w) -> void:
	if not w.climb.is_empty():
		Climb.settle(w, w.night)
	w.player.pos = w.torch + TR.start


static func _layout(w, row: Dictionary) -> void:
	w.layout = row.id
	var j: Vector2 = row.jitter
	w.torch = (row.torch + Vector2(w.rng.range_f(-j.x, j.x), w.rng.range_f(-j.y, j.y))).round()
	if row.has("grove"):
		w.grove = row.grove
	if row.has("line"):
		_line(w, row.line)
	if row.has("court"):
		_court(w, row.court)
	if row.has("colonnade"):
		_colonnade(w, row.colonnade)
	if row.has("ring"):
		_ring(w, row.ring)
	if row.has("bog"):
		_bogs(w, row.bog)
	if row.has("rubble"):
		_rubble(w, row.rubble)
	if row.has("grove_scatter"):
		_scatter(w, row.grove_scatter, row.grove)
	if row.has("scatter"):
		var open: Rect2 = w.field
		if row.has("grove"): # the rest is scattered outside the forest's edge
			open = Rect2(w.field.position, Vector2(w.grove.position.x - w.field.position.x, w.field.size.y))
		_scatter(w, row.scatter, open)


## A wall of a kind: its rect (or, for one with parts, each part's from the rect's top-left), with its look. The
## first part carries the look; the rest are "" (the painter draws the whole kind once, at the first).
static func add(w, kind: String, r: Rect2) -> void:
	var parts: Array = TR.kinds.get(kind, {}).get("parts", [])
	if parts.is_empty():
		w.walls.append(r)
		w.looks.append(kind)
		return
	for i in parts.size():
		w.walls.append(Rect2(r.position + parts[i].position, parts[i].size))
		w.looks.append(kind if i == 0 else "")


## The size of one of kind, turned the other way round half the time when it may lie either way.
static func size_of(w, kind: String) -> Vector2:
	var row: Dictionary = TR.kinds[kind]
	var size: Vector2 = row.size
	if row.get("turn", false) and w.rng.chance(0.5):
		size = Vector2(size.y, size.x)
	return size


## How far a point is from a rect's nearest edge (0 inside it).
static func gap(r: Rect2, p: Vector2) -> float:
	return p.distance_to(p.clamp(r.position, r.end))


## Whether a rect may be laid: inside within, keep_away from the torch, apart from every wall, off every bog.
static func fits(w, r: Rect2, within: Rect2, keep_away: float = TR.keep_away, apart: float = TR.apart) -> bool:
	if not within.encloses(r) or gap(r, w.torch) < keep_away:
		return false
	for o in w.walls:
		if o.grow(apart).intersects(r):
			return false
	for b in w.bogs:
		if gap(r, b.pos) < b.radius + apart * 0.5:
			return false
	return true


## count of each kind, each at a random spot in within (less TR.edge) where fits() lets it lie; one that finds none
## in TR.tries is left out.
static func _scatter(w, counts: Dictionary, within: Rect2) -> void:
	var f: Rect2 = within.intersection(w.field).grow(-TR.edge)
	for kind in counts:
		for i in counts[kind]:
			var size := size_of(w, kind)
			for t in TR.tries:
				var at := Vector2(w.rng.range_f(f.position.x, f.end.x - size.x), w.rng.range_f(f.position.y, f.end.y - size.y)).round()
				if fits(w, Rect2(at, size), f):
					add(w, kind, Rect2(at, size))
					break


## A broken line across the field: one kind, width wide, at x (or y) moved by up to sway, with gaps gaps of gap
## each, one in each equal share of the way. Its ends run past the field's edge so nothing slips round them. With
## near_side, most of the wood falls on the torch's side of it (World.grove).
static func _line(w, L: Dictionary) -> void:
	var down: bool = L.has("x") # a line from top to bottom
	var at: float = (L.x if down else L.y) + w.rng.range_f(-L.sway, L.sway)
	var lo: float = w.field.position.y if down else w.field.position.x
	var hi: float = w.field.end.y if down else w.field.end.x
	var share: float = (hi - lo) / L.gaps
	var cuts := [lo - 40.0]
	for i in L.gaps:
		var mid: float = lo + share * i + w.rng.range_f(L.gap, share - L.gap)
		cuts.append(mid - L.gap / 2.0)
		cuts.append(mid + L.gap / 2.0)
	cuts.append(hi + 40.0)
	if L.get("near_side", false): # most of the wood falls on the torch's side of it
		var f: Rect2 = w.field
		if down:
			w.grove = Rect2(f.position, Vector2(at - L.width / 2.0 - f.position.x, f.size.y)) if w.torch.x < at else Rect2(Vector2(at + L.width / 2.0, f.position.y), Vector2(f.end.x - at - L.width / 2.0, f.size.y))
		else:
			w.grove = Rect2(f.position, Vector2(f.size.x, at - L.width / 2.0 - f.position.y)) if w.torch.y < at else Rect2(Vector2(f.position.x, at + L.width / 2.0), Vector2(f.size.x, f.end.y - at - L.width / 2.0))
	for i in range(0, cuts.size(), 2):
		var a: float = cuts[i]
		var b: float = cuts[i + 1]
		if b - a < 4.0:
			continue
		var r := Rect2(at - L.width / 2.0, a, L.width, b - a) if down else Rect2(a, at - L.width / 2.0, b - a, L.width)
		w.walls.append(r.abs())
		w.looks.append(L.kind)


## Rubble walls round the torch, its half size off it each way, each side broken by a gate in its middle and open at
## the corners wide enough to walk round (separate walls, so what walks goes round each one by its corners).
static func _court(w, C: Dictionary) -> void:
	var c: Vector2 = w.torch
	var h: Vector2 = C.half
	var g: float = C.gate / 2.0
	var k: float = C.corner / 2.0
	var t: float = C.width
	for y in [c.y - h.y - t / 2.0, c.y + h.y - t / 2.0]:
		w.walls.append(Rect2(c.x - h.x + k, y, h.x - k - g, t))
		w.looks.append("rubble")
		w.walls.append(Rect2(c.x + g, y, h.x - k - g, t))
		w.looks.append("rubble")
	for x in [c.x - h.x - t / 2.0, c.x + h.x - t / 2.0]:
		w.walls.append(Rect2(x, c.y - h.y + k, t, h.y - k - g))
		w.looks.append("rubble")
		w.walls.append(Rect2(x, c.y + g, t, h.y - k - g))
		w.looks.append("rubble")


## Pillars in rows (each rows' y off the torch), from from to to every step along x, none within skip of the torch's x.
static func _colonnade(w, C: Dictionary) -> void:
	var size: Vector2 = TR.kinds.pillar.size
	for dy in C.rows:
		var x: float = C.from
		while x <= C.to:
			if absf(x - w.torch.x) > C.skip:
				var at := Vector2(x + w.rng.range_f(-4.0, 4.0), w.torch.y + dy) - size / 2.0
				add(w, "pillar", Rect2(at.round(), size))
			x += C.step


## Mud pools in a ring round the torch, at from it, open of them left out so the ring can be walked out of.
static func _ring(w, C: Dictionary) -> void:
	var skip := []
	while skip.size() < C.open:
		var i: int = w.rng.index(C.count)
		if not skip.has(i):
			skip.append(i)
	var turn: float = w.rng.next() * TAU
	for i in C.count:
		var r: float = w.rng.range_f(C.radius[0], C.radius[1])
		if skip.has(i):
			continue
		var p: Vector2 = (w.torch + Vector2.from_angle(turn + TAU * i / C.count) * C.at).round()
		w.bogs.append({ "pos": p, "radius": r })


## Mud pools (as REGIONS' bog): count round patches, each wholly on the field, keep_away from the torch, apart from
## the other pools and off every wall; one that finds no spot in tries is left out.
static func _bogs(w, B: Dictionary) -> void:
	var apart: float = w.R.get("bog", {}).get("apart", 6.0)
	var tries: int = w.R.get("bog", {}).get("tries", 20)
	for i in B.count:
		var r: float = w.rng.range_f(B.radius[0], B.radius[1])
		var f: Rect2 = w.field.grow(-r)
		for t in tries:
			var p := Vector2(w.rng.range_f(f.position.x, f.end.x), w.rng.range_f(f.position.y, f.end.y)).round()
			if p.distance_to(w.torch) - r >= B.keep_away and w.bogs.all(func(o): return p.distance_to(o.pos) - o.radius - r >= apart) and w.walls.all(func(o): return gap(o, p) >= r + apart):
				w.bogs.append({ "pos": p, "radius": r })
				break


## The ruins' broken walls (REGIONS.ruins.rubble): count of them, each one of its sizes either way round, wholly on
## the field edge in from it, keep_away from the torch and apart from every other wall.
static func _rubble(w, count: int) -> void:
	var B: Dictionary = Config.REGIONS.ruins.rubble
	var f: Rect2 = w.field.grow(-B.edge)
	for i in count:
		var size: Vector2 = B.sizes[w.rng.index(B.sizes.size())]
		if w.rng.chance(0.5):
			size = Vector2(size.y, size.x)
		for t in B.tries:
			var at := Vector2(w.rng.range_f(f.position.x, f.end.x - size.x), w.rng.range_f(f.position.y, f.end.y - size.y)).round()
			if fits(w, Rect2(at, size), f, B.keep_away, B.apart):
				w.walls.append(Rect2(at, size))
				w.looks.append("rubble")
				break
