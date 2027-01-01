shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
#include "look.gdshaderinc"
// One puff of smoke from the engine. It leaves the pipe small, dark and fast, then stays behind in the still air, where it
// swells, turns pale and thins out. vfx/plane_smoke.gd writes a puff once, when it starts, and its flight is worked out
// here. So the columns of its matrix are no turn, but: speed / start, seconds to live, size / turn, picture, metres
// travelled at the start / place. The instance colour is how dark and how thick it is.

uniform sampler2D puffs : repeat_disable, filter_linear_mipmap;
uniform float clock;
uniform float travelled;

varying vec2 at;
varying flat vec3 turn;
varying float dark;
varying float thick;
varying float haze;

void vertex() {
	mat4 grain = MODEL_MATRIX;
	float age = clock - grain[1].x;
	float part = clamp(age / max(grain[1].y, 0.001), 0.0, 1.0);
	// The air stops it quickly.
	vec3 place = grain[3].xyz + grain[0].xyz * (1.0 - exp(-3.2 * max(age, 0.0))) / 3.2;
	place.z += travelled - grain[2].z;
	float far = distance(place, CAMERA_POSITION_WORLD);
	float size = part < 1.0 ? grain[1].z * mix(0.34, 2.1, sqrt(part)) * 1.35 : 0.0;
	thick = COLOR.g * min(1.0, part * 14.0) * pow(1.0 - part, 1.4) * smoothstep(3.0, 9.0, far);
	size *= step(0.004, thick);
	at = UV;
	turn = vec3(cos(grain[2].x), sin(grain[2].x), grain[2].y);
	dark = COLOR.r * pow(1.0 - part, 1.5);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, vec4(place, 1.0));
	haze = haze_at(far);
}

void fragment() {
	vec2 q = at - 0.5;
	vec2 p = clamp(vec2(turn.x * q.x + turn.y * q.y, -turn.y * q.x + turn.x * q.y) + 0.5, 0.01, 0.99);
	vec4 puff = texture(puffs, (p + vec2(mod(turn.z, 2.0), floor(turn.z * 0.5))) * 0.5);
	// Lit from above, blue-grey below. The picture knows which way each lump points.
	vec2 way = puff.rg * 2.0 - 1.0;
	float up = turn.y * way.x + turn.x * way.y;
	float light = clamp(0.5 + 0.40 * up - 0.25 * q.y, 0.0, 1.0);
	vec3 colour = mix(mix(vec3(0.50, 0.55, 0.63), vec3(0.86, 0.88, 0.91), light), mix(vec3(0.15, 0.15, 0.18), vec3(0.42, 0.42, 0.46), light), dark);
	ALBEDO = SCREEN(in_mood(colour, haze, 0.15));
	ALPHA = thick * puff.a * (1.0 - smoothstep(0.40, 0.50, length(q)));
}
