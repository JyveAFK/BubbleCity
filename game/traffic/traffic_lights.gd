class_name TrafficLights
extends RefCounted
## When each traffic light is green. It all comes from one clock and the light's own turn, so every
## light is always right without being run: the lamps are lit by the shader (blockout.gdshader,
## the same sums as state()), and the traffic asks state().
##
## The ways into a junction take turns: two groups at a crossing (the bigger road, and the others),
## three where three districts meet. The turns are worked out while a cell is meshed, once for each
## way in (turn_of), so what a light shows and what the traffic obeys can't differ. They are kept in
## CityCellData.pckSignals.

enum Lamp { RED, AMBER, GREEN }

## Seconds for every group to have had its turn; then how long amber and all red last.
const FLT_CYCLE: float = 26.0
const FLT_AMBER: float = 2.0
const FLT_ALL_RED: float = 1.5
## A light in pckSignals: its stop line's middle (x, z), the way its traffic goes (x, z), when in
## the cycle its turn starts (0 to 1), and how many groups there are.
const INT_FLOATS: int = 6
## Lights this far apart along the map are a whole cycle apart, so they don't all change at once, metres.
const FLT_WAVE: float = 700.0

## Seconds on the lights' clock (CityTraffic runs it), 0 to FLT_CYCLE.
static var fltClock: float = 0.0


static func state(fltTurn: float, intGroups: int) -> int:
	var fltLocal: float = fposmod(fltClock - fltTurn * FLT_CYCLE, FLT_CYCLE)
	var fltShare: float = FLT_CYCLE / float(intGroups)
	if fltLocal < fltShare - FLT_ALL_RED - FLT_AMBER:
		return Lamp.GREEN
	return Lamp.AMBER if fltLocal < fltShare - FLT_ALL_RED else Lamp.RED


## Runs the clock, for the lamps and the traffic.
static func advance(fltDelta: float) -> void:
	fltClock = fposmod(fltClock + fltDelta, FLT_CYCLE)
	CityChunk.set_signal_clock(fltClock)


## What a lamp's quads carry in UV for the shader: which lamp and how many groups, and the turn.
static func lamp_uv(intLamp: int, vc2Turn: Vector2) -> Vector2:
	return Vector2(4.0 + float(intLamp) + 3.0 * (vc2Turn.y - 2.0), vc2Turn.x)


## The turn of the traffic on a road as it comes to a light near vc2At: Vector2(when, groups).
static func turn_of(objData: CityCellData, objRoad: CityCellData.Road, vc2At: Vector2, arrCrossers: Array[CityCellData.Road]) -> Vector2:
	var vc2Mid: Vector2 = vc2At
	var fltBest: float = 45.0
	for objJunction: CityCellData.Junction in objData.arrNearJunctions:
		if objJunction.intType == CityCellData.JunctionType.LIGHTS and objJunction.vc2Position.distance_to(vc2At) < fltBest:
			fltBest = objJunction.vc2Position.distance_to(vc2At)
			vc2Mid = objJunction.vc2Position
	var fltWave: float = fposmod((objData.fltOriginX + vc2Mid.x + objData.fltOriginZ + vc2Mid.y) / FLT_WAVE, 1.0)
	var intCount: int = objData.pckPolygon.size()
	for intI: int in range(intCount):
		if objData.pckPolygon[intI].distance_to(vc2Mid) > 8.0:
			continue
		# Where three districts meet, each knows only two of the three roads. A road's group is the
		# place of the district it does not touch among the three.
		var vc2iBefore: Vector2i = objData.arrNeighbours[(intI + intCount - 1) % intCount]
		var vc2iAfter: Vector2i = objData.arrNeighbours[intI]
		var arrIds: Array[Vector2i] = [objData.vc2iCell, vc2iBefore, vc2iAfter]
		arrIds.sort()
		var intGroup: int = 0
		if objRoad.intBorderEdge == intI:
			intGroup = arrIds.find(vc2iBefore)
		elif objRoad.intBorderEdge == (intI + intCount - 1) % intCount:
			intGroup = arrIds.find(vc2iAfter)
		return Vector2(fposmod(fltWave + float(intGroup) / 3.0, 1.0), 3.0)
	var objMain: CityCellData.Road = objRoad
	for objOther: CityCellData.Road in arrCrossers:
		if CityGeom.closest_on_segment(vc2Mid, objOther.vc2A, objOther.vc2B).distance_to(vc2Mid) < objOther.fltWidth * 0.5 and CityStreets._outranks(objOther, objMain):
			objMain = objOther
	var bolAlong: bool = objMain == objRoad or absf(objMain.direction().dot(objRoad.direction())) > 0.94
	return Vector2(fposmod(fltWave + (0.0 if bolAlong else 0.5), 1.0), 2.0)
