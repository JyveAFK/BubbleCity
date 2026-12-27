shader_type spatial;
// The ground past the built ring (CityFarGround): sunk well under the built cells, rising to
// its true height beyond them, and open close round the camera so the subway's stairs and the
// drains are never cut through.

#include "res://game/world/colour.gdshaderinc"

uniform float ring_radius = 2200.0;
uniform float hole_radius = 500.0;
uniform float drop_inside = 8.0;
uniform float drop_outside = 0.5;

varying float away;

void vertex() {
	vec2 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	away = distance(world, CAMERA_POSITION_WORLD.xz);
	VERTEX.y -= mix(drop_inside, drop_outside, smoothstep(ring_radius, ring_radius + 600.0, away));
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
