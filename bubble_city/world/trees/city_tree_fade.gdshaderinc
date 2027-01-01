// The swap from tree model to distant card, by each tree's own distance from the camera, shared
// by both so they agree. A screen-door dissolve: the card takes exactly the pixels the model
// gives up. CityTrees sets the two distances. After NoisyTerrain's tree_fade.gdshaderinc.

uniform float model_fade_start = 200.0; // Models dissolve into cards between these two, metres.
uniform float model_fade_end = 260.0;

// 1 = draw as a model, 0 = draw as a card, in between = dissolving from one to the other.
// MAIN_CAM, not CAMERA_POSITION_WORLD, so the shadow pass agrees with what is seen.
float tree_model_share(vec3 world_base, vec3 camera) {
	return 1.0 - smoothstep(model_fade_start, model_fade_end, distance(camera, world_base));
}

// A fixed screen-space pattern for dissolving (interleaved gradient noise).
float tree_dither(vec2 pixel) {
	return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}
