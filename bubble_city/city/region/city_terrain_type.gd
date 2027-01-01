class_name CityTerrainType
extends RefCounted
## What kind of land a spot or a whole district is where no city is built (Jyve, 2026-12-23), so
## features can be placed by it: service stations by the highways, lanes from villages up into
## the mountains, and so on. Worked out from the region only, so any spot can be asked in any
## order on any thread, before anything is laid out there.
##
## It is finer than CityRegion.Band: ground that rises ahead of a mountain band is foothills or
## mountains here although its band is still city, farmland or plains, and city land too thin to
## build on is open country.
##
## Ask CityGen.terrain_at(x, z) for a spot, CityGen.cell_terrain(cell) or
## CityCellData.intTerrain for a district.

enum Type { CITY, COUNTRY, FARMLAND, PLAINS, DESERT, FOOTHILLS, MOUNTAINS, WATER }

const STR_TYPE_NAMES: Array[String] = ["City", "Open country", "Farmland", "Plains", "Desert", "Foothills", "Mountains", "Water"]
## How much mountain (CityRegion.mountain_height, metres) makes ground foothills, and mountains.
const FLT_FOOTHILLS_FROM: float = 30.0
const FLT_MOUNTAINS_FROM: float = 300.0


## The type at world x, z. fltMinDensity: the least density the city builds at.
static func at(objRegion: CityRegion, fltX: float, fltZ: float, fltMinDensity: float) -> int:
	var vc4S: Vector4 = objRegion.sample_packed(fltX, fltZ)
	if vc4S.x > 0.5:
		return Type.WATER
	var intBand: int = int(vc4S.y)
	if intBand == CityRegion.Band.CITY and vc4S.w >= fltMinDensity:
		return Type.CITY
	if intBand == CityRegion.Band.MOUNTAINS:
		return Type.MOUNTAINS
	var fltMountain: float = objRegion.mountain_height(fltX, fltZ)
	if fltMountain >= FLT_MOUNTAINS_FROM:
		return Type.MOUNTAINS
	if fltMountain >= FLT_FOOTHILLS_FROM:
		return Type.FOOTHILLS
	match intBand:
		CityRegion.Band.FARMLAND:
			return Type.FARMLAND
		CityRegion.Band.PLAINS:
			return Type.PLAINS
		CityRegion.Band.DESERT:
			return Type.DESERT
	return Type.COUNTRY


## True for foothills and mountains.
static func is_mountainous(intType: int) -> bool:
	return intType == Type.FOOTHILLS or intType == Type.MOUNTAINS


## The type as shown on the district labels and the HUD, e.g. "Terrain: Mountains".
static func label(intType: int) -> String:
	if intType == Type.CITY or intType == Type.WATER:
		return STR_TYPE_NAMES[intType]
	return "Terrain: %s" % STR_TYPE_NAMES[intType]
