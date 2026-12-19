shader_type spatial;
// The buildings' material (M3): vertex colours as in the blockout shader (the alpha is how
// much the colour glows, not transparency), plus windows drawn on the walls rather than
// built, so towers stay cheap.
//
// Walls made by CityMeshBuilder.building() carry:
//   UV.x  the window style (whole part, CityBuildings.WindowStyle) and the building's own seed
//         (fractional part), so each building gets its own lit windows;
//   UV.y  the share of its windows lit at night;
//   UV2   (metres along the wall, metres above the building's foot). The length along the
//         wall is stretched so a whole number of window columns fits, so windows line up
//         with the corners.
// These are the chunk's own coordinates, not world positions, so nothing moves when the
// floating origin shifts.
// Style 6 (WindowStyle.PANE) is a pane of glass on its own (the village houses' windows):
// the whole face is one window, lit or not.

uniform float glow = 1.0;
uniform float window_glow = 1.5;
// 1 at night, 0 in the day (CityChunk.set_windows): scales only the windows' glow.
uniform float window_on = 1.0;
uniform vec3 warm_color : source_color = vec3(1.0, 0.76, 0.46);
uniform vec3 cool_color : source_color = vec3(0.78, 0.88, 1.0);
uniform vec3 office_color : source_color = vec3(0.82, 1.0, 0.9);
uniform vec3 neon_a : source_color = vec3(1.0, 0.2, 0.75);
uniform vec3 neon_b : source_color = vec3(0.15, 0.9, 1.0);
uniform vec3 stained_color : source_color = vec3(0.65, 0.25, 1.0);

varying vec3 local_normal;
// The window style, the building's seed and its lit share, passed flat (not interpolated):
// interpolated, they wobble by a hair across each triangle, and the hash below turns that
// wobble into speckled windows wherever a window's hash sits close to the lit share.
varying flat vec3 building_info;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// A window's light colour, picked from its own hash: mostly warm homes and cool offices,
// now and then neon.
vec3 light_color(float h, float style) {
	if (style > 2.5 && style < 3.5 && h > 0.8) {
		return stained_color;
	}
	if (h > 0.96) {
		return neon_a;
	}
	if (h > 0.92) {
		return neon_b;
	}
	if (style > 1.5 && style < 2.5) {
		return h > 0.45 ? office_color : cool_color;
	}
	return h > 0.35 ? warm_color : cool_color;
}

void vertex() {
	// The chunk's own frame (chunks are never turned), unlike NORMAL in fragment(), which is
	// in view space.
	local_normal = NORMAL;
	float style_in = floor(UV.x + 0.001);
	// Quantised as well, so every vertex of a building gives exactly the same numbers.
	float seed_in = floor(fract(UV.x + 0.001) * 1000.0 + 0.5) / 1000.0;
	float lit_in = floor(UV.y * 1000.0 + 0.5) / 1000.0;
	building_info = vec3(style_in, seed_in, lit_in);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	// Wet, shiny roofs and flat parts; duller walls.
	ROUGHNESS = abs(local_normal.y) > 0.5 ? 0.22 : 0.6;
	SPECULAR = 0.5;
	vec3 emit = COLOR.rgb * COLOR.a * glow;
	float style = building_info.x;
	float seed = building_info.y;
	float lit_share = building_info.z;
	bool wall = style > 0.5 && abs(local_normal.y) < 0.5;
	if (style > 5.5 && style < 6.5) {
		// A pane of glass: lit or not as a whole.
		float lit = step(seed, lit_share);
		ALBEDO = mix(COLOR.rgb * 0.4, vec3(0.05, 0.06, 0.08), 0.5);
		ROUGHNESS = 0.08;
		emit += warm_color * lit * window_glow * window_on;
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
		float h = hash12(vec2(column, storey) + seed * 113.0);
		// Offices light up in runs of a few columns, homes window by window.
		float h_run = hash12(vec2(floor(column / 4.0), storey) + seed * 71.0);
		float lit = step(style > 1.5 && style < 2.5 ? h_run : h, lit_share);
		vec3 lamp = light_color(hash12(vec2(column * 0.37, storey * 1.3) + seed * 29.0), style);
		if (ground_floor > 0.0 && w.y < ground_floor) {
			// The shop window: a wide band of glass, nearly always lit, often neon tinted.
			float shop_glass = step(0.25, w.y) * step(w.y, ground_floor - 0.5) * step(0.06, f.x) * step(f.x, 0.94);
			in_glass = shop_glass;
			lit = step(0.15, hash12(vec2(column, 7.0) + seed * 13.0));
			lamp = hash12(vec2(column, 3.0) + seed * 5.0) > 0.6 ? neon_a * 0.6 + warm_color * 0.4 : warm_color;
		}
		ALBEDO = mix(ALBEDO, ALBEDO * 0.35 + vec3(0.02, 0.03, 0.05), in_glass);
		ROUGHNESS = mix(ROUGHNESS, 0.12, in_glass);
		emit += lamp * in_glass * lit * window_glow * window_on;
	}
	EMISSION = emit;
}
