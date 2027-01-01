shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, shadows_disabled, cull_front, fog_disabled;
// What a searchlight falls on (AirSearch): everything seen inside its beam is lit, ground, walls, roofs and cars alike, so the light bends round corners by
// itself. Drawn on the far side of a hull round the beam (AirSearch.hull()); each pixel asks the depth picture where the thing seen there is.
// The hull's place: the lamp is at its origin, the beam goes down -Z, as long as Z and at its end as wide as X.
// The instance's custom data: how much light, from which part of its length on it fades out, as it does not go through walls, and how wide the lamp
// is, as a part of the end's width.

#include "res://neon_shared/colour.gdshaderinc"

uniform sampler2D depth_seen : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D scene_seen : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec3 light_colour : source_color = vec3(0.8, 0.91, 1.0);
// Dark things come up this many times brighter, in their own colour, and get this much of the light's.
uniform float lift = 5.0;
uniform float glare = 0.16;
// Things brighter than this gain no more, such as lit windows.
uniform float bright = 0.12;
// Gone from this far away, metres, as the city is in its fog.
uniform float gone_at = 1300.0;

varying flat vec3 much;
varying flat vec3 from;
varying flat vec3 way;
varying flat vec2 size;

void vertex() {
	much = INSTANCE_CUSTOM.rgb;
	from = MODEL_MATRIX[3].xyz;
	size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	way = -MODEL_MATRIX[2].xyz / size.y;
}

// Where the thing seen at a spot on the screen is, from the camera.
vec3 seen_at(vec2 uv, mat4 unproject) {
	float depth = textureLod(depth_seen, uv, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 at = unproject * vec4(vec3(uv, depth) * 2.0 - 1.0, 1.0);
#else
	vec4 at = unproject * vec4(uv * 2.0 - 1.0, depth, 1.0);
#endif
	return at.xyz / at.w;
}

// The smaller of the steps to either side: the other one may go over an edge.
vec3 step_along(vec3 here, vec2 uv, vec2 by, mat4 unproject) {
	vec3 on = seen_at(uv + by, unproject) - here;
	vec3 back = here - seen_at(uv - by, unproject);
	return dot(on, on) < dot(back, back) ? on : back;
}

void fragment() {
	vec3 seen = seen_at(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec3 at = (INV_VIEW_MATRIX * vec4(seen, 1.0)).xyz - from;
	float along = dot(at, way);
	float part = along / size.y;
	float out_from = length(at - way * along) / (size.x * mix(much.b, 1.0, part));
	if (part <= 0.0 || part >= 1.0 || out_from >= 1.0) {
		discard;
	}
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec3 right = step_along(seen, SCREEN_UV, vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	vec3 up = step_along(seen, SCREEN_UV, vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	vec3 facing = normalize(cross(right, up));
	facing *= -sign(dot(facing, seen)); // Towards the camera, as what is seen always is.
	// What faces away from the lamp stays dark.
	float falls = smoothstep(0.0, 0.3, -dot(facing, mat3(VIEW_MATRIX) * normalize(at)));
	float light = falls * (1.0 - smoothstep(0.7, 1.0, out_from)) * (1.0 - smoothstep(much.g, 1.0, part)) * smoothstep(1.5, 4.0, along)
			* (1.0 - smoothstep(gone_at * 0.45, gone_at, length(seen))) * much.r;
	vec3 own = textureLod(scene_seen, SCREEN_UV, 0.0).rgb;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	own = source_light(own);
#endif
	vec3 lit = own * min(1.0, bright / max(max(own.r, own.g), max(own.b, 0.0001))) * lift + glare;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// There light is added up as it looks on a screen: add the difference between the two.
	ALBEDO = scene_colour(own + lit * source_light(light_colour) * light) - scene_colour(own);
#else
	ALBEDO = lit * light_colour * light;
#endif
}
