shader_type spatial;
render_mode unshaded, cull_disabled;
#include "look.gdshaderinc"
// The whole rope ladder in one draw. It is straight in the file, and every corner finds its place along the hanging rope
// here. VERTEX: across, along and away from the middle. UV.x: how far down, as a share for the ropes and in metres for
// the rungs. UV2.x: 0 for a rope, 1 for a rung, 2 for the roll that is still tied up. player/rope_ladder.gd moves it.

const int COUNT = 14;
const float LADDER = 7.48;

uniform vec3 points[COUNT];
uniform float hangs = 7.48; // metres that hang out of the basket
uniform float hauled = 0.0; // metres that were pulled in again
uniform float twist = 0.0;
uniform vec2 roll = vec2(0.0); // size of the roll at the end, and its turn

varying vec3 world_normal;
varying vec3 place;
varying vec3 paint;
varying vec2 laid; // round the rope, and metres along it

vec3 along(float depth) {
	float u = clamp(depth / max(hangs, 0.01), 0.0, 1.0) * float(COUNT - 1);
	int i = min(int(u), COUNT - 2);
	float f = u - float(i);
	vec3 a = points[max(0, i - 1)];
	vec3 b = points[i];
	vec3 c = points[i + 1];
	vec3 d = points[min(COUNT - 1, i + 2)];
	return 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f);
}

void vertex() {
	float kind = UV2.x;
	float depth = kind < 0.5 ? UV.x * hangs : kind < 1.5 ? UV.x - hauled : hangs;
	vec3 middle = along(depth);
	vec3 up = normalize(along(depth - 0.1) - along(depth) + vec3(0.0, 0.0001, 0.0));
	float turned = twist * clamp(depth / LADDER, 0.0, 1.0);
	vec3 across = vec3(cos(turned), 0.0, sin(turned));
	vec3 back = normalize(cross(across, up));
	across = cross(up, back);
	vec3 local = VERTEX;
	vec3 way = NORMAL;
	if (kind > 1.5) {
		// The roll gets smaller while it unrolls.
		float c = cos(roll.y);
		float s = sin(roll.y);
		local = vec3(local.x, roll.x * (local.y * c - local.z * s) - 0.1, roll.x * (local.y * s + local.z * c));
		way = vec3(way.x, way.y * c - way.z * s, way.y * s + way.z * c);
		local *= step(0.01, roll.x);
	} else if (kind > 0.5) {
		local *= step(0.12, depth) * step(depth, hangs + 0.01);
	}
	VERTEX = middle + across * local.x + up * local.y + back * local.z;
	NORMAL = across * way.x + up * way.y + back * way.z;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = NORMAL;
	paint = COLOR.rgb;
	laid = vec2(kind < 0.5 ? UV.y : -1.0, depth + hauled);
}

void fragment() {
	float strand = laid.x * 6.2832 + laid.y * 57.0;
	float blur = fwidth(laid.y * 57.0);
	if (is_gone(passed(place, CAMERA_POSITION_WORLD) * step(3.0, place.z), FRAGCOORD.xy)) {
		discard;
	}
	vec3 colour = paint;
	if (laid.x > -0.5) {
		// Three strands that wind round each other.
		colour *= 1.0 - 0.36 * smoothstep(0.2, 0.9, sin(strand)) * (1.0 - smoothstep(1.0, 3.0, blur));
	}
	vec3 n = normalize(world_normal) * (FRONT_FACING ? 1.0 : -1.0);
	colour *= mix(vec3(0.60, 0.66, 0.84), vec3(1.12, 1.07, 0.98), half_light(n));
	ALBEDO = SCREEN(in_mood(colour, haze_at(length(CAMERA_POSITION_WORLD - place)), 0.45));
}
