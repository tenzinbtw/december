shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back;
// Wet ground for the Neon District: the PS1 surface (ps1_water, mipmapped nearest texels)
// plus chunky pixel reflections. A second camera, mirrored under the street, renders the
// lit windows, signs and lamps into a tiny SubViewport (neon_area.gd). Here each road
// texel looks up where it sits in that picture, and the light is posterised to 4 steps
// and broken into short horizontal dashes, like the wet streets in the references.
// The wet mask says how mirror-like the ground is (puddles most, slabs least).
#define PS1_MIPMAP
#include "res://shaders/ps1.gdshaderinc"

uniform sampler2D refl_tex : source_color, filter_nearest, repeat_disable;
uniform mat4 refl_vp;                      // reflection camera's projection * view
uniform vec2 refl_size = vec2(160.0, 90.0);
uniform sampler2D wet_tex : filter_nearest, repeat_enable;
uniform float refl_strength = 1.0;
uniform float refl_threshold = 0.1;      // ignore dim stuff (dark walls): only lights reflect

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec4 c = ps1_albedo(UV);
	ALBEDO = c.rgb;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	vec3 e = ps1_emission(UV);
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 clip = refl_vp * vec4(wp, 1.0);
	if (clip.w > 0.0) {
		vec2 ndc = clip.xy / clip.w;
		vec2 ruv = vec2(ndc.x * 0.5 + 0.5, 0.5 - ndc.y * 0.5);   // texture v runs top-down
		vec2 cell = floor(ruv * refl_size);
		if (ruv.x > 0.0 && ruv.x < 1.0 && ruv.y > 0.0 && ruv.y < 1.0) {
			vec3 r = texture(refl_tex, (cell + 0.5) / refl_size).rgb;
			float lum = max(r.r, max(r.g, r.b));
			float steps = ceil(clamp(lum * 4.0, 0.0, 4.0)) / 4.0;
			r = lum > refl_threshold ? r / max(lum, 0.001) * steps : vec3(0.0);
			// broken into dashes along each row of reflection pixels
			float run = floor((cell.x + floor(hash(vec2(cell.y, 3.1)) * 5.0)) / 3.0);
			float dash = hash(vec2(run, cell.y)) < 0.72 ? 1.0 : 0.25;
			float wet = texture(wet_tex, UV).r;
			e += r * dash * wet * refl_strength;
		}
	}
	EMISSION = e;
}
