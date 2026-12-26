shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Falling snow. Each flake wraps inside a box around the camera, all on the GPU.

uniform float travelled;
uniform float side;
uniform float rush; // 0 slow to 1 fast: stretches flakes into streaks

const vec3 BOX = vec3(44.0, 26.0, 64.0);
varying float fade;

void vertex() {
	vec3 home = MODEL_MATRIX[3].xyz;
	vec3 drift = vec3(sin(TIME * 0.7 + home.z) * 0.8 - side, -TIME * 2.6, travelled);
	vec3 centre = mod(home + drift, BOX) - vec3(BOX.x * 0.5, 8.0, BOX.z - 12.0);
	vec3 view_centre = (VIEW_MATRIX * vec4(centre.x, centre.y + CAMERA_POSITION_WORLD.y - 6.0, centre.z, 1.0)).xyz;
	vec3 along = (VIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz;
	vec3 view_position = view_centre + vec3(VERTEX.xy, 0.0) + along * VERTEX.y * rush * 9.0;
	fade = smoothstep(-1.0, -5.0, view_centre.z) * (1.0 - smoothstep(36.0, 52.0, -view_centre.z));
	POSITION = PROJECTION_MATRIX * vec4(view_position, 1.0);
}

void fragment() {
	ALBEDO = vec3(1.0);
	ALPHA = fade * 0.85 * (1.0 - smoothstep(0.25, 0.5, length(UV - 0.5)));
}
