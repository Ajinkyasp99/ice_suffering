shader_type spatial;
render_mode unshaded;
#include "look.gdshaderinc"
// Granite boulders with snow on top, made by vfx/nature_kit.gd.

uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;

varying vec3 at;
varying vec3 world_normal;
varying float haze;
varying float gone;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	gone = passed(root + vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD);
	// Every stone gets another part of the pattern.
	at = VERTEX + vec3(root.x * 3.0, 0.0, root.x * 5.0);
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	haze = haze_at(length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
	at.y = VERTEX.y;
}

void fragment() {
	if (is_gone(gone, FRAGCOORD.xy)) {
		discard;
	}
	float a = texture(noise_map, at.xy * vec2(0.055, 0.075) + at.z * 0.021).r;
	float b = texture(noise_map, at.zy * 0.085 + at.x * 0.017 + 0.4).r;
	float grain = texture(noise_map, at.xz * 0.21 + at.y * 0.19).b;
	vec3 n = normalize(world_normal);
	float light = half_light(normalize(n + (vec3(a, b, a) - 0.5) * 0.7));
	vec3 rock = mix(vec3(0.33, 0.35, 0.39), vec3(0.60, 0.59, 0.58), smoothstep(0.25, 0.75, b)) * mix(0.88, 1.10, grain);
	rock = mix(rock, vec3(0.22, 0.24, 0.29), (1.0 - smoothstep(0.0, 0.03, abs(a - 0.5))) * 0.5);
	rock *= mix(vec3(0.52, 0.60, 0.78), vec3(1.14, 1.10, 1.04), light);
	vec3 snow = mix(vec3(0.66, 0.78, 0.93), vec3(1.0, 1.0, 0.99), light);
	// Snow lies on what looks up, and has blown against the foot of the stone.
	float lies = smoothstep(0.56, 0.72, n.y + 0.6 * (a - 0.5));
	lies = max(lies, 1.0 - smoothstep(0.0, 0.16, at.y + 0.5 * (b - 0.5)));
	ALBEDO = SCREEN(in_mood(mix(rock, snow, lies), haze, 0.12));
}
