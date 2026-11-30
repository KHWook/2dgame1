## Drawing in whole field pixels: rings, discs, lines, swept bands and marked areas made of 1x1 squares on the 480x270
## grid, so an effect is pixel art like the sprites (A8: one field pixel is one pixel of art), not a smooth curve
## drawn at the window's size. Rings and discs are made once per radius as textures of white pixels and drawn tinted,
## so a ring costs one draw call however big it is. A telegraph (what is about to hurt, and where) is drawn with
## these too: its area as a solid one-pixel border round a checkerboard (area), its rings as dashes of pixels
## (dashed_ring), its lines as pixels on and off (dashes). Nothing here costs a frame: every picture is built from
## runs along its rows (never pixel by pixel over its box) and kept, so a shape that stands still is made once.
extends RefCounted

static var _rings := {} # "radius,width,checker" -> a ring of white pixels
static var _discs := {} # radius * 2 (+ 1 on a checkerboard) -> a disc of white pixels
static var _dashed := {} # "radius,width,dashes,turn" -> a ring of dashes
static var _quarters := {} # "radius,width,checker" -> a quarter of a big ring: only the last QUARTERS
static var _areas := {} # a polygon's hash -> [its border and its inside side by side, where each goes] (area)
static var _chevrons := {} # (way, size) -> [a chevron of white pixels pointing that way, its tip in it] (chevron_picture)
static var _checker: Image # a row of every other pixel, which _run copies runs from
const SWEEP_SAMPLES := 8 # points along each band's sweep that bound the pixels sweep() looks at
const BIG := 96 # a ring wider than this is drawn as a quarter mirrored, and only the last few are kept
const QUARTERS := 6
const KEPT := 160 # pictures of dashed rings, and of areas, kept before they are thrown away to start again
const CHECKER := 1024
const DASH := 0.55 # the share of its place on a ring that a dash covers
const FORMAT := Image.FORMAT_LA8 # the pictures made by rows are white and see-through only: two bytes a pixel, not four
const TRAIL := 0.75 # how solid a wave's second ring is, of its first
const TURNS := 8 # steps a dashed ring's turn is taken in, per dash


## A ring of whole pixels about at, r out (rounded) and width pixels thick inward; checker: only every other pixel
## of it (a ring that is fading, the way pixel art fades). One wider than BIG is not kept per radius (a wave rolling
## out over the whole field would keep hundreds of big pictures): it is one quarter, drawn four times mirrored.
static func ring(c: CanvasItem, at: Vector2, r: float, colour: Color, width := 1, checker := false) -> void:
	var ri := maxi(1, roundi(r))
	if ri > BIG:
		_big_ring(c, at.round(), ri, colour, width, checker)
		return
	var key := "%d,%d,%s" % [ri, width, checker]
	if not _rings.has(key):
		var img := ring_image(ri, width)
		if checker:
			img = _picture(ring_pixels(ri, width).filter(func(p): return (p.x + p.y) & 1 == 0), ri)
		_rings[key] = ImageTexture.create_from_image(img)
	c.draw_texture(_rings[key], at.round() - Vector2(ri, ri), colour)


## The pixels of a ring. One pixel wide it is the midpoint circle's line: closed, one pixel thick even on the
## diagonals. Wider, it is the pixels whose middle rounds to a distance from r - width + 1 to r, with that line on its
## outside.
static func ring_image(r: int, width := 1) -> Image:
	return _picture(ring_pixels(r, width), r)


## A ring's pixels (ring_image's) as offsets from its middle.
static func ring_pixels(r: int, width := 1) -> Array:
	var seen := {}
	if width > 1:
		for y in range(-r, r + 1):
			var span := ring_span(r, width, absi(y))
			for x in range(span.x, span.y + 1):
				seen[Vector2i(x, y)] = true
				seen[Vector2i(-x, y)] = true
	var x := r
	var y := 0
	var e := 1 - r
	while x >= y:
		for p in [Vector2i(x, y), Vector2i(y, x), Vector2i(-y, x), Vector2i(-x, y), Vector2i(-x, -y), Vector2i(-y, -x), Vector2i(y, -x), Vector2i(x, -y)]:
			seen[p] = true
		y += 1
		if e < 0:
			e += 2 * y + 1
		else:
			x -= 1
			e += 2 * (y - x) + 1
	return seen.keys()


## A picture 2r + 1 square with these offsets from its middle lit.
static func _picture(pixels: Array, r: int) -> Image:
	var img := Image.create_empty(2 * r + 1, 2 * r + 1, false, Image.FORMAT_RGBA8)
	for p in pixels:
		img.set_pixel(p.x + r, p.y + r, Color.WHITE)
	return img


## On the row y (0 or more) from a ring's middle, the pixels from x.x to x.y (0 or more, mirrored on the other side)
## whose middle rounds to a distance from r - width + 1 to r; x.x > x.y when the row has none. In whole numbers:
## rounding to r or less is x*x + y*y <= r*r + r.
static func ring_span(r: int, width: int, y: int) -> Vector2i:
	var most := r * r + r - y * y
	if most < 0:
		return Vector2i(1, 0)
	var to := int(sqrt(float(most)))
	while to * to > most:
		to -= 1
	while (to + 1) * (to + 1) <= most:
		to += 1
	var inner := r - width
	var from := 0
	if inner >= 0:
		var least := inner * inner + inner + 1 - y * y # x*x is at least this past the ring inside this one
		if least > 0:
			from = int(ceilf(sqrt(float(least))))
			while from * from < least:
				from += 1
			while from > 0 and (from - 1) * (from - 1) >= least:
				from -= 1
	return Vector2i(from, to)


## A ring of dashes: the ring's pixels (ring_image's) kept where their angle falls in the first DASH of each of
## dashes equal places round it, the places turned by turn radians. The turn is taken in TURNS steps a place, so a
## turning ring is a handful of pictures made once each, and a still one is one.
static func dashed_ring(c: CanvasItem, at: Vector2, r: float, colour: Color, dashes: int, turn := 0.0, width := 1) -> void:
	var ri := maxi(1, roundi(r))
	var step := posmod(roundi(turn / TAU * dashes * TURNS), TURNS)
	var key := "%d,%d,%d,%d" % [ri, width, dashes, step]
	if not _dashed.has(key):
		if _dashed.size() >= KEPT:
			_dashed.clear()
		_dashed[key] = ImageTexture.create_from_image(dashed_ring_image(ri, dashes, float(step) / TURNS, width))
	c.draw_texture(_dashed[key], at.round() - Vector2(ri, ri), colour)


## The pixels of a ring of dashes, turned by turn of one place (0 to 1).
static func dashed_ring_image(r: int, dashes: int, turn := 0.0, width := 1) -> Image:
	return _picture(ring_pixels(r, width).filter(func(p): return fposmod(atan2(p.y, p.x) / TAU * dashes - turn, 1.0) < DASH), r)


## A wave rolling out: a ring width thick at r and, behind pixels inside it, a second ring one pixel wide on a
## checkerboard, fainter (TRAIL of the colour's alpha): the line and its fading wake. Past BIG both are one picture.
static func wave(c: CanvasItem, at: Vector2, r: float, colour: Color, width: int, behind: int) -> void:
	var ri := maxi(1, roundi(r))
	if ri > BIG:
		_big_ring(c, at.round(), ri, colour, width, false, behind)
		return
	ring(c, at, ri, colour, width)
	if ri - behind >= 1:
		ring(c, at, ri - behind, Color(colour, colour.a * TRAIL), 1, true)


## A ring too big to keep per radius: the quarter right of and below its middle's own column and row is made (by
## rows) and drawn four times mirrored, then that column and row. trail: a second ring that far inside, see wave().
static func _big_ring(c: CanvasItem, at: Vector2, r: int, colour: Color, width: int, checker: bool, trail := 0) -> void:
	var key := "%d,%d,%s,%d" % [r, width, checker, trail]
	if not _quarters.has(key):
		if _quarters.size() >= QUARTERS:
			_quarters.clear()
		var img := Image.create_empty(r, r, false, FORMAT)
		for y in range(1, r + 1):
			var span := ring_span(r, width, y)
			var from := maxi(1, span.x)
			_run(img, from - 1, y - 1, span.y - from + 1, (from + y) & 1 if checker else -1)
			if trail > 0 and y <= r - trail:
				span = ring_span(r - trail, 1, y)
				from = maxi(1, span.x)
				for x in range(from + ((from + y) & 1), span.y + 1, 2):
					img.set_pixel(x - 1, y - 1, Color(1.0, 1.0, 1.0, TRAIL))
		_quarters[key] = ImageTexture.create_from_image(img)
	var tex: Texture2D = _quarters[key]
	c.draw_texture(tex, at + Vector2.ONE, colour)
	c.draw_texture_rect(tex, Rect2(at + Vector2(-r, 1), Vector2(-r, r)), false, colour) # a negative size mirrors
	c.draw_texture_rect(tex, Rect2(at + Vector2(1, -r), Vector2(r, -r)), false, colour)
	c.draw_texture_rect(tex, Rect2(at + Vector2(-r, -r), Vector2(-r, -r)), false, colour)
	var span := ring_span(r, width, 0) # and the middle's own row and column
	for way in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		var a: Vector2 = at + way * span.x
		var b: Vector2 = at + way * span.y
		if not checker:
			c.draw_rect(Rect2(a.min(b), (a - b).abs() + Vector2.ONE), colour)
		if trail > 0 and (r - trail) & 1 == 0:
			c.draw_rect(Rect2(at + way * (r - trail), Vector2.ONE), Color(colour, colour.a * TRAIL))
	if checker:
		for d in range(span.x + (span.x & 1), span.y + 1, 2):
			for way in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
				c.draw_rect(Rect2(at + way * d, Vector2.ONE), colour)


## A filled disc of whole pixels about at, r out; checker: only every other pixel of it (a shadow, a mark's inside:
## see-through without the smooth alpha pixel art does not have).
static func disc(c: CanvasItem, at: Vector2, r: float, colour: Color, checker := false) -> void:
	var ri := maxi(0, roundi(r))
	var key := ri * 2 + (1 if checker else 0)
	if not _discs.has(key):
		_discs[key] = ImageTexture.create_from_image(disc_image(ri, checker))
	c.draw_texture(_discs[key], at.round() - Vector2(ri, ri), colour)


static func disc_image(r: int, checker := false) -> Image:
	var img := Image.create_empty(2 * r + 1, 2 * r + 1, false, FORMAT)
	for y in range(-r, r + 1):
		var half := ring_span(r, r + 1, absi(y)).y
		_run(img, r - half, y + r, 2 * half + 1, (half + y) & 1 if checker else -1)
	return img


## Lights a run of n pixels along a row of img from (x, y): all of them, or (skip 0 or 1) every other one, leaving
## out the first when skip is 1.
static func _run(img: Image, x: int, y: int, n: int, skip := -1) -> void:
	if n <= 0:
		return
	if skip < 0:
		img.fill_rect(Rect2i(x, y, n, 1), Color.WHITE)
		return
	if _checker == null:
		_checker = Image.create_empty(CHECKER, 1, false, FORMAT)
		for i in range(0, CHECKER, 2):
			_checker.set_pixel(i, 0, Color.WHITE)
	while n > 0:
		var part := mini(n, CHECKER - 2)
		img.blit_rect(_checker, Rect2i(skip, 0, part, 1), Vector2i(x, y))
		x += part
		n -= part
		skip = (skip + part) & 1


## The pixels inside a polygon as runs along its rows: [the first row, the rows], each row its runs as from, to
## pairs one after another. A pixel is inside when its middle is (even-odd). Each edge is walked only down the rows
## it crosses, so a long band costs its rows, not its box.
static func spans(poly: PackedVector2Array) -> Array:
	var top := INF
	var bottom := -INF
	for p in poly:
		top = minf(top, p.y)
		bottom = maxf(bottom, p.y)
	var y0 := int(ceilf(top - 0.5))
	var y1 := int(ceilf(bottom - 0.5)) - 1
	var rows := []
	for y in range(y0, y1 + 1):
		rows.append([])
	for i in poly.size():
		var p := poly[i]
		var q := poly[(i + 1) % poly.size()]
		if p.y > q.y:
			var swap := p
			p = q
			q = swap
		if p.y == q.y:
			continue
		var slope := (q.x - p.x) / (q.y - p.y)
		for y in range(maxi(y0, int(ceilf(p.y - 0.5))), mini(y1, int(ceilf(q.y - 0.5)) - 1) + 1):
			rows[y - y0].append(p.x + (y + 0.5 - p.y) * slope)
	var out := []
	for xs in rows:
		xs.sort()
		var row := PackedInt32Array()
		for i in range(0, xs.size() - 1, 2):
			var from := int(ceilf(xs[i] - 0.5))
			var to := int(ceilf(xs[i + 1] - 0.5)) - 1
			if to < from:
				continue
			if row.size() > 0 and from <= row[row.size() - 1] + 1:
				row[row.size() - 1] = maxi(to, row[row.size() - 1])
			else:
				row.append(from)
				row.append(to)
		out.append(row)
	return [y0, out]


## A polygon's area as two pictures of white pixels: [its border (the inside pixels with an outside pixel beside,
## above or below them), its inside (the rest), the pixel their top left goes on]. inside: 0 or 1 lights every other
## pixel of the inside (which of the two checkerboards, by where the pixel is on the field, so two areas laid over
## each other mesh), -1 all of it. Empty for a polygon that covers no pixel.
static func area_images(poly: PackedVector2Array, inside := 0) -> Array:
	var got := spans(poly)
	var y0: int = got[0]
	var rows: Array = got[1]
	var x0 := 1 << 30
	var x1 := -(1 << 30)
	for row in rows:
		if row.size() > 0:
			x0 = mini(x0, row[0])
			x1 = maxi(x1, row[row.size() - 1])
	if x1 < x0:
		return []
	var border := Image.create_empty(x1 - x0 + 1, rows.size(), false, FORMAT)
	var middle := Image.create_empty(x1 - x0 + 1, rows.size(), false, FORMAT)
	var none := PackedInt32Array()
	for i in rows.size():
		var row: PackedInt32Array = rows[i]
		var above: PackedInt32Array = rows[i - 1] if i > 0 else none
		var below: PackedInt32Array = rows[i + 1] if i + 1 < rows.size() else none
		for j in range(0, row.size(), 2):
			border.fill_rect(Rect2i(row[j] - x0, i, row[j + 1] - row[j] + 1, 1), Color.WHITE)
			for a in range(0, above.size(), 2):
				for b in range(0, below.size(), 2):
					var from := maxi(row[j] + 1, maxi(above[a], below[b]))
					var to := mini(row[j + 1] - 1, mini(above[a + 1], below[b + 1]))
					if to < from:
						continue
					border.fill_rect(Rect2i(from - x0, i, to - from + 1, 1), Color(0, 0, 0, 0))
					_run(middle, from - x0, i, to - from + 1, -1 if inside < 0 else (from + y0 + i + inside) & 1)
	return [border, middle, Vector2(x0, y0)]


## A marked area (where something is about to hurt) in whole pixels: the polygon's border one pixel wide in edge,
## its inside in fill, on a checkerboard (inside 0 or 1, see area_images) or solid (-1). The pictures are kept by the
## polygon itself: one that does not move is made once, however many frames it shows.
static func area(c: CanvasItem, poly: PackedVector2Array, fill: Color, edge: Color, inside := 0) -> void:
	if poly.size() < 3:
		return
	var key := [poly, inside].hash()
	if not _areas.has(key):
		if _areas.size() >= KEPT:
			_areas.clear()
		var got := area_images(poly, inside)
		if got.is_empty():
			_areas[key] = []
		else: # both pictures side by side in one texture: one upload when a band is made anew
			var size: Vector2i = got[0].get_size()
			var both := Image.create_empty(size.x * 2, size.y, false, FORMAT)
			both.blit_rect(got[0], Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
			both.blit_rect(got[1], Rect2i(Vector2i.ZERO, size), Vector2i(size.x, 0))
			_areas[key] = [ImageTexture.create_from_image(both), Rect2(got[2], size)]
	var kept: Array = _areas[key]
	if kept.is_empty():
		return
	var at: Rect2 = kept[1]
	if fill.a > 0.0:
		c.draw_texture_rect_region(kept[0], at, Rect2(Vector2(at.size.x, 0.0), at.size), fill)
	if edge.a > 0.0:
		c.draw_texture_rect_region(kept[0], at, Rect2(Vector2.ZERO, at.size), edge)


## A dashed line of whole pixels from a to b: on pixels lit, then off pixels not, starting phase pixels into that.
## Lit pixels next to each other on one row or one column are one rectangle.
static func dashes(c: CanvasItem, a: Vector2, b: Vector2, colour: Color, on := 4, off := 4, phase := 0) -> void:
	var from := a.round()
	var to := b.round()
	var n := int(maxf(absf(to.x - from.x), absf(to.y - from.y)))
	var step := (to - from) / maxi(1, n) # from one pixel of the line to the next
	var period := on + off
	for start in range(-posmod(phase, period), n + 1, period): # dash by dash: each is its first to its last pixel
		var i := maxi(0, start)
		var end := mini(n, start + on - 1)
		if end < i:
			continue
		var first := (from + step * i).round()
		var last := (from + step * end).round()
		if first.x != last.x and first.y != last.y: # it steps aside on the way: a rectangle for each straight piece
			for j in range(i + 1, end + 1):
				var p := (from + step * j).round()
				var before := (from + step * (j - 1)).round()
				if p.x != before.x and p.y != before.y:
					c.draw_rect(Rect2(first.min(before), (first - before).abs() + Vector2.ONE), colour)
					first = p
		c.draw_rect(Rect2(first.min(last), (first - last).abs() + Vector2.ONE), colour)


## A chevron of whole pixels with its tip on tip, pointing along way: two arms size pixels back and size to each
## side. One picture per way it points (to a hundredth) and size, so the dozen sliding along a band are a dozen
## draws of one picture.
static func chevron(c: CanvasItem, tip: Vector2, way: Vector2, size: float, colour: Color) -> void:
	var kept := chevron_picture(way, size)
	c.draw_texture(kept[0], tip.round() - kept[1], colour)


## A chevron's picture and how far its tip is in from its top left: [texture, offset]. For drawing many of one.
static func chevron_picture(way: Vector2, size: float) -> Array:
	var key := Vector3i(roundi(way.x * 100.0), roundi(way.y * 100.0), roundi(size * 4.0))
	if not _chevrons.has(key):
		if _chevrons.size() >= KEPT:
			_chevrons.clear()
		var half := int(ceilf(size * 1.5)) + 1
		var img := Image.create_empty(2 * half + 1, 2 * half + 1, false, Image.FORMAT_RGBA8)
		for arm in [1.0, -1.0]:
			var to: Vector2 = (-way * size + way.orthogonal() * size * arm).round()
			var n := int(maxf(absf(to.x), absf(to.y)))
			for i in n + 1:
				var p := (to * (float(i) / maxi(1, n))).round()
				img.set_pixel(int(p.x) + half, int(p.y) + half, Color.WHITE)
		_chevrons[key] = [ImageTexture.create_from_image(img), Vector2(half, half)]
	return _chevrons[key]


## A line of whole pixels in one colour, its pixels that share a row or a column drawn as one rectangle.
static func stroke(c: CanvasItem, a: Vector2, b: Vector2, colour: Color) -> void:
	dashes(c, a, b, colour, 1, 0)


## A line of whole pixels from a to b, coloured along it: colours[0] at a (its head), the last at b (its tail).
static func line(c: CanvasItem, a: Vector2, b: Vector2, colours: Array) -> void:
	var from := a.round()
	var to := b.round()
	var n := int(maxf(absf(to.x - from.x), absf(to.y - from.y)))
	for i in n + 1:
		var t := float(i) / maxi(1, n)
		var colour: Color = colours[mini(colours.size() - 1, int(t * colours.size()))]
		c.draw_rect(Rect2(from.lerp(to, t).round(), Vector2.ONE), colour)


## A swept band (a blade's smear) as whole pixels: bands nest in from the outer radius r about centre, each
## [angle at its tail, width at its head, colour], drawn narrowest on top, between its tail and head (the blade's
## angle). A band is SMEAR_TAIL of its width at its tail and its full width at the head; where a pixel lies along a
## band from tail (0) to head (1) is u, and pixels under dither of the widest band's tail are left out on a
## checkerboard, the way pixel art fades. Runs of one colour along a row are drawn as one rectangle.
static func sweep(c: CanvasItem, centre: Vector2, r: float, head: float, bands: Array, tail_share: float, dither: float) -> void:
	if bands.is_empty():
		return
	var widest := 0.0
	for b in bands:
		widest = maxf(widest, b[1])
	var inner := maxf(0.0, r - widest - 1.0)
	var mid := centre.round()
	var box := Rect2(Vector2.from_angle(head) * r, Vector2.ZERO) # the sector's bounds: only its pixels are looked at
	for b in bands:
		for i in SWEEP_SAMPLES + 1:
			var along := Vector2.from_angle(lerpf(b[0], head, float(i) / SWEEP_SAMPLES))
			box = box.expand(along * (r + 1.0)).expand(along * inner)
	box = box.grow(1.0)
	var top := int(floorf(-r - 1.0))
	for y in range(maxi(top, int(floorf(box.position.y))), mini(-top, int(ceilf(box.end.y))) + 1):
		var fy := float(y)
		if absf(fy) > r + 1.0:
			continue
		var outer_x := sqrt(maxf(0.0, (r + 1.0) * (r + 1.0) - fy * fy))
		var inner_x := sqrt(maxf(0.0, inner * inner - fy * fy)) if absf(fy) < inner else 0.0
		var run_from := 0
		var run_colour := Color(0, 0, 0, 0)
		var run_len := 0
		for x in range(maxi(int(floorf(-outer_x)), int(floorf(box.position.x))), mini(int(ceilf(outer_x)), int(ceilf(box.end.x))) + 1):
			var colour := Color(0, 0, 0, 0)
			if absf(float(x)) >= inner_x - 1.0:
				colour = _band_colour(Vector2(x, y), r, head, bands, tail_share, dither, (x + y) & 1)
			if colour != run_colour or run_len == 0:
				if run_len > 0 and run_colour.a > 0.0:
					c.draw_rect(Rect2(mid + Vector2(run_from, y), Vector2(run_len, 1.0)), run_colour)
				run_from = x
				run_colour = colour
				run_len = 1
			else:
				run_len += 1
		if run_len > 0 and run_colour.a > 0.0:
			c.draw_rect(Rect2(mid + Vector2(run_from, y), Vector2(run_len, 1.0)), run_colour)


## The colour of the pixel at offset p (its middle) in sweep()'s bands, or clear.
static func _band_colour(p: Vector2, r: float, head: float, bands: Array, tail_share: float, dither: float, odd: int) -> Color:
	var d := p.length()
	if d > r or d < 0.5:
		return Color(0, 0, 0, 0)
	var depth := r - d
	var angle := p.angle()
	var out := Color(0, 0, 0, 0)
	for i in bands.size(): # widest first, each laid over the last, as the bands' polygons would be
		var b: Array = bands[i]
		var span: float = head - b[0]
		if absf(span) < 0.01:
			continue
		var u: float = 1.0 - fposmod((head - angle) * signf(span), TAU) / absf(span)
		if u < 0.0 or u > 1.0:
			continue
		if depth >= b[1] * lerpf(tail_share, 1.0, u):
			continue
		if i == 0 and u < dither and odd == 1:
			return Color(0, 0, 0, 0)
		out = b[2] if out.a <= 0.0 else out.blend(b[2])
	return out
