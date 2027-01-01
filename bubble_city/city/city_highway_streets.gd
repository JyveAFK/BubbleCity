class_name CityHighwayStreets
extends RefCounted
## Fits a district's streets round the big highways (CityHighways) that reach it. Runs in
## CityLayout.make_cell after the streets and blocks are laid out, before the shore.
##
## - A frontage road runs along each side of a highway and round the outside of its
##   interchanges, at street level, as ordinary CityCellData roads (so markings, stop lines
##   and signals come from CityStreets like any street's).
## - Every street that would run into the highway ends at the frontage road, in a junction.
##   Streets that only skirt it are left out: the frontage road takes their place.
## - Roads cross under the deck only at the route's crossings (CityHighways.Route.pckCross):
##   a straight road square to the highway, with lights at both frontage roads.
## - The ramps' feet are one-way roads that end at (or start from) their cross street.
## - Giant walls are fitted in the same way, only where they stand: a side road along each
##   side, streets that end at it, and a road through at each gate. Where a downtown highway
##   ends at a wall its frontage roads run on to the wall's side road, with a cross street and
##   an avenue to the gate (_terminus).
## - Where a highway goes through a wall (CityHighways.Pass) the wall's side roads run on under
##   its deck, and its frontage roads end at them, with lights. Where a wall stops short of a
##   highway its two side roads join up round the tower.
## - Lots in the way are cleared; the block slabs are cut back to the frontage road's kerb
##   (CityCellData.arrCorridors, read by CityStreets), so no kerb runs across a road's mouth.

## The corridor's outline is worked out this far past the district's own box, metres.
const FLT_REACH: float = 90.0
## Streets whose whole run stays within this of the frontage road's middle only skirt it.
const FLT_SKIRT: float = 15.0
## A street that stops short of the frontage road by up to this is run on to meet it.
const FLT_RUN_ON: float = 70.0
## Half the gap left in the kerbed ground under the deck for a crossing road.
const FLT_CROSS_GAP: float = 7.0
## A ramp is higher than the shore's parapet from this far up (Route.ramp_u), metres.
const FLT_LOW_RAMP: float = 135.0

## Built up while fitting one district.
class Fit:
	extends RefCounted
	var objData: CityCellData
	var objHighways: CityHighways
	var rctCell: Rect2
	## Outlines at the frontage roads' middles (streets end there), and out to where streets
	## count as skirting.
	var arrMiddles: Array[PackedVector2Array] = []
	var arrSkirts: Array[PackedVector2Array] = []
	var arrClear: Array[PackedVector2Array] = []
	var arrNewRoads: Array[CityCellData.Road] = []
	var arrNewVirtual: Array[CityCellData.Road] = []
	## Junctions made: [Vector2 position, JunctionType, arms].
	var arrNewJunctions: Array = []
	## The ground the walls take, and the kerbed strips beside the avenues that run up to them
	## (cut back to the walls' side roads once both are known).
	var arrWalls: Array[PackedVector2Array] = []
	var arrStrips: Array[PackedVector2Array] = []
	## The walls out to their side roads' middles, where the frontage roads of highways through them end.
	var arrWallMiddles: Array[PackedVector2Array] = []


static func apply(objData: CityCellData, objHighways: CityHighways) -> void:
	if objData.arrRoutes.is_empty() and objData.arrInterchanges.is_empty():
		return
	var objFit: Fit = Fit.new()
	objFit.objData = objData
	objFit.objHighways = objHighways
	objFit.rctCell = CityHighwayStreets.box(objData.pckPolygon)
	for arrNear: Array in objData.arrRoutes:
		_route(objFit, arrNear[0], arrNear[1])
	for arrNear: Array in objData.arrInterchanges:
		_interchange(objFit, arrNear[0], arrNear[1])
	for pckStrip: PackedVector2Array in objFit.arrStrips:
		for pckLeft: PackedVector2Array in subtract(pckStrip, objFit.arrWalls):
			_verge(objFit, CityGeom.positive(pckLeft), false)
	if objFit.arrMiddles.is_empty():
		return
	_clear_lots(objFit)
	_cut_streets(objFit)
	_open_placed(objFit)
	_junctions(objFit)


static func box(pckPoly: PackedVector2Array) -> Rect2:
	var rctOut: Rect2 = Rect2(pckPoly[0], Vector2.ZERO)
	for vc2P: Vector2 in pckPoly:
		rctOut = rctOut.expand(vc2P)
	return rctOut


# ---------------------------------------------------------------- along a route

static func _route(objFit: Fit, objRoute: CityHighways.Route, vc2Shift: Vector2) -> void:
	var rctNear: Rect2 = objFit.rctCell.grow(FLT_REACH)
	var intN: int = objRoute.pckC.size()
	var intK: int = 0
	while intK < intN:
		if not objRoute.stands(intK) or not rctNear.has_point(objRoute.pckC[intK] + vc2Shift):
			intK += 1
			continue
		var intFrom: int = intK - 1 if intK > 0 and objRoute.stands(intK - 1) else intK
		while intK < intN and objRoute.stands(intK) and rctNear.has_point(objRoute.pckC[intK] + vc2Shift):
			intK += 1
		_stretch(objFit, objRoute, vc2Shift, intFrom, intK if intK < intN and objRoute.stands(intK) else intK - 1)


static func _stretch(objFit: Fit, objRoute: CityHighways.Route, vc2Shift: Vector2, intFrom: int, intTo: int) -> void:
	if intTo - intFrom < 1:
		return
	var fltKerb: float = CityHighways.FLT_FRONTAGE_WIDTH * 0.5
	objFit.arrMiddles.append(_band(objRoute, vc2Shift, intFrom, intTo, 0.0))
	objFit.arrSkirts.append(_band(objRoute, vc2Shift, intFrom, intTo, FLT_SKIRT))
	objFit.arrClear.append(_band(objRoute, vc2Shift, intFrom, intTo,
		maxf(objFit.objHighways.resSettings.fltHighwayClear - CityHighways.FLT_FRONTAGE_OFFSET, fltKerb + 2.0)))
	objFit.objData.arrCorridors.append(_band(objRoute, vc2Shift, intFrom, intTo, fltKerb))
	if objRoute.bolWall:
		objFit.arrWalls.append(_band(objRoute, vc2Shift, intFrom, intTo, fltKerb))
		objFit.arrWallMiddles.append(_band(objRoute, vc2Shift, intFrom, intTo, 0.0))
		for intEnd: int in [intFrom, intTo]:
			if objRoute.pckRound.has(intEnd):
				_wall_end(objFit, objRoute, vc2Shift, intEnd, intEnd == intFrom)
	_route_verges(objFit, objRoute, vc2Shift, objRoute.pckS[intFrom], objRoute.pckS[intTo])
	for fltSide: float in [1.0, -1.0]:
		var pckLine: PackedVector2Array = PackedVector2Array()
		for intK: int in range(intFrom, intTo + 1):
			var fltS: float = objRoute.pckS[intK]
			pckLine.append(objRoute.pckC[intK] + vc2Shift + CityHighways.right_of(objRoute.pckT[intK]) * (fltSide * objRoute.frontage_at(fltS)))
		# On to a wall's side road, with a junction there.
		if intFrom == 0 and objRoute.bolAvenue0:
			pckLine[0] = objRoute.pckMeet0[0 if fltSide > 0.0 else 1] + vc2Shift
			objFit.arrNewJunctions.append([pckLine[0], CityCellData.JunctionType.GIVE_WAY, 3])
		if intTo == objRoute.pckC.size() - 1 and objRoute.bolAvenue1:
			pckLine[pckLine.size() - 1] = objRoute.pckMeet1[0 if fltSide > 0.0 else 1] + vc2Shift
			objFit.arrNewJunctions.append([pckLine[pckLine.size() - 1], CityCellData.JunctionType.GIVE_WAY, 3])
		_frontage(objFit, pckLine, CitySettings.hash_ints([objRoute.intId, 91, int(fltSide)]), 3, not objRoute.pckWalls.is_empty())
	for fltX: float in objRoute.pckCross:
		var vc2C: Vector2 = objRoute.point_at(fltX) + vc2Shift
		if not objFit.rctCell.grow(60.0).has_point(vc2C) or fltX < objRoute.pckS[intFrom] or fltX > objRoute.pckS[intTo]:
			continue
		_crossing(objFit, objRoute, vc2Shift, fltX)
	if intFrom == 0 and objRoute.fltTerm0 >= 0.0:
		_terminus(objFit, objRoute, vc2Shift, objRoute.pckS[0], objRoute.fltTerm0, objRoute.fltDeck0, objRoute.bolAvenue0)
	if intTo == objRoute.pckC.size() - 1 and objRoute.fltTerm1 >= 0.0:
		_terminus(objFit, objRoute, vc2Shift, objRoute.pckS[intTo], objRoute.fltTerm1, objRoute.fltDeck1, objRoute.bolAvenue1)
	for fltX: float in objRoute.pckDrains:
		if fltX > objRoute.pckS[intFrom] and fltX < objRoute.pckS[intTo]:
			_drain(objFit, objRoute, vc2Shift, fltX)


## The side road round the tower where a wall stops beside a highway, and the kerbed ground inside it.
static func _wall_end(objFit: Fit, objRoute: CityHighways.Route, vc2Shift: Vector2, intEnd: int, bolStart: bool) -> void:
	_frontage(objFit, _round_end(objRoute, vc2Shift, intEnd, bolStart, 0.0), CitySettings.hash_ints([objRoute.intId, 96, intEnd]), 1)
	_verge(objFit, CityGeom.positive(_round_end(objRoute, vc2Shift, intEnd, bolStart, -CityHighways.FLT_FRONTAGE_WIDTH * 0.5)), false)


## Half round the end of a wall, from its side road on the right (bolStart: the left) to the other one: fltExtra outside
## those roads' middles.
static func _round_end(objRoute: CityHighways.Route, vc2Shift: Vector2, intEnd: int, bolStart: bool, fltExtra: float) -> PackedVector2Array:
	const INT_PARTS: int = 10
	var vc2C: Vector2 = objRoute.pckC[intEnd] + vc2Shift
	var vc2Out: Vector2 = objRoute.pckT[intEnd] * (-1.0 if bolStart else 1.0)
	var vc2Side: Vector2 = CityHighways.right_of(vc2Out) * (objRoute.frontage_at(objRoute.pckS[intEnd]) + fltExtra)
	var pckOut: PackedVector2Array = PackedVector2Array()
	for intI: int in range(INT_PARTS + 1):
		var fltA: float = PI * float(intI) / float(INT_PARTS)
		pckOut.append(vc2C + vc2Side * cos(fltA) + vc2Out * (sin(fltA) * (CityHighways.FLT_WALL_ROUND + fltExtra)))
	return pckOut


## Where a highway ends at a wall: the avenue from the wall's side road (at fltFrom along the
## route), over the cross street at fltCross, to where the deck starts at fltDeck.
static func _terminus(objFit: Fit, objRoute: CityHighways.Route, vc2Shift: Vector2, fltFrom: float, fltCross: float, fltDeck: float, bolAvenue: bool) -> void:
	var objRoad: CityCellData.Road = CityCellData.Road.new()
	objRoad.vc2A = objRoute.point_at(fltFrom) + vc2Shift
	objRoad.vc2B = objRoute.point_at(fltDeck) + vc2Shift
	objRoad.fltWidth = CityHighways.FLT_TERM_WIDTH
	objRoad.intLanes = 3
	objRoad.bolCurved = true # It carries on as the deck.
	objRoad.intRoadId = CitySettings.hash_ints([objRoute.intId, 95, roundi(fltCross)])
	_add_road(objFit, objRoad)
	objFit.arrNewJunctions.append([objRoute.point_at(fltCross) + vc2Shift, CityCellData.JunctionType.LIGHTS, 4 if bolAvenue else 3])
	if bolAvenue:
		objFit.arrNewJunctions.append([objRoad.vc2A, CityCellData.JunctionType.LIGHTS, 4])


## A drain under a wall, from one side road to the other.
static func _drain(objFit: Fit, objRoute: CityHighways.Route, vc2Shift: Vector2, fltX: float) -> void:
	var objRoad: CityCellData.Road = CityCellData.Road.new()
	var vc2Out: Vector2 = objRoute.right_at(fltX) * objRoute.frontage_at(fltX)
	objRoad.vc2A = objRoute.point_at(fltX) + vc2Shift - vc2Out
	objRoad.vc2B = objRoute.point_at(fltX) + vc2Shift + vc2Out
	var pckIn: PackedVector2Array = CityGeom.clip_segment_convex(objRoad.vc2A, objRoad.vc2B, objFit.objData.pckPolygon)
	var bolWhole: bool = false
	if pckIn.size() >= 2 and pckIn[0].distance_to(pckIn[1]) > 0.3:
		objFit.objData.arrDrains.append(CityLayout._road_piece(objRoad, pckIn[0], pckIn[1]))
		bolWhole = pckIn[0].distance_to(objRoad.vc2A) < 0.05 and pckIn[1].distance_to(objRoad.vc2B) < 0.05
	if not bolWhole and objFit.rctCell.grow(25.0).intersects(box(PackedVector2Array([objRoad.vc2A, objRoad.vc2B])).grow(1.0)):
		objFit.objData.arrVirtualDrains.append(objRoad)


## The ground a stretch of highway takes: from the frontage roads' middles on one side to the
## other's, fltExtra wider each side. Runs a little into the interchanges so nothing is left
## between.
static func _band(objRoute: CityHighways.Route, vc2Shift: Vector2, intFrom: int, intTo: int, fltExtra: float) -> PackedVector2Array:
	var pckRight: PackedVector2Array = PackedVector2Array()
	var pckLeft: PackedVector2Array = PackedVector2Array()
	for intK: int in range(intFrom, intTo + 1):
		var vc2T: Vector2 = objRoute.pckT[intK]
		var vc2C: Vector2 = objRoute.pckC[intK] + vc2Shift
		if intK == 0:
			vc2C -= vc2T * _past_end(objRoute.fltTerm0, objRoute.bolAvenue0, fltExtra)
		elif intK == objRoute.pckC.size() - 1:
			vc2C += vc2T * _past_end(objRoute.fltTerm1, objRoute.bolAvenue1, fltExtra)
		var vc2Out: Vector2 = CityHighways.right_of(vc2T) * (objRoute.frontage_at(objRoute.pckS[intK]) + fltExtra)
		pckRight.append(vc2C + vc2Out)
		pckLeft.append(vc2C - vc2Out)
	pckLeft.reverse()
	if objRoute.pckRound.has(intTo):
		pckRight.append_array(_round_end(objRoute, vc2Shift, intTo, false, fltExtra).slice(1, -1))
	pckRight.append_array(pckLeft)
	if objRoute.pckRound.has(intFrom):
		pckRight.append_array(_round_end(objRoute, vc2Shift, intFrom, true, fltExtra).slice(1, -1))
	return pckRight


## How far a band goes on past the end of its route: a little into an interchange, on to a
## wall's side road, or, where a cross street is the end, round that street like the rest.
static func _past_end(fltTerm: float, bolAvenue: bool, fltExtra: float) -> float:
	if fltTerm < 0.0:
		return 3.0
	if bolAvenue:
		return 8.0
	return fltExtra + (CityHighways.FLT_CROSS_WIDTH - CityHighways.FLT_FRONTAGE_WIDTH) * 0.5


## The kerbed ground between the frontage roads, open where a road crosses and beside the
## ramps' feet.
static func _route_verges(objFit: Fit, objRoute: CityHighways.Route, vc2Shift: Vector2, fltS0: float, fltS1: float) -> void:
	var fltOpen: float = CityHighways.FLT_RAMP_FOOT + 35.0
	var arrCuts: Array[float] = [fltS0, fltS1]
	for fltX: float in objRoute.pckCross:
		arrCuts.append(fltX - FLT_CROSS_GAP)
		arrCuts.append(fltX + FLT_CROSS_GAP)
	for fltRamp: float in objRoute.pckRamps:
		arrCuts.append(fltRamp - fltOpen)
		arrCuts.append(fltRamp + fltOpen)
	for fltDeck: float in [objRoute.fltDeck0, objRoute.fltDeck1]:
		if is_finite(fltDeck):
			arrCuts.append_array([fltDeck, fltDeck - 90.0, fltDeck + 90.0])
	arrCuts.sort()
	for intI: int in range(arrCuts.size() - 1):
		var fltA: float = maxf(arrCuts[intI], fltS0)
		var fltB: float = minf(arrCuts[intI + 1], fltS1)
		var fltMid: float = (fltA + fltB) * 0.5
		if fltB - fltA < 0.5:
			continue
		var bolCross: bool = false
		for fltX: float in objRoute.pckCross:
			if absf(fltMid - fltX) < FLT_CROSS_GAP:
				bolCross = true
		if bolCross:
			continue
		if objRoute.at_terminus(fltMid):
			# The avenue or the low deck runs down the middle: ground only on either side of it.
			var bolDeck: bool = fltMid > objRoute.fltDeck0 and fltMid < objRoute.fltDeck1
			for fltSide: float in [1.0, -1.0]:
				_verge_strip(objFit, objRoute, vc2Shift, fltA, fltB, fltSide, objRoute.fltHalf + 0.2 if bolDeck else CityHighways.FLT_TERM_WIDTH * 0.5)
			continue
		var bolFoot: bool = objRoute.ramp_u(fltMid) < fltOpen
		var intParts: int = maxi(1, roundi((fltB - fltA) / 56.0))
		for intP: int in range(intParts):
			var fltP0: float = lerpf(fltA, fltB, float(intP) / float(intParts))
			var fltP1: float = lerpf(fltA, fltB, float(intP + 1) / float(intParts))
			var pckRight: PackedVector2Array = PackedVector2Array()
			var pckLeft: PackedVector2Array = PackedVector2Array()
			for intJ: int in range(5):
				var fltS: float = lerpf(fltP0, fltP1, float(intJ) / 4.0)
				var fltE: float = objRoute.fltHalf if bolFoot else objRoute.frontage_at(fltS) - CityHighways.FLT_FRONTAGE_WIDTH * 0.5
				var vc2C: Vector2 = objRoute.point_at(fltS) + vc2Shift
				var vc2N: Vector2 = objRoute.right_at(fltS)
				pckRight.append(vc2C + vc2N * fltE)
				pckLeft.append(vc2C - vc2N * fltE)
			pckLeft.reverse()
			pckRight.append_array(pckLeft)
			if objRoute.pckWalls.is_empty():
				_verge(objFit, pckRight, false)
			else:
				objFit.arrStrips.append(CityGeom.positive(pckRight)) # Cut back to the walls' side roads.


## A strip of kerbed ground on one side of a route, from fltIn off its middle to the frontage
## road's kerb.
static func _verge_strip(objFit: Fit, objRoute: CityHighways.Route, vc2Shift: Vector2, fltA: float, fltB: float, fltSide: float, fltIn: float) -> void:
	var intParts: int = maxi(1, roundi((fltB - fltA) / 28.0))
	var pckIn: PackedVector2Array = PackedVector2Array()
	var pckOut: PackedVector2Array = PackedVector2Array()
	for intJ: int in range(intParts + 1):
		var fltS: float = lerpf(fltA, fltB, float(intJ) / float(intParts))
		var vc2C: Vector2 = objRoute.point_at(fltS) + vc2Shift
		var vc2N: Vector2 = objRoute.right_at(fltS) * fltSide
		pckIn.append(vc2C + vc2N * fltIn)
		pckOut.append(vc2C + vc2N * (objRoute.frontage_at(fltS) - CityHighways.FLT_FRONTAGE_WIDTH * 0.5))
	pckOut.reverse()
	pckIn.append_array(pckOut)
	objFit.arrStrips.append(CityGeom.positive(pckIn))


static func _verge(objFit: Fit, pckPoly: PackedVector2Array, bolGrass: bool) -> void:
	for pckPart: PackedVector2Array in Geometry2D.intersect_polygons(pckPoly, objFit.objData.pckPolygon):
		if absf(CityGeom.area(pckPart)) > 0.5 and not Geometry2D.is_polygon_clockwise(pckPart):
			objFit.objData.arrVerges.append(pckPart)
			objFit.objData.pckVergeGrass.append(1 if bolGrass else 0)


## The road under the deck at fltX, and the ramps' feet if this is their cross street.
static func _crossing(objFit: Fit, objRoute: CityHighways.Route, vc2Shift: Vector2, fltX: float) -> void:
	var vc2C: Vector2 = objRoute.point_at(fltX) + vc2Shift
	var vc2T: Vector2 = objRoute.tangent_at(fltX)
	var vc2N: Vector2 = CityHighways.right_of(vc2T)
	var fltFront: float = objRoute.frontage_at(fltX)
	var objRoad: CityCellData.Road = CityCellData.Road.new()
	objRoad.vc2A = vc2C - vc2N * fltFront
	objRoad.vc2B = vc2C + vc2N * fltFront
	objRoad.fltWidth = CityHighways.FLT_CROSS_WIDTH
	objRoad.intRoadId = CitySettings.hash_ints([objRoute.intId, 92, roundi(fltX)])
	_add_road(objFit, objRoad)
	for vc2End: Vector2 in [objRoad.vc2A, objRoad.vc2B]:
		objFit.arrNewJunctions.append([vc2End, CityCellData.JunctionType.LIGHTS, 3])
	if not objRoute.pckRamps.has(fltX):
		return
	# Traffic going the route's way comes off before the cross street and gets on after it, on
	# its own side; the other way round on the other side.
	for fltSide: float in [1.0, -1.0]:
		var fltWay: float = fltSide * objFit.objHighways.keep_side()
		var fltOut: float = objRoute.ramp_side(CityHighways.FLT_RAMP_FOOT) * fltSide
		var vc2At: Vector2 = vc2C + vc2N * fltOut
		for bolOff: bool in [true, false]:
			var objFoot: CityCellData.Road = CityCellData.Road.new()
			var fltFar: float = fltX + fltWay * CityHighways.FLT_RAMP_FOOT * (-1.0 if bolOff else 1.0)
			var vc2Far: Vector2 = objRoute.point_at(fltFar) + vc2Shift + objRoute.right_at(fltFar) * fltOut
			_low_ramp(objFit, objRoute, vc2Shift, fltX, fltWay * (-1.0 if bolOff else 1.0), fltSide)
			objFoot.vc2A = vc2Far if bolOff else vc2At
			objFoot.vc2B = vc2At if bolOff else vc2Far
			objFoot.fltWidth = CityHighways.FLT_RAMP_WIDTH
			objFoot.bolOneWay = true
			objFoot.intRoadId = CitySettings.hash_ints([objRoute.intId, 93, int(fltSide), int(bolOff), roundi(fltX)])
			_add_road(objFit, objFoot)
		objFit.arrNewJunctions.append([vc2At, CityCellData.JunctionType.LIGHTS, 4])


## Notes the ground under the low end of the ramp that leaves the cross street at fltX the way
## fltWay (1 or -1 along the route) on side fltSide, a little wider than the ramp.
static func _low_ramp(objFit: Fit, objRoute: CityHighways.Route, vc2Shift: Vector2, fltX: float, fltWay: float, fltSide: float) -> void:
	var fltTo: float = objRoute.ramp_reach(objRoute.pckRamps.find(fltX), FLT_LOW_RAMP)
	var fltMid: float = objRoute.ramp_side(CityHighways.FLT_RAMP_FOOT)
	var fltWide: float = CityHighways.FLT_RAMP_WIDTH * 0.5 + 2.0
	for intI: int in range(3):
		var pckArea: PackedVector2Array = PackedVector2Array()
		for arrEnd: Array in [[intI, -1.0], [intI, 1.0], [intI + 1, 1.0], [intI + 1, -1.0]]:
			var fltS: float = fltX + fltWay * fltTo * float(int(arrEnd[0])) / 3.0
			pckArea.append(objRoute.point_at(fltS) + objRoute.right_at(fltS) * (fltSide * (fltMid + float(arrEnd[1]) * fltWide)) + vc2Shift)
		objFit.objData.arrLowRamps.append(CityGeom.positive(pckArea))


# ---------------------------------------------------------------- round an interchange

static func _interchange(objFit: Fit, objX: CityHighways.Interchange, vc2Shift: Vector2) -> void:
	if not objX.bolStands:
		return
	var fltFront: float = objX.fltFront
	var fltKerb: float = CityHighways.FLT_FRONTAGE_WIDTH * 0.5
	objFit.arrMiddles.append(_outline(objX, vc2Shift, fltFront))
	objFit.arrSkirts.append(_outline(objX, vc2Shift, fltFront + FLT_SKIRT))
	objFit.arrClear.append(_outline(objX, vc2Shift, fltFront + maxf(objFit.objHighways.resSettings.fltHighwayClear - CityHighways.FLT_FRONTAGE_OFFSET, fltKerb + 2.0)))
	objFit.objData.arrCorridors.append(_outline(objX, vc2Shift, fltFront + fltKerb))
	_verge(objFit, _outline(objX, vc2Shift, fltFront - fltKerb), not objX.bolWall)
	for objLink: CityHighways.Link in objX.arrLinks:
		if objLink.bolInner:
			continue
		var pckLine: PackedVector2Array = PackedVector2Array()
		for intK: int in range(objLink.pckC.size()):
			pckLine.append(objLink.pckC[intK] + objLink.pckN[intK] * (fltFront - objLink.fltOffset) + vc2Shift)
		_frontage(objFit, pckLine, CitySettings.hash_ints([hash(objX.strKey), 94, objLink.intFrom]))


## The interchange's ground out to fltOut from the arms' middles: along each outer link, then
## across the arm to the next.
static func _outline(objX: CityHighways.Interchange, vc2Shift: Vector2, fltOut: float) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	var intArm: int = 0
	for intTurn: int in range(3):
		for objLink: CityHighways.Link in objX.arrLinks:
			if objLink.bolInner or objLink.intFrom != intArm:
				continue
			for intK: int in range(objLink.pckC.size()):
				pckOut.append(objLink.pckC[intK] + objLink.pckN[intK] * (fltOut - objLink.fltOffset) + vc2Shift)
			intArm = objLink.intTo
			break
	if Geometry2D.is_polygon_clockwise(pckOut):
		pckOut.reverse()
	return pckOut


# ---------------------------------------------------------------- roads

## A frontage road along a line, as straight pieces of intStep stretches (about 40 m), left out over water. bolThrough: a
## highway's, that ends at any giant wall in its way.
static func _frontage(objFit: Fit, pckLine: PackedVector2Array, intRoadId: int, intStep: int = 3, bolThrough: bool = false) -> void:
	var objRegion: CityRegion = objFit.objHighways.objRegion
	var arrDry: Array[bool] = []
	var arrPts: Array[Vector2] = []
	var intK: int = 0
	while true:
		arrPts.append(pckLine[intK])
		if intK >= pckLine.size() - 1:
			break
		intK = mini(intK + intStep, pckLine.size() - 1)
	for intI: int in range(arrPts.size()):
		var bolDry: bool = true
		if objFit.objData.bolShore:
			var vc2T: Vector2 = (arrPts[mini(intI + 1, arrPts.size() - 1)] - arrPts[maxi(intI - 1, 0)]).normalized()
			for vc2Off: Vector2 in [Vector2.ZERO, vc2T * 10.0, -vc2T * 10.0, CityHighways.right_of(vc2T) * 9.0, CityHighways.right_of(vc2T) * -9.0]:
				var vc2P: Vector2 = arrPts[intI] + vc2Off
				if objRegion.is_water(objFit.objData.fltOriginX + vc2P.x, objFit.objData.fltOriginZ + vc2P.y):
					bolDry = false
					break
		arrDry.append(bolDry)
	for intI: int in range(arrPts.size() - 1):
		if not arrDry[intI] or not arrDry[intI + 1]:
			continue
		var objRoad: CityCellData.Road = CityCellData.Road.new()
		objRoad.vc2A = arrPts[intI]
		objRoad.vc2B = arrPts[intI + 1]
		objRoad.fltWidth = CityHighways.FLT_FRONTAGE_WIDTH
		objRoad.intRoadId = intRoadId
		objRoad.bolCurved = true
		objRoad.bolDeadA = intI > 0 and not arrDry[intI - 1]
		objRoad.bolDeadB = intI + 2 < arrPts.size() and not arrDry[intI + 2]
		if bolThrough:
			_add_cut_road(objFit, objRoad)
		else:
			_add_road(objFit, objRoad)


## Adds a highway's frontage road where a wall may stand in its way: up to the wall's side roads, with lights there.
static func _add_cut_road(objFit: Fit, objRoad: CityCellData.Road) -> void:
	for arrPart: Array in _line_outside(objRoad.vc2A, objRoad.vc2B, objFit.arrWallMiddles):
		var objPiece: CityCellData.Road = CityLayout._road_piece(objRoad, arrPart[0], arrPart[1])
		objPiece.bolCurved = true
		var bolCutA: bool = objPiece.vc2A.distance_to(objRoad.vc2A) > 0.05
		var bolCutB: bool = objPiece.vc2B.distance_to(objRoad.vc2B) > 0.05
		objPiece.bolDeadA = objRoad.bolDeadA and not bolCutA
		objPiece.bolDeadB = objRoad.bolDeadB and not bolCutB
		_add_road(objFit, objPiece)
		if bolCutA:
			objFit.arrNewJunctions.append([objPiece.vc2A, CityCellData.JunctionType.LIGHTS, 3])
		if bolCutB:
			objFit.arrNewJunctions.append([objPiece.vc2B, CityCellData.JunctionType.LIGHTS, 3])


## Adds a road made here: the part inside the district to its roads, and (where it goes on
## outside) the whole of it to the ones its markings must know of.
static func _add_road(objFit: Fit, objRoad: CityCellData.Road) -> void:
	objRoad.intClass = CityCellData.RoadClass.STREET
	objRoad.strName = CityNames.road_name(objRoad.intRoadId, objRoad.intClass)
	var pckIn: PackedVector2Array = CityGeom.clip_segment_convex(objRoad.vc2A, objRoad.vc2B, objFit.objData.pckPolygon)
	var bolWhole: bool = false
	if pckIn.size() >= 2 and pckIn[0].distance_to(pckIn[1]) > 0.3:
		var objIn: CityCellData.Road = CityLayout._road_piece(objRoad, pckIn[0], pckIn[1])
		objIn.bolCurved = objRoad.bolCurved
		objIn.bolOneWay = objRoad.bolOneWay
		var bolA: bool = pckIn[0].distance_to(objRoad.vc2A) < 0.05
		var bolB: bool = pckIn[1].distance_to(objRoad.vc2B) < 0.05
		objIn.bolDeadA = objRoad.bolDeadA and bolA
		objIn.bolDeadB = objRoad.bolDeadB and bolB
		bolWhole = bolA and bolB
		objFit.arrNewRoads.append(objIn)
	if not bolWhole and objFit.rctCell.grow(25.0).intersects(box(PackedVector2Array([objRoad.vc2A, objRoad.vc2B])).grow(1.0)):
		objFit.arrNewVirtual.append(objRoad)


# ---------------------------------------------------------------- fitting the streets

static func _hits(pckPoly: PackedVector2Array, arrAreas: Array[PackedVector2Array]) -> bool:
	for pckArea: PackedVector2Array in arrAreas:
		if not Geometry2D.intersect_polygons(pckPoly, pckArea).is_empty():
			return true
	return false


static func _inside(vc2P: Vector2, arrAreas: Array[PackedVector2Array]) -> bool:
	for pckArea: PackedVector2Array in arrAreas:
		if Geometry2D.is_point_in_polygon(vc2P, pckArea):
			return true
	return false


static func _clear_lots(objFit: Fit) -> void:
	var objData: CityCellData = objFit.objData
	var arrBlocks: Array[CityCellData.Block] = []
	for objBlock: CityCellData.Block in objData.arrBlocks:
		var arrLots: Array[CityCellData.Lot] = []
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if not _hits(objLot.pckPolygon, objFit.arrClear):
				arrLots.append(objLot)
		objBlock.arrLots = arrLots
		if not subtract(objBlock.pckPolygon, objData.arrCorridors).is_empty():
			arrBlocks.append(objBlock)
	objData.arrBlocks = arrBlocks
	var arrParking: Array[CityCellData.Parking] = []
	for objPark: CityCellData.Parking in objData.arrParking:
		if not _hits(objPark.pckPolygon, objData.arrCorridors):
			arrParking.append(objPark)
	objData.arrParking = arrParking


## What is left of a polygon outside all the areas: outlines (any shape, no holes), or the
## polygon itself if none touches it. Pieces under fltLeast square metres are dropped.
static func subtract(pckPoly: PackedVector2Array, arrAreas: Array[PackedVector2Array], fltLeast: float = 6.0) -> Array[PackedVector2Array]:
	var arrParts: Array[PackedVector2Array] = [pckPoly]
	for pckArea: PackedVector2Array in arrAreas:
		var arrNext: Array[PackedVector2Array] = []
		for pckPart: PackedVector2Array in arrParts:
			if Geometry2D.intersect_polygons(pckPart, pckArea).is_empty():
				arrNext.append(pckPart)
				continue
			for pckLeft: PackedVector2Array in Geometry2D.clip_polygons(pckPart, pckArea):
				if not Geometry2D.is_polygon_clockwise(pckLeft) and absf(CityGeom.area(pckLeft)) > fltLeast:
					arrNext.append(pckLeft)
		arrParts = arrNext
	return arrParts


## True if any of the areas holds an end or the middle of a short line.
static func covers(arrAreas: Array[PackedVector2Array], vc2A: Vector2, vc2B: Vector2) -> bool:
	return _inside(vc2A, arrAreas) or _inside(vc2B, arrAreas) or _inside((vc2A + vc2B) * 0.5, arrAreas)


## The pieces of a line outside all the areas: [Vector2 from, Vector2 to].
static func _line_outside(vc2A: Vector2, vc2B: Vector2, arrAreas: Array[PackedVector2Array]) -> Array:
	var arrParts: Array = [[vc2A, vc2B]]
	for pckArea: PackedVector2Array in arrAreas:
		var arrNext: Array = []
		for arrPart: Array in arrParts:
			for pckOut: PackedVector2Array in Geometry2D.clip_polyline_with_polygon(PackedVector2Array([arrPart[0], arrPart[1]]), pckArea):
				if pckOut.size() >= 2 and pckOut[0].distance_to(pckOut[pckOut.size() - 1]) > 0.5:
					var vc2P: Vector2 = pckOut[0]
					var vc2Q: Vector2 = pckOut[pckOut.size() - 1]
					# Kept running the road's own way.
					if (vc2Q - vc2P).dot(vc2B - vc2A) < 0.0:
						arrNext.append([vc2Q, vc2P])
					else:
						arrNext.append([vc2P, vc2Q])
		arrParts = arrNext
	return arrParts


## Ends the streets at the frontage roads and puts the new roads in.
static func _cut_streets(objFit: Fit) -> void:
	var objData: CityCellData = objFit.objData
	var arrRoads: Array[CityCellData.Road] = []
	for objRoad: CityCellData.Road in objData.arrRoads:
		if objRoad.intDeck != CityCellData.Deck.GROUND:
			arrRoads.append(objRoad)
			continue
		arrRoads.append_array(_cut(objFit, objRoad, true))
	arrRoads.append_array(objFit.arrNewRoads)
	objData.arrRoads = arrRoads
	var arrVirtual: Array[CityCellData.Road] = []
	for objRoad: CityCellData.Road in objData.arrVirtualRoads:
		arrVirtual.append_array(_cut(objFit, objRoad, false))
	arrVirtual.append_array(objFit.arrNewVirtual)
	objData.arrVirtualRoads = arrVirtual


static func _cut(objFit: Fit, objRoad: CityCellData.Road, bolJoin: bool) -> Array[CityCellData.Road]:
	var arrOut: Array[CityCellData.Road] = []
	if _runs_under(objFit, objRoad):
		arrOut.append(objRoad)
		return arrOut
	var fltFull: float = objRoad.length()
	for arrPart: Array in _line_outside(objRoad.vc2A, objRoad.vc2B, objFit.arrMiddles):
		var vc2P: Vector2 = arrPart[0]
		var vc2Q: Vector2 = arrPart[1]
		var bolCutP: bool = vc2P.distance_to(objRoad.vc2A) > 0.05
		var bolCutQ: bool = vc2Q.distance_to(objRoad.vc2B) > 0.05
		# Left with only a stretch beside the frontage road: the frontage road does its job.
		var fltClear: float = 0.0
		for arrFree: Array in _line_outside(vc2P, vc2Q, objFit.arrSkirts):
			fltClear += (arrFree[0] as Vector2).distance_to(arrFree[1])
		if fltClear < minf(12.0, fltFull * 0.5):
			continue
		if bolJoin and objRoad.intClass != CityCellData.RoadClass.ALLEY:
			var vc2D: Vector2 = objRoad.direction()
			if not bolCutP and not objRoad.bolDeadA and _inside(vc2P, objFit.arrSkirts):
				var vc2On: Vector2 = _run_on(objFit, vc2P, -vc2D)
				bolCutP = vc2On != vc2P
				vc2P = vc2On
			if not bolCutQ and not objRoad.bolDeadB and _inside(vc2Q, objFit.arrSkirts):
				var vc2On: Vector2 = _run_on(objFit, vc2Q, vc2D)
				bolCutQ = vc2On != vc2Q
				vc2Q = vc2On
		if vc2P == objRoad.vc2A and vc2Q == objRoad.vc2B:
			arrOut.append(objRoad)
			continue
		var objPiece: CityCellData.Road = CityLayout._road_piece(objRoad, vc2P, vc2Q)
		objPiece.bolDeadA = objRoad.bolDeadA and not bolCutP
		objPiece.bolDeadB = objRoad.bolDeadB and not bolCutQ
		arrOut.append(objPiece)
		if objRoad.intClass == CityCellData.RoadClass.ALLEY:
			continue
		var bolMain: bool = objRoad.intClass == CityCellData.RoadClass.ARTERIAL or objRoad.intClass == CityCellData.RoadClass.DIAGONAL
		var intType: int = CityCellData.JunctionType.LIGHTS if bolMain else CityCellData.JunctionType.GIVE_WAY
		if bolCutP:
			objFit.arrNewJunctions.append([vc2P, intType, 3])
		if bolCutQ:
			objFit.arrNewJunctions.append([vc2Q, intType, 3])
	return arrOut


## True for a placed road (CityRoadOverride): it goes on under a highway as it is, or an island's two bridges
## would not be joined. Not through a giant wall.
static func _runs_under(objFit: Fit, objRoad: CityCellData.Road) -> bool:
	return objRoad.intClass == CityCellData.RoadClass.DIAGONAL and objFit.objHighways.objLayout.dicPlacedIds.has(objRoad.intRoadId) \
		and _line_outside(objRoad.vc2A, objRoad.vc2B, objFit.arrWalls) == [[objRoad.vc2A, objRoad.vc2B]]


## Where placed roads run on under a highway: a junction with each frontage road, and no kerbed ground in their way.
static func _open_placed(objFit: Fit) -> void:
	var objData: CityCellData = objFit.objData
	var arrOpen: Array[PackedVector2Array] = []
	for objRoad: CityCellData.Road in objData.arrRoads:
		if objRoad.intDeck != CityCellData.Deck.GROUND or not _runs_under(objFit, objRoad):
			continue
		var vc2Half: Vector2 = CityHighways.right_of(objRoad.direction()) * (objRoad.fltWidth * 0.5 + 0.5)
		arrOpen.append(CityGeom.positive(PackedVector2Array([objRoad.vc2A + vc2Half, objRoad.vc2B + vc2Half, objRoad.vc2B - vc2Half, objRoad.vc2A - vc2Half])))
		for objNew: CityCellData.Road in objFit.arrNewRoads:
			var varHit: Variant = CityGeom.segment_cross(objRoad.vc2A, objRoad.vc2B, objNew.vc2A, objNew.vc2B)
			if varHit != null:
				objFit.arrNewJunctions.append([varHit, CityCellData.JunctionType.LIGHTS, 4])
	if arrOpen.is_empty():
		return
	var arrVerges: Array[PackedVector2Array] = objData.arrVerges
	var pckGrass: PackedByteArray = objData.pckVergeGrass
	objData.arrVerges = []
	objData.pckVergeGrass = PackedByteArray()
	for intI: int in range(arrVerges.size()):
		for pckLeft: PackedVector2Array in subtract(arrVerges[intI], arrOpen):
			objData.arrVerges.append(pckLeft)
			objData.pckVergeGrass.append(pckGrass[intI])


## Where a street that stops beside a frontage road meets it if it is run on (the same spot
## if it wouldn't).
static func _run_on(objFit: Fit, vc2P: Vector2, vc2D: Vector2) -> Vector2:
	var vc2Best: Vector2 = vc2P
	var fltBest: float = FLT_RUN_ON
	for pckArea: PackedVector2Array in objFit.arrMiddles:
		for intI: int in range(pckArea.size()):
			var varHit: Variant = Geometry2D.segment_intersects_segment(vc2P, vc2P + vc2D * FLT_RUN_ON, pckArea[intI], pckArea[(intI + 1) % pckArea.size()])
			if varHit != null and vc2P.distance_to(varHit) < fltBest:
				fltBest = vc2P.distance_to(varHit)
				vc2Best = varHit
	return vc2Best


## Junctions the highway covers go (roundabouts it touches too), and the new ones go in.
static func _junctions(objFit: Fit) -> void:
	var objData: CityCellData = objFit.objData
	for intList: int in range(2):
		var arrOld: Array[CityCellData.Junction] = objData.arrJunctions if intList == 0 else objData.arrNearJunctions
		var arrKept: Array[CityCellData.Junction] = []
		for objJunction: CityCellData.Junction in arrOld:
			if _inside(objJunction.vc2Position, objData.arrCorridors):
				continue
			if objJunction.fltRadius > 0.0 and _hits(CityGeom.circle(objJunction.vc2Position, objJunction.fltRadius, 12), objData.arrCorridors):
				continue
			arrKept.append(objJunction)
		if intList == 0:
			objData.arrJunctions = arrKept
		else:
			objData.arrNearJunctions = arrKept
	for arrNew: Array in objFit.arrNewJunctions:
		var vc2At: Vector2 = arrNew[0]
		if Geometry2D.is_point_in_polygon(vc2At, objData.pckPolygon):
			CityLayout._add_junction_to(objData.arrJunctions, vc2At, int(arrNew[1]), 0.0, int(arrNew[2]))
		if objFit.rctCell.grow(30.0).has_point(vc2At):
			CityLayout._add_junction_to(objData.arrNearJunctions, vc2At, int(arrNew[1]), 0.0, int(arrNew[2]))


## Takes away piers (and the cranes and terminals on them) under a highway or close beside it.
static func clear_piers(objData: CityCellData, objHighways: CityHighways) -> void:
	_clear_list(objData, objHighways, true)


## Takes away village and farm buildings that would stand under a highway.
static func clear_rural(objData: CityCellData, objHighways: CityHighways) -> void:
	_clear_list(objData, objHighways, false)


## The ground near the highways that nothing else may stand on (rural buildings, piers, trees):
## a band along every route near the cell and each interchange's outline. Also covers cells
## with no city, which have no arrCorridors.
static func keep_out(objData: CityCellData, objHighways: CityHighways) -> Array[PackedVector2Array]:
	var fltOut: float = objHighways.resSettings.fltHighwayClear + 6.0 - CityHighways.FLT_FRONTAGE_OFFSET
	var rctNear: Rect2 = box(objData.pckPolygon).grow(250.0)
	var arrAreas: Array[PackedVector2Array] = []
	for arrNear: Array in objData.arrRoutes:
		var objRoute: CityHighways.Route = arrNear[0]
		for intK: int in range(objRoute.pckC.size() - 1):
			if objRoute.stands(intK) and rctNear.has_point(objRoute.pckC[intK] + (arrNear[1] as Vector2)):
				arrAreas.append(_band(objRoute, arrNear[1], intK, intK + 1, fltOut))
	for arrNear: Array in objData.arrInterchanges:
		var objX: CityHighways.Interchange = arrNear[0]
		if objX.bolStands:
			arrAreas.append(_outline(objX, arrNear[1], objX.fltFront + objHighways.resSettings.fltHighwayClear - CityHighways.FLT_FRONTAGE_OFFSET))
	return arrAreas


static func _clear_list(objData: CityCellData, objHighways: CityHighways, bolPiers: bool) -> void:
	if (bolPiers and objData.arrPiers.is_empty()) or (not bolPiers and objData.arrRural.is_empty()):
		return
	var arrAreas: Array[PackedVector2Array] = keep_out(objData, objHighways)
	if bolPiers:
		var arrPiers: Array[CityCellData.Pier] = []
		for objPier: CityCellData.Pier in objData.arrPiers:
			if not _hits(objPier.pckPolygon, arrAreas):
				arrPiers.append(objPier)
		objData.arrPiers = arrPiers
	else:
		var arrRural: Array[CityCellData.RuralBuilding] = []
		for objB: CityCellData.RuralBuilding in objData.arrRural:
			if not _inside(objB.vc2Position, arrAreas):
				arrRural.append(objB)
		objData.arrRural = arrRural
