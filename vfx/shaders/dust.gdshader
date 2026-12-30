shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
#include "look.gdshaderinc"
// Smoke, breath, thrown snow, and the flames of the camp fire: a red above 1 shines by itself.

// mountain/life_dust.gd writes a grain once, when it starts, and its flight is worked out here. So the columns of its
// matrix are no turn, but: speed / start, seconds to live, size / pull down, growth / place, with the distance below zero.

uniform float clock;
uniform float travelled;

varying vec4 look;
varying float haze;

void vertex() {
	mat4 grain = MODEL_MATRIX;
	float age = clock - grain[1].x;
	float part = clamp(age / max(grain[1].y, 0.001), 0.0, 1.0);
	vec3 place = grain[3].xyz + grain[0].xyz * age;
	place.y -= 0.5 * grain[2].x * age * age;
	place.z += travelled;
	// One that is gone has no size, so nothing of it is drawn.
	float size = part < 1.0 ? max(0.01, grain[1].z + grain[2].y * age) : 0.0;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, vec4(place, 1.0));
	look = vec4(COLOR.rgb, COLOR.a * (1.0 - part) * min(1.0, part * 9.0));
	haze = haze_at(length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
}

void fragment() {
	float soft = 1.0 - smoothstep(0.1, 1.0, length(UV - 0.5) * 2.0);
	ALBEDO = SCREEN(look.r > 1.0 ? min(look.rgb, vec3(1.0)) : in_mood(look.rgb, haze, 0.25));
	ALPHA = look.a * soft * (1.0 - 0.6 * haze);
}
