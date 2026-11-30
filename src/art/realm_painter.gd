## How the ruins' and the heart's things look: the rubble walls, the braziers and their rings, the archers' arrows
## and lines, the shieldmen's shields and braces, the gargoyles turned to stone, the leeches' grip. Reads the world,
## never writes to it (D4). src/art/painter.gd calls ground() under what stands and overlay() on the unshaded layer.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Sprites := preload("res://src/art/sprites.gd")
const Foes := preload("res://src/sim/foes.gd")
const Realm := preload("res://src/sim/realm.gd")

## A wall is painted as flat broken stone: its top in WALL_TOP, a darker lip along its bottom WALL_LIP pixels high
## (the light falls from the top, as on every sprite), and a speck of WALL_SPECK in WALL_SPECKS of a hundred pixels.
## No dark outline: it is part of the ground, a little lighter than it, so it reads as stone and not as a creature.
const WALL_TOP := "T"
const WALL_LIP := "z"
const WALL_LIP_H := 2
const WALL_SPECK := "t"
const WALL_SPECKS := 9
const WALL_CRACK := "Z"
const WALL_RIM := 0.25 # how solid its outline is out in the dark (painted on the layer the night does not shade)
const ARROW := "a" # an arrow's line while it is drawn, and the arrow
const ARROW_LINE := [0.5, 0.25] # how solid the line is: blinking between
const ARROW_LENGTH := 6.0 # pixels of shaft behind the tip
const BRACE := "A" # a shieldman's brace before its bash
const SHIELD_AT := 7.0 # pixels from its middle the shield is painted along where it faces
const STONE := Color(0.62, 0.62, 0.66, 0.55) # the grey laid over a gargoyle that is stone right now
const RING := "F" # a lit brazier's ring
const RING_DASHES := 16
const BLINK_STEPS := 4

var _walls_for := ""
var _wall_textures: Array = [] # [texture, top-left, rim texture]


## Under what stands: the walls.
func ground(c: CanvasItem, w) -> void:
	if w.walls.is_empty():
		return
	var key := str(w.walls)
	if key != _walls_for:
		_walls_for = key
		_wall_textures = []
		for r in w.walls:
			_wall_textures.append([ImageTexture.create_from_image(wall_image(r)), r.position, ImageTexture.create_from_image(wall_rim(r))])
	for t in _wall_textures:
		c.draw_texture(t[0], t[1])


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


## Its edge, for the dark: one pixel round the rect.
static func wall_rim(r: Rect2) -> Image:
	var size := Vector2i(r.size)
	var img := Image.create_empty(maxi(1, size.x), maxi(1, size.y), false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			if x == 0 or y == 0 or x == size.x - 1 or y == size.y - 1:
				img.set_pixel(x, y, Sprites.PALETTE[WALL_SPECK])
	return img


## On the layer the night does not shade: walls' rims, braziers, arrows, shields, braces, stone, grips.
func overlay(c: CanvasItem, w, day: float) -> void:
	for t in _wall_textures if not w.walls.is_empty() else []:
		c.draw_texture(t[2], t[1], Color(1.0, 1.0, 1.0, WALL_RIM * (1.0 - day)))
	var blink: bool = (w.steps / BLINK_STEPS) % 2 == 0
	for b in w.braziers:
		var tex := Sprites.texture("brazier_lit" if b.lit > 0.0 else "brazier")
		c.draw_texture(tex, (b.pos - Vector2(tex.get_width() / 2.0, tex.get_height() - 2.0)).round())
		if b.lit > 0.0:
			_ring(c, b.pos, Realm.brazier_radius(b), Color(Sprites.PALETTE[RING], 0.35 + 0.3 * b.lit))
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
	for a in w.arrows: # a shaft with a dark fletch and a white tip, along its flight
		c.draw_line((a.pos - a.dir * ARROW_LENGTH).round(), a.pos.round(), Sprites.PALETTE["k"], 3.0)
		c.draw_line((a.pos - a.dir * ARROW_LENGTH).round(), a.pos.round(), Sprites.PALETTE[ARROW], 1.0)
		c.draw_rect(Rect2((a.pos - Vector2.ONE * 0.5).round(), Vector2.ONE * 2.0), Sprites.PALETTE["W"])


static func _ring(c: CanvasItem, at: Vector2, r: float, colour: Color) -> void:
	for i in RING_DASHES:
		var a0 := TAU * i / RING_DASHES
		c.draw_arc(at.round(), r, a0, a0 + TAU / RING_DASHES * 0.55, 4, colour, 1.0)


static func _dashes(c: CanvasItem, a: Vector2, b: Vector2, colour: Color) -> void:
	var d := b - a
	var n := int(d.length() / 8.0)
	for i in n:
		c.draw_line((a + d * (i / float(n))).round(), (a + d * ((i + 0.5) / float(n))).round(), colour, 1.0)


static func _hash(x: int, y: int) -> int:
	var h := (x * 374761393 + y * 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return h ^ (h >> 16)
