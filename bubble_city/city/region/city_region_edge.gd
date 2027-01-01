@tool
class_name CityRegionEdge
extends Resource
## One direction's bands (DESIGN.md 3.7): how far from the start (metres) each kind of land
## begins going north, south, east or west. 0 means "not used". Each band runs from its own
## distance to the next one set, and the last carries on forever. With every value 0 the city
## goes on forever that way.

@export var fltFarmlandAt: float = 0.0
@export var fltPlainsAt: float = 0.0
@export var fltDesertAt: float = 0.0
@export var fltMountainsAt: float = 0.0
## Where the land drops below the water level (sea or a huge lake).
@export var fltWaterAt: float = 0.0
## How far one band fades into the next (colours on the map; heights with M4).
@export var fltBlendWidth: float = 300.0
@export_group("Mountains (M4)")
## How far before fltMountainsAt the ground starts rising (0: straight into mountains).
@export var fltFoothillWidth: float = 0.0
@export var fltMountainHeight: float = 900.0
## From rounded (0) to sharp ridges (1).
@export_range(0.0, 1.0) var fltMountainSteepness: float = 0.5


## [start, band] pairs for the bands that are set, nearest first (band: CityRegion.Band).
func starts() -> Array[Vector2]:
	var arrOut: Array[Vector2] = []
	var arrValues: Array[float] = [fltFarmlandAt, fltPlainsAt, fltDesertAt, fltMountainsAt, fltWaterAt]
	var arrBands: Array[int] = [CityRegion.Band.FARMLAND, CityRegion.Band.PLAINS, CityRegion.Band.DESERT,
		CityRegion.Band.MOUNTAINS, CityRegion.Band.WATER]
	for intI: int in range(arrValues.size()):
		if arrValues[intI] > 0.0:
			arrOut.append(Vector2(arrValues[intI], arrBands[intI]))
	arrOut.sort_custom(func(vc2A: Vector2, vc2B: Vector2) -> bool: return vc2A.x < vc2B.x)
	return arrOut
