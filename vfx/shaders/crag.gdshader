shader_type spatial;
render_mode unshaded;
#include "look.gdshaderinc"
// The large rocks on the mountains, track/crag_*.res from tools/godot/bake_crags.gd. The same stone as the walls of the
// gorge in cliff.gdshader.

uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 at; // metres on the rock, another part of the pattern for each
varying vec3 own_normal;
varying vec3 world_normal;
varying float open;
varying float haze;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	// The root goes up and down with the mountain and never changes, unlike its place along the way.
	at = VERTEX * length(MODEL_MATRIX[1].xyz) + vec3(0.0, 0.0, mod(root.x * 7.0 + root.y * 3.0, 400.0));
	own_normal = NORMAL;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	open = COLOR.r;
	haze = haze_at(length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
}

// The picture lies on the sides of the rock. The side that looks to the valley and the two others melt at the corners.
float painted(vec2 scale, float side) {
	return mix(texture(noise_map, at.zy * scale).r, texture(noise_map, at.xy * scale + 0.37).r, side);
}

void fragment() {
	vec3 n = normalize(world_normal);
	float side = smoothstep(0.35, 0.65, abs(own_normal.z) / (abs(own_normal.x) + abs(own_normal.z) + 0.001));
	float broad = painted(vec2(0.012, 0.020), side);
	float grain = painted(vec2(0.055, 0.085), side);
	float fine = painted(vec2(0.19, 0.24), side);
	// Thin layers, a little bent, and cracks that run down.
	float bed = texture(noise_map, vec2((at.x + at.z) * 0.006, at.y * 0.11 + broad * 0.25)).r;
	float crack = 1.0 - smoothstep(0.0, 0.09, abs(painted(vec2(0.085, 0.009), side) - 0.5));
	float light = half_light(normalize(n + (vec3(grain, fine, broad) - 0.5) * vec3(0.9, 0.8, 0.9)));

	vec3 stone = mix(vec3(0.33, 0.35, 0.40), vec3(0.62, 0.60, 0.59), smoothstep(0.28, 0.72, bed * 0.55 + grain * 0.45));
	stone = mix(stone, vec3(0.50, 0.42, 0.36), 0.25 * smoothstep(0.52, 0.70, broad));
	stone *= mix(0.80, 1.16, fine);
	stone *= mix(vec3(0.44, 0.52, 0.70), vec3(1.16, 1.11, 1.04), light);
	stone *= 1.0 - 0.26 * crack;
	stone *= mix(0.45, 1.0, open);

	vec3 snow = mix(to_linear(vec3(0.68, 0.84, 0.95)), to_linear(vec3(0.95, 0.985, 1.0)), light);
	float lies = smoothstep(0.42, 0.56, n.y + 0.45 * (grain - 0.5) + 0.25 * (fine - 0.5));
	ALBEDO = SCREEN(in_mood(mix(stone, snow, lies), haze, 0.0));
}
