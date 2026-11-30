## How the ruins' and the heart's things look: the rubble walls' picture (wall_image, which src/art/terrain_painter.gd
## draws with the other obstacles), the braziers and their rings, the archers' arrows and lines, the shieldmen's
## shields and braces, the gargoyles turned to stone, the leeches' grip. Reads the world, never writes to it (D4).
## src/art/painter.gd calls overlay() on the unshaded layer.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Sprites := preload("res://src/art/sprites.gd")
const Foes := preload("res://src/sim/foes.gd")
const Realm := preload("res://src/sim/realm.gd")
const Pixels := preload("res://src/art/pixels.gd")

## A wall is painted as flat broken stone: its top in WALL_TOP, a darker lip along its bottom WALL_LIP pixels high
## (the light falls from the top, as on every sprite), and a speck of WALL_SPECK in WALL_SPECKS of a hundred pixels.
## No dark outline: it is part of the ground, a little lighter than it, so it reads as stone and not as a creature.
const WALL_TOP := "T"
const WALL_LIP := "z"
const WALL_LIP_H := 2
const WALL_SPECK := "t"
const WALL_SPECKS := 9
const WALL_CRACK := "Z"
const ARROW := "a" # an arrow's line while it is drawn, and the arrow
const ARROW_LINE := [0.5, 0.25] # how solid the line is: blinking between
const ARROW_LENGTH := 6.0 # pixels of shaft behind the tip
const ARROW_FLETCH := "i" # the feather at its tail: an archer's red
const BRACE := "A" # a shieldman's brace before its bash
const SHIELD_AT := 7.0 # pixels from its middle the shield is painted along where it faces
const STONE := Color(0.62, 0.62, 0.66, 0.55) # the grey laid over a gargoyle that is stone right now
const RING := "F" # a lit brazier's ring
const RING_DASHES := 16
const BLINK_STEPS := 4

## A wall as a picture: exactly its rect, stone with a lip and a few cracks (by a hash of each pixel).
static func wall_image(r: Rect2) -> Image:
	var size := Vector2i(r.size)
	var img := Image.create_empty(maxi(1, size.x), maxi(1, size.y), false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			var h := _hash(int(r.position.x) + x, int(r.position.y) + y)
			var key := WALL_TOP
			if y >= size.y - WALL_LIP_H:
				key = WALL_LIP
			elif h % 100 < WALL_SPECKS:
				key = WALL_SPECK
			elif h % 100 < WALL_SPECKS + 3:
				key = WALL_CRACK
			img.set_pixel(x, y, Sprites.PALETTE[key])
	return img


## On the layer the night does not shade: braziers, arrows, shields, braces, stone, grips. (The walls and their rims
## in the dark are src/art/terrain_painter.gd's, with every other obstacle.)
func overlay(c: CanvasItem, w, day: float) -> void:
	var blink: bool = (w.steps / BLINK_STEPS) % 2 == 0
	for b in w.braziers:
		var tex := Sprites.texture("brazier_lit" if b.lit > 0.0 else "brazier")
		c.draw_texture(tex, (b.pos - Vector2(tex.get_width() / 2.0, tex.get_height() - 2.0)).round())
		if b.lit > 0.0:
			_ring(c, b.pos, Realm.brazier_radius(w, b), Color(Sprites.PALETTE[RING], 0.35 + 0.3 * b.lit))
	for e in w.enemies:
		if e.dead:
			continue
		match e.pattern:
			"bow":
				if e.move == "warn":
					_dashes(c, e.pos, e.move_to, Color(Sprites.PALETTE[ARROW], ARROW_LINE[0] if blink else ARROW_LINE[1]))
			"shield":
				if e.move == "warn":
					_dashes(c, e.pos, e.move_to, Color(Sprites.PALETTE[BRACE], 0.9 if blink else 0.5))
				if not e.move in ["bash", "open"]:
					var sh := Sprites.texture("shield_up")
					c.draw_texture(sh, (e.pos + e.guard * SHIELD_AT - sh.get_size() / 2.0 + Vector2(0.0, -3.0)).round())
			"statue":
				if Foes.watched(e, w):
					var look_at: Vector2 = e.pos + Vector2(-5.0, -9.0)
					c.draw_rect(Rect2(look_at.round(), Vector2(10.0, 12.0)), STONE)
	for a in w.arrows: # a pale shaft in the shared outline (a pixel of it either side), a white tip, along its flight
		var tail: Vector2 = a.pos - a.dir * ARROW_LENGTH
		var beside := Vector2(0.0, 1.0) if absf(a.dir.x) > absf(a.dir.y) else Vector2(1.0, 0.0)
		Pixels.stroke(c, tail - beside, a.pos - beside, Sprites.PALETTE["k"])
		Pixels.stroke(c, tail + beside, a.pos + beside, Sprites.PALETTE["k"])
		Pixels.stroke(c, tail - a.dir, a.pos + a.dir, Sprites.PALETTE["k"])
		Pixels.stroke(c, tail, a.pos, Sprites.PALETTE[ARROW])
		c.draw_rect(Rect2(a.pos.round(), Vector2.ONE), Sprites.PALETTE["W"])
		c.draw_rect(Rect2(tail.round(), Vector2.ONE), Sprites.PALETTE[ARROW_FLETCH])


static func _ring(c: CanvasItem, at: Vector2, r: float, colour: Color) -> void:
	Pixels.dashed_ring(c, at, r, colour, RING_DASHES)


static func _dashes(c: CanvasItem, a: Vector2, b: Vector2, colour: Color) -> void:
	Pixels.dashes(c, a, b, colour, 4, 4)


static func _hash(x: int, y: int) -> int:
	var h := (x * 374761393 + y * 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return h ^ (h >> 16)
