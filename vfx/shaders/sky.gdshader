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

// Folded curtains of light, cut into flat layers one over the other. Green below, violet at the top. When the rider
// looks at them, one moves over the middle of the valley, wide and bright, from the sky ahead to the one behind.
vec3 northern_lights(vec3 d, vec2 at) {
	if (d.y < 0.03) {
		return vec3(0.0);
	}
	const int LAYERS = 14;
	vec3 sum = vec3(0.0);
	float t = TIME * 0.16;
	// Noise from the place on the screen hides the steps between the layers.
	float grain = fract(52.9829189 * fract(dot(at, vec2(0.06711056, 0.00583715)))) - 0.5;
	grain *= 0.5;
	for (int i = 0; i < LAYERS; i++) {
		float h = (float(i) + grain) / float(LAYERS - 1);
		vec2 p = d.xz / (d.y + 0.16) * (0.62 + 0.30 * h) + vec2(mix(0.4, 0.13, mood_aurora), 0.0);
		p += mix(0.34, 0.16, mood_aurora) * vec2(sin(p.y * 1.7 + t), sin(p.x * 1.4 - t * 0.8)) + 0.13 * sin(p.yx * 4.3 + vec2(t * 1.9, -t * 1.6));
		float bend = p.x * 1.75 + p.y * mix(0.35, 0.04, mood_aurora);
		float line = pow(1.0 - abs(sin(bend)), mix(4.5, 2.6, mood_aurora));
		float along = p.y * 3.0 + p.x * 0.8;
		float rays = 0.62 + 0.24 * sin(along * 9.0 + 3.0 * sin(along * 2.3 + t)) + 0.14 * sin(along * 17.0 - t * 4.0);
		float part = 0.35 + 0.65 * smoothstep(-0.5, 0.7, sin(along * 0.55 + t * 1.3 + floor(bend / PI + 0.5) * 2.0));
		vec3 c = mix(vec3(0.10, 0.95, 0.42), vec3(0.06, 0.78, 0.58), smoothstep(0.15, 0.5, h));
		c = mix(c, vec3(0.72, 0.20, 0.85), smoothstep(0.45, 1.0, h));
		sum += c * line * rays * part * exp(-max(h, 0.0) * 2.1);
	}
	// Bright places keep their colour instead of turning white.
	sum *= mix(1.0, 1.0 / (1.0 + 0.16 * max(sum.g, sum.b)), mood_aurora);
	return sum * 0.9 * smoothstep(0.03, 0.13, d.y) * (0.16 + 0.44 * mood_aurora);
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
		colour += mood_sky.x * (northern_lights(d, FRAGCOORD.xy) + spark(vec2(atan(d.x, -d.z) * 26.0, d.y * 30.0)) * smoothstep(0.15, 0.3, d.y));
	}
	ALBEDO = SCREEN(colour);
}
