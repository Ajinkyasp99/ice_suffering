// Shared colours, light and haze. Lighting is computed here instead of by the engine,
// so phones, web and OpenGL all show the same picture.
const vec3 HAZE = vec3(0.56, 0.78, 0.91);
const vec3 SUN_DIR = vec3(-0.42, 0.72, 0.55);

vec3 to_linear(vec3 c) {
	return pow(c, vec3(2.2));
}

float half_light(vec3 normal) {
	return smoothstep(0.1, 0.95, dot(normalize(normal), normalize(SUN_DIR)) * 0.5 + 0.5);
}

float haze_at(float far) {
	return 1.0 - exp(-pow(far / 230.0, 1.7));
}

vec3 add_haze(vec3 colour, float far) {
	return mix(colour, HAZE, haze_at(far));
}
