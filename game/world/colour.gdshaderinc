#ifndef CITY_COLOUR
#define CITY_COLOUR
// Colours that come out the same in every renderer.
//
// Forward+ takes ALBEDO and EMISSION as linear light, and turns source_color uniforms and textures into
// it. Compatibility (web and phones) takes them as they look on a screen (sRGB), turns them into light
// itself, and leaves source_color ones as they are. The city's shaders do their sums in light, on
// vertex colours that are light already, so in Compatibility the result has to be handed over as sRGB;
// without this everything there is far too dark, with harsh colours.
//
// source_light(): around a source_color uniform or texture, before any sum with it.
// scene_colour(): around what goes into ALBEDO and EMISSION.

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 source_light(vec3 c) {
	return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);
}

vec3 scene_colour(vec3 light) {
	return max(1.055 * pow(max(light, vec3(0.0)), vec3(0.416666667)) - 0.055, vec3(0.0));
}
#else
vec3 source_light(vec3 c) {
	return c;
}

vec3 scene_colour(vec3 light) {
	return light;
}
#endif
#endif
