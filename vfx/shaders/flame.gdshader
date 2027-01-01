shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
#include "look.gdshaderinc"
#include "flying.gdshaderinc"
// The two flames of the burner. Each is a flat piece that turns to the camera round its own length.
// VERTEX: across -1 to 1, up 0 to 1. UV: where it begins. UV2.x: a number that keeps the two out of step.

uniform float burn = 0.0;

varying vec2 at;

void vertex() {
	at = VERTEX.xy;
	float size = length(MODEL_MATRIX[1].xyz);
	vec3 base = (MODEL_MATRIX * vec4(UV.x, UV.y, 0.0, 1.0)).xyz;
	vec3 up = MODEL_MATRIX[1].xyz / size;
	vec3 right = normalize(cross(up, CAMERA_POSITION_WORLD - base));
	vec3 place = base + (up * at.y * 4.9 + right * at.x * 0.95) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(place, 1.0);
}

void fragment() {
	float y = at.y;
	float n = soft_noise(vec2(at.x * 3.0 + UV2.x * 9.0, y * 4.0 - mod(TIME, 40.0) * 11.0 + UV2.x * 50.0));
	float m = soft_noise(vec2(at.x * 7.0 - 3.0, y * 9.0 - mod(TIME, 40.0) * 17.0 + UV2.x));
	float wide = 0.10 + 0.42 * pow(max(y, 0.0), 0.55) * (1.0 - 0.55 * y);
	float d = abs(at.x + (n - 0.5) * 0.5 * y) / wide;
	float body = 1.0 - smoothstep(0.45, 1.0, d + (m - 0.5) * 0.5);
	float end = 1.0 - smoothstep(0.45, 0.95, y + (n - 0.5) * 0.55 + (1.0 - burn) * 0.7);
	vec3 c = mix(vec3(1.0, 0.40, 0.06), vec3(1.0, 0.86, 0.42), 1.0 - smoothstep(0.0, 0.75, d + y * 0.35));
	// Blue where the gas comes out.
	c = mix(vec3(0.30, 0.52, 1.0), c, smoothstep(0.02, 0.17, y));
	ALBEDO = SCREEN(c * 1.12);
	ALPHA = clamp(body * end * burn * mix(0.55, 0.96, smoothstep(0.0, 0.2, y)), 0.0, 1.0);
}
