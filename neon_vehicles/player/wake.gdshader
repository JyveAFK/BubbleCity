shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// The jetski's foam (JetskiWake): broken up into flecks, thinner as it fades (COLOR.a) and
// towards the strip's edges (UV.x -1 to 1; UV.y is metres along the wake).

#include "res://neon_shared/colour.gdshaderinc"
#include "res://neon_shared/wake.gdshaderinc"

void fragment() {
	ALBEDO = scene_colour(vec3(0.75, 0.84, 0.9));
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALPHA = foam_alpha(UV, COLOR.a);
}
