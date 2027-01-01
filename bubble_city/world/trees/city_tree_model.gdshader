shader_type spatial;
// Close-up placeholder trees: the blockout material's colours (blockout.gdshader without the
// walls), dissolving into the card version further out.

#include "city_tree_fade.gdshaderinc"
#include "res://neon_shared/colour.gdshaderinc"

varying flat float share;

void vertex() {
	share = tree_model_share(MODEL_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	if (share <= 0.0) {
		VERTEX = vec3(0.0); // Hidden: collapse to a point so nothing is drawn.
	}
}

void fragment() {
	if (tree_dither(FRAGCOORD.xy) >= share) {
		discard;
	}
	ALBEDO = scene_colour(COLOR.rgb);
	ROUGHNESS = 0.22;
	SPECULAR = 0.5;
	EMISSION = scene_colour(COLOR.rgb * COLOR.a);
}
