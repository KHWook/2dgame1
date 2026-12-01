shader_type canvas_item;

// The ground, drawn on the art's own grid: every choice is made once per game pixel (one texel of the ground map),
// so a stroke is whole pixels like a sprite's, whatever size the window is. The strokes are short dashes lying on
// the 2:1 pixel diagonal (the same slope for every one, as a hand hatches), each a touch lighter than the ground,
// the ground itself, or a touch darker; by day a light dash is the paper showing where the crayon skipped. The
// ground stays quiet: a step either way, never a pattern to look at.
uniform sampler2D ground : filter_nearest, repeat_disable;
uniform vec4 paper : source_color = vec4(1.0, 0.957, 0.863, 1.0);
uniform float rough = 1.0; // game pixels the ground's colour is looked up within, so the earth's edge is not a clean curve
uniform float day = 1.0;
uniform float wash = 0.2; // by day, how far the whole ground goes toward the paper
uniform float skip = 0.24; // by day, how far a light dash goes toward it: the crayon skipped, and the paper shows
uniform float dark = 0.82; // a dark dash: the ground colour times this
uniform float light = 1.2; // a light dash
uniform float day_dark = 0.84; // a dark dash by day

// Dave Hoskins' hash12, which has no sin in it: fract(sin(x) * 43758.5) comes out in bands on some phone GPUs.
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 size = vec2(textureSize(ground, 0));
	vec2 px = floor(UV * size);
	// A dash's line: x + 2y is the same along the 2:1 diagonal, and two of those make a line two pixels thick.
	float line = floor((px.x + 2.0 * px.y) / 2.0);
	float len = 5.0 + floor(hash(vec2(line, 3.0)) * 5.0); // each line's dashes are 5 to 9 pixels long
	float dash = floor((px.x + floor(hash(vec2(line, 9.0)) * 13.0)) / len);
	float kind = hash(vec2(line, dash));
	float tone = kind < 0.2 ? 1.0 : (kind < 0.36 ? -1.0 : 0.0); // one dash in five light, one in six dark, the rest ground
	tone *= step(0.12, hash(px + 31.0)); // a dash is broken here and there, as a crayon skips
	vec2 nudge = floor((vec2(hash(px + 17.0), hash(px + 59.0)) - 0.5) * (rough * 2.0 + 0.999));
	vec3 base = texture(ground, (px + 0.5 + nudge) / size).rgb;
	vec3 by_night = base * (tone > 0.0 ? light : (tone < 0.0 ? dark : 1.0));
	vec3 by_day = mix(base * (tone < 0.0 ? day_dark : 1.0), paper.rgb, tone > 0.0 ? skip : wash);
	COLOR = vec4(mix(by_night, by_day, day), 1.0);
}
