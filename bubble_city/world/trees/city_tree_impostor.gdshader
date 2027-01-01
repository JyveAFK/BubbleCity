shader_type spatial;
render_mode cull_disabled;
// Distant trees as octahedral impostors baked from the tree model (TreeImpostorBaker). The card
// is cut to the tree's silhouette for the view nearest the camera, turns with the tree and shows
// it from above as well as from the side. After NoisyTerrain's tree_impostor.gdshader.

#include "city_tree_fade.gdshaderinc"
#include "res://neon_shared/colour.gdshaderinc"
#include "tree_impostor.gdshaderinc"

uniform float leaf_glow = 0.06; // The model's vertex-colour glow, so cards match at night.

varying flat float share;
varying flat vec4 cells;
varying flat vec2 cell2;
varying flat vec3 weights;
varying vec3 local;
varying flat vec3 axis_x; // The tree's own axes: in fragment() MODEL_MATRIX leaves out the turn of each tree.
varying flat vec3 axis_y;

void vertex() {
	axis_x = MODEL_MATRIX[0].xyz;
	axis_y = MODEL_MATRIX[1].xyz;
	share = tree_model_share(MODEL_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	if (share >= 1.0) {
		VERTEX = vec3(0.0); // Hidden: collapse to a point so nothing is drawn.
	} else {
		vec3 centre = (MODEL_MATRIX * vec4(impostor_center, 1.0)).xyz;
		vec3 d = imp_view_dir(transpose(mat3(MODEL_MATRIX)) * (CAMERA_POSITION_WORLD - centre));
		vec4 fc;
		vec2 fc2;
		vec3 fw;
		imp_frames(d, fc, fc2, fw);
		cells = fc;
		cell2 = fc2;
		weights = fw;
		local = imp_card_point(d, imp_corner(UV, imp_layout_frame(d)));
		VERTEX = impostor_center + local * impostor_radius;
		NORMAL = normalize(d * 0.5 + vec3(0.0, 1.0, 0.0));
	}
}

void fragment() {
	if (tree_dither(FRAGCOORD.xy) < share) {
		discard;
	}
	vec4 t = imp_sample(local, cells, cell2, weights);
	// Sharpen the alpha edge so distant (mipmapped) impostors keep their shape.
	float a = (t.a - 0.5) / max(fwidth(t.a), 0.0001) + 0.5;
	if (a < 0.5) {
		discard;
	}
	// The atlas holds the vertex colours, which are light already, in every renderer.
	vec3 leaf = t.rgb / max(t.a, 0.001) * COLOR.rgb;
	ALBEDO = scene_colour(leaf);
	if (impostor_normals) {
		NORMAL = imp_view_normal(imp_normal(local, cells, cell2, weights), axis_x, axis_y, VIEW_MATRIX);
	}
	ROUGHNESS = 0.22;
	SPECULAR = 0.5;
	EMISSION = scene_colour(leaf * leaf_glow);
}
