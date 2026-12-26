shader_type spatial;
render_mode unshaded;
#include "look.gdshaderinc"
// Characters and scenery. Vertex colours are used where the mesh has them.

uniform vec3 tint : source_color = vec3(1.0);
uniform bool vertex_colours = false;
uniform bool near_shrink = true; // scenery only. Joined models keep the colours of their parts
uniform float gloss = 0.0;

varying vec3 world_normal;
varying vec3 paint;
varying float haze;

void vertex() {
	if (vertex_colours && near_shrink) {
		// Scenery shrinks away just before it reaches the camera, so it never blocks the view.
		float ahead = -(VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).z;
		VERTEX *= smoothstep(3.0, 12.0, ahead);
	}
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	haze = haze_at(length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
	// The web and OpenGL work in screen colours, Vulkan in linear ones. Joined models must match "tint" in both.
	bool as_is = !near_shrink && OUTPUT_IS_SRGB;
	paint = !vertex_colours ? vec3(1.0) : as_is ? COLOR.rgb : to_linear(COLOR.rgb);
}

void fragment() {
	vec3 n = normalize(world_normal);
	float light = half_light(n);
	vec3 colour = tint * paint * mix(vec3(0.62, 0.72, 0.92), vec3(1.12, 1.08, 1.02), light);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	colour += vec3(0.55, 0.78, 1.0) * rim * (0.22 + gloss);
	ALBEDO = mix(colour, HAZE, haze);
}
