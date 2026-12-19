class_name CityGen
extends RefCounted
## The one place the rest of the game asks about the city. For M0 it only knows the ground:
## flat at height 0 everywhere. M1 adds the per-cell layout data here; M4 switches
## ground_height() to the region's base height plus NoisyTerrain hills (DESIGN.md 3.6), and
## everything that already asks it follows without changing.


## The ground's height (metres) at world x, z. Flat until M4.
static func ground_height(_fltX: float, _fltZ: float) -> float:
	return 0.0
