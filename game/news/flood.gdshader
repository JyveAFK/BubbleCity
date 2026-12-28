shader_type spatial;
// Flood water over the streets (NewsFlood): dark, nearly a mirror, with small waves that run along. The mesh is the ground's
// shape; COLOR.r is how much of the full depth there is at each point, 0 at the rim, where the sheet goes
// into the ground. The waves repeat every 400 m, by which the floating origin moves, so they never jump.

#include "res://game/world/colour.gdshaderinc"

uniform vec3 water_color : source_color = vec3(0.16, 0.25, 0.3);
// A little of its own light, or at night it is as black as the wet road; and the pale streaks of scum that drift on it.
uniform float sheen = 0.35;
uniform vec3 streak_color : source_color = vec3(0.45, 0.55, 0.58);
// How deep it is now, metres, and how far under the ground the sheet is where it is dry.
uniform float depth = 0.0;
uniform float hidden = 0.3;

varying vec3 world_pos;

void vertex() {
	VERTEX.y += mix(-hidden, depth, COLOR.r) - hidden * (1.0 - smoothstep(0.0, 0.05, depth));
	NORMAL = vec3(0.0, 1.0, 0.0);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// The slope of one train of waves: how many fit in 400 m each way, how fast, how steep.
vec2 waves(vec2 p, vec2 count, float pace, float steep) {
	vec2 k = count * TAU / 400.0;
	return normalize(k) * cos(dot(p, k) + TIME * pace) * steep;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 slope = waves(p, vec2(61.0, 27.0), 1.7, 0.012) + waves(p, vec2(-38.0, 83.0), 2.1, 0.012)
		+ waves(p, vec2(171.0, -96.0), 3.3, 0.014) + waves(p, vec2(140.0, 233.0), 3.9, 0.014);
	// Far off the waves are smaller than a pixel.
	float away = distance(world_pos, CAMERA_POSITION_WORLD);
	slope *= 1.0 - smoothstep(30.0, 160.0, away);
	NORMAL = normalize((VIEW_MATRIX * vec4(-slope.x, 1.0, -slope.y, 0.0)).xyz);
	vec2 k = p * TAU / 400.0;
	float drift = sin(dot(k, vec2(23.0, 9.0)) + 2.2 * sin(dot(k, vec2(-14.0, 31.0)) + TIME * 0.35) + TIME * 0.5)
		+ sin(dot(k, vec2(57.0, -41.0)) + 1.7 * sin(dot(k, vec2(38.0, 26.0)) - TIME * 0.3) - TIME * 0.4);
	float streak = (1.0 - smoothstep(0.0, 0.16, abs(drift))) * (1.0 - smoothstep(60.0, 220.0, away));
	vec3 light = mix(source_light(water_color), source_light(streak_color), streak * 0.35);
	ALBEDO = scene_colour(light);
	EMISSION = scene_colour(light * sheen);
	ROUGHNESS = mix(0.06, 0.3, streak);
	SPECULAR = 0.6;
}
