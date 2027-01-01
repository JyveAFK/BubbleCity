class_name CityLongWay
extends RefCounted
## The way to somewhere out in the desert, or back from there: along the highways from set of ramps to set of ramps, by the service
## stations, and up the dirt tracks to the homesteads (CityDesert). CityWaypoint asks for it where CityRoute, which only knows streets,
## has no answer. In the city it goes by the streets to the ramps (cbStreets).
##
## Lays out the highways on the way, which takes seconds the first time: for a worker thread. Points are in metres from (fltBaseX, fltBaseZ).

## No further than this, metres.
const FLT_FAR: float = 40000.0
## Highways this far to the side of the straight line are looked at.
const FLT_ASIDE: float = 5000.0
## On a highway, or by a station or a track, if this close to it.
const FLT_ON_HIGHWAY: float = 40.0
const FLT_ON_TRACK: float = 90.0
## Off the roads to a set of ramps: no further than this, and it counts for this many times as long.
const FLT_TO_RAMPS: float = 6000.0
const FLT_OFF_ROAD: float = 2.0
## By the streets to the ramps, if they are this close.
const FLT_STREETS: float = 3500.0
## The end of a track is joined to what it goes to if that is this close: another homestead's yard, a station, or a road.
const FLT_JOIN_FARM: float = 60.0
const FLT_JOIN_STATION: float = 320.0
## Or a country road.
const FLT_JOIN_ROAD: float = 30.0
const FLT_STEP: float = 60.0

var objLayout: CityLayout
var fltBaseX: float = 0.0
var fltBaseZ: float = 0.0
## Streets between two world spots: (from x, from z, to x, to z) -> PackedVector2Array in world metres less the base, or empty.
var cbStreets: Callable
var objStar: AStar2D = AStar2D.new()
## The points at a set of ramps, at a station, and of the tracks.
var arrRamps: Array[int] = []
var arrStations: Array[int] = []
var arrTracks: Array[int] = []
var arrDecks: Array[int] = []


func _init(objLayoutIn: CityLayout, cbStreetsIn: Callable) -> void:
	objLayout = objLayoutIn
	cbStreets = cbStreetsIn


## True if the way between two spots is one for this, not for CityRoute.
static func is_for(objLayoutOf: CityLayout, fltFromX: float, fltFromZ: float, fltToX: float, fltToZ: float) -> bool:
	return (CityDesert.is_desert(objLayoutOf.objRegion, fltFromX, fltFromZ) or CityDesert.is_desert(objLayoutOf.objRegion, fltToX, fltToZ)) \
		and Vector2(fltToX - fltFromX, fltToZ - fltFromZ).length() < FLT_FAR


## The way from one world spot to the other, or empty if there is none.
func find(fltFromX: float, fltFromZ: float, fltToX: float, fltToZ: float) -> PackedVector2Array:
	fltBaseX = fltFromX
	fltBaseZ = fltFromZ
	var vc2To: Vector2 = Vector2(fltToX - fltFromX, fltToZ - fltFromZ)
	_add_highways(vc2To)
	for vc2End: Vector2 in [Vector2.ZERO, vc2To]:
		if CityDesert.is_desert(objLayout.objRegion, fltBaseX + vc2End.x, fltBaseZ + vc2End.y):
			_add_tracks(vc2End)
	var intFrom: int = _add(Vector2.ZERO)
	var intTo: int = _add(vc2To)
	_join_end(intFrom)
	_join_end(intTo)
	var pckIds: PackedInt64Array = objStar.get_id_path(intFrom, intTo)
	if pckIds.size() < 2:
		return PackedVector2Array()
	var pckOut: PackedVector2Array = PackedVector2Array()
	for intI: int in range(pckIds.size()):
		var vc2P: Vector2 = objStar.get_point_position(pckIds[intI])
		if intI > 0 and (intI == 1 or intI == pckIds.size() - 1):
			pckOut.append_array(_streets(objStar.get_point_position(pckIds[intI - 1]), vc2P))
		pckOut.append(vc2P)
	return pckOut


## By the streets from one spot to the other, if it is some way and there is a way.
func _streets(vc2A: Vector2, vc2B: Vector2) -> PackedVector2Array:
	if vc2A.distance_to(vc2B) < FLT_ON_TRACK * 2.0 or vc2A.distance_to(vc2B) > FLT_STREETS or not cbStreets.is_valid():
		return PackedVector2Array()
	for vc2P: Vector2 in [vc2A, vc2B]:
		if not objLayout.cell_builds(objLayout.cell_at(fltBaseX + vc2P.x, fltBaseZ + vc2P.y)):
			return PackedVector2Array()
	return cbStreets.call(fltBaseX + vc2A.x, fltBaseZ + vc2A.y, fltBaseX + vc2B.x, fltBaseZ + vc2B.y)


func _add(vc2P: Vector2) -> int:
	var intNew: int = objStar.get_point_count()
	objStar.add_point(intNew, vc2P)
	return intNew


func _add_highways(vc2To: Vector2) -> void:
	var vc2Low: Vector2 = vc2To.min(Vector2.ZERO) - Vector2.ONE * FLT_ASIDE
	var vc2High: Vector2 = vc2To.max(Vector2.ZERO) + Vector2.ONE * FLT_ASIDE
	var dicCorners: Dictionary[String, int] = {}
	for objRoute: CityHighways.Route in objLayout.objHighways.routes_in(fltBaseX + vc2Low.x, fltBaseZ + vc2Low.y, fltBaseX + vc2High.x, fltBaseZ + vc2High.y):
		var vc2Shift: Vector2 = Vector2(float(objRoute.vc2iFrame.x) * objLayout.fltCell - fltBaseX, float(objRoute.vc2iFrame.y) * objLayout.fltCell - fltBaseZ)
		# A point every so often, one at each set of ramps, and one at either end that it shares with the others there.
		var arrAt: Array[float] = []
		for intI: int in range(1, ceili(objRoute.fltLength / FLT_STEP)):
			arrAt.append(float(intI) * FLT_STEP)
		for fltS: float in objRoute.pckRamps:
			arrAt.append(fltS)
		arrAt.sort()
		var intLast: int = _corner(dicCorners, objRoute.arrStart, objRoute.point_at(0.0) + vc2Shift)
		for fltS: float in arrAt:
			if fltS <= 0.0 or fltS >= objRoute.fltLength:
				continue
			var intNew: int = _add(objRoute.point_at(fltS) + vc2Shift)
			arrDecks.append(intNew)
			objStar.connect_points(intLast, intNew)
			intLast = intNew
			if objRoute.pckRamps.has(fltS):
				arrRamps.append(intNew)
				if fltS == objRoute.fltStation:
					_add_station(objRoute, intNew)
		objStar.connect_points(intLast, _corner(dicCorners, objRoute.arrEnd, objRoute.point_at(objRoute.fltLength) + vc2Shift))


func _corner(dicCorners: Dictionary[String, int], arrIds: Array[Vector2i], vc2At: Vector2) -> int:
	var strKey: String = CityHighways._key3(arrIds)
	if not dicCorners.has(strKey):
		dicCorners[strKey] = _add(vc2At)
	return dicCorners[strKey]


func _add_station(objRoute: CityHighways.Route, intRamp: int) -> void:
	var objStation: CityCountry.Station = objLayout.objCountry.station_of(objRoute)
	if objStation == null:
		return
	var intNew: int = _add(Vector2(objStation.fltX - fltBaseX, objStation.fltZ - fltBaseZ))
	arrStations.append(intNew)
	objStar.connect_points(intRamp, intNew)


## The tracks round one end, and the country roads they may come out on, each joined to where it goes.
func _add_tracks(vc2End: Vector2) -> void:
	var fltFar: float = CityCountryRoads.FLT_FAR_TRACK
	var fltX: float = fltBaseX + vc2End.x
	var fltZ: float = fltBaseZ + vc2End.y
	var objRoads: CityCountryRoads = objLayout.objCountry.objRoads
	# The first and the last point of each.
	var arrLasts: Array[int] = []
	var arrFirsts: Array[int] = []
	var arrRoads: Array[int] = []
	for objWay: CityCountryRoads.Way in objRoads.ways_in(fltX, fltZ, fltX, fltZ, fltFar):
		var vc2iEnds: Vector2i = _add_line(objWay, arrRoads)
		arrLasts.append(vc2iEnds.x)
		arrLasts.append(vc2iEnds.y)
	arrTracks.append_array(arrRoads)
	for objWay: CityCountryRoads.Way in objRoads.tracks_in(fltX, fltZ, fltX, fltZ, fltFar):
		var vc2iEnds: Vector2i = _add_line(objWay, arrTracks)
		arrFirsts.append(vc2iEnds.x)
		arrLasts.append(vc2iEnds.y)
	for intLast: int in arrLasts:
		var vc2At: Vector2 = objStar.get_point_position(intLast)
		# A country road's own points are no way on from its end.
		var arrOthers: Array[int] = arrRoads.filter(func(intId: int) -> bool: return not objStar.are_points_connected(intId, intLast) and intId != intLast)
		for intTo: int in [_nearest(arrFirsts, vc2At, FLT_JOIN_FARM), _nearest(arrStations, vc2At, FLT_JOIN_STATION), _nearest(arrOthers, vc2At, FLT_JOIN_ROAD)]:
			if intTo >= 0 and intTo != intLast:
				objStar.connect_points(intLast, intTo)


## Adds a track or a road, its points to arrTo as well. Returns its first and last point.
func _add_line(objWay: CityCountryRoads.Way, arrTo: Array[int]) -> Vector2i:
	var vc2Shift: Vector2 = Vector2(objWay.fltBaseX - fltBaseX, objWay.fltBaseZ - fltBaseZ)
	var vc2iOut: Vector2i = Vector2i(-1, -1)
	for intI: int in range(objWay.pckLine.size()):
		if intI % 2 == 1 and intI < objWay.pckLine.size() - 1:
			continue
		var intNew: int = _add(objWay.pckLine[intI] + vc2Shift)
		arrTo.append(intNew)
		if vc2iOut.x < 0:
			vc2iOut.x = intNew
		else:
			objStar.connect_points(vc2iOut.y, intNew)
		vc2iOut.y = intNew
	return vc2iOut


## The nearest of some points no further than fltFar, or -1.
func _nearest(arrOf: Array[int], vc2At: Vector2, fltFar: float) -> int:
	var intBest: int = -1
	var fltBest: float = fltFar
	for intId: int in arrOf:
		var fltD: float = objStar.get_point_position(intId).distance_to(vc2At)
		if fltD < fltBest:
			fltBest = fltD
			intBest = intId
	return intBest


## Joins where you are, or are going, to the highway it is on, to the track or station beside it, or else to the nearest sets of ramps.
func _join_end(intEnd: int) -> void:
	var vc2At: Vector2 = objStar.get_point_position(intEnd)
	var bolJoined: bool = false
	for arrTry: Array in [[arrDecks, FLT_ON_HIGHWAY], [arrTracks, FLT_ON_TRACK], [arrStations, FLT_ON_TRACK]]:
		var arrOf: Array[int] = arrTry[0]
		var intTo: int = _nearest(arrOf, vc2At, float(arrTry[1]))
		if intTo >= 0:
			objStar.connect_points(intEnd, intTo)
			bolJoined = true
	if bolJoined:
		return
	var arrNear: Array[int] = arrRamps + arrTracks
	arrNear.sort_custom(func(intA: int, intB: int) -> bool: return objStar.get_point_position(intA).distance_to(vc2At) < objStar.get_point_position(intB).distance_to(vc2At))
	# The way into this point counts for more: AStar2D weighs a point, not the line to it.
	objStar.set_point_weight_scale(intEnd, FLT_OFF_ROAD)
	for intI: int in range(mini(arrNear.size(), 6)):
		if objStar.get_point_position(arrNear[intI]).distance_to(vc2At) < FLT_TO_RAMPS:
			objStar.connect_points(intEnd, arrNear[intI])
