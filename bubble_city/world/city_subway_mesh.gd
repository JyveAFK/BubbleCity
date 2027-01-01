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
const FLT_STAIR_HEADROOM: float = CitySubway.FLT_STAIR_CLEARANCE

## The entrance building above the street: length along the road, width, height, metres.
const FLT_HOUSE_LENGTH: float = 6.0
const FLT_HOUSE_WIDTH: float = 5.4
const FLT_HOUSE_HEIGHT: float = 4.0
## The stair's foot is this far from the junction along the road.
const FLT_STAIR_FOOT: float = 14.0
## An entrance's stair is steep until this far down, under the drains, metres.
const FLT_ENTRANCE_DEEP: float = 13.0
## The least angle between an entrance's doorway in a hub and any other doorway, degrees.
const FLT_DOOR_APART: float = 28.0
## The landing between the doorway and the stair's top, and the doorway's height, metres.
const FLT_LANDING: float = 1.6
const FLT_DOOR_HEIGHT: float = 2.5
## Half the width of a doorway into the hub, metres (the stairs and corridors are 3.6 to 3.7 wide).
const FLT_DOOR_HALF: float = 1.6
## How far under a room's floor the level corridor floors that run into it sit, metres.
const FLT_FLOOR_UNDER: float = 0.03
## Stair and landing walls reach this far under the floor, so no crack shows along its edges.
const FLT_WALL_SKIRT: float = 0.1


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
	var fltSlope: float = (objAccess.fltTopY - objAccess.fltBottomY) / maxf(objAccess.fltRun, 0.01)
	var fltCross: float = objAccess.fltStart + maxf(objAccess.fltTopY - objAccess.fltCeilingY, 0.0) / maxf(fltSlope, 0.05)
	var arrOut: Array[float] = [fltCross - 0.3, fltCross + FLT_STAIR_HEADROOM / maxf(fltSlope, 0.05) + 0.3]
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
			arrOut.append([objAccess.lateral_at((arrRange[0] + arrRange[1]) * 0.5), CitySubway.FLT_PLATFORM_STAIR_WIDTH * 0.5,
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
	# The same ground height the platform stairs are worked out from (CitySubway._make_access), not the
	# mesher's grid sample, or their landings would not meet the hub's floor on a slope.
	var fltGround: float = CityGen.ground_height(objStation.fltX, objStation.fltZ)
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
	var arrFeet: Array[Vector2] = []
	var arrBlock: Array = []
	var vc2WorldS: Vector2 = Vector2(objStation.fltX, objStation.fltZ)
	for objE: CitySubway.Entrance in objStation.arrEntrances:
		objSubway.ensure_resolved(objE)
		var vc2Top: Vector2 = Vector2(objE.fltX - objData.fltOriginX, objE.fltZ - objData.fltOriginZ)
		var arrPath: Array[Vector3] = _entrance_path(objE, vc2Top, vc2S, fltHubR, fltFloor, objSample)
		var vc3Foot: Vector3 = arrPath[arrPath.size() - 1]
		var vc2Foot: Vector2 = Vector2(vc3Foot.x, vc3Foot.z)
		arrWays.append((vc2Foot - vc2S).normalized())
		arrFeet.append(vc2Foot)
		var vc2Origin: Vector2 = Vector2(objData.fltOriginX, objData.fltOriginZ)
		arrBlock.append([vc2WorldS, vc2Foot + vc2Origin])
		# Only where the stair is down near the concourse's level: further back it passes over the rooms.
		var vc3Before: Vector3 = arrPath[arrPath.size() - 2]
		var fltNear: float = clampf((FLT_STAIR_HEADROOM + 1.0) / maxf(vc3Before.y - fltFloor, 0.01), 0.0, 1.0)
		arrBlock.append([vc2Foot + vc2Origin, vc2Foot.lerp(Vector2(vc3Before.x, vc3Before.z), fltNear) + vc2Origin])
	var arrRooms: Array[CitySubway.Room] = objSubway.plan_rooms(objStation, arrBlock)
	var arrRoomOf: Dictionary = {}
	for intRoom: int in range(arrRooms.size()):
		for arrStair: Array in arrRooms[intRoom].arrStairs:
			arrRoomOf[arrStair[2]] = intRoom
	# The stairs going one way along one line share a landing.
	var dicLandings: Dictionary = {}
	for arrAt: Array in arrLoops:
		var objLoop: CitySubway.Loop = arrAt[0]
		var intRing: int = objLoop.arrStations.find(objStation)
		for objAccess: CitySubway.Access in objSubway.accesses_of(objLoop, intRing):
			var strKey: String = "%s_%d" % [objLoop.vc2iId, objAccess.intDir]
			if not dicLandings.has(strKey):
				dicLandings[strKey] = [objLoop, intRing, []]
			(dicLandings[strKey][2] as Array).append(objAccess)
	# The extra rooms: a doorway in the main hub towards each, and a short corridor to it.
	var arrRoomLocal: Array[Vector2] = []
	for objRoom: CitySubway.Room in arrRooms:
		arrRoomLocal.append(objRoom.vc2Centre - Vector2(objData.fltOriginX, objData.fltOriginZ))
	for intRoom: int in range(arrRooms.size()):
		var objRoom: CitySubway.Room = arrRooms[intRoom]
		var vc2C: Vector2 = arrRoomLocal[intRoom]
		var vc2To: Vector2 = (vc2C - vc2S).normalized()
		arrDoors.append([vc2S, vc2To])
		_corridor(vc2S + vc2To * _door_reach(fltHubR), vc2C - vc2To * _door_reach(objRoom.fltRadius), fltFloor, objB, objCol,
			Vector3(vc2S.x, vc2S.y, fltHubR), Vector3(vc2C.x, vc2C.y, objRoom.fltRadius))
		var arrRoomDoors: Array = [[vc2C, -vc2To]]
		for intOther: int in objRoom.arrLinks:
			var vc2Way: Vector2 = (arrRoomLocal[intOther] - vc2C).normalized()
			arrRoomDoors.append([vc2C, vc2Way])
			# Draw a link once, from the lower index.
			if intOther > intRoom:
				_corridor(vc2C + vc2Way * _door_reach(objRoom.fltRadius), arrRoomLocal[intOther] - vc2Way * _door_reach(arrRooms[intOther].fltRadius), fltFloor, objB, objCol,
					Vector3(vc2C.x, vc2C.y, objRoom.fltRadius), Vector3(arrRoomLocal[intOther].x, arrRoomLocal[intOther].y, arrRooms[intOther].fltRadius))
		for arrLanding: Array in dicLandings.values():
			if int(arrRoomOf.get(arrLanding[2][0], -1)) == intRoom:
				arrRoomDoors.append(_landing(objData, arrLanding, vc2C, objRoom.fltRadius, objB, objCol))
		_hub(vc2C, objRoom.fltRadius, fltFloor, fltCeiling, arrRoomDoors, colSign, objB, objCol)
	for arrLanding: Array in dicLandings.values():
		if not arrRoomOf.has(arrLanding[2][0]):
			arrDoors.append(_landing(objData, arrLanding, vc2S, fltHubR, objB, objCol))
	# The entrances' doorways go in last, each turned (if need be) clear of the doorways already there.
	var arrTaken: Array[Vector2] = []
	for arrDoor: Array in arrDoors:
		var vc2Hit: Vector2 = arrDoor[0]
		arrTaken.append((vc2Hit - vc2S).normalized() if vc2Hit.distance_to(vc2S) > 0.5 else (arrDoor[1] as Vector2))
	for intE: int in range(arrWays.size()):
		var vc2Foot: Vector2 = arrFeet[intE]
		var vc2Way: Vector2 = _clear_way(arrWays[intE], arrTaken)
		arrWays[intE] = vc2Way
		arrTaken.append(vc2Way)
		# The doorway is cut along the last straight piece of the corridor, however it comes in.
		var vc2Hub: Vector2 = vc2S + vc2Way * _door_reach(fltHubR)
		arrDoors.append([vc2S, vc2Way] if _turns_in(vc2Way, vc2Foot, vc2S) else [vc2Hub - (vc2Foot - vc2Hub).normalized(), (vc2Foot - vc2Hub).normalized()])
	_hub(vc2S, fltHubR, fltFloor, fltCeiling, arrDoors, colSign, objB, objCol)
	for arrLanding: Array in dicLandings.values():
		for objAccess: CitySubway.Access in arrLanding[2]:
			_stairs(objData, arrLanding[0], int(arrLanding[1]), objAccess, objB, objCol)
	for intE: int in range(objStation.arrEntrances.size()):
		_entrance(objData, objStation, objStation.arrEntrances[intE], vc2S, arrWays[intE], fltHubR, fltFloor, colSign, objB, objCol, objSample)


## vc2Way (out from the hub's middle), or the nearest bearing to it that is FLT_DOOR_APART degrees from
## every doorway in arrTaken without turning past one (the roomiest one found, if none is).
static func _clear_way(vc2Way: Vector2, arrTaken: Array[Vector2]) -> Vector2:
	var vc2Best: Vector2 = vc2Way
	var fltBest: float = -1.0
	for intStep: int in range(25):
		var fltTurn: float = deg_to_rad(5.0 * float((intStep + 1) >> 1)) * (1.0 if intStep % 2 == 0 else -1.0)
		var vc2Try: Vector2 = vc2Way.rotated(fltTurn)
		var fltApart: float = TAU
		var bolCrosses: bool = false
		for vc2Other: Vector2 in arrTaken:
			fltApart = minf(fltApart, absf(vc2Other.angle_to(vc2Try)))
			# Turning past a doorway would take this corridor across that one.
			var fltTo: float = vc2Way.angle_to(vc2Other)
			bolCrosses = bolCrosses or (fltTo * fltTurn > 0.0 and absf(fltTo) < absf(fltTurn))
		if bolCrosses:
			continue
		if fltApart >= deg_to_rad(FLT_DOOR_APART):
			return vc2Try
		if fltApart > fltBest:
			fltBest = fltApart
			vc2Best = vc2Try
	return vc2Best


## How far from a round room's middle a corridor's end sits: just inside the nearest its wall comes, so
## the corridor's walls and floor always pass through the wall wherever round the room the doorway is.
static func _door_reach(fltR: float) -> float:
	var intSides: int = INT_HUB_SIDES * 2 if fltR > FLT_HUB_RADIUS else INT_HUB_SIDES
	return fltR * cos(PI / float(intSides)) - 0.15


## vc3End moved along its wall (which runs from vc3From) onto the wall of the round room vc3Round
## (middle x, middle z, radius), so a corridor's side doesn't stick into the room. Unchanged if vc3Round
## is zero or the wall isn't crossed there.
static func _to_room_wall(vc3From: Vector3, vc3End: Vector3, vc3Round: Vector3) -> Vector3:
	if vc3Round == Vector3.ZERO:
		return vc3End
	var intSides: int = INT_HUB_SIDES * 2 if vc3Round.z > FLT_HUB_RADIUS else INT_HUB_SIDES
	var fltSector: float = TAU / float(intSides)
	var vc2C: Vector2 = Vector2(vc3Round.x, vc3Round.y)
	var vc2From: Vector2 = Vector2(vc3From.x, vc3From.z)
	var vc2End: Vector2 = Vector2(vc3End.x, vc3End.z)
	var vc2Dir: Vector2 = (vc2End - vc2From).normalized()
	var fltOut: float = 0.0
	var fltIn: float = vc2From.distance_to(vc2End) + 1.0
	for intK: int in range(20):
		var fltMid: float = (fltOut + fltIn) * 0.5
		var vc2D: Vector2 = vc2From + vc2Dir * fltMid - vc2C
		var fltWall: float = vc3Round.z * cos(fltSector * 0.5) / cos(fposmod(vc2D.angle(), fltSector) - fltSector * 0.5)
		if vc2D.length() > fltWall + 0.02:
			fltOut = fltMid
		else:
			fltIn = fltMid
	var vc2P: Vector2 = vc2From + vc2Dir * fltIn
	if vc2P.distance_to(vc2End) > 1.0:
		return vc3End
	return Vector3(vc2P.x, vc3End.y, vc2P.y)


## Whether a corridor's doorway has been turned so far from its stair's foot that the corridor has to
## go round to come in square; a little turn just slants it.
static func _turns_in(vc2Door: Vector2, vc2Foot: Vector2, vc2S: Vector2) -> bool:
	return absf(vc2Door.angle_to(vc2Foot - vc2S)) > deg_to_rad(15.0)


## A level corridor between two rooms: vc2A to vc2B at the concourse floor, as wide as a stair.
static func _corridor(vc2A: Vector2, vc2B: Vector2, fltFloor: float, objB: CityMeshBuilder, objCol: CityMeshBuilder,
		vc3RoundA: Vector3, vc3RoundB: Vector3) -> void:
	var fltY: float = fltFloor - FLT_FLOOR_UNDER
	_tube(Vector3(vc2A.x, fltY, vc2A.y), Vector3(vc2B.x, fltY, vc2B.y), CitySubway.FLT_STAIR_WIDTH * 0.5, FLT_STAIR_HEADROOM, false, objB, objCol,
		Vector2.ZERO, Vector2.ZERO, vc3RoundA, vc3RoundB)


## The level way from the round room at vc2C (radius fltR) to the heads of the stairs in arrLanding
## ([loop, ring index, accesses]): it follows the line, and widens to reach stairs off to the sides, with
## a wall across the end that has an opening for each stair. Returns the room's doorway: [a point on the
## way's middle, the way it runs].
static func _landing(objData: CityCellData, arrLanding: Array, vc2C: Vector2, fltR: float, objB: CityMeshBuilder, objCol: CityMeshBuilder) -> Array:
	var objSubway: CitySubway = CityGen.objLayout.objSubway
	var objLoop: CitySubway.Loop = arrLanding[0]
	var fltArcS: float = objLoop.pckArc[objLoop.pckStationAt[int(arrLanding[1])]]
	var arrStairs: Array = arrLanding[2]
	var objFirst: CitySubway.Access = arrStairs[0]
	var fltHead: float = objFirst.fltStart
	var fltHalf: float = CitySubway.FLT_PLATFORM_STAIR_WIDTH * 0.5
	var arrLats: Array[float] = []
	for objAccess: CitySubway.Access in arrStairs:
		arrLats.append(objAccess.lateral_at(fltHead))
	arrLats.sort()
	var fltFrom: float = fltHead
	while fltFrom > 0.0 and (_line_point(objData, objSubway, objLoop, fltArcS, objFirst.intDir, fltFrom, 0.0)[0] as Vector2).distance_to(vc2C) > _door_reach(fltR):
		fltFrom -= 0.25
	var fltY: float = objFirst.fltTopY
	var intBands: int = maxi(1, ceili((fltHead - fltFrom) / 1.0))
	var vc3Under: Vector3 = Vector3(0.0, FLT_FLOOR_UNDER, 0.0)
	var vc3Skirt: Vector3 = Vector3(0.0, FLT_WALL_SKIRT, 0.0)
	var vc3Up: Vector3 = Vector3(0.0, FLT_STAIR_HEADROOM, 0.0)
	var arrPrev: Array = []
	var fltFan: float = maxf(fltFrom, fltHead - CitySubway.FLT_STAIR_FAN)
	for intK: int in range(intBands + 1):
		var fltAt: float = lerpf(fltFrom, fltHead, float(intK) / float(intBands))
		# Narrow at the door, full width a metre short of the stair heads.
		var fltWide: float = smoothstep(0.0, 1.0, (fltAt - fltFan) / maxf(fltHead - 1.0 - fltFan, 0.5))
		var vc2L: Vector2 = _line_point(objData, objSubway, objLoop, fltArcS, objFirst.intDir, fltAt, lerpf(-fltHalf, arrLats[0] - fltHalf, fltWide))[0]
		var arrR: Array = _line_point(objData, objSubway, objLoop, fltArcS, objFirst.intDir, fltAt, lerpf(fltHalf, arrLats[-1] + fltHalf, fltWide))
		var vc2R: Vector2 = arrR[0]
		var arrNext: Array = [Vector3(vc2L.x, fltY, vc2L.y), Vector3(vc2R.x, fltY, vc2R.y), Vector3(-(arrR[1] as Vector2).y, 0.0, (arrR[1] as Vector2).x)]
		if intK > 0:
			var vc3L0: Vector3 = arrPrev[0]
			var vc3R0: Vector3 = arrPrev[1]
			var vc3L1: Vector3 = arrNext[0]
			var vc3R1: Vector3 = arrNext[1]
			var vc3In: Vector3 = arrNext[2]
			var vc3WL: Vector3 = vc3L0
			var vc3WR: Vector3 = vc3R0
			if intK == 1:
				var vc3Round: Vector3 = Vector3(vc2C.x, vc2C.y, fltR)
				vc3WL = _to_room_wall(vc3L1, vc3L0, vc3Round)
				vc3WR = _to_room_wall(vc3R1, vc3R0, vc3Round)
			# The floor comes up level with the stair heads at the far end, so there is no crack there.
			var vc3End: Vector3 = Vector3.ZERO if intK == intBands else vc3Under
			for objW: CityMeshBuilder in [objB, objCol]:
				objW.quad_out(vc3L0 - vc3Under, vc3R0 - vc3Under, vc3R1 - vc3End, vc3L1 - vc3End, Vector3.UP, COL_FLOOR)
				objW.quad_out(vc3WL - vc3Skirt, vc3L1 - vc3Skirt, vc3L1 + vc3Up, vc3WL + vc3Up, vc3In, COL_WALL)
				objW.quad_out(vc3WR - vc3Skirt, vc3R1 - vc3Skirt, vc3R1 + vc3Up, vc3WR + vc3Up, -vc3In, COL_WALL)
			objB.quad_out(vc3L0 - vc3Under, vc3R0 - vc3Under, vc3R1 - vc3End, vc3L1 - vc3End, Vector3.DOWN, COL_FLOOR)
			objB.quad_out(vc3WL - vc3Skirt, vc3L1 - vc3Skirt, vc3L1 + vc3Up, vc3WL + vc3Up, -vc3In, COL_WALL)
			objB.quad_out(vc3WR - vc3Skirt, vc3R1 - vc3Skirt, vc3R1 + vc3Up, vc3WR + vc3Up, vc3In, COL_WALL)
			objB.quad_out(vc3WL + vc3Up, vc3WR + vc3Up, vc3R1 + vc3Up, vc3L1 + vc3Up, Vector3.DOWN, COL_CEILING)
			objB.quad_out(vc3WL + vc3Up, vc3WR + vc3Up, vc3R1 + vc3Up, vc3L1 + vc3Up, Vector3.UP, COL_CEILING)
			var vc3W: Vector3 = (vc3R1 - vc3L1).normalized() * 0.2
			var vc3M0: Vector3 = (vc3WL + vc3WR) * 0.5 + vc3Up * 0.99
			var vc3M1: Vector3 = (vc3L1 + vc3R1) * 0.5 + vc3Up * 0.99
			objB.quad_out(vc3M0 - vc3W, vc3M0 + vc3W, vc3M1 + vc3W, vc3M1 - vc3W, Vector3.DOWN, COL_LIGHT)
		arrPrev = arrNext
	# The far end: wall between and beside the stair openings.
	var arrEdges: Array[float] = [arrLats[0] - fltHalf]
	for fltLat: float in arrLats:
		arrEdges.append(fltLat - fltHalf)
		arrEdges.append(fltLat + fltHalf)
	arrEdges.append(arrLats[-1] + fltHalf)
	var vc2Back: Vector2 = -(_line_point(objData, objSubway, objLoop, fltArcS, objFirst.intDir, fltHead, 0.0)[1] as Vector2)
	for intK: int in range(0, arrEdges.size(), 2):
		if arrEdges[intK + 1] - arrEdges[intK] < 0.05:
			continue
		var vc2A: Vector2 = _line_point(objData, objSubway, objLoop, fltArcS, objFirst.intDir, fltHead, arrEdges[intK])[0]
		var vc2B: Vector2 = _line_point(objData, objSubway, objLoop, fltArcS, objFirst.intDir, fltHead, arrEdges[intK + 1])[0]
		var vc3A: Vector3 = Vector3(vc2A.x, fltY, vc2A.y)
		var vc3B: Vector3 = Vector3(vc2B.x, fltY, vc2B.y)
		for objW: CityMeshBuilder in [objB, objCol]:
			objW.quad_out(vc3A - vc3Skirt, vc3B - vc3Skirt, vc3B + vc3Up, vc3A + vc3Up, Vector3(vc2Back.x, 0.0, vc2Back.y), COL_WALL)
	var arrDoor: Array = _line_point(objData, objSubway, objLoop, fltArcS, objFirst.intDir, fltFrom, 0.0)
	return [arrDoor[0], arrDoor[1]]


## The point fltR metres from the junction along the line, fltLat to its side: [local position, the way
## outward along the line].
static func _line_point(objData: CityCellData, objSubway: CitySubway, objLoop: CitySubway.Loop, fltArcS: float, intDir: int, fltR: float, fltLat: float) -> Array:
	var arrAt: Array = objSubway.path_at(objLoop, fltArcS + float(intDir) * fltR)
	var vc2Pos: Vector2 = arrAt[0]
	var vc2Tan: Vector2 = arrAt[2]
	var vc2Local: Vector2 = Vector2(objLoop.fltCx + vc2Pos.x - objData.fltOriginX, objLoop.fltCz + vc2Pos.y - objData.fltOriginZ) + Vector2(-vc2Tan.y, vc2Tan.x) * fltLat
	return [vc2Local, vc2Tan * float(intDir)]


## A round concourse room: a floor (a lighter ring round a darker middle), a ceiling with a ring of lights, and walls with a doorway where each of
## arrDoors ([a point inside, the way it runs] pairs) leaves.
static func _hub(vc2S: Vector2, fltR: float, fltFloor: float, fltCeiling: float, arrDoors: Array, colSign: Color,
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
		_floor_piece(PackedVector2Array([vc2O0, vc2O1, vc2I1, vc2I0]), fltFloor, COL_PLATFORM, objB, objCol)
		_floor_piece(PackedVector2Array([vc2I0, vc2I1, vc2S]), fltFloor, COL_FLOOR, objB, objCol)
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


## A flat floor piece (a convex polygon), as drawn and as collision.
static func _floor_piece(pckPoly: PackedVector2Array, fltY: float, colFloor: Color, objB: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	for intI: int in range(1, pckPoly.size() - 1):
		var vc3A: Vector3 = Vector3(pckPoly[0].x, fltY, pckPoly[0].y)
		var vc3B: Vector3 = Vector3(pckPoly[intI].x, fltY, pckPoly[intI].y)
		var vc3C: Vector3 = Vector3(pckPoly[intI + 1].x, fltY, pckPoly[intI + 1].y)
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
		# The lintel hangs a little below the corridor's roof, so no slit shows between them.
		arrPieces.append([float(arrD[0]), float(arrD[1]), fltFloor + FLT_STAIR_HEADROOM - 0.02, fltCeiling])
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
	# The stair: steeply down under the drains, then more gently to the foot, then level into the hub.
	var arrPts: Array[Vector3] = _entrance_path(objE, vc2Top, vc2S, fltHubR, fltFloor, objSample)
	var vc2Hub: Vector2 = vc2S + vc2Door * _door_reach(fltHubR)
	var bolTurn: bool = _turns_in(vc2Door, vc2Foot, vc2S)
	# The level part sits a little low, so its floor doesn't flicker against the room's.
	var vc3Low: Vector3 = Vector3(0.0, FLT_FLOOR_UNDER, 0.0)
	arrPts[arrPts.size() - 1] -= vc3Low
	if bolTurn:
		# Turned in further round: out to a point opposite the doorway, then straight in.
		var vc2Turn: Vector2 = vc2S + vc2Door * (fltHubR + 4.0)
		arrPts.append(Vector3(vc2Turn.x, fltFloor, vc2Turn.y) - vc3Low)
	arrPts.append(Vector3(vc2Hub.x, fltFloor, vc2Hub.y) - vc3Low)
	_bent_tube(arrPts, vc2Door, fltHalf, fltHead, objB, objCol, Vector3(vc2S.x, vc2S.y, fltHubR))


## An entrance's stair, local points: the top, where it has got under the drains, and the foot at the
## concourse's floor beside the hub.
static func _entrance_path(objE: CitySubway.Entrance, vc2Top: Vector2, vc2S: Vector2, fltHubR: float, fltFloor: float,
		objSample: CityMeshBuilder) -> Array[Vector3]:
	var fltAlongS: float = (vc2Top - vc2S).dot(objE.vc2Along)
	var vc2Foot: Vector2 = vc2Top - objE.vc2Along * maxf(fltAlongS - FLT_STAIR_FOOT, fltHubR + 3.0 if fltHubR > FLT_HUB_RADIUS else 6.0)
	var vc3T: Vector3 = Vector3(vc2Top.x, objSample.ground_at(vc2Top.x, vc2Top.y) + 0.15, vc2Top.y)
	var arrOut: Array[Vector3] = [vc3T]
	# Only where there is room for the rest of the way down to be no steeper than the first.
	var fltDeepRun: float = FLT_ENTRANCE_DEEP / CitySubway.FLT_ENTRANCE_SLOPE
	var fltLeft: float = vc2Top.distance_to(vc2Foot) - fltDeepRun
	var fltDeepY: float = vc3T.y - FLT_ENTRANCE_DEEP
	if fltLeft > (fltDeepY - fltFloor) / CitySubway.FLT_ENTRANCE_SLOPE:
		var vc2Deep: Vector2 = vc2Top.move_toward(vc2Foot, fltDeepRun)
		arrOut.append(Vector3(vc2Deep.x, fltDeepY, vc2Deep.y))
	arrOut.append(Vector3(vc2Foot.x, fltFloor, vc2Foot.y))
	return arrOut


## Tubes through arrPts (stairs where one slopes), mitred where they bend so the walls
## meet with no gap and neither pokes into the other. The far end is cut square to vc2Door, the
## way out of the room it runs into, so both walls reach that room's wall.
static func _bent_tube(arrPts: Array[Vector3], vc2Door: Vector2, fltHalf: float, fltHead: float, objB: CityMeshBuilder, objCol: CityMeshBuilder,
		vc3Round: Vector3) -> void:
	var arrNormals: Array[Vector2] = []
	for intI: int in range(arrPts.size() - 1):
		var vc2T: Vector2 = Vector2(arrPts[intI + 1].x - arrPts[intI].x, arrPts[intI + 1].z - arrPts[intI].z).normalized()
		arrNormals.append(Vector2(-vc2T.y, vc2T.x))
	var arrSides: Array[Vector2] = [arrNormals[0] * fltHalf]
	for intI: int in range(1, arrNormals.size()):
		var vc2M: Vector2 = (arrNormals[intI - 1] + arrNormals[intI]).normalized()
		arrSides.append(vc2M * fltHalf / maxf(vc2M.dot(arrNormals[intI]), 0.35))
	var vc2Last: Vector2 = arrNormals[arrNormals.size() - 1]
	# The last piece runs in towards the middle, so it goes against vc2Door.
	var vc2End: Vector2 = Vector2(vc2Door.y, -vc2Door.x)
	arrSides.append(vc2End * fltHalf / maxf(vc2End.dot(vc2Last), 0.5))
	for intI: int in range(arrPts.size() - 1):
		_tube(arrPts[intI], arrPts[intI + 1], fltHalf, fltHead, absf(arrPts[intI + 1].y - arrPts[intI].y) > 0.2, objB, objCol, arrSides[intI], arrSides[intI + 1],
			Vector3.ZERO, vc3Round if intI == arrPts.size() - 2 else Vector3.ZERO)


## A rectangular tube from vc3A to vc3B (floor centre line), fltHalf wide each side and fltHead
## high above the floor, faces inside. Sloped tubes get steps and a handrail light. vc2SideA and
## vc2SideB, if given, are the half-width offsets at the ends (for a mitred bend).
static func _tube(vc3A: Vector3, vc3B: Vector3, fltHalf: float, fltHead: float, bolStairs: bool, objB: CityMeshBuilder, objCol: CityMeshBuilder,
		vc2SideA: Vector2 = Vector2.ZERO, vc2SideB: Vector2 = Vector2.ZERO, vc3RoundA: Vector3 = Vector3.ZERO,
		vc3RoundB: Vector3 = Vector3.ZERO) -> void:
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
	# Where the walls and ceiling end: at a room's wall, so nothing sticks into the room.
	var vc3PL: Vector3 = _to_room_wall(vc3B - vc3SB, vc3A - vc3SA, vc3RoundA)
	var vc3PR: Vector3 = _to_room_wall(vc3B + vc3SB, vc3A + vc3SA, vc3RoundA)
	var vc3QL: Vector3 = _to_room_wall(vc3A - vc3SA, vc3B - vc3SB, vc3RoundB)
	var vc3QR: Vector3 = _to_room_wall(vc3A + vc3SA, vc3B + vc3SB, vc3RoundB)
	var vc3CA: Vector3 = (vc3PL + vc3PR) * 0.5
	var vc3CB: Vector3 = (vc3QL + vc3QR) * 0.5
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
		objB.quad_out(vc3CA + vc3Up * 0.99 - vc3W, vc3CA + vc3Up * 0.99 + vc3W, vc3CB + vc3Up * 0.99 + vc3W, vc3CB + vc3Up * 0.99 - vc3W, Vector3.DOWN, COL_LIGHT)
	else:
		objB.quad_out(vc3A - vc3SA, vc3A + vc3SA, vc3B + vc3SB, vc3B - vc3SB, Vector3.UP, COL_FLOOR)
		objCol.quad_out(vc3A - vc3SA, vc3A + vc3SA, vc3B + vc3SB, vc3B - vc3SB, Vector3.UP, COL_FLOOR)
		var vc3W2: Vector3 = vc3S * 0.12
		objB.quad_out(vc3CA + vc3Up * 0.99 - vc3W2, vc3CA + vc3Up * 0.99 + vc3W2, vc3CB + vc3Up * 0.99 + vc3W2, vc3CB + vc3Up * 0.99 - vc3W2, Vector3.DOWN, COL_LIGHT)
	objB.quad_out(vc3PL + vc3Up, vc3PR + vc3Up, vc3QR + vc3Up, vc3QL + vc3Up, Vector3.DOWN, COL_CEILING)
	objB.quad_out(vc3PL + vc3Up, vc3PR + vc3Up, vc3QR + vc3Up, vc3QL + vc3Up, Vector3.UP, COL_CEILING)
	objB.quad_out(vc3A - vc3SA, vc3A + vc3SA, vc3B + vc3SB, vc3B - vc3SB, Vector3.DOWN, COL_FLOOR)
	# Walls reach a little under the floor, so no crack shows along its edges. They stop at a room's wall.
	var vc3Skirt: Vector3 = Vector3(0.0, FLT_WALL_SKIRT, 0.0)
	for fltSide: float in [-1.0, 1.0]:
		var vc3P: Vector3 = vc3PR if fltSide > 0.0 else vc3PL
		var vc3Q: Vector3 = vc3QR if fltSide > 0.0 else vc3QL
		var vc3In: Vector3 = -vc3S * fltSide
		objB.quad_out(vc3P - vc3Skirt, vc3Q - vc3Skirt, vc3Q + vc3Up, vc3P + vc3Up, vc3In, COL_WALL)
		objB.quad_out(vc3P - vc3Skirt, vc3Q - vc3Skirt, vc3Q + vc3Up, vc3P + vc3Up, -vc3In, COL_WALL)
		objCol.quad_out(vc3P - vc3Skirt, vc3Q - vc3Skirt, vc3Q + vc3Up, vc3P + vc3Up, vc3In, COL_WALL)


# ---------------------------------------------------------------- platform stairs

## The stair from the concourse down to a platform, following the loop's path (see
## CitySubway.Access), from the far end of its landing. Its side walls reach the hall's roof, and where
## it is still above that roof it has a roof of its own.
static func _stairs(objData: CityCellData, objLoop: CitySubway.Loop, intRing: int, objAccess: CitySubway.Access, objB: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var objSubway: CitySubway = CityGen.objLayout.objSubway
	var fltArcS: float = objLoop.pckArc[objLoop.pckStationAt[intRing]]
	var fltHalf: float = CitySubway.FLT_PLATFORM_STAIR_WIDTH * 0.5
	var intBands: int = maxi(2, ceili(objAccess.fltRun / 1.0))
	var fltStep: float = objAccess.fltRun / float(intBands)
	var arrPrev: Array = _stair_frame(objData, objSubway, objLoop, fltArcS, objAccess, objAccess.fltStart)
	var vc3Skirt: Vector3 = Vector3(0.0, FLT_WALL_SKIRT, 0.0)
	for intK: int in range(intBands):
		var arrNext: Array = _stair_frame(objData, objSubway, objLoop, fltArcS, objAccess, objAccess.fltStart + fltStep * float(intK + 1))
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
		objB.quad_out(vc3L0, vc3R0, vc3R1, vc3L1, Vector3.UP, colFloor)
		objB.quad_out(vc3L0, vc3R0, vc3R1, vc3L1, Vector3.DOWN, COL_FLOOR) # Seen from below too.
		objCol.quad_out(vc3L0, vc3R0, vc3R1, vc3L1, Vector3.UP, colFloor)
		var fltTop0: float = maxf(fltY0 + FLT_STAIR_HEADROOM, objAccess.fltCeilingY)
		var fltTop1: float = maxf(fltY1 + FLT_STAIR_HEADROOM, objAccess.fltCeilingY)
		var vc3In: Vector3 = Vector3(vc2N0.x, 0.0, vc2N0.y)
		var vc3TL0: Vector3 = Vector3(vc3L0.x, fltTop0, vc3L0.z)
		var vc3TL1: Vector3 = Vector3(vc3L1.x, fltTop1, vc3L1.z)
		var vc3TR0: Vector3 = Vector3(vc3R0.x, fltTop0, vc3R0.z)
		var vc3TR1: Vector3 = Vector3(vc3R1.x, fltTop1, vc3R1.z)
		for objW: CityMeshBuilder in [objB, objCol]:
			objW.quad_out(vc3L0 - vc3Skirt, vc3L1 - vc3Skirt, vc3TL1, vc3TL0, vc3In, COL_WALL)
			objW.quad_out(vc3R0 - vc3Skirt, vc3R1 - vc3Skirt, vc3TR1, vc3TR0, -vc3In, COL_WALL)
		objB.quad_out(vc3L0 - vc3Skirt, vc3L1 - vc3Skirt, vc3TL1, vc3TL0, -vc3In, COL_WALL)
		objB.quad_out(vc3R0 - vc3Skirt, vc3R1 - vc3Skirt, vc3TR1, vc3TR0, vc3In, COL_WALL)
		if (fltY0 + fltY1) * 0.5 + FLT_STAIR_HEADROOM > objAccess.fltCeilingY:
			var vc3Up: Vector3 = Vector3(0.0, FLT_STAIR_HEADROOM, 0.0)
			objB.quad_out(vc3L0 + vc3Up, vc3R0 + vc3Up, vc3R1 + vc3Up, vc3L1 + vc3Up, Vector3.DOWN, COL_CEILING)
			objB.quad_out(vc3L0 + vc3Up, vc3R0 + vc3Up, vc3R1 + vc3Up, vc3L1 + vc3Up, Vector3.UP, COL_CEILING)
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
