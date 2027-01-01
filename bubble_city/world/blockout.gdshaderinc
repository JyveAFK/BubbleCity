// The city's plain surfaces: see blockout.gdshader. With SURFACE_WEB defined it is the far ground and the flood
// water as well (bubble_city/world/web/surface_web.gdshader).

#include "res://neon_shared/colour.gdshaderinc"
#include "res://bubble_city/world/power.gdshaderinc"

uniform float glow = 1.0;
// Natural ground: the same as far_ground.gdshader, so the two meet without a change of shine.
uniform float ground_roughness = 0.7;
uniform float ground_specular = 0.2;
uniform float floor_height = 3.5;
uniform float window_width = 4.0;
uniform vec3 window_color : source_color = vec3(1.0, 0.78, 0.5);
uniform float window_glow = 1.4;
// 1 at night, 0 in the day (CityChunk.set_windows): scales only the windows' glow.
uniform float window_on = 1.0;
// Seconds on the traffic lights' clock (TrafficLights.advance), and its cycle, amber and all red.
uniform float signal_clock = 0.0;
const float SIGNAL_CYCLE = 26.0;
const float SIGNAL_AMBER = 2.0;
const float SIGNAL_ALL_RED = 1.5;

#ifdef SURFACE_WEB
// Which ground this is: 0 the city's, 1 the far ground, 2 flood water (WebLooks).
uniform int look = 0;
#include "res://bubble_city/world/far_ground.gdshaderinc"
#include "res://bubble_city/world/flood.gdshaderinc"
#endif

varying vec3 world_pos;
varying vec3 world_normal;
// How much light a blackout leaves here.
varying float power;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
#ifdef SURFACE_WEB
	if (look == 1) {
		VERTEX.y -= far_drop(distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz, CAMERA_POSITION_WORLD.xz));
	} else if (look == 2) {
		VERTEX.y += flood_rise(COLOR.r);
		NORMAL = vec3(0.0, 1.0, 0.0);
	}
#endif
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// The traffic lights round a junction on the district's edge go out together.
	power = power_at(world_pos, UV.x > 3.0 ? 30.0 : 5.0);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	bool wall = UV.x > 0.5 && UV.x < 3.0 && abs(world_normal.y) < 0.5;
	bool dry_ground = UV.x < -0.5;
#ifdef SURFACE_WEB
	dry_ground = dry_ground || look == 1;
#endif
	float row_blur = fwidth(UV.y);
	if (UV.x < -1.5) {
		// The rows of a field (CityFieldsMesh): UV.y is how far across them, metres, and UV.x how far apart they are.
		// Over 8 m apart it is two wheel tracks. Far off they melt into their average.
		float apart = -UV.x - 2.0;
		float across = UV.y / apart;
		float blur = max(row_blur / apart, 0.0001);
		bool tracks = apart > 8.0;
		float at = abs(fract(across) - 0.5) * 2.0;
		float row = tracks ? 1.0 - smoothstep(0.05, 0.05 + blur * 2.0 + 0.02, abs(at - 0.12)) : smoothstep(0.35, 0.65 + blur, at);
		float near = 1.0 - smoothstep(0.15, 0.6, tracks ? blur * 3.0 : blur);
		ALBEDO *= 1.0 - (tracks ? 0.45 : 0.5) * mix(tracks ? 0.08 : 0.5, row, near);
	}
	ROUGHNESS = dry_ground ? ground_roughness : (wall ? 0.6 : 0.22);
	SPECULAR = dry_ground ? ground_specular : 0.5;
	vec3 emit = COLOR.rgb * COLOR.a * glow;
	if (UV.x > 3.0) {
		int lamp = int(UV.x + 0.5) - 4;
		float share = SIGNAL_CYCLE / (lamp > 2 ? 3.0 : 2.0);
		float local = mod(signal_clock - UV.y * SIGNAL_CYCLE, SIGNAL_CYCLE);
		int lit = local < share - SIGNAL_ALL_RED - SIGNAL_AMBER ? 2 : (local < share - SIGNAL_ALL_RED ? 1 : 0);
		if (lamp % 3 != lit) {
			ALBEDO *= 0.2;
			emit *= 0.004;
		}
	}
	if (wall) {
		float along = world_pos.x * world_normal.z - world_pos.z * world_normal.x;
		float column = floor(along / window_width);
		float storey = floor(world_pos.y / floor_height);
		float in_row = step(0.3, fract(world_pos.y / floor_height)) * step(fract(world_pos.y / floor_height), 0.75);
		float in_column = step(0.25, fract(along / window_width));
		// 400 m / 4 m = 100 columns: the pattern repeats with every origin shift.
		float lit = step(hash12(vec2(mod(column, 100.0), storey) + UV.y * 17.0), UV.y);
		emit += source_light(window_color) * in_row * in_column * lit * window_glow * window_on;
		ALBEDO *= 1.0 - in_row * in_column * 0.5;
	}
#ifdef SURFACE_WEB
	if (look == 2) {
		float away = distance(world_pos, CAMERA_POSITION_WORLD);
		float streak = flood_streak(world_pos.xz, away, TIME);
		ALBEDO = flood_light(streak);
		emit = ALBEDO * sheen;
		ROUGHNESS = flood_roughness(streak);
		SPECULAR = 0.6;
		NORMAL = normalize((VIEW_MATRIX * vec4(flood_normal(world_pos.xz, away, TIME), 0.0)).xyz);
	}
#endif
	ALBEDO = scene_colour(ALBEDO);
	EMISSION = scene_colour(emit * power);
}
