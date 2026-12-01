shader_type canvas_item;
render_mode unshaded, blend_add;

// The part of the night's picture over 1 (the torch's warm middle: its light is more red than a colour can be
// multiplied to), added over the field as that much of the ground's own colour. On the ground that is exactly the
// brighter ground the light would make; on what stands there it is a faint warm haze. Reading the screen back to
// multiply it past 1 would cost a copy of the whole window every frame.
uniform vec3 ground = vec3(0.18, 0.29, 0.21);

void fragment() {
	COLOR = vec4(max(texture(TEXTURE, UV).rgb * 2.0 - 1.0, vec3(0.0)) * ground, 1.0);
}
