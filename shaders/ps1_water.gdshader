shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back;
// Same as ps1_opaque, but with mipmapped (still nearest) texels for the sea.
#define PS1_MIPMAP
#include "res://shaders/ps1.gdshaderinc"

void fragment() {
	vec4 c = ps1_albedo(UV);
	ALBEDO = c.rgb;
	EMISSION = ps1_emission(UV);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
