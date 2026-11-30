## How a region's ground looks past its colour (src/sim/terrain.gd, climb.gd): every obstacle (World.walls, drawn by
## what it is in World.looks at exactly its footprint, a shadow under the sprites), the border round the map (the
## forest's hedge, the swamp's reeds, the ruins' castle wall, the heart's dark thorns), the forest's grove and the
## heart's road and outposts on the ground map, and the climb's unlit stands and the torch the keeper carries. Reads
## the world, never writes to it (D4). src/art/painter.gd calls ground() under what stands, border() over the field,
## rims() on the layer the night does not shade.
## Obstacles are not decoration: they block the way, so they are drawn to be seen, lighter or darker than their ground
## (A9 in tools/checks.gd, docs/PRINCIPLES.md), without the actors' outline.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Sprites := preload("res://src/art/sprites.gd")
const RealmPainter := preload("res://src/art/realm_painter.gd")

## The border round each place's map: a sprite 16 wide and DEPTH deep, facing down (the top edge), turned for the others.
const BORDERS := { "forest": "hedge", "swamp": "edge_reeds", "ruins": "edge_castle", "heart": "edge_thorns" }
const SIDES := { "top": 0, "right": 1, "bottom": 2, "left": 3 } # quarter turns from the sprite
const DEPTH := 9
const TILE := 16
## The obstacles drawn from a sprite: ob_<kind>. The rest are drawn to their size (PROCEDURAL).
const PROCEDURAL := ["rubble", "ridge", "water", "fissure", "rampart"]
## Their colours, PALETTE keys: a ridge of rocks (top, body, foot, speck), deep water (bank, fill, ripple, glint),
## a fissure (lip, wall, glow, core), the castle's rampart (top, stone, mortar).
const RIDGE := { "top": "t", "body": "T", "foot": "z", "speck": "t" }
const WATER := { "bank": "J", "fill": "E", "ripple": "9", "glint": "~" }
const FISSURE := { "lip": ">", "wall": "9", "glow": "6", "core": "X" }
const RAMPART := { "top": "t", "stone": "T", "mortar": "z" }
const RIM := 0.25 # how solid an obstacle's outline is out in the dark
## The forest's grove (World.grove), darker ground where the trees stand close; the heart's road (src/sim/climb.gd)
## and its width either side of its line. Both walkable: within A6 of their ground, and A7 measures actors on them.
const GROVE := "u"
const ROAD := "/"
const ROAD_HALF := 14.0
const STAND_UNLIT := "torch_out" # an outpost's stand where the torch is not
const CARRIED := Vector2(7.0, -14.0) # where the carried torch's flame rides, from the keeper's position
const CARRIED_FLAME := ["flame_s_a", "flame_s_b"]

var _for := ""
var _pieces: Array = [] # [texture, top-left, rim texture, rect]
var _borders := {} # sprite -> side -> texture


## Under what stands: every obstacle inside view (the world's rect the camera shows, a little grown).
func ground(c: CanvasItem, w, view: Rect2) -> void:
	if w.walls.is_empty():
		return
	_build(w)
	for p in _pieces:
		if p[3].intersects(view):
			c.draw_texture(p[0], p[1])


## On the layer the night does not shade: each obstacle's outline, faint, as the night falls.
func rims(c: CanvasItem, w, day: float, view: Rect2, offset: Vector2) -> void:
	if w.walls.is_empty() or _for == "":
		return
	for p in _pieces:
		if p[3].intersects(view):
			c.draw_texture(p[2], p[1] + offset, Color(1.0, 1.0, 1.0, RIM * (1.0 - day)))


## The border of the map round the field, the tiles inside view only.
func border(c: CanvasItem, w, look_id: String, view: Rect2) -> void:
	var sprite: String = BORDERS.get(look_id, "hedge")
	if not _borders.has(sprite):
		_borders[sprite] = {}
		for side in SIDES:
			var img: Image = Sprites.image(sprite)
			for turn in SIDES[side]:
				img.rotate_90(CLOCKWISE)
			_borders[sprite][side] = ImageTexture.create_from_image(img)
	var t: Dictionary = _borders[sprite]
	var size: Vector2 = w.map_size
	if view.position.y < DEPTH:
		for x in range(0, int(size.x), TILE):
			c.draw_texture(t.top, Vector2(x, 0.0))
	if view.end.y > size.y - DEPTH:
		for x in range(0, int(size.x), TILE):
			c.draw_texture(t.bottom, Vector2(x, size.y - DEPTH))
	var y0: int = maxi(0, int(view.position.y / TILE) * TILE)
	for y in range(y0, mini(int(size.y), int(view.end.y) + TILE), TILE):
		c.draw_texture(t.left, Vector2(0.0, y))
		c.draw_texture(t.right, Vector2(size.x - DEPTH, y))


## The climb's stands: an unlit torch at each outpost but tonight's, and, on the road at dawn, the flame the keeper
## carries over its shoulder. Into list as the painter's standing things: [depth, order, texture, top-left, colour].
static func stands(w, list: Array) -> void:
	if w.climb.is_empty():
		return
	var tex := Sprites.texture(STAND_UNLIT)
	for s in w.climb.stands:
		if w.travel or s != w.torch:
			list.append([s.y + 7.0, list.size(), tex, (s - Vector2(8.0, 3.0)).round(), Color.WHITE])
	if w.travel and not w.player.dead:
		var flame := Sprites.texture(CARRIED_FLAME[(w.steps / 6) % 2])
		var at: Vector2 = w.player.pos + CARRIED
		list.append([w.player.pos.y + 0.5, list.size(), flame, (at - flame.get_size() / 2.0).round(), Color.WHITE])


## Paints the walkable ground the region adds onto the ground map: the forest's grove, the heart's road and the
## throne room's floor.
static func paint_ground(img: Image, w) -> void:
	if w.grove != null and _laid_grove(w): # the forest's edge is darker where the trees stand (a court's or a river's side is not)
		img.fill_rect(Rect2i(w.grove), Sprites.PALETTE[GROVE])
	if w.climb.is_empty():
		return
	var road: Color = Sprites.PALETTE[ROAD]
	img.fill_rect(Rect2i(Config.FIELD), road) # the throne room's floor, paved like the road up to it
	for i in w.climb.legs.size():
		var way: Array = [w.climb.stands[i]] + w.climb.legs[i]
		for j in way.size() - 1:
			_stroke(img, way[j], way[j + 1], ROAD_HALF, road)


## Whether the world's layout lays a grove of its own (Config.TERRAIN's grove), not one its walls make.
static func _laid_grove(w) -> bool:
	for row in Config.TERRAIN.layouts.get(w.region, []):
		if row.id == w.layout:
			return row.has("grove")
	return false


## A thick line onto img: every pixel whose middle is within half of the segment from a to b.
static func _stroke(img: Image, a: Vector2, b: Vector2, half: float, colour: Color) -> void:
	var box := Rect2(a, Vector2.ZERO).expand(b).grow(half)
	for y in range(maxi(0, int(box.position.y)), mini(img.get_height(), int(box.end.y) + 1)):
		for x in range(maxi(0, int(box.position.x)), mini(img.get_width(), int(box.end.x) + 1)):
			var p := Vector2(x, y) + Vector2(0.5, 0.5)
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) <= half:
				img.set_pixel(x, y, colour)


func _build(w) -> void:
	var key := "%s|%s" % [w.walls, w.looks]
	if key == _for:
		return
	_for = key
	_pieces = []
	for i in w.walls.size():
		var look: String = w.looks[i] if i < w.looks.size() else "rubble"
		if look == "":
			continue # a part of a kind drawn once, at its first part
		var r: Rect2 = w.walls[i]
		var kind: Dictionary = Config.TERRAIN.kinds.get(look, {})
		if kind.has("parts"): # one of several walls (an arch's pillars): the whole kind, from where its first part lies
			r = Rect2(r.position - kind.parts[0].position, kind.size)
		var img := piece(look, r)
		var at: Vector2 = r.position
		var whole := Rect2(at, Vector2(img.get_size()))
		_pieces.append([ImageTexture.create_from_image(img), at, ImageTexture.create_from_image(rim(img)), whole])


## The picture of one obstacle at its rect: a kind's sprite (turned when the rect is), or drawn to the rect's size.
static func piece(look: String, r: Rect2) -> Image:
	match look:
		"rubble": return RealmPainter.wall_image(r)
		"ridge": return ridge_image(r)
		"water": return water_image(r)
		"fissure": return fissure_image(r)
		"rampart": return rampart_image(r)
	var img: Image = Sprites.image("ob_" + look)
	var size: Vector2 = Config.TERRAIN.kinds[look].size
	if Vector2(r.size) != size: # lying the other way round: the footprint turned, without its shadow
		img = img.get_region(Rect2i(Vector2i.ZERO, Vector2i(size)))
		img.rotate_90(CLOCKWISE)
	return img


## Its outline: the edge of its solid pixels, in the rim colour.
static func rim(img: Image) -> Image:
	var out := Image.create_empty(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	var edge: Color = Sprites.PALETTE["t"]
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a < 0.9:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x < 0 or q.y < 0 or q.x >= img.get_width() or q.y >= img.get_height() or img.get_pixelv(q).a < 0.9:
					out.set_pixel(x, y, edge)
					break
	return out


static func _blank(r: Rect2) -> Image:
	return Image.create_empty(maxi(1, int(r.size.x)), maxi(1, int(r.size.y)), false, Image.FORMAT_RGBA8)


## A ridge of heaped rocks: lit tops, grey bodies, dark feet, a bump every few pixels along it.
static func ridge_image(r: Rect2) -> Image:
	var img := _blank(r)
	var long: bool = r.size.y > r.size.x
	var n: int = int(r.size.y if long else r.size.x)
	var across: int = int(r.size.x if long else r.size.y)
	for i in n:
		var g: int = int(r.position.y if long else r.position.x) + i
		var bump: int = 1 if (g / 5) % 2 == 0 else 0
		for j in across:
			var k: String = RIDGE.body
			if j < 1 + bump:
				k = RIDGE.top
			elif j >= across - 2:
				k = RIDGE.foot
			elif _hash(g, j) % 100 < 8:
				k = RIDGE.speck if _hash(g, j) % 2 == 0 else RIDGE.foot
			var x: int = j if long else i
			var y: int = i if long else j
			if long: # a vertical ridge: the light still from the top, the foot along its right side
				k = RIDGE.top if j < 2 and (g / 5) % 2 == 0 else (RIDGE.foot if j >= across - 2 else k)
				if i == n - 1 or i == n - 2:
					k = RIDGE.foot
			img.set_pixel(x, y, Sprites.PALETTE[k])
	return img


## Deep water: dark, with ripples and a glint now and then, its banks of reed along the long sides.
static func water_image(r: Rect2) -> Image:
	var img := _blank(r)
	var long: bool = r.size.y > r.size.x
	for y in int(r.size.y):
		for x in int(r.size.x):
			var j: int = x if long else y
			var across: int = int(r.size.x if long else r.size.y)
			var h := _hash(int(r.position.x) + x, int(r.position.y) + y)
			var k: String = WATER.fill
			if j < 2 or j >= across - 2:
				k = WATER.bank
			elif h % 61 == 0:
				k = WATER.glint
			elif h % 4 == 0:
				k = WATER.ripple
			img.set_pixel(x, y, Sprites.PALETTE[k])
	return img


## A fissure: a chasm the whole rect wide, its lips jagged by a pixel, dark walls and a glow at the bottom.
static func fissure_image(r: Rect2) -> Image:
	var img := _blank(r)
	var long: bool = r.size.y > r.size.x
	var n: int = int(r.size.y if long else r.size.x)
	var across: int = int(r.size.x if long else r.size.y)
	for i in n:
		var g: int = int(r.position.y if long else r.position.x) + i
		var mid: float = across / 2.0 + sin(g * 0.35) * (across / 6.0)
		for j in across:
			var d: float = absf(j + 0.5 - mid)
			var k: String = FISSURE.wall
			if j == 0 or j == across - 1:
				k = FISSURE.lip if _hash(g, j) % 3 != 0 else FISSURE.wall
			elif d < 1.2:
				k = FISSURE.core
			elif d < 3.0:
				k = FISSURE.glow
			img.set_pixel(j if long else i, i if long else j, Sprites.PALETTE[k])
	return img


## The castle's rampart across the road: courses of stone, mortar between, crenels along its top.
static func rampart_image(r: Rect2) -> Image:
	var img := _blank(r)
	for y in int(r.size.y):
		for x in int(r.size.x):
			var gx: int = int(r.position.x) + x
			var k: String = RAMPART.stone
			if y < 3:
				k = RAMPART.top if (gx / 6) % 2 == 0 else ("." if y < 2 else RAMPART.mortar)
			elif y % 5 == 3 or (gx + (y / 5) * 4) % 9 == 0:
				k = RAMPART.mortar
			if k != ".":
				img.set_pixel(x, y, Sprites.PALETTE[k])
	return img


static func _hash(x: int, y: int) -> int:
	return RealmPainter._hash(x, y)
