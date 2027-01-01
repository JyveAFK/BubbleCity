// How the ground past the built ring lies (CityFarGround), for far_ground.gdshader and the web's surface_web.gdshader.

uniform float ring_radius = 2200.0;
uniform float hole_radius = 500.0;
uniform float drop_inside = 8.0;
uniform float drop_outside = 0.5;

// How far a point is sunk, metres; away: its distance from the camera across the ground.
float far_drop(float away) {
	float drop = mix(drop_inside, drop_outside, smoothstep(ring_radius, ring_radius + 600.0, away));
#ifdef SURFACE_WEB
	// The hole round the camera is not cut out here but sunk out of reach: a shader that can cut holes is slower
	// for everything drawn with it.
	drop += away < hole_radius ? 3000.0 : 0.0;
#endif
	return drop;
}
