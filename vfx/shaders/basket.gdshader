shader_type spatial;
render_mode unshaded, cull_disabled;
#include "look.gdshaderinc"
#include "flying.gdshaderinc"
#include "shine.gdshaderinc"
// The woven basket, the burner, the fuel bottles and the cables of the hot air balloon, in one draw, from tools/balloon.
// UV: metres on the wicker. UV2: shine, and 1 for wicker. COLOR: paint, and 0 in A for what sways with the cloth.

uniform mat4 sway = mat4(1.0);
uniform float burn = 0.0;
uniform bool waits = true; // dissolves when it is passed

varying vec3 world_normal;
varying vec3 place;
varying vec3 paint;
varying float high;

void vertex() {
	if (COLOR.a < 0.5) {
		VERTEX = (sway * vec4(VERTEX, 1.0)).xyz;
		NORMAL = mat3(sway) * NORMAL;
	}
	high = VERTEX.y;
	paint = COLOR.rgb;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	// Willow rods that go in front of and behind thicker upright ones.
	vec2 p = UV / vec2(0.155, 0.072);
	vec2 blur = fwidth(p);
	if (waits && is_gone(passed(place, CAMERA_POSITION_WORLD), FRAGCOORD.xy)) {
		discard;
	}
	vec3 to_eye = CAMERA_POSITION_WORLD - place;
	float far = length(to_eye);
	bool inside = !FRONT_FACING;
	vec3 n = normalize(world_normal) * (inside ? -1.0 : 1.0);
	vec3 colour;
	if (UV2.y > 0.5) {
		float row = floor(p.y);
		float over = cos(3.14159 * (p.x + row));
		float rod = sin(3.14159 * fract(p.y));
		float see = 1.0 - smoothstep(0.35, 0.95, blur.y);
		float tone = speckle(vec2(row, floor((p.x + row) * 0.5)));
		float band = mix(0.81, 1.0, step(0.5, fract(UV.y / 0.44 + 0.1)));
		float gap = smoothstep(0.05, 0.45, rod * (0.55 + 0.45 * over));
		vec3 straw = mix(vec3(0.62, 0.40, 0.19), vec3(0.86, 0.63, 0.35), tone) * mix(0.42, 1.08, gap);
		vec3 even = vec3(0.61, 0.41, 0.205) * (0.86 + 0.24 * over * (1.0 - smoothstep(0.35, 0.9, blur.x)));
		n = normalize(n + vec3(0.0, 1.0, 0.0) * cos(3.14159 * fract(p.y)) * 0.55 * see);
		vec3 light = mix(vec3(0.55, 0.62, 0.80), vec3(1.12, 1.06, 0.96), half_light(n)) + vec3(0.10, 0.12, 0.15) * max(-n.y, 0.0);
		colour = mix(even, straw, see) * band * light * (0.80 + 0.20 * smoothstep(0.0, 0.35, high));
	} else {
		colour = polished(paint, UV2.x, n, to_eye / far);
	}
	// Inside the basket it is darker further down, and the flame lights what is under it.
	colour *= inside && UV2.y > 0.5 ? 0.36 + 0.5 * smoothstep(0.2, 1.3, high) : 1.0;
	vec3 lamp = paint * vec3(1.0, 0.60, 0.26) * burn * 0.22;
	float haze = haze_at(far);
	ALBEDO = SCREEN(in_mood(colour, haze, 0.35) + lamp * (1.0 - haze));
}
