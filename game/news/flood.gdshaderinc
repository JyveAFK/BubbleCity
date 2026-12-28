// How flood water moves and looks (NewsFlood), for flood.gdshader and the web's surface_web.gdshader. Needs
// colour.gdshaderinc before it.

uniform vec3 water_color : source_color = vec3(0.16, 0.25, 0.3);
// A little of its own light, or at night it is as black as the wet road; and the pale streaks of scum that drift on it.
uniform float sheen = 0.35;
uniform vec3 streak_color : source_color = vec3(0.45, 0.55, 0.58);
// How deep it is now, metres, and how far under the ground the sheet is where it is dry.
uniform float depth = 0.0;
uniform float hidden = 0.3;

// How far the sheet is over the ground; deep: how much of the full depth there is here.
float flood_rise(float deep) {
	return mix(-hidden, depth, deep) - hidden * (1.0 - smoothstep(0.0, 0.05, depth));
}

// The slope of one train of waves: how many fit in 400 m each way, how fast, how steep.
vec2 waves(vec2 p, vec2 count, float pace, float steep, float clock) {
	vec2 k = count * TAU / 400.0;
	return normalize(k) * cos(dot(p, k) + clock * pace) * steep;
}

vec3 flood_normal(vec2 p, float away, float clock) {
	vec2 slope = waves(p, vec2(61.0, 27.0), 1.7, 0.012, clock) + waves(p, vec2(-38.0, 83.0), 2.1, 0.012, clock)
		+ waves(p, vec2(171.0, -96.0), 3.3, 0.014, clock) + waves(p, vec2(140.0, 233.0), 3.9, 0.014, clock);
	// Far off the waves are smaller than a pixel.
	slope *= 1.0 - smoothstep(30.0, 160.0, away);
	return vec3(-slope.x, 1.0, -slope.y);
}

// How much scum there is, 0 to 1.
float flood_streak(vec2 p, float away, float clock) {
	vec2 k = p * TAU / 400.0;
	float drift = sin(dot(k, vec2(23.0, 9.0)) + 2.2 * sin(dot(k, vec2(-14.0, 31.0)) + clock * 0.35) + clock * 0.5)
		+ sin(dot(k, vec2(57.0, -41.0)) + 1.7 * sin(dot(k, vec2(38.0, 26.0)) - clock * 0.3) - clock * 0.4);
	return (1.0 - smoothstep(0.0, 0.16, abs(drift))) * (1.0 - smoothstep(60.0, 220.0, away));
}

vec3 flood_light(float streak) {
	return mix(source_light(water_color), source_light(streak_color), streak * 0.35);
}

float flood_roughness(float streak) {
	return mix(0.06, 0.3, streak);
}
