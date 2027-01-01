class_name TrafficGraph
extends RefCounted
## The roads near you as the traffic sees them: one-way Edges with lanes, from Junction to Junction,
## with how high the road is all along. Made on a worker thread from the layouts of the
## districts round the camera (CityTraffic asks for a new one as you move on), and only read after that.
##
## From the streets: every road but the alleys and the one-way feet of ramps, cut where they meet.
## Pieces that only carry on into each other become one Edge, and crossings too close together to
## stop between become one Junction. From the big loops: both carriageways of the highways and the
## links of their interchanges. Traffic does not use the on and off ramps.
##
## Positions are metres from (fltBaseX, fltBaseZ), a district's corner, so they are exact anywhere.
## Heights are the world's. Sideways is to the right of the way an Edge runs; lanes are on the side
## traffic keeps to.

## What an Edge's traffic does at its end. FREE: drives on (the bigger road, or no crossing).
enum Sign { FREE, GIVE_WAY, STOP, LIGHTS, RING }

## Spots this close are one, metres.
const FLT_JOIN: float = 4.0
## The road's height is taken this often along it, metres.
const FLT_SAMPLE: float = 8.0
## Roads that carry on into each other bend less than this (the cosine), and are as wide give or take
## this much, metres.
const FLT_STRAIGHT: float = 0.6
const FLT_SAME_WIDTH: float = 3.0
## Junctions need at least this much road between them, past the crossing roads, metres.
const FLT_ROOM: float = 9.0
const FLT_BUCKET: float = 60.0
## Highways are taken this far out from the middle district, metres.
const FLT_HIGHWAY_REACH: float = 1100.0
## How hard ordinary drivers let a bend push them sideways, metres a second squared, and how slowly
## they take the tightest.
const FLT_SIDE_PULL: float = 3.2
const FLT_CRAWL: float = 3.0
## How much of the way across a junction a long vehicle keeps straight on for, before and after its turn (a car: 0.5).
const FLT_HANDLE_LONG: float = 0.66
## A bus at a stop leaves this much to the kerb, metres.
const FLT_KERB_GAP: float = 0.35
## Roundabouts: the middles of the outer and inner lane, as shares of the ring's radius.
const FLT_RING_OUTER: float = (1.0 + CityStreets.FLT_RING_LINE) * 0.5
const FLT_RING_INNER: float = (CityStreets.FLT_RING_LINE + CityStreets.FLT_ISLAND) * 0.5
## Whoever goes further round than this takes the inner lane, radians (straight on is PI).
const FLT_RING_FAR: float = 3.3
## How far round it takes to swing into the outer and the inner lane, and out again, radians.
const FLT_RING_SWING_OUTER: float = 0.5
const FLT_RING_SWING_INNER: float = 0.75


class Edge:
	extends RefCounted
	var intFrom: int = -1
	var intTo: int = -1
	## The Edge the other way along the same road, or -1.
	var intTwin: int = -1
	var pckP: PackedVector2Array = PackedVector2Array()
	var pckS: PackedFloat32Array = PackedFloat32Array()
	## The road's height at fltTilt metres to the left and right.
	var pckL: PackedFloat32Array = PackedFloat32Array()
	var pckR: PackedFloat32Array = PackedFloat32Array()
	var fltTilt: float = 5.0
	## The fastest an ordinary driver takes the bend at each point, metres a second.
	var pckBend: PackedFloat32Array = PackedFloat32Array()
	## On a way round a roundabout: how far round each point is, radians. Empty on all else.
	var pckRound: PackedFloat32Array = PackedFloat32Array()
	var fltLength: float = 0.0
	## The lanes' middles, the inside one (nearest the middle of the road) first.
	var pckLanes: PackedFloat32Array = PackedFloat32Array()
	## A car's middle stays between these, sideways.
	var fltLeast: float = -4.0
	var fltMost: float = 4.0
	var fltSpeed: float = 10.0
	var bolHighway: bool = false
	## For buses and lorries: arterials, avenues, highways and the roads beside those, which join them up.
	var bolWide: bool = false
	## Where a bus's middle stands at the bus stops on this side: (along it, sideways), in order.
	var pckStops: PackedVector2Array = PackedVector2Array()
	## Where it is clear of the junction it comes from, where its traffic stops for the next one, and
	## where it drives into that.
	var fltStart: float = 0.0
	var fltLine: float = 0.0
	var fltLeave: float = 0.0
	var intSign: int = Sign.FREE
	## At LIGHTS: TrafficLights.state()'s turn and groups.
	var fltTurn: float = 0.0
	var intGroups: int = 2
	var objRoad: CityCellData.Road = null
	## From the news (mark_news()): nobody drives into it, or its lanes stand in a jam (TrafficJam).
	var bolClosed: bool = false
	var bolJam: bool = false
	var bolRace: bool = false
	## Its traffic lights are out, so for now it is a Sign.STOP; and it is under water.
	var bolDark: bool = false
	var bolFlood: bool = false
	## The police checkpoints on it: metres along it, and the checkpoint.
	var arrChecks: Array[Array] = []
	## The gates in the giant walls on it: metres along it to the door, the gate (CityWallGates.Gate), and which leaf is for this way.
	var arrGates: Array[Array] = []
	## How many cars are on it, or about to be (CityTraffic counts them).
	var intCars: int = 0

	## The stretch of pckP that fltS is in, looking on from intGuess.
	func stretch(fltS: float, intGuess: int = 0) -> int:
		var intK: int = clampi(intGuess, 0, pckS.size() - 2)
		while intK > 0 and pckS[intK] > fltS:
			intK -= 1
		while intK < pckS.size() - 2 and pckS[intK + 1] < fltS:
			intK += 1
		return intK

	func point(fltS: float, fltSide: float = 0.0) -> Vector2:
		var intK: int = stretch(fltS)
		var vc2D: Vector2 = (pckP[intK + 1] - pckP[intK]).normalized()
		return pckP[intK] + vc2D * (fltS - pckS[intK]) + Vector2(-vc2D.y, vc2D.x) * fltSide

	func way(fltS: float) -> Vector2:
		var intK: int = stretch(fltS)
		return (pckP[intK + 1] - pckP[intK]).normalized()

	func height(fltS: float, fltSide: float) -> float:
		var intK: int = stretch(fltS)
		var fltF: float = clampf((fltS - pckS[intK]) / maxf(pckS[intK + 1] - pckS[intK], 0.001), 0.0, 1.0)
		return lerpf(lerpf(pckL[intK], pckL[intK + 1], fltF), lerpf(pckR[intK], pckR[intK + 1], fltF), (fltSide / fltTilt + 1.0) * 0.5)

	## How much further round the roundabout it goes from fltS on, radians.
	func round_left(fltS: float) -> float:
		if pckRound.is_empty():
			return 0.0
		var intK: int = stretch(fltS)
		var fltF: float = clampf((fltS - pckS[intK]) / maxf(pckS[intK + 1] - pckS[intK], 0.001), 0.0, 1.0)
		return pckRound[pckRound.size() - 1] - lerpf(pckRound[intK], pckRound[intK + 1], fltF)

	func finish() -> void:
		pckS = PackedFloat32Array([0.0])
		for intI: int in range(1, pckP.size()):
			pckS.append(pckS[intI - 1] + pckP[intI - 1].distance_to(pckP[intI]))
		pckBend.resize(pckP.size())
		pckBend.fill(INF)
		for intI: int in range(1, pckP.size() - 1):
			var fltAngle: float = absf((pckP[intI] - pckP[intI - 1]).angle_to(pckP[intI + 1] - pckP[intI]))
			if fltAngle > 0.02:
				pckBend[intI] = maxf(sqrt(FLT_SIDE_PULL * (pckS[intI + 1] - pckS[intI - 1]) * 0.5 / fltAngle), FLT_CRAWL)
		fltLength = pckS[pckS.size() - 1]
		fltLeave = fltLength
		fltLine = fltLength


class Junction:
	extends RefCounted
	var vc2At: Vector2
	var pckOut: PackedInt32Array = PackedInt32Array()
	var pckIn: PackedInt32Array = PackedInt32Array()
	## A roundabout's radius, or 0.
	var fltRing: float = 0.0
	var bolHighway: bool = false


## A two-way road between junctions while the streets are being put together.
class Way:
	extends RefCounted
	var intA: int = -1
	var intB: int = -1
	var pckP: PackedVector2Array = PackedVector2Array()
	var pckL: PackedFloat32Array = PackedFloat32Array()
	var pckR: PackedFloat32Array = PackedFloat32Array()
	var objRoad: CityCellData.Road = null
	var fltLength: float = 0.0
	var bolGone: bool = false


var fltBaseX: float = 0.0
var fltBaseZ: float = 0.0
var vc2iCell: Vector2i
var arrEdges: Array[Edge] = []
var arrJunctions: Array[Junction] = []
## Some road goes through a gate in a giant wall (Edge.arrGates).
var bolGates: bool = false
## 1, or -1 where the city drives on the left.
var fltKeep: float = 1.0
## The fastest through a flood (RoadState.fltFloodSpeed).
var fltFloodSpeed: float = 3.5
## Edges by the squares they pass.
var dicBuckets: Dictionary[Vector2i, PackedInt32Array] = {}
## The streets' whole length and the highways' (one way), metres.
var fltStreets: float = 0.0
var fltHighways: float = 0.0

var _pckPoints: PackedVector2Array = PackedVector2Array()
var _dicPoints: Dictionary[Vector2i, PackedInt32Array] = {}
## Point -> the point it was made one with.
var _pckOwner: PackedInt32Array = PackedInt32Array()
var _arrWays: Array[Way] = []
## Knows the ground as the mesher sees it. The main thread uses it too, for turns, once built.
var _objGround: CityMeshBuilder = CityMeshBuilder.new()
var _dicGates: Dictionary[String, int] = {}


## Fills it from the layouts of the districts, the middle one first. resSettings only for the speeds.
func build(arrCells: Array[CityCellData], resSettings: TrafficSettings) -> void:
	if arrCells.is_empty():
		return
	vc2iCell = arrCells[0].vc2iCell
	fltKeep = -1.0 if arrCells[0].bolDriveOnLeft else 1.0
	var objRoute: CityRoute = CityRoute.new()
	objRoute.bolAlleys = false
	objRoute.bolVillages = true
	objRoute.fltBaseX = arrCells[0].fltOriginX
	objRoute.fltBaseZ = arrCells[0].fltOriginZ
	fltBaseX = objRoute.fltBaseX
	fltBaseZ = objRoute.fltBaseZ
	var dicHeights: Dictionary[Vector2i, Vector4] = {}
	var dicCorners: Dictionary[Vector2i, float] = {}
	_objGround.use_terrain(fltBaseX, fltBaseZ, dicHeights, dicCorners)
	for objData: CityCellData in arrCells:
		objRoute._add_cell(objData)
	for intI: int in range(objRoute.arrPieces.size()):
		objRoute._cut_piece(intI)
	_make_ways(objRoute)
	_join_rings(arrCells)
	_carry_on()
	_join_close()
	_make_edges(arrCells, resSettings)
	_add_highways(arrCells, resSettings)
	for intI: int in range(arrEdges.size()):
		_note(intI)
	_add_stops(arrCells)
	_pckPoints.clear()
	_dicPoints.clear()
	_pckOwner.clear()
	_arrWays.clear()
	_dicGates.clear()


## Notes which roads the news has closed or jammed, where its checkpoints are, which way a race goes, and what is
## flooded or has no traffic lights.
func mark_news(objNews: RoadState) -> void:
	fltFloodSpeed = objNews.fltFloodSpeed
	for objEdge: Edge in arrEdges:
		objEdge.bolClosed = false
		objEdge.bolJam = false
		objEdge.bolRace = false
		objEdge.arrChecks = []
		objEdge.bolFlood = false
		if objEdge.bolDark:
			objEdge.bolDark = false
			objEdge.intSign = Sign.LIGHTS
		if objEdge.bolHighway or objEdge.objRoad == null or objNews.is_quiet():
			continue
		var vc2Mid: Vector2 = objEdge.point(objEdge.fltLength * 0.5)
		objEdge.bolJam = objNews.is_jammed(objEdge.objRoad.intClass, fltBaseX + vc2Mid.x, fltBaseZ + vc2Mid.y)
		for intK: int in range(objEdge.pckP.size() - 1):
			if not objEdge.bolClosed and objNews.is_closed(objEdge.pckP[intK], objEdge.pckP[intK + 1], fltBaseX, fltBaseZ, true):
				objEdge.bolClosed = true
		objEdge.bolFlood = objNews.is_flooded(fltBaseX + vc2Mid.x, fltBaseZ + vc2Mid.y)
		var vc2Ends: Vector2 = objEdge.pckP[-1]
		if objEdge.intSign == Sign.LIGHTS and objNews.is_dark(fltBaseX + vc2Ends.x, fltBaseZ + vc2Ends.y):
			objEdge.bolDark = true
			objEdge.intSign = Sign.STOP
		if not objNews.arrRaces.is_empty():
			objEdge.bolRace = objNews.is_race(fltBaseX + vc2Mid.x, fltBaseZ + vc2Mid.y, objEdge.way(objEdge.fltLength * 0.5))
		for objClosure: RoadClosure in objNews.arrClosures:
			if objClosure.intKind == RoadClosure.Kind.CHECK:
				_note_check(objEdge, objClosure)


## Notes on the roads which go through a giant wall's gate. Once, after build().
func mark_gates(arrCells: Array[CityCellData]) -> void:
	for objData: CityCellData in arrCells:
		for objGate: CityWallGates.Gate in objData.arrWallGates:
			var vc2At: Vector2 = Vector2(objGate.world_x(objGate.door()) - fltBaseX, objGate.world_z(objGate.door()) - fltBaseZ)
			for objEdge: Edge in arrEdges:
				if objEdge.bolHighway:
					continue
				for intK: int in range(objEdge.pckP.size() - 1):
					var vc2On: Vector2 = CityGeom.closest_on_segment(vc2At, objEdge.pckP[intK], objEdge.pckP[intK + 1])
					var fltWay: float = (objEdge.pckP[intK + 1] - objEdge.pckP[intK]).normalized().dot(objGate.vc2N)
					if vc2On.distance_to(vc2At) < 4.0 and absf(fltWay) > 0.9:
						bolGates = true
						objEdge.arrGates.append([objEdge.pckS[intK] + objEdge.pckP[intK].distance_to(vc2On), objGate, 0 if fltWay > 0.0 else 1])
						break


func _note_check(objEdge: Edge, objCheck: RoadClosure) -> void:
	var vc2At: Vector2 = Vector2(objCheck.fltX - fltBaseX, objCheck.fltZ - fltBaseZ)
	for intK: int in range(objEdge.pckP.size() - 1):
		var vc2On: Vector2 = CityGeom.closest_on_segment(vc2At, objEdge.pckP[intK], objEdge.pckP[intK + 1])
		if vc2On.distance_to(vc2At) < 4.0 and absf((objEdge.pckP[intK + 1] - objEdge.pckP[intK]).normalized().dot(objCheck.vc2Way)) > 0.9:
			objEdge.arrChecks.append([objEdge.pckS[intK] + objEdge.pckP[intK].distance_to(vc2On), objCheck])
			return


# ---------------------------------------------------------------- the streets

func _point(vc2P: Vector2) -> int:
	var vc2iKey: Vector2i = Vector2i((vc2P / FLT_JOIN).floor())
	for intZ: int in range(-1, 2):
		for intX: int in range(-1, 2):
			for intId: int in _dicPoints.get(vc2iKey + Vector2i(intX, intZ), PackedInt32Array()):
				if _pckPoints[intId].distance_to(vc2P) <= FLT_JOIN:
					return intId
	var intNew: int = _pckPoints.size()
	_pckPoints.append(vc2P)
	_pckOwner.append(intNew)
	var pckIn: PackedInt32Array = _dicPoints.get(vc2iKey, PackedInt32Array())
	pckIn.append(intNew)
	_dicPoints[vc2iKey] = pckIn
	return intNew


func _owner(intPoint: int) -> int:
	var intAt: int = intPoint
	while _pckOwner[intAt] != intAt:
		intAt = _pckOwner[intAt]
	return intAt


func _make_ways(objRoute: CityRoute) -> void:
	for intI: int in range(objRoute.arrPieces.size()):
		var vc2A: Vector2 = objRoute.arrPieces[intI][0]
		var vc2B: Vector2 = objRoute.arrPieces[intI][1]
		var vc2D: Vector2 = (vc2B - vc2A).normalized()
		var pckCuts: PackedFloat32Array = objRoute.arrCuts[intI]
		pckCuts.sort()
		var intLast: int = _point(vc2A)
		var fltLast: float = 0.0
		for fltS: float in pckCuts:
			var intP: int = _point(vc2A + vc2D * fltS)
			if intP == intLast:
				continue
			_arrWays.append(_way(intLast, intP, vc2A, vc2D, fltLast, fltS, objRoute.arrPieces[intI][3]))
			intLast = intP
			fltLast = fltS


func _way(intA: int, intB: int, vc2A: Vector2, vc2D: Vector2, fltFrom: float, fltTo: float, objRoad: CityCellData.Road) -> Way:
	var objWay: Way = Way.new()
	objWay.intA = intA
	objWay.intB = intB
	objWay.objRoad = objRoad
	objWay.fltLength = fltTo - fltFrom
	var vc2Side: Vector2 = Vector2(-vc2D.y, vc2D.x) * objRoad.fltWidth * 0.5
	var intSteps: int = maxi(1, ceili(objWay.fltLength / FLT_SAMPLE))
	for intK: int in range(intSteps + 1):
		var fltS: float = lerpf(fltFrom, fltTo, float(intK) / float(intSteps))
		var vc2P: Vector2 = vc2A + vc2D * fltS
		objWay.pckP.append(vc2P)
		if objRoad.intDeck == CityCellData.Deck.GROUND:
			objWay.pckL.append(_ground(vc2P - vc2Side))
			objWay.pckR.append(_ground(vc2P + vc2Side))
		else:
			var fltTop: float = objRoad.height_at(fltS) + CityStreets.Y_DECK
			objWay.pckL.append(fltTop)
			objWay.pckR.append(fltTop)
	return objWay


## The road sheet's height at a spot (the districts' height grids all fall in with each other).
func _ground(vc2P: Vector2) -> float:
	return _objGround.ground_at(vc2P.x, vc2P.y)


## Everything on a roundabout's ring is one junction.
func _join_rings(arrCells: Array[CityCellData]) -> void:
	for objData: CityCellData in arrCells:
		var vc2Shift: Vector2 = Vector2(objData.fltOriginX - fltBaseX, objData.fltOriginZ - fltBaseZ)
		for objCross: CityCellData.Junction in objData.arrJunctions:
			if objCross.intType != CityCellData.JunctionType.ROUNDABOUT or objCross.fltRadius <= 0.0:
				continue
			var vc2At: Vector2 = objCross.vc2Position + vc2Shift
			var intRing: int = -1
			for intI: int in range(_pckPoints.size()):
				if _pckPoints[intI].distance_to(vc2At) > objCross.fltRadius + FLT_ROOM:
					continue
				if intRing < 0:
					intRing = _owner(intI)
				_pckOwner[_owner(intI)] = intRing
			if intRing >= 0:
				while arrJunctions.size() < _pckPoints.size():
					arrJunctions.append(null)
				var objRing: Junction = Junction.new()
				objRing.vc2At = vc2At
				objRing.fltRing = objCross.fltRadius
				arrJunctions[intRing] = objRing
	while arrJunctions.size() < _pckPoints.size():
		arrJunctions.append(null)
	_drop_loops()


## Ways with both ends in one junction go.
func _drop_loops() -> void:
	var arrLeft: Array[Way] = []
	for objWay: Way in _arrWays:
		objWay.intA = _owner(objWay.intA)
		objWay.intB = _owner(objWay.intB)
		if objWay.intA != objWay.intB and not objWay.bolGone:
			arrLeft.append(objWay)
	_arrWays = arrLeft


func _ways_at() -> Dictionary[int, Array]:
	var dicOut: Dictionary[int, Array] = {}
	for objWay: Way in _arrWays:
		for intEnd: int in [objWay.intA, objWay.intB]:
			if not dicOut.has(intEnd):
				dicOut[intEnd] = []
			dicOut[intEnd].append(objWay)
	return dicOut


## Turns a way round.
static func _flip(objWay: Way) -> void:
	var intWas: int = objWay.intA
	objWay.intA = objWay.intB
	objWay.intB = intWas
	objWay.pckP.reverse()
	objWay.pckL.reverse()
	objWay.pckR.reverse()
	var pckWas: PackedFloat32Array = objWay.pckL
	objWay.pckL = objWay.pckR
	objWay.pckR = pckWas


## Where just two ways meet and are one road, they become one.
func _carry_on() -> void:
	var dicAt: Dictionary[int, Array] = _ways_at()
	for intP: int in dicAt:
		var arrHere: Array = dicAt[intP]
		if arrHere.size() != 2 or arrJunctions[intP] != null or arrHere[0] == arrHere[1]:
			continue
		var objIn: Way = arrHere[0]
		var objOut: Way = arrHere[1]
		if absf(objIn.objRoad.fltWidth - objOut.objRoad.fltWidth) > FLT_SAME_WIDTH:
			continue
		if objIn.intB != intP:
			_flip(objIn)
		if objOut.intA != intP:
			_flip(objOut)
		if objIn.intB != intP or objOut.intA != intP or objIn.intA == objOut.intB:
			continue
		var vc2In: Vector2 = (objIn.pckP[-1] - objIn.pckP[-2]).normalized()
		if vc2In.dot((objOut.pckP[1] - objOut.pckP[0]).normalized()) < FLT_STRAIGHT:
			continue
		var bolSame: bool = objIn.pckP[-1].distance_to(objOut.pckP[0]) < 0.5
		for intK: int in range(1 if bolSame else 0, objOut.pckP.size()):
			objIn.pckP.append(objOut.pckP[intK])
			objIn.pckL.append(objOut.pckL[intK])
			objIn.pckR.append(objOut.pckR[intK])
		objIn.intB = objOut.intB
		objIn.fltLength += objOut.fltLength
		objOut.bolGone = true
		var arrFar: Array = dicAt[objOut.intB]
		arrFar[arrFar.find(objOut)] = objIn
	_drop_loops()


## Junctions with no room to stop between them become one, the closest first.
func _join_close() -> void:
	var dicWide: Dictionary[int, float] = {}
	for objWay: Way in _arrWays:
		for intEnd: int in [objWay.intA, objWay.intB]:
			dicWide[intEnd] = maxf(dicWide.get(intEnd, 0.0), objWay.objRoad.fltWidth * 0.5)
	var dicAt: Dictionary[int, Array] = _ways_at()
	var arrShort: Array[Way] = _arrWays.duplicate()
	arrShort.sort_custom(func(objX: Way, objY: Way) -> bool: return objX.fltLength < objY.fltLength)
	for objWay: Way in arrShort:
		if objWay.fltLength > 40.0:
			break
		var intA: int = _owner(objWay.intA)
		var intB: int = _owner(objWay.intB)
		if intA == intB or objWay.fltLength > dicWide[objWay.intA] + dicWide[objWay.intB] + FLT_ROOM:
			continue
		if dicAt[objWay.intA].size() < 2 or dicAt[objWay.intB].size() < 2:
			objWay.bolGone = true # A stub with nothing at its end.
			continue
		if arrJunctions[intB] != null:
			_pckOwner[intA] = intB
		else:
			_pckOwner[intB] = intA
	_drop_loops()


func _make_edges(arrCells: Array[CityCellData], resSettings: TrafficSettings) -> void:
	var arrOld: Array[Junction] = arrJunctions
	arrJunctions = []
	var dicNew: Dictionary[int, int] = {}
	var dicSum: Dictionary[int, Vector3] = {}
	for objWay: Way in _arrWays:
		for intEnd: int in [objWay.intA, objWay.intB]:
			var vc2End: Vector2 = objWay.pckP[0] if intEnd == objWay.intA else objWay.pckP[-1]
			dicSum[intEnd] = dicSum.get(intEnd, Vector3.ZERO) + Vector3(vc2End.x, vc2End.y, 1.0)
	for intOld: int in dicSum:
		var objHere: Junction = arrOld[intOld]
		if objHere == null:
			objHere = Junction.new()
			objHere.vc2At = Vector2(dicSum[intOld].x, dicSum[intOld].y) / dicSum[intOld].z
		dicNew[intOld] = arrJunctions.size()
		arrJunctions.append(objHere)
	for objWay: Way in _arrWays:
		for bolBack: bool in [false, true]:
			if bolBack:
				_flip(objWay)
			var objEdge: Edge = Edge.new()
			objEdge.intFrom = dicNew[objWay.intA]
			objEdge.intTo = dicNew[objWay.intB]
			objEdge.pckP = objWay.pckP.duplicate()
			objEdge.pckL = objWay.pckL.duplicate()
			objEdge.pckR = objWay.pckR.duplicate()
			objEdge.objRoad = objWay.objRoad
			objEdge.intTwin = arrEdges.size() + (-1 if bolBack else 1)
			_lanes(objEdge, resSettings)
			objEdge.finish()
			fltStreets += objEdge.fltLength
			arrJunctions[objEdge.intFrom].pckOut.append(arrEdges.size())
			arrJunctions[objEdge.intTo].pckIn.append(arrEdges.size())
			arrEdges.append(objEdge)
	for objHere: Junction in arrJunctions:
		_fit(objHere)
	_signs(arrCells)


func _lanes(objEdge: Edge, resSettings: TrafficSettings) -> void:
	var objRoad: CityCellData.Road = objEdge.objRoad
	var fltHalf: float = objRoad.fltWidth * 0.5
	objEdge.fltTilt = fltHalf
	objEdge.bolWide = objRoad.intClass == CityCellData.RoadClass.ARTERIAL or objRoad.intClass == CityCellData.RoadClass.DIAGONAL or objRoad.bolCurved
	var fltIn: float = 0.0
	match objRoad.intClass:
		CityCellData.RoadClass.ARTERIAL:
			fltIn = 0.2
			objEdge.fltSpeed = resSettings.fltArterialSpeed
		CityCellData.RoadClass.DIAGONAL:
			fltIn = CityStreets.FLT_MEDIAN * 0.5
			objEdge.fltSpeed = resSettings.fltAvenueSpeed
		_:
			objEdge.pckLanes.append(fltHalf * 0.5 * fltKeep)
			objEdge.fltSpeed = resSettings.fltStreetSpeed
	if objEdge.pckLanes.is_empty():
		for fltShare: float in [0.25, 0.75]:
			objEdge.pckLanes.append((fltIn + (fltHalf - fltIn) * fltShare) * fltKeep)
	objEdge.fltLeast = -fltHalf + 1.3
	objEdge.fltMost = fltHalf - 1.3
	if objRoad.intClass == CityCellData.RoadClass.DIAGONAL:
		# The median keeps each way to its own side.
		if fltKeep > 0.0:
			objEdge.fltLeast = fltIn + 1.2
		else:
			objEdge.fltMost = -fltIn - 1.2


## How far each road's traffic keeps back from the middle of a junction: clear of the others.
func _fit(objHere: Junction) -> void:
	# [Edge out, where it starts, its way, half its width]
	var arrArms: Array = []
	for intE: int in objHere.pckOut:
		var objEdge: Edge = arrEdges[intE]
		arrArms.append([objEdge, objEdge.pckP[0], objEdge.way(0.0), objEdge.fltTilt])
	for arrArm: Array in arrArms:
		var objOut: Edge = arrArm[0]
		var vc2P: Vector2 = arrArm[1]
		var vc2D: Vector2 = arrArm[2]
		var fltCut: float = 1.0
		if objHere.fltRing > 0.0:
			fltCut = (objHere.vc2At - vc2P).dot(vc2D) + objHere.fltRing + 1.0
		else:
			for arrOther: Array in arrArms:
				if arrOther == arrArm:
					continue
				var vc2Q: Vector2 = arrOther[2]
				var fltSin: float = absf(vc2D.cross(vc2Q))
				var fltThere: float = ((arrOther[1] as Vector2) - vc2P).dot(vc2D)
				if fltSin < 0.35:
					# Straight on, or merging in at a narrow angle.
					fltCut = maxf(fltCut, fltThere + (2.0 if vc2D.dot(vc2Q) < 0.0 else 14.0))
					continue
				var vc2N: Vector2 = Vector2(-vc2Q.y, vc2Q.x)
				var fltOff: float = vc2N.dot(vc2P - (arrOther[1] as Vector2))
				var fltRate: float = vc2N.dot(vc2D)
				var fltPast: float = (float(arrOther[3]) * signf(fltRate) - fltOff) / fltRate
				fltCut = maxf(fltCut, fltPast + float(arrArm[3]) * absf(vc2D.dot(vc2Q)) / fltSin + 1.0)
		fltCut = clampf(fltCut, 1.0, objOut.fltLength * 0.42)
		objOut.fltStart = fltCut
		var objIn: Edge = arrEdges[objOut.intTwin]
		objIn.fltLeave = objIn.fltLength - fltCut
		objIn.fltLine = objIn.fltLeave


## What each way into a junction does there, as it is painted (CityStreets).
func _signs(arrCells: Array[CityCellData]) -> void:
	# The lights: [x, z, way x, way z, turn, groups], from the base.
	var arrLights: Array[PackedFloat32Array] = []
	var arrStops: Array[Vector2] = []
	for objData: CityCellData in arrCells:
		var vc2Shift: Vector2 = Vector2(objData.fltOriginX - fltBaseX, objData.fltOriginZ - fltBaseZ)
		for intI: int in range(0, objData.pckSignals.size(), TrafficLights.INT_FLOATS):
			var pckLight: PackedFloat32Array = objData.pckSignals.slice(intI, intI + TrafficLights.INT_FLOATS)
			pckLight[0] += vc2Shift.x
			pckLight[1] += vc2Shift.y
			arrLights.append(pckLight)
		for objCross: CityCellData.Junction in objData.arrJunctions:
			if objCross.intType == CityCellData.JunctionType.ALL_WAY_STOP:
				arrStops.append(objCross.vc2Position + vc2Shift)
	for objHere: Junction in arrJunctions:
		if objHere.pckIn.size() < 3 and objHere.fltRing <= 0.0:
			continue
		var bolStop: bool = false
		for vc2Stop: Vector2 in arrStops:
			bolStop = bolStop or vc2Stop.distance_to(objHere.vc2At) < 6.0
		for intE: int in objHere.pckIn:
			var objEdge: Edge = arrEdges[intE]
			var vc2Way: Vector2 = objEdge.way(objEdge.fltLength)
			if objHere.fltRing > 0.0:
				objEdge.intSign = Sign.RING
				continue
			for pckLight: PackedFloat32Array in arrLights:
				var vc2Go: Vector2 = Vector2(pckLight[2], pckLight[3])
				var vc2To: Vector2 = objEdge.pckP[-1] - Vector2(pckLight[0], pckLight[1])
				var fltBack: float = vc2To.dot(vc2Go)
				if vc2Go.dot(vc2Way) > 0.95 and absf(vc2To.cross(vc2Go)) < 3.0 and fltBack > -4.0 and fltBack < 50.0:
					objEdge.intSign = Sign.LIGHTS
					objEdge.fltTurn = pckLight[4]
					objEdge.intGroups = int(pckLight[5])
					objEdge.fltLine = clampf(objEdge.fltLength - fltBack, objEdge.fltStart, objEdge.fltLeave)
					break
			if objEdge.intSign == Sign.LIGHTS:
				continue
			if bolStop:
				objEdge.intSign = Sign.STOP
				objEdge.fltLine = maxf(objEdge.fltLeave - (4.2 if objEdge.objRoad.fltWidth >= 8.0 else 0.6), objEdge.fltStart)
				continue
			for intO: int in objHere.pckIn:
				var objOther: Edge = arrEdges[intO]
				if intO != intE and absf(objOther.way(objOther.fltLength).cross(vc2Way)) > 0.35 and CityStreets._outranks(objOther.objRoad, objEdge.objRoad):
					objEdge.intSign = Sign.GIVE_WAY
					objEdge.fltLine = maxf(objEdge.fltLeave - 0.6, objEdge.fltStart)


## The bus stops, on the Edges that pass them (CityBusStops).
func _add_stops(arrCells: Array[CityCellData]) -> void:
	var intBus: int = TrafficFleet.objNow.kind_of(TrafficFleet.Role.BUS)
	if intBus < 0:
		return
	var vc3Bus: Vector3 = TrafficFleet.objNow.size_of(intBus)
	for objData: CityCellData in arrCells:
		var vc2Shift: Vector2 = Vector2(objData.fltOriginX - fltBaseX, objData.fltOriginZ - fltBaseZ)
		for objStop: CityBusStops.Stop in objData.arrBusStops:
			var arrOn: Array = place(objStop.spot(0.0, -vc3Bus.x * 0.5 - FLT_KERB_GAP) + vc2Shift, objStop.vc2Way, false)
			if arrOn.is_empty():
				continue
			var objEdge: Edge = arrEdges[arrOn[0]]
			# Room to stop clear of the junctions at both ends.
			var fltFrom: float = objEdge.fltStart + vc3Bus.z * 0.5
			var fltTo: float = objEdge.fltLine - vc3Bus.z * 0.5
			if not objEdge.bolWide or arrOn[1] < fltFrom or arrOn[1] > fltTo:
				continue
			objEdge.pckStops.append(Vector2(arrOn[1], arrOn[2]))
			objEdge.pckStops.sort()


# ---------------------------------------------------------------- the highways

func _add_highways(arrCells: Array[CityCellData], resSettings: TrafficSettings) -> void:
	var dicSeen: Dictionary[String, bool] = {}
	var vc2Middle: Vector2 = Vector2.ONE * CityGen.cell_size() * 0.5
	for objData: CityCellData in arrCells:
		var vc2Shift: Vector2 = Vector2(objData.fltOriginX - fltBaseX, objData.fltOriginZ - fltBaseZ)
		for arrNear: Array in objData.arrRoutes:
			var objRoute: CityHighways.Route = arrNear[0]
			if objRoute.bolWall or dicSeen.has(objRoute.strKey):
				continue
			dicSeen[objRoute.strKey] = true
			_add_route(objRoute, vc2Shift + (arrNear[1] as Vector2), vc2Middle, resSettings)
		for arrNear: Array in objData.arrInterchanges:
			var objX: CityHighways.Interchange = arrNear[0]
			if objX.bolWall or dicSeen.has("x" + objX.strKey):
				continue
			dicSeen["x" + objX.strKey] = true
			_add_links(objX, vc2Shift + (arrNear[1] as Vector2), resSettings)


## The junction where a carriageway meets an interchange (bolIn: the one going into it).
func _gate(strInterchange: String, strRoute: String, bolIn: bool, vc2At: Vector2) -> int:
	var strKey: String = "%s|%s|%s" % [strInterchange, strRoute, "in" if bolIn else "out"]
	if not _dicGates.has(strKey):
		_dicGates[strKey] = _highway_junction(vc2At)
	return _dicGates[strKey]


func _highway_junction(vc2At: Vector2) -> int:
	var objNew: Junction = Junction.new()
	objNew.vc2At = vc2At
	objNew.bolHighway = true
	arrJunctions.append(objNew)
	return arrJunctions.size() - 1


func _add_highway_edge(objEdge: Edge, resSettings: TrafficSettings) -> void:
	objEdge.bolHighway = true
	objEdge.bolWide = true
	objEdge.fltSpeed = resSettings.fltHighwaySpeed
	objEdge.finish()
	fltHighways += objEdge.fltLength
	if objEdge.fltTilt < 6.0:
		objEdge.fltTilt = 12.0
	arrJunctions[objEdge.intFrom].pckOut.append(arrEdges.size())
	arrJunctions[objEdge.intTo].pckIn.append(arrEdges.size())
	arrEdges.append(objEdge)


## Both carriageways of the parts of a highway that are near.
func _add_route(objRoute: CityHighways.Route, vc2Shift: Vector2, vc2Middle: Vector2, resSettings: TrafficSettings) -> void:
	var intFirst: int = -1
	var intLast: int = objRoute.pckC.size() - 1
	for intK: int in range(intLast + 2):
		var bolNear: bool = intK <= intLast and (objRoute.pckC[intK] + vc2Shift).distance_to(vc2Middle) < FLT_HIGHWAY_REACH \
			and objRoute.pckS[intK] >= objRoute.fltDeck0 and objRoute.pckS[intK] <= objRoute.fltDeck1
		if bolNear:
			if intFirst < 0:
				intFirst = intK
			continue
		if intFirst >= 0 and intK - intFirst > 2:
			_add_carriageways(objRoute, vc2Shift, intFirst, intK - 1, resSettings)
		intFirst = -1


func _add_carriageways(objRoute: CityHighways.Route, vc2Shift: Vector2, intK0: int, intK1: int, resSettings: TrafficSettings) -> void:
	for bolBack: bool in [false, true]:
		var objEdge: Edge = Edge.new()
		# The side of the route this traffic is on.
		var bolRight: bool = (fltKeep > 0.0) != bolBack
		for intStep: int in range(intK1 - intK0 + 1):
			var intK: int = intK1 - intStep if bolBack else intK0 + intStep
			var fltTop: float = objRoute.pckTopR[intK] if bolRight else objRoute.pckTopL[intK]
			var fltStreet: float = objRoute.on_street(objRoute.pckS[intK])
			if fltStreet > 0.0:
				var vc2At: Vector2 = objRoute.pckC[intK] + vc2Shift
				fltTop = lerpf(fltTop, CityGen.ground_height(fltBaseX + vc2At.x, fltBaseZ + vc2At.y) + 0.04, fltStreet)
			objEdge.pckP.append(objRoute.pckC[intK] + vc2Shift)
			objEdge.pckL.append(fltTop)
			objEdge.pckR.append(fltTop)
		for intLane: int in range(3):
			objEdge.pckLanes.append((CityHighways.FLT_FIRST_LANE + CityHighways.FLT_LANE * (float(intLane) + 0.5)) * fltKeep)
		var fltIn: float = CityHighways.FLT_MEDIAN_EDGE + 1.4
		var fltOut: float = objRoute.fltHalf - CityHighways.FLT_PARAPET - 1.4
		objEdge.fltLeast = fltIn if fltKeep > 0.0 else -fltOut
		objEdge.fltMost = fltOut if fltKeep > 0.0 else -fltIn
		var bolEndsAtGate: bool = (intK0 == 0 and objRoute.fltTerm0 < 0.0) if bolBack else (intK1 == objRoute.pckC.size() - 1 and objRoute.fltTerm1 < 0.0)
		var bolStartsAtGate: bool = (intK1 == objRoute.pckC.size() - 1 and objRoute.fltTerm1 < 0.0) if bolBack else (intK0 == 0 and objRoute.fltTerm0 < 0.0)
		var strAhead: String = CityHighways._key3(objRoute.arrStart if bolBack else objRoute.arrEnd)
		var strBehind: String = CityHighways._key3(objRoute.arrEnd if bolBack else objRoute.arrStart)
		objEdge.intFrom = _gate(strBehind, objRoute.strKey, false, objEdge.pckP[0]) if bolStartsAtGate else _highway_junction(objEdge.pckP[0])
		objEdge.intTo = _gate(strAhead, objRoute.strKey, true, objEdge.pckP[-1]) if bolEndsAtGate else _highway_junction(objEdge.pckP[-1])
		_add_highway_edge(objEdge, resSettings)


func _add_links(objX: CityHighways.Interchange, vc2Shift: Vector2, resSettings: TrafficSettings) -> void:
	for objLink: CityHighways.Link in objX.arrLinks:
		var objEdge: Edge = Edge.new()
		for intK: int in range(objLink.pckC.size()):
			# The outside link's lane moves over a little on the way (CityHighwayMesh).
			var fltDrift: float = 0.0 if objLink.bolInner else CityHighwayMesh.lane_drift(objLink, intK)
			objEdge.pckP.append(objLink.pckC[intK] + vc2Shift - objLink.pckN[intK] * -fltDrift)
			objEdge.pckL.append(objLink.pckTop[intK])
			objEdge.pckR.append(objLink.pckTop[intK])
		var fltRoom: float = objLink.fltWidth * 0.5 - 1.3
		objEdge.fltLeast = -fltRoom
		objEdge.fltMost = fltRoom
		for intLane: int in range(2) if objLink.bolInner else range(2, 3):
			objEdge.pckLanes.append((CityHighways.FLT_FIRST_LANE + CityHighways.FLT_LANE * (float(intLane) + 0.5) - objLink.fltOffset) * fltKeep)
		objEdge.intFrom = _gate(objX.strKey, objX.arrRoutes[objLink.intFrom].strKey, true, objEdge.pckP[0])
		objEdge.intTo = _gate(objX.strKey, objX.arrRoutes[objLink.intTo].strKey, false, objEdge.pckP[-1])
		_add_highway_edge(objEdge, resSettings)


# ---------------------------------------------------------------- through a junction

## How far round a roundabout it is from one Edge to another, radians, between their outside lanes.
func ring_sweep(intIn: int, intOut: int) -> float:
	var objIn: Edge = arrEdges[intIn]
	var objOut: Edge = arrEdges[intOut]
	var vc2C: Vector2 = arrJunctions[objIn.intTo].vc2At
	var fltFrom: float = (objIn.point(objIn.fltLeave, objIn.pckLanes[-1]) - vc2C).angle()
	var fltTo: float = (objOut.point(objOut.fltStart, objOut.pckLanes[-1]) - vc2C).angle()
	# Anticlockwise from above where traffic keeps right. The next road along may be too close to turn
	# straight into: once round first.
	var fltSweep: float = fposmod((fltTo - fltFrom) * -fltKeep, TAU)
	return fltSweep if fltSweep >= 0.5 else fltSweep + TAU


## Whether the way round from one Edge to another is by the inner lane.
func ring_inside(intIn: int, intOut: int) -> bool:
	return ring_sweep(intIn, intOut) > FLT_RING_FAR


## The way round a roundabout from vc2A, going vc2In, to vc2B and off along vc2Out: into the middle of a
## lane, along it, and out across the outer one just before the exit.
func _go_round(objTurn: Edge, objHere: Junction, vc2A: Vector2, vc2In: Vector2, vc2B: Vector2, vc2Out: Vector2, fltAbout: float) -> void:
	var vc2C: Vector2 = objHere.vc2At
	var bolInside: bool = fltAbout > FLT_RING_FAR
	var fltR: float = objHere.fltRing * (FLT_RING_INNER if bolInside else FLT_RING_OUTER)
	var fltSwing: float = FLT_RING_SWING_INNER if bolInside else FLT_RING_SWING_OUTER
	var fltFrom: float = (vc2A - vc2C).angle()
	# These lanes' own sweep, as many times round as fltAbout.
	var fltSweep: float = fltAbout + wrapf(((vc2B - vc2C).angle() - fltFrom) * -fltKeep - fltAbout, -PI, PI)
	if fltSweep < fltSwing * 2.0 + 0.1:
		# Off again at once: one curve.
		_curve(objTurn.pckP, vc2A, vc2In, vc2B, vc2Out, 10)
	else:
		var intSteps: int = maxi(1, ceili((fltSweep - fltSwing * 2.0) / 0.2))
		for intK: int in range(intSteps + 1):
			var fltAngle: float = fltFrom - fltKeep * lerpf(fltSwing, fltSweep - fltSwing, float(intK) / float(intSteps))
			var vc2Spoke: Vector2 = Vector2.from_angle(fltAngle)
			var vc2On: Vector2 = vc2C + vc2Spoke * fltR
			var vc2Along: Vector2 = Vector2(vc2Spoke.y, -vc2Spoke.x) * fltKeep
			if intK == 0:
				_curve(objTurn.pckP, vc2A, vc2In, vc2On, vc2Along, 6)
			else:
				objTurn.pckP.append(vc2On)
			if intK == intSteps:
				objTurn.pckP.remove_at(objTurn.pckP.size() - 1) # The curve starts with it.
				_curve(objTurn.pckP, vc2On, vc2Along, vc2B, vc2Out, 6)
	objTurn.pckRound = PackedFloat32Array([0.0])
	for intK: int in range(1, objTurn.pckP.size()):
		objTurn.pckRound.append(objTurn.pckRound[intK - 1] - (objTurn.pckP[intK - 1] - vc2C).angle_to(objTurn.pckP[intK] - vc2C) * fltKeep)


## Adds a smooth curve from vc2A, going vc2In, to vc2B, going vc2Out.
static func _curve(pckP: PackedVector2Array, vc2A: Vector2, vc2In: Vector2, vc2B: Vector2, vc2Out: Vector2, intSteps: int) -> void:
	var fltHandle: float = vc2A.distance_to(vc2B) * 0.4
	for intK: int in range(intSteps + 1):
		pckP.append(vc2A.bezier_interpolate(vc2A + vc2In * fltHandle, vc2B - vc2Out * fltHandle, vc2B, float(intK) / float(intSteps)))


## The way through a junction, from one Edge's lane to another's: an Edge too, with its one lane at 0.
## bolLong: for a bus or a lorry, which goes further out before it turns, to keep its back wheels off the kerb.
func turn(intIn: int, fltLaneIn: float, intOut: int, fltLaneOut: float, bolLong: bool = false) -> Edge:
	var objIn: Edge = arrEdges[intIn]
	var objOut: Edge = arrEdges[intOut]
	var objHere: Junction = arrJunctions[objIn.intTo]
	var vc2A: Vector2 = objIn.point(objIn.fltLeave, fltLaneIn)
	var vc2B: Vector2 = objOut.point(objOut.fltStart, fltLaneOut)
	var vc2In: Vector2 = objIn.way(objIn.fltLeave)
	var vc2Out: Vector2 = objOut.way(objOut.fltStart)
	var objTurn: Edge = Edge.new()
	objTurn.intFrom = objIn.intTo
	objTurn.intTo = objIn.intTo
	objTurn.pckLanes = PackedFloat32Array([0.0])
	objTurn.fltLeast = -1.0
	objTurn.fltMost = 1.0
	objTurn.fltSpeed = minf(objIn.fltSpeed, objOut.fltSpeed)
	objTurn.bolHighway = objHere.bolHighway
	if objHere.fltRing > 0.0:
		_go_round(objTurn, objHere, vc2A, vc2In, vc2B, vc2Out, ring_sweep(intIn, intOut))
	else:
		var fltHandle: float = vc2A.distance_to(vc2B) * (0.36 if vc2In.dot(vc2Out) > 0.8 else (FLT_HANDLE_LONG if bolLong else 0.5))
		if vc2In.dot(vc2Out) < -0.8:
			fltHandle = maxf(fltHandle, 6.0)
		for intK: int in range(11):
			objTurn.pckP.append(vc2A.bezier_interpolate(vc2A + vc2In * fltHandle, vc2B - vc2Out * fltHandle, vc2B, float(intK) / 10.0))
	objTurn.finish()
	var bolGround: bool = not objHere.bolHighway and objIn.objRoad.intDeck == CityCellData.Deck.GROUND and objOut.objRoad.intDeck == CityCellData.Deck.GROUND
	var fltHeightA: float = objIn.height(objIn.fltLeave, fltLaneIn)
	var fltHeightB: float = objOut.height(objOut.fltStart, fltLaneOut)
	for intK: int in range(objTurn.pckP.size()):
		var fltHeight: float = lerpf(fltHeightA, fltHeightB, objTurn.pckS[intK] / maxf(objTurn.fltLength, 0.01))
		if bolGround and intK > 0 and intK < objTurn.pckP.size() - 1:
			fltHeight = _ground(objTurn.pckP[intK])
		objTurn.pckL.append(fltHeight)
		objTurn.pckR.append(fltHeight)
	return objTurn


# ---------------------------------------------------------------- finding a place on it

func _note(intEdge: int) -> void:
	var objEdge: Edge = arrEdges[intEdge]
	for vc2P: Vector2 in objEdge.pckP:
		var vc2iKey: Vector2i = Vector2i((vc2P / FLT_BUCKET).floor())
		var pckIn: PackedInt32Array = dicBuckets.get(vc2iKey, PackedInt32Array())
		if not pckIn.has(intEdge):
			pckIn.append(intEdge)
			dicBuckets[vc2iKey] = pckIn


## The place on the Edge that passes nearest vc2At going vc2Way, on a highway or not: [Edge's number,
## distance along it, sideways], or empty if none is within fltFar.
func place(vc2At: Vector2, vc2Way: Vector2, bolHighway: bool, fltFar: float = 3.0) -> Array:
	var arrOut: Array = []
	var fltBest: float = fltFar + 30.0
	var vc2iKey: Vector2i = Vector2i((vc2At / FLT_BUCKET).floor())
	var dicSeen: Dictionary[int, bool] = {}
	for intZ: int in range(-1, 2):
		for intX: int in range(-1, 2):
			for intE: int in dicBuckets.get(vc2iKey + Vector2i(intX, intZ), PackedInt32Array()):
				var objEdge: Edge = arrEdges[intE]
				if dicSeen.has(intE) or objEdge.bolHighway != bolHighway:
					continue
				dicSeen[intE] = true
				for intK: int in range(objEdge.pckP.size() - 1):
					var vc2On: Vector2 = CityGeom.closest_on_segment(vc2At, objEdge.pckP[intK], objEdge.pckP[intK + 1])
					var vc2D: Vector2 = (objEdge.pckP[intK + 1] - objEdge.pckP[intK]).normalized()
					if vc2D.dot(vc2Way) < 0.7:
						continue
					var fltSide: float = vc2D.cross(vc2At - vc2On)
					var fltPast: float = absf(vc2D.dot(vc2At - vc2On))
					var fltOver: float = maxf(maxf(objEdge.fltLeast - fltSide, fltSide - objEdge.fltMost), 0.0) + fltPast
					if fltOver > fltFar or fltOver + absf(fltSide) >= fltBest:
						continue
					fltBest = fltOver + absf(fltSide)
					arrOut = [intE, objEdge.pckS[intK] + objEdge.pckP[intK].distance_to(vc2On), fltSide]
	return arrOut
