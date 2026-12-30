shader_type spatial;
render_mode unshaded, cull_disabled;
#include "look.gdshaderinc"
// A banner or a line of little flags that moves in the wind. One row of the picture for each kind.

uniform sampler2D pictures : filter_linear_mipmap;
uniform float row = 0.0;

varying float fold;
varying float haze;

void vertex() {
	float hang = 4.0 * UV.x * (1.0 - UV.x);
	float swing = UV.x * 9.0 - TIME * 4.5 + UV.y;
	VERTEX.z += 0.13 * hang * sin(swing);
	VERTEX.y -= 0.16 * hang;
	fold = cos(swing) * hang;
	haze = haze_at(length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
}

void fragment() {
	vec4 look = texture(pictures, vec2(FRONT_FACING ? UV.x : 1.0 - UV.x, (row + UV.y) / 4.0));
	if (look.a < 0.4) {
		discard;
	}
	ALBEDO = SCREEN(in_mood(look.rgb * (0.97 + 0.11 * fold), haze, 0.45));
}
