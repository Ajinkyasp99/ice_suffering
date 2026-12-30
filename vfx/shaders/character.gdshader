shader_type spatial;
render_mode unshaded;
#include "look.gdshaderinc"
// Sculpted characters. The colour of each point already holds the soft shadows between the parts.
// COLOR.a says how shiny it is: 0 fur and cloth, 1 eyes.

varying vec3 world_normal;
varying vec4 paint;
varying float haze;

void vertex() {
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	haze = haze_at(length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
	paint = COLOR;
}

void fragment() {
	vec3 n = normalize(world_normal);
	float light = half_light(n);
	// Blue from the sky in the shade, warm in the sun, and pale light back up from the snow.
	vec3 lit = mix(vec3(0.60, 0.68, 0.90), vec3(1.03, 1.01, 0.97), light);
	lit += vec3(0.10, 0.14, 0.18) * max(-n.y, 0.0);
	// Fur and cloth glow a little where light turns into shade.
	lit += vec3(0.13, 0.04, 0.01) * light * (1.0 - light) * 4.0 * (1.0 - paint.a) * (1.0 - 0.9 * min(paint.r, min(paint.g, paint.b)));
	// The northern lights shine down on everybody.
	lit += vec3(0.05, 0.42, 0.27) * mood_sky.x * mood_aurora * (0.25 + 0.75 * max(n.y, 0.0));
	vec3 colour = paint.rgb * lit;
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	colour += mix(vec3(0.42, 0.66, 1.0), vec3(1.0, 0.98, 0.94), light) * edge * edge * edge * 0.26;
	vec3 sun = normalize((VIEW_MATRIX * vec4(SUN_DIR, 0.0)).xyz);
	float shine = pow(max(dot(NORMAL, normalize(sun + VIEW)), 0.0), mix(10.0, 80.0, paint.a));
	colour += vec3(1.0, 0.98, 0.94) * shine * paint.a * 0.8;
	ALBEDO = SCREEN(in_mood(colour, haze, 0.55));
}
