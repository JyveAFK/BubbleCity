shader_type spatial;
render_mode cull_disabled;
// Distant trees with impostor_layout OFF: one flat card per tree that turns to face the camera,
// showing a side view of the model (a drawn conifer shape until the bake is done, or if it
// fails). After NoisyTerrain's tree_billboard.gdshader.

#include "city_tree_fade.gdshaderinc"
#include "res://neon_shared/colour.gdshaderinc"

uniform sampler2D card_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform bool use_card_texture = false;
uniform vec3 foliage_color : source_color = vec3(0.13, 0.33, 0.15);
uniform float width = 4.0; // The card's size, metres, before the tree's own scale.
uniform float height = 6.0;
uniform float leaf_glow = 0.06;

varying flat float share;

void vertex() {
	share = tree_model_share(MODEL_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	if (share >= 1.0) {
		VERTEX = vec3(0.0);
	} else {
		vec3 to_camera = transpose(mat3(MODEL_MATRIX)) * (CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz);
		to_camera.y = 0.0;
		to_camera = normalize(to_camera + vec3(0.0001, 0.0, 0.0));
		vec3 right = vec3(to_camera.z, 0.0, -to_camera.x);
		VERTEX = right * (UV.x - 0.5) * width + vec3(0.0, (1.0 - UV.y) * height, 0.0);
		NORMAL = normalize(to_camera * 0.5 + vec3(0.0, 1.0, 0.0));
	}
}

void fragment() {
	if (tree_dither(FRAGCOORD.xy) < share) {
		discard;
	}
	vec3 base = source_light(foliage_color);
	if (use_card_texture) {
		vec4 t = texture(card_texture, UV);
		float a = (t.a - 0.5) / max(fwidth(t.a), 0.0001) + 0.5;
		if (a < 0.5) {
			discard;
		}
		base = t.rgb / max(t.a, 0.001);
	} else {
		float y = 1.0 - UV.y;
		float x = abs(UV.x - 0.5) * 2.0;
		float tiers = 0.75 + 0.25 * fract(y * 4.0);
		if (x > (y < 0.1 ? 0.1 : (1.0 - y) * 1.05 * tiers)) {
			discard;
		}
	}
	ALBEDO = scene_colour(base * COLOR.rgb);
	ROUGHNESS = 0.22;
	SPECULAR = 0.5;
	EMISSION = scene_colour(base * COLOR.rgb * leaf_glow);
}
