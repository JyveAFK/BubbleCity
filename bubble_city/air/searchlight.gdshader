shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// Light that is only drawn, not cast (AirSearch, and an ambulance's open hatch in AirDraw): a searchlight's beam through the air, and the
// patch of light under the hatch. What a searchlight falls on: searchlight_lit.gdshader. COLOR.r is how bright it is there; UV.x is 1 on a beam, which is soft towards its edges as seen from here.
// The instance's custom data: its colour, and how much of it there is.

#include "res://neon_shared/colour.gdshaderinc"

uniform float strength = 1.0;
// Gone from this far away, metres, as the city is in its fog.
uniform float gone_at = 1300.0;
// A beam fades out over this much in front of what is behind it, metres, or its skins would draw rings where they go into a wall.
uniform float soft_end = 5.0;
uniform sampler2D depth_seen : hint_depth_texture, repeat_disable, filter_nearest;

varying flat vec4 light;
varying flat vec3 axis;
varying vec3 at;
varying vec3 outward;

void vertex() {
	light = INSTANCE_CUSTOM;
	axis = normalize(MODEL_MATRIX[2].xyz);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	outward = UV.x > 0.5 ? (MODEL_MATRIX * vec4(VERTEX.xy, 0.0, 0.0)).xyz : vec3(0.0);
}

void fragment() {
	vec3 to_eye = CAMERA_POSITION_WORLD - at;
	float soft = 1.0;
	if (UV.x > 0.5) {
		vec3 across = to_eye - axis * dot(to_eye, axis);
		soft = abs(dot(normalize(outward), across / max(length(across), 0.01)));
		soft *= soft;
		float depth = textureLod(depth_seen, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		vec4 behind = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, depth) * 2.0 - 1.0, 1.0);
#else
		vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
#endif
		soft *= smoothstep(0.0, soft_end, VERTEX.z - behind.z / behind.w);
	}
	float near = 1.0 - smoothstep(gone_at * 0.45, gone_at, length(to_eye));
	float much = COLOR.r * soft * near * light.a * strength;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	much *= 0.2; // There light is added up as it looks on a screen, which makes far more of it.
#endif
	ALBEDO = scene_colour(light.rgb * much);
}
