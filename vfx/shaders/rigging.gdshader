shader_type spatial;
render_mode unshaded, cull_disabled;
#include "look.gdshaderinc"
// Lines, straps, slider, handles and drogue of the parachute in one draw. Every corner finds its own place here, because
// one end hangs on the cloth and the other on the pack or in a hand. See rigging() in tools/plane/shapes.mjs.
// VERTEX: the end that does not hang on the cloth. NORMAL * UV.y: away from the middle of the line. UV.x: how far along
// to the cloth. UV2: which hand, and how much of it. CUSTOM0: two places on the cloth. COLOR.a: 0 for the slider.

uniform mat4 wing;
uniform vec3 hands[3];
uniform vec2 brake = vec2(0.0);
uniform float limp = 0.0;
uniform vec2 slider = vec2(3.3, 1.0); // height, size

const float HALF_SPAN = 4.8;
const float HANG = 7.3;
const float CHORD = 3.3;

varying vec3 paint;
varying float haze;
varying float light;

// A place on the lower skin, as in canopy.gdshader.
vec3 on_cloth(vec2 at) {
	float x = at.x * HALF_SPAN;
	float bend = smoothstep(0.60, 1.0, at.y);
	float pull = brake.x * clamp(0.45 - at.x * 1.15, 0.0, 1.0) + brake.y * clamp(0.45 + at.x * 1.15, 0.0, 1.0);
	vec3 p = vec3(x, HANG - 0.095 * x * x - limp * 0.4, (at.y - 0.36) * CHORD * (1.0 - 0.14 * at.x * at.x));
	p.yz -= bend * bend * pull * vec2(0.85, 0.30);
	return (wing * vec4(p, 1.0)).xyz;
}

void vertex() {
	vec3 low = mix(VERTEX, hands[int(UV2.x + 0.5)], UV2.y);
	vec3 p = mix(low, 0.5 * (on_cloth(CUSTOM0.xy) + on_cloth(CUSTOM0.zw)), UV.x);
	if (COLOR.a < 0.5) {
		p = vec3(VERTEX.x * slider.y, slider.x, 0.26 + VERTEX.z * slider.y);
	}
	// A line never gets thinner than the screen can show without flicker.
	float away = length((MODELVIEW_MATRIX * vec4(p, 1.0)).xyz);
	p += NORMAL * (UV.y < 0.02 ? max(UV.y, away * 0.0009) : UV.y);
	VERTEX = p;
	paint = COLOR.rgb;
	haze = haze_at(away);
	light = half_light(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	ALBEDO = SCREEN(in_mood(paint * mix(0.66, 1.05, light), haze, 0.35));
}
