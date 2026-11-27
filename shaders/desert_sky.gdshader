shader_type sky;
// Dune Bazaar sky: bright Egyptian blue at the top, a pale sandy haze at the horizon (the same
// colour as the fog, so far dunes melt into it), stepped into flat bands joined by 4x4 Bayer
// dither on the 480x270 screen, thin streaky pixel clouds drifting slowly, and a small sun disc.

uniform vec3 top_color : source_color = vec3(0.27, 0.53, 0.84);
uniform vec3 mid_color : source_color = vec3(0.50, 0.72, 0.90);
uniform vec3 horizon_color : source_color = vec3(0.93, 0.85, 0.70);
uniform vec3 below_color : source_color = vec3(0.90, 0.78, 0.58);
uniform vec3 cloud_color : source_color = vec3(0.97, 0.96, 0.92);
uniform vec3 cloud_shade : source_color = vec3(0.80, 0.86, 0.93);
uniform float bands = 6.0;
uniform float cloud_cover = 0.6;   // 0 = none, 1 = lots
uniform float cloud_speed = 0.006;

const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

float bayer(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	return (BAYER[x + y * 4] + 0.5) / 16.0;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float th = bayer(FRAGCOORD.xy);
	vec3 c;
	if (d.y < 0.0) {
		c = mix(horizon_color, below_color, step(0.5, clamp(-d.y * 6.0, 0.0, 1.0) + th * 0.5));
	} else {
		float t = pow(clamp(d.y / 0.6, 0.0, 1.0), 0.65);
		float q = floor(t * bands + th) / bands;   // flat bands, dithered where they meet
		c = q < 0.5 ? mix(horizon_color, mid_color, q * 2.0) : mix(mid_color, top_color, (q - 0.5) * 2.0);
		// long thin clouds, like the pyramid reference
		vec2 uv = d.xz / (d.y + 0.12);
		uv += vec2(TIME * cloud_speed, TIME * cloud_speed * 0.3);
		vec2 p = uv * vec2(0.9, 5.5);
		float n = noise(p) * 0.6 + noise(p * 2.1 + 3.7) * 0.3 + noise(p * 4.3) * 0.1;
		float cut = 1.0 - cloud_cover * 0.42;
		float fade = smoothstep(0.02, 0.12, d.y);
		if (n * fade > cut + 0.06 * (th - 0.5)) {
			c = (n * fade > cut + 0.08) ? cloud_color : mix(cloud_shade, c, 0.35);
		}
	}
	if (LIGHT0_ENABLED) {
		float sd = dot(d, LIGHT0_DIRECTION);
		if (sd > 0.9993) {
			c = vec3(1.0, 0.98, 0.88);
		} else if (sd > 0.9975 + th * 0.0012) {
			c = mix(c, vec3(1.0, 0.95, 0.80), 0.55);
		}
	}
	COLOR = c;
}
