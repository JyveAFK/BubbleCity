shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Stains, skid marks and scorches (MarkTiles): nearly black, as thick as the sheet says, so what is under it keeps its own light.
// COLOR.r is the tile, COLOR.g how dark it is.

#include "res://neon_shared/colour.gdshaderinc"
#include "res://neon_shared/mark.gdshaderinc"

uniform sampler2D picture : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable;

varying float dark;

void vertex() {
	UV = tile_uv(UV, COLOR.r, vec2(4.0));
	dark = COLOR.g * mark_near(MODELVIEW_MATRIX[3].xyz);
	MODELVIEW_MATRIX = mat4(mat3(1.0 - MARK_NEARER)) * MODELVIEW_MATRIX;
}

void fragment() {
	ALBEDO = scene_colour(MARK_COLOUR);
	ALPHA = texture(picture, UV).r * dark;
}
