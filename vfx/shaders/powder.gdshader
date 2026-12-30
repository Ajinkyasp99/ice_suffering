shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
#include "look.gdshaderinc"

// One soft grain of ice powder or breath. It always faces the camera. The instance colour tints and fades it.
// vfx/snow_spray.gd writes a grain once, when it starts, and its flight is worked out here. So the columns of its matrix
// are no turn, but: speed / start, seconds to live, size / weight, carry, metres travelled at the start / place.

uniform float clock;
uniform float travelled;

varying float fade;
varying vec3 tint;

void vertex() {
	mat4 grain = MODEL_MATRIX;
	float age = clock - grain[1].x;
	float part = clamp(age / max(grain[1].y, 0.001), 0.0, 1.0);
	vec3 place = grain[3].xyz + grain[0].xyz * age;
	place.y -= 0.5 * grain[2].x * age * age;
	// The powder keeps some of the rider's speed, so it falls behind gently.
	place.z += (travelled - grain[2].z) * grain[2].y;
	// One that is gone has no size, so nothing of it is drawn.
	float size = part < 1.0 ? grain[1].z * (1.0 + 0.8 * part) : 0.0;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, vec4(place, 1.0));
	fade = COLOR.a * (1.0 - part);
	tint = COLOR.rgb;
}

void fragment() {
	float soft = 1.0 - smoothstep(0.1, 1.0, length(UV - 0.5) * 2.0);
	vec3 colour = mix(vec3(0.86, 0.94, 1.0), vec3(1.0), soft);
	ALBEDO = SCREEN(colour * tint * mood_tint);
	ALPHA = fade * soft;
}
