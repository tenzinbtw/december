shader_type spatial;
// Flat marks lying on the ground (footprints). The ground's vertices are snapped to the
// PS1 pixel grid, which nudges its depth around as the camera moves; a mark sitting a
// few millimetres above it would then flicker in and out. So the mark is pulled a few
// centimetres toward the camera instead, which keeps it on top without floating.
render_mode diffuse_lambert, specular_disabled, cull_disabled, depth_draw_never, blend_mix;

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_disable;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform float depth_pull = 0.08;

void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= max(0.0, 1.0 - depth_pull / max(length(v.xyz), 0.001));
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	vec4 c = texture(albedo_tex, UV) * albedo_color;
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ROUGHNESS = 1.0;
}
