shader_type canvas_item;
render_mode unshaded, blend_mul;

// The night's picture (src/art/night.gd, night.gdshader) laid over the field: what is under it is multiplied by the
// light there, up to its own colours. The picture holds half the light, so that it can say more than 1; the part
// over 1 is glow.gdshader's.
void fragment() {
	COLOR = vec4(min(texture(TEXTURE, UV).rgb * 2.0, vec3(1.0)), 1.0);
}
