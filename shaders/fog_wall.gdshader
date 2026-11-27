shader_type spatial;
// A bank of drifting mist on a vertical card. Several cards one behind another make a
// fog wall that hides what's past it (used to separate areas). Alpha is stepped with a
// 4x4 Bayer pattern so it stays chunky and PS1-like instead of smooth.
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;

uniform vec4 fog_color : source_color = vec4(0.62, 0.68, 0.82, 1.0);
uniform float density = 0.85;
uniform float speed = 0.04;
uniform float seed = 0.0;
// fog stops (with a short fade) where world z drops below this, e.g. at a cliff edge
uniform float min_z = -100000.0;

varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float along = wpos.x + wpos.z;
	vec2 p = vec2(along * 0.25 + TIME * speed + seed * 7.0, wpos.y * 0.35 - TIME * speed * 0.5);
	float n = noise(p) * 0.6 + noise(p * 2.3 + 3.1) * 0.4;
	float height = 1.0 - UV.y;                         // 0 at the bottom of the card
	float a = density * (0.55 + 0.6 * n) * pow(1.0 - height, 1.3);
	a *= smoothstep(0.0, 0.06, UV.x) * smoothstep(1.0, 0.94, UV.x);
	a *= smoothstep(min_z, min_z + 0.8, wpos.z);
	// thin out when the camera is right inside it
	a *= smoothstep(0.6, 3.0, distance(CAMERA_POSITION_WORLD, wpos));
	// chunky stepped alpha with ordered dither (screen space, at the low internal resolution)
	ivec2 q = ivec2(FRAGCOORD.xy) % 4;
	int b[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	float thr = (float(b[q.y * 4 + q.x]) + 0.5) / 16.0;
	a = floor(a * 4.0 + thr) / 4.0;
	ALBEDO = fog_color.rgb;
	ALPHA = clamp(a, 0.0, 1.0);
}
