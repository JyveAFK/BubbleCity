class_name CityCountry
extends RefCounted
## What lies along the way outside the city (M6, bubble_city/docs/DESIGN.md "M6 points of interest"):
## service stations beside the highways, and single-lane roads up into the mountains from a
## service station or a village to one lone place (a farm, a cabin, a chapel, a radio mast, an
## observatory). Fills a cell with no city; CityBuildings.rural builds it, as it does villages.
##
## - A service station is part of its highway (CityHighways.Route.fltStation): an ordinary set
##   of on/off ramps with a cross street under the deck, out in open land, which leads to a
##   forecourt with pumps, a repair workshop, a diner and a tall sign.
## - A mountain road belongs to where it starts, so every cell it crosses finds the same one:
##   lane_of_station, lane_of_village. It is looked for once, over a grid of spots, as the way
##   that keeps its climb gentle, round highways, water, the city and other villages, and it is
##   kept. It lies on the ground as it is, with a wider place to pass every so often.
## Safe on worker threads.

## A station's forecourt: its middle's distance from the highway's, and its size along and back
## from the highway, metres.
const FLT_FORECOURT_OUT: float = 97.0
const VC2_FORECOURT: Vector2 = Vector2(104.0, 66.0)
const FLT_CROSS_WIDTH: float = 9.0
## The middles of the pumps' canopy and the repair workshop in the forecourt's own frame, the workshop behind the pumps' end. You stop in front of it
## (GarageService).
const VC2_CANOPY: Vector2 = Vector2(-26.0, 4.0)
const VC2_WORKSHOP: Vector2 = Vector2(-36.0, -25.0)
## How high over the ground the roads between villages and the farm tracks are drawn, metres.
const FLT_WAY_TOP: float = 0.037
const FLT_TRACK_TOP: float = 0.022
## The ground may differ this much over the forecourt, and this much from it out along the ramps.
const FLT_RELIEF: float = 3.0
const FLT_RAMP_RELIEF: float = 15.0
## No station this close to a village's middle.
const FLT_VILLAGE_CLEAR: float = 600.0

## Mountain roads: width, how wide a passing place is and how far apart they are.
const FLT_LANE_WIDTH: float = 4.0
const FLT_PASSING_WIDTH: float = 7.5
const FLT_PASSING_EVERY: float = 260.0
## How far away the lone place may be, and how far from its start any part of the road can lie.
const FLT_NEAREST: float = 900.0
const FLT_FARTHEST: float = 2600.0
const FLT_MARGIN: float = 500.0
const FLT_LANE_REACH: float = 3300.0
## The way is looked for on a grid of this step. A climb over the first grade costs extra, and
## none is steeper than the second.
const FLT_GRID: float = 50.0
const FLT_GRADE_EASY: float = 0.06
const FLT_GRADE_MOST: float = 0.22
const FLT_GRADE_COST: float = 30.0
## Sharper turns cost more, in metres of road (times 1 - the turn's cosine), up to a most.
const FLT_TURN_COST: float = 60.0
const FLT_TURN_MOST: float = 0.8
## The road keeps this far from a highway's middle, and from where highways meet.
const FLT_HIGHWAY_CLEAR: float = 90.0
const FLT_INTERCHANGE_CLEAR: float = 480.0
const ARR_STEPS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1),
	Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(2, 1), Vector2i(2, -1), Vector2i(-2, 1), Vector2i(-2, -1), Vector2i(1, 2), Vector2i(1, -2),
	Vector2i(-1, 2), Vector2i(-1, -2)]

enum End { FARM, CABIN, CHAPEL, MAST, OBSERVATORY }

const STR_END_NAMES: Array[String] = ["Lone farm", "Mountain cabin", "Mountain chapel", "Radio mast", "Observatory"]


## A service station: a place on a highway. Local x is along the highway, z towards it from the
## forecourt's middle.
class Station:
	extends RefCounted
	var objRoute: CityHighways.Route
	## Its forecourt's middle, world metres (64-bit), and the ways of its frame.
	var fltX: float = 0.0
	var fltZ: float = 0.0
	var vc2Front: Vector2
	var vc2Along: Vector2


## A mountain road. Its points are metres from fltBaseX, fltBaseZ.
class Lane:
	extends RefCounted
	var strName: String = ""
	var intSeed: int = 0
	var fltBaseX: float = 0.0
	var fltBaseZ: float = 0.0
	var pckLine: PackedVector2Array = PackedVector2Array()
	var rctBox: Rect2
	var intEnd: int = 0
	## A few cottages by its start (at a service station; a village has its own).
	var bolCottages: bool = false


var objLayout: CityLayout
var resSettings: CitySettings
var intSeed: int = 0
var intVillageSeed: int = 0
var objMutex: Mutex = Mutex.new()
## Held while a road is looked for, so threads that need the same one wait for it.
var objSearchMutex: Mutex = Mutex.new()
## Where it starts ("v x,z" or "s route") -> Lane, or null for none.
var dicLanes: Dictionary[String, Lane] = {}
## Grid square -> 1 if no district near it is built, else 0.
var dicWild: Dictionary[Vector2i, int] = {}
## The two-lane roads and the farm tracks.
var objRoads: CityCountryRoads


func _init(objLayoutIn: CityLayout, resSettingsIn: CitySettings, intSeedIn: int) -> void:
	objLayout = objLayoutIn
	resSettings = resSettingsIn
	intSeed = intSeedIn
	intVillageSeed = resSettings.system_seed("villages")
	objRoads = CityCountryRoads.new(self)


## The water changed: look for every road again.
func clear() -> void:
	objMutex.lock()
	dicLanes.clear()
	dicWild.clear()
	objMutex.unlock()
	objRoads.clear()


# ---------------------------------------------------------------- filling a cell

## Adds the stations and mountain roads that reach a cell with no city. Call after
## CityVillages.plan.
func plan(objData: CityCellData) -> void:
	var rctCell: Rect2 = CityHighwayStreets.box(objData.pckPolygon)
	var fltX0: float = objData.fltOriginX + rctCell.position.x
	var fltZ0: float = objData.fltOriginZ + rctCell.position.y
	var fltX1: float = objData.fltOriginX + rctCell.end.x
	var fltZ1: float = objData.fltOriginZ + rctCell.end.y
	var arrStations: Array[Station] = stations_in(fltX0 - 220.0, fltZ0 - 220.0, fltX1 + 220.0, fltZ1 + 220.0)
	var arrLanes: Array[Lane] = lanes_in(fltX0, fltZ0, fltX1, fltZ1)
	var arrWays: Array[CityCountryRoads.Way] = objRoads.ways_in(fltX0, fltZ0, fltX1, fltZ1, 70.0)
	var arrTracks: Array[CityCountryRoads.Way] = objRoads.tracks_in(fltX0, fltZ0, fltX1, fltZ1, 70.0)
	objData.arrWays = arrWays + arrTracks
	_add_wall_roads(objData)
	_name_villages(objData, fltX0, fltZ0, fltX1, fltZ1)
	for objWay: CityCountryRoads.Way in objData.arrWays:
		_add_way(objData, objWay)
	if arrStations.is_empty() and arrLanes.is_empty() and arrWays.is_empty():
		return
	_clear_rural(objData, arrStations, arrLanes, arrWays)
	for objStation: Station in arrStations:
		_add_station(objData, objStation)
	for objLane: Lane in arrLanes:
		_add_lane(objData, objLane)


## Farm and village buildings in the way go.
func _clear_rural(objData: CityCellData, arrStations: Array[Station], arrLanes: Array[Lane],
		arrWays: Array[CityCountryRoads.Way]) -> void:
	var arrKept: Array[CityCellData.RuralBuilding] = []
	for objB: CityCellData.RuralBuilding in objData.arrRural:
		var fltX: float = objData.fltOriginX + objB.vc2Position.x
		var fltZ: float = objData.fltOriginZ + objB.vc2Position.y
		var bolFree: bool = true
		for objStation: Station in arrStations:
			if Vector2(fltX - objStation.fltX, fltZ - objStation.fltZ).length() < 85.0:
				bolFree = false
		for objLane: Lane in arrLanes:
			var vc2At: Vector2 = Vector2(fltX - objLane.fltBaseX, fltZ - objLane.fltBaseZ)
			if not objLane.rctBox.grow(20.0).has_point(vc2At):
				continue
			if vc2At.distance_to(objLane.pckLine[objLane.pckLine.size() - 1]) < 60.0:
				bolFree = false
			for intI: int in range(objLane.pckLine.size() - 1):
				if CityGeom.closest_on_segment(vc2At, objLane.pckLine[intI], objLane.pckLine[intI + 1]).distance_to(vc2At) < 13.0:
					bolFree = false
					break
		for objWay: CityCountryRoads.Way in arrWays:
			# A barn needs more room than a cottage.
			if objWay.reaches(fltX, fltZ, fltX, fltZ, 20.0) and objWay.nearest(fltX, fltZ).z < 14.0:
				bolFree = false
		if bolFree:
			arrKept.append(objB)
	objData.arrRural = arrKept


## A two-lane road or a farm track, in the straight pieces it is made of.
static func _add_way(objData: CityCellData, objWay: CityCountryRoads.Way) -> void:
	var vc2Base: Vector2 = Vector2(objWay.fltBaseX - objData.fltOriginX, objWay.fltBaseZ - objData.fltOriginZ)
	var pckLine: PackedVector2Array = objWay.pckLine
	var intLast: int = pckLine.size() - 1
	for intI: int in range(intLast):
		var vc2D: Vector2 = (pckLine[intI + 1] - pckLine[intI]).normalized()
		# Run on a little at each bend, so there is no gap on its outside.
		var vc2A: Vector2 = pckLine[intI] + vc2Base - vc2D * (0.4 if intI > 0 else 0.0)
		var vc2B: Vector2 = pckLine[intI + 1] + vc2Base + vc2D * (0.4 if intI < intLast - 1 else 0.0)
		var objRoad: CityCellData.Road = _add_road(objData, vc2A, vc2B, CityCountryRoads.FLT_TRACK_WIDTH if objWay.bolTrack else CityCountryRoads.FLT_WIDTH,
			CityCellData.RoadClass.STREET)
		if objRoad == null:
			continue
		objRoad.bolCurved = true
		objRoad.intRoadId = objWay.intId
		objRoad.bolThrough = not objWay.bolTrack
		objRoad.bolDirt = objWay.bolTrack
		objRoad.fltTop = FLT_TRACK_TOP if objWay.bolTrack else FLT_WAY_TOP


func _name_villages(objData: CityCellData, fltX0: float, fltZ0: float, fltX1: float, fltZ1: float) -> void:
	if objLayout.objRegion.resPreset.fltVillageSpacing <= 0.0:
		return
	for objVillage: CityCountryRoads.Stop in objRoads.villages_near(fltX0, fltZ0, fltX1, fltZ1):
		_add_place(objData, village_name(objLayout, objVillage.fltX, objVillage.fltZ), Vector2(objVillage.fltX - objData.fltOriginX, objVillage.fltZ - objData.fltOriginZ))


## The road through each gate of a giant wall out in open land.
func _add_wall_roads(objData: CityCellData) -> void:
	for arrNear: Array in objData.arrRoutes:
		var objRoute: CityHighways.Route = arrNear[0]
		for fltGate: float in objRoute.pckOpenGates:
			var vc2C: Vector2 = objRoute.point_at(fltGate) + (arrNear[1] as Vector2)
			var vc2N: Vector2 = objRoute.right_at(fltGate) * (objRoute.fltHalf + 5.0)
			var objRoad: CityCellData.Road = _add_road(objData, vc2C - vc2N, vc2C + vc2N, CityCountryRoads.FLT_WIDTH, CityCellData.RoadClass.STREET)
			if objRoad != null:
				objRoad.fltTop = FLT_WAY_TOP
				objRoad.bolThrough = true


## A straight piece of road, if any of it is in the cell (else null).
static func _add_road(objData: CityCellData, vc2A: Vector2, vc2B: Vector2, fltWidth: float, intClass: int) -> CityCellData.Road:
	var pckRibbon: PackedVector2Array = CityGeom.ribbon(vc2A, vc2B, fltWidth)
	if pckRibbon.size() < 3 or CityGeom.clip_convex(pckRibbon, objData.pckPolygon).size() < 3:
		return null
	var objRoad: CityCellData.Road = CityCellData.Road.new()
	objRoad.vc2A = vc2A
	objRoad.vc2B = vc2B
	objRoad.intClass = intClass
	objRoad.fltWidth = fltWidth
	objRoad.intLanes = 1
	objData.arrVillageRoads.append(objRoad)
	return objRoad


## What the village with its middle at world x, z is called: on its signs, on the map and in the missions.
static func village_name(objIn: CityLayout, fltX: float, fltZ: float) -> String:
	return CityNames.district_name(CitySettings.hash_ints([objIn.intLayoutSeed, roundi(fltX), roundi(fltZ)]))


## Notes a named place for the map, if its middle is in the cell.
static func _add_place(objData: CityCellData, strName: String, vc2At: Vector2) -> void:
	if CityGeom.contains_convex(objData.pckPolygon, vc2At):
		objData.arrPlaces.append([strName, vc2At])


func _add_station(objData: CityCellData, objStation: Station) -> void:
	const STREET: int = CityCellData.RoadClass.STREET
	const PAVED: int = CityCellData.RoadClass.ALLEY
	var objRegion: CityRegion = objLayout.objRegion
	var objRoute: CityHighways.Route = objStation.objRoute
	var vc2Mid: Vector2 = Vector2(objStation.fltX - objData.fltOriginX, objStation.fltZ - objData.fltOriginZ)
	var vc2F: Vector2 = objStation.vc2Front
	var vc2S: Vector2 = objStation.vc2Along
	var vc2Shift: Vector2 = Vector2(float(objRoute.vc2iFrame.x - objData.vc2iCell.x), float(objRoute.vc2iFrame.y - objData.vc2iCell.y)) * objLayout.fltCell
	var fltAt: float = objRoute.fltStation
	var vc2C: Vector2 = objRoute.point_at(fltAt) + vc2Shift
	var fltFoot: float = objRoute.ramp_side(CityHighways.FLT_RAMP_FOOT)
	# The cross street, from the far ramps' feet under the deck to the forecourt.
	var objCross: CityCellData.Road = _add_road(objData, vc2C + vc2F * (fltFoot + CityHighways.FLT_RAMP_WIDTH * 0.5), vc2Mid + vc2F * (VC2_FORECOURT.y * 0.5 - 1.0),
		FLT_CROSS_WIDTH, STREET)
	# The way on over the forecourt, for the traffic (hidden under its paving), to the road out of its back.
	var objOver: CityCellData.Road = _add_road(objData, vc2Mid + vc2F * (VC2_FORECOURT.y * 0.5 - 1.0), vc2Mid - vc2F * (VC2_FORECOURT.y * 0.5 - 1.0),
		CityCountryRoads.FLT_WIDTH, STREET)
	for objRoad: CityCellData.Road in [objCross, objOver]:
		if objRoad != null:
			objRoad.bolThrough = objRoads.enabled()
	if objOver != null:
		objOver.fltTop = FLT_TRACK_TOP
	# The ramps' feet, on both sides, in short pieces so they follow the highway's bend.
	for fltSide: float in [1.0, -1.0]:
		for fltWay: float in [1.0, -1.0]:
			for intI: int in range(4):
				var fltA: float = fltAt + fltWay * CityHighways.FLT_RAMP_FOOT * float(intI) / 4.0
				var fltB: float = fltAt + fltWay * (CityHighways.FLT_RAMP_FOOT * float(intI + 1) / 4.0 + 0.5)
				_add_road(objData, objRoute.point_at(fltA) + objRoute.right_at(fltA) * (fltFoot * fltSide) + vc2Shift,
					objRoute.point_at(fltB) + objRoute.right_at(fltB) * (fltFoot * fltSide) + vc2Shift, CityHighways.FLT_RAMP_WIDTH, PAVED)
	# The forecourt: one wide paved piece.
	_add_road(objData, vc2Mid - vc2S * (VC2_FORECOURT.x * 0.5), vc2Mid + vc2S * (VC2_FORECOURT.x * 0.5), VC2_FORECOURT.y, PAVED)
	var intMine: int = CitySettings.hash_ints([objRoute.intId, 81])
	var fltFront: float = CityVillages._facing(vc2F)
	for arrPart: Array in [[CityCellData.RuralKind.FUEL_CANOPY, VC2_CANOPY], [CityCellData.RuralKind.DINER, Vector2(29.0, -17.0)],
			[CityCellData.RuralKind.STATION_SIGN, Vector2(-46.0, 28.0)], [CityCellData.RuralKind.WORKSHOP, VC2_WORKSHOP]]:
		var vc2At: Vector2 = arrPart[1]
		CityVillages._add(objData, objRegion, int(arrPart[0]), vc2Mid + vc2S * vc2At.x + vc2F * vc2At.y, fltFront, intMine)
	_add_place(objData, "Service station", vc2Mid)


func _add_lane(objData: CityCellData, objLane: Lane) -> void:
	const STREET: int = CityCellData.RoadClass.STREET
	const PAVED: int = CityCellData.RoadClass.ALLEY
	var objRegion: CityRegion = objLayout.objRegion
	var vc2Base: Vector2 = Vector2(objLane.fltBaseX - objData.fltOriginX, objLane.fltBaseZ - objData.fltOriginZ)
	var pckLine: PackedVector2Array = objLane.pckLine
	var intLast: int = pckLine.size() - 1
	var fltAlong: float = 0.0
	var fltNext: float = FLT_PASSING_EVERY
	for intI: int in range(intLast):
		var vc2A: Vector2 = pckLine[intI] + vc2Base
		var vc2B: Vector2 = pckLine[intI + 1] + vc2Base
		var vc2D: Vector2 = (vc2B - vc2A).normalized()
		# Run on a little at each bend, so there is no gap on its outside.
		var fltTurnA: float = absf(vc2D.angle_to(pckLine[intI] - pckLine[intI - 1])) if intI > 0 else 0.0
		var fltTurnB: float = absf(vc2D.angle_to(pckLine[intI + 2] - pckLine[intI + 1])) if intI < intLast - 1 else 0.0
		_add_road(objData, vc2A - vc2D * (tan(minf(fltTurnA, 1.5) * 0.5) * FLT_LANE_WIDTH * 0.5), vc2B + vc2D * (tan(minf(fltTurnB, 1.5) * 0.5) * FLT_LANE_WIDTH * 0.5),
			FLT_LANE_WIDTH, STREET)
		fltAlong += vc2A.distance_to(vc2B)
		if fltAlong > fltNext and intI < intLast - 4:
			fltNext += FLT_PASSING_EVERY
			_add_road(objData, vc2A, vc2B, FLT_PASSING_WIDTH, PAVED)
	# Room to turn round at the end, then the place itself, facing back down the road.
	var vc2End: Vector2 = pckLine[intLast] + vc2Base
	var vc2Way: Vector2 = (pckLine[intLast] - pckLine[intLast - 1]).normalized()
	_add_road(objData, vc2End - vc2Way * 8.0, vc2End + vc2Way * 8.0, 16.0, PAVED)
	var fltBack: float = CityVillages._facing(-vc2Way)
	var vc2Side: Vector2 = Vector2(-vc2Way.y, vc2Way.x)
	match objLane.intEnd:
		End.FARM:
			var vc2Yard: Vector2 = vc2End + vc2Way * 24.0
			CityVillages._farmstead(objData, objRegion, objLane.intSeed, objData.fltOriginX + vc2Yard.x, objData.fltOriginZ + vc2Yard.y, fltBack)
		End.CABIN:
			CityVillages._add(objData, objRegion, CityCellData.RuralKind.COTTAGE, vc2End + vc2Way * 16.0, fltBack, objLane.intSeed)
			CityVillages._add(objData, objRegion, CityCellData.RuralKind.SHED, vc2End + vc2Way * 14.0 + vc2Side * 14.0, fltBack, objLane.intSeed)
		End.CHAPEL:
			CityVillages._add(objData, objRegion, CityCellData.RuralKind.CHAPEL, vc2End + vc2Way * 24.0, fltBack, objLane.intSeed)
		End.MAST:
			CityVillages._add(objData, objRegion, CityCellData.RuralKind.RADIO_MAST, vc2End + vc2Way * 22.0, fltBack, objLane.intSeed)
		End.OBSERVATORY:
			CityVillages._add(objData, objRegion, CityCellData.RuralKind.OBSERVATORY, vc2End + vc2Way * 22.0, fltBack, objLane.intSeed)
	_add_place(objData, STR_END_NAMES[objLane.intEnd], vc2End)
	if not objLane.bolCottages:
		return
	# The first stretch from a service station has a cottage or a few: a small community.
	for intI: int in range(4, mini(intLast - 6, 16), 2):
		var intH: int = CitySettings.hash_ints([objLane.intSeed, 50, intI])
		if CitySettings.rand01([intH, 1]) > 0.55:
			continue
		var vc2D: Vector2 = (pckLine[intI + 1] - pckLine[intI]).normalized()
		var vc2Out: Vector2 = Vector2(-vc2D.y, vc2D.x) * (1.0 if CitySettings.rand01([intH, 2]) < 0.5 else -1.0)
		CityVillages._add(objData, objRegion, CityCellData.RuralKind.COTTAGE, pckLine[intI] + vc2Base + vc2Out * 13.0, CityVillages._facing(-vc2Out), intH)


# ---------------------------------------------------------------- service stations

## True if a forecourt fits on one side (1: the right) of a route at fltAt: dry open land,
## nearly level, clear of villages. Used while the route is planned (CityHighways).
func station_fits(objRoute: CityHighways.Route, fltAt: float, fltSide: float) -> bool:
	var objRegion: CityRegion = objLayout.objRegion
	var vc2C: Vector2 = objRoute.point_at(fltAt)
	var vc2N: Vector2 = objRoute.right_at(fltAt) * fltSide
	var vc2T: Vector2 = objRoute.tangent_at(fltAt)
	var fltOx: float = float(objRoute.vc2iFrame.x) * objLayout.fltCell
	var fltOz: float = float(objRoute.vc2iFrame.y) * objLayout.fltCell
	var fltLow: float = INF
	var fltHigh: float = -INF
	for fltOut: float in [-0.5, 0.0, 0.5]:
		for fltAlong: float in [-0.5, 0.0, 0.5]:
			var vc2P: Vector2 = vc2C + vc2N * (FLT_FORECOURT_OUT + fltOut * (VC2_FORECOURT.y + 8.0)) + vc2T * (fltAlong * (VC2_FORECOURT.x + 8.0))
			if not is_open(fltOx + vc2P.x, fltOz + vc2P.y):
				return false
			var fltG: float = CityGen.natural_height(fltOx + vc2P.x, fltOz + vc2P.y)
			fltLow = minf(fltLow, fltG)
			fltHigh = maxf(fltHigh, fltG)
			if fltHigh - fltLow > FLT_RELIEF:
				return false
	var fltSpacing: float = objRegion.resPreset.fltVillageSpacing
	if fltSpacing > 0.0:
		var intGx: int = floori((fltOx + vc2C.x) / fltSpacing)
		var intGz: int = floori((fltOz + vc2C.y) / fltSpacing)
		for intDz: int in range(-1, 2):
			for intDx: int in range(-1, 2):
				var varVillage: Variant = _village(intGx + intDx, intGz + intDz)
				if varVillage != null and Vector2((varVillage as Vector3).x - fltOx - vc2C.x, (varVillage as Vector3).y - fltOz - vc2C.y).length() < FLT_VILLAGE_CLEAR:
					return false
	return true


## True on dry land with no city on it.
func is_open(fltX: float, fltZ: float) -> bool:
	return not objLayout.objRegion.is_water(fltX, fltZ) and (_is_wild(fltX, fltZ) or not objLayout.cell_builds(objLayout.cell_at(fltX, fltZ))) \
		and is_nan(CityGen.mountain_lake_at(fltX, fltZ, 20.0))


## True well away from the city: no district is built round there, so which one a spot is in (slow to say) doesn't matter.
func _is_wild(fltX: float, fltZ: float) -> bool:
	var vc2iAt: Vector2i = Vector2i(floori(fltX / objLayout.fltCell), floori(fltZ / objLayout.fltCell))
	objMutex.lock()
	var intKnown: int = dicWild.get(vc2iAt, -1)
	objMutex.unlock()
	if intKnown >= 0:
		return intKnown == 1
	var bolWild: bool = true
	for intZ: int in range(-2, 3):
		for intX: int in range(-2, 3):
			bolWild = bolWild and not objLayout.cell_builds(vc2iAt + Vector2i(intX, intZ))
	objMutex.lock()
	dicWild[vc2iAt] = 1 if bolWild else 0
	objMutex.unlock()
	return bolWild


## A route's service station, or null.
func station_of(objRoute: CityHighways.Route) -> Station:
	if objRoute == null or objRoute.fltStation < 0.0:
		return null
	var objOut: Station = Station.new()
	objOut.objRoute = objRoute
	var vc2N: Vector2 = objRoute.right_at(objRoute.fltStation) * objRoute.fltStationSide
	var vc2At: Vector2 = objRoute.point_at(objRoute.fltStation) + vc2N * FLT_FORECOURT_OUT
	objOut.fltX = float(objRoute.vc2iFrame.x) * objLayout.fltCell + vc2At.x
	objOut.fltZ = float(objRoute.vc2iFrame.y) * objLayout.fltCell + vc2At.y
	objOut.vc2Front = -vc2N
	objOut.vc2Along = Vector2(objOut.vc2Front.y, -objOut.vc2Front.x)
	return objOut


## The service stations whose middle is inside a box, world metres.
func stations_in(fltX0: float, fltZ0: float, fltX1: float, fltZ1: float) -> Array[Station]:
	var arrOut: Array[Station] = []
	if resSettings.fltServiceStations <= 0.0 or not objLayout.objHighways.enabled():
		return arrOut
	for objRoute: CityHighways.Route in objLayout.objHighways.routes_in(fltX0, fltZ0, fltX1, fltZ1):
		var objStation: Station = station_of(objRoute)
		if objStation != null and objStation.fltX >= fltX0 and objStation.fltX <= fltX1 and objStation.fltZ >= fltZ0 and objStation.fltZ <= fltZ1:
			arrOut.append(objStation)
	return arrOut


# ---------------------------------------------------------------- mountain roads

func _village(intGx: int, intGz: int) -> Variant:
	var resPreset: CityRegionPreset = objLayout.objRegion.resPreset
	return CityVillages.village_at(objLayout.objRegion, intVillageSeed, intGx, intGz, resPreset.fltVillageSpacing, maxf(resPreset.fltVillageSize, 60.0))


## The villages no further than this from a spot, nearest first: world x, world z, and the angle of the main lane.
func villages_near(fltX: float, fltZ: float, fltFar: float) -> Array[Vector3]:
	var arrOut: Array[Vector3] = []
	var fltSpacing: float = objLayout.objRegion.resPreset.fltVillageSpacing
	if fltSpacing <= 0.0:
		return arrOut
	for intGz: int in range(floori((fltZ - fltFar) / fltSpacing), floori((fltZ + fltFar) / fltSpacing) + 1):
		for intGx: int in range(floori((fltX - fltFar) / fltSpacing), floori((fltX + fltFar) / fltSpacing) + 1):
			var varVillage: Variant = _village(intGx, intGz)
			if varVillage != null and Vector2((varVillage as Vector3).x - fltX, (varVillage as Vector3).y - fltZ).length() <= fltFar:
				arrOut.append(varVillage)
	arrOut.sort_custom(func(vc3A: Vector3, vc3B: Vector3) -> bool:
		return Vector2(vc3A.x - fltX, vc3A.y - fltZ).length_squared() < Vector2(vc3B.x - fltX, vc3B.y - fltZ).length_squared())
	return arrOut


## The mountain roads that come into a box, world metres.
func lanes_in(fltX0: float, fltZ0: float, fltX1: float, fltZ1: float) -> Array[Lane]:
	var arrOut: Array[Lane] = []
	if resSettings.fltMountainRoads <= 0.0 or not _by_mountains((fltX0 + fltX1) * 0.5, (fltZ0 + fltZ1) * 0.5):
		return arrOut
	var arrAll: Array[Lane] = []
	for objStation: Station in stations_in(fltX0 - FLT_LANE_REACH, fltZ0 - FLT_LANE_REACH, fltX1 + FLT_LANE_REACH, fltZ1 + FLT_LANE_REACH):
		arrAll.append(lane_of_station(objStation))
	var fltSpacing: float = objLayout.objRegion.resPreset.fltVillageSpacing
	if fltSpacing > 0.0:
		for intGz: int in range(floori((fltZ0 - FLT_LANE_REACH) / fltSpacing), floori((fltZ1 + FLT_LANE_REACH) / fltSpacing) + 1):
			for intGx: int in range(floori((fltX0 - FLT_LANE_REACH) / fltSpacing), floori((fltX1 + FLT_LANE_REACH) / fltSpacing) + 1):
				arrAll.append(lane_of_village(intGx, intGz))
	for objLane: Lane in arrAll:
		if objLane != null and objLane.rctBox.grow(70.0).intersects(Rect2(fltX0 - objLane.fltBaseX, fltZ0 - objLane.fltBaseZ, fltX1 - fltX0, fltZ1 - fltZ0)):
			arrOut.append(objLane)
	return arrOut


## True if there may be mountains within a road's reach (they lie in one compass direction, so
## looking that far each way finds them).
func _by_mountains(fltX: float, fltZ: float) -> bool:
	for vc2Off: Vector2 in [Vector2.ZERO, Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		if objLayout.objRegion.mountain_height(fltX + vc2Off.x * (FLT_LANE_REACH + 1000.0), fltZ + vc2Off.y * (FLT_LANE_REACH + 1000.0)) > 0.0:
			return true
	return false


## The mountain road from a service station's back, or null.
func lane_of_station(objStation: Station) -> Lane:
	var vc2Out: Vector2 = -objStation.vc2Front
	return _lane("s %s" % objStation.objRoute.strKey, CitySettings.hash_ints([objStation.objRoute.intId, 82]),
		objStation.fltX + vc2Out.x * (VC2_FORECOURT.y * 0.5 - 1.0), objStation.fltZ + vc2Out.y * (VC2_FORECOURT.y * 0.5 - 1.0), vc2Out, true)


## The mountain road from the village of a grid square, or null (also if it has no village).
func lane_of_village(intGx: int, intGz: int) -> Lane:
	var varVillage: Variant = _village(intGx, intGz)
	if varVillage == null:
		return null
	var vc3V: Vector3 = varVillage
	# From the end of its main lane that points further up.
	var intV: int = CitySettings.hash_ints([intVillageSeed, 501, intGx, intGz])
	var fltOut: float = CityVillages.main_lane_reach(intV, maxf(objLayout.objRegion.resPreset.fltVillageSize, 60.0))
	var vc2Main: Vector2 = Vector2(cos(vc3V.z), sin(vc3V.z))
	var objRegion: CityRegion = objLayout.objRegion
	if objRegion.mountain_height(vc3V.x + vc2Main.x * 1500.0, vc3V.y + vc2Main.y * 1500.0) < objRegion.mountain_height(vc3V.x - vc2Main.x * 1500.0, vc3V.y - vc2Main.y * 1500.0):
		vc2Main = -vc2Main
	return _lane("v %d,%d" % [intGx, intGz], CitySettings.hash_ints([intSeed, 83, intGx, intGz]),
		vc3V.x + vc2Main.x * (fltOut - 1.0), vc3V.y + vc2Main.y * (fltOut - 1.0), vc2Main, false)


## A kept road, looked for the first time it is asked for.
func _lane(strKey: String, intMine: int, fltX: float, fltZ: float, vc2Way: Vector2, bolStation: bool) -> Lane:
	if CitySettings.rand01([intMine, 1]) >= resSettings.fltMountainRoads:
		return null
	objMutex.lock()
	var bolKnown: bool = dicLanes.has(strKey)
	var objKnown: Lane = dicLanes.get(strKey)
	objMutex.unlock()
	if bolKnown:
		return objKnown
	objSearchMutex.lock()
	objMutex.lock()
	bolKnown = dicLanes.has(strKey)
	objKnown = dicLanes.get(strKey)
	objMutex.unlock()
	if not bolKnown:
		objKnown = _make_lane(intMine, fltX, fltZ, vc2Way, bolStation)
		objMutex.lock()
		dicLanes[strKey] = objKnown
		objMutex.unlock()
	objSearchMutex.unlock()
	return objKnown


func _make_lane(intMine: int, fltX: float, fltZ: float, vc2Way: Vector2, bolStation: bool) -> Lane:
	var objRegion: CityRegion = objLayout.objRegion
	# Spots for the lone place: level enough, up in the foothills or mountains, the higher the
	# better, ahead of the road's start.
	var arrSpots: Array = []
	for intI: int in range(24):
		var vc2At: Vector2 = vc2Way.rotated((CitySettings.rand01([intMine, 10, intI]) - 0.5) * 2.6) \
			* lerpf(FLT_NEAREST, FLT_FARTHEST, CitySettings.rand01([intMine, 11, intI]))
		var fltRise: float = objRegion.mountain_height(fltX + vc2At.x, fltZ + vc2At.y)
		if fltRise < CityTerrainType.FLT_FOOTHILLS_FROM or not _level_spot(fltX + vc2At.x, fltZ + vc2At.y):
			continue
		arrSpots.append([-minf(fltRise, 600.0) / 600.0 - 0.6 * CitySettings.rand01([intMine, 12, intI]), vc2At, fltRise])
	if arrSpots.is_empty():
		return null
	arrSpots.sort_custom(func(arrA: Array, arrB: Array) -> bool: return float(arrA[0]) < float(arrB[0]))
	for intI: int in range(mini(arrSpots.size(), 3)):
		var vc2To: Vector2 = arrSpots[intI][1]
		var pckWay: PackedVector2Array = _find_way(fltX, fltZ, vc2Way * 60.0, vc2To)
		if pckWay.is_empty():
			continue
		pckWay.insert(0, Vector2.ZERO)
		pckWay = CityHighways._even(CityHighways._blur(CityHighways._even(pckWay, 16.0), 2.5), 16.0)
		if not _way_clear(fltX, fltZ, pckWay):
			continue
		var objLane: Lane = Lane.new()
		objLane.intSeed = intMine
		objLane.fltBaseX = fltX
		objLane.fltBaseZ = fltZ
		objLane.pckLine = pckWay
		objLane.rctBox = CityHighwayStreets.box(pckWay)
		objLane.bolCottages = bolStation
		# Masts and observatories belong high up, farms low down.
		var fltRoll: float = CitySettings.rand01([intMine, 2])
		if float(arrSpots[intI][2]) > 200.0:
			objLane.intEnd = End.OBSERVATORY if fltRoll < 0.3 else (End.MAST if fltRoll < 0.6 else (End.CHAPEL if fltRoll < 0.75 else End.CABIN))
		else:
			objLane.intEnd = End.FARM if fltRoll < 0.45 else (End.CABIN if fltRoll < 0.7 else (End.CHAPEL if fltRoll < 0.85 else End.MAST))
		objLane.strName = "Road to the %s" % STR_END_NAMES[objLane.intEnd].to_lower()
		return objLane
	return null


func _level_spot(fltX: float, fltZ: float) -> bool:
	var fltMid: float = CityGen.natural_height(fltX, fltZ)
	for vc2Off: Vector2 in [Vector2.ZERO, Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var fltPx: float = fltX + vc2Off.x * 30.0
		var fltPz: float = fltZ + vc2Off.y * 30.0
		if not is_open(fltPx, fltPz) or absf(CityGen.natural_height(fltPx, fltPz) - fltMid) > 4.5:
			return false
	return true


func _way_clear(fltX: float, fltZ: float, pckWay: PackedVector2Array) -> bool:
	for vc2P: Vector2 in pckWay:
		if not is_open(fltX + vc2P.x, fltZ + vc2P.y):
			return false
	return true


## The gentlest short way from vc2From to vc2To (metres from world fltX, fltZ): A* over a grid
## of spots FLT_GRID apart. Empty if there is none.
func _find_way(fltX: float, fltZ: float, vc2From: Vector2, vc2To: Vector2) -> PackedVector2Array:
	var vc2Low: Vector2 = vc2From.min(vc2To) - Vector2.ONE * FLT_MARGIN
	var vc2High: Vector2 = vc2From.max(vc2To) + Vector2.ONE * FLT_MARGIN
	var intW: int = ceili((vc2High.x - vc2Low.x) / FLT_GRID) + 1
	var intH: int = ceili((vc2High.y - vc2Low.y) / FLT_GRID) + 1
	var intAll: int = intW * intH
	# 0: not looked at yet, 1: free, 2: not here.
	var pckState: PackedByteArray = PackedByteArray()
	pckState.resize(intAll)
	_block(pckState, intW, intH, fltX + vc2Low.x, fltZ + vc2Low.y)
	var pckHeight: PackedFloat32Array = PackedFloat32Array()
	pckHeight.resize(intAll)
	var pckCost: PackedFloat32Array = PackedFloat32Array()
	pckCost.resize(intAll)
	pckCost.fill(INF)
	var pckFrom: PackedInt32Array = PackedInt32Array()
	pckFrom.resize(intAll)
	pckFrom.fill(-1)
	var vc2iStart: Vector2i = Vector2i(((vc2From - vc2Low) / FLT_GRID).round())
	var vc2iGoal: Vector2i = Vector2i(((vc2To - vc2Low) / FLT_GRID).round())
	var intStart: int = vc2iStart.y * intW + vc2iStart.x
	var intGoal: int = vc2iGoal.y * intW + vc2iGoal.x
	# The spots to try next, a heap with the least [cost so far + the straight way on] on top.
	var arrHeap: Array[Vector2] = []
	for intEnd: int in [intStart, intGoal]:
		if not _free(pckState, pckHeight, intEnd, intW, fltX + vc2Low.x, fltZ + vc2Low.y):
			return PackedVector2Array()
	pckCost[intStart] = 0.0
	_push(arrHeap, Vector2(0.0, float(intStart)))
	while not arrHeap.is_empty():
		var intAt: int = int(_pop(arrHeap).y)
		if intAt == intGoal:
			break
		if pckState[intAt] == 3:
			continue # Done already, by a cheaper way.
		pckState[intAt] = 3
		var intAx: int = intAt % intW
		@warning_ignore("integer_division")
		var intAz: int = intAt / intW
		# The way it came here.
		var vc2Came: Vector2 = vc2From.normalized()
		if pckFrom[intAt] >= 0:
			@warning_ignore("integer_division")
			vc2Came = Vector2(float(intAx - pckFrom[intAt] % intW), float(intAz - pckFrom[intAt] / intW)).normalized()
		for vc2iStep: Vector2i in ARR_STEPS:
			var intNx: int = intAx + vc2iStep.x
			var intNz: int = intAz + vc2iStep.y
			if intNx < 0 or intNz < 0 or intNx >= intW or intNz >= intH:
				continue
			var intTo: int = intNz * intW + intNx
			if pckState[intTo] == 3 or not _free(pckState, pckHeight, intTo, intW, fltX + vc2Low.x, fltZ + vc2Low.y):
				continue
			var fltTurn: float = 1.0 - vc2Came.dot(Vector2(vc2iStep).normalized())
			if fltTurn > FLT_TURN_MOST:
				continue
			var fltLong: float = Vector2(vc2iStep).length() * FLT_GRID
			var fltGrade: float = absf(pckHeight[intTo] - pckHeight[intAt]) / fltLong
			if fltGrade > FLT_GRADE_MOST:
				continue
			var fltCost: float = pckCost[intAt] + fltLong * (1.0 + FLT_GRADE_COST * maxf(fltGrade - FLT_GRADE_EASY, 0.0)) + FLT_TURN_COST * fltTurn
			if fltCost < pckCost[intTo] - 0.01:
				pckCost[intTo] = fltCost
				pckFrom[intTo] = intAt
				_push(arrHeap, Vector2(fltCost + Vector2(vc2iGoal - Vector2i(intNx, intNz)).length() * FLT_GRID, float(intTo)))
	if pckFrom[intGoal] < 0:
		return PackedVector2Array()
	var pckOut: PackedVector2Array = PackedVector2Array()
	var intStep: int = intGoal
	while intStep >= 0:
		@warning_ignore("integer_division")
		pckOut.append(vc2Low + Vector2(float(intStep % intW), float(intStep / intW)) * FLT_GRID)
		intStep = pckFrom[intStep]
	pckOut.reverse()
	pckOut[0] = vc2From
	pckOut[pckOut.size() - 1] = vc2To
	return pckOut


## True if the road may pass a grid spot (looked at once), noting its height.
func _free(pckState: PackedByteArray, pckHeight: PackedFloat32Array, intAt: int, intW: int, fltX: float, fltZ: float) -> bool:
	if pckState[intAt] == 0:
		var fltPx: float = fltX + float(intAt % intW) * FLT_GRID
		@warning_ignore("integer_division")
		var fltPz: float = fltZ + float(intAt / intW) * FLT_GRID
		pckState[intAt] = 1 if is_open(fltPx, fltPz) else 2
		if pckState[intAt] == 1:
			pckHeight[intAt] = CityGen.natural_height(fltPx, fltPz)
	return pckState[intAt] != 2


## Marks the grid spots too near highways, interchanges and villages (the grid starts at world
## fltX, fltZ). The road's own start is just clear of its village's and highway's.
func _block(pckState: PackedByteArray, intW: int, intH: int, fltX: float, fltZ: float) -> void:
	var fltX1: float = fltX + float(intW) * FLT_GRID
	var fltZ1: float = fltZ + float(intH) * FLT_GRID
	for objRoute: CityHighways.Route in objLayout.routes_in(fltX - 500.0, fltZ - 500.0, fltX1 + 500.0, fltZ1 + 500.0):
		var vc2Shift: Vector2 = Vector2(float(objRoute.vc2iFrame.x) * objLayout.fltCell - fltX, float(objRoute.vc2iFrame.y) * objLayout.fltCell - fltZ)
		for vc2P: Vector2 in objRoute.pckFine:
			_block_disc(pckState, intW, intH, vc2P + vc2Shift, FLT_HIGHWAY_CLEAR)
		for vc2P: Vector2 in [objRoute.pckFine[0], objRoute.pckFine[objRoute.pckFine.size() - 1]]:
			_block_disc(pckState, intW, intH, vc2P + vc2Shift, FLT_INTERCHANGE_CLEAR)
	var fltSpacing: float = objLayout.objRegion.resPreset.fltVillageSpacing
	if fltSpacing <= 0.0:
		return
	for intGz: int in range(floori((fltZ - 400.0) / fltSpacing), floori((fltZ1 + 400.0) / fltSpacing) + 1):
		for intGx: int in range(floori((fltX - 400.0) / fltSpacing), floori((fltX1 + 400.0) / fltSpacing) + 1):
			var varVillage: Variant = _village(intGx, intGz)
			if varVillage != null:
				var vc3V: Vector3 = varVillage
				var fltOut: float = CityVillages.main_lane_reach(CitySettings.hash_ints([intVillageSeed, 501, intGx, intGz]), maxf(objLayout.objRegion.resPreset.fltVillageSize, 60.0))
				_block_disc(pckState, intW, intH, Vector2(vc3V.x - fltX, vc3V.y - fltZ), fltOut)


static func _block_disc(pckState: PackedByteArray, intW: int, intH: int, vc2At: Vector2, fltR: float) -> void:
	for intZ: int in range(maxi(ceili((vc2At.y - fltR) / FLT_GRID), 0), mini(floori((vc2At.y + fltR) / FLT_GRID), intH - 1) + 1):
		for intX: int in range(maxi(ceili((vc2At.x - fltR) / FLT_GRID), 0), mini(floori((vc2At.x + fltR) / FLT_GRID), intW - 1) + 1):
			if Vector2(float(intX), float(intZ)).distance_to(vc2At / FLT_GRID) * FLT_GRID <= fltR:
				pckState[intZ * intW + intX] = 2


static func _push(arrHeap: Array[Vector2], vc2Item: Vector2) -> void:
	arrHeap.append(vc2Item)
	var intAt: int = arrHeap.size() - 1
	while intAt > 0:
		var intUp: int = (intAt - 1) >> 1
		if arrHeap[intUp].x <= vc2Item.x:
			break
		arrHeap[intAt] = arrHeap[intUp]
		intAt = intUp
	arrHeap[intAt] = vc2Item


static func _pop(arrHeap: Array[Vector2]) -> Vector2:
	var vc2Out: Vector2 = arrHeap[0]
	var vc2Last: Vector2 = arrHeap.pop_back()
	var intCount: int = arrHeap.size()
	if intCount == 0:
		return vc2Out
	var intAt: int = 0
	while true:
		var intDown: int = intAt * 2 + 1
		if intDown >= intCount:
			break
		if intDown + 1 < intCount and arrHeap[intDown + 1].x < arrHeap[intDown].x:
			intDown += 1
		if arrHeap[intDown].x >= vc2Last.x:
			break
		arrHeap[intAt] = arrHeap[intDown]
		intAt = intDown
	arrHeap[intAt] = vc2Last
	return vc2Out
