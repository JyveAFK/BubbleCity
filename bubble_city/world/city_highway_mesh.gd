class_name CityHighwayMesh
extends RefCounted
## The big highways in 3D (CityHighways): the decks with their median, parapets, lane lines and
## lamps, on pillars where they are raised and filled down to the ground where they are low;
## the on/off ramps beside them; and the interchanges' links. A route is cut into short
## stretches and each cell draws the ones whose middle is inside it, so every stretch is drawn
## once and neighbouring cells meet exactly. Runs on a worker thread: only fills
## CityMeshBuilder arrays.
##
## Nothing may stand where a car drives: parapets are left out where a ramp's lane leaves the
## deck and where two links split or join (they end in a rounded nose there), pillars where a road crosses underneath, where a
## giant wall's side road does (CityHighways.Pass) or where another link runs below (bubble_city/tools/check_highways.gd drives a car's shape along all of it).
##
## Surfaces: deck tops in "roads" (the road shader, wet like the streets), lane lines in
## "markings", concrete, pillars and lamps in "highway" (drawn to the horizon); all but the
## lamps are collision too. The street-level roads round the highways are ordinary streets
## (CityHighwayStreets, drawn by CityStreets).

const FLT_PARAPET_HEIGHT: float = 1.1
const FLT_MEDIAN_THICK: float = 1.4
const FLT_LINE: float = 0.3
const Y_MARK: float = 0.04
## Pillars and lamps stand on every so many stretches.
const INT_PILLAR_EVERY: int = 3
const INT_LAMP_EVERY: int = 3
const FLT_LAMP_HEIGHT: float = 7.5

const COL_ASPHALT: Color = Color(0.07, 0.07, 0.08, 0.0)
const COL_CONCRETE: Color = Color(0.34, 0.34, 0.36, 0.0)
const COL_CONCRETE_DARK: Color = Color(0.17, 0.17, 0.19, 0.0)
const COL_WHITE: Color = Color(0.85, 0.85, 0.82, 0.18)
const COL_YELLOW: Color = Color(0.95, 0.72, 0.15, 0.22)
const COL_POLE: Color = Color(0.14, 0.14, 0.16, 0.0)
const COL_LAMP: Color = Color(1.0, 0.72, 0.38, 3.0)


## The builders written to, and the ground.
class Out:
	extends RefCounted
	var objRoads: CityMeshBuilder
	var objMarks: CityMeshBuilder
	var objHigh: CityMeshBuilder
	var objCol: CityMeshBuilder
	var objGround: CityMeshBuilder

	func ground(vc2P: Vector2) -> float:
		return objGround.ground_at(vc2P.x, vc2P.y)


## One end of a stretch: its middle, the unit vector sideways offsets are measured along, and
## the surface height.
class Cut:
	extends RefCounted
	var vc2C: Vector2
	var vc2N: Vector2
	var fltTop: float = 0.0
	## Tilt across it (a ramp's foot lies on a sloping street): metres up per metre sideways,
	## measured from fltLevel.
	var fltTilt: float = 0.0
	var fltLevel: float = 0.0

	func at(fltSide: float) -> Vector2:
		return vc2C + vc2N * fltSide

	func at3(fltSide: float, fltUp: float = 0.0) -> Vector3:
		var vc2P: Vector2 = vc2C + vc2N * fltSide
		return Vector3(vc2P.x, fltTop + fltTilt * (fltSide - fltLevel) + fltUp, vc2P.y)


static func build(objData: CityCellData, dicB: Dictionary[String, CityMeshBuilder]) -> void:
	var objWalls: CityHighways = CityGen.objLayout.objWalls
	if objData.arrRoutes.is_empty() and objData.arrInterchanges.is_empty() and not objWalls.objSeaWall.enabled():
		return
	var objOut: Out = Out.new()
	objOut.objRoads = dicB["roads"]
	objOut.objMarks = dicB["markings"]
	objOut.objHigh = dicB["highway"]
	objOut.objCol = dicB["collision"]
	objOut.objGround = dicB["ground"]
	var arrAll: Array[CityMeshBuilder] = [objOut.objRoads, objOut.objMarks, objOut.objHigh, objOut.objCol]
	var arrWas: Array[bool] = []
	for objB: CityMeshBuilder in arrAll:
		arrWas.append(objB.bolTerrain)
		objB.bolTerrain = false # Heights here are absolute.
	for arrNear: Array in objData.arrRoutes:
		if (arrNear[0] as CityHighways.Route).bolWall:
			CityWallMesh.route(objData, objWalls, arrNear[0], arrNear[1], objOut)
		else:
			_route(objData, arrNear[0], arrNear[1], objOut)
	for arrNear: Array in objData.arrInterchanges:
		if (arrNear[0] as CityHighways.Interchange).bolWall:
			CityWallMesh.corner(objData, objWalls, arrNear[0], arrNear[1], objOut)
		else:
			_interchange(objData, arrNear[0], arrNear[1], objOut)
	if objWalls.objSeaWall.enabled():
		CityWallMesh.sea_wall(objData, objWalls, objOut)
	for intI: int in range(arrAll.size()):
		arrAll[intI].bolTerrain = arrWas[intI]


static func _cut(vc2C: Vector2, vc2N: Vector2, fltTop: float) -> Cut:
	var objCut: Cut = Cut.new()
	objCut.vc2C = vc2C
	objCut.vc2N = vc2N
	objCut.fltTop = fltTop
	return objCut


static func _mine(objData: CityCellData, vc2P: Vector2) -> bool:
	return CityGeom.contains_convex(objData.pckPolygon, vc2P)


# ---------------------------------------------------------------- pieces everything is made of

## A strip of road surface between two cuts, from sideways fltIn to fltOut at each.
static func _surface(objA: Cut, objB: Cut, fltInA: float, fltOutA: float, fltInB: float, fltOutB: float, objOut: Out) -> void:
	for objTo: CityMeshBuilder in [objOut.objRoads, objOut.objCol]:
		objTo.quad_out(objA.at3(fltInA), objA.at3(fltOutA), objB.at3(fltOutB), objB.at3(fltInB), Vector3.UP, COL_ASPHALT)


## The underside's height at an edge: a girder where the deck stands clear of the ground, fill
## down to the ground where it is low.
static func _bottom(fltTop: float, fltGround: float, fltThick: float) -> float:
	if fltTop - fltGround > fltThick + 0.5:
		return fltTop - fltThick
	return minf(fltGround, fltTop) - 0.5


## The side of a deck along sideways fltSide, facing fltFace (1 or -1 along the offsets).
static func _side(objA: Cut, objB: Cut, fltSideA: float, fltSideB: float, fltFace: float, fltThick: float, objOut: Out) -> void:
	var fltBa: float = _bottom(objA.fltTop, objOut.ground(objA.at(fltSideA)), fltThick) - objA.fltTop
	var fltBb: float = _bottom(objB.fltTop, objOut.ground(objB.at(fltSideB)), fltThick) - objB.fltTop
	var vc3Out: Vector3 = Vector3(objA.vc2N.x, 0.0, objA.vc2N.y) * fltFace
	for objTo: CityMeshBuilder in [objOut.objHigh, objOut.objCol]:
		objTo.quad_out(objA.at3(fltSideA), objB.at3(fltSideB), objB.at3(fltSideB, fltBb), objA.at3(fltSideA, fltBa), vc3Out, COL_CONCRETE)


static func _under(objA: Cut, objB: Cut, fltInA: float, fltOutA: float, fltInB: float, fltOutB: float, fltThick: float, objOut: Out) -> void:
	if objA.fltTop - objOut.ground(objA.vc2C) < fltThick + 0.5 or objB.fltTop - objOut.ground(objB.vc2C) < fltThick + 0.5:
		return
	objOut.objHigh.quad_out(objA.at3(fltInA, -fltThick), objA.at3(fltOutA, -fltThick), objB.at3(fltOutB, -fltThick), objB.at3(fltInB, -fltThick),
		Vector3.DOWN, COL_CONCRETE_DARK)


static func _barrier(objA: Cut, objB: Cut, fltSideA: float, fltSideB: float, fltThick: float, objOut: Out) -> void:
	for objTo: CityMeshBuilder in [objOut.objHigh, objOut.objCol]:
		objTo.wall(objA.at(fltSideA), objB.at(fltSideB), objA.fltTop, objB.fltTop, FLT_PARAPET_HEIGHT, fltThick, COL_CONCRETE)


## A painted line at a sideways offset (it may drift from fltSideA to fltSideB). Dashed: only
## the first part of the stretch.
static func _line(objA: Cut, objB: Cut, fltSideA: float, fltSideB: float, bolDash: bool, colIn: Color, objOut: Out) -> void:
	var fltH: float = FLT_LINE * 0.5
	var objEnd: Cut = objB
	var fltEnd: float = fltSideB
	if bolDash:
		objEnd = _cut(objA.vc2C.lerp(objB.vc2C, 0.35), objA.vc2N.lerp(objB.vc2N, 0.35).normalized(), lerpf(objA.fltTop, objB.fltTop, 0.35))
		fltEnd = lerpf(fltSideA, fltSideB, 0.35)
	objOut.objMarks.quad_out(objA.at3(fltSideA - fltH, Y_MARK), objA.at3(fltSideA + fltH, Y_MARK), objEnd.at3(fltEnd + fltH, Y_MARK), objEnd.at3(fltEnd - fltH, Y_MARK),
		Vector3.UP, colIn)


## A lamp on the parapet at sideways fltSide, its head leaning in towards the lanes (an
## instance of CityInstanceKinds.HIGHWAY_LAMP, turned to lean along the cut's sideways axis).
static func _lamp(objA: Cut, fltSide: float, objOut: Out) -> void:
	var vc3In: Vector3 = Vector3(-signf(fltSide) * objA.vc2N.x, 0.0, -signf(fltSide) * objA.vc2N.y)
	var basLamp: Basis = Basis(vc3In, Vector3.UP, vc3In.cross(Vector3.UP))
	objOut.objHigh.instance(CityInstanceKinds.HIGHWAY_LAMP, Transform3D(basLamp, objA.at3(fltSide, FLT_PARAPET_HEIGHT)))


## A pillar under a deck fltWidth wide, with a beam across under the deck.
static func _pillar(objA: Cut, objB: Cut, fltSide: float, fltWidth: float, fltThick: float, objOut: Out) -> void:
	var vc2C: Vector2 = (objA.at(fltSide) + objB.at(fltSide)) * 0.5
	var fltUnder: float = (objA.fltTop + objB.fltTop) * 0.5 - fltThick
	var objRegion: CityRegion = CityGen.objLayout.objRegion
	var fltBase: float = objOut.ground(vc2C) - 1.0
	if objRegion.is_water(objOut.objGround.vc2Origin.x + vc2C.x, objOut.objGround.vc2Origin.y + vc2C.y):
		fltBase = objRegion.resPreset.fltWaterLevel - 6.0
	var fltBeam: float = 1.2
	if fltUnder - fltBeam - fltBase < 2.5:
		return
	# None on a placed road (CityRoadOverride) or its bridge, which run on underneath.
	if CityGen.objLayout.by_placed_road(objOut.objGround.vc2Origin.x + vc2C.x, objOut.objGround.vc2Origin.y + vc2C.y, CityGen.objLayout.resSettings.fltDiagonalWidth * 0.5 + 2.5):
		return
	var vc3Z: Vector3 = Vector3(objA.vc2N.x, 0.0, objA.vc2N.y)
	var vc3X: Vector3 = Vector3(-objA.vc2N.y, 0.0, objA.vc2N.x)
	var fltTop: float = fltUnder - fltBeam
	for objTo: CityMeshBuilder in [objOut.objHigh, objOut.objCol]:
		objTo.box(Vector3(vc2C.x, (fltBase + fltTop) * 0.5, vc2C.y), vc3X * 0.9, Vector3(0.0, (fltTop - fltBase) * 0.5, 0.0), vc3Z * 1.2, COL_CONCRETE)
		objTo.box(Vector3(vc2C.x, fltUnder - fltBeam * 0.5, vc2C.y), vc3X * 1.1, Vector3(0.0, fltBeam * 0.5, 0.0), vc3Z * (fltWidth * 0.42), COL_CONCRETE_DARK)


# ---------------------------------------------------------------- routes

static func _route(objData: CityCellData, objRoute: CityHighways.Route, vc2Shift: Vector2, objOut: Out) -> void:
	var intLast: int = objRoute.pckC.size() - 1
	var arrThrough: Array[Array] = _through(objData, objRoute)
	for intK: int in range(intLast):
		if not _mine(objData, (objRoute.pckC[intK] + objRoute.pckC[intK + 1]) * 0.5 + vc2Shift):
			continue
		var fltMid: float = (objRoute.pckS[intK] + objRoute.pckS[intK + 1]) * 0.5
		if fltMid < objRoute.fltDeck0 or fltMid > objRoute.fltDeck1:
			continue # Past where it ends at a wall.
		var arrA: Array[Cut] = _route_cuts(objRoute, vc2Shift, intK, objOut)
		var arrB: Array[Cut] = _route_cuts(objRoute, vc2Shift, intK + 1, objOut)
		var bolLevel: bool = absf(arrA[0].fltTop - arrA[1].fltTop) < 0.3 and absf(arrB[0].fltTop - arrB[1].fltTop) < 0.3
		if bolLevel:
			# One median down the middle, standing on the higher side.
			var objMa: Cut = _cut(arrA[0].vc2C, arrA[0].vc2N, minf(arrA[0].fltTop, arrA[1].fltTop))
			var objMb: Cut = _cut(arrB[0].vc2C, arrB[0].vc2N, minf(arrB[0].fltTop, arrB[1].fltTop))
			_barrier(objMa, objMb, 0.0, 0.0, FLT_MEDIAN_THICK, objOut)
		for intSide: int in range(2):
			_carriageway(objRoute, arrA[intSide], arrB[intSide], intK, bolLevel, arrThrough, objOut)
			if not objRoute.pckRamps.is_empty():
				_ramp(objRoute, arrA[intSide], arrB[intSide], intK, objOut)
		# The girders' ends at the gates, where the thinner links take over.
		if (intK == 0 and objRoute.fltTerm0 < 0.0) or (intK == intLast - 1 and objRoute.fltTerm1 < 0.0):
			for objEnd: Cut in (arrA if intK == 0 else arrB):
				var vc3Out: Vector3 = Vector3(objRoute.pckT[intK].x, 0.0, objRoute.pckT[intK].y) * (-1.0 if intK == 0 else 1.0)
				objOut.objHigh.quad_out(objEnd.at3(0.0), objEnd.at3(objRoute.fltHalf), objEnd.at3(objRoute.fltHalf, -CityHighways.FLT_DECK_THICKNESS),
					objEnd.at3(0.0, -CityHighways.FLT_DECK_THICKNESS), vc3Out, COL_CONCRETE)


## The giant walls a highway goes through (CityHighways.Pass) in or near a district: [the wall's Route, its shift].
static func _through(objData: CityCellData, objRoute: CityHighways.Route) -> Array[Array]:
	var arrOut: Array[Array] = []
	if objRoute.pckWalls.is_empty():
		return arrOut
	for arrNear: Array in objData.arrRoutes:
		for objPass: CityHighways.Pass in (arrNear[0] as CityHighways.Route).arrPasses:
			if objPass.objHighway.strKey == objRoute.strKey:
				arrOut.append(arrNear)
				break
	return arrOut


## How far a spot in a district is from the middle of the walls in arrThrough, metres (INF: none near).
static func _wall_gap(arrThrough: Array[Array], vc2At: Vector2) -> float:
	var fltBest: float = INF
	for arrWall: Array in arrThrough:
		fltBest = minf(fltBest, CityHighways._gap_from(arrWall[0], vc2At - (arrWall[1] as Vector2)))
	return fltBest


## A route's cuts at point intK: the right carriageway's (offsets to the right), then the
## left one's (offsets to the left).
static func _route_cuts(objRoute: CityHighways.Route, vc2Shift: Vector2, intK: int, objOut: Out) -> Array[Cut]:
	var vc2C: Vector2 = objRoute.pckC[intK] + vc2Shift
	var vc2N: Vector2 = CityHighways.right_of(objRoute.pckT[intK])
	var arrOut: Array[Cut] = [_cut(vc2C, vc2N, objRoute.pckTopR[intK]), _cut(vc2C, -vc2N, objRoute.pckTopL[intK])]
	# Where it comes down to the street at a wall it lies on the ground, whichever way that tilts.
	var fltStreet: float = objRoute.on_street(objRoute.pckS[intK])
	if fltStreet > 0.0:
		for objCut: Cut in arrOut:
			var fltIn: float = objOut.ground(vc2C)
			var fltOut: float = objOut.ground(objCut.at(objRoute.fltHalf))
			objCut.fltLevel = objRoute.fltHalf * 0.5
			objCut.fltTop = lerpf(objCut.fltTop, maxf((fltIn + fltOut) * 0.5, objOut.ground(objCut.at(objCut.fltLevel))) + 0.04, fltStreet)
			objCut.fltTilt = (fltOut - fltIn) / objRoute.fltHalf * fltStreet
	return arrOut


## True where a ramp's lane crosses the deck's edge, so there is no parapet.
static func _ramp_mouth(objRoute: CityHighways.Route, intK: int) -> bool:
	var fltU0: float = objRoute.ramp_u(objRoute.pckS[intK])
	var fltU1: float = objRoute.ramp_u(objRoute.pckS[intK + 1])
	return maxf(fltU0, fltU1) > CityHighways.FLT_RAMP_CLEAR and minf(fltU0, fltU1) < CityHighways.FLT_RAMP_OUT


static func _carriageway(objRoute: CityHighways.Route, objA: Cut, objB: Cut, intK: int, bolLevel: bool, arrThrough: Array[Array], objOut: Out) -> void:
	var fltHalf: float = objRoute.fltHalf
	var fltThick: float = CityHighways.FLT_DECK_THICKNESS
	_surface(objA, objB, 0.0, fltHalf, 0.0, fltHalf, objOut)
	_side(objA, objB, fltHalf, fltHalf, 1.0, fltThick, objOut)
	_side(objA, objB, 0.0, 0.0, -1.0, fltThick, objOut)
	_under(objA, objB, 0.0, fltHalf, 0.0, fltHalf, fltThick, objOut)
	if not bolLevel:
		var fltMid: float = CityHighways.FLT_MEDIAN_EDGE - CityHighways.FLT_PARAPET * 0.5
		_barrier(objA, objB, fltMid, fltMid, CityHighways.FLT_PARAPET, objOut)
	var bolMouth: bool = _ramp_mouth(objRoute, intK)
	var fltEdge: float = fltHalf - CityHighways.FLT_PARAPET * 0.5
	if not bolMouth:
		_barrier(objA, objB, fltEdge, fltEdge, CityHighways.FLT_PARAPET, objOut)
		# None inside a wall's gate: they would come up to its roof.
		if intK % INT_LAMP_EVERY == 0 and (arrThrough.is_empty() or _wall_gap(arrThrough, objA.at(fltEdge)) > CityHighways.FLT_PASS_FOOT):
			_lamp(objA, fltEdge, objOut)
	# Lines: the inner edge, two between the lanes, the outer edge (dashed beside a ramp's lane).
	var fltFirst: float = CityHighways.FLT_FIRST_LANE
	var fltU: float = objRoute.ramp_u((objRoute.pckS[intK] + objRoute.pckS[intK + 1]) * 0.5)
	_line(objA, objB, fltFirst, fltFirst, false, COL_YELLOW, objOut)
	for intLane: int in range(1, 3):
		_line(objA, objB, fltFirst + CityHighways.FLT_LANE * float(intLane), fltFirst + CityHighways.FLT_LANE * float(intLane), true, COL_WHITE, objOut)
	var fltOuter: float = fltFirst + CityHighways.FLT_LANE * 3.0
	_line(objA, objB, fltOuter, fltOuter, fltU > CityHighways.FLT_RAMP_CLEAR and fltU < CityHighways.FLT_RAMP_ZONE, COL_WHITE, objOut)
	if intK % INT_PILLAR_EVERY == 1:
		for fltX: float in objRoute.pckCross:
			if absf(fltX - (objRoute.pckS[intK] + objRoute.pckS[intK + 1]) * 0.5) < CityHighways.FLT_CROSS_WIDTH * 0.5 + 4.0:
				return
		# Nor on a wall's side road, which runs on under the deck.
		if not arrThrough.is_empty():
			var fltRoad: float = (arrThrough[0][0] as CityHighways.Route).fltHalf + CityHighways.FLT_WALL_FRONT
			if absf(_wall_gap(arrThrough, (objA.at(fltHalf * 0.5) + objB.at(fltHalf * 0.5)) * 0.5) - fltRoad) < CityHighways.FLT_FRONTAGE_WIDTH * 0.5 + 3.0:
				return
		_pillar(objA, objB, fltHalf * 0.5, fltHalf, fltThick, objOut)


## The stretch of ramp beside one carriageway: level with the deck while its lane moves out
## across the edge, then down beside it to the street.
static func _ramp(objRoute: CityHighways.Route, objA: Cut, objB: Cut, intK: int, objOut: Out) -> void:
	var fltU0: float = objRoute.ramp_u(objRoute.pckS[intK])
	var fltU1: float = objRoute.ramp_u(objRoute.pckS[intK + 1])
	if minf(fltU0, fltU1) > CityHighways.FLT_RAMP_OUT or maxf(fltU0, fltU1) < CityHighways.FLT_RAMP_FOOT:
		return
	var fltWide: float = CityHighways.FLT_RAMP_WIDTH * 0.5
	var fltHalf: float = objRoute.fltHalf
	var fltMidA: float = objRoute.ramp_side(fltU0)
	var fltMidB: float = objRoute.ramp_side(fltU1)
	var fltMeets: float = objRoute.ramp_top((objRoute.pckS[intK] + objRoute.pckS[intK + 1]) * 0.5, objA.vc2N.dot(CityHighways.right_of(objRoute.pckT[intK])) > 0.0)
	var objRa: Cut = _ramp_cut(objRoute, objA, fltU0, fltMidA, fltMeets, objOut)
	var objRb: Cut = _ramp_cut(objRoute, objB, fltU1, fltMidB, fltMeets, objOut)
	var fltPar: float = CityHighways.FLT_PARAPET
	var fltInA: float = maxf(fltMidA - fltWide, fltHalf)
	var fltInB: float = maxf(fltMidB - fltWide, fltHalf)
	var fltOutA: float = maxf(fltMidA + fltWide + fltPar, fltHalf)
	var fltOutB: float = maxf(fltMidB + fltWide + fltPar, fltHalf)
	if fltOutA - fltInA < 0.05 and fltOutB - fltInB < 0.05:
		return
	_surface(objRa, objRb, fltInA, fltOutA, fltInB, fltOutB, objOut)
	_side(objRa, objRb, fltOutA, fltOutB, 1.0, CityHighways.FLT_LINK_THICKNESS, objOut)
	_under(objRa, objRb, fltInA, fltOutA, fltInB, fltOutB, CityHighways.FLT_LINK_THICKNESS, objOut)
	var fltMid: float = (fltU0 + fltU1) * 0.5
	_line(objRa, objRb, fltMidA + 2.3, fltMidB + 2.3, false, COL_WHITE, objOut)
	if fltMid < CityHighways.FLT_RAMP_CLEAR:
		_line(objRa, objRb, fltMidA - 2.3, fltMidB - 2.3, false, COL_WHITE, objOut)
	if minf(fltU0, fltU1) < CityHighways.FLT_RAMP_FOOT + 10.0:
		return # Level with the street: open on both sides.
	_barrier(objRa, objRb, fltOutA - fltPar * 0.5, fltOutB - fltPar * 0.5, fltPar, objOut)
	if intK % INT_LAMP_EVERY == 0:
		_lamp(objRa, fltOutA - fltPar * 0.5, objOut)
	if fltMid < CityHighways.FLT_RAMP_CLEAR - 14.0:
		_side(objRa, objRb, fltInA, fltInB, -1.0, CityHighways.FLT_LINK_THICKNESS, objOut)
		_barrier(objRa, objRb, fltInA + 0.2, fltInB + 0.2, 0.4, objOut)
	if intK % INT_PILLAR_EVERY == 1 and fltMid < CityHighways.FLT_RAMP_CLEAR:
		_pillar(objRa, objRb, fltHalf + fltWide, CityHighways.FLT_RAMP_WIDTH, CityHighways.FLT_LINK_THICKNESS, objOut)


## fltMeets: the deck's height where the ramp leaves it.
static func _ramp_cut(objRoute: CityHighways.Route, objDeck: Cut, fltU: float, fltMid: float, fltMeets: float, objOut: Out) -> Cut:
	var fltG: float = objOut.ground(objDeck.at(fltMid)) + 0.03
	var fltRise: float = objRoute.ramp_rise(fltU)
	var objCut: Cut = _cut(objDeck.vc2C, objDeck.vc2N, lerpf(fltG, fltMeets if fltU < CityHighways.FLT_RAMP_CLEAR else objDeck.fltTop, fltRise))
	var fltWide: float = CityHighways.FLT_RAMP_WIDTH * 0.5
	objCut.fltTilt = (objOut.ground(objDeck.at(fltMid + fltWide)) - objOut.ground(objDeck.at(fltMid - fltWide))) / (fltWide * 2.0) * (1.0 - smoothstep(0.0, 0.3, fltRise))
	objCut.fltLevel = fltMid
	return objCut


# ---------------------------------------------------------------- interchanges

static func _interchange(objData: CityCellData, objX: CityHighways.Interchange, vc2Shift: Vector2, objOut: Out) -> void:
	for objLink: CityHighways.Link in objX.arrLinks:
		for intK: int in range(objLink.pckC.size() - 1):
			if _mine(objData, (objLink.pckC[intK] + objLink.pckC[intK + 1]) * 0.5 + vc2Shift):
				_link(objX, objLink, intK, vc2Shift, objOut)


## One stretch of a link, cut in two or more where it splits from or joins its neighbour, so
## both links' parapets start at the same spot.
static func _link(objX: CityHighways.Interchange, objLink: CityHighways.Link, intK: int, vc2Shift: Vector2, objOut: Out) -> void:
	var fltFrom: float = objLink.pckS[intK]
	var fltTo: float = objLink.pckS[intK + 1]
	var arrAt: Array[float] = [fltFrom]
	for fltAt: float in [objLink.fltJoin0, objLink.fltNose0, objLink.length() - objLink.fltNose1, objLink.length() - objLink.fltJoin1]:
		if fltAt > arrAt[-1] + 0.02 and fltAt < fltTo - 0.02:
			arrAt.append(fltAt)
	arrAt.append(fltTo)
	for intI: int in range(arrAt.size() - 1):
		_link_piece(objLink, arrAt[intI], arrAt[intI + 1], vc2Shift, objOut)
	var objA: Cut = _link_cut(objLink, fltFrom, vc2Shift)
	var objB: Cut = _link_cut(objLink, fltTo, vc2Shift)
	# The dashes between an inner link's lanes, one a stretch.
	if objLink.bolInner:
		var fltLine: float = CityHighways.FLT_FIRST_LANE - objLink.fltOffset + CityHighways.FLT_LANE
		_line(objA, objB, fltLine, fltLine, true, COL_WHITE, objOut)
	var fltPost: float = (-1.0 if objLink.bolInner else 1.0) * (objLink.fltWidth + CityHighways.FLT_PARAPET) * 0.5
	if intK % INT_LAMP_EVERY == 0 and not _over(objX, objLink, objA.vc2C - vc2Shift, objA.fltTop, true):
		_lamp(objA, fltPost, objOut)
	if intK % INT_PILLAR_EVERY == 1 and not _over(objX, objLink, (objA.vc2C + objB.vc2C) * 0.5 - vc2Shift, objA.fltTop, false):
		_pillar(objA, objB, 0.0, objLink.fltWidth, CityHighways.FLT_LINK_THICKNESS, objOut)


## A link's cut at any distance along it.
static func _link_cut(objLink: CityHighways.Link, fltS: float, vc2Shift: Vector2) -> Cut:
	var vc2C: Vector2 = objLink.point_at(fltS)
	return _cut(vc2C + vc2Shift, objLink.point_at(fltS, 1.0) - vc2C, objLink.top_at(fltS))


## The road between two spots of a link. Sideways is to the keep side; an inner link has its
## median side at minus its half width and splits from (or joins) its outer neighbour on its
## plus side, and an outer link the other way round.
static func _link_piece(objLink: CityHighways.Link, fltFrom: float, fltTo: float, vc2Shift: Vector2, objOut: Out) -> void:
	var objA: Cut = _link_cut(objLink, fltFrom, vc2Shift)
	var objB: Cut = _link_cut(objLink, fltTo, vc2Shift)
	var fltW: float = objLink.fltWidth * 0.5
	var fltPar: float = CityHighways.FLT_PARAPET
	var fltThick: float = CityHighways.FLT_LINK_THICKNESS
	var fltMid: float = (fltFrom + fltTo) * 0.5
	var fltBack: float = objLink.length() - fltMid
	var bolJoined: bool = fltMid < objLink.fltJoin0 or fltBack < objLink.fltJoin1
	var fltFree: float = -1.0 if objLink.bolInner else 1.0
	var fltShut: float = 0.0 if bolJoined else fltPar
	# The free side (no neighbour) has its parapet all the way.
	var fltLo: float = -(fltW + (fltPar if objLink.bolInner else fltShut))
	var fltHi: float = fltW + (fltShut if objLink.bolInner else fltPar)
	_surface(objA, objB, fltLo, fltHi, fltLo, fltHi, objOut)
	_side(objA, objB, fltLo, fltLo, -1.0, fltThick, objOut)
	_side(objA, objB, fltHi, fltHi, 1.0, fltThick, objOut)
	_under(objA, objB, fltLo, fltHi, fltLo, fltHi, fltThick, objOut)
	_barrier(objA, objB, fltFree * (fltW + fltPar * 0.5), fltFree * (fltW + fltPar * 0.5), fltPar, objOut)
	if not bolJoined:
		_barrier(objA, objB, -fltFree * (fltW + fltPar * 0.5), -fltFree * (fltW + fltPar * 0.5), fltPar, objOut)
	if not objLink.bolInner:
		if fltMid < objLink.fltNose0 and objLink.objWith0 != null:
			_gore(objLink, objLink.objWith0, true, fltFrom, fltTo, vc2Shift, objOut)
		elif fltBack < objLink.fltNose1 and objLink.objWith1 != null:
			_gore(objLink, objLink.objWith1, false, objLink.length() - fltTo, objLink.length() - fltFrom, vc2Shift, objOut)
	# Lines: they carry on from the carriageway's at the gates.
	if objLink.bolInner:
		var fltIn: float = CityHighways.FLT_FIRST_LANE - objLink.fltOffset
		_line(objA, objB, fltIn, fltIn, false, COL_YELLOW, objOut)
		_line(objA, objB, fltW - 0.25, fltW - 0.25, false, COL_WHITE, objOut)
	else:
		var fltA: float = _drift(objLink, fltFrom)
		var fltB: float = _drift(objLink, fltTo)
		_line(objA, objB, -fltW + 0.25 + fltA, -fltW + 0.25 + fltB, false, COL_WHITE, objOut)
		_line(objA, objB, -fltW + CityHighways.FLT_LANE + fltA, -fltW + CityHighways.FLT_LANE + fltB, false, COL_WHITE, objOut)


## What fills the space between an outer link and the inner one it splits from (bolStart) or
## joins, from fltNear to fltFar away from the end they share: road while they run flush, then
## a solid block as high as the parapets, with a rounded nose towards the traffic.
static func _gore(objLink: CityHighways.Link, objWith: CityHighways.Link, bolStart: bool, fltNear: float, fltFar: float, vc2Shift: Vector2, objOut: Out) -> void:
	const INT_ROUND: int = 8
	var fltThick: float = CityHighways.FLT_LINK_THICKNESS
	var fltJoin: float = objLink.fltJoin0 if bolStart else objLink.fltJoin1
	var fltNose: float = objLink.fltNose0 if bolStart else objLink.fltNose1
	var bolRoad: bool = (fltNear + fltFar) * 0.5 < fltJoin
	# The corners: this link's side and the other's, near and far.
	var arrC: Array[Vector3] = []
	for fltD: float in [fltNear, fltFar]:
		for objOf: CityHighways.Link in [objLink, objWith]:
			var vc2P: Vector2 = objOf.gap_edge(fltD, bolStart) + vc2Shift
			arrC.append(Vector3(vc2P.x, objOf.top_at(fltD if bolStart else objOf.length() - fltD), vc2P.y))
	var vc3Under: Vector3 = Vector3.DOWN * fltThick
	objOut.objHigh.quad_out(arrC[0] + vc3Under, arrC[1] + vc3Under, arrC[3] + vc3Under, arrC[2] + vc3Under, Vector3.DOWN, COL_CONCRETE_DARK)
	if bolRoad:
		# A little way in over both links, so no seam shows where their edges curve.
		var vc3Lap: Vector3 = Vector3.UP * 0.006
		var vc3N0: Vector3 = Vector3(arrC[1].x - arrC[0].x, 0.0, arrC[1].z - arrC[0].z).normalized() * 0.15
		var vc3N1: Vector3 = Vector3(arrC[3].x - arrC[2].x, 0.0, arrC[3].z - arrC[2].z).normalized() * 0.15
		for objTo: CityMeshBuilder in [objOut.objRoads, objOut.objCol]:
			objTo.quad_out(arrC[0] - vc3N0 + vc3Lap, arrC[1] + vc3N0 + vc3Lap, arrC[3] + vc3N1 + vc3Lap, arrC[2] - vc3N1 + vc3Lap, Vector3.UP, COL_ASPHALT)
		return
	var vc3Up: Vector3 = Vector3.UP * FLT_PARAPET_HEIGHT
	var vc3Way: Vector3 = (arrC[2] + arrC[3] - arrC[0] - arrC[1]) * Vector3(1.0, 0.0, 1.0)
	for objTo: CityMeshBuilder in [objOut.objHigh, objOut.objCol]:
		objTo.quad_out(arrC[0] + vc3Up, arrC[1] + vc3Up, arrC[3] + vc3Up, arrC[2] + vc3Up, Vector3.UP, COL_CONCRETE)
		if fltFar > fltNose - 0.05:
			objTo.quad_out(arrC[2] + vc3Up, arrC[3] + vc3Up, arrC[3] + vc3Under, arrC[2] + vc3Under, vc3Way, COL_CONCRETE)
		if fltNear < fltJoin + 0.05:
			var vc3Mid: Vector3 = (arrC[0] + arrC[1]) * 0.5
			var vc3Half: Vector3 = (arrC[0] - arrC[1]) * 0.5
			var vc3Front: Vector3 = -vc3Way.normalized() * vc3Half.length()
			var vc3Was: Vector3 = arrC[0]
			for intI: int in range(1, INT_ROUND + 1):
				var fltTurn: float = PI * float(intI) / float(INT_ROUND)
				var vc3Now: Vector3 = vc3Mid + vc3Half * cos(fltTurn) + vc3Front * sin(fltTurn)
				var vc3Foot: Vector3 = Vector3.DOWN * 0.1
				objTo.quad_out(vc3Was + vc3Foot, vc3Now + vc3Foot, vc3Now + vc3Up, vc3Was + vc3Up, (vc3Was + vc3Now) * 0.5 - vc3Mid, COL_CONCRETE)
				objTo.tri_out(vc3Mid + vc3Up, vc3Was + vc3Up, vc3Now + vc3Up, Vector3.UP, COL_CONCRETE)
				vc3Was = vc3Now


## How far an outer link's lane has moved towards the middle of its surface at a point: none
## at the gates, where it carries on from the carriageway's outside lane.
static func lane_drift(objLink: CityHighways.Link, intK: int) -> float:
	return _drift(objLink, objLink.pckS[intK])


static func _drift(objLink: CityHighways.Link, fltS: float) -> float:
	return 2.0 * smoothstep(60.0, 140.0, minf(fltS, objLink.length() - fltS))


## True if another link passes over a spot of this one (bolAbove), or under it.
static func _over(objX: CityHighways.Interchange, objLink: CityHighways.Link, vc2P: Vector2, fltTop: float, bolAbove: bool) -> bool:
	for objOther: CityHighways.Link in objX.arrLinks:
		if objOther == objLink:
			continue
		for intK: int in range(objOther.pckC.size() - 1):
			if CityGeom.closest_on_segment(vc2P, objOther.pckC[intK], objOther.pckC[intK + 1]).distance_to(vc2P) > (objOther.fltWidth + objLink.fltWidth) * 0.5 + 2.0:
				continue
			var fltDiff: float = objOther.pckTop[intK] - fltTop
			if (bolAbove and fltDiff > 2.0) or (not bolAbove and fltDiff < -2.0):
				return true
	return false
