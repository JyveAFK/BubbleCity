shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The rain round the camera (CityRain): one mesh of streaks, moved here and not simulated, so it
// costs no work a drop and never notices the floating origin. The drops fill a box round the camera
// and wrap round in it; the box is 40 m along x and z, which the origin's 400 m steps divide by.
// Under cover (cover_map: the height of the highest thing over each square metre) a drop is not drawn.
//
// VERTEX: the drop's place in the box, 0 to 1. UV: the streak's corner (x across, y along).
// UV2.x: the drop's rank, 0 to 1: only ranks under how hard it rains are drawn. UV2.y: its group,
// 0 to 3, each with its own speed.

const vec3 BOX = vec3(40.0, 24.0, 40.0);

// How far each group has fallen, wrapped to the box, and its speed (m/s).
uniform vec3 fallen[4];
uniform vec3 speed[4];
// How the camera moves, m/s: the streaks lean into it.
uniform vec3 camera_velocity;
// How many of the drops fall (0 to 1), and the streaks' length in seconds and width in metres.
uniform float amount = 0.0;
uniform float exposure = 0.03;
uniform float width = 0.006;
uniform vec4 tint : source_color = vec4(0.6, 0.65, 0.8, 1.0);
uniform float solid = 0.3;
uniform sampler2D cover_map : filter_nearest, repeat_enable;

varying float fade;

void vertex() {
	int group = int(UV2.y + 0.5);
	vec3 centre = CAMERA_POSITION_WORLD + vec3(0.0, 4.0, 0.0);
	vec3 at = centre + mod(VERTEX * BOX + fallen[group] - centre, BOX) - BOX * 0.5;
	float cover = texelFetch(cover_map, ivec2(mod(floor(at.xz), 40.0)), 0).r;
	vec3 to_camera = CAMERA_POSITION_WORLD - at;
	float away = length(to_camera);
	vec3 streak = (speed[group] - camera_velocity) * exposure;
	// Never so long that a fast ride draws lines right across the screen.
	streak *= min(1.0, 1.2 / max(length(streak), 0.001));
	vec3 side = cross(streak, to_camera);
	side /= max(length(side), 0.0001);
	// At least about a pixel wide, and fainter instead, or far drops flicker.
	float pixel = away * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float wide = max(width, abs(pixel));
	bool drawn = UV2.x < amount && at.y > cover;
	vec3 corner = at + side * (UV.x - 0.5) * wide - streak * UV.y;
	fade = (width / wide) * smoothstep(0.6, 2.0, away) * (1.0 - smoothstep(13.0, 20.0, length(to_camera.xz)));
	POSITION = drawn ? PROJECTION_MATRIX * VIEW_MATRIX * vec4(corner, 1.0) : vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	ALBEDO = tint.rgb;
	// Thin at both ends.
	ALPHA = solid * fade * smoothstep(0.0, 0.3, UV.y) * smoothstep(0.0, 0.3, 1.0 - UV.y);
}
