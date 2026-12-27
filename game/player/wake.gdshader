shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// The jetski's foam (JetskiWake): broken up into flecks, thinner as it fades (COLOR.a) and
// towards the strip's edges (UV.x -1 to 1; UV.y is metres along the wake).

#include "res://game/world/colour.gdshaderinc"

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(cell), hash12(cell + vec2(1.0, 0.0)), f.x),
		mix(hash12(cell + vec2(0.0, 1.0)), hash12(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float edge = 1.0 - smoothstep(0.45, 1.0, abs(UV.x));
	float flecks = value_noise(vec2(UV.x * 3.0, UV.y * 2.2)) * 0.6 + value_noise(vec2(UV.x * 7.0, UV.y * 6.0)) * 0.4;
	ALBEDO = scene_colour(vec3(0.75, 0.84, 0.9));
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALPHA = clamp(edge * smoothstep(0.75 - COLOR.a * 0.75, 1.0 - COLOR.a * 0.5, flecks) * min(COLOR.a * 2.0, 1.0), 0.0, 1.0);
}
