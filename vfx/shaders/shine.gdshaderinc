// The light on signs, flags and pickups. Include look.gdshaderinc first.
// "shine" is 0 for cloth and wood up to 1 for bare metal, which mirrors a simple sky. Above 1.5 the colour glows by itself.
vec3 polished(vec3 paint, float shine, vec3 normal, vec3 to_eye) {
	if (shine > 1.5) {
		return paint * 1.08;
	}
	vec3 colour = paint * mix(vec3(0.62, 0.72, 0.92), vec3(1.12, 1.08, 1.02), half_light(normal));
	vec3 mirror = reflect(-to_eye, normal);
	float sky = smoothstep(-0.15, 0.1, mirror.y) * (1.0 - 0.45 * smoothstep(0.2, 0.9, mirror.y)) + 0.55 * (1.0 - smoothstep(-0.9, -0.3, mirror.y));
	// Gold keeps its warm colour in the shade.
	vec3 shade = mix(vec3(0.66, 0.72, 0.84), vec3(0.92, 0.86, 0.80), smoothstep(0.1, 0.5, paint.r - paint.b));
	vec3 metal = paint * mix(shade, vec3(1.42, 1.40, 1.36), sky) + pow(max(dot(mirror, normalize(SUN_DIR)), 0.0), 26.0) * 0.7;
	float rim = pow(1.0 - clamp(dot(normal, to_eye), 0.0, 1.0), 3.0);
	return mix(colour, metal, shine) + vec3(0.55, 0.78, 1.0) * rim * 0.22;
}
