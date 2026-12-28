// The jetski's foam, for wake.gdshader and the web's effects_web.gdshader.

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(cell), hash12(cell + vec2(1.0, 0.0)), f.x),
		mix(hash12(cell + vec2(0.0, 1.0)), hash12(cell + vec2(1.0, 1.0)), f.x), f.y);
}

// How much foam there is at a place on the strip: across it (-1 to 1) and metres along it; strength: 0 to 1, fading.
float foam_alpha(vec2 at, float strength) {
	float edge = 1.0 - smoothstep(0.45, 1.0, abs(at.x));
	float flecks = value_noise(vec2(at.x * 3.0, at.y * 2.2)) * 0.6 + value_noise(vec2(at.x * 7.0, at.y * 6.0)) * 0.4;
	return clamp(edge * smoothstep(0.75 - strength * 0.75, 1.0 - strength * 0.5, flecks) * min(strength * 2.0, 1.0), 0.0, 1.0);
}
