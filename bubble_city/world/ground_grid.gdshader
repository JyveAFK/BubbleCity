shader_type spatial;
// The M0 placeholder ground: dark, wet-looking flat ground with a faint grid in world space
// (minor lines every minor_spacing metres, major every major_spacing), so movement and scale
// read while flying over empty ground. Lines fade out with distance (fwidth) so they never
// shimmer.

#include "res://neon_shared/colour.gdshaderinc"

uniform vec3 ground_color : source_color = vec3(0.035, 0.035, 0.05);
uniform vec3 minor_color : source_color = vec3(0.15, 0.55, 0.7);
uniform vec3 major_color : source_color = vec3(0.95, 0.2, 0.7);
uniform float minor_spacing = 10.0;
uniform float major_spacing = 100.0;
uniform float line_width = 1.2; // In pixels.
uniform float glow = 1.6;
uniform float hole_radius = 0.0; // Metres from the camera left open (0: none).

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float grid_line(vec2 p, float spacing) {
	vec2 cell = p / spacing;
	vec2 width = fwidth(cell);
	vec2 dist = abs(fract(cell - 0.5) - 0.5) / max(width, vec2(1e-5));
	float line = 1.0 - min(min(dist.x, dist.y) / line_width, 1.0);
	// Fade once the lines get closer together than a few pixels.
	float fade = 1.0 - smoothstep(0.08, 0.35, max(width.x, width.y));
	return line * fade;
}

void fragment() {
	if (distance(world_pos.xz, CAMERA_POSITION_WORLD.xz) < hole_radius) {
		discard;
	}
	float minor = grid_line(world_pos.xz, minor_spacing);
	float major = grid_line(world_pos.xz, major_spacing);
	ALBEDO = ground_color;
	ROUGHNESS = 0.18; // Wet.
	METALLIC = 0.0;
	SPECULAR = 0.6;
	EMISSION = scene_colour(source_light(minor_color) * minor * 0.35 * glow + source_light(major_color) * major * glow);
}
