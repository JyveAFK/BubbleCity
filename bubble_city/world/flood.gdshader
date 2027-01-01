shader_type spatial;
// Flood water over the streets (NewsFlood): dark, nearly a mirror, with small waves that run along. The mesh is the ground's
// shape; COLOR.r is how much of the full depth there is at each point, 0 at the rim, where the sheet goes
// into the ground. The waves repeat every 400 m, by which the floating origin moves, so they never jump.

#include "res://neon_shared/colour.gdshaderinc"
#include "res://bubble_city/world/flood.gdshaderinc"

varying vec3 world_pos;

void vertex() {
	VERTEX.y += flood_rise(COLOR.r);
	NORMAL = vec3(0.0, 1.0, 0.0);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float away = distance(world_pos, CAMERA_POSITION_WORLD);
	NORMAL = normalize((VIEW_MATRIX * vec4(flood_normal(world_pos.xz, away, TIME), 0.0)).xyz);
	float streak = flood_streak(world_pos.xz, away, TIME);
	vec3 light = flood_light(streak);
	ALBEDO = scene_colour(light);
	EMISSION = scene_colour(light * sheen);
	ROUGHNESS = flood_roughness(streak);
	SPECULAR = 0.6;
}
