shader_type spatial;
// The traffic's cars (TrafficModels, drawn by TrafficDraw). COLOR is a part's own colour, and UV.x says
// which part it is (TrafficModels.Part): painted parts take the car's paint instead, unless COLOR.a is 0: then
// the vehicle has a paint of its own, in COLOR (KitColours).
// The instance's custom data: which paint; the brake lights (1) plus the indicators (2 left, 4 right)
// plus the police lights (8), or a crushed car, black and with no lights (16); how much of the car is there (it fades in and out in dots); its stripes (CarStripes.Kind), or
// below 0 how far a flying craft's blades have turned, in whole turns (0 to -1). On blades UV.y and UV2 are how far a point is from its hub.
// What is over the whole number of the stripes is how far the wheels have turned, 0 to 1. On wheels UV.x is the part plus 20, or plus 40 for ones that
// turn twice in that time, and so on (VehicleKit.FLT_WHEEL), and UV.y and UV2 are as on blades.
// FarLook makes a second one of this for large craft seen from far off, with FAR_LOOK defined: it has a haze of its own instead of the
// city's fog, and lamps that never get smaller than a few pixels.

#include "res://game/world/colour.gdshaderinc"
#include "res://game/traffic/car_stripes.gdshaderinc"

uniform vec3 paints[16] : source_color;
// Three for each kind of stripes.
uniform vec3 stripes[24] : source_color;
uniform float headlight_glow = 5.0;
uniform float tail_glow = 1.3;
uniform float brake_glow = 6.0;
uniform float indicator_glow = 5.0;
uniform float police_glow = 14.0;
uniform float underglow = 2.2;
uniform float inside_glow = 1.6;
// Bodies shine a little by themselves, for the light of the city all round them.
uniform float city_shine = 0.22;

#ifdef FAR_LOOK
uniform vec3 far_colour; // As light, not as on a screen.
uniform float far_begin = 700.0;
uniform float far_scale = 4500.0; // This much further on, about two thirds is haze.
uniform float far_reach = 9000.0; // Nothing is drawn from here on.
uniform float far_lamp_glow = 7.0;
uniform float far_lamp_pixels = 1.3; // A lamp is never narrower than twice this.
varying float far_away;
#endif

varying flat vec3 paint;
varying flat int lamps;
varying flat float there;
varying flat int striped;

vec3 to_linear(vec3 c) {
	return mix(pow((c + vec3(0.055)) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	paint = paints[int(INSTANCE_CUSTOM.x + 0.5)];
	lamps = int(INSTANCE_CUSTOM.y + 0.5);
	there = INSTANCE_CUSTOM.z;
	striped = int(max(INSTANCE_CUSTOM.w, 0.0) + 0.001);
#ifdef FAR_LOOK
	if (UV.x > 16.5 && UV.x < 19.5) { // A lamp (FarLook.add_lamp): all its corners are at its middle, UV.y is its size and UV2 which corner.
		vec4 middle = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
		float pixel = 2.0 * -middle.z / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
		VERTEX += inverse(mat3(MODELVIEW_MATRIX)) * vec3(UV2 * max(UV.y, pixel * far_lamp_pixels), 0.0);
	}
	far_away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
#endif
	if (UV.x > 19.5) { // A wheel, rolling towards -Z.
		vec3 from_hub = vec3(UV.y, UV2);
		float turn = -fract(max(INSTANCE_CUSTOM.w, 0.0) + 0.001) * floor((UV.x + 0.5) / 20.0) * TAU;
		float c = cos(turn);
		float s = sin(turn);
		mat3 spin = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, s), vec3(0.0, -s, c));
		VERTEX += spin * from_hub - from_hub;
		NORMAL = spin * NORMAL;
	} else if (UV.x > 14.5 && UV.x < 16.5 && INSTANCE_CUSTOM.w < 0.0) {
		vec3 from_hub = vec3(UV.y, UV2);
		bool on_side = UV.x > 15.5; // A tail rotor, about the line from side to side, and faster.
		float turn = -INSTANCE_CUSTOM.w * TAU * (on_side ? 3.0 : 1.0);
		float c = cos(turn);
		float s = sin(turn);
		mat3 spin = on_side ? mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, s), vec3(0.0, -s, c)) : mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c));
		VERTEX += spin * from_hub - from_hub;
		NORMAL = spin * NORMAL;
	}
}

void fragment() {
	int part = int(UV.x + 0.5);
	float shown = there;
#ifdef FAR_LOOK
	shown *= 1.0 - smoothstep(far_reach * 0.85, far_reach, far_away);
	float haze = 1.0 - exp(-max(far_away - far_begin, 0.0) / far_scale);
	FOG = vec4(far_colour, haze);
	bool lamp = part == 17 || part == 18;
	float lamp_lit = part == 18 && (lamps & 1) == 0 ? 0.04 : 1.0;
	if (lamp && dot(UV2, UV2) > 1.0) {
		discard;
	}
#endif
	bool wheel = part >= 20;
	if (wheel) {
		part %= 20;
	}
	if (part >= 15) { // Blades: like any other fixed part, once turned.
		part = 0;
	}
	int stripe = part == 1 && !wheel ? car_stripe(striped, int(UV.y + 0.5), UV2) : 0;
	if (part >= 12) { // On a model of your own.
		stripe = striped > 0 ? part - 11 : 0;
		part = 1;
	}
	vec3 body = part == 1 || part == 8 ? source_light(stripe > 0 ? stripes[striped * 3 + stripe - 1] : paint) : to_linear(COLOR.rgb);
	if ((part == 1 || part == 8) && stripe == 0 && COLOR.a < 0.5) {
		body = to_linear(COLOR.rgb);
	}
	bool wrecked = (lamps & 16) != 0;
	if (wrecked) {
		body *= 0.3;
	}
	ALBEDO = scene_colour(body);
	ROUGHNESS = 0.35;
	METALLIC = part == 1 && stripe == 0 ? 0.3 : 0.0;
	bool blink = fract(TIME * 1.4) < 0.5;
	// Quick flashes on one side, then on the other.
	float beat = fract(TIME * 1.8);
	float quick = step(0.5, fract(beat * 6.0));
	float lit = part <= 1 ? city_shine : 0.0;
	if (part == 2) {
		lit = headlight_glow;
	} else if (part == 3) {
		lit = (lamps & 1) != 0 ? brake_glow : tail_glow;
	} else if (part == 4) {
		lit = blink && (lamps & 2) != 0 ? indicator_glow : 0.0;
	} else if (part == 5) {
		lit = blink && (lamps & 4) != 0 ? indicator_glow : 0.0;
	} else if (part == 6) {
		lit = (lamps & 8) != 0 && beat < 0.5 ? quick * police_glow : 0.0;
	} else if (part == 7) {
		lit = (lamps & 8) != 0 && beat >= 0.5 ? quick * police_glow : 0.0;
	} else if (part == 8) {
		lit = underglow;
	} else if (part >= 10) {
		lit = inside_glow;
	}
	EMISSION = wrecked ? vec3(0.0) : scene_colour(body * lit);
#ifdef FAR_LOOK
	if (lamp) {
		// A lamp shines through the haze better than what it is on.
		ALBEDO = vec3(0.0);
		EMISSION = scene_colour(to_linear(COLOR.rgb) * far_lamp_glow * lamp_lit);
		FOG.a = haze * (lamp_lit > 0.5 ? 0.55 : 1.0);
	}
#endif
	if (shown < 0.99) {
		vec2 at = floor(FRAGCOORD.xy);
		if (fract(52.9829189 * fract(dot(at, vec2(0.06711056, 0.00583715)))) > shown) {
			discard;
		}
	}
}
