class_name CityShoreWays
extends RefCounted
## Ways out of the water along the city's waterfront (Jyve, 2026-12-27): here and there the
## seawall's parapet opens for a boat ramp, stairs down into the water or a sloped beach. Pure
## data, planned at the end of CityLayout.make_cell on a worker thread; CityShoreWaysMesh draws
## them and CityStreets leaves the parapet open (kept_spans).
##
## Each district's shoreline is cut into stretches of about CitySettings.fltShoreWayEvery metres,
## and each stretch has a fltShoreWays chance of one. Which kind is rolled too, but a boat ramp
## needs clear ground behind it as far as a road or car park. If the rolled kind fits nowhere
## along the stretch the others are tried. All of it is over open water, inside its own district,
## and clear of bridges, piers, highways and stair holes. Where the giant sea wall stands there
## are none on the sea (it stays a barrier); lakes still have them.

## LANDING: the way in to the car ferry's port or dock (CityFerries), which puts it there itself.
enum Kind { RAMP, STAIRS, BEACH, LANDING }

## How far under the water's surface they reach: past a swimmer's feet (WalkController), metres.
const FLT_DEEP: float = 2.0
## Metres down for each metre out.
const FLT_RAMP_SLOPE: float = 0.15
const FLT_BEACH_SLOPE: float = 0.155
const FLT_STEP_RUN: float = 0.3
const FLT_STEP_RISE: float = 0.17 # About: step_rise().
## Half the opening in the parapet: ramps, stairs, and beaches from and to, metres.
const FLT_RAMP_HALF: float = 3.0
const FLT_STAIRS_HALF: float = 3.5
const FLT_BEACH_HALF_MIN: float = 5.0
const FLT_BEACH_HALF_MAX: float = 14.0
## Stairs' side walls and a ramp's kerbs stand inside the opening, this thick, metres.
const FLT_CHEEK: float = 0.4
## How far the shoreline may bend back from the straight front of an opening, metres.
const FLT_BEND: float = 1.6
## A beach's sand runs this far in under the land, so a shore that turns away leaves no gap.
const FLT_TUCK: float = 4.0
## A boat ramp's way in: a road or car park within this far of the water, metres.
const FLT_ROOM: float = 34.0
## Spots tried for each kind along a stretch.
const INT_TRIES: int = 10
## Kept clear between these and piers, and each other, metres.
const FLT_CLEAR: float = 5.0


## One way out. Its frame: vc2At is the middle of its straight front edge, vc2Out points out over
## the water and side() along the shore (the way CityCellData.pckShore runs, land on the left).
class WayOut:
	extends RefCounted
	var intKind: int = Kind.STAIRS
	var vc2At: Vector2
	var vc2Out: Vector2 = Vector2.RIGHT
	## Half the opening in the parapet.
	var fltHalf: float = FLT_STAIRS_HALF
	## How far out it goes.
	var fltLength: float = 6.0
	## The top, above the ground.
	var fltTop: float = 0.2
	## The shoreline across the opening, as (along, out) in this frame, along rising; out is 0 or less.
	var pckEdge: PackedVector2Array = PackedVector2Array()
	## Its outline from above, on the water.
	var pckPolygon: PackedVector2Array = PackedVector2Array()
	## Boat ramps: how far inland the shore park's kerb is, and where the paving ends (on the road).
	var fltPark: float = 0.0
	var fltInland: float = 0.0
	var intSeed: int = 0

	func side() -> Vector2:
		return Vector2(-vc2Out.y, vc2Out.x)

	func to_cell(fltAlong: float, fltOut: float) -> Vector2:
		return vc2At + side() * fltAlong + vc2Out * fltOut

	func to_frame(vc2P: Vector2) -> Vector2:
		return Vector2((vc2P - vc2At).dot(side()), (vc2P - vc2At).dot(vc2Out))

	## The land behind the opening that nothing may be planted on.
	func keeps_clear(vc2P: Vector2) -> bool:
		var vc2F: Vector2 = to_frame(vc2P)
		return absf(vc2F.x) < fltHalf + 1.5 and vc2F.y < 3.0 and vc2F.y > -maxf(fltInland + 1.0, 14.0)


## A run of shoreline: its points in order and how far along each one is.
class Chain:
	extends RefCounted
	var pckPoints: PackedVector2Array = PackedVector2Array()
	var pckAlong: PackedFloat32Array = PackedFloat32Array()

	func length() -> float:
		return pckAlong[pckAlong.size() - 1]

	func at(fltU: float) -> Vector2:
		var intI: int = clampi(pckAlong.bsearch(fltU), 1, pckAlong.size() - 1)
		return pckPoints[intI - 1].lerp(pckPoints[intI], clampf(inverse_lerp(pckAlong[intI - 1], pckAlong[intI], fltU), 0.0, 1.0))


## Fills objData.arrWaysOut (built shore districts; after the roads, piers and stair holes).
static func plan(objData: CityCellData, objLayout: CityLayout) -> void:
	var resSettings: CitySettings = objLayout.resSettings
	if not objData.bolShore or objData.pckShore.size() < 2 or resSettings.fltShoreWays <= 0.0:
		return
	var fltEvery: float = maxf(resSettings.fltShoreWayEvery, 40.0)
	var arrAreas: Array[PackedVector2Array] = []
	var bolLooked: bool = false
	var intRun: int = 0
	for objChain: Chain in chains(objData.pckShore):
		intRun += 1
		# What is left over at the end is a shorter stretch, with less of a chance.
		var intStretches: int = ceili(objChain.length() / fltEvery)
		for intK: int in range(intStretches):
			var fltFrom: float = float(intK) * fltEvery
			var fltTo: float = minf(fltFrom + fltEvery, objChain.length())
			var intSeed: int = CitySettings.hash_ints([objData.intSeed, 611, intRun, intK])
			if CitySettings.rand01([intSeed, 1]) >= resSettings.fltShoreWays * (fltTo - fltFrom) / fltEvery:
				continue
			if not bolLooked:
				bolLooked = true
				arrAreas = CityHighwayStreets.keep_out(objData, objLayout.objHighways)
			var objWay: WayOut = _find(objData, objLayout, objChain, fltFrom, fltTo, intSeed, arrAreas)
			if objWay != null:
				objData.arrWaysOut.append(objWay)


## The way in to a ferry landing at fltU along a run of shoreline, fltLong metres out over the water, or null. As a boat
## ramp at first, as fits() then also wants a way to a road behind it.
static func landing(objData: CityCellData, objChain: Chain, fltU: float, fltHalf: float, fltLong: float) -> WayOut:
	var objWay: WayOut = _make(objData, objChain, fltU, Kind.RAMP, fltHalf)
	if objWay == null:
		return null
	objWay.fltLength = fltLong
	objWay.pckPolygon = CityGeom.positive(PackedVector2Array([objWay.to_cell(-fltHalf, 0.0), objWay.to_cell(-fltHalf, fltLong),
		objWay.to_cell(fltHalf, fltLong), objWay.to_cell(fltHalf, 0.0)]))
	return objWay


## The shoreline's short segments joined into runs, in the order they are in the cell.
static func chains(pckShore: PackedVector2Array) -> Array[Chain]:
	var dicFrom: Dictionary[Vector2i, int] = {}
	var dicTo: Dictionary[Vector2i, int] = {}
	for intI: int in range(0, pckShore.size() - 1, 2):
		dicFrom[_key(pckShore[intI])] = intI
		dicTo[_key(pckShore[intI + 1])] = intI
	var dicDone: Dictionary[int, bool] = {}
	var arrOut: Array[Chain] = []
	# Runs with a beginning first, then what is left: closed ones (islands, ponds).
	for bolClosed: bool in [false, true]:
		for intI: int in range(0, pckShore.size() - 1, 2):
			if dicDone.has(intI) or (not bolClosed and dicTo.has(_key(pckShore[intI]))):
				continue
			var objChain: Chain = Chain.new()
			objChain.pckPoints.append(pckShore[intI])
			objChain.pckAlong.append(0.0)
			var intAt: int = intI
			while intAt >= 0 and not dicDone.has(intAt):
				dicDone[intAt] = true
				var fltStep: float = pckShore[intAt].distance_to(pckShore[intAt + 1])
				if fltStep > 0.01:
					objChain.pckPoints.append(pckShore[intAt + 1])
					objChain.pckAlong.append(objChain.length() + fltStep)
				intAt = dicFrom.get(_key(pckShore[intAt + 1]), -1)
			if objChain.pckPoints.size() >= 2:
				arrOut.append(objChain)
	return arrOut


static func _key(vc2P: Vector2) -> Vector2i:
	return Vector2i(roundi(vc2P.x * 20.0), roundi(vc2P.y * 20.0))


static func _find(objData: CityCellData, objLayout: CityLayout, objChain: Chain, fltFrom: float, fltTo: float, intSeed: int,
		arrAreas: Array[PackedVector2Array]) -> WayOut:
	var arrKinds: Array[int] = [Kind.RAMP, Kind.STAIRS, Kind.BEACH]
	var intFirst: int = int(CitySettings.rand01([intSeed, 2]) * 3.0) % 3
	var fltShift: float = CitySettings.rand01([intSeed, 3])
	for intN: int in range(3):
		var intKind: int = arrKinds[(intFirst + intN) % 3]
		for intTry: int in range(INT_TRIES):
			var fltU: float = lerpf(fltFrom, fltTo, fposmod(fltShift + float(intTry) * 0.618, 1.0))
			var fltHalf: float = FLT_RAMP_HALF if intKind == Kind.RAMP else FLT_STAIRS_HALF
			if intKind == Kind.BEACH:
				# Smaller and smaller ones, where the big ones don't fit.
				fltHalf = lerpf(FLT_BEACH_HALF_MIN, FLT_BEACH_HALF_MAX, CitySettings.rand01([intSeed, 4]) * (1.0 - float(intTry) / float(INT_TRIES)))
			var objWay: WayOut = _make(objData, objChain, fltU, intKind, fltHalf)
			if objWay == null:
				continue
			objWay.intSeed = intSeed
			if fits(objData, objLayout, objWay, arrAreas):
				return objWay
	return null


## One at fltU along the run, or null where the shore bends too much there or the run ends.
static func _make(objData: CityCellData, objChain: Chain, fltU: float, intKind: int, fltHalf: float) -> WayOut:
	var fltSpan: float = fltHalf + 2.0
	if fltU - fltSpan < 0.0 or fltU + fltSpan > objChain.length():
		return null
	var vc2A: Vector2 = objChain.at(fltU - fltSpan)
	var vc2B: Vector2 = objChain.at(fltU + fltSpan)
	if vc2A.distance_to(vc2B) < fltSpan * 1.8:
		return null
	var objWay: WayOut = WayOut.new()
	objWay.intKind = intKind
	objWay.fltHalf = fltHalf
	var vc2Dir: Vector2 = (vc2B - vc2A).normalized()
	# Land on the left, so the water is on the right.
	objWay.vc2Out = Vector2(vc2Dir.y, -vc2Dir.x)
	objWay.vc2At = objChain.at(fltU)
	# The shoreline across the opening, cut at its sides.
	var pckEdge: PackedVector2Array = PackedVector2Array()
	for intI: int in range(objChain.pckPoints.size() - 1):
		if objChain.pckAlong[intI + 1] < fltU - fltSpan - 6.0 or objChain.pckAlong[intI] > fltU + fltSpan + 6.0:
			continue
		var vc2P: Vector2 = objWay.to_frame(objChain.pckPoints[intI])
		var vc2Q: Vector2 = objWay.to_frame(objChain.pckPoints[intI + 1])
		if vc2Q.x <= -fltHalf or vc2P.x >= fltHalf:
			continue
		if vc2Q.x - vc2P.x < 0.001:
			return null # It doubles back.
		if pckEdge.is_empty():
			if vc2P.x > -fltHalf:
				return null
			pckEdge.append(vc2P.lerp(vc2Q, (-fltHalf - vc2P.x) / (vc2Q.x - vc2P.x)))
		pckEdge.append(vc2P.lerp(vc2Q, (fltHalf - vc2P.x) / (vc2Q.x - vc2P.x)) if vc2Q.x > fltHalf else vc2Q)
	if pckEdge.size() < 2 or pckEdge[pckEdge.size() - 1].x < fltHalf - 0.01:
		return null
	var fltLow: float = INF
	var fltHigh: float = -INF
	for vc2E: Vector2 in pckEdge:
		fltLow = minf(fltLow, vc2E.y)
		fltHigh = maxf(fltHigh, vc2E.y)
	if fltHigh - fltLow > FLT_BEND:
		return null
	# The front edge goes where the shore reaches furthest out.
	objWay.vc2At += objWay.vc2Out * fltHigh
	for vc2E: Vector2 in pckEdge:
		objWay.pckEdge.append(Vector2(vc2E.x, vc2E.y - fltHigh))
	# Level with the footpath; a ramp's paving lies on top of it.
	objWay.fltTop = CityStreets.Y_PARK + (0.06 if intKind == Kind.RAMP else 0.03)
	var fltDrop: float = objWay.fltTop - objData.fltWaterLevel + FLT_DEEP
	var fltWide: float = fltHalf
	match intKind:
		Kind.RAMP:
			objWay.fltLength = fltDrop / FLT_RAMP_SLOPE
		Kind.STAIRS:
			objWay.fltLength = float(ceili(fltDrop / step_rise(objWay.fltTop, objData.fltWaterLevel))) * FLT_STEP_RUN
		Kind.BEACH:
			objWay.fltLength = fltDrop / FLT_BEACH_SLOPE
			fltWide += objWay.fltLength
	var fltCut: float = objWay.fltLength * 0.45 if intKind == Kind.BEACH else 0.0
	objWay.pckPolygon = CityGeom.positive(PackedVector2Array([objWay.to_cell(-fltWide, 0.0), objWay.to_cell(-fltWide, objWay.fltLength - fltCut),
		objWay.to_cell(-fltWide + fltCut, objWay.fltLength), objWay.to_cell(fltWide - fltCut, objWay.fltLength),
		objWay.to_cell(fltWide, objWay.fltLength - fltCut), objWay.to_cell(fltWide, 0.0)] if fltCut > 0.0 else
		[objWay.to_cell(-fltWide, 0.0), objWay.to_cell(-fltWide, objWay.fltLength), objWay.to_cell(fltWide, objWay.fltLength), objWay.to_cell(fltWide, 0.0)]))
	return objWay


## How high each step of a stair is, metres: about FLT_STEP_RISE, but so that the water comes halfway
## up one. A step level with the water would flicker.
static func step_rise(fltTop: float, fltWaterLevel: float) -> float:
	var fltOver: float = maxf(fltTop - fltWaterLevel, FLT_STEP_RISE * 0.5)
	return fltOver / (roundf(fltOver / FLT_STEP_RISE - 0.5) + 0.5)


## Whether there is room for one: open water, clear of everything else, and for a boat ramp a way to a road.
static func fits(objData: CityCellData, objLayout: CityLayout, objWay: WayOut, arrAreas: Array[PackedVector2Array]) -> bool:
	for vc2P: Vector2 in objWay.pckPolygon:
		if not CityGeom.contains_convex(objData.pckPolygon, vc2P):
			return false
	var pckWide: PackedVector2Array = CityGeom.positive(Geometry2D.offset_polygon(objWay.pckPolygon, FLT_CLEAR)[0])
	# On a beach (CityBeach) there is a way out all along it.
	if CityBeach.touches(objData, pckWide):
		return false
	for objOther: WayOut in objData.arrWaysOut:
		if CityGeom.clip_convex(pckWide, objOther.pckPolygon).size() >= 3:
			return false
	for objPier: CityCellData.Pier in objData.arrPiers:
		if CityGeom.clip_convex(pckWide, objPier.pckPolygon).size() >= 3:
			return false
	# Bridges: no parapet or footpath near where one lands, and none may pass over.
	var vc2Left: Vector2 = objWay.to_cell(-objWay.fltHalf, 0.0)
	var vc2Right: Vector2 = objWay.to_cell(objWay.fltHalf, 0.0)
	var vc2Tip: Vector2 = objWay.to_cell(0.0, objWay.fltLength)
	if objData.near_bridge_corridor(vc2Left, vc2Right, objData.fltShoreParkWidth + 4.0) or objData.near_bridge_corridor(objWay.vc2At, vc2Tip, objWay.fltHalf + 4.0):
		return false
	for vc2End: Vector2 in objData.pckBridgeEnds:
		if CityGeom.closest_on_segment(vc2End, vc2Left, vc2Right).distance_to(vc2End) < CityStreets.FLT_BRIDGE_CLEAR + 4.0:
			return false
	for arrRoads: Array[CityCellData.Road] in [objData.arrRoads, objData.arrVirtualRoads]:
		for objRoad: CityCellData.Road in arrRoads:
			if objRoad.intDeck != CityCellData.Deck.GROUND and objRoad.length() > 0.5 \
					and CityGeom.clip_convex(pckWide, CityGeom.positive(CityGeom.ribbon(objRoad.vc2A, objRoad.vc2B, objRoad.fltWidth))).size() >= 3:
				return false
	for pckArea: PackedVector2Array in arrAreas:
		if not Geometry2D.intersect_polygons(pckWide, pckArea).is_empty():
			return false
	if CityHighwayStreets.covers(objData.arrCorridors, vc2Left, vc2Right):
		return false
	# Open water all over it, and on past its end.
	var fltWide: float = objWay.fltHalf + (objWay.fltLength * 0.6 if objWay.intKind == Kind.BEACH else 1.0)
	var intAcross: int = maxi(2, ceili(fltWide * 2.0 / 7.0))
	var fltOut: float = 4.0
	while fltOut < objWay.fltLength + 14.0:
		for intI: int in range(intAcross + 1):
			var vc2P: Vector2 = objWay.to_cell(lerpf(-fltWide, fltWide, float(intI) / float(intAcross)), fltOut)
			if not objLayout.objRegion.is_water(objData.fltOriginX + vc2P.x, objData.fltOriginZ + vc2P.y):
				return false
		fltOut += 5.0
	if objWay.intKind == Kind.BEACH and not _shore_holds_sand(objData, objWay):
		return false
	if objLayout.objWalls.objSeaWall.enabled():
		for fltSea: float in [5.0, objWay.fltLength, 45.0]:
			var vc2Sea: Vector2 = objWay.to_cell(0.0, fltSea)
			if objLayout.objWalls.objSeaWall.is_sea(objData.fltOriginX + vc2Sea.x, objData.fltOriginZ + vc2Sea.y):
				return false
	if objWay.intKind == Kind.RAMP and not _room_behind(objData, objWay):
		return false
	# Not where a subway or drain stair comes up.
	var fltBack: float = maxf(objWay.fltInland, objData.fltShoreParkWidth)
	var pckLand: PackedVector2Array = CityGeom.positive(PackedVector2Array([objWay.to_cell(-objWay.fltHalf - 1.0, -fltBack), objWay.to_cell(-objWay.fltHalf - 1.0, 2.0),
		objWay.to_cell(objWay.fltHalf + 1.0, 2.0), objWay.to_cell(objWay.fltHalf + 1.0, -fltBack)]))
	var arrLeft: Array[PackedVector2Array] = CitySewer.carve(objData, [pckLand] as Array[PackedVector2Array])
	return arrLeft.size() == 1 and arrLeft[0] == pckLand


## True if the shore either side of a beach stays near its front line: the sand has to meet it.
static func _shore_holds_sand(objData: CityCellData, objWay: WayOut) -> bool:
	for vc2P: Vector2 in objData.pckShore:
		var vc2F: Vector2 = objWay.to_frame(vc2P)
		if absf(vc2F.x) < objWay.fltHalf + objWay.fltLength * 0.8 and vc2F.y < -FLT_TUCK + 0.6 and vc2F.y > -FLT_TUCK * 3.0:
			return false
	return true


## Looks straight inland from a boat ramp for a road or car park with nothing in the way, and sets
## how far its paving goes.
static func _room_behind(objData: CityCellData, objWay: WayOut) -> bool:
	objWay.fltPark = objData.fltShoreParkWidth + FLT_BEND + 0.3
	var fltIn: float = 2.0
	while fltIn < FLT_ROOM:
		for fltAcross: float in [-objWay.fltHalf - 0.5, 0.0, objWay.fltHalf + 0.5]:
			var vc2P: Vector2 = objWay.to_cell(fltAcross, -fltIn)
			for objBlock: CityCellData.Block in objData.arrBlocks:
				if CityGeom.contains_convex(objBlock.pckPolygon, vc2P):
					return false
			for pckKerbed: PackedVector2Array in objData.arrIslands + objData.arrVerges:
				if Geometry2D.is_point_in_polygon(vc2P, pckKerbed):
					return false
		var vc2Mid: Vector2 = objWay.to_cell(0.0, -fltIn)
		if not CityGeom.contains_convex(objData.pckPolygon, vc2Mid):
			return false
		if fltIn > objWay.fltPark + 1.5 and _paved(objData, vc2Mid):
			var bolLand: bool = false
			for pckPiece: PackedVector2Array in objData.arrLandPieces:
				bolLand = bolLand or CityGeom.contains_convex(pckPiece, vc2Mid)
			objWay.fltInland = fltIn + 0.5
			return bolLand
		fltIn += 1.0
	return false


static func _paved(objData: CityCellData, vc2P: Vector2) -> bool:
	for arrRoads: Array[CityCellData.Road] in [objData.arrRoads, objData.arrVirtualRoads]:
		for objRoad: CityCellData.Road in arrRoads:
			if objRoad.intDeck == CityCellData.Deck.GROUND and CityGeom.closest_on_segment(vc2P, objRoad.vc2A, objRoad.vc2B).distance_to(vc2P) < objRoad.fltWidth * 0.5:
				return true
	for objPark: CityCellData.Parking in objData.arrParking:
		if CityGeom.contains_convex(objPark.pckPolygon, vc2P):
			return true
	return false


## The parts of the shoreline segment P to Q that keep their parapet, as shares from and to. intAt: where P
## is in pckShore, to leave the parapet out along beaches as well (CityBeach).
static func kept_spans(objData: CityCellData, vc2P: Vector2, vc2Q: Vector2, intAt: int = -1) -> Array[Vector2]:
	if intAt >= 0 and not objData.pckBeachShore.is_empty() and objData.pckBeachShore[intAt >> 1] == 1:
		return []
	var arrOut: Array[Vector2] = [Vector2(0.0, 1.0)]
	for objWay: WayOut in objData.arrWaysOut:
		var vc2A: Vector2 = objWay.to_frame(vc2P)
		var vc2B: Vector2 = objWay.to_frame(vc2Q)
		if absf(vc2A.y) > FLT_BEND + 3.0 or vc2B.x - vc2A.x < 0.001:
			continue
		var fltFrom: float = (-objWay.fltHalf - vc2A.x) / (vc2B.x - vc2A.x)
		var fltTo: float = (objWay.fltHalf - vc2A.x) / (vc2B.x - vc2A.x)
		var arrNext: Array[Vector2] = []
		for vc2Span: Vector2 in arrOut:
			if fltTo <= vc2Span.x or fltFrom >= vc2Span.y:
				arrNext.append(vc2Span)
				continue
			if fltFrom > vc2Span.x:
				arrNext.append(Vector2(vc2Span.x, fltFrom))
			if fltTo < vc2Span.y:
				arrNext.append(Vector2(fltTo, vc2Span.y))
		arrOut = arrNext
	return arrOut
