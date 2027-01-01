shader_type spatial;
render_mode cull_disabled;
// The web and phones only (WebLooks): the trees up close (city_tree_model.gdshader) and their impostors
// (city_tree_impostor.gdshader) in one shader, as each shader more takes seconds to prepare in a browser.
// Keep it the same as those two.

#include "res://bubble_city/world/trees/city_tree_fade.gdshaderinc"
#include "res://neon_shared/colour.gdshaderinc"
#include "res://bubble_city/world/trees/tree_impostor.gdshaderinc"

uniform bool is_impostor = false;
uniform float leaf_glow = 0.06;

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
	cells = vec4(0.0);
	cell2 = vec2(0.0);
	weights = vec3(0.0);
	local = vec3(0.0);
	if (is_impostor ? share >= 1.0 : share <= 0.0) {
		VERTEX = vec3(0.0); // Hidden: collapse to a point so nothing is drawn.
	} else if (is_impostor) {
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
	float dither = tree_dither(FRAGCOORD.xy);
	if (is_impostor ? dither < share : dither >= share) {
		discard;
	}
	vec3 leaf = COLOR.rgb;
	float shine = COLOR.a;
	if (is_impostor) {
		vec4 t = imp_sample(local, cells, cell2, weights);
		// Sharpen the alpha edge so distant (mipmapped) impostors keep their shape.
		float a = (t.a - 0.5) / max(fwidth(t.a), 0.0001) + 0.5;
		if (a < 0.5) {
			discard;
		}
		leaf *= t.rgb / max(t.a, 0.001);
		shine = leaf_glow;
		if (impostor_normals) {
			NORMAL = imp_view_normal(imp_normal(local, cells, cell2, weights), axis_x, axis_y, VIEW_MATRIX);
		}
	}
	ALBEDO = scene_colour(leaf);
	ROUGHNESS = 0.22;
	SPECULAR = 0.5;
	EMISSION = scene_colour(leaf * shine);
}
