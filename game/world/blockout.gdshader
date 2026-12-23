shader_type spatial;
// The M1 blockout's one material: vertex colours, wet and shiny on the flat parts, with the
// vertex colour's alpha used as how much it glows (not transparency), and lit window bands
// on building walls (UV.x 1 marks a wall, UV.y is the share of windows lit). UV.x -1 marks
// natural ground (hills, mountains, fields), which is rough instead of wet.
// Windows are worked out from world position. The floating origin always moves by whole
// multiples of 400 m, and the pattern repeats every 400 m along a wall, so windows never jump
// when the world shifts.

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

varying vec3 world_pos;
varying vec3 world_normal;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	bool wall = UV.x > 0.5 && abs(world_normal.y) < 0.5;
	bool dry_ground = UV.x < -0.5;
	ROUGHNESS = dry_ground ? ground_roughness : (wall ? 0.6 : 0.22);
	SPECULAR = dry_ground ? ground_specular : 0.5;
	vec3 emit = COLOR.rgb * COLOR.a * glow;
	if (wall) {
		float along = world_pos.x * world_normal.z - world_pos.z * world_normal.x;
		float column = floor(along / window_width);
		float storey = floor(world_pos.y / floor_height);
		float in_row = step(0.3, fract(world_pos.y / floor_height)) * step(fract(world_pos.y / floor_height), 0.75);
		float in_column = step(0.25, fract(along / window_width));
		// 400 m / 4 m = 100 columns: the pattern repeats with every origin shift.
		float lit = step(hash12(vec2(mod(column, 100.0), storey) + UV.y * 17.0), UV.y);
		emit += window_color * in_row * in_column * lit * window_glow * window_on;
		ALBEDO *= 1.0 - in_row * in_column * 0.5;
	}
	EMISSION = emit;
}
