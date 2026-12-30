shader_type spatial;
render_mode unshaded, cull_disabled;
#include "look.gdshaderinc"
// Snowy spruces, made by vfx/nature_kit.gd. COLOR.r is 0 on branches and 0.5 on bark, COLOR.g is the light that gets there.

uniform sampler2D branch : repeat_disable, filter_linear_mipmap;

varying vec3 world_normal;
varying float haze;
varying float far;
varying vec2 info;
varying float age;
varying float gone;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	gone = passed(root + vec3(0.0, 2.5, 0.0), CAMERA_POSITION_WORLD);
	age = fract(MODEL_MATRIX[0].x * 7.31 + MODEL_MATRIX[2].x * 3.17);
	// The tips move a little in the wind.
	VERTEX.xy += vec2(sin(TIME * 1.9 + VERTEX.y + age * 20.0), 0.5 * sin(TIME * 2.7 + VERTEX.x * 2.0 + age * 9.0)) * 0.035 * UV.x;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	haze = haze_at(far);
	info = COLOR.rg;
}

void fragment() {
	if (is_gone(gone, FRAGCOORD.xy)) {
		discard;
	}
	vec4 leaf = texture(branch, UV);
	float light = half_light(normalize(world_normal));
	vec3 colour;
	if (info.x < 0.25) {
		// Far away the needles would thin out to nothing, so the outline grows with the distance.
		if (leaf.a * (1.0 + far * 0.012) < 0.45) {
			discard;
		}
		vec3 snow = mix(vec3(0.66, 0.78, 0.93), vec3(1.0, 1.0, 0.99), light);
		vec3 green = mix(vec3(0.05, 0.16, 0.14), mix(vec3(0.17, 0.37, 0.27), vec3(0.26, 0.42, 0.26), age), leaf.r) * mix(0.62, 1.25, light);
		float lies = smoothstep(0.25, 0.75, leaf.g) * (FRONT_FACING ? 0.94 : 0.50);
		colour = mix(green * (FRONT_FACING ? 1.0 : 0.62), snow, lies) * mix(0.55, 1.0, clamp(info.y, 0.0, 1.0));
	} else {
		colour = vec3(0.36, 0.27, 0.22) * mix(0.6, 1.1, light);
	}
	ALBEDO = SCREEN(in_mood(colour, haze, 0.12));
}
