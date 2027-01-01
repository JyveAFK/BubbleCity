shader_type spatial;
// The ground past the built ring (CityFarGround): sunk well under the built cells, rising to
// its true height beyond them, and open close round the camera so the subway's stairs and the
// drains are never cut through.

#include "res://neon_shared/colour.gdshaderinc"
#include "res://bubble_city/world/far_ground.gdshaderinc"

varying float away;

void vertex() {
	vec2 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	away = distance(world, CAMERA_POSITION_WORLD.xz);
	VERTEX.y -= far_drop(away);
}

void fragment() {
	if (away < hole_radius) {
		discard;
	}
	ALBEDO = scene_colour(COLOR.rgb);
	ROUGHNESS = 0.7;
	SPECULAR = 0.2;
	EMISSION = scene_colour(COLOR.rgb * COLOR.a);
}
