shader_type canvas_item;
// StripesPreview: a striped car or van from the side, with the stripes the traffic's shader would draw.
// COLOR is a part's own colour; its alpha is 0.5 on painted parts. UV is the spot there for car_stripes.gdshaderinc.

#include "res://game/traffic/car_stripes.gdshaderinc"

uniform vec3 paint : source_color;
uniform vec3 stripes[24] : source_color;
uniform int kind = 0;

varying flat float painted;

void vertex() {
	painted = COLOR.a < 0.75 ? 1.0 : 0.0;
}

void fragment() {
	vec3 body = COLOR.rgb;
	if (painted > 0.5) {
		int stripe = car_stripe(kind, 1, UV);
		body = stripe > 0 ? stripes[kind * 3 + stripe - 1] : paint;
	}
	COLOR = vec4(body, 1.0);
}
