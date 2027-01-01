class_name CityDesert
extends RefCounted
## The desert out past the farmland (CityRegion.Band.DESERT, docs/DESIGN.md "The desert"): which lone farms there are homesteads, what
## one looks like, where pizza is delivered out there, and which service station has the desert pizza parlor.
##
## - Homesteads use the lone farms' grid and their tracks (CityVillages.farm_at, CityCountryRoads), but only within a track's reach of a
##   service station: nobody lives out where there is no fuel. A flat-roofed house, a shed, a wind pump and a water tank round a yard.
## - The parlor is in the diner of the desert service station nearest the middle of the map, so it is the same one whoever asks and
##   whenever. CityHome puts its sign up.
##
## Everything comes from world positions, the seed and the region. Safe on worker threads.

## Share of the farm grid's squares near a service station that have a homestead.
const FLT_SHARE: float = 0.42
## Homesteads stay this far from a service station's middle, metres.
const FLT_STATION_CLEAR: float = 170.0
## How much more often a highway has a service station out here than elsewhere, and the most.
const FLT_STATIONS_TIMES: float = 2.0
const FLT_STATIONS_MOST: float = 0.8
## The diner's door in its station's own frame (x along the highway, y towards it), just outside it.
const VC2_DINER_DOOR: Vector2 = Vector2(34.25, -10.0)
## The front of a homestead's house, out from its yard's middle, and where you hand things over.
const FLT_DOOR: float = -9.0
## The parlor is looked for over blocks this size, metres, this many out from where the desert begins, and to each side.
const FLT_BLOCK: float = 4000.0
const INT_BLOCKS_OUT: int = 4
const INT_BLOCKS_ASIDE: int = 4
## Marks an address as out here, in Address.intPiece (the city's are never below 0).
const INT_HOMESTEAD: int = -7
const INT_DINER: int = -8
## What the phone calls the district.
const STR_DISTRICT: String = "Desert"


static func is_desert(objRegion: CityRegion, fltX: float, fltZ: float) -> bool:
	var vc4S: Vector4 = objRegion.sample_packed(fltX, fltZ)
	return vc4S.x <= 0.5 and int(vc4S.y) == CityRegion.Band.DESERT


## Whether a map has any desert at all.
static func has_desert(resPreset: CityRegionPreset) -> bool:
	return resPreset.resLandCurve == null and resPreset.edges().any(func(resEdge: CityRegionEdge) -> bool: return resEdge.fltDesertAt > 0.0)


# ---------------------------------------------------------------- homesteads

## One round a yard at world fltX, fltZ, its house's front turned fltAngle. Its buildings stand where a farm's would
## (CityVillages.farm_spots), so the track keeps clear of them.
static func add_homestead(objData: CityCellData, objRegion: CityRegion, intF: int, fltX: float, fltZ: float, fltAngle: float) -> void:
	var vc2Yard: Vector2 = Vector2(fltX - objData.fltOriginX, fltZ - objData.fltOriginZ)
	var arrSpots: Array[Vector2] = CityVillages.farm_spots(intF, vc2Yard, fltAngle)
	CityVillages._add(objData, objRegion, CityCellData.RuralKind.HOMESTEAD, arrSpots[0], fltAngle, CitySettings.hash_ints([intF, 41]))
	CityVillages._add(objData, objRegion, CityCellData.RuralKind.SHED, arrSpots[1], CityVillages._facing(vc2Yard - arrSpots[1]), CitySettings.hash_ints([intF, 43]))
	CityVillages._add(objData, objRegion, CityCellData.RuralKind.WATER_TANK, arrSpots[2], 0.0, CitySettings.hash_ints([intF, 45]))
	CityVillages._add(objData, objRegion, CityCellData.RuralKind.WIND_PUMP, arrSpots[3], CitySettings.rand01([intF, 48]) * TAU, CitySettings.hash_ints([intF, 47]))


## The doors of the homesteads no further than fltFar from a spot, nearest first.
static func homesteads_near(objLayout: CityLayout, fltX: float, fltZ: float, fltFar: float) -> Array[CityAddresses.Address]:
	var arrOut: Array[CityAddresses.Address] = []
	for vc2iSquare: Vector2i in CityCountryRoads._farm_squares(fltX - fltFar, fltZ - fltFar, fltX + fltFar, fltZ + fltFar):
		var varFarm: Variant = objLayout.objCountry.objRoads.farm_at(vc2iSquare)
		if varFarm == null:
			continue
		var vc3Farm: Vector3 = varFarm
		if not is_desert(objLayout.objRegion, vc3Farm.x, vc3Farm.y):
			continue
		var vc2Front: Vector2 = Vector2(sin(vc3Farm.z), cos(vc3Farm.z))
		var objDoor: CityAddresses.Address = CityAddresses.Address.new()
		objDoor.fltX = vc3Farm.x + vc2Front.x * FLT_DOOR
		objDoor.fltZ = vc3Farm.y + vc2Front.y * FLT_DOOR
		if Vector2(objDoor.fltX - fltX, objDoor.fltZ - fltZ).length() > fltFar:
			continue
		var intMine: int = CitySettings.hash_ints([objLayout.intLayoutSeed, 870, vc2iSquare.x, vc2iSquare.y])
		objDoor.vc2iCell = objLayout.cell_at(objDoor.fltX, objDoor.fltZ)
		objDoor.vc2iBlock = vc2iSquare
		objDoor.intPiece = INT_HOMESTEAD
		objDoor.vc2Out = vc2Front
		objDoor.strAddress = "%s homestead" % CityNames.district_name(intMine)
		objDoor.strDistrict = STR_DISTRICT
		# All sorts live out here.
		objDoor.intPeople = CitySettings.hash_ints([intMine, 1]) % CityPeople.STR_NAMES.size()
		arrOut.append(objDoor)
	_sort(arrOut, fltX, fltZ)
	return arrOut


static func _sort(arrDoors: Array[CityAddresses.Address], fltX: float, fltZ: float) -> void:
	arrDoors.sort_custom(func(objA: CityAddresses.Address, objB: CityAddresses.Address) -> bool:
		return Vector2(objA.fltX - fltX, objA.fltZ - fltZ).length_squared() < Vector2(objB.fltX - fltX, objB.fltZ - fltZ).length_squared())


# ---------------------------------------------------------------- service stations

## The door of a service station's diner.
static func diner_of(objLayout: CityLayout, objStation: CityCountry.Station) -> CityAddresses.Address:
	var objDoor: CityAddresses.Address = CityAddresses.Address.new()
	objDoor.fltX = objStation.fltX + objStation.vc2Along.x * VC2_DINER_DOOR.x + objStation.vc2Front.x * VC2_DINER_DOOR.y
	objDoor.fltZ = objStation.fltZ + objStation.vc2Along.y * VC2_DINER_DOOR.x + objStation.vc2Front.y * VC2_DINER_DOOR.y
	objDoor.vc2iCell = objLayout.cell_at(objDoor.fltX, objDoor.fltZ)
	objDoor.intPiece = INT_DINER
	objDoor.vc2Out = objStation.vc2Front
	objDoor.strAddress = "%s truck stop" % CityNames.district_name(CitySettings.hash_ints([objLayout.intLayoutSeed, 871, roundi(objStation.fltX), roundi(objStation.fltZ)]))
	objDoor.strDistrict = STR_DISTRICT
	return objDoor


## The diners of the desert's service stations no further than fltFar from a spot, nearest first.
static func diners_near(objLayout: CityLayout, fltX: float, fltZ: float, fltFar: float) -> Array[CityAddresses.Address]:
	var arrOut: Array[CityAddresses.Address] = []
	for objStation: CityCountry.Station in objLayout.objCountry.stations_in(fltX - fltFar, fltZ - fltFar, fltX + fltFar, fltZ + fltFar):
		if Vector2(objStation.fltX - fltX, objStation.fltZ - fltZ).length() <= fltFar and is_desert(objLayout.objRegion, objStation.fltX, objStation.fltZ):
			arrOut.append(diner_of(objLayout, objStation))
	_sort(arrOut, fltX, fltZ)
	return arrOut


## The desert pizza parlor's door, or null on a map with no desert or no highway through it. It lays out highways far off, which takes
## seconds: for a worker thread. cbStop: gives up when it says true.
static func find_parlor(objLayout: CityLayout, cbStop: Callable) -> CityAddresses.Address:
	var resPreset: CityRegionPreset = objLayout.objRegion.resPreset
	if not has_desert(resPreset) or not objLayout.objHighways.enabled():
		return null
	# In the order north, south, east, west.
	var arrWays: Array[Vector2] = [Vector2(0.0, -1.0), Vector2(0.0, 1.0), Vector2(1.0, 0.0), Vector2(-1.0, 0.0)]
	var arrBlocks: Array[Vector2] = []
	var arrEdges: Array[CityRegionEdge] = resPreset.edges()
	for intI: int in range(arrEdges.size()):
		if arrEdges[intI].fltDesertAt <= 0.0:
			continue
		for intOut: int in range(INT_BLOCKS_OUT):
			for intAside: int in range(-INT_BLOCKS_ASIDE, INT_BLOCKS_ASIDE):
				arrBlocks.append(arrWays[intI] * (arrEdges[intI].fltDesertAt + (float(intOut) + 0.5) * FLT_BLOCK) + arrWays[intI].orthogonal() * (float(intAside) + 0.5) * FLT_BLOCK)
	arrBlocks.sort_custom(func(vc2A: Vector2, vc2B: Vector2) -> bool: return vc2A.length_squared() < vc2B.length_squared())
	var objBest: CityAddresses.Address = null
	var fltBest: float = INF
	for vc2Mid: Vector2 in arrBlocks:
		if vc2Mid.length() - FLT_BLOCK * 0.75 > fltBest:
			break
		if bool(cbStop.call()):
			return null
		for objStation: CityCountry.Station in objLayout.objCountry.stations_in(vc2Mid.x - FLT_BLOCK * 0.5, vc2Mid.y - FLT_BLOCK * 0.5, vc2Mid.x + FLT_BLOCK * 0.5, vc2Mid.y + FLT_BLOCK * 0.5):
			var fltFar: float = Vector2(objStation.fltX, objStation.fltZ).length()
			if fltFar < fltBest and is_desert(objLayout.objRegion, objStation.fltX, objStation.fltZ):
				fltBest = fltFar
				objBest = diner_of(objLayout, objStation)
	if objBest != null:
		objBest.bolPizza = true
		objBest.strAddress = objBest.strAddress.replace("truck stop", "desert pizza parlor")
	return objBest
