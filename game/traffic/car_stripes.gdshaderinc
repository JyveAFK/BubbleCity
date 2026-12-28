// The stripes on the striped cars and vans (CarStripes, StripedModels): which of a faction's three colours is
// at a spot, 1 to 3, or 0 for the car's own paint. Every faction has its own shape.
// kind: CarStripes.Kind. region: 1 the sides, 2 the bonnet and roof.
// at, on the sides: how far back (0 the nose, 1 the tail) and how far up (0 the sill, 1 the bottom of the
// windows, more above them). On top: how far back, and across (-1 to 1).

// Three stripes side by side, each one wide, with the paint showing between them.
int stripe_band(float d) {
	if (d < 0.0 || d >= 3.0 || fract(d) > 0.86) {
		return 0;
	}
	return int(d) + 1;
}

int stripe_rings(vec2 p, vec2 middle) {
	return stripe_band((length(p - middle) - 0.1) / 0.11);
}

int car_stripe(int kind, int region, vec2 at) {
	if (kind <= 0 || region <= 0) {
		return 0;
	}
	vec2 p = vec2(at.x * 6.0, at.y);
	if (region == 2) {
		float across = abs(p.y);
		if (kind == 3) { // Blocks across the bonnet.
			return across < 0.45 ? stripe_band((p.x - 0.75) / 0.25) : 0;
		} else if (kind == 5) { // An arrowhead on it.
			return across < 0.75 ? stripe_band((p.x - 0.4 - across * 0.9) / 0.15) : 0;
		} else if (kind == 6) {
			vec2 square = floor(vec2(p.x / 0.22, (p.y + 0.36) / 0.24));
			return across < 0.36 && mod(square.x + square.y, 2.0) < 0.5 ? int(square.y) + 1 : 0;
		} else if (kind == 7) {
			return stripe_rings(vec2(p.x, p.y * 0.7), vec2(1.0, 0.0));
		}
		return stripe_band((p.y + 0.3) / 0.2);
	}
	if (kind == 1) { // Three thin level lines.
		return stripe_band((0.86 - p.y) / 0.12);
	} else if (kind == 2) { // Level lines that kick up at the back.
		float rise = (p.y - 0.16 - 1.5 * (p.x - 3.75)) / 1.803;
		return p.x > 0.5 ? stripe_band(3.0 - min(p.y - 0.16, rise) / 0.13) : 0;
	} else if (kind == 3) { // Three slanted blocks.
		return stripe_band((p.x - 0.45 * p.y - 2.75) / 0.42);
	} else if (kind == 4) { // A curve that sweeps up and widens.
		float swept = max(at.x - 0.08, 0.0);
		return at.x > 0.08 ? stripe_band((0.32 + 1.1 * swept * swept + 0.16 * swept - p.y) / (0.05 + 0.13 * swept) + 1.5) : 0;
	} else if (kind == 5) { // A jagged zigzag.
		float tooth = abs(fract(p.x * 1.15) * 2.0 - 1.0);
		return stripe_band((0.98 - 0.42 * tooth - p.y) / 0.15);
	} else if (kind == 6) { // Chequers.
		vec2 square = floor(vec2(p.x / 0.2, (0.92 - p.y) / 0.2));
		return square.y >= 0.0 && square.y < 3.0 && mod(square.x + square.y, 2.0) < 0.5 ? int(square.y) + 1 : 0;
	}
	// Rings all along it.
	return stripe_rings(vec2(fract(p.x / 1.0) * 1.0, p.y), vec2(0.5, 0.52));
}
