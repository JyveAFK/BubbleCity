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
## Per-task copies of the terrain settings (see use_task_terrain): thread id -> copy. The
## worker threads of the streamer each use their own, so they don't queue up on the shared
## object's reference counts. Empty on the main thread and whenever the option is off.
static var dicTaskTerrain: Dictionary = {}
static var objTaskMutex: Mutex = Mutex.new()


## Makes the ground for the running layout (the world calls this right after setting objLayout).
static func setup_terrain(resLayout: CityLayout, intSeed: int) -> void:
	objTerrain = CityTerrainSettings.new()
	objTerrain.setup(resLayout.objRegion, intSeed)


## The size of a district cell, metres (400 until the world loads).
static func cell_size() -> float:
	return objLayout.fltCell if objLayout != null else 400.0


## The ground's height (metres) at world x, z: 0 until the world loads, then the region's
## ground plus hills (CityTerrainSettings), levelled for airports and shaped for golf courses. Safe on worker threads.
static func ground_height(fltX: float, fltZ: float) -> float:
	var fltNatural: float = natural_height(fltX, fltZ)
	if objTerrain == null or objLayout == null:
		return fltNatural
	return objLayout.objAirports.level_ground(fltX, fltZ, fltNatural)


## The ground before it is levelled for airports. For what airports are placed by (the highways
## and the airport search itself): asking ground_height there would never end.
static func natural_height(fltX: float, fltZ: float) -> float:
	if objTerrain == null:
		return 0.0
	if not dicTaskTerrain.is_empty():
		objTaskMutex.lock()
		var varOwn: Variant = dicTaskTerrain.get(OS.get_thread_caller_id())
		objTaskMutex.unlock()
		if varOwn != null:
			return (varOwn as CityTerrainSettings).height(fltX, fltZ)
	return objTerrain.height(fltX, fltZ)


## The water surface's height (metres) if world x, z is on one of the lakes up in the mountains,
## or NAN if it isn't. ground_height() there is the lake's bed, a metre lower. These lakes are
## not in CityRegion.is_water(). fltMargin counts spots that close to the shore too. Safe on
## worker threads.
static func mountain_lake_at(fltX: float, fltZ: float, fltMargin: float = 0.0) -> float:
	if objTerrain == null:
		return NAN
	var objLake: CityMountainLakes.Lake = objTerrain.objLakes.lake_near(objTerrain, fltX, fltZ)
	if objLake == null or not objLake.is_wet(fltX, fltZ, fltMargin):
		return NAN
	return objLake.fltLevel


## The surface height (metres) of the water at world x, z: the sea and lakes at the region's water
## level, the mountain lakes and golf courses' ponds at their own; NAN on land.
static func water_height(fltX: float, fltZ: float) -> float:
	if objLayout == null:
		return NAN
	if objLayout.objRegion.is_water(fltX, fltZ):
		return objLayout.objRegion.resPreset.fltWaterLevel
	var fltPond: float = objLayout.objAirports.pond_at(fltX, fltZ)
	return fltPond if not is_nan(fltPond) else mountain_lake_at(fltX, fltZ)


## A people's values (CityPeople.Kind): null for humans, whose buildings keep their own look, and
## before the world loads. Safe on worker threads.
static func people(intKind: int) -> CityPeople:
	if objLayout == null or intKind <= 0 or intKind >= objLayout.objCommunities.arrPeoples.size():
		return null
	return objLayout.objCommunities.arrPeoples[intKind]


## Whose community world x, z is in (CityPeople.Kind; HUMAN outside them all). Safe on worker
## threads.
static func people_at(fltX: float, fltZ: float) -> int:
	if objLayout == null:
		return CityPeople.Kind.HUMAN
	var vc2iSquare: Vector2i = Vector2i(floori(fltX / objLayout.fltCell), floori(fltZ / objLayout.fltCell))
	return objLayout.objCommunities.people_at(vc2iSquare, Vector2(fltX - float(vc2iSquare.x) * objLayout.fltCell,
		fltZ - float(vc2iSquare.y) * objLayout.fltCell))


## Call at the start of a worker task: from now until release_task_terrain() on the same
## thread, ground_height() on it uses a copy of the terrain settings of its own.
static func use_task_terrain() -> void:
	if objTerrain == null:
		return
	var objCopy: CityTerrainSettings = objTerrain.thread_copy() as CityTerrainSettings
	objTaskMutex.lock()
	dicTaskTerrain[OS.get_thread_caller_id()] = objCopy
	objTaskMutex.unlock()


## Ends use_task_terrain() for the calling thread.
static func release_task_terrain() -> void:
	objTaskMutex.lock()
	dicTaskTerrain.erase(OS.get_thread_caller_id())
	objTaskMutex.unlock()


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


## What kind of land a spot is (CityTerrainType.Type): city, or the terrain type past it. CITY
## before the world loads. Safe on worker threads.
static func terrain_at(fltX: float, fltZ: float) -> int:
	if objLayout == null:
		return CityTerrainType.Type.CITY
	return CityTerrainType.at(objLayout.objRegion, fltX, fltZ, objLayout.fltMinDensity)


## What kind of land a whole district is (CityLayout.cell_terrain). CITY before the world loads.
static func cell_terrain(vc2iCell: Vector2i) -> int:
	return objLayout.cell_terrain(vc2iCell) if objLayout != null else CityTerrainType.Type.CITY
