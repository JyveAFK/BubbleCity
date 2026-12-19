class_name CityGen
extends RefCounted
## The one place the rest of the game asks about the city. The world sets objLayout (its
## CityLayout) as it loads; scripts add overrides here and the cells they touch are remade.
## M4 switches ground_height() to the region's base height plus NoisyTerrain hills
## (DESIGN.md 3.6), and everything that already asks it follows without changing.

## The running city's layout (null before the world loads).
static var objLayout: CityLayout


## The ground's height (metres) at world x, z. Flat until M4.
static func ground_height(_fltX: float, _fltZ: float) -> float:
	return 0.0


## Changes one district by value, from a script (DESIGN.md 3.5). It is remade at once.
static func add_cell_override(resOverride: CityCellOverride) -> void:
	if objLayout != null and resOverride != null:
		objLayout.add_cell_override(resOverride)


## Changes one block by value, from a script.
static func add_block_override(resOverride: CityBlockOverride) -> void:
	if objLayout != null and resOverride != null:
		objLayout.add_block_override(resOverride)


## Digs a lake or fills water in, from a script (every cell is remade).
static func add_water_override(resOverride: CityWaterOverride) -> void:
	if objLayout != null and resOverride != null:
		objLayout.add_water_override(resOverride)


## What the region says about a spot (CityRegion.sample), or {} before the world loads.
static func region_at(fltX: float, fltZ: float) -> Dictionary:
	if objLayout == null:
		return {}
	return objLayout.objRegion.sample(fltX, fltZ)
