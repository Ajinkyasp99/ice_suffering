shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
#include "look.gdshaderinc"
// The glass of the goggles: dark blue on the forehead, clear enough to see the eyes when it is worn.

uniform float slide = 0.0;
uniform float thick = 1.0;
uniform float glint = -1.0; // where the light runs over it

varying vec2 at;

void vertex() {
	VERTEX.z += slide;
	at = UV;
}

void fragment() {
	float up = clamp(at.y / 0.37 + 0.5, 0.0, 1.0);
	float line = at.x * 0.9 + at.y;
	float still = smoothstep(0.035, 0.0, abs(line - 0.20)) * 0.55 + smoothstep(0.014, 0.0, abs(line - 0.12)) * 0.4;
	float white = clamp(still + smoothstep(0.13, 0.0, abs(line - glint)), 0.0, 1.0);
	vec3 colour = mix(mix(vec3(0.10, 0.34, 0.80), vec3(0.45, 0.80, 1.0), up), vec3(1.0), white);
	ALBEDO = SCREEN(in_mood(colour, 0.0, 0.55));
	ALPHA = mix(mix(0.30, 0.90, thick), 0.95, white);
}
