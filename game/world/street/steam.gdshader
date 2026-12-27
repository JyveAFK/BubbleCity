shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, diffuse_lambert_wrap;
// Steam from a vent (StreetModels._steam): each puff turns to the camera, rises, spreads, leans with the
// wind and thins out. The instance's colour: red is when in time this plume starts, green how high it goes.
// Lit like anything else, so it takes the colour of the signs beside it.

#include "res://game/world/colour.gdshaderinc"

uniform vec3 steam_color : source_color = vec3(0.62, 0.65, 0.7);
uniform float thickness : hint_range(0.0, 1.0) = 0.9;
// How much it shows without any light on it.
uniform float glow : hint_range(0.0, 1.0) = 0.25;
uniform float rise = 3.2;
uniform float seconds = 4.5;
uniform vec2 wind = vec2(0.5, 0.25);

varying float age;
varying float seed;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	float turn = TIME / seconds + UV2.x + COLOR.r;
	age = fract(turn);
	seed = hash(vec2(floor(turn) * 0.37 + UV2.x * 7.0, COLOR.r * 31.0));
	float size = mix(0.45, 2.3, sqrt(age));
	vec3 at = MODEL_MATRIX[3].xyz;
	at.y += rise * COLOR.g * age;
	at.xz += wind * age * age * 2.0 + vec2(sin(seed * 6.3 + age * 3.0), cos(seed * 9.1 + age * 2.0)) * 0.25 * age;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	float a = (seed - 0.5) * 3.0 + age * (seed > 0.5 ? 0.6 : -0.6);
	vec2 corner = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * size;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at + right * corner.x + up * corner.y, 1.0)).xyz;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float puff = smoothstep(1.0, 0.1, length(p) + (noise(UV * 3.5 + seed * 40.0) - 0.5) * 0.7);
	puff *= 0.55 + 0.45 * noise(UV * 7.0 + seed * 20.0 - vec2(0.0, age * 2.0));
	ALBEDO = scene_colour(source_light(steam_color));
	EMISSION = scene_colour(source_light(steam_color)) * glow;
	ALPHA = puff * thickness * smoothstep(0.0, 0.12, age) * smoothstep(1.0, 0.35, age);
	ROUGHNESS = 1.0;
}
