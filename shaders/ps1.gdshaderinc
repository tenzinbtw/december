// Shared PS1-style surface code. Included by ps1_opaque / ps1_cutout.
// - nearest-neighbour texture sampling (chunky texels)
// - optional vertex snapping to a low-res screen grid (the PS1 "wobble"),
//   strength from the global uniform ps1_snap (0 = off, 1 = 1 px grid, 2 = 2 px grid...)
global uniform float ps1_snap;

#ifdef PS1_MIPMAP
// big surfaces seen at a glancing angle (the sea): blend down to smaller copies of
// the texture in the distance so far-off texels don't sparkle as the camera turns
uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable;
#else
uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
#endif
uniform bool has_albedo_tex = false;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D emission_tex : source_color, filter_nearest, repeat_enable;
uniform bool has_emission_tex = false;
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform vec3 uv_scale = vec3(1.0);
uniform vec3 uv_offset = vec3(0.0);

void vertex() {
	UV = UV * uv_scale.xy + uv_offset.xy;
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	if (ps1_snap > 0.0 && clip.w > 0.0) {
		vec2 grid = VIEWPORT_SIZE * 0.5 / ps1_snap;
		clip.xy = floor(clip.xy / clip.w * grid + 0.5) / grid * clip.w;
	}
	POSITION = clip;
}

vec4 ps1_albedo(vec2 uv) {
	vec4 c = albedo_color;
	if (has_albedo_tex) {
		c *= texture(albedo_tex, uv);
	}
	return c;
}

vec3 ps1_emission(vec2 uv) {
	vec3 e = emission_color * emission_energy;
	if (has_emission_tex) {
		e *= texture(emission_tex, uv).rgb;
	}
	return e;
}
