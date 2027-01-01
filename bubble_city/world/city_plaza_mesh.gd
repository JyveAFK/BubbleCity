class_name CityPlazaMesh
extends RefCounted
## Terraced plazas (M4, bubble_city/docs/DESIGN.md 3.6): a plaza on a slope is a few level terraces instead of one
## tilted sheet, with low walls between them, steps, and a ramp beside the steps where there is room
## (for the bicycle and anything else on wheels).
##
## plan() decides, once per lot, before the lots are built (CityBlockout): the terraces go in
## CityCellData.Lot.arrTerraces, where CityClutter and StreetPlot find them. Terraces only ever stand
## on top of the block's slab, never cut into it: each is as high as the highest ground under it, so it
## meets the pavement on its uphill side and has a wall on its downhill side. Steps and ramps are cut
## back into the higher terrace, so they never stand out onto the pavement or the terrace below.
##
## Plazas that something else stands on or cuts into (a landmark, a garage, a highway, a stair, water)
## stay as they were, sloping with the ground.

## The least a plaza must rise to be terraced, about how much each terrace rises, and the least depth of one, metres.
const FLT_LEAST_RISE: float = 0.6
const FLT_RISE: float = 1.2
const FLT_LEAST_DEPTH: float = 6.0
const FLT_LEAST_AREA: float = 80.0
## Terraces are square to the plaza's own edge if that leaves no more than this much slope along them, metres.
const FLT_SNAP: float = 0.4
## How far a terrace's top is over the highest ground under it: the slab, and a little so that never shows through.
const FLT_TOP: float = CityBlockout.Y_SLAB + 0.07
## How far apart the ground is asked for, metres.
const FLT_SAMPLE: float = 5.0
## Steps: about how high (never over a kerb), and how deep.
const FLT_STEP: float = 0.15
const FLT_TREAD: float = 0.34
const FLT_STEPS_WIDE: float = 8.0
const FLT_STEPS_LEAST: float = 2.4
## Ramps: how much they rise a metre, the most they may where there is little room, and how wide.
const FLT_RAMP_SLOPE: float = 0.14
const FLT_RAMP_STEEPEST: float = 0.24
const FLT_RAMP_WIDE: float = 2.4
## The wall left standing between the steps and the ramp.
const FLT_BETWEEN: float = 0.5
## An edge longer than this has two sets of steps.
const FLT_LONG_EDGE: float = 48.0
## The low wall along a drop of at least FLT_GUARD_DROP: high enough to see and to stop a wheel.
const FLT_GUARD_DROP: float = 0.45
const FLT_GUARD_HIGH: float = 0.45
const FLT_GUARD_THICK: float = 0.3
const FLT_PIECE: float = 4.0

const COL_WALL: Color = Color(0.25, 0.245, 0.25, 0.0)
const COL_GUARD: Color = Color(0.46, 0.46, 0.45, 0.02)
const COL_TREAD: Color = Color(0.44, 0.44, 0.43, 0.02)
const COL_RISER: Color = Color(0.2, 0.2, 0.21, 0.0)
const COL_RAMP: Color = Color(0.36, 0.36, 0.37, 0.02)


## A set of steps or a ramp, cut back into the terrace it climbs to.
class Flight:
	extends RefCounted
	var bolRamp: bool = false
	## The middle of its foot, on the terrace's edge, and the way down from it.
	var vc2Foot: Vector2
	var vc2Down: Vector2
	var fltHalf: float = 1.0
	## How far back it goes, and the height of its foot.
	var fltRun: float = 1.0
	var fltLow: float = 0.0
	var intSteps: int = 0

	## A spot on it: fltAcross from its middle, fltBack from its foot.
	func spot(fltAcross: float, fltBack: float) -> Vector2:
		return vc2Foot + Vector2(-vc2Down.y, vc2Down.x) * fltAcross - vc2Down * fltBack

	## Its ground, and fltOut metres in front of it.
	func outline(fltOut: float = 0.0, fltSide: float = 0.0) -> PackedVector2Array:
		return CityGeom.positive(PackedVector2Array([spot(-fltHalf - fltSide, -fltOut), spot(fltHalf + fltSide, -fltOut),
			spot(fltHalf + fltSide, fltRun + fltSide), spot(-fltHalf - fltSide, fltRun + fltSide)]))


class Terrace:
	extends RefCounted
	var pckPolygon: PackedVector2Array
	## The way the plaza rises, the same for all its terraces.
	var vc2Up: Vector2
	## The height of its top (as the builders' ground_at gives heights, not above the ground).
	var fltLevel: float = 0.0
	## Where it ends along the slope, and its neighbours' levels there (NAN: the plaza's own edge).
	var fltFrom: float = 0.0
	var fltTo: float = 0.0
	var fltBelow: float = NAN
	var fltAbove: float = NAN
	var arrFlights: Array[Flight] = []


# ---------------------------------------------------------------- where they are

## Works out the lot's terraces (none: it stays as it is). objGround is any of the cell's builders
## that follows the ground.
static func plan(objData: CityCellData, objBlock: CityCellData.Block, objLot: CityCellData.Lot, objGround: CityMeshBuilder) -> void:
	objLot.arrTerraces = []
	if not objGround.bolTerrain or not _may(objData, objBlock, objLot):
		return
	var pckPoly: PackedVector2Array = CityGeom.positive(objLot.pckPolygon)
	var pckSpots: PackedVector2Array = _samples(pckPoly)
	var vc2Rise: Vector2 = Vector2(INF, -INF)
	for vc2P: Vector2 in pckSpots:
		var fltH: float = objGround.ground_at(vc2P.x, vc2P.y)
		vc2Rise = Vector2(minf(vc2Rise.x, fltH), maxf(vc2Rise.y, fltH))
	if vc2Rise.y - vc2Rise.x < FLT_LEAST_RISE:
		return
	var vc2Up: Vector2 = _uphill(pckPoly, pckSpots, objGround)
	if vc2Up == Vector2.ZERO:
		return
	var vc2Span: Vector2 = _span(pckPoly, vc2Up)
	var fltDeep: float = vc2Span.y - vc2Span.x
	var intCount: int = clampi(roundi((vc2Rise.y - vc2Rise.x) / FLT_RISE), 1, maxi(1, floori(fltDeep / FLT_LEAST_DEPTH)))
	var arrOut: Array[Terrace] = []
	for intI: int in range(intCount):
		var objNew: Terrace = Terrace.new()
		objNew.fltFrom = vc2Span.x + fltDeep * float(intI) / float(intCount)
		objNew.fltTo = vc2Span.x + fltDeep * float(intI + 1) / float(intCount)
		objNew.pckPolygon = pckPoly
		objNew.vc2Up = vc2Up
		if intI < intCount - 1:
			objNew.pckPolygon = CityGeom.clip_half_plane(objNew.pckPolygon, vc2Up, objNew.fltTo)
		if intI > 0:
			objNew.pckPolygon = CityGeom.clip_half_plane(objNew.pckPolygon, -vc2Up, -objNew.fltFrom)
		if objNew.pckPolygon.size() < 3:
			return
		var fltHigh: float = -INF
		for vc2P: Vector2 in _samples(objNew.pckPolygon):
			fltHigh = maxf(fltHigh, objGround.ground_at(vc2P.x, vc2P.y))
		objNew.fltLevel = fltHigh + FLT_TOP
		arrOut.append(objNew)
	for intI: int in range(1, intCount):
		arrOut[intI].fltBelow = arrOut[intI - 1].fltLevel
		arrOut[intI - 1].fltAbove = arrOut[intI].fltLevel
	for objTerrace: Terrace in arrOut:
		_plan_flights(objBlock, objLot, objTerrace, objGround)
	objLot.arrTerraces = arrOut


## True for a plaza with nothing standing on it or cut into it.
static func _may(objData: CityCellData, objBlock: CityCellData.Block, objLot: CityCellData.Lot) -> bool:
	if objLot.intType != CityCellData.LotType.PLAZA or objLot.fltHeight > 0.0 or objLot.bolTrench or objLot.intPart >= 0 \
			or objLot.intWalled >= 0 or (objBlock.bolWet and objData.bolShore) or CityGeom.area(objLot.pckPolygon) < FLT_LEAST_AREA:
		return false
	for objOther: CityCellData.Lot in objBlock.arrLots:
		if objOther != objLot and objOther.fltHeight > 0.0 and _overlap(objOther.pckPolygon, objLot.pckPolygon):
			return false
	for pckArea: PackedVector2Array in objData.arrCorridors + objData.arrLowRamps:
		if _overlap(pckArea, objLot.pckPolygon):
			return false
	for objGarage: CityCellData.Garage in objData.arrGarages:
		if _overlap(CityGarages.outline(objGarage), objLot.pckPolygon):
			return false
	for objCrossing: CityCellData.Crossing in objData.arrCrossings:
		if _overlap(objCrossing.outline(objCrossing.fltHalf + objCrossing.fltBase, objCrossing.fltWide), objLot.pckPolygon):
			return false
	# An alley, a drain trench, a subway stair or a golf course.
	for objRoad: CityCellData.Road in objData.arrRoads:
		if _overlap(CityGeom.ribbon(objRoad.vc2A, objRoad.vc2B, objRoad.fltWidth), objLot.pckPolygon):
			return false
	var arrLeft: Array[PackedVector2Array] = CitySewer.carve(objData, [objLot.pckPolygon] as Array[PackedVector2Array])
	return arrLeft.size() == 1 and arrLeft[0] == objLot.pckPolygon


static func _overlap(pckA: PackedVector2Array, pckB: PackedVector2Array) -> bool:
	return pckA.size() >= 3 and not Geometry2D.intersect_polygons(pckA, pckB).is_empty()


## Spots all over a convex polygon: its corners, along its edges and inside.
static func _samples(pckPoly: PackedVector2Array) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	for intI: int in range(pckPoly.size()):
		var vc2A: Vector2 = pckPoly[intI]
		var vc2B: Vector2 = pckPoly[(intI + 1) % pckPoly.size()]
		var intCuts: int = maxi(1, ceili(vc2A.distance_to(vc2B) / FLT_SAMPLE))
		for intC: int in range(intCuts):
			pckOut.append(vc2A.lerp(vc2B, float(intC) / float(intCuts)))
	var rctBox: Rect2 = CityHighwayStreets.box(pckPoly)
	var fltZ: float = rctBox.position.y + FLT_SAMPLE * 0.5
	while fltZ < rctBox.end.y:
		var fltX: float = rctBox.position.x + FLT_SAMPLE * 0.5
		while fltX < rctBox.end.x:
			if CityGeom.contains_convex(pckPoly, Vector2(fltX, fltZ)):
				pckOut.append(Vector2(fltX, fltZ))
			fltX += FLT_SAMPLE
		fltZ += FLT_SAMPLE
	return pckOut


## How far a polygon reaches along a direction: [from, to].
static func _span(pckPoly: PackedVector2Array, vc2Way: Vector2) -> Vector2:
	var vc2Out: Vector2 = Vector2(INF, -INF)
	for vc2P: Vector2 in pckPoly:
		vc2Out = Vector2(minf(vc2Out.x, vc2P.dot(vc2Way)), maxf(vc2Out.y, vc2P.dot(vc2Way)))
	return vc2Out


## The way the ground rises (a plane fitted to it), turned square to an edge of the plaza if it nearly is.
static func _uphill(pckPoly: PackedVector2Array, pckSpots: PackedVector2Array, objGround: CityMeshBuilder) -> Vector2:
	var vc2Mid: Vector2 = Vector2.ZERO
	for vc2P: Vector2 in pckSpots:
		vc2Mid += vc2P / float(pckSpots.size())
	var fltXx: float = 0.0
	var fltXz: float = 0.0
	var fltZz: float = 0.0
	var vc2Sum: Vector2 = Vector2.ZERO
	for vc2P: Vector2 in pckSpots:
		var vc2R: Vector2 = vc2P - vc2Mid
		fltXx += vc2R.x * vc2R.x
		fltXz += vc2R.x * vc2R.y
		fltZz += vc2R.y * vc2R.y
		vc2Sum += vc2R * objGround.ground_at(vc2P.x, vc2P.y)
	var fltDet: float = fltXx * fltZz - fltXz * fltXz
	if absf(fltDet) < 0.001:
		return Vector2.ZERO
	var vc2Slope: Vector2 = Vector2(vc2Sum.x * fltZz - vc2Sum.y * fltXz, vc2Sum.y * fltXx - vc2Sum.x * fltXz) / fltDet
	var vc2Best: Vector2 = vc2Slope.normalized()
	var fltBest: float = FLT_SNAP
	for intI: int in range(pckPoly.size()):
		var vc2D: Vector2 = pckPoly[(intI + 1) % pckPoly.size()] - pckPoly[intI]
		if vc2D.length() < FLT_LEAST_DEPTH:
			continue
		vc2D = vc2D.normalized()
		var vc2N: Vector2 = Vector2(vc2D.y, -vc2D.x)
		var vc2Across: Vector2 = _span(pckPoly, vc2D)
		var fltLeft: float = absf(vc2Slope.dot(vc2D)) * (vc2Across.y - vc2Across.x)
		if fltLeft < fltBest:
			fltBest = fltLeft
			vc2Best = vc2N * signf(vc2N.dot(vc2Slope))
	return vc2Best


## Steps and ramps down from one terrace: to the terrace next to it where that is lower, and out to the
## street on the downhill sides.
static func _plan_flights(objBlock: CityCellData.Block, objLot: CityCellData.Lot, objTerrace: Terrace, objGround: CityMeshBuilder) -> void:
	var pckP: PackedVector2Array = objTerrace.pckPolygon
	for intI: int in range(pckP.size()):
		var vc2A: Vector2 = pckP[intI]
		var vc2B: Vector2 = pckP[(intI + 1) % pckP.size()]
		var fltLong: float = vc2A.distance_to(vc2B)
		if fltLong < FLT_STEPS_LEAST + 1.0:
			continue
		var vc2D: Vector2 = (vc2B - vc2A) / fltLong
		var vc2Out: Vector2 = Vector2(vc2D.y, -vc2D.x)
		var fltNext: float = _next_level(objTerrace, vc2A, vc2B)
		if is_nan(fltNext):
			# Only out onto a pavement, and only where the ground falls away.
			if vc2Out.dot(objTerrace.vc2Up) > -0.5 or _is_shut(objBlock, objLot, (vc2A + vc2B) * 0.5, vc2Out):
				continue
		elif objTerrace.fltLevel - fltNext < FLT_STEP:
			continue
		var arrShares: Array[float] = [0.5]
		if fltLong > FLT_LONG_EDGE:
			arrShares = [0.27, 0.73]
		for fltShare: float in arrShares:
			_add_set(objTerrace, vc2A, vc2D, vc2Out, fltLong, fltShare, fltNext, objGround)


## The level of the terrace past this edge, or NAN on the plaza's own edge.
static func _next_level(objTerrace: Terrace, vc2A: Vector2, vc2B: Vector2) -> float:
	for arrCut: Array in [[objTerrace.fltFrom, objTerrace.fltBelow], [objTerrace.fltTo, objTerrace.fltAbove]]:
		if not is_nan(float(arrCut[1])) and absf(vc2A.dot(objTerrace.vc2Up) - float(arrCut[0])) < 0.02 and absf(vc2B.dot(objTerrace.vc2Up) - float(arrCut[0])) < 0.02:
			return float(arrCut[1])
	return NAN


## True if a neighbouring lot is right outside this edge, not the pavement.
static func _is_shut(objBlock: CityCellData.Block, objLot: CityCellData.Lot, vc2Mid: Vector2, vc2Out: Vector2) -> bool:
	for objOther: CityCellData.Lot in objBlock.arrLots:
		if objOther != objLot and not CityGeom.clip_segment_convex(vc2Mid + vc2Out * 0.02, vc2Mid + vc2Out * 3.0, objOther.pckPolygon).is_empty():
			return true
	return false


## Steps with a ramp beside them, as wide as there is room for; without the ramp, or not at all, if there isn't.
static func _add_set(objTerrace: Terrace, vc2A: Vector2, vc2D: Vector2, vc2Out: Vector2, fltLong: float, fltShare: float, fltNext: float,
		objGround: CityMeshBuilder) -> void:
	var fltRoom: float = (fltLong if fltShare == 0.5 else fltLong * 0.5) - 1.0
	var fltWide: float = clampf(fltRoom * 0.4, FLT_STEPS_LEAST, FLT_STEPS_WIDE)
	for bolWithRamp: bool in [true, false]:
		var fltAll: float = fltWide + (FLT_BETWEEN + FLT_RAMP_WIDE if bolWithRamp else 0.0)
		if fltAll > fltRoom:
			continue
		var fltStart: float = fltLong * fltShare - fltAll * 0.5
		var objSteps: Flight = _flight(objTerrace, vc2A + vc2D * (fltStart + fltWide * 0.5), vc2D, vc2Out, fltWide * 0.5, false, fltNext, objGround)
		if objSteps == null:
			continue
		if bolWithRamp:
			var objRamp: Flight = _flight(objTerrace, vc2A + vc2D * (fltStart + fltAll - FLT_RAMP_WIDE * 0.5), vc2D, vc2Out, FLT_RAMP_WIDE * 0.5, true, fltNext, objGround)
			if objRamp == null:
				continue
			objTerrace.arrFlights.append(objRamp)
		objTerrace.arrFlights.append(objSteps)
		return


## One of them, or null if it doesn't fit on the terrace or there is hardly any drop.
static func _flight(objTerrace: Terrace, vc2Foot: Vector2, vc2D: Vector2, vc2Out: Vector2, fltHalf: float, bolRamp: bool, fltNext: float,
		objGround: CityMeshBuilder) -> Flight:
	var objOut: Flight = Flight.new()
	objOut.bolRamp = bolRamp
	objOut.vc2Foot = vc2Foot
	objOut.vc2Down = vc2Out
	objOut.fltHalf = fltHalf
	objOut.fltLow = fltNext
	if is_nan(fltNext):
		# Down to the lower end of its foot: the pavement can slope along it.
		var vc2P: Vector2 = vc2Foot - vc2D * fltHalf
		var vc2Q: Vector2 = vc2Foot + vc2D * fltHalf
		objOut.fltLow = minf(objGround.ground_at(vc2P.x, vc2P.y), objGround.ground_at(vc2Q.x, vc2Q.y)) + CityBlockout.Y_SLAB
	var fltDrop: float = objTerrace.fltLevel - objOut.fltLow
	if fltDrop < FLT_STEP:
		return null
	objOut.intSteps = ceili(fltDrop / FLT_STEP - 0.01)
	objOut.fltRun = maxf(float(objOut.intSteps - 1), 1.0) * FLT_TREAD
	if bolRamp:
		objOut.fltRun = fltDrop / FLT_RAMP_SLOPE
		if not _fits(objTerrace, objOut):
			objOut.fltRun = fltDrop / FLT_RAMP_STEEPEST
	return objOut if _fits(objTerrace, objOut) else null


## True if it is all on the terrace, with room to stand behind it and clear of the ones already there.
static func _fits(objTerrace: Terrace, objFlight: Flight) -> bool:
	for vc2Corner: Vector2 in [objFlight.spot(-objFlight.fltHalf - 0.4, 0.05), objFlight.spot(objFlight.fltHalf + 0.4, 0.05),
			objFlight.spot(-objFlight.fltHalf - 0.4, objFlight.fltRun + 1.5), objFlight.spot(objFlight.fltHalf + 0.4, objFlight.fltRun + 1.5)]:
		if not CityGeom.contains_convex(objTerrace.pckPolygon, vc2Corner):
			return false
	for objOther: Flight in objTerrace.arrFlights:
		if _overlap(objOther.outline(0.0, 0.3), objFlight.outline()):
			return false
	return true


# ---------------------------------------------------------------- for what stands on them

## The height to stand something fltR metres round at on a terraced plaza (absolute, as Terrace.fltLevel), or
## NAN where it has no room: off the plaza, over a terrace's edge, or on or right by steps.
static func level_at(objLot: CityCellData.Lot, vc2At: Vector2, fltR: float) -> float:
	var fltOut: float = NAN
	for objTerrace: Terrace in objLot.arrTerraces:
		if CityGeom.contains_convex(objTerrace.pckPolygon, vc2At):
			fltOut = objTerrace.fltLevel
		elif CityGeom.closest_on_boundary(objTerrace.pckPolygon, vc2At).distance_to(vc2At) < fltR:
			return NAN
		for objFlight: Flight in objTerrace.arrFlights:
			var pckClear: PackedVector2Array = objFlight.outline(1.5)
			if CityGeom.contains_convex(pckClear, vc2At) or CityGeom.closest_on_boundary(pckClear, vc2At).distance_to(vc2At) < fltR:
				return NAN
	return fltOut


# ---------------------------------------------------------------- building them

## Builds a lot's terraces: tops, walls, steps and ramps into objSlabs, all solid in objCol, and the
## lamps by the steps into objFine.
static func build(objLot: CityCellData.Lot, colTop: Color, objSlabs: CityMeshBuilder, objFine: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	# Heights here are absolute, so nothing is to be lifted.
	for objB: CityMeshBuilder in [objSlabs, objFine, objCol]:
		objB.fltPad = 0.0
	for objTerrace: Terrace in objLot.arrTerraces:
		var arrTop: Array[PackedVector2Array] = [objTerrace.pckPolygon]
		for objFlight: Flight in objTerrace.arrFlights:
			arrTop = _cut(arrTop, objFlight)
		for pckPiece: PackedVector2Array in arrTop:
			objSlabs.flat(pckPiece, objTerrace.fltLevel, colTop)
			objCol.flat(pckPiece, objTerrace.fltLevel, Color.WHITE)
		_edges(objTerrace, objSlabs, objCol)
		for objFlight: Flight in objTerrace.arrFlights:
			_build_flight(objTerrace, objFlight, objSlabs, objCol)
			for fltSide: float in [-1.0, 1.0]:
				_lamp(objFlight.spot((objFlight.fltHalf + FLT_BETWEEN * 0.5) * fltSide, FLT_GUARD_THICK * 0.5), objTerrace.fltLevel, objFine)
	for objB: CityMeshBuilder in [objSlabs, objFine, objCol]:
		objB.clear_pad()


## The convex pieces left when a flight's ground is taken out of them.
static func _cut(arrPieces: Array[PackedVector2Array], objFlight: Flight) -> Array[PackedVector2Array]:
	var arrOut: Array[PackedVector2Array] = []
	var vc2Side: Vector2 = Vector2(-objFlight.vc2Down.y, objFlight.vc2Down.x)
	var fltMid: float = objFlight.vc2Foot.dot(vc2Side)
	var fltBack: float = objFlight.vc2Foot.dot(objFlight.vc2Down) - objFlight.fltRun
	for pckPiece: PackedVector2Array in arrPieces:
		var pckFront: PackedVector2Array = CityGeom.clip_half_plane(pckPiece, -objFlight.vc2Down, -fltBack)
		for pckPart: PackedVector2Array in [CityGeom.clip_half_plane(pckPiece, objFlight.vc2Down, fltBack),
				CityGeom.clip_half_plane(pckFront, vc2Side, fltMid - objFlight.fltHalf),
				CityGeom.clip_half_plane(pckFront, -vc2Side, -(fltMid + objFlight.fltHalf))]:
			if pckPart.size() >= 3 and CityGeom.area(pckPart) > 0.001:
				arrOut.append(pckPart)
	return arrOut


## The walls down from a terrace's edges, open where steps and ramps come up, and the low wall on top.
static func _edges(objTerrace: Terrace, objOut: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var pckP: PackedVector2Array = objTerrace.pckPolygon
	var fltTop: float = objTerrace.fltLevel
	for intI: int in range(pckP.size()):
		var vc2A: Vector2 = pckP[intI]
		var vc2B: Vector2 = pckP[(intI + 1) % pckP.size()]
		var fltLong: float = vc2A.distance_to(vc2B)
		if fltLong < 0.05:
			continue
		var vc2D: Vector2 = (vc2B - vc2A) / fltLong
		var vc2N: Vector2 = Vector2(vc2D.y, -vc2D.x)
		var fltNext: float = _next_level(objTerrace, vc2A, vc2B)
		if not is_nan(fltNext) and fltNext >= fltTop:
			continue
		var arrOpen: Array[Vector2] = []
		for objFlight: Flight in objTerrace.arrFlights:
			if objFlight.vc2Down.dot(vc2N) > 0.99 and absf((objFlight.vc2Foot - vc2A).dot(vc2N)) < 0.02:
				var fltAt: float = (objFlight.vc2Foot - vc2A).dot(vc2D)
				arrOpen.append(Vector2(fltAt - objFlight.fltHalf, fltAt + objFlight.fltHalf))
		arrOpen.sort_custom(func(vc2P: Vector2, vc2Q: Vector2) -> bool: return vc2P.x < vc2Q.x)
		var fltS: float = 0.0
		for vc2Open: Vector2 in arrOpen + ([Vector2(fltLong, fltLong)] as Array[Vector2]):
			_wall(vc2A, vc2D, vc2N, fltS, vc2Open.x, fltTop, fltNext, objOut, objCol)
			fltS = vc2Open.y


## One stretch of wall, from fltS to fltE metres along an edge, down to fltNext or (NAN) the pavement.
static func _wall(vc2A: Vector2, vc2D: Vector2, vc2N: Vector2, fltS: float, fltE: float, fltTop: float, fltNext: float,
		objOut: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	if fltE - fltS < 0.02:
		return
	var intCuts: int = maxi(1, ceili((fltE - fltS) / FLT_PIECE))
	var vc3N: Vector3 = Vector3(vc2N.x, 0.0, vc2N.y)
	# Where the low wall on top starts, or -1.
	var fltGuard: float = -1.0
	for intI: int in range(intCuts + 1):
		var fltP: float = lerpf(fltS, fltE, float(intI) / float(intCuts))
		var fltQ: float = lerpf(fltS, fltE, float(intI + 1) / float(intCuts))
		var fltFootP: float = _foot(vc2A + vc2D * fltP, fltNext, objOut)
		var fltFootQ: float = _foot(vc2A + vc2D * fltQ, fltNext, objOut)
		var bolDrop: bool = intI < intCuts and fltTop - maxf(fltFootP, fltFootQ) >= FLT_GUARD_DROP
		if bolDrop and fltGuard < 0.0:
			fltGuard = fltP
		elif not bolDrop and fltGuard >= 0.0:
			for objInto: CityMeshBuilder in [objOut, objCol]:
				objInto.wall(vc2A + vc2D * fltGuard - vc2N * FLT_GUARD_THICK * 0.5, vc2A + vc2D * fltP - vc2N * FLT_GUARD_THICK * 0.5,
					fltTop, fltTop, FLT_GUARD_HIGH, FLT_GUARD_THICK, COL_GUARD)
			fltGuard = -1.0
		if intI == intCuts:
			break
		# A little into what is below, so no gap shows.
		var vc2P: Vector2 = vc2A + vc2D * fltP
		var vc2Q: Vector2 = vc2A + vc2D * fltQ
		for objInto: CityMeshBuilder in [objOut, objCol]:
			objInto.quad_out(Vector3(vc2P.x, minf(fltFootP - 0.1, fltTop), vc2P.y), Vector3(vc2Q.x, minf(fltFootQ - 0.1, fltTop), vc2Q.y),
				Vector3(vc2Q.x, fltTop, vc2Q.y), Vector3(vc2P.x, fltTop, vc2P.y), vc3N, COL_WALL)


static func _foot(vc2At: Vector2, fltNext: float, objGround: CityMeshBuilder) -> float:
	return objGround.ground_at(vc2At.x, vc2At.y) + CityBlockout.Y_SLAB if is_nan(fltNext) else fltNext


static func _at(objFlight: Flight, fltAcross: float, fltBack: float, fltY: float) -> Vector3:
	var vc2P: Vector2 = objFlight.spot(fltAcross, fltBack)
	return Vector3(vc2P.x, fltY, vc2P.y)


## Steps or a ramp, and the sides of the cut they are in. Steps are solid as a smooth slope over their edges.
static func _build_flight(objTerrace: Terrace, objFlight: Flight, objOut: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltH: float = objFlight.fltHalf
	var fltRun: float = objFlight.fltRun
	var fltLow: float = objFlight.fltLow
	var fltTop: float = objTerrace.fltLevel
	var vc3Down: Vector3 = Vector3(objFlight.vc2Down.x, 0.0, objFlight.vc2Down.y)
	var vc3Side: Vector3 = Vector3(-objFlight.vc2Down.y, 0.0, objFlight.vc2Down.x)
	for objInto: CityMeshBuilder in [objOut, objCol]:
		for fltSide: float in [-1.0, 1.0]:
			objInto.quad_out(_at(objFlight, fltH * fltSide, 0.0, fltLow - 0.1), _at(objFlight, fltH * fltSide, fltRun, fltLow - 0.1),
				_at(objFlight, fltH * fltSide, fltRun, fltTop), _at(objFlight, fltH * fltSide, 0.0, fltTop), -vc3Side * fltSide, COL_WALL)
	var fltFirst: float = 0.0
	if not objFlight.bolRamp:
		fltFirst = (fltTop - fltLow) / float(objFlight.intSteps)
		for intI: int in range(objFlight.intSteps):
			var fltS: float = minf(float(intI) * FLT_TREAD, fltRun)
			var fltY: float = fltLow + fltFirst * float(intI + 1)
			objOut.quad_out(_at(objFlight, -fltH, fltS, fltY - fltFirst - (0.1 if intI == 0 else 0.0)), _at(objFlight, fltH, fltS, fltY - fltFirst - (0.1 if intI == 0 else 0.0)),
				_at(objFlight, fltH, fltS, fltY), _at(objFlight, -fltH, fltS, fltY), vc3Down, COL_RISER)
			if intI < objFlight.intSteps - 1:
				objOut.quad_out(_at(objFlight, -fltH, fltS, fltY), _at(objFlight, fltH, fltS, fltY), _at(objFlight, fltH, fltS + FLT_TREAD, fltY),
					_at(objFlight, -fltH, fltS + FLT_TREAD, fltY), Vector3.UP, COL_TREAD)
		objCol.quad_out(_at(objFlight, -fltH, 0.0, fltLow - 0.1), _at(objFlight, fltH, 0.0, fltLow - 0.1), _at(objFlight, fltH, 0.0, fltLow + fltFirst),
			_at(objFlight, -fltH, 0.0, fltLow + fltFirst), vc3Down, COL_RISER)
	for objInto: CityMeshBuilder in ([objOut, objCol] if objFlight.bolRamp else [objCol]) as Array[CityMeshBuilder]:
		objInto.quad_out(_at(objFlight, -fltH, 0.0, fltLow + fltFirst), _at(objFlight, fltH, 0.0, fltLow + fltFirst), _at(objFlight, fltH, fltRun, fltTop),
			_at(objFlight, -fltH, fltRun, fltTop), Vector3.UP * fltRun + vc3Down * (fltTop - fltLow - fltFirst), COL_RAMP)


## A knee-high lamp at the head of a wall beside steps.
static func _lamp(vc2At: Vector2, fltLevel: float, objFine: CityMeshBuilder) -> void:
	var fltFoot: float = fltLevel + FLT_GUARD_HIGH
	objFine.box(Vector3(vc2At.x, fltFoot, vc2At.y), Vector3(0.09, 0.0, 0.0), Vector3(0.0, FLT_GUARD_HIGH + 0.02, 0.0), Vector3(0.0, 0.0, 0.09), CityPlaceholders.COL_BOLLARD)
	objFine.box(Vector3(vc2At.x, fltFoot + FLT_GUARD_HIGH + 0.1, vc2At.y), Vector3(0.11, 0.0, 0.0), Vector3(0.0, 0.08, 0.0), Vector3(0.0, 0.0, 0.11), CityBuildings.COL_LAMP)
