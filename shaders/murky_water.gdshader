shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back;
// Rust Yards water: the ps1 look (nearest, mipmapped, vertex snap) on murky, slowly
// drifting water. Two copies of the texture slide past each other so the scum and
// ripples crawl.
#define PS1_MIPMAP
#include "res://shaders/ps1.gdshaderinc"

uniform vec2 drift = vec2(0.012, 0.005);

void fragment() {
	vec4 a = ps1_albedo(UV + drift * TIME);
	vec4 b = ps1_albedo(UV * 0.73 + vec2(0.31, 0.17) - drift.yx * TIME * 0.8);
	// keep whichever is darker: the dark ripples of both layers show, never a blend
	ALBEDO = min(a.rgb, b.rgb + 0.04);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
