shader_type spatial;
// The vehicle test scene's ground: a line every 5 metres and a thicker one every 25, to judge speed
// and distance by. In world metres, so every box carries on the same grid.

uniform vec3 base_colour : source_color = vec3(0.42, 0.44, 0.46);
uniform vec3 line_colour : source_color = vec3(0.62, 0.64, 0.66);

varying vec3 vary_place;
varying vec3 vary_normal;

void vertex() {
	vary_place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vary_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

// How much of a pixel a line covers, fading out evenly far away.
float grid(vec2 place, float every, float width) {
	vec2 pixel = fwidth(place) + 0.0001;
	vec2 away = abs(fract(place / every + 0.5) - 0.5) * every;
	vec2 cover = clamp((width * 0.5 + pixel * 0.5 - away) / pixel, 0.0, 1.0) * min(vec2(1.0), width / pixel);
	return max(cover.x, cover.y);
}

void fragment() {
	vec3 side = abs(vary_normal);
	vec2 place = vary_place.xz;
	if (side.y < 0.6) {
		place = side.x > side.z ? vary_place.zy : vary_place.xy;
	}
	ALBEDO = mix(base_colour, line_colour, max(grid(place, 5.0, 0.08), grid(place, 25.0, 0.3)));
	ROUGHNESS = 0.9;
}
