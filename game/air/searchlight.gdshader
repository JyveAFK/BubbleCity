shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// Light that is only drawn, not cast (AirSearch, and an ambulance's open hatch in AirDraw): a searchlight's beam through the air, and the
// patch of light under the hatch. What a searchlight falls on: searchlight_lit.gdshader. COLOR.r is how bright it is there; UV.x is 1 on a beam, which is soft towards its edges as seen from here.
// The instance's custom data: its colour, and how much of it there is.

#include "res://game/world/colour.gdshaderinc"

uniform float strength = 1.0;
// Gone from this far away, metres, as the city is in its fog.
uniform float gone_at = 1300.0;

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
	}
	float near = 1.0 - smoothstep(gone_at * 0.45, gone_at, length(to_eye));
	float much = COLOR.r * soft * near * light.a * strength;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	much *= 0.2; // There light is added up as it looks on a screen, which makes far more of it.
#endif
	ALBEDO = scene_colour(light.rgb * much);
}
