class_name CitySubwayMesh
extends RefCounted
## The subway in 3D (CitySubway): tunnels along each loop's path, platform halls at the
## stations, a concourse hub under each junction, stairs down from the street and the small
## entrance buildings with their lit signs. Everything is seen from the inside (faces point at
## the empty space), so from above the ground hides it all; fly under the ground to look. Each
## district draws the path segments whose middle is in it and the stations it owns. Heights
## are absolute (the track follows the low ground, not the hills), so the builders here don't
## follow the terrain. Runs on a worker thread: only fills CityMeshBuilder arrays.
##
## Surfaces: everything in "subway" (drawn out to 2 km), floors and walls as collision.

const COL_WALL: Color = Color(0.26, 0.27, 0.3, 0.0)
const COL_FLOOR: Color = Color(0.15, 0.15, 0.17, 0.0)
const COL_CEILING: Color = Color(0.2, 0.2, 0.22, 0.0)
const COL_BALLAST: Color = Color(0.09, 0.09, 0.1, 0.0)
const COL_RAIL: Color = Color(0.55, 0.55, 0.6, 0.15)
const COL_LIGHT: Color = Color(0.85, 0.95, 1.0, 3.0)
const COL_PLATFORM: Color = Color(0.3, 0.3, 0.33, 0.0)
const COL_EDGE: Color = Color(1.0, 0.85, 0.2, 0.8)
const COL_STAIR: Color = Color(0.22, 0.22, 0.25, 0.0)
const COL_HOUSE: Color = Color(0.2, 0.21, 0.25, 0.0)
const COL_ROOF: Color = Color(0.12, 0.12, 0.14, 0.0)
const COL_DOOR: Color = Color(0.9, 0.85, 0.7, 2.2)

## Track centres from the tunnel's middle, and the rail gauge half, metres.
const FLT_TRACK_TUNNEL: float = 2.2
const FLT_TRACK_HALL: float = 5.6
const FLT_RAIL_HALF: float = 0.72
const FLT_PLATFORM_HALF: float = 3.4
const FLT_PLATFORM_HEIGHT: float = 1.0
const FLT_LEDGE_WIDTH: float = 1.1
const FLT_LEDGE_HEIGHT: float = 0.5

## The concourse hub: a 12-sided room round the junction.
const INT_HUB_SIDES: int = 12
const FLT_HUB_RADIUS: float = 9.0
const FLT_STAIR_HEADROOM: float = 3.2

## The entrance building above the street: length along the road, width, height, metres.
const FLT_HOUSE_LENGTH: float = 6.0
const FLT_HOUSE_WIDTH: float = 5.4
const FLT_HOUSE_HEIGHT: float = 3.6
## The stair's foot is this far from the junction along the road.
const FLT_STAIR_FOOT: float = 14.0
## The least angle between an entrance's doorway and a platform stair's in a hub, degrees.
const FLT_STAIR_APART: float = 40.0
## The landing between the doorway and the stair's top, and the doorway's height, metres.
const FLT_LANDING: float = 1.6
const FLT_DOOR_HEIGHT: float = 2.5
## Half the width of a doorway into the hub, metres (the stairs and corridors are 3.6 to 3.7 wide).
const FLT_DOOR_HALF: float = 1.6
## How far under a room's floor the level corridor floors that run into it sit, metres.
const FLT_FLOOR_UNDER: float = 0.03
## Where a stair leaves a room it runs through a portal: walls and a flat roof up to the lintel, starting
## this far inside the wall and this long, metres, then a plate where the roof steps down to follow the stair.
const FLT_PORTAL_EARLY: float = 1.0
const FLT_PORTAL_LENGTH: float = 3.0


## One cross-section of a path (local metres).
class Frame:
	extends RefCounted
	var vc2C: Vector2
	var vc2N: Vector2
	var fltY: float = 0.0
	var fltHalf: float = 4.5
	var fltHeight: float = 6.0
	var bolHall: bool = false
	## 0 in a plain tunnel to 1 in a hall (see CitySubway.Loop.pckFlare): width, height and track spacing.
	var fltFlare: float = 0.0
	## The hall kind (CitySubway.Kind) of the nearest station, and the tracks' distance from the middle here.
	var intKind: int = 0
	var fltTrack: float = 2.2


static func build(objData: CityCellData, dicB: Dictionary[String, CityMeshBuilder]) -> void:
	if CityGen.objLayout == null:
		return
	var objSubway: CitySubway = CityGen.objLayout.objSubway
	if objSubway == null or not objSubway.enabled() or not objData.bolBuilt:
		return
	var objOut: CityMeshBuilder = dicB["subway"]
	var objCol: CityMeshBuilder = dicB["collision"]
	var objSample: CityMeshBuilder = dicB["ground"]
	var bolWas: bool = objCol.bolTerrain
	objCol.bolTerrain = false # Heights here are absolute.
	for objLoop: CitySubway.Loop in objSubway.loops_near(objData.vc2iCell):
		_tunnel(objData, objSubway, objLoop, objOut, objCol)
	for objStation: CitySubway.Station in objSubway.stations_of(objData.vc2iCell):
		_station(objData, objSubway, objStation, objOut, objCol, objSample)
	objCol.bolTerrain = bolWas


# ---------------------------------------------------------------- tunnels and halls

static func _frame(objData: CityCellData, objLoop: CitySubway.Loop, intI: int) -> Frame:
	var objF: Frame = Frame.new()
	objF.vc2C = Vector2(objLoop.point_x(intI) - objData.fltOriginX, objLoop.point_z(intI) - objData.fltOriginZ)
	var vc2T: Vector2 = objLoop.tangent(intI)
	objF.vc2N = Vector2(-vc2T.y, vc2T.x)
	objF.fltY = objLoop.floor_at(intI)
	objF.bolHall = objLoop.pckInHall[posmod(intI, objLoop.count())] == 1
	objF.fltFlare = objLoop.pckFlare[posmod(intI, objLoop.count())]
	objF.intKind = int(objLoop.pckKindPt[posmod(intI, objLoop.count())])
	objF.fltTrack = lerpf(FLT_TRACK_TUNNEL, float(CitySubway.ARR_KIND_TRACK[objF.intKind]), objF.fltFlare)
	objF.fltHalf = lerpf(CitySubway.FLT_TUNNEL_WIDTH, float(CitySubway.ARR_KIND_WIDTH[objF.intKind]), objF.fltFlare) * 0.5
	objF.fltHeight = lerpf(CitySubway.FLT_TUNNEL_HEIGHT, CitySubway.FLT_HALL_HEIGHT, objF.fltFlare)
	return objF


static func _tunnel(objData: CityCellData, objSubway: CitySubway, objLoop: CitySubway.Loop, objB: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var intCount: int = objLoop.count()
	var vc2Site: Vector2 = objData.vc2Site
	for intI: int in range(intCount):
		var fltMx: float = (objLoop.point_x(intI) + objLoop.point_x(intI + 1)) * 0.5
		var fltMz: float = (objLoop.point_z(intI) + objLoop.point_z(intI + 1)) * 0.5
		var vc2Mid: Vector2 = Vector2(fltMx - objData.fltOriginX, fltMz - objData.fltOriginZ)
		if vc2Mid.distance_to(vc2Site) > 800.0:
			continue
		if objSubway.objLayout.cell_at(fltMx, fltMz) != objData.vc2iCell:
			continue
		var objF0: Frame = _frame(objData, objLoop, intI)
		var objF1: Frame = _frame(objData, objLoop, intI + 1)
		_segment(objF0, objF1, objLoop.colour(), _holes(objSubway, objLoop, intI), objB, objCol)


## Where a platform stair comes down through a hall's roof, as the range of metres along the
## stair (from the junction) where the roof is open: [from, to], or an empty array.
static func hole_range(objAccess: CitySubway.Access) -> Array[float]:
	var fltCross: float = objAccess.fltStart + maxf(objAccess.fltTopY - objAccess.fltCeilingY, 0.0) / CitySubway.FLT_STAIR_SLOPE
	var arrOut: Array[float] = [fltCross - 0.3, fltCross + FLT_STAIR_HEADROOM / CitySubway.FLT_STAIR_SLOPE + 0.3]
	return arrOut


static func _wrap(fltD: float, fltLength: float) -> float:
	if fltD > fltLength * 0.5:
		return fltD - fltLength
	if fltD < -fltLength * 0.5:
		return fltD + fltLength
	return fltD


## The openings in a hall segment's roof (point i to i + 1) where platform stairs come down through it:
## an array of [sideways middle, half width, from, to], where from and to are the fractions of the segment
## that are open (the roof is cut exactly where the stair needs it, not a whole segment at a time).
static func _holes(objSubway: CitySubway, objLoop: CitySubway.Loop, intI: int) -> Array:
	var arrOut: Array = []
	var intCount: int = objLoop.count()
	if objLoop.pckInHall[posmod(intI, intCount)] == 0 and objLoop.pckInHall[posmod(intI + 1, intCount)] == 0:
		return arrOut
	var fltA0: float = objLoop.pckArc[intI]
	var fltA1: float = objLoop.pckArc[(intI + 1) % intCount] if (intI + 1) % intCount > 0 else objLoop.fltLength
	for intK: int in range(objLoop.arrStations.size()):
		var fltAs: float = objLoop.pckArc[objLoop.pckStationAt[intK]]
		for objAccess: CitySubway.Access in objSubway.accesses_of(objLoop, intK):
			var fltD0: float = _wrap(fltA0 - fltAs, objLoop.fltLength) * float(objAccess.intDir)
			var fltD1: float = _wrap(fltA1 - fltAs, objLoop.fltLength) * float(objAccess.intDir)
			var arrRange: Array[float] = hole_range(objAccess)
			if maxf(fltD0, fltD1) <= arrRange[0] or minf(fltD0, fltD1) >= arrRange[1] or absf(fltD1 - fltD0) < 0.001:
				continue
			var fltTa: float = (arrRange[0] - fltD0) / (fltD1 - fltD0)
			var fltTb: float = (arrRange[1] - fltD0) / (fltD1 - fltD0)
			arrOut.append([objAccess.fltLateral, CitySubway.FLT_PLATFORM_STAIR_WIDTH * 0.5,
				clampf(minf(fltTa, fltTb), 0.0, 1.0), clampf(maxf(fltTa, fltTb), 0.0, 1.0)])
	return arrOut


## A hall segment's roof with the stair openings left out: cut across the segment wherever an opening
## begins or ends, then fill each slice between the openings that are in it.
static func _open_roof(objF0: Frame, objF1: Frame, arrHoles: Array, objB: CityMeshBuilder) -> void:
	var arrCuts: Array[float] = [0.0, 1.0]
	for arrHole: Array in arrHoles:
		arrCuts.append(float(arrHole[2]))
		arrCuts.append(float(arrHole[3]))
	arrCuts.sort()
	var arrSorted: Array = arrHoles.duplicate()
	arrSorted.sort_custom(func(arrX: Array, arrY: Array) -> bool: return float(arrX[0]) < float(arrY[0]))
	for intI: int in range(arrCuts.size() - 1):
		var fltA: float = arrCuts[intI]
		var fltB: float = arrCuts[intI + 1]
		if fltB - fltA < 0.001:
			continue
		var vc2Ca: Vector2 = objF0.vc2C.lerp(objF1.vc2C, fltA)
		var vc2Cb: Vector2 = objF0.vc2C.lerp(objF1.vc2C, fltB)
		var vc2Na: Vector2 = objF0.vc2N.lerp(objF1.vc2N, fltA)
		var vc2Nb: Vector2 = objF0.vc2N.lerp(objF1.vc2N, fltB)
		var fltYa: float = lerpf(objF0.fltY + objF0.fltHeight, objF1.fltY + objF1.fltHeight, fltA)
		var fltYb: float = lerpf(objF0.fltY + objF0.fltHeight, objF1.fltY + objF1.fltHeight, fltB)
		var fltWa: float = lerpf(objF0.fltHalf, objF1.fltHalf, fltA)
		var fltWb: float = lerpf(objF0.fltHalf, objF1.fltHalf, fltB)
		var fltFrom: float = -INF
		for arrHole: Array in arrSorted:
			if float(arrHole[2]) > fltA + 0.0005 or float(arrHole[3]) < fltB - 0.0005:
				continue
			var fltLo: float = float(arrHole[0]) - float(arrHole[1])
			if fltLo > maxf(fltFrom, -minf(fltWa, fltWb)) + 0.01:
				objB.quad_out(_p(vc2Ca, vc2Na, maxf(fltFrom, -fltWa), fltYa), _p(vc2Ca, vc2Na, fltLo, fltYa),
					_p(vc2Cb, vc2Nb, fltLo, fltYb), _p(vc2Cb, vc2Nb, maxf(fltFrom, -fltWb), fltYb), Vector3.DOWN, COL_CEILING)
			fltFrom = maxf(fltFrom, float(arrHole[0]) + float(arrHole[1]))
		if minf(fltWa, fltWb) > fltFrom + 0.01:
			objB.quad_out(_p(vc2Ca, vc2Na, maxf(fltFrom, -fltWa), fltYa), _p(vc2Ca, vc2Na, fltWa, fltYa),
				_p(vc2Cb, vc2Nb, fltWb, fltYb), _p(vc2Cb, vc2Nb, maxf(fltFrom, -fltWb), fltYb), Vector3.DOWN, COL_CEILING)


static func _p(vc2C: Vector2, vc2N: Vector2, fltOffset: float, fltY: float) -> Vector3:
	return Vector3(vc2C.x + vc2N.x * fltOffset, fltY, vc2C.y + vc2N.y * fltOffset)


static func _segment(objF0: Frame, objF1: Frame, colLine: Color, arrHoles: Array, objB: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var bolOpenTop: bool = not arrHoles.is_empty()
	var fltY0: float = objF0.fltY
	var fltY1: float = objF1.fltY
	var fltH0: float = objF0.fltHeight
	var fltH1: float = objF1.fltHeight
	var fltW0: float = objF0.fltHalf
	var fltW1: float = objF1.fltHalf
	# Floor, ceiling and the two walls, facing in.
	var vc3FloorL0: Vector3 = _p(objF0.vc2C, objF0.vc2N, -fltW0, fltY0)
	var vc3FloorR0: Vector3 = _p(objF0.vc2C, objF0.vc2N, fltW0, fltY0)
	var vc3FloorL1: Vector3 = _p(objF1.vc2C, objF1.vc2N, -fltW1, fltY1)
	var vc3FloorR1: Vector3 = _p(objF1.vc2C, objF1.vc2N, fltW1, fltY1)
	var vc3TopL0: Vector3 = vc3FloorL0 + Vector3(0.0, fltH0, 0.0)
	var vc3TopR0: Vector3 = vc3FloorR0 + Vector3(0.0, fltH0, 0.0)
	var vc3TopL1: Vector3 = vc3FloorL1 + Vector3(0.0, fltH1, 0.0)
	var vc3TopR1: Vector3 = vc3FloorR1 + Vector3(0.0, fltH1, 0.0)
	objB.quad_out(vc3FloorL0, vc3FloorR0, vc3FloorR1, vc3FloorL1, Vector3.UP, COL_FLOOR)
	if bolOpenTop:
		_open_roof(objF0, objF1, arrHoles, objB)
	else:
		objB.quad_out(vc3TopL0, vc3TopR0, vc3TopR1, vc3TopL1, Vector3.DOWN, COL_CEILING)
	var vc3InL: Vector3 = Vector3(objF0.vc2N.x, 0.0, objF0.vc2N.y)
	objB.quad_out(vc3FloorL0, vc3FloorL1, vc3TopL1, vc3TopL0, vc3InL, COL_WALL)
	objB.quad_out(vc3FloorR0, vc3FloorR1, vc3TopR1, vc3TopR0, -vc3InL, COL_WALL)
	# Collision: the floor and the walls.
	objCol.quad_out(vc3FloorL0, vc3FloorR0, vc3FloorR1, vc3FloorL1, Vector3.UP, COL_FLOOR)
	objCol.quad_out(vc3FloorL0, vc3FloorL1, vc3TopL1, vc3TopL0, vc3InL, COL_WALL)
	objCol.quad_out(vc3FloorR0, vc3FloorR1, vc3TopR1, vc3TopR0, -vc3InL, COL_WALL)
	# The loop's colour as a stripe along both walls, and the ceiling lights.
	var fltStripe: float = 2.3
	for fltSide: float in [-1.0, 1.0]:
		var vc3A: Vector3 = _p(objF0.vc2C, objF0.vc2N, fltSide * (fltW0 - 0.03), fltY0 + fltStripe)
		var vc3B: Vector3 = _p(objF1.vc2C, objF1.vc2N, fltSide * (fltW1 - 0.03), fltY1 + fltStripe)
		# Faces the middle of the tunnel: the left wall (side -1) faces +n, the right faces -n.
		objB.quad_out(vc3A, vc3B, vc3B + Vector3(0.0, 0.3, 0.0), vc3A + Vector3(0.0, 0.3, 0.0),
			vc3InL * -fltSide, Color(colLine.r, colLine.g, colLine.b, 2.5))
	if not bolOpenTop:
		var vc3C0: Vector3 = _p(objF0.vc2C, objF0.vc2N, 0.0, fltY0 + fltH0 - 0.03)
		var vc3C1: Vector3 = _p(objF1.vc2C, objF1.vc2N, 0.0, fltY1 + fltH1 - 0.03)
		var vc3W0: Vector3 = Vector3(objF0.vc2N.x, 0.0, objF0.vc2N.y) * 0.3
		var vc3W1: Vector3 = Vector3(objF1.vc2N.x, 0.0, objF1.vc2N.y) * 0.3
		objB.quad_out(vc3C0 - vc3W0, vc3C0 + vc3W0, vc3C1 + vc3W1, vc3C1 - vc3W1, Vector3.DOWN, COL_LIGHT)
	# Tracks: ballast and two rails each.
	var fltTrack: float = objF0.fltTrack
	var fltTrack1: float = objF1.fltTrack
	for fltSide: float in [-1.0, 1.0]:
		var vc3B0: Vector3 = _p(objF0.vc2C, objF0.vc2N, fltSide * fltTrack, fltY0 + 0.04)
		var vc3B1: Vector3 = _p(objF1.vc2C, objF1.vc2N, fltSide * fltTrack1, fltY1 + 0.04)
		var vc3Wb0: Vector3 = Vector3(objF0.vc2N.x, 0.0, objF0.vc2N.y) * 1.3
		var vc3Wb1: Vector3 = Vector3(objF1.vc2N.x, 0.0, objF1.vc2N.y) * 1.3
		objB.quad_out(vc3B0 - vc3Wb0, vc3B0 + vc3Wb0, vc3B1 + vc3Wb1, vc3B1 - vc3Wb1, Vector3.UP, COL_BALLAST)
		for fltRail: float in [-1.0, 1.0]:
			var vc3R0: Vector3 = vc3B0 + vc3Wb0 * (fltRail * FLT_RAIL_HALF / 1.3) + Vector3(0.0, 0.1, 0.0)
			var vc3R1: Vector3 = vc3B1 + vc3Wb1 * (fltRail * FLT_RAIL_HALF / 1.3) + Vector3(0.0, 0.1, 0.0)
			var vc3Half: Vector3 = (vc3R1 - vc3R0) * 0.5
			var vc3Across: Vector3 = Vector3(objF0.vc2N.x, 0.0, objF0.vc2N.y) * 0.06
			objB.box((vc3R0 + vc3R1) * 0.5, vc3Half, Vector3(0.0, 0.07, 0.0), vc3Across, COL_RAIL)
	if objF0.bolHall:
		# The platforms of this hall kind (an island between the tracks, or beside the walls), with the edge line on
		# the track side.
		for arrPlat: Array in CitySubway.ARR_KIND_PLATFORMS[objF0.intKind]:
			var fltC: float = float(arrPlat[0])
			var fltPh: float = float(arrPlat[1])
			var vc3P0: Vector3 = _p(objF0.vc2C, objF0.vc2N, fltC, fltY0 + FLT_PLATFORM_HEIGHT * 0.5)
			var vc3P1: Vector3 = _p(objF1.vc2C, objF1.vc2N, fltC, fltY1 + FLT_PLATFORM_HEIGHT * 0.5)
			objB.box((vc3P0 + vc3P1) * 0.5, (vc3P1 - vc3P0) * 0.5, Vector3(0.0, FLT_PLATFORM_HEIGHT * 0.5, 0.0),
				Vector3(objF0.vc2N.x, 0.0, objF0.vc2N.y) * fltPh, COL_PLATFORM)
			objCol.box((vc3P0 + vc3P1) * 0.5, (vc3P1 - vc3P0) * 0.5, Vector3(0.0, FLT_PLATFORM_HEIGHT * 0.5, 0.0),
				Vector3(objF0.vc2N.x, 0.0, objF0.vc2N.y) * fltPh, COL_PLATFORM)
			for fltSide: float in [-1.0, 1.0]:
				if fltC != 0.0 and signf(fltC) == fltSide:
					continue # A side platform only has its edge line on the track side.
				var fltEdge: float = fltC + fltSide * (fltPh - 0.4)
				var vc3E0: Vector3 = _p(objF0.vc2C, objF0.vc2N, fltEdge, fltY0 + FLT_PLATFORM_HEIGHT + 0.02)
				var vc3E1: Vector3 = _p(objF1.vc2C, objF1.vc2N, fltEdge, fltY1 + FLT_PLATFORM_HEIGHT + 0.02)
				var vc3We: Vector3 = Vector3(objF0.vc2N.x, 0.0, objF0.vc2N.y) * 0.12
				objB.quad_out(vc3E0 - vc3We, vc3E0 + vc3We, vc3E1 + vc3We, vc3E1 - vc3We, Vector3.UP, COL_EDGE)
	else:
		# A raised ledge along the left wall to walk or ride on.
		var vc3L0: Vector3 = _p(objF0.vc2C, objF0.vc2N, -(fltW0 - FLT_LEDGE_WIDTH * 0.5), fltY0 + FLT_LEDGE_HEIGHT * 0.5)
		var vc3L1: Vector3 = _p(objF1.vc2C, objF1.vc2N, -(fltW1 - FLT_LEDGE_WIDTH * 0.5), fltY1 + FLT_LEDGE_HEIGHT * 0.5)
		objB.box((vc3L0 + vc3L1) * 0.5, (vc3L1 - vc3L0) * 0.5, Vector3(0.0, FLT_LEDGE_HEIGHT * 0.5, 0.0),
			Vector3(objF0.vc2N.x, 0.0, objF0.vc2N.y) * FLT_LEDGE_WIDTH * 0.5, COL_PLATFORM)


# ---------------------------------------------------------------- stations

static func _station(objData: CityCellData, objSubway: CitySubway, objStation: CitySubway.Station, objB: CityMeshBuilder,
		objCol: CityMeshBuilder, objSample: CityMeshBuilder) -> void:
	var vc2S: Vector2 = Vector2(objStation.fltX - objData.fltOriginX, objStation.fltZ - objData.fltOriginZ)
	var fltGround: float = objSample.ground_at(vc2S.x, vc2S.y)
	var fltCeiling: float = fltGround - CitySubway.FLT_CONCOURSE_CEILING
	var fltFloor: float = fltGround - CitySubway.FLT_CONCOURSE_FLOOR
	var arrLoops: Array = objSubway.loops_at(objStation)
	var colSign: Color = Color(1.0, 0.2, 0.75)
	if not arrLoops.is_empty():
		colSign = (arrLoops[0][0] as CitySubway.Loop).colour()
	var fltHubR: float = objSubway.hub_radius(objStation)
	# The entrances: each has a corridor from its stair's foot straight to the hub's middle, so that is the
	# doorway's direction (not the road's: the stair is off to one side of the road's line through the junction).
	# Its stair and corridor are also kept clear of the extra rooms.
	var arrDoors: Array = []
	var arrWays: Array[Vector2] = []
	var arrBlock: Array = []
	var vc2WorldS: Vector2 = Vector2(objStation.fltX, objStation.fltZ)
	for objE: CitySubway.Entrance in objStation.arrEntrances:
		objSubway.ensure_resolved(objE)
		var vc2Top: Vector2 = Vector2(objE.fltX - objData.fltOriginX, objE.fltZ - objData.fltOriginZ)
		var fltAlongS: float = (vc2Top - vc2S).dot(objE.vc2Along)
		var vc2Foot: Vector2 = vc2Top - objE.vc2Along * maxf(fltAlongS - FLT_STAIR_FOOT, fltHubR + 3.0 if fltHubR > FLT_HUB_RADIUS else 6.0)
		arrWays.append((vc2Foot - vc2S).normalized())
		# Only the level part counts: further out the stair has risen clear of the concourse level.
		arrBlock.append([vc2WorldS, vc2WorldS + (vc2Foot - vc2S).normalized() * (fltHubR + 7.0)])
	var arrRooms: Array[CitySubway.Room] = objSubway.plan_rooms(objStation, arrBlock)
	var arrStairs: Array = []
	var arrNotches: Array[PackedVector2Array] = []
	var arrRoomOf: Dictionary = {}
	for intRoom: int in range(arrRooms.size()):
		for arrStair: Array in arrRooms[intRoom].arrStairs:
			arrRoomOf[arrStair[2]] = intRoom
	for arrAt: Array in arrLoops:
		var objLoop: CitySubway.Loop = arrAt[0]
		var intRing: int = objLoop.arrStations.find(objStation)
		for objAccess: CitySubway.Access in objSubway.accesses_of(objLoop, intRing):
			arrStairs.append([objLoop, intRing, objAccess])
			if arrRoomOf.has(objAccess):
				continue
			if objAccess.fltStart <= fltHubR:
				var arrExit: Array = _stair_exit(objData, objSubway, objLoop, intRing, objAccess, vc2S, fltHubR)
				arrDoors.append([arrExit[0], arrExit[1]])
				arrNotches.append(arrExit[2])
			else:
				# A stair that starts out past the hub: a long level corridor from the hub's edge to it.
				arrDoors.append([vc2S, objLoop.tangent(objLoop.pckStationAt[intRing]) * float(objAccess.intDir)])
	# An entrance's corridor that would come in on top of a platform stair turns in further round.
	var arrStairWays: Array[Vector2] = []
	for arrStair: Array in arrStairs:
		if not arrRoomOf.has(arrStair[2]):
			var objLoop: CitySubway.Loop = arrStair[0]
			arrStairWays.append(objLoop.tangent(objLoop.pckStationAt[int(arrStair[1])]) * float((arrStair[2] as CitySubway.Access).intDir))
	for intE: int in range(arrWays.size()):
		# Not where there are extra rooms: the turn would not have been kept clear of them.
		if arrRooms.is_empty():
			arrWays[intE] = _clear_way(arrWays[intE], arrStairWays)
		arrDoors.append([vc2S, arrWays[intE]])
	# The extra rooms: a doorway in the main hub towards each, and a short corridor to it.
	var arrRoomLocal: Array[Vector2] = []
	for objRoom: CitySubway.Room in arrRooms:
		arrRoomLocal.append(objRoom.vc2Centre - Vector2(objData.fltOriginX, objData.fltOriginZ))
	for intRoom: int in range(arrRooms.size()):
		var objRoom: CitySubway.Room = arrRooms[intRoom]
		var vc2C: Vector2 = arrRoomLocal[intRoom]
		var vc2To: Vector2 = (vc2C - vc2S).normalized()
		arrDoors.append([vc2S, vc2To])
		_corridor(vc2S + vc2To * (fltHubR - 0.5), vc2C - vc2To * (objRoom.fltRadius - 0.5), fltFloor, objB, objCol)
		var arrRoomDoors: Array = [[vc2C, -vc2To]]
		var arrRoomNotches: Array[PackedVector2Array] = []
		for intOther: int in objRoom.arrLinks:
			var vc2Way: Vector2 = (arrRoomLocal[intOther] - vc2C).normalized()
			arrRoomDoors.append([vc2C, vc2Way])
			# Draw a link once, from the lower index.
			if intOther > intRoom:
				_corridor(vc2C + vc2Way * (objRoom.fltRadius - 0.5), arrRoomLocal[intOther] - vc2Way * (arrRooms[intOther].fltRadius - 0.5), fltFloor, objB, objCol)
		for arrStair: Array in objRoom.arrStairs:
			var arrExit: Array = _stair_exit(objData, objSubway, arrStair[0], int(arrStair[1]), arrStair[2], vc2C, objRoom.fltRadius)
			arrRoomDoors.append([arrExit[0], arrExit[1]])
			arrRoomNotches.append(arrExit[2])
		_hub(vc2C, objRoom.fltRadius, fltFloor, fltCeiling, arrRoomDoors, arrRoomNotches, colSign, objB, objCol)
	_hub(vc2S, fltHubR, fltFloor, fltCeiling, arrDoors, arrNotches, colSign, objB, objCol)
	for arrStair: Array in arrStairs:
		var vc2Round: Vector2 = vc2S
		var fltRoundR: float = fltHubR
		var bolRoom: bool = arrRoomOf.has(arrStair[2])
		if bolRoom:
			vc2Round = arrRoomLocal[int(arrRoomOf[arrStair[2]])]
			fltRoundR = arrRooms[int(arrRoomOf[arrStair[2]])].fltRadius
		_stairs(objData, arrStair[0], int(arrStair[1]), arrStair[2], vc2Round, fltRoundR, bolRoom, objB, objCol)
	for intE: int in range(objStation.arrEntrances.size()):
		_entrance(objData, objStation, objStation.arrEntrances[intE], vc2S, arrWays[intE], fltHubR, fltFloor, colSign, objB, objCol, objSample)


## vc2Way (out from the hub's middle), turned away from any stair it is within FLT_STAIR_APART degrees
## of, to the side it is already on.
static func _clear_way(vc2Way: Vector2, arrStairWays: Array[Vector2]) -> Vector2:
	for vc2Stair: Vector2 in arrStairWays:
		var fltApart: float = vc2Stair.angle_to(vc2Way)
		if absf(fltApart) < deg_to_rad(FLT_STAIR_APART):
			return vc2Stair.rotated(deg_to_rad(FLT_STAIR_APART) * (1.0 if fltApart >= 0.0 else -1.0))
	return vc2Way


## A level corridor between two rooms: vc2A to vc2B at the concourse floor, as wide as a stair.
static func _corridor(vc2A: Vector2, vc2B: Vector2, fltFloor: float, objB: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltY: float = fltFloor - FLT_FLOOR_UNDER
	_tube(Vector3(vc2A.x, fltY, vc2A.y), Vector3(vc2B.x, fltY, vc2B.y), CitySubway.FLT_STAIR_WIDTH * 0.5, FLT_STAIR_HEADROOM, false, objB, objCol)


## Where a stair leaves the round room at vc2C (radius fltR): [a point on its centre line just inside, the
## way it runs there, and the outline of the notch it needs in the room's floor (from its head to a little
## past the wall)]. All in the district's local metres.
static func _stair_exit(objData: CityCellData, objSubway: CitySubway, objLoop: CitySubway.Loop, intRing: int, objAccess: CitySubway.Access,
		vc2C: Vector2, fltR: float) -> Array:
	var fltArcS: float = objLoop.pckArc[objLoop.pckStationAt[intRing]]
	var fltHalf: float = CitySubway.FLT_PLATFORM_STAIR_WIDTH * 0.5
	var fltEnd: float = objAccess.fltStart + objAccess.fltRun
	var fltR0: float = objAccess.fltStart
	var fltExit: float = fltEnd
	var fltStep: float = 0.5
	var fltAt: float = fltR0
	while fltAt < fltEnd:
		var arrF: Array = _stair_frame(objData, objSubway, objLoop, fltArcS, objAccess, fltAt)
		if (arrF[0] as Vector2).distance_to(vc2C) >= fltR:
			fltExit = fltAt
			break
		fltAt += fltStep
	var arrIn: Array = _stair_frame(objData, objSubway, objLoop, fltArcS, objAccess, maxf(fltR0, fltExit - 1.0))
	var vc2Dir: Vector2 = (arrIn[2] as Vector2) * float(objAccess.intDir)
	var pckLeft: PackedVector2Array = PackedVector2Array()
	var pckRight: PackedVector2Array = PackedVector2Array()
	var fltLast: float = minf(fltExit + 2.0, fltEnd)
	var fltN: float = maxf(ceilf((fltLast - fltR0) / 1.0), 2.0)
	for intK: int in range(int(fltN) + 1):
		var arrF: Array = _stair_frame(objData, objSubway, objLoop, fltArcS, objAccess, lerpf(fltR0, fltLast, float(intK) / fltN))
		var vc2N: Vector2 = Vector2(-(arrF[2] as Vector2).y, (arrF[2] as Vector2).x) * fltHalf
		pckLeft.append((arrF[0] as Vector2) - vc2N)
		pckRight.append((arrF[0] as Vector2) + vc2N)
	var pckNotch: PackedVector2Array = pckLeft.duplicate()
	for intK: int in range(pckRight.size() - 1, -1, -1):
		pckNotch.append(pckRight[intK])
	return [arrIn[0], vc2Dir, pckNotch]


## A round concourse room: a floor (a lighter ring round a darker middle, with a notch cut for each stair
## that starts inside it), a ceiling with a ring of lights, and walls with a doorway where each of
## arrDoors ([a point inside, the way it runs] pairs) leaves.
static func _hub(vc2S: Vector2, fltR: float, fltFloor: float, fltCeiling: float, arrDoors: Array, arrNotches: Array[PackedVector2Array], colSign: Color,
		objB: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var intSides: int = INT_HUB_SIDES * 2 if fltR > FLT_HUB_RADIUS else INT_HUB_SIDES
	var fltInner: float = fltR * 0.6
	for intI: int in range(intSides):
		var fltA0: float = TAU * float(intI) / float(intSides)
		var fltA1: float = TAU * float(intI + 1) / float(intSides)
		var vc2D0: Vector2 = Vector2(cos(fltA0), sin(fltA0))
		var vc2D1: Vector2 = Vector2(cos(fltA1), sin(fltA1))
		var vc2O0: Vector2 = vc2S + vc2D0 * fltR
		var vc2O1: Vector2 = vc2S + vc2D1 * fltR
		var vc2I0: Vector2 = vc2S + vc2D0 * fltInner
		var vc2I1: Vector2 = vc2S + vc2D1 * fltInner
		_floor_piece(PackedVector2Array([vc2O0, vc2O1, vc2I1, vc2I0]), arrNotches, fltFloor, COL_PLATFORM, objB, objCol)
		_floor_piece(PackedVector2Array([vc2I0, vc2I1, vc2S]), arrNotches, fltFloor, COL_FLOOR, objB, objCol)
		var vc3T0: Vector3 = Vector3(vc2O0.x, fltCeiling, vc2O0.y)
		var vc3T1: Vector3 = Vector3(vc2O1.x, fltCeiling, vc2O1.y)
		var vc3C: Vector3 = Vector3(vc2S.x, fltCeiling, vc2S.y)
		objB.tri_out(vc3T0, vc3T1, vc3C, Vector3.DOWN, COL_CEILING)
		# The wall of this side, with a doorway (as wide as the stair or corridor, with a lintel over
		# it) wherever one comes in.
		_hub_wall(vc2S, vc2O0, vc2O1, fltFloor, fltCeiling, arrDoors, objB, objCol)
	# A glowing ring light under the ceiling.
	for intI: int in range(intSides):
		var fltA0: float = TAU * float(intI) / float(intSides)
		var fltA1: float = TAU * float(intI + 1) / float(intSides)
		var fltRi: float = fltR * 0.35
		var fltRo: float = fltR * 0.45
		var vc3A0: Vector3 = Vector3(vc2S.x + cos(fltA0) * fltRi, fltCeiling - 0.03, vc2S.y + sin(fltA0) * fltRi)
		var vc3A1: Vector3 = Vector3(vc2S.x + cos(fltA1) * fltRi, fltCeiling - 0.03, vc2S.y + sin(fltA1) * fltRi)
		var vc3B0: Vector3 = Vector3(vc2S.x + cos(fltA0) * fltRo, fltCeiling - 0.03, vc2S.y + sin(fltA0) * fltRo)
		var vc3B1: Vector3 = Vector3(vc2S.x + cos(fltA1) * fltRo, fltCeiling - 0.03, vc2S.y + sin(fltA1) * fltRo)
		objB.quad_out(vc3A0, vc3A1, vc3B1, vc3B0, Vector3.DOWN, Color(colSign.r, colSign.g, colSign.b, 3.0))


## A flat floor piece (a convex polygon) with the notches cut out of it, as drawn and as collision.
static func _floor_piece(pckPoly: PackedVector2Array, arrNotches: Array[PackedVector2Array], fltY: float, colFloor: Color,
		objB: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var arrPieces: Array = [pckPoly]
	for pckNotch: PackedVector2Array in arrNotches:
		var arrNext: Array = []
		for pckPiece: PackedVector2Array in arrPieces:
			arrNext.append_array(Geometry2D.clip_polygons(pckPiece, pckNotch))
		arrPieces = arrNext
	for pckPiece: PackedVector2Array in arrPieces:
		if pckPiece.size() < 3 or Geometry2D.is_polygon_clockwise(pckPiece) != Geometry2D.is_polygon_clockwise(pckPoly):
			continue
		var pckIdx: PackedInt32Array = Geometry2D.triangulate_polygon(pckPiece)
		for intT: int in range(0, pckIdx.size() - 2, 3):
			var vc2A: Vector2 = pckPiece[pckIdx[intT]]
			var vc2B: Vector2 = pckPiece[pckIdx[intT + 1]]
			var vc2C: Vector2 = pckPiece[pckIdx[intT + 2]]
			var vc3A: Vector3 = Vector3(vc2A.x, fltY, vc2A.y)
			var vc3B: Vector3 = Vector3(vc2B.x, fltY, vc2B.y)
			var vc3C: Vector3 = Vector3(vc2C.x, fltY, vc2C.y)
			objB.tri_out(vc3A, vc3B, vc3C, Vector3.UP, colFloor)
			objCol.tri_out(vc3A, vc3B, vc3C, Vector3.UP, colFloor)


## One side of the room's wall from vc2A to vc2B, with a doorway wherever one of arrDoors (a point inside
## the room and the way the corridor or stair runs from it) crosses this side: solid wall either side and a
## lintel above, so no gaps are left round a corridor.
static func _hub_wall(vc2S: Vector2, vc2A: Vector2, vc2B: Vector2, fltFloor: float, fltCeiling: float, arrDoors: Array,
		objB: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var vc2AB: Vector2 = vc2B - vc2A
	var vc2Mid: Vector2 = ((vc2A + vc2B) * 0.5 - vc2S).normalized()
	var vc3In: Vector3 = -Vector3(vc2Mid.x, 0.0, vc2Mid.y)
	var arrWays: Array = []
	for arrDoor: Array in arrDoors:
		var vc2P: Vector2 = arrDoor[0]
		var vc2Dir: Vector2 = arrDoor[1]
		var fltDen: float = vc2AB.cross(vc2Dir)
		if absf(fltDen) < 0.0001:
			continue
		# Where the line from the point meets this side, as a fraction t along it (only ahead of the point).
		var fltT: float = (vc2P - vc2A).cross(vc2Dir) / fltDen
		var vc2Hit: Vector2 = vc2A + vc2AB * fltT
		if (vc2Hit - vc2P).dot(vc2Dir) <= 0.0:
			continue
		var fltHalfT: float = FLT_DOOR_HALF / maxf(absf(vc2AB.dot(Vector2(-vc2Dir.y, vc2Dir.x))), 0.01)
		var fltT0: float = clampf(fltT - fltHalfT, 0.0, 1.0)
		var fltT1: float = clampf(fltT + fltHalfT, 0.0, 1.0)
		if fltT1 > fltT0:
			arrWays.append([fltT0, fltT1])
	arrWays.sort_custom(func(arrX: Array, arrY: Array) -> bool: return float(arrX[0]) < float(arrY[0]))
	var arrMerged: Array = []
	for arrD: Array in arrWays:
		if not arrMerged.is_empty() and float(arrD[0]) <= float(arrMerged[-1][1]):
			arrMerged[-1][1] = maxf(float(arrMerged[-1][1]), float(arrD[1]))
		else:
			arrMerged.append([float(arrD[0]), float(arrD[1])])
	var fltCursor: float = 0.0
	var arrPieces: Array = []
	for arrD: Array in arrMerged:
		if float(arrD[0]) > fltCursor + 0.001:
			arrPieces.append([fltCursor, float(arrD[0]), fltFloor, fltCeiling])
		arrPieces.append([float(arrD[0]), float(arrD[1]), fltFloor + FLT_STAIR_HEADROOM, fltCeiling])
		fltCursor = float(arrD[1])
	if fltCursor < 0.999:
		arrPieces.append([fltCursor, 1.0, fltFloor, fltCeiling])
	for arrP: Array in arrPieces:
		var vc2P0: Vector2 = vc2A + vc2AB * float(arrP[0])
		var vc2P1: Vector2 = vc2A + vc2AB * float(arrP[1])
		var vc3Lo0: Vector3 = Vector3(vc2P0.x, float(arrP[2]), vc2P0.y)
		var vc3Lo1: Vector3 = Vector3(vc2P1.x, float(arrP[2]), vc2P1.y)
		var vc3Hi0: Vector3 = Vector3(vc2P0.x, float(arrP[3]), vc2P0.y)
		var vc3Hi1: Vector3 = Vector3(vc2P1.x, float(arrP[3]), vc2P1.y)
		objB.quad_out(vc3Lo0, vc3Lo1, vc3Hi1, vc3Hi0, vc3In, COL_WALL)
		objCol.quad_out(vc3Lo0, vc3Lo1, vc3Hi1, vc3Hi0, vc3In, COL_WALL)


## One entrance: the building on the pavement, the stair running down parallel to the road and
## the level corridor from its foot into the hub.
static func _entrance(objData: CityCellData, _objStation: CitySubway.Station, objE: CitySubway.Entrance, vc2S: Vector2, vc2Door: Vector2, fltHubR: float, fltFloor: float,
		colSign: Color, objB: CityMeshBuilder, objCol: CityMeshBuilder, objSample: CityMeshBuilder) -> void:
	var vc2Top: Vector2 = Vector2(objE.fltX - objData.fltOriginX, objE.fltZ - objData.fltOriginZ)
	var vc2Down: Vector2 = -objE.vc2Along
	var vc2Side: Vector2 = Vector2(-vc2Down.y, vc2Down.x)
	var fltTopY: float = objSample.ground_at(vc2Top.x, vc2Top.y)
	# The stair's foot, level with the concourse floor, beside the hub.
	var fltRun: float = FLT_STAIR_FOOT
	var fltAlongFromS: float = (vc2Top - vc2S).dot(objE.vc2Along)
	var vc2Foot: Vector2 = vc2Top + vc2Down * maxf(fltAlongFromS - fltRun, fltHubR + 3.0 if fltHubR > FLT_HUB_RADIUS else 6.0)
	var fltWidth: float = CitySubway.FLT_STAIR_WIDTH
	var fltHalf: float = fltWidth * 0.5
	var fltHead: float = FLT_STAIR_HEADROOM
	# The building above the stair's top: walls and a roof, a doorway in the end away from the
	# junction (a landing before the stair), a sign on the road side and lit door posts. The street
	# has a hole under the stair (CitySubway.holes_for).
	var fltBase: float = fltTopY
	var fltHw: float = FLT_HOUSE_WIDTH * 0.5
	var vc2Back: Vector2 = vc2Top - vc2Down * FLT_LANDING
	var vc2Front: Vector2 = vc2Top + vc2Down * FLT_HOUSE_LENGTH
	var fltDoorHalf: float = 1.5
	for objW: CityMeshBuilder in [objB, objCol]:
		objW.wall(vc2Back + vc2Side * fltHw, vc2Front + vc2Side * fltHw, fltBase, fltBase, FLT_HOUSE_HEIGHT, 0.3, COL_HOUSE)
		objW.wall(vc2Back - vc2Side * fltHw, vc2Front - vc2Side * fltHw, fltBase, fltBase, FLT_HOUSE_HEIGHT, 0.3, COL_HOUSE)
		objW.wall(vc2Front - vc2Side * fltHw, vc2Front + vc2Side * fltHw, fltBase, fltBase, FLT_HOUSE_HEIGHT, 0.3, COL_HOUSE)
		objW.wall(vc2Back - vc2Side * fltHw, vc2Back - vc2Side * fltDoorHalf, fltBase, fltBase, FLT_HOUSE_HEIGHT, 0.3, COL_HOUSE)
		objW.wall(vc2Back + vc2Side * fltDoorHalf, vc2Back + vc2Side * fltHw, fltBase, fltBase, FLT_HOUSE_HEIGHT, 0.3, COL_HOUSE)
		objW.wall(vc2Back - vc2Side * fltDoorHalf, vc2Back + vc2Side * fltDoorHalf, fltBase + FLT_DOOR_HEIGHT, fltBase + FLT_DOOR_HEIGHT, FLT_HOUSE_HEIGHT - FLT_DOOR_HEIGHT, 0.3, COL_HOUSE)
	var vc2Mid: Vector2 = (vc2Back + vc2Front) * 0.5
	var fltHl: float = (FLT_HOUSE_LENGTH + FLT_LANDING) * 0.5
	var vc3Roof: Vector3 = Vector3(vc2Mid.x, fltBase + FLT_HOUSE_HEIGHT + 0.15, vc2Mid.y)
	objB.box(vc3Roof, Vector3(vc2Down.x, 0.0, vc2Down.y) * (fltHl + 0.3), Vector3(0.0, 0.15, 0.0), Vector3(vc2Side.x, 0.0, vc2Side.y) * (fltHw + 0.3), COL_ROOF)
	objCol.box(vc3Roof, Vector3(vc2Down.x, 0.0, vc2Down.y) * (fltHl + 0.3), Vector3(0.0, 0.15, 0.0), Vector3(vc2Side.x, 0.0, vc2Side.y) * (fltHw + 0.3), COL_ROOF)
	# A lit panel under the roof, so the inside reads.
	var vc3Lamp: Vector3 = Vector3(vc2Mid.x, fltBase + FLT_HOUSE_HEIGHT - 0.03, vc2Mid.y)
	objB.quad_out(vc3Lamp - Vector3(vc2Down.x, 0.0, vc2Down.y) * 1.5 - Vector3(vc2Side.x, 0.0, vc2Side.y) * 0.4, vc3Lamp - Vector3(vc2Down.x, 0.0, vc2Down.y) * 1.5 + Vector3(vc2Side.x, 0.0, vc2Side.y) * 0.4,
		vc3Lamp + Vector3(vc2Down.x, 0.0, vc2Down.y) * 1.5 + Vector3(vc2Side.x, 0.0, vc2Side.y) * 0.4, vc3Lamp + Vector3(vc2Down.x, 0.0, vc2Down.y) * 1.5 - Vector3(vc2Side.x, 0.0, vc2Side.y) * 0.4, Vector3.DOWN, COL_LIGHT)
	# The sign on the road side, and lit door posts.
	var vc2Face: Vector2 = objE.vc2Face
	var vc3Out: Vector3 = Vector3(vc2Face.x, 0.0, vc2Face.y)
	var vc3Sign: Vector3 = Vector3(vc2Mid.x + vc2Face.x * (fltHw + 0.2), fltBase + FLT_HOUSE_HEIGHT - 0.7, vc2Mid.y + vc2Face.y * (fltHw + 0.2))
	objB.box(vc3Sign, Vector3(vc2Down.x, 0.0, vc2Down.y) * 2.2, Vector3(0.0, 0.45, 0.0), vc3Out * 0.1, Color(colSign.r, colSign.g, colSign.b, 3.5))
	for fltPost: float in [-1.0, 1.0]:
		var vc2Post: Vector2 = vc2Back + vc2Side * (fltDoorHalf * fltPost) - vc2Down * 0.25
		objB.box(Vector3(vc2Post.x, fltBase + FLT_DOOR_HEIGHT * 0.5, vc2Post.y), Vector3(vc2Down.x, 0.0, vc2Down.y) * 0.1, Vector3(0.0, FLT_DOOR_HEIGHT * 0.5, 0.0),
			Vector3(vc2Side.x, 0.0, vc2Side.y) * 0.1, COL_DOOR)
	# The stair: a sloped tube from the street down to the foot, then level into the hub.
	var vc3T: Vector3 = Vector3(vc2Top.x, fltTopY + 0.15, vc2Top.y)
	var vc3F: Vector3 = Vector3(vc2Foot.x, fltFloor, vc2Foot.y)
	# The stair falls steeply enough to be under the drains soon after the top, then runs level.
	var fltStairLen: float = minf((vc3T.y - fltFloor) / CitySubway.FLT_ENTRANCE_SLOPE, vc2Top.distance_to(vc2Foot))
	var vc2Landing: Vector2 = vc2Top.move_toward(vc2Foot, fltStairLen)
	var vc3M: Vector3 = Vector3(vc2Landing.x, fltFloor, vc2Landing.y)
	var vc2Hub: Vector2 = vc2S + vc2Door * fltHubR * 0.9
	var vc3H: Vector3 = Vector3(vc2Hub.x, fltFloor, vc2Hub.y)
	# The level part sits a little low, so its floor doesn't flicker against the room's.
	var vc3Low: Vector3 = Vector3(0.0, FLT_FLOOR_UNDER, 0.0)
	var arrPts: Array[Vector3] = [vc3T]
	if vc2Landing.distance_to(vc2Foot) > 0.5:
		arrPts.append(vc3M - vc3Low)
	else:
		vc3F = vc3M
	arrPts.append(vc3F - vc3Low)
	if absf(vc2Door.angle_to(vc2Foot - vc2S)) > 0.01:
		# Turned in further round: out to a point opposite the doorway, then straight in.
		var vc2Turn: Vector2 = vc2S + vc2Door * (fltHubR + 4.0)
		arrPts.append(Vector3(vc2Turn.x, fltFloor, vc2Turn.y) - vc3Low)
	arrPts.append(vc3H - vc3Low)
	_bent_tube(arrPts, fltHalf, fltHead, objB, objCol)


## Tubes through arrPts (the first one stairs, the rest level), mitred where they bend so the walls
## meet with no gap and neither pokes into the other.
static func _bent_tube(arrPts: Array[Vector3], fltHalf: float, fltHead: float, objB: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var arrNormals: Array[Vector2] = []
	for intI: int in range(arrPts.size() - 1):
		var vc2T: Vector2 = Vector2(arrPts[intI + 1].x - arrPts[intI].x, arrPts[intI + 1].z - arrPts[intI].z).normalized()
		arrNormals.append(Vector2(-vc2T.y, vc2T.x))
	var arrSides: Array[Vector2] = [arrNormals[0] * fltHalf]
	for intI: int in range(1, arrNormals.size()):
		var vc2M: Vector2 = (arrNormals[intI - 1] + arrNormals[intI]).normalized()
		arrSides.append(vc2M * fltHalf / maxf(vc2M.dot(arrNormals[intI]), 0.35))
	arrSides.append(arrNormals[arrNormals.size() - 1] * fltHalf)
	for intI: int in range(arrPts.size() - 1):
		_tube(arrPts[intI], arrPts[intI + 1], fltHalf, fltHead, intI == 0, objB, objCol, arrSides[intI], arrSides[intI + 1])


## A rectangular tube from vc3A to vc3B (floor centre line), fltHalf wide each side and fltHead
## high above the floor, faces inside. Sloped tubes get steps and a handrail light. vc2SideA and
## vc2SideB, if given, are the half-width offsets at the ends (for a mitred bend).
static func _tube(vc3A: Vector3, vc3B: Vector3, fltHalf: float, fltHead: float, bolStairs: bool, objB: CityMeshBuilder, objCol: CityMeshBuilder,
		vc2SideA: Vector2 = Vector2.ZERO, vc2SideB: Vector2 = Vector2.ZERO) -> void:
	var vc3D: Vector3 = vc3B - vc3A
	var vc2Flat: Vector2 = Vector2(vc3D.x, vc3D.z)
	if vc2Flat.length() < 0.5:
		return
	var vc2T: Vector2 = vc2Flat.normalized()
	var vc2Square: Vector2 = Vector2(-vc2T.y, vc2T.x) * fltHalf
	var vc2EndA: Vector2 = vc2Square if vc2SideA == Vector2.ZERO else vc2SideA
	var vc2EndB: Vector2 = vc2Square if vc2SideB == Vector2.ZERO else vc2SideB
	var vc3SA: Vector3 = Vector3(vc2EndA.x, 0.0, vc2EndA.y)
	var vc3SB: Vector3 = Vector3(vc2EndB.x, 0.0, vc2EndB.y)
	var vc3S: Vector3 = Vector3(vc2Square.x, 0.0, vc2Square.y)
	var vc3Up: Vector3 = Vector3(0.0, fltHead, 0.0)
	# Floor: steps when sloped.
	if bolStairs:
		# A sloped floor in bands (a placeholder for steps), a lit strip down the ceiling.
		var intBands: int = clampi(int(vc2Flat.length() / 0.6), 4, 120)
		for intK: int in range(intBands):
			var vc3P0: Vector3 = vc3A + vc3D * (float(intK) / float(intBands))
			var vc3P1: Vector3 = vc3A + vc3D * (float(intK + 1) / float(intBands))
			var vc3S0: Vector3 = vc3SA.lerp(vc3SB, float(intK) / float(intBands))
			var vc3S1: Vector3 = vc3SA.lerp(vc3SB, float(intK + 1) / float(intBands))
			objB.quad_out(vc3P0 - vc3S0, vc3P0 + vc3S0, vc3P1 + vc3S1, vc3P1 - vc3S1, Vector3.UP, COL_STAIR if intK % 2 == 0 else COL_FLOOR)
		objCol.quad_out(vc3A - vc3SA, vc3A + vc3SA, vc3B + vc3SB, vc3B - vc3SB, Vector3.UP, COL_STAIR)
		var vc3W: Vector3 = vc3S * 0.12
		objB.quad_out(vc3A + vc3Up * 0.99 - vc3W, vc3A + vc3Up * 0.99 + vc3W, vc3B + vc3Up * 0.99 + vc3W, vc3B + vc3Up * 0.99 - vc3W, Vector3.DOWN, COL_LIGHT)
	else:
		objB.quad_out(vc3A - vc3SA, vc3A + vc3SA, vc3B + vc3SB, vc3B - vc3SB, Vector3.UP, COL_FLOOR)
		objCol.quad_out(vc3A - vc3SA, vc3A + vc3SA, vc3B + vc3SB, vc3B - vc3SB, Vector3.UP, COL_FLOOR)
		var vc3W2: Vector3 = vc3S * 0.12
		objB.quad_out(vc3A + vc3Up * 0.99 - vc3W2, vc3A + vc3Up * 0.99 + vc3W2, vc3B + vc3Up * 0.99 + vc3W2, vc3B + vc3Up * 0.99 - vc3W2, Vector3.DOWN, COL_LIGHT)
	objB.quad_out(vc3A + vc3Up - vc3SA, vc3A + vc3Up + vc3SA, vc3B + vc3Up + vc3SB, vc3B + vc3Up - vc3SB, Vector3.DOWN, COL_CEILING)
	objB.quad_out(vc3A + vc3Up - vc3SA, vc3A + vc3Up + vc3SA, vc3B + vc3Up + vc3SB, vc3B + vc3Up - vc3SB, Vector3.UP, COL_CEILING)
	objB.quad_out(vc3A - vc3SA, vc3A + vc3SA, vc3B + vc3SB, vc3B - vc3SB, Vector3.DOWN, COL_FLOOR)
	objB.quad_out(vc3A - vc3SA, vc3B - vc3SB, vc3B - vc3SB + vc3Up, vc3A - vc3SA + vc3Up, vc3S, COL_WALL)
	objB.quad_out(vc3A + vc3SA, vc3B + vc3SB, vc3B + vc3SB + vc3Up, vc3A + vc3SA + vc3Up, -vc3S, COL_WALL)
	objB.quad_out(vc3A - vc3SA, vc3B - vc3SB, vc3B - vc3SB + vc3Up, vc3A - vc3SA + vc3Up, -vc3S, COL_WALL)
	objB.quad_out(vc3A + vc3SA, vc3B + vc3SB, vc3B + vc3SB + vc3Up, vc3A + vc3SA + vc3Up, vc3S, COL_WALL)
	objCol.quad_out(vc3A - vc3SA, vc3B - vc3SB, vc3B - vc3SB + vc3Up, vc3A - vc3SA + vc3Up, vc3S, COL_WALL)
	objCol.quad_out(vc3A + vc3SA, vc3B + vc3SB, vc3B + vc3SB + vc3Up, vc3A + vc3SA + vc3Up, -vc3S, COL_WALL)


# ---------------------------------------------------------------- platform stairs

## The stair from the concourse down to a platform, following the loop's path (see
## CitySubway.Access), and for a stair that starts out past the hub, the level corridor to it.
## Where the stair is inside the hub or its head is under the hall's roof it has handrails
## only; where it runs through the ground between them, walls and a roof.
static func _stairs(objData: CityCellData, objLoop: CitySubway.Loop, intRing: int, objAccess: CitySubway.Access, vc2Round: Vector2, fltRoundR: float,
		bolRoom: bool, objB: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var objSubway: CitySubway = CityGen.objLayout.objSubway
	var fltArcS: float = objLoop.pckArc[objLoop.pckStationAt[intRing]]
	var fltHalf: float = CitySubway.FLT_PLATFORM_STAIR_WIDTH * 0.5
	var fltEnd: float = objAccess.fltStart + objAccess.fltRun
	var fltR: float = objAccess.fltHubR * 0.95 if objAccess.fltStart > objAccess.fltHubR and not bolRoom else objAccess.fltStart
	var intBands: int = maxi(2, ceili((fltEnd - fltR) / 1.0))
	var fltStep: float = (fltEnd - fltR) / float(intBands)
	var arrPrev: Array = _stair_frame(objData, objSubway, objLoop, fltArcS, objAccess, fltR)
	var bolWasHub: bool = false
	var bolInPortal: bool = false
	var fltPortalLen: float = 0.0
	for intK: int in range(intBands):
		var fltR1: float = fltR + fltStep * float(intK + 1)
		var arrNext: Array = _stair_frame(objData, objSubway, objLoop, fltArcS, objAccess, fltR1)
		var vc2P0: Vector2 = arrPrev[0]
		var vc2P1: Vector2 = arrNext[0]
		var vc2N0: Vector2 = Vector2(-arrPrev[2].y, arrPrev[2].x) * fltHalf
		var vc2N1: Vector2 = Vector2(-arrNext[2].y, arrNext[2].x) * fltHalf
		var fltY0: float = arrPrev[1]
		var fltY1: float = arrNext[1]
		var vc3L0: Vector3 = Vector3(vc2P0.x - vc2N0.x, fltY0, vc2P0.y - vc2N0.y)
		var vc3R0: Vector3 = Vector3(vc2P0.x + vc2N0.x, fltY0, vc2P0.y + vc2N0.y)
		var vc3L1: Vector3 = Vector3(vc2P1.x - vc2N1.x, fltY1, vc2P1.y - vc2N1.y)
		var vc3R1: Vector3 = Vector3(vc2P1.x + vc2N1.x, fltY1, vc2P1.y + vc2N1.y)
		var colFloor: Color = COL_STAIR if intK % 2 == 0 else COL_FLOOR
		var vc3Under: Vector3 = Vector3(0.0, FLT_FLOOR_UNDER if fltY1 >= objAccess.fltHubFloorY - 0.01 else 0.0, 0.0)
		objB.quad_out(vc3L0 - vc3Under, vc3R0 - vc3Under, vc3R1 - vc3Under, vc3L1 - vc3Under, Vector3.UP, colFloor)
		objB.quad_out(vc3L0 - vc3Under, vc3R0 - vc3Under, vc3R1 - vc3Under, vc3L1 - vc3Under, Vector3.DOWN, COL_FLOOR) # Seen from below too.
		objCol.quad_out(vc3L0 - vc3Under, vc3R0 - vc3Under, vc3R1 - vc3Under, vc3L1 - vc3Under, Vector3.UP, colFloor)
		# Walls: handrails in the hub and under the hall's roof, a tube between.
		var fltYMid: float = (fltY0 + fltY1) * 0.5
		var bolHub: bool = ((vc2P0 + vc2P1) * 0.5).distance_to(vc2Round) < fltRoundR * cos(PI / float(INT_HUB_SIDES * 2 if fltRoundR > FLT_HUB_RADIUS else INT_HUB_SIDES)) - FLT_PORTAL_EARLY
		var bolUnder: bool = fltYMid + FLT_STAIR_HEADROOM <= objAccess.fltCeilingY
		var fltTop0: float
		var fltTop1: float
		# The first band outside the room is a doorway portal: walls and a flat roof up to the lintel, then a
		# plate where the roof steps down to follow the stair, so no gap is left whatever the viewing angle.
		if not bolHub and bolWasHub and objAccess.fltHubFloorY > fltY1 + 0.05:
			bolInPortal = true
			fltPortalLen = 0.0
		var bolPortal: bool = bolInPortal and not bolHub and not bolUnder
		if bolHub:
			fltTop0 = objAccess.fltHubFloorY + 1.1
			fltTop1 = fltTop0
		elif bolPortal:
			fltTop0 = objAccess.fltHubFloorY + FLT_STAIR_HEADROOM
			fltTop1 = fltTop0
		elif bolUnder:
			fltTop0 = fltY0 + 1.1
			fltTop1 = fltY1 + 1.1
		else:
			fltTop0 = fltY0 + FLT_STAIR_HEADROOM
			fltTop1 = fltY1 + FLT_STAIR_HEADROOM
		var vc3In: Vector3 = Vector3(vc2N0.x, 0.0, vc2N0.y)
		objB.quad_out(vc3L0, vc3L1, Vector3(vc3L1.x, fltTop1, vc3L1.z), Vector3(vc3L0.x, fltTop0, vc3L0.z), vc3In, COL_WALL)
		objB.quad_out(vc3R0, vc3R1, Vector3(vc3R1.x, fltTop1, vc3R1.z), Vector3(vc3R0.x, fltTop0, vc3R0.z), -vc3In, COL_WALL)
		objB.quad_out(vc3L0, vc3L1, Vector3(vc3L1.x, fltTop1, vc3L1.z), Vector3(vc3L0.x, fltTop0, vc3L0.z), -vc3In, COL_WALL)
		objB.quad_out(vc3R0, vc3R1, Vector3(vc3R1.x, fltTop1, vc3R1.z), Vector3(vc3R0.x, fltTop0, vc3R0.z), vc3In, COL_WALL)
		objCol.quad_out(vc3L0, vc3L1, Vector3(vc3L1.x, fltTop1, vc3L1.z), Vector3(vc3L0.x, fltTop0, vc3L0.z), vc3In, COL_WALL)
		objCol.quad_out(vc3R0, vc3R1, Vector3(vc3R1.x, fltTop1, vc3R1.z), Vector3(vc3R0.x, fltTop0, vc3R0.z), -vc3In, COL_WALL)
		bolWasHub = bolHub
		if bolPortal:
			fltPortalLen += (vc2P1 - vc2P0).length()
			var vc3Flat: Vector3 = Vector3(0.0, objAccess.fltHubFloorY + FLT_STAIR_HEADROOM, 0.0)
			objB.quad_out(Vector3(vc3L0.x, 0.0, vc3L0.z) + vc3Flat, Vector3(vc3R0.x, 0.0, vc3R0.z) + vc3Flat, Vector3(vc3R1.x, 0.0, vc3R1.z) + vc3Flat, Vector3(vc3L1.x, 0.0, vc3L1.z) + vc3Flat, Vector3.DOWN, COL_CEILING)
			objB.quad_out(Vector3(vc3L0.x, 0.0, vc3L0.z) + vc3Flat, Vector3(vc3R0.x, 0.0, vc3R0.z) + vc3Flat, Vector3(vc3R1.x, 0.0, vc3R1.z) + vc3Flat, Vector3(vc3L1.x, 0.0, vc3L1.z) + vc3Flat, Vector3.UP, COL_CEILING)
			if fltPortalLen >= FLT_PORTAL_LENGTH:
				bolInPortal = false
				var vc3Step: Vector3 = Vector3(arrNext[2].x, 0.0, arrNext[2].y) * float(objAccess.intDir)
				var vc3PL: Vector3 = vc3L1 + Vector3(0.0, FLT_STAIR_HEADROOM, 0.0)
				var vc3PR: Vector3 = vc3R1 + Vector3(0.0, FLT_STAIR_HEADROOM, 0.0)
				objB.quad_out(vc3PL, vc3PR, Vector3(vc3R1.x, vc3Flat.y, vc3R1.z), Vector3(vc3L1.x, vc3Flat.y, vc3L1.z), -vc3Step, COL_WALL)
				objB.quad_out(vc3PL, vc3PR, Vector3(vc3R1.x, vc3Flat.y, vc3R1.z), Vector3(vc3L1.x, vc3Flat.y, vc3L1.z), vc3Step, COL_WALL)
		if not bolHub and not bolUnder and not bolPortal:
			var vc3Up0: Vector3 = Vector3(0.0, FLT_STAIR_HEADROOM, 0.0)
			objB.quad_out(vc3L0 + vc3Up0, vc3R0 + vc3Up0, vc3R1 + vc3Up0, vc3L1 + vc3Up0, Vector3.DOWN, COL_CEILING)
			objB.quad_out(vc3L0 + vc3Up0, vc3R0 + vc3Up0, vc3R1 + vc3Up0, vc3L1 + vc3Up0, Vector3.UP, COL_CEILING)
		arrPrev = arrNext


## The stair's centre at fltR metres from the junction along the loop's path: [local position,
## floor height, tangent]. Before the stair's start (the corridor) the floor is the concourse's.
static func _stair_frame(objData: CityCellData, objSubway: CitySubway, objLoop: CitySubway.Loop, fltArcS: float, objAccess: CitySubway.Access, fltR: float) -> Array:
	var arrAt: Array = objSubway.path_at(objLoop, fltArcS + float(objAccess.intDir) * fltR)
	var vc2Pos: Vector2 = arrAt[0]
	var vc2Tan: Vector2 = arrAt[2]
	var fltLat: float = objAccess.lateral_at(fltR)
	var vc2Local: Vector2 = Vector2(objLoop.fltCx + vc2Pos.x - objData.fltOriginX, objLoop.fltCz + vc2Pos.y - objData.fltOriginZ) + Vector2(-vc2Tan.y, vc2Tan.x) * fltLat
	return [vc2Local, objAccess.floor_at(fltR), vc2Tan]
