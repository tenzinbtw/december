shader_type sky;

// Night sky: banded gradient, pixel stars, a low moon over the sea (-Z).
uniform vec3 top_color : source_color = vec3(0.02, 0.03, 0.09);
uniform vec3 mid_color : source_color = vec3(0.05, 0.08, 0.20);
uniform vec3 horizon_color : source_color = vec3(0.13, 0.17, 0.33);
uniform vec3 moon_color : source_color = vec3(0.96, 0.93, 0.80);
uniform vec3 moon_dir = vec3(0.3, 0.11, -1.0);
uniform float moon_size = 0.06;
uniform float bands = 7.0;
uniform float star_cells = 160.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void sky() {
	vec3 d = EYEDIR;
	float h = clamp(d.y, -0.2, 1.0);
	// stepped gradient = posterised like a 15-bit PS1 sky
	float t = floor(clamp(h * 2.2, 0.0, 1.0) * bands) / bands;
	vec3 col = t < 0.35 ? mix(horizon_color, mid_color, t / 0.35) : mix(mid_color, top_color, (t - 0.35) / 0.65);
	// stars on a coarse grid
	vec2 sp = vec2(atan(d.x, d.z), asin(clamp(d.y, -1.0, 1.0))) * star_cells / 3.14159;
	vec2 cell = floor(sp);
	float r = hash(cell);
	if (r > 0.985 && d.y > 0.06) {
		float tw = 0.6 + 0.4 * sin(TIME * (1.0 + r * 3.0) + r * 40.0);
		col += vec3(0.75, 0.8, 1.0) * tw * smoothstep(0.06, 0.25, d.y);
	}
	// moon: a hard disc with two chunky craters
	vec3 md = normalize(moon_dir);
	float a = acos(clamp(dot(d, md), -1.0, 1.0));
	if (a < moon_size) {
		vec3 right = normalize(cross(md, vec3(0.0, 1.0, 0.0)));
		vec3 up = cross(right, md);
		vec2 q = floor(vec2(dot(d, right), dot(d, up)) / moon_size * 8.0);
		float crater = (length(q - vec2(2.0, 1.0)) < 2.0 || length(q - vec2(-3.0, -2.0)) < 1.5) ? 0.85 : 1.0;
		col = moon_color * crater;
	} else if (a < moon_size * 1.6) {
		col += vec3(0.10, 0.11, 0.16);   // one hard halo ring
	} else if (a < moon_size * 2.4) {
		col += vec3(0.04, 0.05, 0.08);
	}
	COLOR = col;
}
