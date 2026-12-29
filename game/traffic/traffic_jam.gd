class_name TrafficJam
extends RefCounted
## Main roads that stand solid (a kind of news event, NewsKind.bolJam): cars bumper to bumper in as many rows
## abreast as the road has room for (rows()), that creep up a car's length when the one at the front gets
## away. A bike fits through between the rows, and nothing wider does.
##
## CityTraffic owns one and keeps the cars among its own (TrafficCar.bolJam). They are cheap: no way ahead to
## look along, only the one in front. The one at the front becomes an ordinary driver as it gets away, and an
## ordinary one that comes up behind joins the end. The numbers are in NewsSettings, "Jammed roads".

const FLT_TICK: float = 0.25
## The jam is never kept less far out than this, metres, and moves out or in this much a tick.
const FLT_REACH_LEAST: float = 125.0
const FLT_REACH_STEP: float = 4.0
## New ones only appear this far off, metres, in front of the camera and behind it; on a road that has just
## come into reach they are there at once.
const FLT_HIDDEN_AHEAD: float = 120.0
const FLT_HIDDEN_BEHIND: float = 55.0
## Metres past the reach before they go.
const FLT_KEEP: float = 25.0
## How fast they creep, metres a second, and how hard they pull away and brake, metres a second squared.
const FLT_CREEP: float = 3.2
const FLT_PULL: float = 1.3
const FLT_BRAKE: float = 5.0
## They only move up once there is this much more room than they want, metres.
const FLT_SLACK: float = 1.6
## New ones a tick, and seconds between cars getting away once the jam is over.
const INT_NEW: int = 10
const FLT_OVER: float = 1.3

## The cars of each row, the front one first: (Edge, row) -> Array of TrafficCar.
var dicRows: Dictionary[Vector2i, Array] = {}
## Seconds until the front one of a row may go.
var dicGoes: Dictionary[Vector2i, float] = {}
var intCars: int = 0
## How far out the jam is kept: less where the roads near you take all the cars there are, metres.
var fltReachNow: float = 150.0

var _fltWait: float = 0.0
## Ordinary cars on the jammed roads, by row.
var _dicOthers: Dictionary[Vector2i, Array] = {}


func update(nodTraffic: CityTraffic, fltDelta: float) -> void:
	_fltWait -= fltDelta
	if _fltWait > 0.0 or (dicRows.is_empty() and NewsRoads.current().arrJams.is_empty()):
		return
	_fltWait = FLT_TICK
	_drop_gone(nodTraffic)
	_join(nodTraffic)
	for vc2iRow: Vector2i in dicRows.keys():
		_let_go(vc2iRow, nodTraffic)
	_fill(nodTraffic)


## Puts the rows together again from the cars, after the graph has changed.
func sort_rows(nodTraffic: CityTraffic) -> void:
	dicRows.clear()
	dicGoes.clear()
	for objCar: TrafficCar in nodTraffic.arrCars:
		if objCar.bolJam and not objCar.bolLeaving:
			_row(Vector2i(objCar.intEdge, objCar.intJamRow)).append(objCar)
	for arrRow: Array in dicRows.values():
		arrRow.sort_custom(func(objA: TrafficCar, objB: TrafficCar) -> bool: return objA.fltS > objB.fltS)


func _row(vc2iRow: Vector2i) -> Array:
	if not dicRows.has(vc2iRow):
		dicRows[vc2iRow] = []
	return dicRows[vc2iRow]


func _drop_gone(nodTraffic: CityTraffic) -> void:
	var vc2Camera: Vector2 = nodTraffic.camera_at()
	var resNews: NewsSettings = nodTraffic.nodNews.resSettings
	var fltMost: float = float(resNews.intJamCars) * nodTraffic.amount()
	if float(intCars) >= fltMost:
		fltReachNow -= FLT_REACH_STEP
	elif float(intCars) < fltMost * 0.85:
		fltReachNow += FLT_REACH_STEP
	fltReachNow = clampf(fltReachNow, FLT_REACH_LEAST, maxf(resNews.fltJamReach, FLT_REACH_LEAST))
	var fltReach: float = fltReachNow + FLT_KEEP
	intCars = 0
	for vc2iRow: Vector2i in dicRows.keys():
		var arrLeft: Array = []
		var bolOver: bool = not nodTraffic.objGraph.arrEdges[vc2iRow.x].bolJam
		for objCar: TrafficCar in dicRows[vc2iRow]:
			# Once it is over, those you can't see are gone at once.
			if objCar.vc2At.distance_to(vc2Camera) > fltReach or (bolOver and _is_hidden(objCar.vc2At, nodTraffic)):
				objCar.bolLeaving = true
			if not objCar.bolLeaving:
				arrLeft.append(objCar)
		intCars += arrLeft.size()
		if arrLeft.is_empty():
			dicRows.erase(vc2iRow)
			dicGoes.erase(vc2iRow)
		else:
			dicRows[vc2iRow] = arrLeft


## Notes the ordinary cars on the jammed roads, and takes in those that have come up behind and stand.
func _join(nodTraffic: CityTraffic) -> void:
	_dicOthers.clear()
	for objCar: TrafficCar in nodTraffic.arrCars:
		if objCar.bolJam or objCar.bolLeaving or objCar.bolTurning or not nodTraffic.objGraph.arrEdges[objCar.intEdge].bolJam:
			continue
		var vc2iRow: Vector2i = Vector2i(objCar.intEdge, _nearest_row(objCar.objPath, objCar.fltSide, nodTraffic))
		var arrRow: Array = dicRows.get(vc2iRow, [])
		if not objCar.is_long() and objCar.resBand == null and objCar.fltSpeed < 1.5 and objCar.objBehind == null and objCar.fltHurt <= 0.0 and not objCar.bolKnocked \
				and not arrRow.is_empty() and objCar.fltS < arrRow[-1].fltS - 4.0:
			_settle(objCar)
			objCar.intJamRow = vc2iRow.y
			keep_to_row(objCar, nodTraffic)
			arrRow.append(objCar)
			intCars += 1
			continue
		if not _dicOthers.has(vc2iRow):
			_dicOthers[vc2iRow] = []
		_dicOthers[vc2iRow].append(objCar)


## Makes it one of the jam.
func _settle(objCar: TrafficCar) -> void:
	objCar.bolJam = true
	objCar.fltJamGap = randf_range(1.3, 2.8)
	objCar.bolGoing = false
	objCar.bolPassing = false
	objCar.intNext = -1
	objCar.intAfter = -1
	objCar.objTurn = null
	objCar.intTurns = 0


## The front one of a row gets away when it is its turn, the light is green and there is somewhere to go.
func _let_go(vc2iRow: Vector2i, nodTraffic: CityTraffic) -> void:
	var objEdge: TrafficGraph.Edge = nodTraffic.objGraph.arrEdges[vc2iRow.x]
	var vc2Goes: Vector2 = nodTraffic.nodNews.resSettings.vc2JamGoes if objEdge.bolJam else Vector2(FLT_OVER, FLT_OVER)
	dicGoes[vc2iRow] = minf(dicGoes.get(vc2iRow, randf_range(1.0, vc2Goes.y)) - FLT_TICK, vc2Goes.y)
	var objFront: TrafficCar = dicRows[vc2iRow][0]
	if dicGoes[vc2iRow] > 0.0 or objFront.fltHurt > 0.0 or objFront.bolKnocked or _dicOthers.has(vc2iRow):
		return
	if objEdge.bolJam and (objEdge.fltLine - objFront.fltS > objFront.fltHalf + 6.0
			or (objEdge.intSign == TrafficGraph.Sign.LIGHTS and TrafficLights.state(objEdge.fltTurn, objEdge.intGroups) != TrafficLights.Lamp.GREEN)):
		return
	var intNext: int = TrafficDriver._choose(objFront, nodTraffic.objGraph, vc2iRow.x)
	if intNext < 0 or (nodTraffic.objGraph.arrEdges[intNext].bolJam and not _has_room(intNext)):
		return
	dicGoes[vc2iRow] = randf_range(vc2Goes.x, vc2Goes.y)
	dicRows[vc2iRow].pop_front()
	objFront.bolJam = false
	objFront.varStill = null
	objFront.intNext = intNext
	objFront.fltStood = 0.0
	objFront.fltWaited = 0.0


## Whether another car fits in at the start of a jammed road, in every row.
func _has_room(intEdge: int) -> bool:
	for vc2iRow: Vector2i in dicRows:
		if vc2iRow.x == intEdge:
			var objLast: TrafficCar = dicRows[vc2iRow][-1]
			if objLast.fltS - objLast.fltHalf < objLast.objPath.fltStart + 8.0:
				return false
	for vc2iRow: Vector2i in _dicOthers:
		if vc2iRow.x == intEdge:
			return false
	return true


static func _is_hidden(vc2At: Vector2, nodTraffic: CityTraffic) -> bool:
	var vc3Ahead: Vector3 = -nodTraffic.nodCamera.global_transform.basis.z
	var vc2To: Vector2 = vc2At - nodTraffic.camera_at()
	var bolAhead: bool = vc2To.normalized().dot(Vector2(vc3Ahead.x, vc3Ahead.z).normalized()) > 0.2
	return vc2To.length() > (FLT_HIDDEN_AHEAD if bolAhead else FLT_HIDDEN_BEHIND)


# ---------------------------------------------------------------- filling the roads

## New cars where the jammed roads near you have gaps, out of sight.
func _fill(nodTraffic: CityTraffic) -> void:
	var resNews: NewsSettings = nodTraffic.nodNews.resSettings
	var intMost: int = roundi(float(resNews.intJamCars) * nodTraffic.amount())
	if intCars >= intMost or NewsRoads.current().arrJams.is_empty():
		return
	var vc2Camera: Vector2 = nodTraffic.camera_at()
	# The nearest roads first: [metres away, Edge].
	var arrNear: Array[Array] = []
	for intE: int in range(nodTraffic.objGraph.arrEdges.size()):
		var objEdge: TrafficGraph.Edge = nodTraffic.objGraph.arrEdges[intE]
		if not objEdge.bolJam or objEdge.bolClosed or objEdge.fltLine - objEdge.fltStart < 14.0:
			continue
		var fltAway: float = INF
		for intP: int in range(1, objEdge.pckP.size()):
			fltAway = minf(fltAway, Geometry2D.get_closest_point_to_segment(vc2Camera, objEdge.pckP[intP - 1], objEdge.pckP[intP]).distance_to(vc2Camera))
		if fltAway < fltReachNow:
			arrNear.append([fltAway, intE])
	arrNear.sort_custom(func(arrA: Array, arrB: Array) -> bool: return arrA[0] < arrB[0])
	var intNew: int = 0
	for arrOne: Array in arrNear:
		var objEdge: TrafficGraph.Edge = nodTraffic.objGraph.arrEdges[arrOne[1]]
		var pckRows: PackedFloat32Array = rows(objEdge, resNews.fltJamWide)
		for intRow: int in range(pckRows.size()):
			intNew += _fill_row(Vector2i(arrOne[1], intRow), pckRows[intRow], objEdge, nodTraffic, mini(INT_NEW - intNew, intMost - intCars))
			if intNew >= INT_NEW or intCars >= intMost:
				return


## Returns how many it put there.
func _fill_row(vc2iRow: Vector2i, fltSide: float, objEdge: TrafficGraph.Edge, nodTraffic: CityTraffic, intMost: int) -> int:
	var arrRow: Array = _row(vc2iRow)
	# Every ordinary car on that road that has a part of it in this row.
	var arrOthers: Array = []
	for vc2iOther: Vector2i in _dicOthers:
		if vc2iOther.x == vc2iRow.x:
			for objOther: TrafficCar in _dicOthers[vc2iOther]:
				if absf(objOther.fltSide - fltSide) < objOther.fltHalfWide + 1.4:
					arrOthers.append(objOther)
	var vc2Camera: Vector2 = nodTraffic.camera_at()
	var intNew: int = 0
	# From the line back: each gap between two that stand there, until there is no more room.
	var fltFront: float = objEdge.fltLine - 0.6
	var intAt: int = 0
	while intNew < intMost:
		var fltBack: float = objEdge.fltStart + 2.0
		if intAt < arrRow.size():
			fltBack = arrRow[intAt].fltS + arrRow[intAt].fltHalf
		while intNew < intMost and fltFront - fltBack > 7.5:
			var fltS: float = fltFront - 2.4 - randf_range(0.0, 0.6)
			var vc2Spot: Vector2 = objEdge.point(fltS, fltSide)
			var fltAway: float = vc2Spot.distance_to(vc2Camera)
			var bolFits: bool = fltAway < fltReachNow and _is_hidden(vc2Spot, nodTraffic)
			for objOther: TrafficCar in arrOthers:
				bolFits = bolFits and absf(objOther.fltS - fltS) > objOther.fltTail + 5.0
			if nodTraffic.bolYouThere and nodTraffic.objYou.vc2At.distance_to(vc2Spot) < 14.0:
				bolFits = false
			if not bolFits:
				fltFront -= 7.0
				continue
			var objCar: TrafficCar = _make(nodTraffic)
			fltS = fltFront - objCar.fltHalf
			if fltS - objCar.fltHalf - 1.0 < fltBack:
				break
			_put_on(objCar, vc2iRow, fltSide, objEdge, fltS, nodTraffic)
			arrRow.insert(intAt, objCar)
			intAt += 1
			intNew += 1
			intCars += 1
			fltFront = fltS - objCar.fltHalf - randf_range(1.4, 2.6)
		if intAt >= arrRow.size():
			break
		fltFront = arrRow[intAt].fltS - arrRow[intAt].fltHalf - 1.6
		intAt += 1
	if arrRow.is_empty():
		dicRows.erase(vc2iRow)
	return intNew


func _make(nodTraffic: CityTraffic) -> TrafficCar:
	var objCar: TrafficCar = nodTraffic._make_car(-1, null)
	_settle(objCar)
	return objCar


func _put_on(objCar: TrafficCar, vc2iRow: Vector2i, fltSide: float, objEdge: TrafficGraph.Edge, fltS: float, nodTraffic: CityTraffic) -> void:
	objCar.intJamRow = vc2iRow.y
	# The lane it drives off in.
	objCar.intLane = 0
	for intI: int in range(objEdge.pckLanes.size()):
		if absf(objEdge.pckLanes[intI] - fltSide) < absf(objEdge.pckLanes[objCar.intLane] - fltSide):
			objCar.intLane = intI
	objCar.put_on(nodTraffic.objGraph, vc2iRow.x, fltS, fltSide)
	if TrafficModels.has_recipe(objCar.intKind):
		objCar.intStripes = TrafficModels.stripes_of(objCar.intKind, nodTraffic.objGraph.fltBaseX + objCar.vc2At.x, nodTraffic.objGraph.fltBaseZ + objCar.vc2At.y)
	objCar.fltSideTo = fltSide
	objCar.fltThink = randf() * CityTraffic.FLT_THINK
	nodTraffic.arrCars.append(objCar)


## Where the rows are sideways, from the middle of the road out. Each car has about fltWide metres.
static func rows(objEdge: TrafficGraph.Edge, fltWide: float) -> PackedFloat32Array:
	var fltIn: float = CityStreets.FLT_MEDIAN * 0.5 if objEdge.objRoad.intClass == CityCellData.RoadClass.DIAGONAL else 0.1
	var fltRoom: float = objEdge.fltTilt - 0.3 - fltIn
	var intCount: int = maxi(roundi(fltRoom / maxf(fltWide, 1.0)), 1)
	var pckOut: PackedFloat32Array = PackedFloat32Array()
	for intI: int in range(intCount):
		pckOut.append((fltIn + fltRoom * (float(intI) + 0.5) / float(intCount)) * signf(objEdge.pckLanes[0]))
	return pckOut


## On a jammed road the ordinary cars keep to the rows as well, or they'd stand in two of them.
func keep_to_row(objCar: TrafficCar, nodTraffic: CityTraffic) -> void:
	if not objCar.bolTurning and objCar.objPath.bolJam and objCar.fltAtStop <= 0.0:
		objCar.fltSideTo = rows(objCar.objPath, nodTraffic.nodNews.resSettings.fltJamWide)[_nearest_row(objCar.objPath, objCar.fltSide, nodTraffic)]


static func _nearest_row(objEdge: TrafficGraph.Edge, fltSide: float, nodTraffic: CityTraffic) -> int:
	var pckRows: PackedFloat32Array = rows(objEdge, nodTraffic.nodNews.resSettings.fltJamWide)
	var intBest: int = 0
	for intI: int in range(pckRows.size()):
		if absf(pckRows[intI] - fltSide) < absf(pckRows[intBest] - fltSide):
			intBest = intI
	return intBest


# ---------------------------------------------------------------- one of them

## Creeps up behind the one in front, and stops for you.
func think(objCar: TrafficCar, nodTraffic: CityTraffic, fltSince: float) -> void:
	if objCar.fltHurt > 0.0:
		objCar.fltHurt -= fltSince
		objCar.fltAccel = -FLT_BRAKE
		return
	var arrRow: Array = dicRows.get(Vector2i(objCar.intEdge, objCar.intJamRow), [])
	var intAt: int = arrRow.find(objCar)
	var fltFree: float = objCar.objPath.fltLine - 0.6 - objCar.fltS - objCar.fltHalf
	if intAt > 0:
		fltFree = arrRow[intAt - 1].fltS - arrRow[intAt - 1].fltTail - objCar.fltS - objCar.fltHalf - objCar.fltJamGap
	for objOther: TrafficCar in _dicOthers.get(Vector2i(objCar.intEdge, objCar.intJamRow), []):
		if objOther.fltS > objCar.fltS and not objOther.bolTurning and objOther.intEdge == objCar.intEdge:
			fltFree = minf(fltFree, objOther.fltS - objOther.fltTail - objCar.fltS - objCar.fltHalf - objCar.fltJamGap)
	if nodTraffic.bolYouThere:
		var objYou: TrafficCar = nodTraffic.objYou
		var vc2To: Vector2 = objYou.vc2At - objCar.vc2At
		var fltAhead: float = vc2To.dot(objCar.vc2Way)
		if fltAhead > 0.0 and fltAhead < 25.0 and absf(vc2To.cross(objCar.vc2Way)) < objCar.fltHalfWide + objYou.fltHalfWide + 0.3:
			fltFree = minf(fltFree, fltAhead - objCar.fltHalf - objYou.fltHalf - 1.5)
	if objCar.fltSpeed <= 0.0 and fltFree < FLT_SLACK:
		objCar.fltAccel = 0.0
		return
	if fltFree <= 0.05:
		objCar.fltAccel = -FLT_BRAKE
		return
	var fltWish: float = minf(FLT_CREEP, sqrt(2.0 * fltFree))
	objCar.fltAccel = clampf((fltWish - objCar.fltSpeed) * 3.0, -FLT_BRAKE, FLT_PULL)
