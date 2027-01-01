shader_type sky;
// The sky by time of night: Godot's own ProceduralSkyMaterial (top and horizon colours, the sun's small
// disc, a cover for the light in the east), with a moon of any size.
//
// The moon is the scene's one DirectionalLight3D: it stands where the light comes from, in the light's
// colour, so shadows always point away from it. CityNight.apply_time sets the sky's colours, the cover
// and moon_show. Moon size, brightness, glow and picture are edited in night_environment.tres
// (Sky, Sky Material, Shader Parameters).
render_mode use_debanding;

#include "res://neon_shared/colour.gdshaderinc"

group_uniforms moon;
/** How wide the moon is, in degrees across the sky. The real one is half a degree. */
uniform float moon_size : hint_range(0.5, 60.0, 0.5) = 26.0;
uniform float moon_brightness : hint_range(0.0, 3.0, 0.01) = 0.8;
/** How bright the haze round the moon is. */
uniform float moon_glow : hint_range(0.0, 1.0, 0.01) = 0.12;
/** The moon's face, filling the picture from edge to edge. */
uniform sampler2D moon_texture : source_color, filter_linear_mipmap, repeat_disable, hint_default_white;

group_uniforms set_by_the_time_of_night;
/** 1: the light is the moon. 0: it is the sun. */
uniform float moon_show : hint_range(0.0, 1.0) = 1.0;
uniform vec4 sky_top_color : source_color = vec4(0.01, 0.008, 0.03, 1.0);
uniform vec4 sky_horizon_color : source_color = vec4(0.22, 0.07, 0.2, 1.0);
uniform vec4 ground_color : source_color = vec4(0.22, 0.07, 0.2, 1.0);
uniform sampler2D sky_cover : filter_linear, source_color, hint_default_black;
uniform vec4 sky_cover_modulate : source_color = vec4(0.0, 0.0, 0.0, 1.0);

group_uniforms;
uniform float inv_sky_curve : hint_range(1.0, 100.0) = 4.0;
/** How far the sun's glow reaches, in degrees. */
uniform float sun_angle_max : hint_range(0.0, 90.0) = 1.0;
uniform float inv_sun_curve : hint_range(1.0, 100.0) = 22.78;

// How far up the horizon's haze reaches over a low moon (as EYEDIR.y).
const float HAZE_TOP = 0.16;

vec3 with_moon(vec3 sky, vec3 eye, vec3 to_moon, vec3 light) {
	float radius = radians(moon_size) * 0.5;
	vec3 right = normalize(cross(to_moon, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(right, to_moon);
	// Across the moon's face: 1 at its edge.
	vec2 face = vec2(dot(eye, right), dot(eye, up)) / sin(radius);
	float out_from = length(face);
	float edge = fwidth(out_from);
	vec3 picture = source_light(textureLod(moon_texture, vec2(0.5, -0.5) * face + 0.5,
			max(log2(edge * float(textureSize(moon_texture, 0).x) * 0.5), 0.0)).rgb);
	float ahead = step(0.0, dot(eye, to_moon));
	float disc = (1.0 - smoothstep(1.0 - 1.5 * edge, 1.0, out_from)) * ahead;
	// The haze thins with the angle from the edge, so it grows with the moon.
	float beyond = max(acos(clamp(dot(eye, to_moon), -1.0, 1.0)) / radius - 1.0, 0.0);
	float haze = moon_glow * exp(-beyond * 2.5);
	float clear_air = smoothstep(0.0, HAZE_TOP, eye.y) * moon_show;
	vec3 out_light = source_light(sky);
	out_light += light * haze * clear_air;
	out_light = mix(out_light, light * picture * moon_brightness + out_light * 0.25, disc * clear_air);
	return scene_colour(out_light);
}

void sky() {
	float height = clamp(EYEDIR.y, -1.0, 1.0);
	vec3 sky = mix(sky_top_color.rgb, sky_horizon_color.rgb, clamp(pow(1.0 - height, inv_sky_curve), 0.0, 1.0));
	if (LIGHT0_ENABLED) {
		if (moon_show < 1.0) {
			float sun_angle = dot(LIGHT0_DIRECTION, EYEDIR);
			float sun_size = cos(LIGHT0_SIZE);
			float sun_reach = cos(radians(sun_angle_max));
			float sun = step(sun_size, sun_angle);
			if (sun_angle <= sun_size && sun_angle > sun_reach) {
				sun = pow(1.0 - (sun_size - sun_angle) / (sun_size - sun_reach), inv_sun_curve);
			}
			sky = mix(sky, LIGHT0_COLOR * LIGHT0_ENERGY, clamp(sun, 0.0, 1.0) * (1.0 - moon_show));
		}
		if (moon_show > 0.0) {
			sky = with_moon(sky, EYEDIR, LIGHT0_DIRECTION, source_light(LIGHT0_COLOR));
		}
	}
	sky += texture(sky_cover, SKY_COORDS).rgb * sky_cover_modulate.rgb;
	COLOR = mix(ground_color.rgb, sky, step(0.0, EYEDIR.y));
}
