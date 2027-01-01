// The sky and the snow that shiny parts of the aeroplane mirror, and a soft noise. Include look.gdshaderinc first.
vec3 mirrored(vec3 way) {
	vec3 c = mix(vec3(0.70, 0.80, 0.90), vec3(0.93, 0.97, 1.0), smoothstep(-0.9, -0.15, way.y));
	c = mix(c, vec3(0.42, 0.55, 0.68), smoothstep(-0.10, -0.02, way.y) * (1.0 - smoothstep(0.04, 0.16, way.y)));
	c = mix(c, mix(vec3(0.74, 0.88, 0.97), vec3(0.22, 0.50, 0.84), smoothstep(0.1, 0.9, way.y)), smoothstep(0.02, 0.16, way.y));
	float sun = max(dot(way, normalize(SUN_DIR)), 0.0);
	return c + vec3(1.0, 0.96, 0.88) * (pow(sun, 220.0) * 2.2 + pow(sun, 18.0) * 0.22);
}

float speckle(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float soft_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(speckle(i), speckle(i + vec2(1.0, 0.0)), f.x), mix(speckle(i + vec2(0.0, 1.0)), speckle(i + vec2(1.0, 1.0)), f.x), f.y);
}
