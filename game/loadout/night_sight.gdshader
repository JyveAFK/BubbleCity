shader_type canvas_item;
// Night sight (GadgetKey): the picture of the city as if in ultraviolet. Dark things turn a deep violet, anything lit
// glows, and every outline shines.
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
// 0 off to 1 on.
uniform float amount = 0.0;

float light_at(vec2 uv) {
	return dot(texture(screen, uv).rgb, vec3(0.3, 0.55, 0.15));
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * 1.4;
	vec3 seen = texture(screen, SCREEN_UV).rgb;
	float mid = dot(seen, vec3(0.3, 0.55, 0.15));
	// How sharply it changes here, counting more in the dark.
	float left = light_at(SCREEN_UV - vec2(px.x, 0.0));
	float right = light_at(SCREEN_UV + vec2(px.x, 0.0));
	float up = light_at(SCREEN_UV - vec2(0.0, px.y));
	float down = light_at(SCREEN_UV + vec2(0.0, px.y));
	float edge = length(vec2(sqrt(right) - sqrt(left), sqrt(down) - sqrt(up)));
	float lifted = pow(clamp(mid, 0.0, 1.0), 0.45);
	vec3 glow = mix(vec3(0.05, 0.0, 0.13), vec3(0.42, 0.1, 0.95), smoothstep(0.0, 0.55, lifted));
	glow = mix(glow, vec3(0.8, 0.95, 1.0), smoothstep(0.55, 1.0, lifted));
	glow += vec3(0.35, 0.85, 1.0) * smoothstep(0.03, 0.22, edge) * 0.75;
	COLOR = vec4(mix(seen, glow, amount), 1.0);
}
