shader_type spatial;
render_mode unshaded, cull_disabled;
#include "look.gdshaderinc"
#include "flying.gdshaderinc"
// The parachute: a wing of thin nylon with nine cells that the wind fills. Light shines through the cloth.
// UV: across from 0 to 1 and from the front to the back. UV2: how far the air lifts this point. COLOR.r: 0 upper skin,
// a third for the lower one, two thirds for ribs, 1 for the cloths at the ends. player/parachute.gd moves it.

uniform float open = 1.0;
uniform float limp = 0.0;
uniform vec2 brake = vec2(0.0);

const vec3 TONES[3] = vec3[](vec3(0.827, 0.125, 0.173), vec3(0.984, 0.965, 0.918), vec3(0.941, 0.541, 0.110));
const int ORDER[9] = int[](0, 1, 2, 1, 0, 1, 2, 1, 0);

varying vec3 world_normal;
varying vec3 place;
varying float kind;
varying float fill;

void vertex() {
	kind = COLOR.r * 3.0;
	float u = UV.x * 2.0 - 1.0;
	// The middle cells fill first, then the wing opens towards its ends.
	fill = clamp(open * 2.0 - abs(u), 0.0, 1.0) * (1.0 - 0.85 * limp);
	VERTEX.xy -= UV2 * (1.0 - fill);
	// Empty cloth is loose and flaps, full cloth only trembles at the back edge.
	float loose = 1.0 - fill;
	VERTEX.y += loose * 0.55 * (soft_noise(vec2(u * 7.0 + TIME * 2.0, UV.y * 4.0 - TIME * 3.0)) - 0.5) - limp * 0.9 * soft_noise(vec2(u * 5.0, UV.y * 3.0 + 4.0));
	VERTEX.z += loose * 0.7 * (soft_noise(vec2(u * 6.0 + 9.0, TIME * 2.5)) - 0.5);
	VERTEX.y += 0.022 * UV.y * UV.y * sin(TIME * 24.0 + u * 34.0 + UV.y * 7.0) * fill;
	float bend = smoothstep(0.60, 1.0, UV.y);
	float pull = brake.x * clamp(0.45 - u * 1.15, 0.0, 1.0) + brake.y * clamp(0.45 + u * 1.15, 0.0, 1.0);
	VERTEX.yz -= bend * bend * pull * vec2(0.85, 0.30);
	world_normal = mat3(MODEL_MATRIX) * NORMAL;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float cells = UV.x * 9.0;
	float number = clamp(floor(cells), 0.0, 8.0);
	float f = cells - number;
	bool is_rib = kind > 1.5 && kind < 2.5;
	vec3 to_eye = CAMERA_POSITION_WORLD - place;
	float near = length(to_eye);
	vec3 eye = to_eye / near;
	vec3 cloth = is_rib ? vec3(0.95, 0.95, 0.93) : TONES[ORDER[int(number)]];
	vec3 way = normalize(world_normal);
	vec3 n = way * (dot(way, eye) < 0.0 ? -1.0 : 1.0);
	// Creases run back from the lines, strongest close to a rib.
	float rib = min(f, 1.0 - f);
	float middle = abs(f - 0.5);
	if (!is_rib) {
		float crease = exp(-rib * 9.0) + 0.6 * exp(-middle * 11.0) + 0.25;
		float a = soft_noise(vec2(cells * 9.0, UV.y * 5.0));
		float b = soft_noise(vec2(cells * 23.0 + 5.0, UV.y * 9.0 + cells));
		n = normalize(n + vec3(((a - 0.5) * 0.42 + (b - 0.5) * 0.26) * crease * mix(2.0, 1.0, fill), 0.0, (soft_noise(vec2(cells * 3.0, UV.y * 14.0)) - 0.5) * 0.20 * crease));
	}
	vec3 sun = normalize(SUN_DIR);
	float face = dot(n, sun);
	// Thin nylon: from the shaded side it glows in its own colour.
	vec3 deep = cloth * cloth * (1.15 - 0.25 * cloth);
	vec3 lit = cloth * (mix(vec3(0.52, 0.56, 0.62), vec3(0.50, 0.60, 0.78), n.y * 0.5 + 0.5) + vec3(0.62, 0.58, 0.50) * max(face, 0.0)) + deep * (vec3(0.80, 0.74, 0.62) * max(-face, 0.0) + 0.12);
	if (is_rib) {
		// The mouth of the cells is dark inside.
		lit *= mix(0.50, 0.80, 1.0 - smoothstep(0.0, 0.25, UV.y));
	} else if (kind > 0.5 && kind < 1.5) {
		lit *= 0.90;
	} else if (kind < 0.5 && dot(way, eye) * sign(way.y) < 0.0) {
		lit *= mix(0.62, 0.45, smoothstep(0.0, 0.3, UV.y));
	}
	// Seams over the ribs, and a hem at both edges.
	if (kind < 1.5) {
		float wide = 0.012 + near * 0.0005;
		lit *= 1.0 - 0.34 * (1.0 - smoothstep(wide, wide * 2.0, rib)) - 0.13 * (1.0 - smoothstep(wide * 0.7, wide * 1.5, middle));
		lit *= 1.0 - 0.22 * max(smoothstep(0.978, 0.984, UV.y), 1.0 - smoothstep(0.010, 0.018, UV.y));
	}
	lit += vec3(1.0, 0.97, 0.90) * pow(max(dot(n, normalize(sun + eye)), 0.0), 26.0) * 0.10 + pow(1.0 - max(dot(n, eye), 0.0), 4.0) * vec3(0.10, 0.12, 0.15);
	ALBEDO = SCREEN(in_mood(lit, haze_at(near), 0.35));
}
