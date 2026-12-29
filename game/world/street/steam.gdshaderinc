// Steam from a vent, for steam.gdshader and the web's effects_web.gdshader.

uniform vec3 steam_color : source_color = vec3(0.62, 0.65, 0.7);
uniform float thickness : hint_range(0.0, 1.0) = 0.9;
// How much it shows without any light on it.
uniform float glow : hint_range(0.0, 1.0) = 0.25;
uniform float rise = 3.2;
uniform float seconds = 4.5;
uniform vec2 wind = vec2(0.5, 0.25);
// For mist (StreetModels.DIC_MIST): how much wider each puff is, its height as a share of its width, and how high over
// the ground it has faded in, metres (0: it doesn't fade), so that the ground cuts no line across it.
uniform float spread = 1.0;
uniform float squash = 1.0;
uniform float foot = 0.0;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

// How far through its life a puff is, 0 to 1, and a number of its own; clock: TIME.
vec2 steam_age(float clock, float puff_offset, float start) {
	float turn = clock / seconds + puff_offset + start;
	return vec2(fract(turn), hash(vec2(floor(turn) * 0.37 + puff_offset * 7.0, start * 31.0)));
}

// Where a corner of a puff is in the scene. from: the vent; high: how high it goes; right and up: the camera's.
vec3 steam_corner(vec2 corner_in, vec2 life, vec3 from, float high, vec3 right, vec3 up) {
	float size = mix(0.45, 2.3, sqrt(life.x));
	vec3 at = from;
	at.y += rise * high * life.x;
	at.xz += wind * life.x * life.x * 2.0 + vec2(sin(life.y * 6.3 + life.x * 3.0), cos(life.y * 9.1 + life.x * 2.0)) * 0.25 * life.x;
	float a = (life.y - 0.5) * 3.0 + life.x * (life.y > 0.5 ? 0.6 : -0.6);
	vec2 corner = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * corner_in * size;
	return at + (right * corner.x + up * corner.y * squash) * spread;
}

// How much of it shows high metres over where it comes from.
float steam_foot(float high) {
	return foot > 0.0 ? smoothstep(0.0, foot, high) : 1.0;
}

float steam_alpha(vec2 uv, vec2 life) {
	float puff = smoothstep(1.0, 0.1, length(uv * 2.0 - 1.0) + (noise(uv * 3.5 + life.y * 40.0) - 0.5) * 0.7);
	puff *= 0.55 + 0.45 * noise(uv * 7.0 + life.y * 20.0 - vec2(0.0, life.x * 2.0));
	return puff * thickness * smoothstep(0.0, 0.12, life.x) * smoothstep(1.0, 0.35, life.x);
}
