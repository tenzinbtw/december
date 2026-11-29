shader_type sky;

// Day sky for Lone Cove: banded blue gradient (posterised like a 15-bit PS1
// sky), a pale haze at the horizon and a chunky sun high over the sea (-Z).
uniform vec3 top_color : source_color = vec3(0.20, 0.50, 0.86);
uniform vec3 mid_color : source_color = vec3(0.38, 0.70, 0.93);
uniform vec3 horizon_color : source_color = vec3(0.72, 0.88, 0.95);
uniform vec3 sun_color : source_color = vec3(1.0, 0.97, 0.80);
uniform vec3 sun_dir = vec3(-0.35, 0.55, -1.0);
uniform float sun_size = 0.05;
uniform float bands = 8.0;

void sky() {
	vec3 d = EYEDIR;
	float h = clamp(d.y, -0.2, 1.0);
	float t = floor(clamp(h * 2.0, 0.0, 1.0) * bands) / bands;
	vec3 col = t < 0.3 ? mix(horizon_color, mid_color, t / 0.3) : mix(mid_color, top_color, (t - 0.3) / 0.7);
	vec3 sd = normalize(sun_dir);
	float a = acos(clamp(dot(d, sd), -1.0, 1.0));
	if (a < sun_size) {
		col = sun_color;
	} else if (a < sun_size * 1.7) {
		col = mix(col, sun_color, 0.45);   // one hard glow ring
	} else if (a < sun_size * 2.8) {
		col = mix(col, sun_color, 0.18);
	}
	COLOR = col;
}
