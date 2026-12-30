shader_type spatial;
render_mode unshaded;
#include "look.gdshaderinc"
// Characters and scenery. Vertex colours are used where the mesh has them.

uniform vec3 tint : source_color = vec3(1.0);
uniform bool vertex_colours = false;
uniform bool scenery = true; // dissolves when it is passed. Joined models keep the colours of their parts
uniform bool stays = false; // lies on the ground, where it hides nothing
uniform float gloss = 0.0;

varying vec3 world_normal;
varying vec3 paint;
varying float haze;
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	haze = haze_at(length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
	// Joined models must match "tint", which is not darkened.
	paint = !vertex_colours ? vec3(1.0) : scenery ? to_linear(COLOR.rgb) : COLOR.rgb;
}

void fragment() {
	if (vertex_colours && scenery && !stays && is_gone(passed(place, CAMERA_POSITION_WORLD), FRAGCOORD.xy)) {
		discard;
	}
	vec3 n = normalize(world_normal);
	float light = half_light(n);
	vec3 colour = SHOWN(tint) * paint * mix(vec3(0.62, 0.72, 0.92), vec3(1.12, 1.08, 1.02), light);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	colour += vec3(0.55, 0.78, 1.0) * rim * (0.22 + gloss);
	ALBEDO = SCREEN(in_mood(colour, haze, vertex_colours && scenery ? 0.12 : 0.55));
}
