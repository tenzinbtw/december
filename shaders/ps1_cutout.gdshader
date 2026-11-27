shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://shaders/ps1.gdshaderinc"

// Alpha-tested (hard edged) surfaces: palm fronds, grass cards, flames, faces.
void fragment() {
	vec4 c = ps1_albedo(UV);
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	EMISSION = ps1_emission(UV);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
