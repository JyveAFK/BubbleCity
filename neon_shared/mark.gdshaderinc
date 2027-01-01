// Marks and posters (MarkTiles): which tile of its sheet a piece shows, and how a mark lies on the ground.
// Desktop: mark.gdshader and poster.gdshader. The web and phones: neon_shared/effects_web.gdshader.

// Marks are drawn this much nearer to the camera than they are, as a share of how far off they are, or the road would flicker through.
const float MARK_NEARER = 0.004;
// Not quite black: on a road at night, which nearly is, a mark is a shade paler than the wet round it, or it would not be seen there at all.
const vec3 MARK_COLOUR = vec3(0.0075, 0.008, 0.0105);
// Marks are gone from this far off, metres.
uniform float gone_at = 100.0;

// tile: the piece's COLOR.r; sheet: how many tiles across and down.
vec2 tile_uv(vec2 uv, float tile, vec2 sheet) {
	float number = floor(tile * sheet.x * sheet.y + 0.5);
	return (vec2(mod(number, sheet.x), floor(number / sheet.x)) + clamp(uv, 0.004, 0.996)) / sheet;
}

float mark_near(vec3 from_camera) {
	return 1.0 - smoothstep(gone_at * 0.6, gone_at, length(from_camera));
}
