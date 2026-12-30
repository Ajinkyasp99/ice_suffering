shader_type spatial;
render_mode unshaded, cull_disabled;
#include "look.gdshaderinc"
#include "shine.gdshaderinc"
// Spinning gold. Neighbours along the slope are slightly out of step, so a line ripples.

uniform float clear = 0.0; // 1 while the camera looks at the rider from the side

varying vec3 world_normal;
varying vec3 paint;
varying vec3 place;
varying float gone;

void vertex() {
	float near = 1.0 - smoothstep(8.5, 15.0, -(VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).z);
	gone = max(passed(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD), clear * near);
	float turn = TIME * 3.4 + MODEL_MATRIX[3].x * 0.05 + float(INSTANCE_ID) * 0.35;
	mat2 spin = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	VERTEX.xz = spin * VERTEX.xz;
	NORMAL.xz = spin * NORMAL.xz;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	paint = COLOR.rgb;
}

void fragment() {
	if (is_gone(gone, FRAGCOORD.xy)) {
		discard;
	}
	vec3 n = normalize(world_normal) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 colour = polished(paint, UV.x, n, normalize(CAMERA_POSITION_WORLD - place));
	ALBEDO = SCREEN(in_mood(colour, haze_at(length(VERTEX) * 0.8), 0.75));
}
