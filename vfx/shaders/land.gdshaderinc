// The large shape of the slope, for the snow and for the walls of the gorge. Keep it in step with track/slope_terrain.gd
// and track/route.gd.
uniform float phases[8];
uniform vec4 route[4]; // stretches of track/route.gd: metres ahead, half length, how much narrower, 1 for rock walls

const float RATES[8] = float[](0.0266236, 0.0747998, 0.0103003, 0.0849079, 0.0116355, 0.0238904, 0.0161107, 0.00826735);

float wave(int i, float ahead) {
	return sin(phases[i] + RATES[i] * ahead);
}

float path_x(float ahead) {
	return 11.0 * wave(4, ahead) + 5.5 * wave(5, ahead);
}

// Half the width of the valley, and 1 where it has rock walls.
vec2 valley(float ahead) {
	vec2 found = vec2(20.0, 0.0);
	for (int i = 0; i < 4; i++) {
		float there = smoothstep(40.0, 0.0, abs(ahead - route[i].x) - route[i].y);
		found += vec2(-route[i].z, route[i].w) * there;
	}
	return found;
}

// The height of the way itself, without the banks and the ramps.
float hills(float ahead) {
	float strength = 0.72 + 0.28 * wave(2, ahead);
	float climb = phases[7] + RATES[7] * ahead;
	return strength * (6.4 * wave(0, ahead) + 3.6 * wave(1, ahead)) + 50.0 * sin(climb - 0.35 * sin(climb));
}
