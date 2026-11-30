## Drawing in whole field pixels: rings, discs, lines and swept bands made of 1x1 squares on the 480x270 grid, so an
## effect is pixel art like the sprites (A8: one field pixel is one pixel of art), not a smooth curve drawn at the
## window's size. Rings and discs are made once per radius as textures of white pixels and drawn tinted, so a ring
## costs one draw call however big it is.
extends RefCounted

static var _rings := {} # "radius,width" -> a ring of white pixels
static var _discs := {} # radius -> a disc of white pixels
const SWEEP_SAMPLES := 8 # points along each band's sweep that bound the pixels sweep() looks at


## A ring of whole pixels about at, r out (rounded) and width pixels thick inward.
static func ring(c: CanvasItem, at: Vector2, r: float, colour: Color, width := 1) -> void:
	var ri := maxi(1, roundi(r))
	var key := "%d,%d" % [ri, width]
	if not _rings.has(key):
		_rings[key] = ImageTexture.create_from_image(ring_image(ri, width))
	c.draw_texture(_rings[key], at.round() - Vector2(ri, ri), colour)


## The pixels of a ring. One pixel wide it is the midpoint circle's line: closed, one pixel thick even on the
## diagonals. Wider, it is the pixels whose middle rounds to a distance from r - width + 1 to r, with that line on its
## outside.
static func ring_image(r: int, width := 1) -> Image:
	var img := Image.create_empty(2 * r + 1, 2 * r + 1, false, Image.FORMAT_RGBA8)
	if width > 1:
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var d := roundi(sqrt(float(x * x + y * y)))
				if d <= r and d > r - width:
					img.set_pixel(x + r, y + r, Color.WHITE)
	var x := r
	var y := 0
	var e := 1 - r
	while x >= y:
		for p in [Vector2i(x, y), Vector2i(y, x), Vector2i(-y, x), Vector2i(-x, y), Vector2i(-x, -y), Vector2i(-y, -x), Vector2i(y, -x), Vector2i(x, -y)]:
			img.set_pixel(p.x + r, p.y + r, Color.WHITE)
		y += 1
		if e < 0:
			e += 2 * y + 1
		else:
			x -= 1
			e += 2 * (y - x) + 1
	return img


## A filled disc of whole pixels about at, r out.
static func disc(c: CanvasItem, at: Vector2, r: float, colour: Color) -> void:
	var ri := maxi(0, roundi(r))
	if not _discs.has(ri):
		_discs[ri] = ImageTexture.create_from_image(disc_image(ri))
	c.draw_texture(_discs[ri], at.round() - Vector2(ri, ri), colour)


static func disc_image(r: int) -> Image:
	var img := Image.create_empty(2 * r + 1, 2 * r + 1, false, Image.FORMAT_RGBA8)
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			if roundi(sqrt(float(x * x + y * y))) <= r:
				img.set_pixel(x + r, y + r, Color.WHITE)
	return img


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
