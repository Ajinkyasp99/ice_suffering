shader_type spatial;
render_mode unshaded, cull_disabled;
#include "look.gdshaderinc"
#include "shine.gdshaderinc"
// Signs, flags, gates, pickups and the jetpack, from tools/items/models.mjs. Cloth moves in the wind.

uniform bool scenery = false; // dissolves when it is passed
uniform float glow = 0.55; // how bright it stays at night

varying vec3 world_normal;
varying vec3 place;
varying vec3 paint;
varying float haze;

void vertex() {
	// UV.y is how far this point blows. Neighbours are out of step.
	float swing = TIME * 5.0 - VERTEX.x * 2.4 + VERTEX.y * 1.3 + float(INSTANCE_ID) * 1.7;
	VERTEX.y += UV.y * 0.12 * sin(swing * 0.74);
	VERTEX.z += UV.y * sin(swing);
	NORMAL.x += UV.y * 1.6 * cos(swing);
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	haze = haze_at(length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
	paint = COLOR.rgb;
}

void fragment() {
	if (scenery && is_gone(passed(place, CAMERA_POSITION_WORLD), FRAGCOORD.xy)) {
		discard;
	}
	vec3 n = normalize(world_normal) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 colour = polished(paint, UV.x, n, normalize(CAMERA_POSITION_WORLD - place));
	ALBEDO = SCREEN(in_mood(colour, haze, UV.x > 1.5 ? 1.0 : glow));
}
