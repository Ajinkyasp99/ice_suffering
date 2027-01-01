shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
#include "look.gdshaderinc"
// The propeller at full speed: a grey veil with a few broad, slow ghosts of the blades in it.

uniform float speedy = 0.0;

varying vec2 at;
varying float haze;

void vertex() {
	at = VERTEX.xy / 1.70;
	haze = haze_at(length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
}

void fragment() {
	float r = length(at);
	float a = atan(at.y, at.x);
	float ghost = pow(abs(cos(a + TIME * 5.0)), 14.0) + 0.6 * pow(abs(cos(a - TIME * 3.1 + 1.0)), 20.0);
	float tip = smoothstep(0.87, 0.90, r) * (1.0 - smoothstep(0.965, 0.98, r));
	float veil = mix(0.16, 0.05, r) + 0.17 * ghost * (1.0 - 0.5 * r);
	ALBEDO = SCREEN(in_mood(mix(vec3(0.23, 0.25, 0.29), vec3(0.95, 0.72, 0.16), tip), haze, 0.3));
	ALPHA = speedy * smoothstep(0.09, 0.13, r) * (1.0 - smoothstep(0.965, 0.98, r)) * (veil + 0.05 * tip) * (1.0 - haze);
}
