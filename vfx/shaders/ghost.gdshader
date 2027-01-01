shader_type spatial;
render_mode unshaded;
#include "look.gdshaderinc"
// The ghost of the best run: the shape and the light and dark parts of a rider, all in ice blue. Not see-through,
// because phones pay for that, and because parts behind parts would show.

// Below 1 for the big light parts of the aeroplane, which nobody would see on the snow.
uniform float tone = 1.0;

varying vec3 world_normal;
varying float bright;
varying float haze;

void vertex() {
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	haze = haze_at(length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
	bright = dot(COLOR.rgb, vec3(0.30, 0.59, 0.11)) * tone;
}

void fragment() {
	// Dark enough to stand out from the snow, and with light parts that stand out from the ice.
	vec3 colour = mix(vec3(0.13, 0.27, 0.70), vec3(0.74, 0.90, 1.0), smoothstep(0.10, 0.80, bright));
	colour *= mix(0.78, 1.06, half_light(normalize(world_normal)));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	colour = mix(colour, vec3(1.0), rim * 0.45);
	// Haze would take a far ghost away long before the race is over.
	ALBEDO = SCREEN(in_mood(colour, haze * 0.5, 0.75));
}
