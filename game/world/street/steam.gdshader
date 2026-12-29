shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, diffuse_lambert_wrap;
// Steam from a vent (StreetModels._steam): each puff turns to the camera, rises, spreads, leans with the
// wind and thins out. The instance's colour: red is when in time this plume starts, green how high it goes.
// Lit like anything else, so it takes the colour of the signs beside it.

#include "res://game/world/colour.gdshaderinc"
#include "res://game/world/street/steam.gdshaderinc"

varying vec2 life;
varying float high;

void vertex() {
	life = steam_age(TIME, UV2.x, COLOR.r);
	vec3 at = steam_corner(VERTEX.xy, life, MODEL_MATRIX[3].xyz, COLOR.g, INV_VIEW_MATRIX[0].xyz, INV_VIEW_MATRIX[1].xyz);
	high = at.y - MODEL_MATRIX[3].y;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

void fragment() {
	ALBEDO = scene_colour(source_light(steam_color));
	EMISSION = scene_colour(source_light(steam_color)) * glow;
	ALPHA = steam_alpha(UV, life) * steam_foot(high);
	ROUGHNESS = 1.0;
}
