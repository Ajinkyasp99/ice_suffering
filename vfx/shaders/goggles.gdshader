shader_type spatial;
render_mode unshaded, cull_disabled;
#include "look.gdshaderinc"
// Frame and strap of the goggles. The strap follows the head from the forehead (0) down to the eyes (1).

uniform float worn = 0.0;
uniform float slide = 0.0; // metres that the glasses move towards the face

varying vec3 world_normal;
varying vec3 paint;
varying float haze;

void vertex() {
	if (COLOR.a > 0.5) {
		VERTEX.z += slide;
	} else {
		VERTEX.xz = normalize(VERTEX.xz) * mix(UV.x, UV.y, worn);
	}
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	haze = haze_at(length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
	paint = COLOR.rgb;
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 lit = mix(vec3(0.60, 0.70, 0.90), vec3(1.03, 1.01, 0.97), half_light(n)) + vec3(0.10, 0.14, 0.18) * max(-n.y, 0.0);
	ALBEDO = SCREEN(in_mood(paint * lit, haze, 0.55));
}
