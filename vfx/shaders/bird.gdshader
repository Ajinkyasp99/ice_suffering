shader_type spatial;
render_mode unshaded, cull_disabled;
#include "look.gdshaderinc"
// Wings beat in the vertex shader. The tips follow a little later than the shoulders.

varying vec3 world_normal;
varying vec3 paint;

void vertex() {
	float out_here = max(0.0, abs(VERTEX.x) - 0.16);
	float beat = TIME * 10.5 + float(INSTANCE_ID) * 1.9;
	VERTEX.y += out_here * 0.62 * sin(beat - out_here * 1.1) + out_here * 0.10;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	paint = to_linear(COLOR.rgb);
}

void fragment() {
	vec3 n = normalize(world_normal);
	float light = half_light(FRONT_FACING ? n : -n);
	vec3 colour = paint * mix(vec3(0.62, 0.72, 0.92), vec3(1.10, 1.07, 1.03), light);
	ALBEDO = SCREEN(in_mood(colour, haze_at(length(VERTEX)), 0.3));
}
