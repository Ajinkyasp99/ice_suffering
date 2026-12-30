shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
#include "look.gdshaderinc"
// One puff of the avalanche. It faces the camera, and its picture knows which way the snow points, so the sun can light
// it. INSTANCE_CUSTOM: turn, picture (0 to 3) plus thin mist (0 to 0.9), how solid it is, height over the snow.

uniform sampler2D puffs : repeat_disable, filter_linear_mipmap;
uniform float clock = 0.0;

varying vec2 at;
varying flat vec4 look;
varying float rise;
varying float ahead;
varying float haze;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	at = VERTEX.xy;
	look = INSTANCE_CUSTOM;
	rise = look.w + up.y * at.y * size;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
	vec3 seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ahead = -seen.z;
	haze = haze_at(length(seen));
}

void fragment() {
	if (dot(at, at) > 1.0 || rise < -0.8) {
		discard;
	}
	float c = cos(look.x);
	float s = sin(look.x);
	// The lump churns slowly, so its outline never stands still.
	vec2 p = at + 0.05 * vec2(sin(at.y * 5.0 + clock * 1.7 + look.x * 9.0), cos(at.x * 5.0 - clock * 1.4 + look.x * 5.0));
	p = vec2(c * p.x + s * p.y, -s * p.x + c * p.y);
	if (max(abs(p.x), abs(p.y)) > 0.99) {
		discard;
	}
	float pick = floor(look.y + 0.05);
	float mist = (look.y - pick) / 0.9;
	vec4 t = texture(puffs, (p * 0.5 + 0.5 + vec2(mod(pick, 2.0), floor(pick * 0.5))) * 0.5);
	float solid = t.a * look.z * smoothstep(-0.8, 1.6, rise) * smoothstep(1.5, 9.0, ahead);
	if (solid < 0.004) {
		discard;
	}
	vec2 q = t.rg * 2.0 - 1.0;
	q = mix(vec2(c * q.x - s * q.y, s * q.x + c * q.y), at * 0.9, 0.38);
	vec3 n = vec3(q, sqrt(max(0.0, 1.0 - dot(q, q))));
	vec3 sun = normalize((VIEW_MATRIX * vec4(-0.55, 0.78, -0.12, 0.0)).xyz);
	float light = smoothstep(-0.30, 0.95, dot(n, sun)) * mix(0.60, 1.0, smoothstep(0.0, 16.0, rise));
	vec3 colour = mix(vec3(0.53, 0.66, 0.82), vec3(0.79, 0.88, 0.96), smoothstep(0.0, 0.5, light));
	colour = mix(colour, vec3(1.0, 0.995, 0.98), smoothstep(0.38, 0.95, light));
	colour *= mix(0.80, 1.05, t.b);
	colour = mix(colour, vec3(0.93, 0.97, 1.0), mist);
	ALBEDO = SCREEN(in_mood(colour, haze * 0.8, 0.12));
	ALPHA = solid;
}
