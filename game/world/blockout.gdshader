shader_type spatial;
// The M1 blockout's one material: vertex colours, wet and shiny on the flat parts, with the
// vertex colour's alpha used as how much it glows (not transparency), and lit window bands
// on building walls (UV.x 1 marks a wall, UV.y is the share of windows lit). UV.x -1 marks
// natural ground (hills, mountains, fields), which is rough instead of wet. UV.x 4 to 9 is a traffic
// light's lamp (TrafficLights.lamp_uv): 4 to 6 red, amber, green with two groups taking turns, 7 to 9
// with three; UV.y is when in the cycle its turn starts.
// Windows are worked out from world position. The floating origin always moves by whole
// multiples of 400 m, and the pattern repeats every 400 m along a wall, so windows never jump
// when the world shifts.

#include "res://game/world/colour.gdshaderinc"
#include "res://game/world/power.gdshaderinc"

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
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// The traffic lights round a junction on the district's edge go out together.
	power = power_at(world_pos, UV.x > 3.0 ? 30.0 : 5.0);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	bool wall = UV.x > 0.5 && UV.x < 3.0 && abs(world_normal.y) < 0.5;
	bool dry_ground = UV.x < -0.5;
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
	ALBEDO = scene_colour(ALBEDO);
	EMISSION = scene_colour(emit * power);
}
