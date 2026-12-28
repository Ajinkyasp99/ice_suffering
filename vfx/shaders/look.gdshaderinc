// Shared colours, light and haze. Lighting is computed here instead of by the engine,
// so phones, web and OpenGL all show the same picture.
const vec3 HAZE = vec3(0.56, 0.78, 0.91);
const vec3 SUN_DIR = vec3(-0.42, 0.72, 0.55);

// The time of day, set by vfx/mood_light.gd on every material. Every finished colour is multiplied by the tint.
// Not "global uniform": the OpenGL renderer loses those for one picture whenever the 3D resolution or the edges
// change, which was a black flash.
uniform vec3 mood_tint = vec3(1.0);
uniform vec2 mood_sky = vec2(0.0); // night and storm, 0 to 1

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
	// A storm closes in a little. Clear up to about 100 m, where the rider has to see what is coming, and closed before the snow ends at 380 m.
	return 1.0 - exp(-pow(far * (1.0 + 0.22 * mood_sky.y) / 260.0, 2.6));
}

// A colour in the haze and the light of the moment. "glow" keeps things that matter bright at night, 0 to 1.
vec3 in_mood(vec3 colour, float haze, float glow) {
	return mix(colour * mix(mood_tint, vec3(1.0), glow), HAZE * mood_tint, haze);
}
