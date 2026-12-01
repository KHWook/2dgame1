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
const Tiles := preload("res://src/art/terrain_tiles.gd")

## The border round each place's map: a sprite 16 wide and DEPTH deep, facing down (the top edge), turned for the others.
const BORDERS := { "forest": "hedge", "swamp": "edge_reeds", "ruins": "edge_castle", "heart": "edge_thorns" }
const SIDES := { "top": 0, "right": 1, "bottom": 2, "left": 3 } # quarter turns from the sprite
const DEPTH := 9
const TILE := 16
## The obstacles drawn from a sprite: ob_<kind>. The rest are drawn to their size (PROCEDURAL): a broken wall, a
## ridge, a water channel and a fissure from hand-drawn pieces (TILED, src/art/terrain_tiles.gd), the castle's
## rampart pixel by pixel here.
const PROCEDURAL := ["rubble", "ridge", "water", "fissure", "rampart"]
const TILED := ["rubble", "ridge", "water", "fissure"]
## The rampart's colours, PALETTE keys (top, stone, mortar).
const RAMPART := { "top": "t", "stone": "T", "mortar": "z" }
const RIM := 0.3 # how solid an obstacle's outline is out in the dark
const RIM_COLOUR := "t" # and its colour: what blocks is ringed in stone grey, as what can be picked up is in gold
## The forest's grove (World.grove), darker ground where the trees stand close; the heart's road (src/sim/climb.gd)
## and its width either side of its line. Both walkable: within A6 of their ground, and A7 measures actors on them.
## The grove's rect is the rule's (where most wood falls); on the ground its edge toward the field is not a ruled
## line: the dark reaches out GROVE_EDGE pixels past the rect, row by row (drawn by hand, repeating), and the next
## GROVE_SEAM pixels are checkered between the two greens. A side within GROVE_NEAR of the map's edge stays straight
## (the border covers it).
const GROVE := "u"
const GROVE_EDGE := [2, 3, 5, 8, 11, 13, 14, 13, 10, 7, 5, 4, 2, 1, 0, 1, 3, 6, 8, 8, 6, 3, 2, 3, 6, 10, 14, 17, 18, 17, 15, 14, 11, 8, 5, 3, 3, 2, 0, 1, 2, 1, 3, 5, 8, 9, 7, 4, 2, 0]
const GROVE_SEAM := 3
const GROVE_NEAR := 24.0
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
			c.draw_texture(p[2], p[1] - Vector2.ONE + offset, Color(Sprites.PALETTE[RIM_COLOUR], RIM * (1.0 - day)))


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
		paint_grove(img, Rect2i(w.grove))
	var road: Color = Sprites.PALETTE[ROAD]
	if w.throne: # the heart's endless: the throne room alone
		img.fill_rect(Rect2i(Config.FIELD), road)
	if w.climb.is_empty():
		return
	img.fill_rect(Rect2i(Config.FIELD), road) # the throne room's floor, paved like the road up to it
	for i in w.climb.legs.size():
		var way: Array = [w.climb.stands[i]] + w.climb.legs[i]
		for j in way.size() - 1:
			_stroke(img, way[j], way[j + 1], ROAD_HALF, road)


## The grove onto the ground map: its rect, and past each side that faces the field the ragged edge and its seam.
static func paint_grove(img: Image, r: Rect2i) -> void:
	var dark: Color = Sprites.PALETTE[GROVE]
	img.fill_rect(r, dark)
	var size := img.get_size()
	var n := GROVE_EDGE.size()
	for side in 4: # left, right, top, bottom: out is the way from the rect
		var upright := side < 2
		var out := -1 if side % 2 == 0 else 1
		var edge: int = [r.position.x, r.end.x - 1, r.position.y, r.end.y - 1][side]
		var room: int = edge if out < 0 else (size.x if upright else size.y) - 1 - edge
		if room < GROVE_NEAR:
			continue
		var from: int = r.position.y if upright else r.position.x
		var to: int = r.end.y if upright else r.end.x
		for i in range(from, to):
			var reach: int = GROVE_EDGE[(i + side * 7) % n]
			for k in range(1, reach + GROVE_SEAM + 1):
				var at := Vector2i(edge + out * k, i) if upright else Vector2i(i, edge + out * k)
				if at.x < 0 or at.y < 0 or at.x >= size.x or at.y >= size.y:
					break
				if k <= reach or (at.x + at.y) & 1 == 0:
					img.set_pixelv(at, dark)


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
		var at: Vector2 = r.position.round() # a whole pixel: a wall laid at 354.17 is drawn on the art's grid
		var whole := Rect2(at, Vector2(img.get_size()))
		_pieces.append([ImageTexture.create_from_image(img), at, ImageTexture.create_from_image(rim(img)), whole])


## The picture of one obstacle at its rect: a kind's sprite (turned when the rect is), or drawn to the rect's size.
static func piece(look: String, r: Rect2) -> Image:
	if look in TILED:
		return Tiles.strip(look, Vector2i(r.size))
	if look == "rampart":
		return rampart_image(r)
	var img: Image = Sprites.image("ob_" + look)
	var size: Vector2 = Config.TERRAIN.kinds[look].size
	if Vector2(r.size) != size: # lying the other way round: the footprint turned, without its shadow
		img = img.get_region(Rect2i(Vector2i.ZERO, Vector2i(size)))
		img.rotate_90(CLOCKWISE)
	return img


## Its outline for the dark: a ring one pixel wide just outside its solid pixels (its shadow is not one), in white,
## in a picture one pixel bigger on every side. The same ring a log or a berry wears in the dark (Sprites.rim), so
## everything on the ground shows the same way out there: what can be picked up in gold, what blocks in grey.
static func rim(img: Image) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var out := Image.create_empty(w + 2, h + 2, false, Image.FORMAT_RGBA8)
	for y in range(-1, h + 1):
		for x in range(-1, w + 1):
			if _solid(img, x, y):
				continue
			if _solid(img, x + 1, y) or _solid(img, x - 1, y) or _solid(img, x, y + 1) or _solid(img, x, y - 1):
				out.set_pixel(x + 1, y + 1, Color.WHITE)
	return out


static func _solid(img: Image, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() and img.get_pixel(x, y).a >= 0.9


static func _blank(r: Rect2) -> Image:
	return Image.create_empty(maxi(1, int(r.size.x)), maxi(1, int(r.size.y)), false, Image.FORMAT_RGBA8)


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
