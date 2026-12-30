shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
#include "look.gdshaderinc"

// One soft grain of ice powder or breath. It always faces the camera. The instance colour tints and fades it.

varying float fade;
varying vec3 tint;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
	fade = COLOR.a;
	tint = COLOR.rgb;
}

void fragment() {
	float soft = 1.0 - smoothstep(0.1, 1.0, length(UV - 0.5) * 2.0);
	vec3 colour = mix(vec3(0.86, 0.94, 1.0), vec3(1.0), soft);
	ALBEDO = SCREEN(colour * tint * mood_tint);
	ALPHA = fade * soft;
}
