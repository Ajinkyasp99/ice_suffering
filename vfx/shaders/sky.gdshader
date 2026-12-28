shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled;
#include "look.gdshaderinc"
// Pale winter sky with two layers of far mountains.

varying vec3 dir;

float ridge(float a, float seed) {
	return abs(sin(a * 5.0 + seed)) * 0.5 + abs(sin(a * 11.0 + seed * 2.3)) * 0.3 + abs(sin(a * 23.0 + seed * 4.1)) * 0.12;
}

void vertex() {
	dir = VERTEX;
}

void fragment() {
	vec3 d = normalize(dir);
	vec3 colour = mix(HAZE, to_linear(vec3(0.58, 0.81, 0.96)), smoothstep(0.02, 0.6, d.y));
	float sun = max(0.0, dot(d, normalize(vec3(-0.35, 0.32, -1.0))));
	colour += vec3(1.0, 0.93, 0.8) * (pow(sun, 24.0) * 0.28 + pow(sun, 400.0) * 0.5);
	// No mountain reaches higher, so the open sky skips the expensive part.
	if (d.y < 0.2) {
		float angle = atan(d.x, -d.z);
		float back = 0.05 + 0.15 * ridge(angle, 1.0);
		float front = 0.02 + 0.10 * ridge(angle, 4.0);
		colour = mix(colour, mix(HAZE, to_linear(vec3(0.86, 0.95, 1.0)), 0.45), 1.0 - smoothstep(back - 0.002, back + 0.002, d.y));
		colour = mix(colour, mix(HAZE, to_linear(vec3(0.60, 0.80, 0.94)), 0.5), 1.0 - smoothstep(front - 0.002, front + 0.002, d.y));
	}
	ALBEDO = SCREEN(mix(HAZE, colour, smoothstep(-0.02, 0.09, d.y)));
}
