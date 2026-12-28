shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled;
#include "look.gdshaderinc"
// Pale winter sky with two layers of far mountains. At night there are stars and green and violet northern lights.

varying vec3 dir;

float ridge(float a, float seed) {
	return abs(sin(a * 5.0 + seed)) * 0.5 + abs(sin(a * 11.0 + seed * 2.3)) * 0.3 + abs(sin(a * 23.0 + seed * 4.1)) * 0.12;
}

float spark(vec2 at) {
	vec2 cell = floor(at);
	float seed = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5);
	vec2 off = fract(at) - vec2(0.3 + 0.4 * seed, 0.3 + 0.4 * fract(seed * 17.0));
	return step(0.80, seed) * smoothstep(0.10, 0.02, length(off)) * (0.6 + 0.4 * sin(TIME * 2.0 + seed * 90.0));
}

vec3 northern_lights(vec3 d) {
	float angle = atan(d.x, -d.z);
	float fold = 0.07 * sin(angle * 4.0 + TIME * 0.25) + 0.04 * sin(angle * 9.0 - TIME * 0.4);
	float curtain = smoothstep(0.10 + fold, 0.17 + fold, d.y) * (1.0 - smoothstep(0.20 + fold, 0.62 + fold, d.y));
	float rays = 0.55 + 0.45 * sin(angle * 38.0 + 5.0 * sin(angle * 7.0 + TIME * 0.5));
	vec3 colour = mix(vec3(0.12, 0.85, 0.48), vec3(0.45, 0.22, 0.85), smoothstep(0.18, 0.55, d.y - fold));
	return colour * curtain * rays * 0.75;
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
	colour = mix(HAZE, colour, smoothstep(-0.02, 0.09, d.y)) * mood_tint;
	if (mood_sky.x > 0.0) {
		colour *= 1.0 - 0.45 * mood_sky.x * smoothstep(0.05, 0.5, d.y);
		colour += mood_sky.x * (northern_lights(d) + spark(vec2(atan(d.x, -d.z) * 26.0, d.y * 30.0)) * smoothstep(0.15, 0.3, d.y));
	}
	ALBEDO = SCREEN(colour);
}
