shader_type spatial;
// Heat haze: an open cylinder around Joshpyn (far enough that the town is always in front of
// it) that redraws what's behind it shifted sideways by whole pixels, row by row, so distant
// dunes, ruins and the sphinx shimmer. Strongest in the middle of the band (around the horizon).
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float strength = 1.6;   // in screen pixels
uniform float speed = 4.0;

void fragment() {
	float band = sin(UV.y * PI);
	band = band * band;
	float row = floor(FRAGCOORD.y / 2.0);
	float w = sin(row * 0.83 + TIME * speed) * 0.65 + sin(row * 0.31 - TIME * speed * 0.6) * 0.35;
	float shift = floor(w * strength * band + 0.5);
	vec2 px = 1.0 / VIEWPORT_SIZE;
	ALBEDO = texture(screen_tex, SCREEN_UV + vec2(shift * px.x, 0.0)).rgb;
	ALPHA = 1.0;
}
