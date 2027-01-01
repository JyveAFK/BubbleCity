// The buildings' look (M3), shared by the three building materials: building_stone.gdshader (walls,
// stone trim, roofs, and all the windows, lights and small painted parts), building_metal.gdshader
// and building_struts.gdshader (beams, braces and masts). Each defines BUILDING_STONE,
// BUILDING_METAL or BUILDING_STRUTS, then includes this. The web's building_web.gdshader is all three in one
// (BUILDING_WEB), told apart by made_of, and so is building_sheet.gdshader, for your texture sheet (BUILDING_SHEET, SharedSheet). Vertex colours as in the blockout
// shader (the alpha is how much the colour glows, not transparency), plus windows drawn on the
// walls rather than built, so towers stay cheap.
//
// Every mesh with this material comes from CityMeshBuilder.arrays_building():
//   UV       texture coordinates in metres on the face (u right, v down), never stretched;
//   CUSTOM0  four bytes: the window style (low half, CityBuildings.WindowStyle) and whose
//            building it is (high half, CityPeople.Kind); the building's own number, so each
//            building gets its own lit windows; the share of its windows lit at night; and
//            what the part is made of (CityMeshBuilder.Part), plus 8 for styles from 16 up,
//            plus 16 times the street's turn to switch its neon off at dawn;
//   UV2      on walls: metres along the wall and metres above the building's foot. The length
//            along the wall is stretched so a whole number of window columns fits, so windows
//            line up with the corners.
// These are the chunk's own coordinates, not world positions, so nothing moves when the
// floating origin shifts.
// Style 7 (WindowStyle.METAL) is a plain part in its people's metal, 8 (CHECKS) one painted in
// checks, 9 to 11 are orc, dwarf and goblin windows, 12 to 15 elf, high elf, dark elf and undead ones,
// 16 to 20 troll, gnome, mindflayer, Dark order and other dimension.
// Style 21 (WindowStyle.CLOCK) is a clock's dial: UV2 is the place on it, -1 to 1, and the hands are drawn here.
// Style 6 (WindowStyle.PANE) is a pane of glass on its own (the village houses' windows):
// the whole face is one window, lit or not.
//
// Your own textures go in the materials (bubble_city/world/materials/, or your own in CitySettings,
// "Materials"). One set does for every group: CityPeople passes each group's tint and glow in
// (CityChunk.set_peoples), so the same stone reads as dwarven or orcish. The look-ups below:
// their_light, their_metal, their_struts, their_glow.

#include "res://neon_shared/colour.gdshaderinc"
#include "res://bubble_city/world/power.gdshaderinc"

#ifdef BUILDING_SHEET
// What this part is, as below: with the sheet all three are in one mesh.
varying flat int made_of;
#elif defined(BUILDING_WEB)
// What this material is: 0 stone, 1 metal, 2 struts (CityChunk.Mat).
uniform int made_of = 0;
#endif
uniform float glow = 1.0;
uniform float window_glow = 1.5;
// 1 at night, 0 in the day (CityChunk.set_windows): scales only the windows' glow.
uniform float window_on = 1.0;
// The share of streets whose neon is on (CityChunk.set_neon): 1 at night, falling to 0 over dawn.
// Neon is what glows by itself (signs, lamps) and the peoples' lit trim, not the windows.
uniform float neon_on = 1.0;
// The time the clocks show, hours (CityChunk.set_clock).
uniform float clock_hour = 0.0;
uniform vec3 warm_color : source_color = vec3(1.0, 0.76, 0.46);
uniform vec3 cool_color : source_color = vec3(0.78, 0.88, 1.0);
uniform vec3 office_color : source_color = vec3(0.82, 1.0, 0.9);
uniform vec3 neon_a : source_color = vec3(1.0, 0.2, 0.75);
uniform vec3 neon_b : source_color = vec3(0.15, 0.9, 1.0);
uniform vec3 stained_color : source_color = vec3(0.65, 0.25, 1.0);

// The peoples (CityPeople, filled by CityChunk.set_peoples), by CityPeople.Kind. 0 (humans) uses none of this.
// Colours are linear.
const float PEOPLE_STEP = 16.0;
// rgb: their light; a: the share of lit windows in it.
uniform vec4 people_light[16];
// rgb: their metal; a: its roughness.
uniform vec4 people_metal[16];
// How metallic, rust, flicker, how strong the lit line on the trim is.
uniform vec4 people_finish[16];
// Storeys between bands, window columns between uprights (0: none), 1 for painted checks.
uniform vec4 people_trim[16];
// How much their lit line lights the wall round it, and how much their trim stands out at night.
uniform float wall_wash = 0.55;
uniform float trim_wash = 0.1;
uniform float metal_sheen = 0.12;
uniform float paint_sheen = 0.1;
uniform vec3 rust_color : source_color = vec3(0.42, 0.19, 0.08);

// How strongly each group's glow map shines, in its light: x stone, y metal, z struts.
uniform vec4 people_glow[16];
// rgb: their struts' tint; a: how much of each texture's own colour their tint replaces.
uniform vec4 people_struts[16];

#ifdef BUILDING_SHEET
// Your sheet (SharedSheet). The areas that repeat, a layer each: colour, and normal (x, y), roughness, metal.
uniform sampler2DArray area_colour : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray area_finish : repeat_enable, filter_linear_mipmap_anisotropic;
// Repeats a metre, by layer.
uniform vec2 area_repeats[16];
uniform int wall_areas[8];
uniform int wall_count = 0;
// By CityPeople.Kind, -1 for those with walls like everyone's; and by CityMeshBuilder.Part, -1 for none.
uniform int people_areas[16];
uniform int part_areas[8];
uniform vec3 glass_color : source_color = vec3(0.07);
// Metal, roughness.
uniform vec2 glass_finish = vec2(0.0, 0.1);
// The whole sheet, for your own models.
uniform sampler2D sheet_colour : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D sheet_finish : filter_linear_mipmap_anisotropic, hint_default_black;
uniform sampler2D sheet_glow : source_color, filter_linear_mipmap_anisotropic, hint_default_black;
uniform float model_glow = 2.0;
uniform float normal_strength : hint_range(0.0, 4.0) = 1.0;
uniform float tint_amount : hint_range(0.0, 1.0) = 0.6;
varying flat int area;
varying flat float is_model;
// Your vehicles' paint: the areas of the sheet that take it (from, to, by UV) and the colour each has, as light.
uniform vec4 paint_areas[16];
uniform vec3 paint_colours[16];
uniform int paint_count = 0;
uniform float paint_amount : hint_range(0.0, 1.0) = 1.0;
// The traffic's paints (CarLook.paints).
uniform vec3 paints[16] : source_color;
// This one's paint, as light, and 1 if it has any.
varying flat vec4 paint;
#else
group_uniforms Textures;
// Tiling textures with mipmaps, laid on by UV1 with no triplanar.
uniform sampler2D albedo_texture : source_color, repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D normal_texture : repeat_enable, filter_linear_mipmap_anisotropic, hint_normal;
uniform sampler2D roughness_texture : repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;
// Where it glows, in each group's own light.
uniform sampler2D glow_texture : source_color, repeat_enable, filter_linear_mipmap_anisotropic, hint_default_black;
// How much of a wall one repeat covers, metres.
uniform float texture_metres : hint_range(0.25, 32.0) = 4.0;
uniform float normal_strength : hint_range(0.0, 4.0) = 1.0;
uniform float roughness_strength : hint_range(0.0, 2.0) = 1.0;
// Which channel of roughness_texture holds the roughness (green in an ORM texture).
uniform int roughness_channel : hint_enum("Red", "Green", "Blue") = 0;
uniform float glow_strength : hint_range(0.0, 8.0) = 1.5;
// The tint for buildings of no group (humans): 0 the texture's own colours, 1 only its light and
// dark in the building's colour.
uniform float tint_amount : hint_range(0.0, 1.0) = 0.8;
group_uniforms;
// Which textures are filled in: set by CityChunk (x albedo, y normal, z roughness, w glow).
uniform vec4 texture_on = vec4(0.0);
#endif

varying vec3 local_normal;
// The window style, the building's seed and its lit share, passed flat (not interpolated):
// interpolated, they wobble by a hair across each triangle, and the hash below turns that
// wobble into speckled windows wherever a window's hash sits close to the lit share.
varying flat vec3 building_info;
varying flat vec4 their_light;
varying flat vec4 their_metal;
varying flat vec4 their_finish;
varying flat vec4 their_trim;
varying flat vec4 their_glow;
varying flat vec4 their_struts;
varying flat float is_people;
varying flat float part;
varying flat float neon;
// How much light a blackout leaves here.
varying flat float power;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Smooth noise, 0 to 1.
float soft_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), p - i);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

// How bright a wavering light is now, 0 to 1: it drifts and now and then sinks, about once a
// second at the fastest, so it never strobes. Each light (id) keeps its own time.
float waver(float id, float amount) {
	float t = TIME * 0.9 + id * 97.0;
	return mix(1.0, 0.12 + 0.88 * smoothstep(0.22, 0.6, soft_noise(vec2(t, id * 31.0))), amount);
}

// How much of a pixel a line covers: lines line_w wide every period along x (the first on 0),
// px: how much x a pixel spans. Far off it settles to an even tone instead of shimmering.
float line(float x, float period, float line_w, float px) {
	float d = abs(fract(x / period + 0.5) - 0.5) * period;
	return clamp((line_w * 0.5 - d) / max(px, 0.0001) + 0.5, 0.0, 1.0) * min(1.0, line_w / max(px, 0.0001));
}

// How much of a pixel a clock's hand covers: p on the dial, turn how far round the hand is (0 to 1,
// clockwise from the top), its length and half its width, px how much of the dial a pixel spans.
float clock_hand(vec2 p, float turn, float len, float half_w, float px) {
	vec2 way = vec2(sin(turn * TAU), cos(turn * TAU));
	float across = abs(p.x * way.y - p.y * way.x) - half_w;
	float along = abs(dot(p, way) - len * 0.5) - len * 0.5 - half_w;
	return clamp(0.5 - max(across, along) / px, 0.0, 1.0) * min(1.0, 2.0 * half_w / px);
}

// A window's light colour, picked from its own hash: mostly warm homes and cool offices,
// now and then neon.
vec3 light_color(float h, float style) {
	if (style > 2.5 && style < 3.5 && h > 0.8) {
		return source_light(stained_color);
	}
	if (h > 0.96) {
		return source_light(neon_a);
	}
	if (h > 0.92) {
		return source_light(neon_b);
	}
	if (style > 1.5 && style < 2.5) {
		return h > 0.45 ? source_light(office_color) : source_light(cool_color);
	}
	return h > 0.35 ? source_light(warm_color) : source_light(cool_color);
}

float own_px(vec2 dx, vec2 dy) {
	return max(max(abs(dx.x), abs(dy.x)), max(abs(dx.y), abs(dy.y)));
}

#ifdef BUILDING_SHEET
// A colour of the sheet, at uv, in a vehicle's paint. In an area that takes it, what is the area's own colour is changed for the paint, as light or
// dark as it was; what is mixed in or on top (rivets, gaps, vents) stays.
vec3 painted(vec3 was, vec2 uv) {
	vec2 at = fract(uv);
	for (int i = 0; i < paint_count; i++) {
		if (at.x < paint_areas[i].x || at.y < paint_areas[i].y || at.x > paint_areas[i].z || at.y > paint_areas[i].w) {
			continue;
		}
		vec3 own = paint_colours[i];
		vec3 own_hue = own - vec3(dot(own, vec3(1.0 / 3.0)));
		vec3 hue = was - vec3(dot(was, vec3(1.0 / 3.0)));
		float size = max(dot(own_hue, own_hue), 0.0001);
		float share = max(dot(hue, own_hue) / size, 0.0);
		// Another colour altogether is no paint.
		vec3 other = hue - own_hue * share;
		share *= (1.0 - smoothstep(0.04, 0.16, dot(other, other) / size)) * paint.a * paint_amount;
		return max(was + (paint.rgb - own) * share, vec3(0.0));
	}
	return was;
}
#endif

void vertex() {
	// The chunk's own frame (chunks are never turned), unlike NORMAL in fragment(), which is
	// in view space.
	local_normal = NORMAL;
	power = power_at((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, 5.0);
	vec4 info = floor(CUSTOM0 * 255.0 + 0.5);
	float people = floor(info.x / PEOPLE_STEP);
	is_people = step(0.5, people);
	int row = int(people + 0.5);
	their_light = people_light[row];
	their_metal = people_metal[row];
	their_finish = people_finish[row];
	their_trim = people_trim[row];
	their_glow = people_glow[row];
	their_struts = people_struts[row];
	float style_in = info.x - people * PEOPLE_STEP;
	// The part, and the style's top bit.
	part = mod(info.w, 8.0);
	style_in += mod(floor(info.w / 8.0), 2.0) * 16.0;
	// Each street fades out in its turn, quickly.
	float turn = floor(info.w / 16.0);
	neon = smoothstep(0.0, 0.012, neon_on - (turn + 0.3) / 16.0);
	building_info = vec3(style_in, info.y / 256.0, info.z / 255.0);
#ifdef BUILDING_SHEET
	// A mesh without the buildings' data is a model of yours. A building's number is never 0 (CityMeshBuilder.arrays_building).
	is_model = info.x < 0.5 && info.y < 0.5 ? 1.0 : 0.0;
	// The colour says which paint (SharedSheet): an alpha of 0 is a paint of its own, as in traffic.gdshader; black takes none;
	// else it is the car's in the traffic, or the copy's own colour (parked cars). A mesh without colours is white, and takes none.
	// It is not an instance uniform: the web has room for few, and every building would use one.
	paint = vec4(COLOR.rgb, 1.0);
	if (COLOR.a < 0.5) {
		paint.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	} else if (max(COLOR.r, max(COLOR.g, COLOR.b)) < 0.001) {
		paint.a = 0.0;
	} else if (INSTANCE_CUSTOM.z > 0.0) {
		paint.rgb = source_light(paints[int(INSTANCE_CUSTOM.x + 0.5)]);
	} else if (min(COLOR.r, min(COLOR.g, COLOR.b)) > 0.999) {
		paint.a = 0.0;
	}
	int kind = int(part + 0.5);
	made_of = kind == 2 ? 1 : (kind == 6 ? 2 : 0);
	area = part_areas[kind];
	if (kind == 1) {
		area = people_areas[row];
		if (area < 0 && wall_count > 0) {
			area = wall_areas[int(hash12(vec2(info.y, 7.0)) * float(wall_count)) % wall_count];
		}
	}
#endif
}

void fragment() {
	ALBEDO = COLOR.rgb;
	// Wet, shiny roofs and flat parts; duller walls.
	ROUGHNESS = abs(local_normal.y) > 0.5 ? 0.22 : 0.6;
	SPECULAR = 0.5;
	// Below half it is only a wall or roof kept from going quite black, not a light.
	vec3 emit = COLOR.rgb * COLOR.a * glow * (COLOR.a > 0.49 ? neon : 1.0);
	float style = building_info.x;
	float seed = building_info.y;
	float lit_share = building_info.z;
	bool wall = (style > 0.5 && style < 5.5 || style > 8.5 && style < 20.5) && abs(local_normal.y) < 0.5;
#ifdef BUILDING_STONE
	// Walls, trim and roofs; not the glass, lights and painted odds and ends.
	bool own = part > 0.5 && part < 1.5 || part > 2.5 && part < 3.5 || part > 4.5 && part < 5.5;
#else
	bool own = true;
#endif
#ifdef BUILDING_WEB
	own = own || made_of != 0;
#endif
	own = own && COLOR.a < 0.5;
#ifdef BUILDING_SHEET
	own = own && area >= 0;
	vec2 per_metre = area_repeats[max(area, 0)];
	// The model's own UVs.
	vec2 model_dx = dFdx(UV);
	vec2 model_dy = dFdy(UV);
#else
	float per_metre = 1.0 / max(texture_metres, 0.01);
#endif
	vec2 own_uv = UV * per_metre;
	// Pixel sizes, taken here because they can't be inside a branch.
	vec2 own_dx = dFdx(UV) * per_metre;
	vec2 own_dy = dFdy(UV) * per_metre;
	vec3 own_detail = vec3(1.0);
	vec3 own_color = vec3(1.0);
	// How much of the texture is left once glass and painted metal have covered it.
	float own_left = own ? 1.0 : 0.0;
#ifdef BUILDING_SHEET
	if (own) {
		own_color = source_light(textureGrad(area_colour, vec3(own_uv, float(area)), own_dx, own_dy).rgb);
		own_detail = own_color / max(source_light(textureLod(area_colour, vec3(0.5, 0.5, float(area)), 20.0).rgb), vec3(0.02));
	}
#else
	if (own && texture_on.x > 0.5) {
		own_color = source_light(textureGrad(albedo_texture, own_uv, own_dx, own_dy).rgb);
		// Against its own average colour (its smallest mipmap), so it adds detail and no darkness.
		own_detail = own_color / max(source_light(textureLod(albedo_texture, vec2(0.5), 20.0).rgb), vec3(0.02));
	}
#endif
	bool peoples = is_people > 0.5;
	vec2 wall_px = fwidth(UV2);
	if (peoples && COLOR.a > 0.5) {
		// Their lamps and signs.
		emit *= waver(seed, their_finish.z);
	}
	if (style > 6.5 && style < 7.5) {
		// A plain part in their metal, or their struts' own tint.
#if defined(BUILDING_WEB)
		vec3 tint = made_of == 2 ? their_struts.rgb : their_metal.rgb;
#elif defined(BUILDING_STRUTS)
		vec3 tint = their_struts.rgb;
#else
		vec3 tint = their_metal.rgb;
#endif
		ALBEDO = mix(tint, source_light(rust_color), their_finish.y * 0.5);
		METALLIC = their_finish.x;
		ROUGHNESS = their_metal.a;
		// A little of its own light, or brass is as black as iron at night.
		emit = ALBEDO * metal_sheen * window_on;
	}
#ifdef BUILDING_WEB
	else if (made_of != 0) {
		// The rest is for walls.
		wall = false;
	}
#endif
#ifdef BUILDING_STONE
	else if (style > 7.5 && style < 8.5) {
		// Painted in big checks, dark and light, a metre a side, a little worn.
		vec2 square = floor(UV);
		float px = max(own_px(dFdx(UV), dFdy(UV)), 0.0001);
		float check = mix(0.5, mod(square.x + square.y, 2.0), clamp(1.5 - px * 2.0, 0.0, 1.0));
		ALBEDO = mix(vec3(0.02), COLOR.rgb, check) * mix(0.75, 1.0, soft_noise(UV * 1.7 + seed * 31.0));
		emit = ALBEDO * paint_sheen * window_on;
	} else if (style > 5.5 && style < 6.5) {
		// A pane of glass: lit or not as a whole.
		float lit = step(seed, lit_share);
#ifdef BUILDING_SHEET
		ALBEDO = source_light(glass_color);
		METALLIC = glass_finish.x;
		ROUGHNESS = glass_finish.y;
#else
		ALBEDO = mix(COLOR.rgb * 0.4, vec3(0.05, 0.06, 0.08), 0.5);
		ROUGHNESS = 0.08;
#endif
		emit += source_light(warm_color) * lit * window_glow * window_on;
	} else if (style > 20.5) {
		float px = max(max(wall_px.x, wall_px.y), 0.0001);
		float hands = max(clock_hand(UV2, fract(clock_hour), 0.82, 0.045, px), clock_hand(UV2, fract(clock_hour / 12.0), 0.55, 0.045, px));
		ALBEDO *= 1.0 - 0.95 * hands;
		emit *= 1.0 - hands;
	} else if (wall) {
		vec2 w = UV2;
		float storey_h = 3.5;
		float column_w = 3.0;
		// Where the glass is inside each window cell (x across, y up), 0 to 1.
		vec2 lo = vec2(0.2, 0.3);
		vec2 hi = vec2(0.85, 0.78);
		float ground_floor = 0.0;
		if (style > 1.5 && style < 2.5) {
			// Towers: a glass curtain wall with thin mullions.
			storey_h = 4.0;
			column_w = 1.8;
			lo = vec2(0.07, 0.1);
			hi = vec2(0.93, 0.93);
		} else if (style > 2.5 && style < 3.5) {
			// Gothic: tall narrow windows with pointed heads.
			storey_h = 4.2;
			column_w = 3.2;
			lo = vec2(0.34, 0.18);
			hi = vec2(0.66, 0.86);
		} else if (style > 3.5 && style < 4.5) {
			// Shops: a big shop window on the ground floor, flats above.
			ground_floor = 3.6;
			column_w = 3.0;
		} else if (style > 4.5 && style < 5.5) {
			// Warehouses: one strip of small high windows.
			storey_h = 7.0;
			column_w = 4.0;
			lo = vec2(0.2, 0.72);
			hi = vec2(0.8, 0.86);
		} else if (style > 8.5 && style < 9.5) {
			// Orc: long low slots under heavy brows, with much blind concrete.
			storey_h = 4.0;
			column_w = 4.5;
			lo = vec2(0.08, 0.34);
			hi = vec2(0.92, 0.62);
		} else if (style > 9.5 && style < 10.5) {
			// Dwarf: tall strips that run up the building, three storeys to a strip.
			storey_h = 3.6;
			column_w = 2.4;
			lo = vec2(0.24, 0.2);
			hi = vec2(0.76, 1.0);
			if (mod(floor(w.y / storey_h), 3.0) > 1.5) {
				hi.y = 0.7;
			}
		} else if (style > 11.5 && style < 12.5) {
			// Elf: tall windows with round heads.
			storey_h = 4.2;
			column_w = 2.8;
			lo = vec2(0.2, 0.14);
			hi = vec2(0.8, 0.88);
		} else if (style > 12.5 && style < 13.5) {
			// High elf: one long ribbon of glass a storey, cut only by thin bars.
			storey_h = 3.5;
			column_w = 1.5;
			lo = vec2(0.06, 0.34);
			hi = vec2(0.94, 0.84);
		} else if (style > 13.5 && style < 14.5) {
			// Dark elf: lancets two storeys tall.
			storey_h = 7.0;
			column_w = 2.6;
			lo = vec2(0.32, 0.1);
			hi = vec2(0.68, 0.94);
		} else if (style > 15.5 && style < 16.5) {
			// Troll: small square lights under the eaves.
			storey_h = 3.6;
			column_w = 2.6;
			lo = vec2(0.3, 0.42);
			hi = vec2(0.7, 0.72);
		} else if (style > 16.5 && style < 17.5) {
			// Gnome: tall narrow sashes.
			storey_h = 3.9;
			column_w = 2.2;
			lo = vec2(0.25, 0.2);
			hi = vec2(0.75, 0.84);
		} else if (style > 17.5 && style < 18.5) {
			// Mindflayer: soft pods, no two the same size.
			storey_h = 4.0;
			column_w = 3.2;
			lo = vec2(0.14, 0.16);
			hi = vec2(0.86, 0.84);
		} else if (style > 18.5 && style < 19.5) {
			// Dark order: slits three storeys tall, narrower at the top.
			storey_h = 11.0;
			column_w = 2.0;
			lo = vec2(0.28, 0.08);
			hi = vec2(0.72, 0.9);
		} else if (style > 19.5) {
			// Another dimension: slashes, each at its own slant.
			storey_h = 5.0;
			column_w = 4.0;
			lo = vec2(0.02, 0.06);
			hi = vec2(0.98, 0.94);
		} else if (style > 14.5) {
			// Undead: gothic windows, many of them holes.
			storey_h = 4.4;
			column_w = 3.0;
			lo = vec2(0.26, 0.16);
			hi = vec2(0.74, 0.88);
		} else if (style > 10.5) {
			// Goblin: big works windows of many small panes.
			storey_h = 4.6;
			column_w = 3.4;
			lo = vec2(0.12, 0.26);
			hi = vec2(0.88, 0.8);
		}
		float column = floor(w.x / column_w);
		float storey = floor(w.y / storey_h);
		vec2 f = vec2(fract(w.x / column_w), fract(w.y / storey_h));
		float in_glass = step(lo.x, f.x) * step(f.x, hi.x) * step(lo.y, f.y) * step(f.y, hi.y);
		if (style > 2.5 && style < 3.5) {
			// The pointed arch: the top fifth narrows to a point.
			float top = (f.y - (hi.y - 0.2)) / 0.2;
			float half_w = (hi.x - lo.x) * 0.5;
			in_glass *= step(abs(f.x - 0.5), half_w * (1.0 - clamp(top, 0.0, 1.0)));
		}
		// How far across the glass (-1 to 1) and up it (0 to 1).
		vec2 g = (f - lo) / (hi - lo) * vec2(2.0, 1.0) - vec2(1.0, 0.0);
		vec2 g_px = wall_px / vec2(column_w, storey_h) / (hi - lo) * vec2(2.0, 1.0);
		if (style > 11.5 && style < 12.5) {
			// A round head, and two bars that part like stems near the top.
			float head = max(g.y - 0.72, 0.0) / 0.28;
			in_glass *= step(g.x * g.x + head * head, 1.0);
			float stem = abs(abs(g.x) - 0.75 * smoothstep(0.35, 1.0, g.y));
			in_glass *= mix(1.0, smoothstep(0.05, 0.07, stem), clamp(1.5 - g_px.x * 8.0, 0.0, 1.0));
		} else if (style > 12.5 && style < 13.5) {
			// A row of small squares along the top of the glass.
			in_glass *= step(0.03, abs(g.y - 0.74));
		} else if (style > 15.5) {
			float odd = hash12(vec2(column * 1.3, storey * 2.1) + seed * 61.0);
			if (style < 16.5) {
				// A cross of bars, and the planks of the wall.
				in_glass *= step(0.09, abs(g.x)) * step(0.05, abs(g.y - 0.5));
				float plank = line(w.x, 0.325, 0.035, wall_px.x);
				ALBEDO *= 1.0 - 0.45 * plank;
			} else if (style < 17.5) {
				// A low arch at the head, the rail across the middle.
				in_glass *= step(g.y, 1.0 - 0.12 * g.x * g.x) * step(0.025, abs(g.y - 0.55)) * max(step(0.06, abs(g.x)), step(g.y, 0.55));
			} else if (style < 18.5) {
				vec2 pod = vec2(g.x + 0.18 * sin(g.y * 4.0 + odd * 6.28), g.y * 2.0 - 1.0);
				in_glass *= step(dot(pod, pod), mix(0.4, 0.85, odd));
			} else if (style < 19.5) {
				in_glass *= step(abs(g.x), 1.0 - 0.45 * g.y) * step(0.012, abs(fract(g.y * 3.0) - 0.5));
			} else {
				float slash = g.x - (odd - 0.5) * 2.4 * (g.y - 0.5);
				in_glass *= step(abs(slash - (odd - 0.5) * 0.6), 0.16 + 0.3 * fract(odd * 7.0)) * step(0.25, fract(odd * 13.0));
			}
		} else if (style > 13.5) {
			// Pointed heads; the lancets have a bar at each floor, the ruin's are half broken.
			bool ruin = style > 14.5;
			float point = max(g.y - (ruin ? 0.62 : 0.8), 0.0) / (ruin ? 0.38 : 0.2);
			in_glass *= step(abs(g.x), 1.0 - point * point);
			if (ruin) {
				in_glass *= step(0.05, abs(g.x)) * step(0.02, abs(g.y - 0.5));
			} else {
				in_glass *= step(0.025, abs(g.y - 0.47)) * step(0.07, abs(g.x));
			}
		}
		if (style > 8.5 && style < 9.5) {
			// One bay in three has no window at all.
			in_glass *= step(0.33, hash12(vec2(column, floor(storey / 2.0)) + seed * 19.0));
		} else if (style > 9.5 && style < 10.5) {
			// A slim mullion up the middle of each strip.
			in_glass *= step(0.03, abs(f.x - 0.5));
		} else if (style > 10.5 && style < 11.5) {
			// The panes' bars, and here and there a pane boarded over.
			vec2 pane = (f - lo) / (hi - lo) * vec2(5.0, 4.0);
			float px = max(wall_px.x * 2.0, wall_px.y * 1.6);
			vec2 bar = step(vec2(0.1), fract(pane)) * step(fract(pane), vec2(0.9));
			in_glass *= mix(bar.x * bar.y, 0.64, clamp(px * 1.5, 0.0, 1.0));
			in_glass *= step(0.12, hash12(floor(pane) + vec2(column, storey) * 7.0 + seed * 23.0));
		}
		float h = hash12(vec2(column, storey) + seed * 113.0);
		// Offices light up in runs of a few columns, homes window by window.
		float h_run = hash12(vec2(floor(column / 4.0), storey) + seed * 71.0);
		float lit = step(style > 1.5 && style < 2.5 ? h_run : h, lit_share);
		if (style > 14.5 && style < 15.5) {
			// Whole panes only here and there: the rest are dark holes.
			lit *= step(0.45, hash12(floor(g * vec2(1.0, 2.0)) + vec2(column, storey) * 5.0 + seed * 17.0));
		}
		vec3 lamp = light_color(hash12(vec2(column * 0.37, storey * 1.3) + seed * 29.0), style);
		if (ground_floor > 0.0 && w.y < ground_floor) {
			// The shop window: a wide band of glass, nearly always lit, often neon tinted.
			float shop_glass = step(0.25, w.y) * step(w.y, ground_floor - 0.5) * step(0.06, f.x) * step(f.x, 0.94);
			in_glass = shop_glass;
			lit = step(0.15, hash12(vec2(column, 7.0) + seed * 13.0));
			lamp = hash12(vec2(column, 3.0) + seed * 5.0) > 0.6 ? source_light(neon_a) * 0.6 + source_light(warm_color) * 0.4 : source_light(warm_color);
		}
		if (peoples) {
			// Their colour in most of the lit windows, the usual mix in the rest.
			float window_id = hash12(vec2(column * 1.7, storey * 0.9) + seed * 41.0);
			lamp = mix(lamp, their_light.rgb, step(window_id, their_light.a));
			lit *= waver(window_id, their_finish.z);
			// The trim: a band over the ground floor and every few storeys, and uprights.
			bool checks = their_trim.z > 0.5;
			float band_w = checks ? 1.0 : 0.4;
			float over_door = 3.95;
			float trim = line(w.y - over_door, 100000.0, band_w, wall_px.y);
			float glow_line = line(w.y - over_door, 100000.0, 0.14, wall_px.y);
			if (their_trim.x > 0.5) {
				float every = their_trim.x * storey_h;
				float above = step(over_door + 1.0, w.y);
				trim = max(trim, line(w.y, every, band_w, wall_px.y) * above);
				// Towers carry the lit line up with them, so they show whose they are from afar.
				glow_line = max(glow_line, line(w.y, every, 0.14, wall_px.y) * above * (style > 1.5 && style < 2.5 ? 0.7 : 0.0));
			}
			if (their_trim.y > 0.5) {
				trim = max(trim, line(w.x, their_trim.y * column_w, 0.3, wall_px.x));
			}
			trim *= 1.0 - in_glass;
			float grime = 0.0;
			if (their_finish.y > 0.0) {
				// Rust runs down the wall in streaks.
				grime = their_finish.y * smoothstep(0.35, 0.8, soft_noise(vec2(w.x * 1.3, w.y * 0.22) + seed * 57.0));
			}
			vec3 metal = their_metal.rgb;
			if (checks) {
				// Dark and pale squares, half a metre a side.
				vec2 square = floor(w / 0.5);
				metal = mix(metal * 0.5, metal * mod(square.x + square.y, 2.0), clamp(1.5 - max(wall_px.x, wall_px.y) * 2.0, 0.0, 1.0));
			}
			own_left *= 1.0 - trim;
			ALBEDO = mix(mix(ALBEDO, source_light(rust_color) * 0.5, grime * 0.55), mix(metal, source_light(rust_color), grime * 0.8), trim);
			METALLIC = their_finish.x * trim * (1.0 - grime);
			ROUGHNESS = mix(ROUGHNESS, mix(their_metal.a, 0.9, grime), trim);
			// The lit line, and what it throws on the wall and metal round it: at night the walls
			// are nearly black, so this is what shows their colours from the street.
			float here = their_finish.w * window_on * neon * waver(seed, their_finish.z);
			float wash = exp(-abs(w.y - over_door) * 0.4) * wall_wash * (1.0 - in_glass);
			emit += their_light.rgb * glow_line * here + ALBEDO * (their_light.rgb + 0.35) * wash * here;
			emit += metal * trim * (1.0 - grime) * metal_sheen * window_on;
		}
		own_left *= 1.0 - in_glass;
#ifdef BUILDING_SHEET
		ALBEDO = mix(ALBEDO, source_light(glass_color), in_glass);
		METALLIC = mix(METALLIC, glass_finish.x, in_glass);
		ROUGHNESS = mix(ROUGHNESS, glass_finish.y, in_glass);
		// No two windows equally bright, as up and down a column of the glow map.
		lamp *= mix(0.45, 1.0, hash12(vec2(column * 2.3, storey * 1.9) + seed * 83.0));
#else
		ALBEDO = mix(ALBEDO, ALBEDO * 0.35 + vec3(0.02, 0.03, 0.05), in_glass);
		ROUGHNESS = mix(ROUGHNESS, 0.12, in_glass);
#endif
		emit += lamp * in_glass * lit * window_glow * window_on;
	}
	bool blind = peoples && style < 0.5 && COLOR.a < 0.5;
#ifdef BUILDING_WEB
	blind = blind && made_of == 0;
#endif
	if (blind) {
		// Blind walls, lit from the line over the ground floor like the walls with windows, and
		// stone trim, a little of the same light all over.
		float here = their_finish.w * window_on * neon * waver(seed, their_finish.z);
		float wash = 0.0;
		if (part > 0.5 && part < 1.5) {
			wash = exp(-abs(UV2.y - 3.95) * 0.4) * wall_wash;
		} else if (part > 2.5 && part < 3.5) {
			wash = trim_wash;
		}
		emit += ALBEDO * (their_light.rgb + 0.35) * wash * here;
	}
#endif
#ifdef BUILDING_SHEET
	if (own_left > 0.0 && own) {
		float tint = style > 7.5 && style < 8.5 ? 1.0 : (peoples ? their_struts.a : tint_amount);
		ALBEDO = mix(ALBEDO, mix(own_color, ALBEDO * own_detail, tint), own_left);
		emit *= mix(vec3(1.0), own_detail, own_left);
		vec4 finish = textureGrad(area_finish, vec3(own_uv, float(area)), own_dx, own_dy);
		METALLIC = mix(METALLIC, finish.a, own_left);
		ROUGHNESS = mix(ROUGHNESS, max(finish.b, 0.04), own_left);
		NORMAL_MAP = vec3(finish.rg, 1.0);
		NORMAL_MAP_DEPTH = normal_strength * own_left;
	}
#else
	if (own_left > 0.0 && texture_on.x > 0.5) {
		// Painted checks keep their paint, over the texture's light and dark.
		float tint = style > 7.5 && style < 8.5 ? 1.0 : (peoples ? their_struts.a : tint_amount);
		ALBEDO = mix(ALBEDO, mix(own_color, ALBEDO * own_detail, tint), own_left);
		// What lights the wall from close by shows the texture too.
		emit *= mix(vec3(1.0), own_detail, own_left);
	}
	if (own_left > 0.0 && texture_on.z > 0.5) {
		vec3 rough_mask = vec3(roughness_channel == 0, roughness_channel == 1, roughness_channel == 2);
		float rough = dot(textureGrad(roughness_texture, own_uv, own_dx, own_dy).rgb, rough_mask);
		ROUGHNESS = mix(ROUGHNESS, clamp(rough * roughness_strength, 0.04, 1.0), own_left);
	}
	if (own_left > 0.0 && texture_on.y > 0.5) {
		NORMAL_MAP = textureGrad(normal_texture, own_uv, own_dx, own_dy).rgb;
		NORMAL_MAP_DEPTH = normal_strength * own_left;
	}
	if (own_left > 0.0 && texture_on.w > 0.5) {
#if defined(BUILDING_WEB)
		float amount = made_of == 0 ? their_glow.x : (made_of == 1 ? their_glow.y : their_glow.z);
#elif defined(BUILDING_STONE)
		float amount = their_glow.x;
#elif defined(BUILDING_METAL)
		float amount = their_glow.y;
#else
		float amount = their_glow.z;
#endif
		vec3 light = peoples ? their_light.rgb * waver(seed, their_finish.z) : source_light(warm_color);
		emit += source_light(textureGrad(glow_texture, own_uv, own_dx, own_dy).rgb) * light * (peoples ? amount : 1.0) * glow_strength * window_on * neon * own_left;
	}
#endif
#ifdef BUILDING_SHEET
	emit *= power;
	if (is_model > 0.5) {
		ALBEDO = painted(source_light(textureGrad(sheet_colour, UV, model_dx, model_dy).rgb), UV);
		vec4 finish = textureGrad(sheet_finish, UV, model_dx, model_dy);
		METALLIC = finish.a;
		ROUGHNESS = finish.b;
		NORMAL_MAP = vec3(finish.rg, 1.0);
		NORMAL_MAP_DEPTH = normal_strength;
		emit = source_light(textureGrad(sheet_glow, UV, model_dx, model_dy).rgb) * model_glow;
	}
	ALBEDO = scene_colour(ALBEDO);
	EMISSION = scene_colour(emit);
#else
	ALBEDO = scene_colour(ALBEDO);
	EMISSION = scene_colour(emit * power);
#endif
}
