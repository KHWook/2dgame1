shader_type canvas_item;
render_mode unshaded;

// A long shadow, drawn into the casts' own picture (src/art/night.gd), which has one pixel for each game pixel:
// whatever is turned and stretched to lie away from the torch comes out as whole pixels. A shadow is its sprite's
// shape and nothing of its colours; where it is fading (its alpha, set by the painter) it thins out on a 4x4
// Bayer pattern and is never see-through by degrees.
void fragment() {
	ivec2 cell = ivec2(mod(FRAGCOORD.xy, 4.0));
	const float bayer[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	float th = (bayer[cell.y * 4 + cell.x] + 0.5) / 16.0;
	float solid = step(0.5, texture(TEXTURE, UV).a) * step(th, COLOR.a);
	COLOR = vec4(solid);
}
