shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// The web and phones only (WebLooks): smoke, spray, foam, steam, fuel drops, marks and posters in one shader, as each shader more
// takes seconds to prepare in a browser. None of it is what lamps would light has the light of the time of
// day instead (lit).

#include "res://game/world/colour.gdshaderinc"
#include "res://game/player/wake.gdshaderinc"
#include "res://game/world/street/steam.gdshaderinc"
#include "res://game/decals/mark.gdshaderinc"

// 0 a particle that faces the camera, 1 the jetski's foam, 2 steam from a vent, 3 one plain colour, 4 a mark on the ground,
// 5 a pasted poster (MarkTiles).
uniform int look = 0;
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D picture : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
// Particles take their own size (as billboard_keep_scale on a StandardMaterial3D).
uniform bool keep_scale = true;
uniform vec3 lit = vec3(1.0);

varying vec2 life;
varying float high;
varying float much;

void vertex() {
	life = vec2(0.0);
	high = 0.0;
	much = 0.0;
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
	} else if (look == 4) {
		UV = tile_uv(UV, COLOR.r, vec2(4.0));
		much = COLOR.g * mark_near(MODELVIEW_MATRIX[3].xyz);
		MODELVIEW_MATRIX = mat4(mat3(1.0 - MARK_NEARER)) * MODELVIEW_MATRIX;
	} else if (look == 5) {
		UV = tile_uv(UV, COLOR.r, vec2(4.0, 2.0));
		much = COLOR.g;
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
	} else if (look == 4) {
		ALBEDO = scene_colour(MARK_COLOUR);
		ALPHA = dot_here.r * much;
	} else if (look == 5) {
		ALBEDO = dot_here.rgb * much;
		ALPHA = dot_here.a;
	}
	if (look != 4) {
		ALBEDO *= lit;
	}
}
