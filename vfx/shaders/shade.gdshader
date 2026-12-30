shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "look.gdshaderinc"
// Soft shadows on the snow, under people, animals and houses. The instance colour says how strong.

varying float strong;
varying float haze;

void vertex() {
	strong = COLOR.a;
	haze = haze_at(length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
}

void fragment() {
	float soft = 1.0 - smoothstep(0.25, 1.0, length(UV - 0.5) * 2.0);
	ALBEDO = SCREEN(vec3(0.20, 0.36, 0.58) * mood_tint);
	ALPHA = strong * soft * (1.0 - haze) * (1.0 - 0.45 * mood_sky.x);
}
