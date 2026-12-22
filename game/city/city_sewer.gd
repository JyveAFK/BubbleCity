class_name CitySewer
extends RefCounted
## The storm drains of one district cell (DESIGN.md 7): plain data, made by CityLayout at the
## end of make_cell and read by CitySewerMesh (and, later, the map tool and the walkers).
## Positions are the cell's local metres like the rest of CityCellData.
##
## The network is the road network seen from underneath. Every arterial, diagonal avenue and
## street carries a tunnel along its centreline (trunks under the big roads, branches under
## the streets; alleys have none), all with the same floor and height so they simply open
## into each other where they cross. Each trench entrance (a low lot with a sewer candidate)
## gets a straight connector tunnel from its pipe mouth to the first tunnel it meets.
##
## Depths are metres below the ground at that spot. Subway tunnels stay deeper than 17 m, so
## the two never meet (BubbleCity DESIGN.md 7 and 8).

## The tunnels' floor and height: everything shares them, so crossings need no joints.
const FLT_FLOOR: float = 8.5
const FLT_HEIGHT: float = 4.0
const FLT_TRUNK_WIDTH: float = 5.0
const FLT_BRANCH_WIDTH: float = 3.2
## Roads shorter than this get no tunnel.
const FLT_MIN_ROAD: float = 6.0

## Trench entrances: half width, shortest and longest half length of the open trench, the
## ramp's run per metre of drop, and the flat floor kept at the pipe end, metres.
const FLT_TRENCH_HALF_WIDTH: float = 4.5
const FLT_TRENCH_MIN_HALF: float = 12.0
const FLT_TRENCH_MAX_HALF: float = 20.0
const FLT_RAMP_RUN: float = 2.0
## Room kept round the trench inside its lot (the railing and its coping), metres.
const FLT_TRENCH_MARGIN: float = 1.8
## Entrance lots keep this far from the tunnels of arterials and diagonals, so the junctions
## the subway's stations sit on stay clear, and from the highway loops, metres.
const FLT_MAIN_CLEAR: float = 45.0
const FLT_HIGHWAY_CLEAR: float = 45.0
const FLT_ENTRANCE_CHANCE: float = 0.55
const FLT_MAX_CONNECTOR: float = 70.0


## A straight tunnel along vc2A to vc2B.
class Tube:
	extends RefCounted
	var vc2A: Vector2
	var vc2B: Vector2
	var fltWidth: float = 3.2
	## False for the tunnels of the roads the neighbouring districts draw (kept only so the ends
	## here open into them).
	var bolDraw: bool = true
	## True for the connector tunnels' start at the trench: no end wall there.
	var bolOpenA: bool = false
	## Where the walls are left open (a tunnel crosses or ends in this one): per side (left, right
	## of the direction of travel), pairs of metres along the tube from vc2A.
	var arrOpenLeft: Array[Vector2] = []
	var arrOpenRight: Array[Vector2] = []

	func length() -> float:
		return vc2A.distance_to(vc2B)

	func direction() -> Vector2:
		return (vc2B - vc2A).normalized()

	## The lateral unit vector the "left" wall is along (a quarter turn from the direction).
	func side() -> Vector2:
		var vc2D: Vector2 = direction()
		return Vector2(-vc2D.y, vc2D.x)


## A trench entrance: an open trench sunk into a lot, ramp down at one end, the pipe mouth in
## the other end wall.
class Entrance:
	extends RefCounted
	var vc2Centre: Vector2
	## Unit vector along the trench, pointing from the ramp's top towards the pipe end.
	var vc2U: Vector2
	## Unit vector across it.
	var vc2V: Vector2
	var fltHalfLength: float = 12.0
	var fltHalfWidth: float = 4.5
	var intSeed: int = 0

	## A point at fltU along the trench from its middle (positive towards the pipe) and fltV
	## across it.
	func at(fltU: float, fltV: float) -> Vector2:
		return vc2Centre + vc2U * fltU + vc2V * fltV

	func outline(fltGrow: float = 0.0) -> PackedVector2Array:
		var fltL: float = fltHalfLength + fltGrow
		var fltW: float = fltHalfWidth + fltGrow
		return CityGeom.positive(PackedVector2Array([at(-fltL, -fltW), at(fltL, -fltW), at(fltL, fltW), at(-fltL, fltW)]))


var arrTubes: Array[Tube] = []
var arrEntrances: Array[Entrance] = []


func is_empty() -> bool:
	return arrTubes.is_empty() and arrEntrances.is_empty()


## Makes the cell's drains and puts the entrance lots' buildings out of the way (the lots'
## fltHeight goes to 0 and bolTrench is set). Needs the finished layout: roads, lots and highways.
static func plan(objData: CityCellData) -> void:
	var objPlan: CitySewer = CitySewer.new()
	objData.objSewer = objPlan
	# Shore districts and the land with no city have none yet: outfalls to the water come later.
	if not objData.bolBuilt or objData.bolShore or objData.bolCoast:
		return
	for objRoad: CityCellData.Road in objData.arrRoads:
		if objRoad.intClass == CityCellData.RoadClass.ALLEY or objRoad.intDeck != CityCellData.Deck.GROUND:
			continue
		if objRoad.length() < FLT_MIN_ROAD:
			continue
		objPlan.arrTubes.append(_tube_for(objRoad, true))
	# The tunnels under what the neighbours draw: the borders (the lower-numbered district draws
	# them) and the stubs of their streets that end on this district's borders.
	for objRoad: CityCellData.Road in objData.arrVirtualRoads:
		if objRoad.intClass == CityCellData.RoadClass.ALLEY or objRoad.intClass == CityCellData.RoadClass.DIAGONAL:
			continue
		if objRoad.intBorderEdge < 0 and objRoad.length() > 20.0:
			continue
		if objRoad.length() < 1.0:
			continue
		objPlan.arrTubes.append(_tube_for(objRoad, false))
	_plan_entrances(objData, objPlan)
	_find_openings(objPlan)


static func _tube_for(objRoad: CityCellData.Road, bolDraw: bool) -> Tube:
	var objTube: Tube = Tube.new()
	objTube.vc2A = objRoad.vc2A
	objTube.vc2B = objRoad.vc2B
	var bolMain: bool = objRoad.intClass == CityCellData.RoadClass.ARTERIAL or objRoad.intClass == CityCellData.RoadClass.DIAGONAL
	objTube.fltWidth = FLT_TRUNK_WIDTH if bolMain else FLT_BRANCH_WIDTH
	objTube.bolDraw = bolDraw
	return objTube


# ---------------------------------------------------------------- entrances

static func _plan_entrances(objData: CityCellData, objPlan: CitySewer) -> void:
	var arrMain: Array[Tube] = []
	for objTube: Tube in objPlan.arrTubes:
		if objTube.fltWidth >= FLT_TRUNK_WIDTH:
			arrMain.append(objTube)
	for intB: int in range(objData.arrBlocks.size()):
		var objBlock: CityCellData.Block = objData.arrBlocks[intB]
		if objBlock.bolWet:
			continue
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if not objLot.bolSewerCandidate or objLot.fltHeight <= 0.0 or objLot.pckPolygon.size() < 3:
				continue
			var fltRoll: float = CitySettings.rand01([objData.intSeed, 71, objBlock.vc2iBlock.x, objBlock.vc2iBlock.y, objLot.intIndex])
			if fltRoll > FLT_ENTRANCE_CHANCE:
				continue
			var vc2C: Vector2 = CityGeom.centroid(objLot.pckPolygon)
			if _near_tubes(vc2C, arrMain, FLT_MAIN_CLEAR) or _near_highway(objData, vc2C):
				continue
			var objEntrance: Entrance = _fit_trench(objLot, objData.intSeed)
			if objEntrance == null:
				continue
			if not _connect(objPlan, objEntrance):
				continue
			objPlan.arrEntrances.append(objEntrance)
			objLot.bolTrench = true
			objLot.fltHeight = 0.0
			break


static func _near_tubes(vc2At: Vector2, arrList: Array[Tube], fltReach: float) -> bool:
	for objTube: Tube in arrList:
		if CityGeom.closest_on_segment(vc2At, objTube.vc2A, objTube.vc2B).distance_to(vc2At) < fltReach:
			return true
	return false


## True if vc2At is within FLT_HIGHWAY_CLEAR of a highway. Reads whatever the cell records of
## them: the ground the loops take (arrCorridors, polygons) or, in the older layout, route
## pieces (arrHighwaysNear). Looked up by name so this compiles with either.
static func _near_highway(objData: CityCellData, vc2At: Vector2) -> bool:
	var varCorridors: Variant = objData.get("arrCorridors")
	if varCorridors != null:
		for varPoly: Variant in varCorridors:
			var pckPoly: PackedVector2Array = varPoly
			if pckPoly.size() < 3:
				continue
			if Geometry2D.is_point_in_polygon(vc2At, pckPoly):
				return true
			for intI: int in range(pckPoly.size()):
				var vc2P: Vector2 = pckPoly[intI]
				var vc2Q: Vector2 = pckPoly[(intI + 1) % pckPoly.size()]
				if CityGeom.closest_on_segment(vc2At, vc2P, vc2Q).distance_to(vc2At) < FLT_HIGHWAY_CLEAR:
					return true
	var varNearPieces: Variant = objData.get("arrHighwaysNear")
	if varNearPieces != null:
		for varNear: Variant in varNearPieces:
			var arrNear: Array = varNear
			var objPiece: Object = arrNear[0]
			var vc2Shift: Vector2 = arrNear[1]
			var vc2A: Vector2 = objPiece.get("vc2A")
			var vc2B: Vector2 = objPiece.get("vc2B")
			if CityGeom.closest_on_segment(vc2At, vc2A + vc2Shift, vc2B + vc2Shift).distance_to(vc2At) < FLT_HIGHWAY_CLEAR:
				return true
	return false


## The longest trench that fits inside the lot (with the margin round it) along its longest
## edge, or null if even the shortest does not.
static func _fit_trench(objLot: CityCellData.Lot, intSeed: int) -> Entrance:
	var pckPoly: PackedVector2Array = CityGeom.positive(objLot.pckPolygon)
	var vc2C: Vector2 = CityGeom.centroid(pckPoly)
	var vc2Long: Vector2 = Vector2.RIGHT
	var fltLong: float = 0.0
	for intI: int in range(pckPoly.size()):
		var vc2D: Vector2 = pckPoly[(intI + 1) % pckPoly.size()] - pckPoly[intI]
		if vc2D.length() > fltLong:
			fltLong = vc2D.length()
			vc2Long = vc2D / fltLong
	var objOut: Entrance = Entrance.new()
	objOut.vc2Centre = vc2C
	objOut.vc2U = vc2Long
	objOut.vc2V = Vector2(-vc2Long.y, vc2Long.x)
	objOut.fltHalfWidth = FLT_TRENCH_HALF_WIDTH
	objOut.intSeed = CitySettings.hash_ints([intSeed, 72, objLot.intIndex])
	var fltBest: float = 0.0
	var fltHalf: float = FLT_TRENCH_MIN_HALF
	while fltHalf <= FLT_TRENCH_MAX_HALF:
		objOut.fltHalfLength = fltHalf
		var bolFits: bool = true
		for vc2P: Vector2 in objOut.outline(FLT_TRENCH_MARGIN):
			if not CityGeom.contains_convex(pckPoly, vc2P):
				bolFits = false
				break
		if not bolFits:
			break
		fltBest = fltHalf
		fltHalf += 1.0
	if fltBest <= 0.0:
		return null
	objOut.fltHalfLength = fltBest
	return objOut


## Gives the trench its pipe: a connector tunnel straight out of one end wall to the first
## tunnel it meets. The end with the nearer tunnel gets the pipe. False if neither end reaches
## one.
static func _connect(objPlan: CitySewer, objEntrance: Entrance) -> bool:
	var fltBestT: float = INF
	var fltBestSign: float = 0.0
	for fltSign: float in [1.0, -1.0]:
		var vc2Mouth: Vector2 = objEntrance.at(fltSign * objEntrance.fltHalfLength, 0.0)
		var vc2Dir: Vector2 = objEntrance.vc2U * fltSign
		for objTube: Tube in objPlan.arrTubes:
			var fltT: float = _ray_hit(vc2Mouth, vc2Dir, objTube)
			if fltT >= 3.0 and fltT < fltBestT and fltT <= FLT_MAX_CONNECTOR:
				fltBestT = fltT
				fltBestSign = fltSign
	if fltBestSign == 0.0:
		return false
	if fltBestSign < 0.0:
		# The pipe is at the u end by definition: turn the trench round.
		objEntrance.vc2U = -objEntrance.vc2U
		objEntrance.vc2V = -objEntrance.vc2V
	var vc2From: Vector2 = objEntrance.at(objEntrance.fltHalfLength, 0.0)
	var objConnector: Tube = Tube.new()
	objConnector.vc2A = vc2From
	objConnector.vc2B = vc2From + objEntrance.vc2U * fltBestT
	objConnector.fltWidth = FLT_BRANCH_WIDTH
	objConnector.bolOpenA = true
	objPlan.arrTubes.append(objConnector)
	return true


## How far along vc2Dir from vc2From the ray first meets objTube's line (within its length),
## or -1.
static func _ray_hit(vc2From: Vector2, vc2Dir: Vector2, objTube: Tube) -> float:
	var vc2E: Vector2 = objTube.vc2B - objTube.vc2A
	var fltCross: float = vc2Dir.cross(vc2E)
	if absf(fltCross) < 0.0001:
		return -1.0
	var vc2Rel: Vector2 = objTube.vc2A - vc2From
	var fltT: float = vc2Rel.cross(vc2E) / fltCross
	var fltS: float = vc2Rel.cross(vc2Dir) / fltCross
	if fltS < 0.0 or fltS > 1.0 or fltT < 0.0:
		return -1.0
	return fltT


# ---------------------------------------------------------------- openings

## Works out, for every drawn tunnel, where its walls stand inside another tunnel (so they are
## left out and the two open into each other).
static func _find_openings(objPlan: CitySewer) -> void:
	for objTube: Tube in objPlan.arrTubes:
		if not objTube.bolDraw and not objTube.bolOpenA:
			continue
		var vc2D: Vector2 = objTube.direction()
		var vc2N: Vector2 = objTube.side()
		var fltHalf: float = objTube.fltWidth * 0.5
		for objOther: Tube in objPlan.arrTubes:
			if objOther == objTube:
				continue
			var vc2E: Vector2 = objOther.direction()
			var vc2M: Vector2 = Vector2(-vc2E.y, vc2E.x)
			# Nearly parallel: no crossing to open (and collinear pieces must not open their whole length).
			if absf(vc2D.dot(vc2M)) < 0.05:
				continue
			var fltReach: float = objOther.fltWidth * 0.5 + 0.05
			var vc2Rel: Vector2 = objTube.vc2A - objOther.vc2A
			for fltSide: float in [1.0, -1.0]:
				var fltLat0: float = vc2Rel.dot(vc2M) + fltSide * fltHalf * vc2N.dot(vc2M)
				var fltLon0: float = vc2Rel.dot(vc2E) + fltSide * fltHalf * vc2N.dot(vc2E)
				var vc2Lat: Vector2 = _strip(fltLat0, vc2D.dot(vc2M), -fltReach, fltReach)
				var vc2Lon: Vector2 = _strip(fltLon0, vc2D.dot(vc2E), -0.05, objOther.length() + 0.05)
				var fltFrom: float = maxf(vc2Lat.x, vc2Lon.x)
				var fltTo: float = minf(vc2Lat.y, vc2Lon.y)
				if fltTo - fltFrom < 0.05 or fltTo < -0.1 or fltFrom > objTube.length() + 0.1:
					continue
				if fltSide > 0.0:
					objTube.arrOpenLeft.append(Vector2(fltFrom, fltTo))
				else:
					objTube.arrOpenRight.append(Vector2(fltFrom, fltTo))


## The t range where fltF0 + fltF1 * t lies between fltLo and fltHi (an empty range as (1, 0)).
static func _strip(fltF0: float, fltF1: float, fltLo: float, fltHi: float) -> Vector2:
	if absf(fltF1) < 0.000001:
		if fltF0 > fltLo and fltF0 < fltHi:
			return Vector2(-INF, INF)
		return Vector2(1.0, 0.0)
	var fltA: float = (fltLo - fltF0) / fltF1
	var fltB: float = (fltHi - fltF0) / fltF1
	return Vector2(minf(fltA, fltB), maxf(fltA, fltB))


## True if fltT (metres along the tunnel) is inside one of the open ranges.
static func is_open(arrOpen: Array[Vector2], fltT: float) -> bool:
	for vc2Range: Vector2 in arrOpen:
		if fltT >= vc2Range.x and fltT <= vc2Range.y:
			return true
	return false


# ---------------------------------------------------------------- holes in the ground

## The pieces of the convex polygons left after the trenches are cut out of them (each piece
## convex), so the road sheet and the block slabs have a hole where an entrance is.
static func carve(objData: CityCellData, arrPolys: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	if objData.objSewer == null or objData.objSewer.arrEntrances.is_empty():
		return arrPolys
	var arrOut: Array[PackedVector2Array] = arrPolys
	for objEntrance: Entrance in objData.objSewer.arrEntrances:
		var arrNext: Array[PackedVector2Array] = []
		for pckPoly: PackedVector2Array in arrOut:
			arrNext.append_array(_subtract_rect(pckPoly, objEntrance))
		arrOut = arrNext
	return arrOut


static func _subtract_rect(pckPoly: PackedVector2Array, objEntrance: Entrance) -> Array[PackedVector2Array]:
	var arrOut: Array[PackedVector2Array] = []
	var fltU: float = objEntrance.vc2U.dot(objEntrance.vc2Centre)
	var fltV: float = objEntrance.vc2V.dot(objEntrance.vc2Centre)
	var fltL: float = objEntrance.fltHalfLength
	var fltW: float = objEntrance.fltHalfWidth
	var pckBefore: PackedVector2Array = CityGeom.clip_half_plane(pckPoly, objEntrance.vc2U, fltU - fltL)
	var pckAfter: PackedVector2Array = CityGeom.clip_half_plane(pckPoly, -objEntrance.vc2U, -(fltU + fltL))
	var pckMid: PackedVector2Array = CityGeom.clip_half_plane(pckPoly, objEntrance.vc2U, fltU + fltL)
	pckMid = CityGeom.clip_half_plane(pckMid, -objEntrance.vc2U, -(fltU - fltL))
	var pckLeft: PackedVector2Array = CityGeom.clip_half_plane(pckMid, objEntrance.vc2V, fltV - fltW)
	var pckRight: PackedVector2Array = CityGeom.clip_half_plane(pckMid, -objEntrance.vc2V, -(fltV + fltW))
	for pckPiece: PackedVector2Array in [pckBefore, pckAfter, pckLeft, pckRight]:
		if pckPiece.size() >= 3 and absf(CityGeom.area(pckPiece)) > 0.01:
			arrOut.append(pckPiece)
	return arrOut
