## Scenes for how things are drawn, where a wrong picture would mislead (R1): a telegraph's whole pixels are the area
## that hurts (src/art/pixels.gd's area, rings and dashes), and the pictures made for it are made from runs, not pixel
## by pixel; a tier is told by its colour, the same on every kind (src/art/sprites.gd's TIER_RAMPS).
## tools/rules_test.gd runs it.
extends RefCounted

const Enemy := preload("res://src/sim/enemy.gd")
const Config := preload("res://src/sim/config.gd")
const Pixels := preload("res://src/art/pixels.gd")
const Painter := preload("res://src/art/painter.gd")
const BossPainter := preload("res://src/art/boss_painter.gd")
const Sprites := preload("res://src/art/sprites.gd")
const World := preload("res://src/sim/world.gd")
const Night := preload("res://src/art/night.gd")
const TerrainPainter := preload("res://src/art/terrain_painter.gd")
const Looks := preload("res://src/art/looks.gd")

const SLACK := 2 # pixels of an area whose middle lies on the polygon's very line, which either side may claim


static func run() -> Array:
	var out := []
	out.append_array(_areas())
	out.append_array(_rings())
	out.append_array(_lord_band())
	out.append_array(_tier_colours())
	out.append_array(_night_lights())
	out.append_array(_terrain_pieces())
	out.append_array(_enemy_pictures())
	out.append_array(_stone())
	return out


static func _expect(out: Array, what: String, got, want) -> void:
	if got != want:
		out.append("%s: got %s, want %s" % [what, got, want])


static func _lit(img: Image, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() and img.get_pixel(x, y).a > 0.0


## A marked area in whole pixels (Pixels.area_images) is the polygon: a pixel is lit when its middle is inside; its
## border is the lit pixels with an unlit one beside, above or below; the two checkerboards of its inside share no
## pixel and together are all of it. For a charger's band at a slant, a sector wider than a half turn (its rows have
## two runs) and a triangle.
static func _areas() -> Array:
	var out := []
	var sector := PackedVector2Array([Vector2(60.2, 50.7)])
	for i in 19:
		sector.append(sector[0] + Vector2.from_angle(-2.4 + 4.8 * i / 18.0) * 30.0)
	var shapes := {
		"a slanted band": Painter.lane(Vector2(40.3, 30.8), Vector2(150.6, 71.2), Vector2(110.3, 40.4).normalized(), 13.0),
		"a wide sector": sector,
		"a triangle": PackedVector2Array([Vector2(10.0, 4.0), Vector2(17.0, 12.0), Vector2(3.0, 12.0)]),
	}
	for name in shapes:
		var poly: PackedVector2Array = shapes[name]
		var solid: Array = Pixels.area_images(poly, -1)
		var even: Array = Pixels.area_images(poly, 0)
		var odd: Array = Pixels.area_images(poly, 1)
		var border: Image = solid[0]
		var wrong := 0
		var bad_border := 0
		var bad_checker := 0
		for y in border.get_height():
			for x in border.get_width():
				var lit := _lit(border, x, y) or _lit(solid[1], x, y)
				if lit != Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5) + solid[2], poly):
					wrong += 1
				var open := false # an unlit pixel beside, above or below
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					open = open or not (_lit(border, x + d.x, y + d.y) or _lit(solid[1], x + d.x, y + d.y))
				if lit and _lit(border, x, y) != open:
					bad_border += 1
				if _lit(solid[1], x, y) != (_lit(even[1], x, y) != _lit(odd[1], x, y)):
					bad_checker += 1
		_expect(out, "%s in whole pixels is its polygon, its border the lit pixels at its edge, its two checkerboards its inside" % name,
			[wrong <= SLACK, bad_border, bad_checker], [true, 0, 0])
	_expect(out, "a polygon that covers no pixel's middle is no picture", Pixels.area_images(PackedVector2Array([Vector2(1.1, 1.1), Vector2(1.3, 1.1), Vector2(1.2, 1.3)])), [])
	return out


## Rings and discs are made by rows (Pixels.ring_span) and are the pixels they always were: a disc is the pixels whose
## middle rounds to its radius or less, a wide ring those that round into its width. A ring of dashes is pixels of
## the ring, about Pixels.DASH of them, the same number of dashes whichever way it is turned.
static func _rings() -> Array:
	var out := []
	for r in [1, 4, 9, 22]:
		var disc: Image = Pixels.disc_image(r)
		var ring: Image = Pixels.ring_image(r, 2)
		var wrong := 0
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var d := roundi(sqrt(float(x * x + y * y)))
				if _lit(disc, x + r, y + r) != (d <= r):
					wrong += 1
				if d <= r and d > r - 2 and not _lit(ring, x + r, y + r):
					wrong += 1
		_expect(out, "a disc and a wide ring of radius %d are the pixels that round into them" % r, wrong, 0)
	var whole: Image = Pixels.ring_image(24)
	var total := Pixels.ring_pixels(24).size()
	for turn in [0.0, 0.25, 0.5]:
		var img: Image = Pixels.dashed_ring_image(24, 12, turn)
		var lit := 0
		var stray := 0
		for y in img.get_height():
			for x in img.get_width():
				if _lit(img, x, y):
					lit += 1
					stray += 0 if _lit(whole, x, y) else 1
		_expect(out, "a ring of dashes turned %.2f of a place is pixels of its ring, about Pixels.DASH of them" % turn,
			[stray, absf(float(lit) / total - Pixels.DASH) < 0.08], [0, true])
	var checked: Image = Pixels.disc_image(9, true)
	var both := 0
	for y in checked.get_height():
		for x in range(1, checked.get_width()):
			both += 1 if _lit(checked, x, y) and _lit(checked, x - 1, y) else 0
	_expect(out, "a disc on a checkerboard lights no two pixels side by side", both, 0)
	return out


## The night lord's charge is drawn, while it runs, as a band whose near end steps along behind it
## (BossPainter.band's step): never shorter than the band that hurts.
static func _lord_band() -> Array:
	var out := []
	var e = Enemy.new("night_lord", Vector2(120.0, 90.0))
	e.move_to = Vector2(330.0, 150.0)
	e.aim = (e.move_to - e.pos).normalized()
	var covered := true
	for along in [0.0, 3.0, 7.9, 41.0]: # as it runs up its line
		e.pos = Vector2(120.0, 90.0) + e.aim * along
		var hurts: PackedVector2Array = BossPainter.band(e)
		var drawn: PackedVector2Array = BossPainter.band(e, BossPainter.BAND_STEP)
		var middle: Vector2 = (e.pos + e.move_to) / 2.0
		for p in hurts:
			covered = covered and Geometry2D.is_point_in_polygon(middle.lerp(p, 0.98), drawn)
	_expect(out, "the band drawn under the lord's charge covers the band that hurts", covered, true)
	for name in ["arrow_edge", "arrow_coming"]:
		_expect(out, "the arrow %s is drawn pointing up and pointing up and to the right" % name, [Sprites.names().has(name), Sprites.names().has(name + "_d")], [true, true])
	return out


## Colour says the tier (Sprites.TIER_RAMPS through TIER_ROLES): at tier 2 every kind's most used colour is one of
## the amber ramp's body steps and at tier 3 one of the red ramp's, so two kinds of one tier share their colours and
## two tiers of one kind share none; every tier-3 picture has the yellow of the eyes, on kinds with eyes of their
## own colour and on kinds whose eyes are the white glint (which stays white at tier 2); and no kind's own picture
## is painted in a ramp's body colours.
static func _tier_colours() -> Array:
	var out := []
	for kind in Sprites.TIERS:
		var seen := [] # per picture: the colours it uses, outline and white aside
		var most := []
		for tier in [1, 2, 3]:
			var img: Image = Sprites.image(Sprites.tiered("%s_a" % kind, tier))
			var count := {}
			for y in img.get_height():
				for x in img.get_width():
					var c := img.get_pixel(x, y)
					if c.a > 0.9 and not c.is_equal_approx(Sprites.PALETTE["k"]) and not c.is_equal_approx(Sprites.PALETTE["W"]):
						count[c.to_html(false)] = count.get(c.to_html(false), 0) + 1
			seen.append(count)
			var body := ""
			for c in count:
				if body == "" or count[c] > count[body]:
					body = c
			most.append("#" + body)
		var steps := func(t: int) -> Array: return Sprites.TIER_BODY.map(func(step): return Sprites.TIER_RAMPS[t][step])
		_expect(out, "%s: its tier 2 is amber and its tier 3 red, and its own colour is neither" % kind,
			[steps.call(0).has(most[1]), steps.call(1).has(most[2]), steps.call(0).has(most[0]) or steps.call(1).has(most[0])], [true, true, false])
		_expect(out, "%s: its tiers 2 and 3 share no ramp colour" % kind, seen[1].keys().filter(func(c): return seen[2].has(c) and Sprites.TIER_RAMPS[0].values().has("#" + c)), [])
		var eye: String = Sprites.TIER_RAMPS[1].eye.substr(1)
		_expect(out, "%s: at tier 3 it has the yellow eyes" % kind, seen[2].has(eye), true)
	var white := 0
	var yellow := 0
	var grid: Array = Sprites.rows("slime_a")
	for y in grid.size():
		for x in grid[y].length():
			if grid[y][x] == "W":
				white += 1 if Sprites.image("slime_a~2").get_pixel(x, y).is_equal_approx(Color.WHITE) else 0
				yellow += 1 if Sprites.image("slime_a~3").get_pixel(x, y).is_equal_approx(Color(Sprites.TIER_RAMPS[1].glint)) else 0
	_expect(out, "a slime's eyes glint white at tier 2 and yellow at tier 3", [white, yellow], [2, 2])
	return out


## The night's lights (src/art/night.gd): the light is four steps, each brighter than the one outside it, and the
## first starts above nothing, so a pixel at a light's radius or past it gets none of it (what the rules call dark
## looks dark). The keeper's ember is a light of its own that fades to nothing at the torch; the lights of embers in
## flight come after it, never more than the shader takes, and the day puts them out.
static func _night_lights() -> Array:
	var out := []
	var from: Vector4 = Painter.LIGHT_STEPS_FROM
	var bright: Vector4 = Painter.LIGHT_STEPS
	_expect(out, "the light's four steps start further in and are brighter, one after another, up to 1",
		[from.x < from.y and from.y < from.z and from.z < from.w, bright.x < bright.y and bright.y < bright.z and bright.z < bright.w, bright.w], [true, true, 1.0])
	_expect(out, "no step reaches a light's radius: the first starts above its seam, and the seams do not meet",
		[from.x - Painter.LIGHT_SEAM > 0.0, from.y - from.x > 2.0 * Painter.LIGHT_SEAM], [true, true])
	var w = World.new(1, "mage")
	w.phase = "night"
	w.time = Config.NIGHT.length * 0.5
	var painter = Painter.new(1)
	painter.set_look(w)
	var night = Night.new(painter)
	var torch_colour := Color(1.0, 0.8, 0.5)
	w.player.pos = w.torch + Vector2(w.light_radius() * 0.5, 0.0)
	var half: Array = night.lights(w, torch_colour, 0.0)
	w.player.pos = w.torch
	var at_torch: Array = night.lights(w, torch_colour, 0.0)
	_expect(out, "the keeper's ember lights half way out and not at the torch itself", [half.size(), at_torch.size()], [1, 0])
	w.player.pos = w.torch + Vector2(w.light_radius() * 0.5, 0.0)
	for i in 20:
		w.bolts.append({ "pos": w.torch + Vector2(10.0 * i, 30.0), "dir": Vector2.RIGHT, "radius": 3.0 })
	var many: Array = night.lights(w, torch_colour, 0.0)
	_expect(out, "with embers in flight: the keeper's first, then theirs, no more than the night takes", [many.size(), many[0][0]], [Night.LIGHTS, w.player.pos])
	_expect(out, "by day only the keeper's ember is left, and it is out", night.lights(w, torch_colour, 1.0).size(), 0)
	_expect(out, "the night's pictures are the view and a margin, a pixel a game pixel", [Vector2(night.lit.size), Vector2(night.casts.size)], [Painter.VIEW + Night.MARGIN * 2.0, Painter.VIEW + Night.MARGIN * 2.0])
	_expect(out, "the painter lays the long shadows from the night's picture", painter.cast_layer != null, true)
	night.free()
	return out


## The obstacles made of hand-drawn pieces (src/art/terrain_tiles.gd) are drawn exactly their rect whichever way they
## lie and however thick or short they are, with no column or row of it left empty (what blocks is seen along its
## whole length). A bog is painted inside the circle that slows and fills most of it. The grove's ragged edge only
## adds to its rect, and stays within TerrainPainter's reach of it. An obstacle's rim for the dark is a ring just
## outside its solid pixels.
static func _terrain_pieces() -> Array:
	var out := []
	for kind in TerrainPainter.TILED:
		for size in [Vector2i(14, 70), Vector2i(70, 14), Vector2i(26, 200), Vector2i(9, 30), Vector2i(34, 9), Vector2i(20, 14), Vector2i(37, 11), Vector2i(11, 37), Vector2i(12, 9), Vector2i(5, 9), Vector2i(150, 9)]:
			var img: Image = TerrainPainter.piece(kind, Rect2(Vector2(13.4, 7.7), Vector2(size)))
			var bare := 0 # columns (lying) or rows (standing) with nothing solid in them
			var upright: bool = size.y > size.x
			for i in (size.y if upright else size.x):
				var solid := false
				for j in (size.x if upright else size.y):
					solid = solid or _lit(img, j if upright else i, i if upright else j)
				bare += 0 if solid else 1
			_expect(out, "%s at %s is drawn exactly its rect, something of it all the way along" % [kind, size], [img.get_size(), bare], [size, 0])
	for patch in [{ "pos": Vector2(100.3, 80.6), "radius": 13.0 }, { "pos": Vector2(61.0, 40.0), "radius": 22.0 }]:
		var bog: Image = Painter.bog_image(patch, Painter.LOOKS.swamp.bog)
		var at: Vector2i = Painter.disc_rect(patch).position
		var outside := 0
		var painted := 0
		var inside := 0
		for y in bog.get_height():
			for x in bog.get_width():
				var within: bool = (Vector2(at.x + x, at.y + y) + Vector2(0.5, 0.5)).distance_to(patch.pos) < patch.radius
				inside += 1 if within else 0
				painted += 1 if _lit(bog, x, y) else 0
				outside += 1 if _lit(bog, x, y) and not within else 0
		_expect(out, "a bog of radius %d is painted only where it slows, and over most of that" % patch.radius, [outside, float(painted) / inside > 0.8], [0, true])
	var ground := Image.create_empty(480, 270, false, Image.FORMAT_RGBA8)
	var grove := Rect2i(350, 8, 122, 254)
	TerrainPainter.paint_grove(ground, grove)
	var missed := 0
	var far := 0
	var reach: int = TerrainPainter.GROVE_EDGE.max() + TerrainPainter.GROVE_SEAM
	for y in 270:
		for x in 480:
			var dark := _lit(ground, x, y)
			missed += 1 if grove.has_point(Vector2i(x, y)) and not dark else 0
			far += 1 if dark and not grove.grow(reach).has_point(Vector2i(x, y)) else 0
	_expect(out, "the grove's ground covers its rect and reaches no further than its ragged edge and seam", [missed, far], [0, 0])
	_expect(out, "its side by the map's edge stays straight, its side toward the field does not", [_lit(ground, 473, 100), _lit(ground, 349, 34) or _lit(ground, 349, 35)], [false, true])
	var block := Image.create_empty(4, 3, false, Image.FORMAT_RGBA8)
	block.fill(Color.WHITE)
	var rim: Image = TerrainPainter.rim(block)
	_expect(out, "an obstacle's rim is a ring one pixel outside it: bigger by one all round, clear inside, no corners", [rim.get_size(), _lit(rim, 1, 0), _lit(rim, 2, 2), _lit(rim, 0, 0)], [Vector2i(6, 5), true, false, false])
	return out


## Every picture an enemy is drawn with (Painter._kind: each kind and each boss's decoys, at every tier it comes at,
## both frames, as is, mirrored, white and mirrored white) is in the atlas and is that frame's own shape, pixel for
## pixel: none is missing, none is a blank or filled box. The coloured ones have colour; only the white ones (a blow's
## flash, a mark's blink, a gargoyle turned to stone) are white.
static func _enemy_pictures() -> Array:
	var out := []
	var atlas: Image = Sprites.atlas_image()
	var kinds: Array = Config.ENEMY_TYPES.keys()
	for kind in Looks.DECOYS:
		if not kinds.has(Looks.DECOYS[kind]):
			kinds.append(Looks.DECOYS[kind])
	for kind in kinds:
		var tiers: int = 1 + Sprites.TIERS.get(kind, []).size()
		for frame in Looks.FRAMES:
			var name: String = frame % kind
			for tier in range(1, tiers + 1):
				var coloured := Sprites.tiered(name, tier)
				for way in [[coloured, false, false], [coloured + "<", true, false], [name + "!", false, true], [name + "<!", true, true]]:
					var problem := _picture_problem(atlas, way[0], coloured, way[1], way[2])
					if problem != "":
						out.append("%s: %s" % [way[0], problem])
	return out


## What is wrong with the picture under key, drawn for the sprite (mirrored, white), or "" when it is right.
static func _picture_problem(atlas: Image, key: String, sprite: String, mirrored: bool, white: bool) -> String:
	if not Sprites.has_picture(key):
		return "no picture under this key (it would be drawn as nothing, or crash)"
	var tex = Sprites.picture(key)
	var want: Image = Sprites.image(sprite)
	if mirrored:
		want.flip_x()
	var got: Image = atlas.get_region(Rect2i(tex.region)) if tex is AtlasTexture else tex.get_image()
	if got.get_size() != want.get_size():
		return "its picture is %s, its sprite %s" % [got.get_size(), want.get_size()]
	var lit := 0
	var whites := 0
	for y in want.get_height():
		for x in want.get_width():
			var a: bool = want.get_pixel(x, y).a > 0.5
			if a != (got.get_pixel(x, y).a > 0.5):
				return "its shape is not its sprite's (pixel %d,%d)" % [x, y]
			if a and not want.get_pixel(x, y).is_equal_approx(Sprites.PALETTE["k"]):
				lit += 1
				whites += 1 if got.get_pixel(x, y).is_equal_approx(Color.WHITE) else 0
	if lit == 0:
		return "it is blank inside its outline"
	if white and whites != lit:
		return "its white picture is not white inside its outline"
	if not white and whites == lit:
		return "its coloured picture is all white"
	return ""


## A gargoyle the keeper looks at is stone (Foes.watched): it is drawn as its own frame's shape, white tinted to
## Painter.STONE, in the standing things the night shades, and nothing is laid over it on the layer the night does
## not shade (the old grey box read as a white square with eyes out in the dark). Looked away from, its own colours.
static func _stone() -> Array:
	var out := []
	var w = World.new(1, "knight", "ruins")
	w.phase = "night"
	w.walls = []
	w.player.pos = Vector2(200.0, 135.0)
	w.player.face = Vector2.RIGHT
	var e = Enemy.new("gargoyle", w.player.pos + Vector2(40.0, 0.0), 2)
	w.enemies = [e]
	var painter = Painter.new(1)
	painter.set_look(w)
	var drawn := []
	for facing in [Vector2.RIGHT, Vector2.LEFT]:
		w.player.face = facing
		w.steps += 1
		painter._crowd(w)
		var k: Dictionary = painter._picture[0]
		var mine: Array = painter._standing(w).filter(func(s): return s[0] == e.pos.y + 4.0)
		if mine.size() != 1:
			out.append("the gargoyle is not among the standing things once (%d)" % mine.size())
			return out
		var frames: Array = k.frames[painter._frame[0]]
		drawn.append([Painter.stone(e, w), mine[0][2] == frames[painter._mirror[0] + 2], mine[0][4] == Painter.STONE])
	_expect(out, "a gargoyle looked at is drawn in its white shape tinted stone; looked away from, as it is", drawn, [[true, true, true], [false, false, false]])
	_expect(out, "nothing is laid over a gargoyle on the layer the night does not shade",
		FileAccess.get_file_as_string("res://src/art/realm_painter.gd").contains("statue"), false)
	return out
