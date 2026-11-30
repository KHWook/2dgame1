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

const SLACK := 2 # pixels of an area whose middle lies on the polygon's very line, which either side may claim


static func run() -> Array:
	var out := []
	out.append_array(_areas())
	out.append_array(_rings())
	out.append_array(_lord_band())
	out.append_array(_tier_colours())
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
