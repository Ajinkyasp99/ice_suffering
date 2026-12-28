// Shared colours, light and haze. Lighting is computed here instead of by the engine,
// so phones, web and OpenGL all show the same picture.
const vec3 HAZE = vec3(0.56, 0.78, 0.91);
const vec3 SUN_DIR = vec3(-0.42, 0.72, 0.55);

// Every colour in these shaders is the one that the screen shows. The web and OpenGL draw it as it is, but Vulkan
// brightens it on the way to the screen, which made phones look pale. SCREEN takes that back out.
// Use it on every ALBEDO, and SHOWN on every "source_color", which Vulkan has already darkened.
#define SCREEN(c) (OUTPUT_IS_SRGB ? (c) : before_screen(c))
#define SHOWN(c) (OUTPUT_IS_SRGB ? (c) : after_screen(c))

vec3 before_screen(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

vec3 after_screen(vec3 c) {
	return mix(1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, c * 12.92, lessThan(c, vec3(0.0031308)));
}

vec3 to_linear(vec3 c) {
	return pow(c, vec3(2.2));
}

float half_light(vec3 normal) {
	return smoothstep(0.1, 0.95, dot(normalize(normal), normalize(SUN_DIR)) * 0.5 + 0.5);
}

float haze_at(float far) {
	// Clear up to about 100 m, where the rider has to see what is coming, and closed before the snow ends at 380 m.
	return 1.0 - exp(-pow(far / 260.0, 2.6));
}

vec3 add_haze(vec3 colour, float far) {
	return mix(colour, HAZE, haze_at(far));
}
