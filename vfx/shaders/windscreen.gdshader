shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
#include "look.gdshaderinc"
#include "flying.gdshaderinc"
// The three panes in front of the pilot.

varying vec3 world_normal;
varying vec3 place;

void vertex() {
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 eye = normalize(CAMERA_POSITION_WORLD - place);
	vec3 n = normalize(world_normal);
	n *= dot(n, eye) < 0.0 ? -1.0 : 1.0;
	float edge = pow(1.0 - max(dot(n, eye), 0.0), 3.0);
	vec3 seen = mirrored(reflect(-eye, n));
	ALBEDO = SCREEN(in_mood(min(seen, vec3(1.0)), 0.0, 0.3));
	ALPHA = clamp(0.20 + 0.65 * edge + 0.5 * step(1.15, seen.r), 0.0, 0.85) * (1.0 - haze_at(distance(CAMERA_POSITION_WORLD, place)));
}
