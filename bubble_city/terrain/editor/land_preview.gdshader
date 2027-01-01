shader_type spatial;
render_mode cull_disabled;
// The land and the roads' lines in the terrain editor (LandPreview). COLOR.a: 1 is water, 0.5 a steep piece of road.

#include "res://neon_shared/colour.gdshaderinc"

uniform bool is_road = false;
// A line round the hills every so many metres up, and every fifth one is bolder.
uniform float line_every = 10.0;

varying float height;

void vertex() {
	height = VERTEX.y;
	if (is_road) {
		// A little nearer to the eye along its own line of sight: it never sinks into the ground, and stays where it is on the screen.
		vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
		seen.xyz *= 0.985;
		VERTEX = (inverse(MODELVIEW_MATRIX) * seen).xyz;
	}
}

float line_at(float every, float wide) {
	float along = height / every;
	float per_pixel = max(fwidth(along), 0.00001);
	float gap = abs(fract(along - 0.5) - 0.5) / per_pixel;
	// Gone where they would run into each other.
	return (1.0 - smoothstep(wide - 0.5, wide + 0.5, gap)) * (1.0 - smoothstep(0.2, 0.45, per_pixel));
}

void fragment() {
	vec3 look = COLOR.rgb;
	if (is_road) {
		if (COLOR.a > 0.25) {
			look = mix(vec3(0.02), look, step(0.5, fract(UV.y / 12.5)));
		}
	} else if (COLOR.a < 0.5 && height > 1.0) {
		look *= 1.0 - 0.45 * line_at(line_every, 0.7) - 0.4 * line_at(line_every * 5.0, 1.3);
	}
	ALBEDO = scene_colour(look);
	ROUGHNESS = mix(0.9, 0.7, is_road ? 0.0 : COLOR.a);
	SPECULAR = 0.2;
}
