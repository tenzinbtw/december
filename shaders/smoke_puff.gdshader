shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Smoke and smog puffs for CPUParticles3D: camera-facing, chunky nearest texels, and
// faded in and out with a fixed 4x4 Bayer dither (like the textures) instead of smooth
// see-through. The particle colour ramp's alpha drives the fade.

uniform sampler2D puff_tex : source_color, filter_nearest;
uniform vec4 tint : source_color = vec4(0.4, 0.37, 0.33, 1.0);

void vertex() {
	// billboard, keeping the particle's size and spin
	mat4 m = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	m = m * mat4(vec4(cos(INSTANCE_CUSTOM.x), -sin(INSTANCE_CUSTOM.x), 0.0, 0.0), vec4(sin(INSTANCE_CUSTOM.x), cos(INSTANCE_CUSTOM.x), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	float a = texture(puff_tex, UV).a * COLOR.a * tint.a;
	const float bayer[16] = float[](0., 8., 2., 10., 12., 4., 14., 6., 3., 11., 1., 9., 15., 7., 13., 5.);
	ivec2 p = ivec2(FRAGCOORD.xy) % 4;
	if (a <= (bayer[p.y * 4 + p.x] + 0.5) / 16.0) {
		discard;
	}
	ALBEDO = tint.rgb * COLOR.rgb;
}
