shader_type canvas_item;
render_mode unshaded;

// The night and every light in it, in the art's own pixels: painted into a picture with one pixel for each game
// pixel (src/art/night.gd), cut into four hard steps with a narrow checkered seam (a 4x4 Bayer pattern) where one
// step meets the next, the way pixel art fades. That picture is laid over the field and multiplies what is under
// it; what the night must not dim (eyes, telegraphs, the HUD) is on a layer above. Past a light's radius its share
// is 0: out there only the sky is left, nearly black, so what stands in the dark shows by its eyes alone.
uniform vec2 origin = vec2(0.0); // the world's point at this rectangle's top left, a whole pixel
uniform vec3 sky = vec3(0.08, 0.07, 0.16);
uniform vec2 torch = vec2(240.0, 135.0);
uniform float torch_radius = 100.0;
uniform vec3 torch_light = vec3(1.0, 0.81, 0.54); // its colour times its energy
uniform vec2 turns = vec2(0.0); // how far each ring of tongues has turned
uniform vec2 tongues = vec2(5.0, 7.0);
uniform float lick = 0.1; // how far in from the radius the edge dips between two tongues
uniform int count = 0;
uniform vec3 lights[9]; // x, y, radius
uniform vec3 colours[9]; // colour times energy
uniform vec4 from = vec4(0.10, 0.32, 0.58, 0.84); // the share of a light (1 at its middle, 0 at its radius) each step starts at
uniform vec4 bright = vec4(0.14, 0.38, 0.68, 1.0); // how bright each step is
uniform float seam = 0.035; // half the width of the checkered seam, in that share
varying vec2 at;

void vertex() {
	at = VERTEX + origin;
}

// A light's share cut into the steps: th is this pixel's place in the Bayer pattern.
float stepped(float share, float th) {
	vec4 on = step(vec4(th), clamp((vec4(share) - from) / (2.0 * seam) + 0.5, 0.0, 1.0));
	return max(max(on.x * bright.x, on.y * bright.y), max(on.z * bright.z, on.w * bright.w));
}

float share_of(float d, float r) {
	float k = min(d / max(r, 0.001), 1.0);
	return 1.0 - k * k;
}

void fragment() {
	vec2 px = floor(at);
	vec2 mid = px + 0.5;
	ivec2 cell = ivec2(mod(px, 4.0));
	const float bayer[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	float th = (bayer[cell.y * 4 + cell.x] + 0.5) / 16.0;
	vec2 to = mid - torch;
	float angle = atan(to.y, to.x);
	float d = length(to);
	vec2 edge = torch_radius * (1.0 - lick * (0.5 + 0.5 * sin((angle - turns) * tongues)));
	vec3 m = sky + stepped(0.5 * (share_of(d, edge.x) + share_of(d, edge.y)), th) * torch_light;
	for (int i = 0; i < count; i++) {
		m += stepped(share_of(length(mid - lights[i].xy), lights[i].z), th) * colours[i];
	}
	COLOR = vec4(m * 0.5, 1.0); // half the light: the picture holds up to 1, the light goes up to 2
}
