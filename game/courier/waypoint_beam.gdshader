shader_type spatial;
// The mark at the place you are heading for (CityWaypoint): a tube of light with bands winding down it, and an
// arrowhead turning over the door. In a street full of neon being bright is not enough, so it stands out by moving, by
// swelling and shrinking, and by its dark edges, which show against bright walls.
//
// The mesh has both in one, so it is one thing to draw: COLOR.r is 0 on the tube and 1 on the arrowhead. UV is round the
// tube (0 to 1) and metres up it; on the arrowhead's sides across the side (0 to 1) and up it, and UV2.x is 0 or 1
// from side to side.

render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://game/shared/colour.gdshaderinc"

uniform vec3 band_colour : source_color = vec3(0.6, 0.97, 1.0);
uniform vec3 arrow_colour : source_color = vec3(1.0, 0.85, 0.2);
uniform vec3 edge_colour : source_color = vec3(0.02, 0.03, 0.08);
// How far apart the bands are up the tube, metres, and how many pass a second.
uniform float band_every = 3.2;
uniform float band_speed = 0.55;
// Swells a second, and by how much of its width.
uniform float swell_speed = 0.5;
uniform float swell_by = 0.25;
// Turns of the arrowhead a second.
uniform float turn_speed = 0.35;
// The arrowhead's point, metres up, which it grows from.
uniform float arrow_low = 2.7;

varying float away;
varying float swell;
varying float arrow;

void vertex() {
	away = distance(CAMERA_POSITION_WORLD.xz, NODE_POSITION_WORLD.xz);
	swell = sin(TIME * TAU * swell_speed);
	arrow = COLOR.r;
	// Further off it is made bigger, or it would be a thread down the street.
	float grow = clamp(away / 40.0, 1.0, 5.0);
	if (arrow < 0.5) {
		VERTEX.xz *= grow * (1.0 + swell_by * swell);
	} else {
		float turn = TIME * TAU * turn_speed;
		mat2 round_it = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
		VERTEX.xz = round_it * VERTEX.xz * grow;
		VERTEX.y = arrow_low + (VERTEX.y - arrow_low) * grow + (grow - 1.0) * 2.0 + 0.25 * swell;
	}
}

void fragment() {
	if (arrow > 0.5) {
		if (!FRONT_FACING) {
			discard;
		}
		// Dark edges, and every other side darker, so it is seen to turn.
		float to_edge = min(min(UV.x, 1.0 - UV.x) * max(UV.y, 0.0), 1.0 - UV.y);
		float inside = smoothstep(0.09, 0.09 + max(fwidth(to_edge), 0.01), to_edge);
		ALBEDO = scene_colour(mix(source_light(edge_colour), source_light(arrow_colour) * mix(1.0, 0.4, UV2.x), inside));
		ALPHA = 0.95;
	} else {
		float along = UV.y / band_every + UV.x + TIME * band_speed;
		float soft = max(fwidth(UV.y) / band_every, 0.01);
		float middle = abs(fract(along) - 0.5);
		float band = 1.0 - smoothstep(0.19, 0.19 + soft, middle);
		float border = 1.0 - smoothstep(0.29, 0.29 + soft, middle);
		float rim = smoothstep(0.72, 0.86, 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))));
		float strong = 0.8 + 0.2 * swell;
		// The far side of the tube shows faintly through it.
		float side = FRONT_FACING ? 1.0 : 0.35;
		float shown = max(max(0.16, border * 0.75 * side), max(band * 0.9 * strong * side, rim * 0.7));
		ALBEDO = scene_colour(mix(mix(source_light(band_colour) * 0.6, source_light(edge_colour), max(border, rim)), source_light(band_colour), band * (1.0 - rim)));
		// Standing at it you can still see yourself, and it thins out towards the top.
		shown *= mix(mix(0.25, 1.0, smoothstep(1.6, 2.8, UV.y)), 1.0, smoothstep(7.0, 16.0, away));
		ALPHA = shown * (1.0 - smoothstep(50.0, 90.0, UV.y)) * smoothstep(0.5, 2.5, away);
	}
}
