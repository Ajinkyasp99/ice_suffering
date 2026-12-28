shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;
#include "look.gdshaderinc"
// A soap bubble: clear in the middle, bright at the edge.

void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float band = 0.5 + 0.5 * sin(UV.y * 14.0 + TIME * 3.0);
	ALBEDO = SCREEN(mix(vec3(0.35, 0.75, 1.0), vec3(1.0), pow(rim, 3.0)));
	ALPHA = 0.06 + 0.75 * pow(rim, 2.4) + 0.05 * band;
}
