shader_type spatial;
// Pasted posters with torn edges (MarkTiles). COLOR.r is the tile, COLOR.g how bright it still is.

#include "res://neon_shared/mark.gdshaderinc"

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// A little light of its own, as the other posters have, or none could be read at night.
uniform float glow = 0.05;

void vertex() {
	UV = tile_uv(UV, COLOR.r, vec2(4.0, 2.0));
}

void fragment() {
	vec4 paper = texture(picture, UV);
	ALBEDO = paper.rgb * COLOR.g;
	EMISSION = ALBEDO * glow;
	ROUGHNESS = 0.75;
	SPECULAR = 0.3;
	ALPHA = paper.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
