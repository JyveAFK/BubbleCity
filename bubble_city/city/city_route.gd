class_name CityRoute
extends RefCounted
## Finds the way along the streets between two spots (M6): the roads of the districts it is
## given, cut where they meet, searched with AStar2D. Streets, avenues, bridges and alleys (a
## last resort); not the raised highways. Safe on a worker thread, as it only reads the layouts.
##
## Works in metres from the first district's square corner, so it is exact anywhere.

## Ends and crossings this close are one spot, and a road's end this close to another road
## meets it, metres.
const FLT_JOIN: float = 1.5
const FLT_MEET: float = 4.0
## Roads are looked up in squares this size, metres.
const FLT_BUCKET: float = 60.0
## Alleys count as this many times their length.
const FLT_ALLEY_COST: float = 3.0

## The roads the news has closed are left out (some only to a car), and in a car the jammed ones count as longer. Left
## empty: as they are now.
var objNews: RoadState = null
var bolCar: bool = false
## A lockdown's barriers are lifted for you (CourierTrinkets.opens_lockdown).
var bolPasses: bool = false
## Off: the alleys are left out (for traffic, TrafficGraph).
var bolAlleys: bool = true
## On: the lanes of the villages out in the country and the roads between them as well. Not the single-track roads up the mountains.
var bolVillages: bool = false
## On: with no way all the way, the one to the spot nearest to the end that can be reached.
var bolPartial: bool = false
var fltBaseX: float = 0.0
var fltBaseZ: float = 0.0
## Each road piece: [Vector2 start, Vector2 end, cost per metre, its CityCellData.Road, the district's
## CityCellData].
var arrPieces: Array = []
## The middles of the village lanes among them.
var dicLaneMiddles: Dictionary[Vector2i, bool] = {}
var dicBuckets: Dictionary[Vector2i, PackedInt32Array] = {}
## Distances along each piece where something meets it.
var arrCuts: Array[PackedFloat32Array] = []
var objStar: AStar2D = AStar2D.new()
var dicPoints: Dictionary[Vector2i, PackedInt64Array] = {}


## The way from world (fltFromX, fltFromZ) to (fltToX, fltToZ) along the roads of arrCells, as
## points in metres from (fltBaseX, fltBaseZ), starting and ending on the roads nearest the two
## spots. Empty if there is none.
func find(arrCells: Array[CityCellData], fltFromX: float, fltFromZ: float, fltToX: float, fltToZ: float) -> PackedVector2Array:
	if arrCells.is_empty():
		return PackedVector2Array()
	if objNews == null:
		objNews = RoadState.current()
	fltBaseX = arrCells[0].fltOriginX
	fltBaseZ = arrCells[0].fltOriginZ
	for objData: CityCellData in arrCells:
		_add_cell(objData)
	for intI: int in range(arrPieces.size()):
		_cut_piece(intI)
	var intFrom: int = _nearest(Vector2(fltFromX - fltBaseX, fltFromZ - fltBaseZ))
	var intTo: int = _nearest(Vector2(fltToX - fltBaseX, fltToZ - fltBaseZ))
	if intFrom < 0 or intTo < 0:
		return PackedVector2Array()
	var vc2From: Vector2 = _on_piece(intFrom, Vector2(fltFromX - fltBaseX, fltFromZ - fltBaseZ))
	var vc2To: Vector2 = _on_piece(intTo, Vector2(fltToX - fltBaseX, fltToZ - fltBaseZ))
	arrCuts[intFrom].append((arrPieces[intFrom][0] as Vector2).distance_to(vc2From))
	arrCuts[intTo].append((arrPieces[intTo][0] as Vector2).distance_to(vc2To))
	for intI: int in range(arrPieces.size()):
		_connect_piece(intI)
	return objStar.get_point_path(_point(vc2From), _point(vc2To), bolPartial)


func _add_cell(objData: CityCellData) -> void:
	var vc2Shift: Vector2 = Vector2(objData.fltOriginX - fltBaseX, objData.fltOriginZ - fltBaseZ)
	var arrRoads: Array[CityCellData.Road] = objData.arrRoads
	if bolVillages and not objData.arrVillageRoads.is_empty():
		arrRoads = arrRoads + _village_lanes(objData, vc2Shift)
	for objRoad: CityCellData.Road in arrRoads:
		if objRoad.bolOneWay or objRoad.length() < 0.5:
			continue
		if not bolAlleys and objRoad.intClass == CityCellData.RoadClass.ALLEY:
			continue
		var intIndex: int = arrPieces.size()
		var vc2A: Vector2 = objRoad.vc2A + vc2Shift
		var vc2B: Vector2 = objRoad.vc2B + vc2Shift
		arrPieces.append([vc2A, vc2B, FLT_ALLEY_COST if objRoad.intClass == CityCellData.RoadClass.ALLEY else 1.0, objRoad, objData])
		arrCuts.append(PackedFloat32Array([0.0, vc2A.distance_to(vc2B)]))
		# Every square the piece passes: stepped along finely enough to miss none by much, and
		# looked up with the squares round it.
		var intSteps: int = maxi(1, ceili(vc2A.distance_to(vc2B) / (FLT_BUCKET * 0.5)))
		for intS: int in range(intSteps + 1):
			var vc2iKey: Vector2i = _bucket(vc2A.lerp(vc2B, float(intS) / float(intSteps)))
			var pckIn: PackedInt32Array = dicBuckets.get(vc2iKey, PackedInt32Array())
			if not pckIn.has(intIndex):
				pckIn.append(intIndex)
				dicBuckets[vc2iKey] = pckIn


## The lanes and roads out in the country that two cars can pass each other on. Each is whole in every district it reaches, so the
## ones that came with another are left out.
func _village_lanes(objData: CityCellData, vc2Shift: Vector2) -> Array[CityCellData.Road]:
	var arrOut: Array[CityCellData.Road] = []
	for objRoad: CityCellData.Road in objData.arrVillageRoads:
		if not objRoad.bolThrough:
			continue
		var vc2iMiddle: Vector2i = Vector2i(((objRoad.vc2A + objRoad.vc2B) * 0.5 + vc2Shift).round())
		var bolNew: bool = true
		for intZ: int in range(-1, 2):
			for intX: int in range(-1, 2):
				bolNew = bolNew and not dicLaneMiddles.has(vc2iMiddle + Vector2i(intX, intZ))
		if bolNew:
			dicLaneMiddles[vc2iMiddle] = true
			arrOut.append(objRoad)
	return arrOut


static func _bucket(vc2P: Vector2) -> Vector2i:
	return Vector2i(floori(vc2P.x / FLT_BUCKET), floori(vc2P.y / FLT_BUCKET))


## The pieces in the squares round a spot.
func _near(vc2P: Vector2, intReach: int = 1) -> Dictionary[int, bool]:
	var dicOut: Dictionary[int, bool] = {}
	var vc2iAt: Vector2i = _bucket(vc2P)
	for intZ: int in range(-intReach, intReach + 1):
		for intX: int in range(-intReach, intReach + 1):
			for intI: int in dicBuckets.get(vc2iAt + Vector2i(intX, intZ), PackedInt32Array()):
				dicOut[intI] = true
	return dicOut


## Notes on both pieces where intI crosses another, or where one of its ends meets one.
func _cut_piece(intI: int) -> void:
	var vc2A: Vector2 = arrPieces[intI][0]
	var vc2B: Vector2 = arrPieces[intI][1]
	var dicOthers: Dictionary[int, bool] = {}
	var intSteps: int = maxi(1, ceili(vc2A.distance_to(vc2B) / FLT_BUCKET))
	for intS: int in range(intSteps + 1):
		dicOthers.merge(_near(vc2A.lerp(vc2B, float(intS) / float(intSteps))))
	for intJ: int in dicOthers:
		if intJ == intI:
			continue
		var vc2C: Vector2 = arrPieces[intJ][0]
		var vc2D: Vector2 = arrPieces[intJ][1]
		if intJ > intI:
			var varCross: Variant = CityGeom.segment_cross(vc2A, vc2B, vc2C, vc2D)
			if varCross != null:
				var vc2X: Vector2 = varCross
				arrCuts[intI].append(vc2A.distance_to(vc2X))
				arrCuts[intJ].append(vc2C.distance_to(vc2X))
				continue
		for vc2End: Vector2 in [vc2A, vc2B]:
			var vc2On: Vector2 = CityGeom.closest_on_segment(vc2End, vc2C, vc2D)
			if vc2On.distance_to(vc2End) <= FLT_MEET:
				arrCuts[intJ].append(vc2C.distance_to(vc2On))
				# The two spots may be further apart than _point() joins, so join them here.
				var intP: int = _point(vc2End)
				var intQ: int = _point(vc2On)
				if intP != intQ:
					objStar.connect_points(intP, intQ)


func _connect_piece(intI: int) -> void:
	var vc2A: Vector2 = arrPieces[intI][0]
	var vc2D: Vector2 = ((arrPieces[intI][1] as Vector2) - vc2A).normalized()
	var fltCost: float = arrPieces[intI][2]
	var pckCuts: PackedFloat32Array = arrCuts[intI]
	pckCuts.sort()
	if bolCar and objNews.is_jammed((arrPieces[intI][3] as CityCellData.Road).intClass, fltBaseX + float(vc2A.x + arrPieces[intI][1].x) * 0.5,
			fltBaseZ + float(vc2A.y + arrPieces[intI][1].y) * 0.5):
		fltCost *= objNews.fltJamCost
	var intLast: int = -1
	var fltLast: float = 0.0
	for fltS: float in pckCuts:
		var intP: int = _point(vc2A + vc2D * fltS)
		if intLast >= 0 and intP != intLast and not objNews.is_closed(vc2A + vc2D * fltLast, vc2A + vc2D * fltS, fltBaseX, fltBaseZ, bolCar and not bolPasses):
			objStar.connect_points(intLast, intP)
		intLast = intP
		fltLast = fltS
	if fltCost > 1.0 and pckCuts.size() >= 2:
		_weigh(vc2A, vc2D, pckCuts, fltCost)


## The cost of an alley, or a jammed road, goes on a spot of its own halfway along each stretch: AStar2D multiplies the
## way into a point by its weight.
func _weigh(vc2A: Vector2, vc2D: Vector2, pckCuts: PackedFloat32Array, fltCost: float) -> void:
	for intK: int in range(pckCuts.size() - 1):
		var intP: int = _point(vc2A + vc2D * pckCuts[intK])
		var intQ: int = _point(vc2A + vc2D * pckCuts[intK + 1])
		if intP == intQ or pckCuts[intK + 1] - pckCuts[intK] < FLT_JOIN * 4.0:
			continue
		if not objStar.are_points_connected(intP, intQ):
			continue # Closed.
		objStar.disconnect_points(intP, intQ)
		var intMid: int = _point(vc2A + vc2D * (pckCuts[intK] + pckCuts[intK + 1]) * 0.5)
		objStar.set_point_weight_scale(intMid, fltCost * 2.0 - 1.0)
		objStar.connect_points(intP, intMid)
		objStar.connect_points(intMid, intQ)


## The search's point at a spot: one already there (within FLT_JOIN), or a new one.
func _point(vc2P: Vector2) -> int:
	var vc2iKey: Vector2i = Vector2i(floori(vc2P.x / FLT_JOIN), floori(vc2P.y / FLT_JOIN))
	for intZ: int in range(-1, 2):
		for intX: int in range(-1, 2):
			for intId: int in dicPoints.get(vc2iKey + Vector2i(intX, intZ), PackedInt64Array()):
				if objStar.get_point_position(intId).distance_to(vc2P) <= FLT_JOIN:
					return intId
	var intNew: int = objStar.get_point_count()
	objStar.add_point(intNew, vc2P)
	var pckIn: PackedInt64Array = dicPoints.get(vc2iKey, PackedInt64Array())
	pckIn.append(intNew)
	dicPoints[vc2iKey] = pckIn
	return intNew


## The piece nearest a spot (an alley only if nothing else is as close), or -1.
func _nearest(vc2P: Vector2) -> int:
	var intBest: int = -1
	var fltBest: float = INF
	for intReach: int in [1, 4, 10]:
		for intI: int in _near(vc2P, intReach):
			var fltD: float = _on_piece(intI, vc2P).distance_to(vc2P)
			if fltD < fltBest:
				fltBest = fltD
				intBest = intI
		if intBest >= 0:
			break
	return intBest


func _on_piece(intI: int, vc2P: Vector2) -> Vector2:
	return CityGeom.closest_on_segment(vc2P, arrPieces[intI][0], arrPieces[intI][1])
