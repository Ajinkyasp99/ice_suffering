shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, depth_test_disabled, shadows_disabled;
#include "look.gdshaderinc"
// The ring on the snow where the rider will land: blue on the ice, orange beside it.

uniform float good = 0.0;
uniform float shown = 0.0;

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float dash = smoothstep(-0.25, -0.1, sin(atan(q.y, q.x) * 10.0 + TIME * 3.0));
	ALBEDO = SCREEN(mix(vec3(1.0, 0.416, 0.075), vec3(0.039, 0.247, 0.690), good) * mix(mood_tint, vec3(1.0), 0.8));
	ALPHA = shown * mix(0.25, 1.0, dash) * smoothstep(0.74, 0.77, r) * (1.0 - smoothstep(0.97, 1.0, r));
}
