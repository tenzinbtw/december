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
// gentle wind sway for grass, leaves and vines (0 = still). sway_anchor: 0 = the
// bottom of the card stays put (grass), 1 = the top stays put (hanging vines)
uniform float sway = 0.0;
uniform float sway_anchor = 0.0;
// ground decals (grass patches, road paint): drawn this many metres toward the camera so
// they never flicker against the snapped ground under them
uniform float depth_pull = 0.0;

void vertex() {
	if (sway > 0.0) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float k = mix(UV.y, 1.0 - UV.y, sway_anchor);
		float gust = sin(TIME * 1.3 + w.x * 0.35 + w.z * 0.25) * 0.7 + sin(TIME * 2.9 + w.z * 0.8) * 0.3;
		vec3 wind_dir = normalize(vec3(1.0, 0.0, 0.35));
		VERTEX += (inverse(MODEL_MATRIX) * vec4(wind_dir * gust * sway * k, 0.0)).xyz;
	}
	UV = UV * uv_scale.xy + uv_offset.xy;
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (depth_pull > 0.0) {
		view.xyz *= max(0.0, 1.0 - depth_pull / max(length(view.xyz), 0.001));
	}
	vec4 clip = PROJECTION_MATRIX * view;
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
