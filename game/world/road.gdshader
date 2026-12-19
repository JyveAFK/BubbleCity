shader_type spatial;
// Roads, markings and pavements (M2): vertex colours, always wet. The flat parts get puddles
// that are nearly mirror-smooth and a little darker, from a noise worked out from world
// position. Both noise layers repeat every 400 m (the floating origin always moves by whole multiples
// of 400 m), so puddles never jump when the world shifts. The vertex colour's alpha is how
// much the colour glows (not transparency), as in the blockout shader, so markings and signal
// lamps read at night. Green surfaces (grass verges, parks, roundabout islands) never get
// puddles: a vertex colour whose green clearly beats its red and blue counts as grass.

uniform float glow = 1.0;
// How much of the road is under puddles (0 to 1).
uniform float puddle_amount = 0.35;
// Puddle size, metres (400 must be a whole multiple of it).
uniform float puddle_size = 4.0;
uniform float wet_roughness = 0.3;
uniform float puddle_roughness = 0.03;
// 1 shows puddles, 0 hides them (the "Puddles on the roads" option, CityChunk.set_puddles).
uniform float puddles_on = 1.0;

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

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 albedo = COLOR.rgb;
	float rough = wet_roughness;
	bool grass = COLOR.g > COLOR.r * 1.4 && COLOR.g > COLOR.b * 1.4;
	if (puddles_on > 0.5 && !grass && world_normal.y > 0.9) {
		float n = wrapped_noise(world_pos.xz) * 0.65 + wrapped_noise(world_pos.xz * 2.0 + vec2(13.0, 7.0)) * 0.35;
		float puddle = smoothstep(1.0 - puddle_amount, 1.0 - puddle_amount + 0.08, n);
		rough = mix(wet_roughness, puddle_roughness, puddle);
		albedo *= mix(1.0, 0.6, puddle);
	}
	ALBEDO = albedo;
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	EMISSION = COLOR.rgb * COLOR.a * glow;
}
