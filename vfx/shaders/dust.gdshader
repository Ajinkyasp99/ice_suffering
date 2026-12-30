shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
#include "look.gdshaderinc"
// Smoke, breath, thrown snow, and the flames of the camp fire: a red above 1 shines by itself.

varying vec4 look;
varying float haze;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
	look = COLOR;
	haze = haze_at(length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
}

void fragment() {
	float soft = 1.0 - smoothstep(0.1, 1.0, length(UV - 0.5) * 2.0);
	ALBEDO = SCREEN(look.r > 1.0 ? min(look.rgb, vec3(1.0)) : in_mood(look.rgb, haze, 0.25));
	ALPHA = look.a * soft * (1.0 - 0.6 * haze);
}
