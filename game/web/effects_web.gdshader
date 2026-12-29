shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// The web and phones only (WebLooks): smoke, spray, foam, steam and fuel drops in one shader, as each shader more
// takes seconds to prepare in a browser. None of it is what lamps would light has the light of the time of
// day instead (lit).

#include "res://game/world/colour.gdshaderinc"
#include "res://game/player/wake.gdshaderinc"
#include "res://game/world/street/steam.gdshaderinc"

// 0 a particle that faces the camera, 1 the jetski's foam, 2 steam from a vent, 3 one plain colour.
uniform int look = 0;
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D picture : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
// Particles take their own size (as billboard_keep_scale on a StandardMaterial3D).
uniform bool keep_scale = true;
uniform vec3 lit = vec3(1.0);

varying vec2 life;
varying float high;

void vertex() {
	life = vec2(0.0);
	high = 0.0;
	if (look == 0) {
		float c = cos(INSTANCE_CUSTOM.x);
		float s = sin(INSTANCE_CUSTOM.x);
		mat4 facing = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
		facing = facing * mat4(vec4(c, -s, 0.0, 0.0), vec4(s, c, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
		if (keep_scale) {
			VERTEX *= vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
		}
		MODELVIEW_MATRIX = VIEW_MATRIX * facing;
	} else if (look == 2) {
		life = steam_age(TIME, UV2.x, COLOR.r);
		vec3 at = steam_corner(VERTEX.xy, life, MODEL_MATRIX[3].xyz, COLOR.g, INV_VIEW_MATRIX[0].xyz, INV_VIEW_MATRIX[1].xyz);
		high = at.y - MODEL_MATRIX[3].y;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	}
}

void fragment() {
	vec4 dot_here = texture(picture, UV);
	ALBEDO = tint.rgb;
	ALPHA = tint.a;
	if (look == 0) {
		ALBEDO *= dot_here.rgb * COLOR.rgb;
		ALPHA *= dot_here.a * COLOR.a;
	} else if (look == 1) {
		ALBEDO = scene_colour(vec3(0.75, 0.84, 0.9));
		ALPHA = foam_alpha(UV, COLOR.a);
	} else if (look == 2) {
		ALBEDO = scene_colour(source_light(steam_color));
		ALPHA = steam_alpha(UV, life) * steam_foot(high);
	}
	ALBEDO *= lit;
}
