shader_type spatial;
render_mode unshaded;
#include "look.gdshaderinc"
// Spinning gold. Neighbours along the slope are slightly out of step, so a line ripples.

uniform float clear = 0.0; // 1 while the camera looks at the rider from the side

varying vec3 world_normal;
varying vec3 paint;
varying float gone;

void vertex() {
	float near = 1.0 - smoothstep(8.5, 15.0, -(VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).z);
	gone = max(passed(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD), clear * near);
	float turn = TIME * 3.4 + MODEL_MATRIX[3].x * 0.05 + float(INSTANCE_ID) * 0.35;
	mat2 spin = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	VERTEX.xz = spin * VERTEX.xz;
	NORMAL.xz = spin * NORMAL.xz;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	paint = to_linear(COLOR.rgb);
}

void fragment() {
	if (is_gone(gone, FRAGCOORD.xy)) {
		discard;
	}
	vec3 n = normalize(world_normal);
	float light = half_light(n);
	float shine = pow(max(0.0, dot(reflect(-VIEW, NORMAL), normalize((VIEW_MATRIX * vec4(SUN_DIR, 0.0)).xyz))), 18.0);
	vec3 colour = paint * mix(vec3(0.85, 0.72, 0.62), vec3(1.25, 1.2, 1.05), light) + shine * 0.7;
	ALBEDO = SCREEN(in_mood(colour, haze_at(length(VERTEX) * 0.8), 0.75));
}
