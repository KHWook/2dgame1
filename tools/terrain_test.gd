## Rule scenes for the regions' ground and the heart's climb (src/sim/terrain.gd, climb.gd; R1): each layout is laid
## from the seed and leaves the torch reachable; every obstacle blocks the keeper and what walks, which go round it
## (the bot too), and what flies goes over it; arrows break on what stands and fly over water and fissures; the
## forest's edge grows most of the wood; the climb's outposts go up the road in order, each dawn carries the torch up
## to the next, the camera never shows past the map, enemies out of sight get an arrow on the view's edge, and the
## throne room is the one-screen field the finale was always fought on. tools/rules_test.gd runs it.
extends RefCounted

const World := preload("res://src/sim/world.gd")
const Enemy := preload("res://src/sim/enemy.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Realm := preload("res://src/sim/realm.gd")
const Terrain := preload("res://src/sim/terrain.gd")
const Climb := preload("res://src/sim/climb.gd")
const ClimbGuide := preload("res://src/art/climb_guide.gd")
const Bot := preload("res://src/bot.gd")
const Painter := preload("res://src/art/painter.gd")
const TerrainPainter := preload("res://src/art/terrain_painter.gd")
const Sprites := preload("res://src/art/sprites.gd")

const SEEDS := 12
const NEVER := 1.0e9
const CELL := 4.0 # the grid the reachability walk takes


static func run() -> Array:
	var out := []
	out.append_array(_layouts())
	out.append_array(_blocks())
	out.append_array(_bot_detours())
	out.append_array(_grove())
	out.append_array(_footprints())
	out.append_array(_outposts())
	out.append_array(_travel())
	out.append_array(_camera())
	out.append_array(_arrows())
	out.append_array(_bot_climbs())
	out.append_array(_walk_past())
	out.append_array(_climb_guide())
	return out


static func _expect(out: Array, what: String, got, want) -> void:
	if got != want:
		out.append("%s: got %s, want %s" % [what, got, want])


static func _quiet(w) -> void:
	w.offer = []
	w.phase = "night"
	w.next_spawn = NEVER
	w.next_wood = NEVER
	w.next_berry = NEVER
	w.bosses_due = []
	w.surges_due = []


## Every region's layouts: the same seed lays the same ground, the seeds between them lay every layout, nothing stands
## on or near the torch or where the keeper starts, and from the torch every edge of the field can be walked to by a
## body as big as the keeper. Endless lays nothing.
static func _layouts() -> Array:
	var out := []
	var plain = World.new(1)
	_expect(out, "endless has no walls, no bogs, no layout, the torch where it always was", [plain.walls, plain.bogs, plain.layout, plain.torch, plain.field, plain.map_size], [[], [], "", Config.TORCH.pos, Config.FIELD, Config.VIEW])
	for id in Config.TERRAIN.layouts:
		var seen := {}
		_expect(out, "%s: the same seed lays the same ground, whoever keeps the torch" % id, str([World.new(3, "knight", id).walls, World.new(3, "knight", id).bogs]), str([World.new(3, "mage", id).walls, World.new(3, "mage", id).bogs]))
		for sd in range(1, SEEDS + 1):
			var w = World.new(sd, "knight", id)
			seen[w.layout] = true
			_expect(out, "%s seed %d: one look for each wall" % [id, sd], w.looks.size(), w.walls.size())
			_expect(out, "%s seed %d: it has obstacles" % [id, sd], w.walls.size() >= 3, true)
			var near := []
			for r in w.walls:
				if Terrain.gap(r, w.torch) < Config.TERRAIN.keep_away - 1.0:
					near.append(r)
			_expect(out, "%s seed %d (%s): nothing stands within %d of the torch" % [id, sd, w.layout, Config.TERRAIN.keep_away], near, [])
			_expect(out, "%s seed %d: the keeper starts off every wall and the torch off every bog" % [id, sd], [Realm.in_wall(w.walls, w.player.pos, Config.PLAYER.radius), w.in_bog(w.torch)], [false, false])
			var shut := _unreachable(w)
			_expect(out, "%s seed %d (%s): every edge of the field can be walked to from the torch" % [id, sd, w.layout], shut, [])
		var want: Array = Config.TERRAIN.layouts[id].map(func(r): return r.id)
		want.sort()
		var got: Array = seen.keys()
		got.sort()
		_expect(out, "%s: the seeds lay every one of its layouts" % id, got, want)
	return out


## The edges of the field (each side's middle third) that a body of the keeper's size cannot reach from the torch.
static func _unreachable(w) -> Array:
	var f: Rect2 = w.arena
	var size := Vector2i((f.size / CELL).ceil())
	var free := PackedByteArray()
	free.resize(size.x * size.y)
	for y in size.y:
		for x in size.x:
			var p: Vector2 = f.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * CELL
			free[y * size.x + x] = 0 if Realm.in_wall(w.walls, p, Config.PLAYER.radius) else 1
	var start := Vector2i(((w.torch + Config.TERRAIN.start - f.position) / CELL).floor())
	var seen := PackedByteArray()
	seen.resize(size.x * size.y)
	var queue := [start]
	seen[start.y * size.x + start.x] = 1
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.x >= size.x or n.y >= size.y:
				continue
			var i: int = n.y * size.x + n.x
			if seen[i] == 0 and free[i] == 1:
				seen[i] = 1
				queue.append(n)
	var shut := []
	var sides := { "top": [], "bottom": [], "left": [], "right": [] }
	for x in range(size.x / 3, size.x * 2 / 3):
		sides.top.append(Vector2i(x, 0))
		sides.bottom.append(Vector2i(x, size.y - 1))
	for y in range(size.y / 3, size.y * 2 / 3):
		sides.left.append(Vector2i(0, y))
		sides.right.append(Vector2i(size.x - 1, y))
	for side in sides:
		if not sides[side].any(func(c): return seen[c.y * size.x + c.x] == 1):
			shut.append(side)
	return shut


## A night on one screen with nothing coming, the walls given (each with its look), the keeper at at.
static func _night(walls: Array, looks: Array, at: Vector2):
	var w = World.new(1)
	_quiet(w)
	w.walls = walls
	w.looks = looks
	w.player.pos = at
	w.player.invuln = NEVER
	return w


## Each kind of obstacle blocks the keeper walking into it and a slime walking to the torch (which goes round it and
## gets there), and a bat flies straight over it; an arrow breaks on one that stands and flies over water and a
## fissure.
static func _blocks() -> Array:
	var out := []
	var T: Vector2 = Config.TORCH.pos
	for look in Config.TERRAIN.kinds.keys() + TerrainPainter.PROCEDURAL:
		if look == "arch" or look == "rampart":
			continue # several parts, or only across the road: below and in the climb's scenes
		var size: Vector2 = Config.TERRAIN.kinds[look].size if Config.TERRAIN.kinds.has(look) else Vector2(44.0, 12.0)
		var wall := Rect2((T + Vector2(-size.x / 2.0, 40.0)).round(), size)
		var w = _night([wall], [look], Vector2(wall.position.x - Config.PLAYER.radius - 2.0, wall.get_center().y))
		for i in 60:
			var f := InputFrame.new()
			f.held["right"] = true
			w.step(f)
		_expect(out, "%s: the keeper cannot walk into it" % look, w.player.pos.x <= wall.position.x - Config.PLAYER.radius + 0.01, true)
		w = _night([wall], [look], T + Vector2(-150.0, 0.0))
		var slime = Enemy.new("slime", T + Vector2(0.0, 40.0 + size.y + 30.0))
		w.enemies = [slime]
		var touched := false
		for i in roundi(12.0 / Config.STEP):
			w.step(InputFrame.new())
			touched = touched or Realm.in_wall(w.walls, slime.pos, slime.T.radius - 0.01)
			if slime.at_torch:
				break
		_expect(out, "%s: a slime behind it goes round it to the torch, never into it" % look, [slime.at_torch, touched], [true, false])
		var bat = Enemy.new("bat", wall.get_center())
		w.enemies = [bat]
		w.step(InputFrame.new())
		_expect(out, "%s: a bat flies over it" % look, Realm.in_wall(w.walls, bat.pos, 0.0), true)
		w = _night([wall], [look], T + Vector2(100.0, 0.0))
		w.arrows = [{ "pos": T + Vector2(0.0, 40.0 + size.y + 20.0), "dir": Vector2.UP, "left": 200.0, "radius": 2.0, "speed": 92.0, "fuel": 4.0 }]
		var fuel: float = w.fuel
		for i in roundi(1.0 / Config.STEP):
			w.step(InputFrame.new())
		var low: bool = Config.TERRAIN.low.has(look)
		_expect(out, "%s: an arrow %s" % [look, "flies over it to the torch" if low else "breaks on it"], w.fuel < fuel - 3.0, low)
	# an arch: its two pillars block, the way between them is open
	var size: Vector2 = Config.TERRAIN.kinds.arch.size
	var w = World.new(1)
	_quiet(w)
	w.walls = []
	w.looks = []
	Terrain.add(w, "arch", Rect2((T + Vector2(-size.x / 2.0, 40.0)).round(), size))
	_expect(out, "an arch is two walls, drawn once", [w.walls.size(), w.looks], [2, ["arch", ""]])
	var mid: Vector2 = (w.walls[0].end + w.walls[1].position) / 2.0
	_expect(out, "the way under an arch is open to a body the keeper's size", Realm.in_wall(w.walls, Vector2(mid.x, w.walls[0].get_center().y), Config.PLAYER.radius), false)
	return out


## The bot walks round each kind of obstacle to a log behind it, never into it, and brings it back.
static func _bot_detours() -> Array:
	var out := []
	var T: Vector2 = Config.TORCH.pos
	for look in ["log", "ridge", "water", "reeds", "fissure"]:
		var size: Vector2 = Config.TERRAIN.kinds[look].size if Config.TERRAIN.kinds.has(look) else Vector2(90.0, 12.0)
		var wall := Rect2((T + Vector2(-size.x / 2.0, 36.0)).round(), size)
		var w = _night([wall], [look], T + Vector2(0.0, 20.0))
		w.logs = [T + Vector2(0.0, 36.0 + size.y + 24.0)]
		w.fuel = 30.0
		var bot = Bot.new(1)
		var into := false
		var fed := false
		for i in roundi(15.0 / Config.STEP):
			w.step(bot.frame(w))
			into = into or Realm.in_wall(w.walls, w.player.pos, Config.PLAYER.radius - 0.01)
			if w.events.any(func(ev): return ev.kind == "fed"):
				fed = true
				break
		_expect(out, "%s: the bot goes round it for the log behind it and feeds the torch, never stepping into it" % look, [fed, into], [true, false])
	return out


## The forest's edge (layout "edge"): most of the logs fall in its grove.
static func _grove() -> Array:
	var out := []
	var w = null
	for sd in range(1, 40):
		var c = World.new(sd, "knight", "forest")
		if c.layout == "edge":
			w = c
			break
	_expect(out, "some seed lays the forest's edge", w != null, true)
	if w == null:
		return out
	var inside := 0
	var all := 0
	for i in 200:
		var spot = w._free_spot(Config.WOOD.keep_away, w.grove if w.rng.chance(Config.TERRAIN.grove_share) else null)
		if spot != null:
			all += 1
			inside += 1 if w.grove.has_point(spot) else 0
	_expect(out, "in the forest's edge most logs fall in the grove (%d of %d)" % [inside, all], float(inside) / all >= Config.TERRAIN.grove_share - 0.1, true)
	return out


## What is drawn is what blocks: each obstacle kind's sprite is its footprint wide and its footprint and a shadow row
## or more high; turned, the picture is the footprint turned.
static func _footprints() -> Array:
	var out := []
	for kind in Config.TERRAIN.kinds:
		var size: Vector2 = Config.TERRAIN.kinds[kind].size
		var img: Image = Sprites.image("ob_" + kind)
		_expect(out, "ob_%s is its footprint wide and at least its footprint high" % kind, [img.get_width(), img.get_height() >= size.y + 1], [int(size.x), true])
		var turned := TerrainPainter.piece(kind, Rect2(Vector2.ZERO, Vector2(size.y, size.x)))
		if Config.TERRAIN.kinds[kind].get("turn", false):
			_expect(out, "ob_%s turned is its footprint turned" % kind, turned.get_size(), Vector2i(int(size.y), int(size.x)))
	for look in TerrainPainter.PROCEDURAL:
		var r := Rect2(10.0, 20.0, 37.0, 11.0)
		_expect(out, "%s is drawn exactly its rect" % look, TerrainPainter.piece(look, r).get_size(), Vector2i(37, 11))
	return out


## The climb's outposts go up the road one after another, the throne room's stand last at TORCH.pos; night n is kept
## at stand n, its arena the one-screen field round it; the throne room's night is the one-screen field itself.
static func _outposts() -> Array:
	var out := []
	for sd in [1, 2, 7]:
		var w = World.new(sd, "knight", "heart")
		var stands: Array = w.climb.stands
		_expect(out, "seed %d: a stand for each night" % sd, stands.size(), Config.REGIONS.heart.nights)
		var up := true
		for i in stands.size() - 1:
			up = up and stands[i + 1].y < stands[i].y
		_expect(out, "seed %d: each outpost is further up the road than the one before" % sd, up, true)
		_expect(out, "seed %d: the last stand is the throne room's, where the torch always stood" % sd, stands[-1], Config.TORCH.pos)
		_expect(out, "seed %d: the map is taller than the view" % sd, [w.map_size.x, w.map_size.y > Config.VIEW.y * 3.0], [Config.VIEW.x, true])
		for n in range(1, stands.size() + 1):
			var v = World.new(sd, "knight", "heart")
			v.begin_at(n, 1)
			var arena: Rect2 = Config.FIELD if n == stands.size() else Climb.arena_at(stands[n - 1])
			_expect(out, "seed %d night %d: the torch at its outpost, the night played round it" % [sd, n], [v.torch, v.arena, v.travel], [stands[n - 1], arena, false])
			_expect(out, "seed %d night %d: the keeper starts beside the torch" % [sd, n], v.player.pos, v.torch + Config.TERRAIN.start)
		var last = World.new(sd, "knight", "heart")
		last.begin_at(stands.size(), 1)
		_expect(out, "seed %d: the throne room's night is the one-screen field, the braziers where they always were" % sd, [last.field, last.arena, last.braziers.map(func(b): return b.pos)], [Config.FIELD, Config.FIELD, Config.FINALE.braziers])
		_expect(out, "seed %d: the same seed, the same climb" % sd, str(w.climb), str(World.new(sd, "mage", "heart").climb))
	return out


## Dawn on the climb: the keeper sets out with the torch (it goes where the keeper goes and burns nothing), the leg
## is tonight's arena with foes, logs and a berry on it, a log picked up goes into the carried torch, and coming to
## the next stand the night begins there: the torch set down, what followed driven off, the offer on the table.
static func _travel() -> Array:
	var out := []
	var w = World.new(4, "knight", "heart")
	_quiet(w)
	w.player.invuln = NEVER
	w.time = Config.NIGHT.length - Config.STEP * 0.5
	var a: Vector2 = w.climb.stands[0]
	var b: Vector2 = w.climb.stands[1]
	w.step(InputFrame.new())
	_expect(out, "dawn on the climb sets out up the road", [w.night, w.phase, w.travel, w.climb.leg], [2, "night", true, 0])
	_expect(out, "the leg is the arena: from round the stand below to round the one above", [w.arena.encloses(Climb.arena_at(a)), w.arena.encloses(Climb.arena_at(b))], [true, true])
	_expect(out, "foes, logs and a berry wait on the leg", [w.enemies.size(), w.logs.size(), w.berries.size()], [Config.CLIMB.travel.count[0], Config.CLIMB.travel.logs, Config.CLIMB.travel.berries])
	var fuel: float = w.fuel
	w.enemies = []
	for i in 30:
		var f := InputFrame.new()
		f.held["up"] = true
		w.step(f)
	_expect(out, "on the road the torch goes with the keeper and burns nothing", [w.torch, w.fuel], [w.player.pos, fuel])
	w.player.pos = w.logs[0]
	w.step(InputFrame.new())
	w.step(InputFrame.new())
	_expect(out, "a log picked up on the road goes into the carried torch", [w.fuel > fuel, w.player.carrying], [true, false])
	w.enemies = [Enemy.new("slime", b + Vector2(0.0, 60.0))]
	w.player.pos = b + Vector2(0.0, Config.CLIMB.reach - 1.0)
	var told := []
	w.step(InputFrame.new())
	told = w.events.map(func(ev): return ev.kind)
	_expect(out, "at the next stand the torch is set down and the night begins there", [w.torch, w.travel, w.phase, w.arena, w.time], [b, false, "pick", Climb.arena_at(b), 0.0])
	_expect(out, "what followed is driven off, and the screen is told", [w.enemies.size(), told.has("banished"), told.has("arrived")], [0, true, true])
	_expect(out, "wood left below the new arena stays behind", w.logs.all(func(l): return w.arena.has_point(l)), true)
	_expect(out, "the heading on the road is up its way, then the stand", Climb.heading(w, b + Vector2(0.0, 300.0)) != b, true)
	return out


## The camera never shows past the map, wherever the keeper stands; on one screen it never moves; in the throne
## room it stays on the throne room.
static func _camera() -> Array:
	var out := []
	var e = World.new(1)
	var moved := []
	for p in [Vector2(8.0, 8.0), Vector2(472.0, 262.0), Config.TORCH.pos]:
		e.player.pos = p
		if Painter.camera(e) != Vector2.ZERO:
			moved.append(p)
	_expect(out, "on one screen the camera never moves", moved, [])
	var w = World.new(2, "knight", "heart")
	var outside := []
	var y := -40.0
	while y < w.map_size.y + 40.0:
		for x in [-20.0, 8.0, 240.0, 472.0, 500.0]:
			w.player.pos = Vector2(x, y)
			var cam := Painter.camera(w)
			if not Rect2(Vector2.ZERO, w.map_size).encloses(Rect2(cam, Config.VIEW)):
				outside.append(Vector2(x, y))
		y += 37.0
	_expect(out, "the camera never shows past the map", outside, [])
	w.player.pos = Vector2(240.0, w.map_size.y / 2.0)
	_expect(out, "in the middle of the map the keeper is in the middle of the view", Painter.camera(w) + Config.VIEW / 2.0, w.player.pos)
	w.begin_at(Config.REGIONS.heart.nights, 1)
	var off := []
	for p in [Vector2(240.0, 8.0), Vector2(240.0, 262.0), Vector2(8.0, 200.0)]:
		w.player.pos = p
		if Painter.camera(w) != Vector2.ZERO:
			off.append(p)
	_expect(out, "in the throne room the camera stays on it", off, [])
	return out


## An enemy out of sight gets an arrow on the view's edge pointing at it; one in sight gets none; on one screen it is
## as it always was (past the field's edge). On the road at dawn the next outpost out of sight gets the way mark.
static func _arrows() -> Array:
	var out := []
	var w = World.new(2, "knight", "heart")
	_quiet(w)
	var cam := Vector2(0.0, 600.0)
	w.enemies = [Enemy.new("slime", cam + Vector2(240.0, -60.0)), Enemy.new("slime", cam + Vector2(240.0, 135.0)), Enemy.new("slime", cam + Vector2(240.0, Config.VIEW.y + 80.0))]
	var arrows := Painter.edge_arrows(w, cam)
	_expect(out, "two enemies out of sight, two arrows", arrows.size(), 2)
	if arrows.size() == 2:
		_expect(out, "the one above: an arrow on the top edge pointing up", [arrows[0][0].y < 12.0, arrows[0][0].y < arrows[0][1].y], [true, true])
		_expect(out, "the one below: an arrow on the bottom edge pointing down", [arrows[1][0].y > Config.VIEW.y - 12.0, arrows[1][0].y > arrows[1][1].y], [true, true])
	var e = World.new(1)
	e.enemies = [Enemy.new("slime", Vector2(-10.0, 100.0)), Enemy.new("slime", Vector2(100.0, 100.0))]
	_expect(out, "on one screen: one past the field's left edge, one arrow there", Painter.edge_arrows(e, Vector2.ZERO).map(func(a): return a[0].x < 12.0), [true])
	w.time = Config.NIGHT.length - Config.STEP * 0.5
	w.player.invuln = NEVER
	w.enemies = []
	w.step(InputFrame.new())
	var mark = Painter.way_mark(w, Painter.camera(w))
	_expect(out, "on the road the next outpost out of sight gets a mark at the view's top", mark != null and mark[0].y < Config.VIEW.y / 2.0, true)
	w.player.pos = w.climb.stands[1] + Vector2(0.0, 40.0)
	_expect(out, "with the outpost in sight, no mark", Painter.way_mark(w, Painter.camera(w)), null)
	return out


## The bot follows the road at dawn: from the first outpost it reaches the second, round the leg's block.
static func _bot_climbs() -> Array:
	var out := []
	for sd in [1, 5]:
		var w = World.new(sd, "knight", "heart")
		_quiet(w)
		w.player.invuln = NEVER
		w.time = Config.NIGHT.length - Config.STEP * 0.5
		w.step(InputFrame.new())
		var bot = Bot.new(1)
		var steps := 0
		var into := false
		while w.travel and steps < roundi(60.0 / Config.STEP):
			w.player.invuln = NEVER
			w.step(bot.frame(w))
			into = into or Realm.in_wall(w.walls, w.player.pos, Config.PLAYER.radius - 0.01)
			steps += 1
		_expect(out, "seed %d: the bot walks the road to the next outpost (in under a minute), round what blocks it" % sd, [w.travel, w.torch, into], [false, w.climb.stands[1], false])
	return out


## A world on the road at dawn, the keeper at the first stand, nothing in its way.
static func _on_road(sd: int):
	var w = World.new(sd, "knight", "heart")
	_quiet(w)
	w.player.invuln = NEVER
	w.time = Config.NIGHT.length - Config.STEP * 0.5
	w.step(InputFrame.new())
	w.enemies = []
	return w


## The next outpost cannot be walked past: a keeper who goes up beside its stand, wide of the ring, comes to it as it
## reaches the stand's line; one inside the ring has come to it; one just below the ring, not yet. The ring drawn
## round the stand is the arrival's (Config.CLIMB.reach).
static func _walk_past() -> Array:
	var out := []
	var w = _on_road(4)
	var b: Vector2 = w.climb.stands[1]
	var r: float = Config.CLIMB.reach
	_expect(out, "inside the ring the keeper has come to the stand, just below it not yet",
		[Climb.arrived(b + Vector2(r - 1.0, 0.0).rotated(0.7), b), Climb.arrived(b + Vector2(0.0, r + 1.0), b), Climb.arrived(b + Vector2(-(r + 20.0), 1.0), b)], [true, false, false])
	var side: float = -1.0 if b.x > 240.0 else 1.0
	w.player.pos = b + Vector2(side * (r + 40.0), 30.0)
	var steps := 0
	var highest: float = w.player.pos.y
	while w.travel and steps < 120:
		var f := InputFrame.new()
		f.held["up"] = true
		w.step(f)
		highest = minf(highest, w.player.pos.y)
		steps += 1
	_expect(out, "walking up past the stand wide of its ring still comes to it, at its line", [w.travel, w.torch, w.phase, highest >= b.y - 2.0], [false, b, "pick", true])
	return out


## The guide on the road (src/art/climb_guide.gd): the dotted way starts at the keeper and ends at the next stand,
## through the gap of the leg's block; its dots lie along it, stop at the ring, and move on toward the stand as the
## steps go by. The words: the torch in hand by the stand left behind, the stand's name far off, "다 왔다" close by.
static func _climb_guide() -> Array:
	var out := []
	var w = _on_road(5)
	var a: Vector2 = w.climb.stands[0]
	var b: Vector2 = w.climb.stands[1]
	_expect(out, "the guide is up on the road", ClimbGuide.up(w), true)
	var way: Array = ClimbGuide.way(w)
	_expect(out, "the way runs from the keeper to the next stand", [way[0], way[-1]], [w.player.pos, b])
	_expect(out, "the way goes through the block's gap", way.has(w.climb.legs[0][0]) and way.has(w.climb.legs[0][1]), true)
	var dots: Array = ClimbGuide.dots(way, 0)
	var off := dots.filter(func(d): return _off_way(way, d + Vector2.ONE) > 1.5)
	_expect(out, "the dots lie on the way", off, [])
	_expect(out, "the dots stop at the ring", dots.all(func(d): return (d + Vector2.ONE).distance_to(b) >= Config.CLIMB.reach - 2.0), true)
	_expect(out, "the dots move on as the steps go by", ClimbGuide.dots(way, 1) != dots, true)
	w.player.pos = (a + b) / 2.0
	_expect(out, "just set out, the words over the keeper say the torch is in hand", [ClimbGuide.words(w, true).text, ClimbGuide.words(w, true).at.y < w.player.pos.y], [ClimbGuide.WORD_SET_OUT, true])
	_expect(out, "far from the stand, the words name it", ClimbGuide.words(w).text, ClimbGuide.WORD_STAND)
	w.player.pos = b + Vector2(0.0, Config.CLIMB.reach + 10.0)
	_expect(out, "close to the stand, the words say it is close", ClimbGuide.words(w).text, ClimbGuide.WORD_NEAR)
	w.player.pos = b + Vector2(0.0, 2.0)
	w.step(InputFrame.new())
	_expect(out, "at the stand the guide is gone", ClimbGuide.up(w), false)
	return out


## How far a point is from a polyline.
static func _off_way(way: Array, p: Vector2) -> float:
	var best := INF
	for i in way.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, way[i], way[i + 1]).distance_to(p))
	return best
