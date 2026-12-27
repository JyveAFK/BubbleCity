shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
// The light a car's headlights throw on the road in front of it, faked for every car (TrafficDraw
// gives the nearest few real ones as well). COLOR.r is how bright it is there.

#include "res://game/world/colour.gdshaderinc"

uniform float strength = 0.1;

varying flat float there;

void vertex() {
	there = INSTANCE_CUSTOM.z;
}

void fragment() {
	ALBEDO = scene_colour(vec3(1.0, 0.93, 0.78) * COLOR.r * strength * there);
}
