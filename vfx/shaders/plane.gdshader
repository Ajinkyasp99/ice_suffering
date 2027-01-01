shader_type spatial;
render_mode unshaded, cull_disabled;
#include "look.gdshaderinc"
#include "flying.gdshaderinc"
// The aeroplane from tools/plane: painted metal and cloth that mirror the sky and the snow.
// UV: place on items/plane.png, which has the colour in RGB and the relief in A. UV2: gloss, metal.
// COLOR: paint, and 1 in A for the hull. CUSTOM0: how this point moves with the ailerons, the elevator and the rudder.

uniform sampler2D sheet : repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec3 stick = vec3(0.0); // ailerons, elevator, rudder
uniform bool waits = true; // nobody took it yet, so it dissolves when it is passed

const vec4 COCKPIT = vec4(0.0, 0.62, 0.55, 0.79); // x, z, half width, half length of the opening

varying vec3 world_normal;
varying vec3 place;
varying vec3 inside;
varying vec4 paint;
varying float haze;

void vertex() {
	VERTEX += vec3(CUSTOM0.z * stick.z, CUSTOM0.x * stick.x + CUSTOM0.y * stick.y, 0.0);
	inside = VERTEX;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	haze = haze_at(length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
	paint = COLOR;
}

void fragment() {
	// Taken before anything is left out, because the graphics card needs the neighbours for them.
	vec3 right = dFdx(place);
	vec3 down = dFdy(place);
	vec4 painted = texture(sheet, UV);
	float to_right = texture(sheet, UV + dFdx(UV)).a - painted.a;
	float to_down = texture(sheet, UV + dFdy(UV)).a - painted.a;
	// The cockpit is a real opening in the skin.
	if (paint.a > 0.5 && inside.y > 0.2 && length((inside.xz - COCKPIT.xy) / COCKPIT.zw) < 1.0) {
		discard;
	}
	if (waits && is_gone(passed(place, CAMERA_POSITION_WORLD), FRAGCOORD.xy)) {
		discard;
	}
	vec3 eye = normalize(CAMERA_POSITION_WORLD - place);
	vec3 n = normalize(world_normal);
	n *= dot(n, eye) < 0.0 ? -1.0 : 1.0;
	// Rivets, ribs and gaps catch the light.
	vec3 a = cross(down, n);
	vec3 b = cross(n, right);
	float size = dot(right, a);
	n = normalize(abs(size) * n - 0.03 * sign(size) * (to_right * a + to_down * b) + n * 1e-9);
	vec3 base = paint.rgb * painted.rgb;
	vec3 sun = normalize(SUN_DIR);
	float gloss = UV2.x;
	float metal = UV2.y;
	float edge = pow(1.0 - max(dot(n, eye), 0.0), 5.0);
	// Blue light from the sky, white light from the snow below, warm light from the sun.
	vec3 lit = base * (mix(vec3(0.50, 0.56, 0.66), vec3(0.46, 0.58, 0.78), n.y * 0.5 + 0.5) + vec3(0.72, 0.67, 0.58) * max(dot(n, sun), 0.0));
	vec3 seen = mirrored(reflect(-eye, n));
	vec3 colour = mix(lit, base * seen * 1.10, metal) + seen * (0.045 + 0.60 * edge) * gloss * (1.0 - metal);
	colour += vec3(1.0, 0.97, 0.90) * pow(max(dot(n, normalize(sun + eye)), 0.0), mix(18.0, 140.0, gloss)) * gloss * 0.5;
	ALBEDO = SCREEN(in_mood(colour, haze, 0.35));
}
