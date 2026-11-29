shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back, blend_mix, depth_draw_never;
#include "res://shaders/ps1.gdshaderinc"

// See-through (alpha-blended) surfaces: the goldfish's bowl glass and water.
// Only used where a model asks for it (CharacterModel.see_through), because
// everything else's transparency is meant to be hard-edged (ps1_cutout).
void fragment() {
	vec4 c = ps1_albedo(UV);
	ALBEDO = c.rgb;
	ALPHA = c.a;
	EMISSION = ps1_emission(UV);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
