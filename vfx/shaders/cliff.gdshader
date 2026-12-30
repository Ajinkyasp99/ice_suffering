shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform;
#include "look.gdshaderinc"
#include "land.gdshaderinc"
// The rock walls on both sides of the gorge, track/gorge.res from tools/godot/bake_gorge.gd. They only get bent here,
// because the way winds and falls.

uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float number = 0.0; // every gorge looks different
uniform float turned = 1.0; // -1 swaps the two walls

varying vec3 at; // metres along, height above the foot, metres out
varying vec3 normal;
varying float haze;

void vertex() {
	at = vec3(VERTEX.z + sign(VERTEX.x) * 211.0 + number * 97.0, VERTEX.y, abs(VERTEX.x));
	vec3 here = vec3(VERTEX.x * turned, VERTEX.y, VERTEX.z + MODEL_MATRIX[3].z);
	here.x += path_x(-here.z);
	here.y += hills(-here.z);
	normal = vec3(NORMAL.x * turned, NORMAL.yz);
	VERTEX = (VIEW_MATRIX * vec4(here, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(normal, 0.0)).xyz;
	haze = haze_at(length(VERTEX));
}

void fragment() {
	vec3 n = normalize(normal);
	// The picture lies on the wall, and from above on ledges.
	vec2 face = vec2(at.x, at.y + at.z * 0.6);
	float broad = texture(noise_map, face * vec2(0.012, 0.020)).r;
	float grain = texture(noise_map, face * vec2(0.055, 0.085)).r;
	float fine = texture(noise_map, face * vec2(0.19, 0.24)).r;
	// Thin layers, a little bent, and cracks that run down.
	float bed = texture(noise_map, vec2(at.x * 0.006, at.y * 0.11 + broad * 0.25)).r;
	float crack = 1.0 - smoothstep(0.0, 0.035, abs(texture(noise_map, vec2(at.x * 0.075 + broad * 0.12, at.y * 0.017)).r - 0.5));
	float light = half_light(normalize(n + (vec3(grain, fine, broad) - 0.5) * vec3(0.9, 0.8, 0.9)));

	vec3 stone = mix(vec3(0.27, 0.28, 0.32), vec3(0.55, 0.52, 0.50), smoothstep(0.28, 0.72, bed * 0.55 + grain * 0.45));
	stone = mix(stone, vec3(0.50, 0.42, 0.36), 0.35 * smoothstep(0.52, 0.70, broad));
	stone *= mix(0.80, 1.16, fine);
	stone *= mix(vec3(0.44, 0.52, 0.70), vec3(1.16, 1.11, 1.04), light);
	stone *= 1.0 - 0.45 * crack;
	// Darker towards the foot, where little light gets down.
	stone *= mix(0.78, 1.0, smoothstep(0.0, 16.0, at.y));

	vec3 snow = mix(to_linear(vec3(0.68, 0.84, 0.95)), to_linear(vec3(0.95, 0.985, 1.0)), light);
	// Snow stays on everything that is not too steep, and is blown against the foot.
	float lies = smoothstep(0.50, 0.66, n.y + 0.55 * (grain - 0.5) + 0.25 * (fine - 0.5));
	lies = max(lies, 1.0 - smoothstep(1.0, 4.5, at.y + 5.0 * (grain - 0.5)));
	ALBEDO = SCREEN(in_mood(mix(stone, snow, lies), haze, 0.0));
}
