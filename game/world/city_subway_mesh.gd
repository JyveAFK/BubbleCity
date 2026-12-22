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
const FLT_HOUSE_WIDTH: float = 4.0
const FLT_HOUSE_HEIGHT: float = 3.6
## The stair's foot is this far from the junction along the road.
const FLT_STAIR_FOOT: float = 14.0


## One cross-section of a path (local metres).
class Frame:
	extends RefCounted
	var vc2C: Vector2
	var vc2N: Vector2
	var fltY: float = 0.0
	var fltHalf: float = 4.5
	var fltHeight: float = 6.0
	var bolHall: bool = false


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
	objF.fltHalf = CitySubway.FLT_HALL_WIDTH * 0.5 if objF.bolHall else CitySubway.FLT_TUNNEL_WIDTH * 0.5
	objF.fltHeight = CitySubway.FLT_HALL_HEIGHT if objF.bolHall else CitySubway.FLT_TUNNEL_HEIGHT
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
		_segment(objF0, objF1, objLoop.colour(), false, objB, objCol)


static func _p(vc2C: Vector2, vc2N: Vector2, fltOffset: float, fltY: float) -> Vector3:
	return Vector3(vc2C.x + vc2N.x * fltOffset, fltY, vc2C.y + vc2N.y * fltOffset)


static func _segment(objF0: Frame, objF1: Frame, colLine: Color, bolOpenTop: bool, objB: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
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
	if not bolOpenTop:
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
	var fltTrack: float = FLT_TRACK_HALL if objF0.bolHall else FLT_TRACK_TUNNEL
	var fltTrack1: float = FLT_TRACK_HALL if objF1.bolHall else FLT_TRACK_TUNNEL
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
		# The island platform between the tracks, with its edge lines.
		var vc3P0: Vector3 = _p(objF0.vc2C, objF0.vc2N, 0.0, fltY0 + FLT_PLATFORM_HEIGHT * 0.5)
		var vc3P1: Vector3 = _p(objF1.vc2C, objF1.vc2N, 0.0, fltY1 + FLT_PLATFORM_HEIGHT * 0.5)
		objB.box((vc3P0 + vc3P1) * 0.5, (vc3P1 - vc3P0) * 0.5, Vector3(0.0, FLT_PLATFORM_HEIGHT * 0.5, 0.0),
			Vector3(objF0.vc2N.x, 0.0, objF0.vc2N.y) * FLT_PLATFORM_HALF, COL_PLATFORM)
		for fltSide: float in [-1.0, 1.0]:
			var vc3E0: Vector3 = _p(objF0.vc2C, objF0.vc2N, fltSide * (FLT_PLATFORM_HALF - 0.4), fltY0 + FLT_PLATFORM_HEIGHT + 0.02)
			var vc3E1: Vector3 = _p(objF1.vc2C, objF1.vc2N, fltSide * (FLT_PLATFORM_HALF - 0.4), fltY1 + FLT_PLATFORM_HEIGHT + 0.02)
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
	# The stairs lead down to a foot beside each road; the hub's wall is left open facing them.
	var arrDirs: Array[Vector2] = []
	for objE: CitySubway.Entrance in objStation.arrEntrances:
		arrDirs.append(-objE.vc2Along)
	_hub(vc2S, fltFloor, fltCeiling, arrDirs, colSign, objB, objCol)
	for objE: CitySubway.Entrance in objStation.arrEntrances:
		_entrance(objData, objStation, objE, vc2S, fltFloor, colSign, objB, objCol, objSample)


## The concourse: a floor (a lighter ring round a darker middle), a ceiling with lights, and walls except where a stair's corridor comes in.
static func _hub(vc2S: Vector2, fltFloor: float, fltCeiling: float, arrOpenDirs: Array[Vector2], colSign: Color,
		objB: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var intSides: int = INT_HUB_SIDES
	var fltR: float = FLT_HUB_RADIUS
	var fltInner: float = FLT_HUB_RADIUS * 0.6
	for intI: int in range(intSides):
		var fltA0: float = TAU * float(intI) / float(intSides)
		var fltA1: float = TAU * float(intI + 1) / float(intSides)
		var vc2D0: Vector2 = Vector2(cos(fltA0), sin(fltA0))
		var vc2D1: Vector2 = Vector2(cos(fltA1), sin(fltA1))
		var vc3O0: Vector3 = Vector3(vc2S.x + vc2D0.x * fltR, fltFloor, vc2S.y + vc2D0.y * fltR)
		var vc3O1: Vector3 = Vector3(vc2S.x + vc2D1.x * fltR, fltFloor, vc2S.y + vc2D1.y * fltR)
		var vc3I0: Vector3 = Vector3(vc2S.x + vc2D0.x * fltInner, fltFloor, vc2S.y + vc2D0.y * fltInner)
		var vc3I1: Vector3 = Vector3(vc2S.x + vc2D1.x * fltInner, fltFloor, vc2S.y + vc2D1.y * fltInner)
		objB.quad_out(vc3O0, vc3O1, vc3I1, vc3I0, Vector3.UP, COL_PLATFORM)
		objCol.quad_out(vc3O0, vc3O1, vc3I1, vc3I0, Vector3.UP, COL_PLATFORM)
		var vc3Mid: Vector3 = Vector3(vc2S.x, fltFloor, vc2S.y)
		objB.tri_out(vc3I0, vc3I1, vc3Mid, Vector3.UP, COL_FLOOR)
		objCol.tri_out(vc3I0, vc3I1, vc3Mid, Vector3.UP, COL_FLOOR)
		var vc3T0: Vector3 = Vector3(vc3O0.x, fltCeiling, vc3O0.z)
		var vc3T1: Vector3 = Vector3(vc3O1.x, fltCeiling, vc3O1.z)
		var vc3C: Vector3 = Vector3(vc2S.x, fltCeiling, vc2S.y)
		objB.tri_out(vc3T0, vc3T1, vc3C, Vector3.DOWN, COL_CEILING)
		# A wall piece unless a stair comes in through this side.
		var vc2Mid: Vector2 = (vc2D0 + vc2D1).normalized()
		var bolOpen: bool = false
		for vc2Open: Vector2 in arrOpenDirs:
			if vc2Open.dot(vc2Mid) > cos(deg_to_rad(19.0)):
				bolOpen = true
		if not bolOpen:
			objB.quad_out(vc3O0, vc3O1, vc3T1, vc3T0, -Vector3(vc2Mid.x, 0.0, vc2Mid.y), COL_WALL)
			objCol.quad_out(vc3O0, vc3O1, vc3T1, vc3T0, -Vector3(vc2Mid.x, 0.0, vc2Mid.y), COL_WALL)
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


## One entrance: the building on the pavement, the stair running down parallel to the road and
## the level corridor from its foot into the hub.
static func _entrance(objData: CityCellData, objStation: CitySubway.Station, objE: CitySubway.Entrance, vc2S: Vector2, fltFloor: float,
		colSign: Color, objB: CityMeshBuilder, objCol: CityMeshBuilder, objSample: CityMeshBuilder) -> void:
	var vc2Top: Vector2 = Vector2(objE.fltX - objData.fltOriginX, objE.fltZ - objData.fltOriginZ)
	var vc2Down: Vector2 = -objE.vc2Along
	var vc2Side: Vector2 = Vector2(-vc2Down.y, vc2Down.x)
	var fltTopY: float = objSample.ground_at(vc2Top.x, vc2Top.y)
	# The stair's foot, level with the concourse floor, beside the hub.
	var fltRun: float = FLT_STAIR_FOOT
	var fltAlongFromS: float = (vc2Top - vc2S).dot(objE.vc2Along)
	var vc2Foot: Vector2 = vc2Top + vc2Down * maxf(fltAlongFromS - fltRun, 6.0)
	var fltWidth: float = CitySubway.FLT_STAIR_WIDTH
	var fltHalf: float = fltWidth * 0.5
	var fltHead: float = FLT_STAIR_HEADROOM
	# The building above: a plain box with a lit door and a sign on the road side.
	var vc2Centre: Vector2 = vc2Top - vc2Down * (FLT_HOUSE_LENGTH * 0.5 - 1.0)
	var fltBase: float = fltTopY - 0.2
	var vc3Centre: Vector3 = Vector3(vc2Centre.x, fltBase + FLT_HOUSE_HEIGHT * 0.5, vc2Centre.y)
	objB.box(vc3Centre, Vector3(vc2Down.x, 0.0, vc2Down.y) * FLT_HOUSE_LENGTH * 0.5, Vector3(0.0, FLT_HOUSE_HEIGHT * 0.5, 0.0),
		Vector3(vc2Side.x, 0.0, vc2Side.y) * FLT_HOUSE_WIDTH * 0.5, COL_HOUSE)
	objCol.box(vc3Centre, Vector3(vc2Down.x, 0.0, vc2Down.y) * FLT_HOUSE_LENGTH * 0.5, Vector3(0.0, FLT_HOUSE_HEIGHT * 0.5, 0.0),
		Vector3(vc2Side.x, 0.0, vc2Side.y) * FLT_HOUSE_WIDTH * 0.5, COL_HOUSE)
	objB.box(vc3Centre + Vector3(0.0, FLT_HOUSE_HEIGHT * 0.5 + 0.15, 0.0), Vector3(vc2Down.x, 0.0, vc2Down.y) * (FLT_HOUSE_LENGTH * 0.5 + 0.3),
		Vector3(0.0, 0.15, 0.0), Vector3(vc2Side.x, 0.0, vc2Side.y) * (FLT_HOUSE_WIDTH * 0.5 + 0.3), COL_ROOF)
	# The sign on the road side, and a lit door panel just clear of the wall.
	var vc2Face: Vector2 = objE.vc2Face
	var vc3Out: Vector3 = Vector3(vc2Face.x, 0.0, vc2Face.y)
	var vc3Sign: Vector3 = Vector3(vc2Centre.x + vc2Face.x * (FLT_HOUSE_WIDTH * 0.5 + 0.12), fltBase + FLT_HOUSE_HEIGHT - 0.6, vc2Centre.y + vc2Face.y * (FLT_HOUSE_WIDTH * 0.5 + 0.12))
	objB.box(vc3Sign, Vector3(vc2Down.x, 0.0, vc2Down.y) * 2.0, Vector3(0.0, 0.4, 0.0), vc3Out * 0.1,
		Color(colSign.r, colSign.g, colSign.b, 3.5))
	var vc2DoorC: Vector2 = vc2Centre + vc2Face * (FLT_HOUSE_WIDTH * 0.5 + 0.03)
	var vc3D0: Vector3 = Vector3(vc2DoorC.x - vc2Down.x * fltHalf, fltBase + 0.1, vc2DoorC.y - vc2Down.y * fltHalf)
	var vc3D1: Vector3 = Vector3(vc2DoorC.x + vc2Down.x * fltHalf, fltBase + 0.1, vc2DoorC.y + vc2Down.y * fltHalf)
	objB.quad_out(vc3D0, vc3D1, vc3D1 + Vector3(0.0, 2.4, 0.0), vc3D0 + Vector3(0.0, 2.4, 0.0), vc3Out, COL_DOOR)
	# The stair: a sloped tube from the street down to the foot, then level into the hub.
	var vc3T: Vector3 = Vector3(vc2Top.x, fltTopY, vc2Top.y)
	var vc3F: Vector3 = Vector3(vc2Foot.x, fltFloor, vc2Foot.y)
	_tube(vc3T, vc3F, fltHalf, fltHead, true, objB, objCol)
	var vc2Way: Vector2 = (vc2S - vc2Foot).normalized()
	var vc3H: Vector3 = Vector3(vc2S.x - vc2Way.x * FLT_HUB_RADIUS * 0.9, fltFloor, vc2S.y - vc2Way.y * FLT_HUB_RADIUS * 0.9)
	_tube(vc3F, vc3H, fltHalf, fltHead, false, objB, objCol)


## A rectangular tube from vc3A to vc3B (floor centre line), fltHalf wide each side and fltHead
## high above the floor, faces inside. Sloped tubes get steps and a handrail light.
static func _tube(vc3A: Vector3, vc3B: Vector3, fltHalf: float, fltHead: float, bolStairs: bool, objB: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var vc3D: Vector3 = vc3B - vc3A
	var vc2Flat: Vector2 = Vector2(vc3D.x, vc3D.z)
	if vc2Flat.length() < 0.5:
		return
	var vc2T: Vector2 = vc2Flat.normalized()
	var vc3S: Vector3 = Vector3(-vc2T.y, 0.0, vc2T.x) * fltHalf
	var vc3Up: Vector3 = Vector3(0.0, fltHead, 0.0)
	# Floor: steps when sloped.
	if bolStairs:
		# A sloped floor in bands (a placeholder for steps), a lit strip down the ceiling.
		var intBands: int = clampi(int(vc2Flat.length() / 0.6), 4, 120)
		for intK: int in range(intBands):
			var vc3P0: Vector3 = vc3A + vc3D * (float(intK) / float(intBands))
			var vc3P1: Vector3 = vc3A + vc3D * (float(intK + 1) / float(intBands))
			objB.quad_out(vc3P0 - vc3S, vc3P0 + vc3S, vc3P1 + vc3S, vc3P1 - vc3S, Vector3.UP, COL_STAIR if intK % 2 == 0 else COL_FLOOR)
		objCol.quad_out(vc3A - vc3S, vc3A + vc3S, vc3B + vc3S, vc3B - vc3S, Vector3.UP, COL_STAIR)
		var vc3W: Vector3 = vc3S * 0.12
		objB.quad_out(vc3A + vc3Up - vc3W, vc3A + vc3Up + vc3W, vc3B + vc3Up + vc3W, vc3B + vc3Up - vc3W, Vector3.DOWN, COL_LIGHT)
	else:
		objB.quad_out(vc3A - vc3S, vc3A + vc3S, vc3B + vc3S, vc3B - vc3S, Vector3.UP, COL_FLOOR)
		objCol.quad_out(vc3A - vc3S, vc3A + vc3S, vc3B + vc3S, vc3B - vc3S, Vector3.UP, COL_FLOOR)
		var vc3W2: Vector3 = vc3S * 0.12
		objB.quad_out(vc3A + vc3Up - vc3W2, vc3A + vc3Up + vc3W2, vc3B + vc3Up + vc3W2, vc3B + vc3Up - vc3W2, Vector3.DOWN, COL_LIGHT)
	objB.quad_out(vc3A + vc3Up - vc3S, vc3A + vc3Up + vc3S, vc3B + vc3Up + vc3S, vc3B + vc3Up - vc3S, Vector3.DOWN, COL_CEILING)
	objB.quad_out(vc3A - vc3S, vc3B - vc3S, vc3B - vc3S + vc3Up, vc3A - vc3S + vc3Up, vc3S, COL_WALL)
	objB.quad_out(vc3A + vc3S, vc3B + vc3S, vc3B + vc3S + vc3Up, vc3A + vc3S + vc3Up, -vc3S, COL_WALL)
	objCol.quad_out(vc3A - vc3S, vc3B - vc3S, vc3B - vc3S + vc3Up, vc3A - vc3S + vc3Up, vc3S, COL_WALL)
	objCol.quad_out(vc3A + vc3S, vc3B + vc3S, vc3B + vc3S + vc3Up, vc3A + vc3S + vc3Up, -vc3S, COL_WALL)
