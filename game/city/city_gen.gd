class_name CityGen
extends RefCounted
## The one place the rest of the game asks about the city. The world sets objLayout (its
## CityLayout) as it loads; scripts add overrides here and the cells they touch are remade.
## M4 switches ground_height() to the region's base height plus NoisyTerrain hills
## (DESIGN.md 3.6), and everything that already asks it follows without changing.

## The running city's layout (null before the world loads).
static var objLayout: CityLayout


## The city's ground (M4): null before the world loads, which keeps the ground flat (the title).
static var objTerrain: CityTerrainSettings


## Makes the ground for the running layout (the world calls this right after setting objLayout).
static func setup_terrain(resLayout: CityLayout, intSeed: int) -> void:
	objTerrain = CityTerrainSettings.new()
	objTerrain.setup(resLayout.objRegion, intSeed)


## The size of a district cell, metres (400 until the world loads).
static func cell_size() -> float:
	return objLayout.fltCell if objLayout != null else 400.0


## The ground's height (metres) at world x, z: 0 until the world loads, then the region's
## ground plus hills (CityTerrainSettings). Safe on worker threads.
static func ground_height(fltX: float, fltZ: float) -> float:
	if objTerrain == null:
		return 0.0
	return objTerrain.height(fltX, fltZ)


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
		if objTerrain != null:
			objTerrain.clear_shore_cache()


## What the region says about a spot (CityRegion.sample), or {} before the world loads.
static func region_at(fltX: float, fltZ: float) -> Dictionary:
	if objLayout == null:
		return {}
	return objLayout.objRegion.sample(fltX, fltZ)
