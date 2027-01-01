shader_type spatial;
render_mode unshaded, cull_disabled;
#include "look.gdshaderinc"
#include "land.gdshaderinc"

// Keep the shape in step with track/slope_terrain.gd.
uniform vec3 jumps[2]; // metres ahead, x, lip height
uniform float travelled; // distance, wrapped at 256
uniform float fallen = 0.0;
uniform vec4 fallen_spots = vec4(0.0);
uniform vec4 rider; // x, y, ground height, 1 when touching
uniform vec4 shade = vec4(0.0); // shadow of the plane or the parachute: x, metres ahead, strength, softness
uniform vec4 shape = vec4(6.2, 1.1, 0.85, 4.7); // half width and half length of its wings and of its body
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D trail_map : repeat_enable, filter_linear; // one row per metre: x, strength, half width, ice

const float KICKER_LENGTH = 26.0;

varying vec3 at; // x, height, metres ahead
varying vec3 slope_normal;
varying float far;
varying float haze;

float ice_at(float x, float ahead) {
	return smoothstep(-0.62, -0.2, wave(6, ahead)) * (1.0 - smoothstep(5.8, 8.6, abs(x - path_x(ahead))));
}

float height_at(float x, float ahead, vec2 sides) {
	float h = hills(ahead);
	h += 0.7 * sin(x * 0.11 + phases[3] + RATES[3] * ahead);
	float outside = max(0.0, abs(x - path_x(ahead)) - sides.x);
	float up = outside - 2.0;
	float terrace = (4.3 + 0.7 * wave(2, ahead)) * smoothstep(0.0, 4.5, up) + 0.12 * max(0.0, up - 4.0);
	float bank = mix(terrace, 0.035 * outside * min(outside, 30.0), smoothstep(16.0, 38.0, up));
	h += mix(bank, 2.4 * smoothstep(0.0, 6.0, up) + 34.0 * smoothstep(17.0, 31.0, up) + 0.5 * max(0.0, up - 22.0), sides.y);
	h -= 0.7 * ice_at(x, ahead);
	for (int i = 0; i < 2; i++) {
		float along = (ahead - jumps[i].x) / KICKER_LENGTH;
		if (jumps[i].z > 0.0 && along > 0.0 && along < 1.12) {
			float profile = along < 1.0 ? along * along : 1.0 - (along - 1.0) / 0.12;
			h += jumps[i].z * profile * (1.0 - smoothstep(4.0, 6.5, abs(x - jumps[i].y)));
		}
	}
	return h;
}

vec4 trail_at(float ahead) {
	return texture(trail_map, vec2((travelled + ahead + 0.5) / 256.0, 0.5));
}

void vertex() {
	float ahead = -(MODEL_MATRIX * vec4(VERTEX, 1.0)).z;
	float x = VERTEX.x;
	vec2 sides = valley(ahead);
	float h = height_at(x, ahead, sides);
	slope_normal = normalize(vec3(h - height_at(x + 1.0, ahead, sides), 1.0, height_at(x, ahead + 1.0, valley(ahead + 1.0)) - h));
	if (ahead < 0.5) {
		vec4 trail = trail_at(ahead);
		h -= 0.30 * (1.0 - trail.a) * smoothstep(0.5, -2.5, ahead) * trail.g * (1.0 - smoothstep(trail.b * 0.4, trail.b * 1.5, abs(x - trail.r)));
	}
	VERTEX.y = h;
	at = vec3(x, h, ahead);
	far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	haze = haze_at(far);
}

void fragment() {
	float along = travelled + at.z;
	vec2 ground = vec2(at.x, along);
	// Taken here, because inside an "if" the graphics card cannot work them out.
	vec2 right = dFdx(ground);
	vec2 down = dFdy(ground);
	vec3 drift = texture(noise_map, ground / 64.0).rgb;
	float streak = texture(noise_map, vec2(at.x / 16.0, along / 128.0)).r;
	float light = half_light(slope_normal + vec3((drift.r - 0.5) * 0.5, 0.0, (streak - 0.5) * 0.35));

	vec3 snow = mix(to_linear(vec3(0.68, 0.84, 0.95)), to_linear(vec3(0.95, 0.985, 1.0)), light);

	// Blue ice: long pale cracks, a second set deeper down, and a glancing reflection of the sky.
	float ice = smoothstep(0.36, 0.64, ice_at(at.x, at.z) + (drift.r - 0.5) * 0.7);
	vec3 colour = snow;
	if (ice > 0.0) {
		vec2 deep = ground + VIEW.xy * 0.6;
		float crack = 1.0 - smoothstep(0.0, 0.055, textureGrad(noise_map, ground / 32.0, right / 32.0, down / 32.0).g);
		float buried = 1.0 - smoothstep(0.0, 0.16, textureGrad(noise_map, deep / 21.333 + 0.37, right / 21.333, down / 21.333).g);
		float glance = pow(1.0 - clamp(VIEW.z, 0.0, 1.0), 2.0);
		vec3 ice_colour = mix(to_linear(vec3(0.42, 0.64, 0.85)), to_linear(vec3(0.68, 0.86, 0.97)), light * 0.6 + streak * 0.5);
		ice_colour = mix(ice_colour, to_linear(vec3(0.72, 0.89, 0.98)), buried * 0.5);
		ice_colour = mix(ice_colour, to_linear(vec3(0.93, 0.985, 1.0)), crack * 0.75 + glance * 0.3);
		float shine = smoothstep(0.62, 0.78, streak) * 0.22;
		colour = mix(snow, ice_colour + shine, ice * 0.92);
	}

	// On snow the ride carves a soft groove with bright edges. On ice it only scratches two lines.
	if (at.z < 0.5) {
		vec4 trail = trail_at(at.z);
		float start = trail.g * smoothstep(0.5, -1.5, at.z);
		float carve = start * (1.0 - trail.a);
		float across = abs(at.x - trail.r);
		float side = across / max(trail.b, 0.05) + (streak - 0.5) * 0.7 + (drift.r - 0.5) * 0.4;
		float groove = carve * (1.0 - smoothstep(0.35, 1.1, side));
		float edge = carve * smoothstep(0.85, 1.1, side) * (1.0 - smoothstep(1.15, 1.9, side));
		colour = mix(colour, to_linear(vec3(0.66, 0.81, 0.94)) * (0.85 + 0.35 * streak), groove * 0.85);
		colour = mix(colour, vec3(1.0), edge * 0.6);
		float scratch = 1.0 - smoothstep(0.05, 0.15, abs(across - 0.55));
		float powder = (1.0 - smoothstep(0.5, 1.6, across)) * 0.18;
		colour = mix(colour, vec3(1.0), start * trail.a * (scratch * 0.9 + powder));
	}

	// Sparkle, only close to the camera.
	if (far < 45.0) {
		float glint = smoothstep(0.95, 0.99, textureGrad(noise_map, ground / 16.0, right / 16.0, down / 16.0).b) * (1.0 - smoothstep(12.0, 45.0, far));
		colour += glint * 0.35 * (1.0 - ice);
	}

	// Soft shadow under the rider. It shrinks and fades with height.
	float lift = max(0.0, rider.y - rider.z);
	vec2 off = vec2(at.x - rider.x - lift * 0.25, (at.z + lift * 0.2) * 0.65);
	float shadow = 1.0 - smoothstep(0.35, 1.5 + lift * 0.12, length(off));
	shadow *= 1.0 - fallen;
	colour *= 1.0 - shadow * 0.5 / (1.0 + lift * 0.18);
	if (shade.z > 0.0) {
		vec2 from = at.xz - shade.xy;
		float broad = 1.0 - smoothstep(1.0 - shade.w, 1.0 + shade.w, length(from / shape.xy));
		float slim = 1.0 - smoothstep(1.0 - shade.w, 1.0 + shade.w, length(from / shape.zw));
		colour *= 1.0 - shade.z * max(broad, slim);
	}
	if (fallen > 0.0) {
		float near = min(length(at.xz - fallen_spots.xy), length((at.xz - fallen_spots.zw) * 0.75));
		colour *= 1.0 - 0.42 * fallen * (1.0 - smoothstep(0.3, 1.3, near));
	}

	// The snow gives back the northern lights.
	colour += vec3(0.03, 0.30, 0.17) * mood_sky.x * mood_aurora * (0.6 + 0.4 * sin(at.x * 0.06 + travelled * TAU / 256.0 * 3.0 + TIME * 0.5));
	ALBEDO = SCREEN(in_mood(colour, haze, 0.0));
}
