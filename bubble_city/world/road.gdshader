shader_type spatial;
// Roads, markings and pavements (M2): vertex colours, always wet. The flat parts get puddles
// that are nearly mirror-smooth and a little darker, from a noise worked out from world
// position. Both noise layers repeat every 400 m (the floating origin always moves by whole multiples
// of 400 m), so puddles never jump when the world shifts. The vertex colour's alpha is how
// much the colour glows (not transparency), as in the blockout shader, so markings and signal
// lamps read at night. Green surfaces (grass verges, parks, roundabout islands) never get
// puddles, and slopes hold fewer: the water runs off. In the rain, rings spread on the wet near the
// camera, but not under cover (rain_cover, from CityRain). How wet it is comes from CityWeather.
// Grass is any vertex colour whose green clearly beats its red and blue.

#include "res://neon_shared/colour.gdshaderinc"

uniform float glow = 1.0;
// How much of the road is under puddles (0 to 1).
uniform float puddle_amount = 0.35;
// Puddle size, metres (400 must be a whole multiple of it).
uniform float puddle_size = 4.0;
uniform float wet_roughness = 0.3;
uniform float puddle_roughness = 0.03;
// 1 shows puddles, 0 hides them (the "Puddles on the roads" option, CityChunk.set_puddles).
uniform float puddles_on = 1.0;

// How hard it rains (0 to 1), and the height of the highest thing over each square metre round the
// camera, wrapping every 40 m.
uniform float rain = 0.0;
uniform sampler2D rain_cover : filter_nearest, repeat_enable;
// Rings are drawn this far from the camera, metres.
const float RING_RANGE = 18.0;

varying vec3 world_pos;
varying vec3 world_normal;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Value noise on a grid that wraps every 400 m.
float wrapped_noise(vec2 p) {
	float cells = 400.0 / puddle_size;
	vec2 g = p / puddle_size;
	vec2 i = floor(g);
	vec2 f = fract(g);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash12(mod(i, cells));
	float b = hash12(mod(i + vec2(1.0, 0.0), cells));
	float c = hash12(mod(i + vec2(0.0, 1.0), cells));
	float d = hash12(mod(i + vec2(1.0, 1.0), cells));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// The slope of the rings that raindrops make: one drop at a time in each square, size metres wide (400 must be
// a whole multiple of it), each in its own time and place.
vec2 rings(vec2 p, float size, float offset) {
	vec2 g = p / size;
	vec2 cell = floor(g);
	vec2 id = mod(cell, 400.0 / size) + offset;
	float clock = TIME * 1.4 + hash12(id) * 7.0;
	// A new spot each time round.
	float turn = mod(floor(clock), 61.0);
	float age = fract(clock);
	vec2 spot = vec2(hash12(id + turn * 3.7), hash12(id.yx + turn * 5.3 + 19.0)) * 0.4 + 0.3;
	vec2 from = (g - cell - spot) * size;
	float far = length(from);
	float reach = age * size * 0.3;
	// Two waves in a narrow band round the ring, dying away as it grows.
	float band = (far - reach) / (size * 0.07);
	float wave = sin(band * 3.0) * exp(-band * band) * (1.0 - age) * step(hash12(id.yx + turn + 41.0), rain * 1.2);
	return from / max(far, 0.001) * wave;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 albedo = COLOR.rgb;
	float rough = wet_roughness;
	bool grass = COLOR.g > COLOR.r * 1.4 && COLOR.g > COLOR.b * 1.4;
	float puddle = 0.0;
	if (puddles_on > 0.5 && !grass && world_normal.y > 0.9) {
		// Half as many puddles on an 8% road as on the level.
		float amount = puddle_amount * (1.0 - 0.5 * smoothstep(0.01, 0.08, length(world_normal.xz)));
		float n = wrapped_noise(world_pos.xz) * 0.65 + wrapped_noise(world_pos.xz * 2.0 + vec2(13.0, 7.0)) * 0.35;
		puddle = smoothstep(1.0 - amount, 1.0 - amount + 0.08, n);
		rough = mix(wet_roughness, puddle_roughness, puddle);
		albedo *= mix(1.0, 0.6, puddle);
	}
	float away = distance(world_pos, CAMERA_POSITION_WORLD);
	if (rain > 0.002 && away < RING_RANGE && !grass && world_normal.y > 0.9) {
		float cover = texelFetch(rain_cover, ivec2(mod(floor(world_pos.xz), 40.0)), 0).r;
		if (world_pos.y > cover - 0.5) {
			vec2 slope = rings(world_pos.xz, 0.5, 0.0) + rings(world_pos.xz + 0.23, 0.32, 211.0);
			slope *= mix(0.12, 0.4, puddle) * (1.0 - away / RING_RANGE);
			NORMAL = normalize((VIEW_MATRIX * vec4(normalize(world_normal + vec3(-slope.x, 0.0, -slope.y)), 0.0)).xyz);
		}
	}
	ALBEDO = scene_colour(albedo);
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	EMISSION = scene_colour(COLOR.rgb * COLOR.a * glow);
}
