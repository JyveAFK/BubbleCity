// Whether the power is out where a vertex is (a blackout in the news, NewsBlackout), for the shaders whose
// lights go out with it. The district is given by its edges: x and y point out of it, z is how far
// along that way the edge is, in the scene's metres.

const int DARK_EDGES = 16;
// How much of the power is gone, 0 to 1 (CityChunk.set_dark).
uniform float dark_amount = 0.0;
uniform vec3 dark_edges[DARK_EDGES];
uniform int dark_count = 0;
// What is lower than this stays lit (the subway, the drains).
uniform float dark_floor = 0.0;

// How much light is left at a place in the scene, 0 to 1. grow: this far outside the district counts too, metres.
float power_at(vec3 at, float grow) {
	if (dark_amount <= 0.0 || at.y < dark_floor) {
		return 1.0;
	}
	for (int i = 0; i < min(dark_count, DARK_EDGES); i++) {
		if (dot(at.xz, dark_edges[i].xy) > dark_edges[i].z + grow) {
			return 1.0;
		}
	}
	return 1.0 - dark_amount;
}
