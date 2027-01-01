shader_type spatial;
render_mode unshaded, cull_disabled;
#include "look.gdshaderinc"
#include "flying.gdshaderinc"
// The cloth of the hot air balloon from tools/balloon: 24 gores between load tapes, in the colours of a sunrise, with the
// sun shining through and the burner lighting it from inside. UV: which gore, and how far up. UV2: radius, 1 for the skirt.

uniform float burn = 0.0; // the flame, 0 to 1
uniform float size = 1.0; // of the whole balloon, so that the small one loses its fine seams sooner
uniform bool waits = true; // dissolves when it is passed

const vec3 RED = vec3(0.788, 0.145, 0.169);
const vec3 ORANGE = vec3(0.941, 0.392, 0.118);
const vec3 YELLOW = vec3(1.0, 0.690, 0.122);
const vec3 CREAM = vec3(1.0, 0.945, 0.824);
const vec3 BLUE = vec3(0.114, 0.310, 0.620);

varying vec3 world_normal;
varying vec3 place;

void vertex() {
	// The cloth breathes a little, more in the lower half where it is less tight.
	float loose = smoothstep(0.0, 0.25, UV.y) * (1.0 - smoothstep(0.80, 1.0, UV.y));
	float breath = sin(TIME * 1.7 + VERTEX.y * 0.55 + VERTEX.x * 0.3) * 0.5 + sin(TIME * 2.9 - VERTEX.y * 0.8 + VERTEX.z * 0.5) * 0.35;
	VERTEX += NORMAL * breath * 0.05 * loose * (1.6 - UV.y);
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = mat3(MODEL_MATRIX) * NORMAL;
}

// Bands that climb in zigzag, from the blue mouth to the red top.
vec3 dyed(float a, float s) {
	float q = s * 17.0 + abs(fract(a / 6.0) * 2.0 - 1.0) * 3.0 - 3.2;
	return q < 0.0 ? BLUE : q < 1.6 ? CREAM : q < 3.6 ? YELLOW : q < 5.6 ? ORANGE : q < 7.0 ? CREAM : q < 8.8 ? RED : q < 10.6 ? ORANGE : q < 12.2 ? YELLOW : q < 13.6 ? CREAM : RED;
}

void fragment() {
	// Taken before anything is left out, because the graphics card needs the neighbours for them.
	float a = UV.x;
	float s = UV.y;
	float wide = UV2.x * 6.2832 / 24.0;
	float edge_blur = fwidth(a) * wide;
	float row_blur = fwidth(s * 20.0);
	if (waits && is_gone(passed(place, CAMERA_POSITION_WORLD), FRAGCOORD.xy)) {
		discard;
	}
	bool is_skirt = UV2.y > 0.5;
	bool inside = !FRONT_FACING;
	vec3 to_eye = CAMERA_POSITION_WORLD - place;
	float far = length(to_eye);
	vec3 eye = to_eye / far;
	vec3 n = normalize(world_normal);
	vec3 sun_way = normalize(SUN_DIR);
	vec3 cloth = is_skirt ? BLUE * 0.82 : dyed(a, s);
	float f = fract(a);
	float edge = min(f, 1.0 - f) * wide;
	if (!is_skirt) {
		// Folds: long ones above the mouth, small puckers along every tape, and slow dents.
		vec3 across = normalize(cross(vec3(0.0, 1.0, 0.0), n) + 1e-4);
		float fine = 1.0 - smoothstep(30.0, 95.0, far / size);
		float low = 1.0 - smoothstep(0.03, 0.34, s);
		float top = smoothstep(0.80, 0.98, s);
		float fold = (soft_noise(vec2(a * 5.0, s * 7.0)) - 0.5) * (0.9 * low + 0.5 * top) + (soft_noise(vec2(a * 2.3 + 9.0, s * 11.0 + TIME * 0.12)) - 0.5) * 0.22;
		float pucker = sin(s * 520.0 + 5.0 * soft_noise(vec2(floor(a) * 7.0, s * 60.0))) * exp(-edge * 5.5) * 0.22 * fine;
		n = normalize(n + across * fold * 0.55 + vec3(0.0, 1.0, 0.0) * (pucker + (soft_noise(vec2(a * 3.0, s * 26.0)) - 0.5) * 0.10));
		// Seams between the panels, tapes between the gores, and the ring of the vent.
		float row = abs(fract(s * 20.0 + 0.5) - 0.5);
		float seam = (1.0 - smoothstep(0.012, 0.024 + row_blur * 1.3, row)) * min(1.0, 0.05 / max(row_blur, 0.001));
		cloth *= 1.0 - 0.09 * seam * (1.0 - step(0.955, s));
		cloth *= 1.0 - 0.45 * (1.0 - smoothstep(0.002, 0.007, abs(s - 0.905)));
		float tape = (1.0 - smoothstep(0.035, 0.050 + edge_blur, edge)) * clamp(0.075 / max(edge_blur, 0.001), 0.25, 1.0);
		cloth = mix(cloth, cloth * 0.62 + 0.03, tape * 0.55);
	}
	float face = dot(n, sun_way);
	float lit = smoothstep(-0.12, 0.95, face);
	vec3 deep = cloth * cloth;
	vec3 glow = vec3(1.0, 0.56, 0.20) * burn * (0.25 + 0.95 * exp(-s * 2.6)) * 0.75;
	vec3 colour;
	if (inside) {
		colour = cloth * (0.34 + 0.12 * s) + deep * 0.95 * lit * vec3(1.0, 0.94, 0.84);
		glow *= 0.25 + cloth;
	} else {
		vec3 sky = mix(vec3(0.44, 0.52, 0.66), vec3(0.56, 0.66, 0.84), n.y * 0.5 + 0.5) + vec3(0.14, 0.16, 0.19) * max(-n.y, 0.0);
		// Sun on the cloth, and sun that comes through the thin cloth from the other side.
		colour = cloth * (sky * 0.92 + vec3(0.62, 0.57, 0.48) * lit) + deep * (0.20 + 0.42 * max(-face, 0.0)) * vec3(1.0, 0.90, 0.74);
		colour += vec3(0.80, 0.90, 1.0) * pow(1.0 - clamp(dot(n, eye), 0.0, 1.0), 4.0) * 0.16;
		colour += vec3(1.0, 0.97, 0.90) * pow(max(dot(n, normalize(sun_way + eye)), 0.0), 26.0) * 0.17;
		colour *= is_skirt ? 1.0 : 1.0 - 0.10 * exp(-edge * 6.0);
		glow *= cloth;
	}
	float haze = haze_at(far) * 0.85;
	// The light of the flame is as bright at night as by day, so there the whole balloon shines like a lantern.
	ALBEDO = SCREEN(in_mood(colour, haze, 0.35) + glow * (1.0 + 0.8 * mood_sky.x) * (1.0 - haze));
}
