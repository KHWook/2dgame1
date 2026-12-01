## The night over the field, in the art's own pixels (A8). Two pictures with one pixel for each game pixel, each the
## view and a margin: the dark and every light in it as four hard steps with a checkered seam between them
## (night.gdshader), laid over the field to multiply what is under it; and the long shadows the torch throws
## (cast.gdshader), where a shape turned and stretched away from the torch comes out as whole pixels. Working the
## light out once per game pixel instead of once per screen pixel is also what makes it cheap: the window pays one
## texture read and a multiply, whatever its size and however many lights burn. src/main.gd makes one and calls
## frame() every drawn frame; src/art/painter.gd says what the lights are and paints the shadows' shapes. Reads the
## world, never writes to it (D4).
extends Node2D

const Painter := preload("res://src/art/painter.gd")
const NightShader := preload("res://src/art/night.gdshader")
const CastShader := preload("res://src/art/cast.gdshader")
const ShadeShader := preload("res://src/art/shade.gdshader")
const GlowShader := preload("res://src/art/glow.gdshader")

const LIGHTS := 9 # the lights night.gdshader takes besides the torch: the keeper's ember and Painter.MAX_LIGHTS more
const MARGIN := Vector2(16.0, 16.0) # how far past the view the night and the shadows' picture reach: more than any shake
const ABOVE := 50 # the night's z: over everything the field paints, under the layer the night does not dim

var painter
var world = null
var shade := Sprite2D.new() # the night's picture over the field, multiplying it
var glow := Sprite2D.new() # and over that the part of the light past 1, added (glow.gdshader)
var night := ShaderMaterial.new()
var lit := SubViewport.new() # the night's picture: the view and its margin, a pixel a game pixel
var casts := SubViewport.new() # the long shadows' picture: the view and its margin, a pixel a game pixel
var caster := Node2D.new() # what paints into it
var spent := 0 # microseconds the shadows took to paint since frame() was last asked


func _init(p) -> void:
	painter = p
	night.shader = NightShader
	night.set_shader_parameter("tongues", Vector2(Painter.LIGHT_RINGS[0][0], Painter.LIGHT_RINGS[1][0]))
	night.set_shader_parameter("lick", Painter.LIGHT_LICK)
	night.set_shader_parameter("from", Painter.LIGHT_STEPS_FROM)
	night.set_shader_parameter("bright", Painter.LIGHT_STEPS)
	night.set_shader_parameter("seam", Painter.LIGHT_SEAM)
	var size: Vector2 = Painter.VIEW + MARGIN * 2.0
	for picture in [lit, casts]:
		picture.size = Vector2i(size)
		picture.disable_3d = true
		picture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		picture.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		add_child(picture)
	casts.transparent_bg = true
	var sheet := ColorRect.new() # the whole of the night's picture, painted by its shader
	sheet.size = size
	sheet.material = night
	lit.add_child(sheet)
	for layer in [[shade, ShadeShader], [glow, GlowShader]]:
		var sprite: Sprite2D = layer[0]
		sprite.texture = lit.get_texture()
		sprite.centered = false
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.z_index = ABOVE
		sprite.material = ShaderMaterial.new()
		sprite.material.shader = layer[1]
		add_child(sprite)
	caster.material = ShaderMaterial.new()
	caster.material.shader = CastShader
	caster.draw.connect(_paint_casts)
	casts.add_child(caster)
	painter.cast_layer = casts.get_texture()


## Every drawn frame: where the night lies, how dark the sky is, the torch's light (its colour, and energy as main.gd
## flickers and flares it) and the other lights, and the shadows painted again. Returns the microseconds the shadows
## took to paint since the last call (main.gd's --perf counts them as painting).
func frame(w, torch_colour: Color, energy: float) -> int:
	world = w
	var from: Vector2 = painter.cam.floor() - MARGIN # a whole pixel, so the steps and the shadows sit on the art's grid
	shade.position = from
	glow.position = from
	var ground: Color = painter.look.ground
	glow.material.set_shader_parameter("ground", Vector3(ground.r, ground.g, ground.b))
	painter.cast_from = from
	var day: float = painter.daylight(w)
	var sky: Color = painter.sky(w)
	night.set_shader_parameter("origin", from)
	night.set_shader_parameter("sky", Vector3(sky.r, sky.g, sky.b))
	night.set_shader_parameter("torch", w.torch.round())
	night.set_shader_parameter("torch_radius", w.light_radius())
	night.set_shader_parameter("torch_light", Vector3(torch_colour.r, torch_colour.g, torch_colour.b) * energy)
	night.set_shader_parameter("turns", Vector2(Painter.light_turn(w, 0), Painter.light_turn(w, 1)))
	var places := PackedVector3Array()
	var colours := PackedVector3Array()
	for light in lights(w, torch_colour, day):
		places.append(Vector3(roundf(light[0].x), roundf(light[0].y), light[1]))
		colours.append(Vector3(light[2].r, light[2].g, light[2].b))
	night.set_shader_parameter("count", places.size())
	places.resize(LIGHTS)
	colours.resize(LIGHTS)
	night.set_shader_parameter("lights", places)
	night.set_shader_parameter("colours", colours)
	caster.queue_redraw()
	var took := spent
	spent = 0
	return took


## The lights besides the torch right now, as [middle, radius, colour times energy], at most LIGHTS: the keeper's
## ember, which fades where the torch already lights them so the two never add up to a white blot, then the embers
## in flight and the lights of the finale's dark (Painter.ember_lights), which the day puts out.
func lights(w, torch_colour: Color, day: float) -> Array:
	var from_torch: float = w.player.pos.distance_to(w.torch) / w.light_radius()
	var glow: float = painter.ember_glow(w) * (1.0 - day) * (clampf(from_torch, 0.0, 1.0) if w.fuel > 0.0 else 1.0)
	var out := []
	if glow > 0.0:
		out.append([w.player.pos, painter.ember_reach(), painter.ember_colour() * glow])
	if day < 1.0:
		for light in painter.ember_lights(w):
			out.append([light[0], light[1], torch_colour * (light[2] * (1.0 - day))])
	return out.slice(0, LIGHTS)


func _paint_casts() -> void:
	if world == null:
		return
	var t0 := Time.get_ticks_usec()
	painter.paint_casts(caster, world)
	spent += Time.get_ticks_usec() - t0
