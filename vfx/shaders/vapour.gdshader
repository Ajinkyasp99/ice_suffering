shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
#include "look.gdshaderinc"
// The thin white trails of the wing tips. UV.y goes from one edge to the other, and COLOR.a fades it.

void fragment() {
	float across = UV.y * 2.0 - 1.0;
	ALBEDO = SCREEN(vec3(1.0) * mix(mood_tint, vec3(1.0), 0.3));
	ALPHA = COLOR.a * (1.0 - across * across);
}
