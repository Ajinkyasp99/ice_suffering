shader_type spatial;
render_mode unshaded;
#include "look.gdshaderinc"
// People, animals and things on the mountains. Like character.gdshader, with three more kinds of paint in COLOR.a:
// 0.06 marks the fur of a snow leopard that gets spots, and above 0.95 is a lamp or a window that shines by itself.

uniform float glow = 0.45; // how bright it stays at night
uniform bool spots = false;
uniform bool lamps = false;

varying vec3 world_normal;
varying vec4 paint;
varying vec3 rest; // the place on the body, whatever the pose
varying float haze;
varying vec3 place;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1) * 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

// Broken rings on the body, small full spots on head and legs, bands on the tail.
float spot_at(vec3 p) {
	if (p.z > 0.60) {
		return smoothstep(0.05, 0.35, sin(p.z * 62.0 + 1.5 * sin(p.x * 40.0)));
	}
	bool small = p.z < -0.50 || p.y < 0.34;
	vec3 q = p * (small ? vec3(44.0) : vec3(15.5, 14.5, 12.5)) + 7.0;
	vec3 cell = floor(q);
	float best = 9.0;
	float id = 0.0;
	for (int i = 0; i < 27; i++) {
		vec3 c = cell + vec3(float(i % 3), float((i / 3) % 3), float(i / 9)) - 1.0;
		float d = length(q - c - 0.25 - 0.5 * vec3(hash(c), hash(c + 3.7), hash(c + 9.1)));
		if (d < best) {
			best = d;
			id = hash(c + 5.3);
		}
	}
	if (small) {
		return (1.0 - smoothstep(0.24, 0.34, best)) * step(0.25, id);
	}
	return smoothstep(0.20, 0.29, best) * (1.0 - smoothstep(0.42, 0.52, best));
}

void vertex() {
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	haze = haze_at(length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
	paint = COLOR;
	rest = CUSTOM0.xyz;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (lamps && is_gone(passed(place, CAMERA_POSITION_WORLD), FRAGCOORD.xy)) {
		discard;
	}
	vec4 base = paint;
	if (spots && abs(base.a - 0.06) < 0.025) {
		base = vec4(mix(base.rgb, vec3(0.17, 0.16, 0.18), spot_at(rest) * 0.86), 0.0);
	}
	vec3 n = normalize(world_normal);
	float light = half_light(n);
	vec3 lit = mix(vec3(0.60, 0.68, 0.90), vec3(1.03, 1.01, 0.97), light);
	lit += vec3(0.10, 0.14, 0.18) * max(-n.y, 0.0);
	lit += vec3(0.13, 0.04, 0.01) * light * (1.0 - light) * 4.0 * (1.0 - base.a) * (1.0 - 0.9 * min(base.r, min(base.g, base.b)));
	// The northern lights shine down on everybody.
	lit += vec3(0.05, 0.42, 0.27) * mood_sky.x * mood_aurora * (0.25 + 0.75 * max(n.y, 0.0));
	vec3 colour = base.rgb * lit;
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	colour += mix(vec3(0.42, 0.66, 1.0), vec3(1.0, 0.98, 0.94), light) * edge * edge * edge * 0.26;
	vec3 sun = normalize((VIEW_MATRIX * vec4(SUN_DIR, 0.0)).xyz);
	colour += vec3(1.0, 0.98, 0.94) * pow(max(dot(NORMAL, normalize(sun + VIEW)), 0.0), mix(10.0, 80.0, base.a)) * base.a * 0.8;
	colour = in_mood(colour, haze, glow);
	if (lamps && paint.a > 0.95) {
		colour = mix(paint.rgb * mix(0.92, 1.12, mood_sky.x), HAZE * mood_tint, haze);
	}
	ALBEDO = SCREEN(colour);
}
