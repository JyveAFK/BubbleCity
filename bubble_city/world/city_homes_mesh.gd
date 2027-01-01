class_name CityHomesMesh
extends RefCounted
## Builds the houses of the two home styles in their yards (CityHomes has where everything goes), on a worker
## thread, in place of CityBuildings for LotType.HOUSE lots:
## - suburb: a single storey with a garage wing towards the street, a hip, gable or flat roof, a driveway, a path, a mailbox
##   and now and then a pool or a fenced back yard;
## - Keys: a small wooden home on stilts under a metal roof, with a porch, stairs and room for the car below.
## The walls are tinted by whoever lives there, as other buildings are.

const Y_YARD: float = CityBlockout.Y_SLAB + 0.05
const Y_PATH: float = CityBlockout.Y_SLAB + 0.08
const Y_DRIVE: float = CityBlockout.Y_SLAB + 0.11
## The driveway crosses the pavement to just short of the kerb, metres.
const FLT_KERB_GAP: float = 0.4
const FLT_WALL: float = 2.9
const FLT_KEYS_WALL: float = 2.55
## The floor of a Keys home over its yard, metres.
const FLT_STILTS: float = 2.55
const FLT_EAVE: float = 0.6
const FLT_SOFFIT: float = 0.16
const FLT_PITCH: float = 0.36
const FLT_KEYS_PITCH: float = 0.42
const FLT_RAIL: float = 0.95
const FLT_STAIR_RUN: float = 3.6
const INT_STEPS: int = 10
## Share of windows lit.
const FLT_LIT: float = 0.55

const ARR_WALLS: Array[Color] = [Color(0.62, 0.55, 0.43, 0.0), Color(0.64, 0.45, 0.42, 0.0), Color(0.42, 0.58, 0.5, 0.0), Color(0.42, 0.53, 0.63, 0.0),
	Color(0.66, 0.5, 0.34, 0.0), Color(0.62, 0.62, 0.6, 0.0), Color(0.64, 0.6, 0.38, 0.0)]
const ARR_ROOFS: Array[Color] = [Color(0.38, 0.17, 0.11, 0.0), Color(0.3, 0.2, 0.15, 0.0), Color(0.45, 0.44, 0.42, 0.0), Color(0.2, 0.21, 0.23, 0.0)]
const ARR_KEYS_WALLS: Array[Color] = [Color(0.36, 0.6, 0.6, 0.0), Color(0.68, 0.6, 0.34, 0.0), Color(0.68, 0.42, 0.38, 0.0), Color(0.62, 0.64, 0.62, 0.0),
	Color(0.4, 0.5, 0.68, 0.0), Color(0.46, 0.62, 0.42, 0.0)]
const ARR_KEYS_ROOFS: Array[Color] = [Color(0.5, 0.52, 0.54, 0.0), Color(0.42, 0.48, 0.5, 0.0), Color(0.5, 0.24, 0.18, 0.0)]
const ARR_DOORS: Array[Color] = [Color(0.45, 0.1, 0.08, 0.0), Color(0.08, 0.25, 0.4, 0.0), Color(0.1, 0.32, 0.22, 0.0), Color(0.36, 0.22, 0.12, 0.0)]
const COL_TRIM: Color = Color(0.62, 0.62, 0.6, 0.0)
const COL_TIMBER: Color = Color(0.36, 0.28, 0.2, 0.0)
const COL_DECK: Color = Color(0.42, 0.33, 0.24, 0.0)
const COL_DRIVE: Color = Color(0.36, 0.36, 0.36, 0.0)
const COL_PATH: Color = Color(0.42, 0.4, 0.36, 0.0)
## Crushed shell and sand, round the Keys homes.
const COL_SAND: Color = Color(0.42, 0.39, 0.3, 0.0)
const COL_SHELL: Color = Color(0.55, 0.53, 0.47, 0.0)
const COL_POOL: Color = Color(0.08, 0.5, 0.62, 0.35)
const COL_POOL_RIM: Color = Color(0.5, 0.48, 0.44, 0.0)
const COL_FENCE: Color = Color(0.4, 0.31, 0.22, 0.0)


static func build(objData: CityCellData, objLot: CityCellData.Lot, objSlabs: CityMeshBuilder, objLow: CityMeshBuilder, objFine: CityMeshBuilder,
		objCol: CityMeshBuilder) -> void:
	var objHome: CityHomes.Home = CityHomes.home(objData, objLot)
	if objHome == null:
		return
	_yard(objHome, objSlabs)
	_fence(objHome, objFine, objCol)
	# The floor is level with the highest ground under the house; the walls and posts go down to the lowest.
	var fltLow: float = INF
	var fltHigh: float = -INF
	for vc2P: Vector2 in objHome.outline():
		var fltG: float = objLow.ground_at(vc2P.x, vc2P.y)
		fltLow = minf(fltLow, fltG)
		fltHigh = maxf(fltHigh, fltG)
	for objB: CityMeshBuilder in [objLow, objFine, objCol]:
		if objB.bolTerrain:
			objB.fltPad = fltHigh
	var fltFoot: float = fltLow - fltHigh - 0.2
	if objHome.bolKeys:
		_keys_home(objHome, objLot, fltFoot, objLow, objFine, objCol)
	else:
		_suburb_house(objHome, objLot, fltFoot, objLow, objFine, objCol)
	for objB: CityMeshBuilder in [objLow, objFine, objCol]:
		objB.set_people(CityPeople.Kind.HUMAN)
		objB.clear_pad()


# ---------------------------------------------------------------- the ground

static func _yard(objHome: CityHomes.Home, objSlabs: CityMeshBuilder) -> void:
	objSlabs.flat(objHome.pckLot, Y_YARD, COL_SAND if objHome.bolKeys and objHome.roll(28) < 0.4 else CityBlockout.COL_LOTS[CityCellData.LotType.HOUSE])
	var fltIn: float = objHome.fltFront + (CityHomes.FLT_PORCH + 3.2 if objHome.bolKeys else 0.0)
	var fltOut: float = FLT_KERB_GAP - CityGen.objLayout.resSettings.fltPavementWidth
	var vc2Drive: Vector2 = objHome.drive()
	if vc2Drive != Vector2.ZERO:
		objSlabs.flat(objHome.area(vc2Drive.x, vc2Drive.y, fltOut, fltIn), Y_DRIVE, COL_SHELL if objHome.bolKeys else COL_DRIVE)
	# The path runs from the address at the pavement to the door, or to the foot of the stairs.
	var fltTo: float = objHome.fltFront + CityHomes.FLT_WING
	if objHome.bolKeys:
		fltTo = objHome.fltFront - FLT_STAIR_RUN
	objSlabs.flat(CityGeom.ribbon(objHome.vc2Door, objHome.spot(objHome.fltEntry, fltTo), 1.1), Y_PATH, COL_SHELL if objHome.bolKeys else COL_PATH)
	var rctPool: Rect2 = objHome.rctPool
	if rctPool.size.x > 0.0:
		var rctRim: Rect2 = rctPool.grow(0.6)
		objSlabs.flat(objHome.area(rctRim.position.x, rctRim.end.x, rctRim.position.y, rctRim.end.y), Y_PATH, COL_POOL_RIM)
		objSlabs.flat(objHome.area(rctPool.position.x, rctPool.end.x, rctPool.position.y, rctPool.end.y), Y_DRIVE, COL_POOL)


## Along one side of the back yard and across the back: the neighbours' fences do the rest.
static func _fence(objHome: CityHomes.Home, objFine: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	if not objHome.bolFence or objHome.bolKeys:
		return
	var fltFrom: float = objHome.fltFront + CityHomes.FLT_WING + 1.0
	for intI: int in range(objHome.pckLot.size()):
		var vc2A: Vector2 = objHome.pckLot[intI]
		var vc2B: Vector2 = objHome.pckLot[(intI + 1) % objHome.pckLot.size()]
		var vc2Out: Vector2 = Vector2(vc2B.y - vc2A.y, vc2A.x - vc2B.x).normalized()
		if vc2Out.dot(objHome.vc2Along) < 0.6 and vc2Out.dot(objHome.vc2Back) < 0.6:
			continue
		# Only the part of it beside or behind the house.
		var fltZa: float = (vc2A - objHome.vc2Door).dot(objHome.vc2Back)
		var fltZb: float = (vc2B - objHome.vc2Door).dot(objHome.vc2Back)
		if maxf(fltZa, fltZb) < fltFrom + 1.0:
			continue
		var vc2P: Vector2 = vc2A if fltZa >= fltFrom else vc2A.lerp(vc2B, (fltFrom - fltZa) / (fltZb - fltZa))
		var vc2Q: Vector2 = vc2B if fltZb >= fltFrom else vc2B.lerp(vc2A, (fltFrom - fltZb) / (fltZa - fltZb))
		objFine.intPart = CityMeshBuilder.Part.PLAIN
		objFine.wall(vc2P, vc2Q, 0.0, 0.0, 1.8, 0.09, COL_FENCE.lightened(0.15 * objHome.roll(20)))
		objCol.wall(vc2P, vc2Q, 0.0, 0.0, 1.8, 0.09, Color.WHITE)


# ---------------------------------------------------------------- parts

static func _at(objHome: CityHomes.Home, fltX: float, fltY: float, fltZ: float) -> Vector3:
	var vc2P: Vector2 = objHome.spot(fltX, fltZ)
	return Vector3(vc2P.x, fltY, vc2P.y)


## A direction in the yard's frame, turned to the district's.
static func _way(objHome: CityHomes.Home, fltX: float, fltY: float, fltZ: float) -> Vector3:
	var vc2W: Vector2 = objHome.vc2Along * fltX + objHome.vc2Back * fltZ
	return Vector3(vc2W.x, fltY, vc2W.y)


static func _box(objHome: CityHomes.Home, objOut: CityMeshBuilder, vc3At: Vector3, vc3Size: Vector3, colIn: Color) -> void:
	var basAt: Basis = Basis(_way(objHome, 1.0, 0.0, 0.0), Vector3.UP, _way(objHome, 0.0, 0.0, 1.0))
	objOut.box_xf(Transform3D(basAt, _at(objHome, vc3At.x, vc3At.y, vc3At.z)), vc3Size, colIn)


static func _pick(objHome: CityHomes.Home, arrFrom: Array[Color], intSalt: int) -> Color:
	return arrFrom[mini(int(objHome.roll(intSalt) * float(arrFrom.size())), arrFrom.size() - 1)]


static func _wall_colour(objHome: CityHomes.Home, objLot: CityCellData.Lot) -> Color:
	var colWall: Color = _pick(objHome, ARR_KEYS_WALLS if objHome.bolKeys else ARR_WALLS, 21)
	var resPeople: CityPeople = CityGen.people(objLot.intPeople)
	return colWall if resPeople == null else resPeople.wall_colour(colWall, objHome.intSeed)


## Plain walls and their collision over a piece of ground.
static func _walls(objHome: CityHomes.Home, pckOn: PackedVector2Array, fltY0: float, fltY1: float, colWall: Color, objLow: CityMeshBuilder,
		objCol: CityMeshBuilder) -> void:
	objLow.set_people(CityPeople.Kind.HUMAN)
	objLow.building(pckOn, fltY0, fltY1, colWall, colWall, CityBuildings.WindowStyle.NONE, 0.0, objHome.roll(22), 0.0)
	objCol.prism(pckOn, fltY0, fltY1, Color.WHITE, Color.WHITE, false, 0.0)


## Which way a wall faces: the street, the back, or a side.
enum Face { FRONT, BACK, LEFT, RIGHT }


## An upright panel on a wall, fltProud metres off it. fltAcross: where its middle is along the wall (x on the front and
## back, z on the sides); fltWall: where the wall is the other way.
static func _panel(objHome: CityHomes.Home, objOut: CityMeshBuilder, intFace: Face, fltWall: float, fltAcross: float, fltWide: float, fltY0: float,
		fltY1: float, fltProud: float, colIn: Color, vc2Uv: Vector2 = Vector2.ZERO) -> void:
	var fltP: float = fltAcross - fltWide * 0.5
	var fltQ: float = fltAcross + fltWide * 0.5
	var arrC: Array[Vector3] = []
	var vc3Out: Vector3 = Vector3.ZERO
	if intFace == Face.FRONT or intFace == Face.BACK:
		var fltSign: float = -1.0 if intFace == Face.FRONT else 1.0
		var fltZ: float = fltWall + fltSign * fltProud
		vc3Out = _way(objHome, 0.0, 0.0, fltSign)
		arrC = [_at(objHome, fltP, fltY0, fltZ), _at(objHome, fltQ, fltY0, fltZ), _at(objHome, fltQ, fltY1, fltZ), _at(objHome, fltP, fltY1, fltZ)]
	else:
		var fltSign: float = -1.0 if intFace == Face.LEFT else 1.0
		var fltX: float = fltWall + fltSign * fltProud
		vc3Out = _way(objHome, fltSign, 0.0, 0.0)
		arrC = [_at(objHome, fltX, fltY0, fltP), _at(objHome, fltX, fltY0, fltQ), _at(objHome, fltX, fltY1, fltQ), _at(objHome, fltX, fltY1, fltP)]
	objOut.tri_out(arrC[0], arrC[1], arrC[2], vc3Out, colIn, vc2Uv)
	objOut.tri_out(arrC[0], arrC[2], arrC[3], vc3Out, colIn, vc2Uv)


## A window in a white frame, lit or not, and its shutters.
static func _window(objHome: CityHomes.Home, objFine: CityMeshBuilder, intFace: Face, fltWall: float, fltAcross: float, fltWide: float, fltY0: float,
		fltY1: float, intSalt: int, bolShutters: bool = false, colShutter: Color = Color.BLACK) -> void:
	objFine.intPart = CityMeshBuilder.Part.PLAIN
	_panel(objHome, objFine, intFace, fltWall, fltAcross, fltWide + 0.24, fltY0 - 0.12, fltY1 + 0.12, 0.04, COL_TRIM)
	_panel(objHome, objFine, intFace, fltWall, fltAcross, fltWide, fltY0, fltY1, 0.08, CityPlaceholders.COL_GLASS,
		Vector2(float(CityBuildings.WindowStyle.PANE) + 0.99 * objHome.roll(intSalt), FLT_LIT))
	if bolShutters:
		for fltSide: float in [-1.0, 1.0]:
			_panel(objHome, objFine, intFace, fltWall, fltAcross + fltSide * (fltWide * 0.5 + 0.38), 0.5, fltY0 - 0.08, fltY1 + 0.08, 0.07, colShutter)


## A front door with its frame and a lamp beside it.
static func _front_door(objHome: CityHomes.Home, objLot: CityCellData.Lot, objFine: CityMeshBuilder, fltWall: float, fltAt: float, fltFloor: float) -> void:
	objFine.intPart = CityMeshBuilder.Part.PLAIN
	_panel(objHome, objFine, Face.FRONT, fltWall, fltAt, 1.25, fltFloor, fltFloor + 2.25, 0.04, COL_TRIM)
	_panel(objHome, objFine, Face.FRONT, fltWall, fltAt, 1.0, fltFloor, fltFloor + 2.1, 0.08, _pick(objHome, ARR_DOORS, 23))
	var resPeople: CityPeople = CityGen.people(objLot.intPeople)
	var colLamp: Color = CityBuildings.COL_DOOR_LAMP if resPeople == null else resPeople.light_colour(CityBuildings.COL_DOOR_LAMP.a)
	_box(objHome, objFine, Vector3(fltAt + 0.85, fltFloor + 2.0, fltWall - 0.1), Vector3(0.16, 0.26, 0.16), colLamp)


## A thin level slab under a roof, its eaves; what the roof stands on. rctOn: x and z.
static func _eaves(objHome: CityHomes.Home, objOut: CityMeshBuilder, rctOn: Rect2, fltY: float, fltThick: float, colIn: Color) -> void:
	CityPeopleMesh._slab(objOut, objHome.area(rctOn.position.x, rctOn.end.x, rctOn.position.y, rctOn.end.y), fltY, fltY + fltThick, colIn)


## Four slopes up to a ridge along the longer side.
static func _hip(objHome: CityHomes.Home, objOut: CityMeshBuilder, rctOn: Rect2, fltY: float, fltPitch: float, colRoof: Color) -> void:
	var fltX0: float = rctOn.position.x
	var fltX1: float = rctOn.end.x
	var fltZ0: float = rctOn.position.y
	var fltZ1: float = rctOn.end.y
	var fltHalf: float = minf(rctOn.size.x, rctOn.size.y) * 0.5
	var fltTop: float = fltY + fltHalf * fltPitch
	var vc3A: Vector3 = _at(objHome, fltX0, fltY, fltZ0)
	var vc3B: Vector3 = _at(objHome, fltX1, fltY, fltZ0)
	var vc3C: Vector3 = _at(objHome, fltX1, fltY, fltZ1)
	var vc3D: Vector3 = _at(objHome, fltX0, fltY, fltZ1)
	if rctOn.size.x >= rctOn.size.y:
		var vc3P: Vector3 = _at(objHome, fltX0 + fltHalf, fltTop, fltZ0 + fltHalf)
		var vc3Q: Vector3 = _at(objHome, fltX1 - fltHalf, fltTop, fltZ0 + fltHalf)
		objOut.quad_out(vc3A, vc3B, vc3Q, vc3P, _way(objHome, 0.0, 1.0, -fltPitch), colRoof)
		objOut.quad_out(vc3C, vc3D, vc3P, vc3Q, _way(objHome, 0.0, 1.0, fltPitch), colRoof)
		objOut.tri_out(vc3D, vc3A, vc3P, _way(objHome, -fltPitch, 1.0, 0.0), colRoof)
		objOut.tri_out(vc3B, vc3C, vc3Q, _way(objHome, fltPitch, 1.0, 0.0), colRoof)
		return
	var vc3R: Vector3 = _at(objHome, fltX0 + fltHalf, fltTop, fltZ0 + fltHalf)
	var vc3S: Vector3 = _at(objHome, fltX0 + fltHalf, fltTop, fltZ1 - fltHalf)
	objOut.quad_out(vc3D, vc3A, vc3R, vc3S, _way(objHome, -fltPitch, 1.0, 0.0), colRoof)
	objOut.quad_out(vc3B, vc3C, vc3S, vc3R, _way(objHome, fltPitch, 1.0, 0.0), colRoof)
	objOut.tri_out(vc3A, vc3B, vc3R, _way(objHome, 0.0, 1.0, -fltPitch), colRoof)
	objOut.tri_out(vc3C, vc3D, vc3S, _way(objHome, 0.0, 1.0, fltPitch), colRoof)


## Two slopes with the ridge across the plot (bolAcross) or back from the street, and the walls that close the ends.
static func _gable(objHome: CityHomes.Home, objOut: CityMeshBuilder, rctOn: Rect2, fltY: float, fltPitch: float, bolAcross: bool, colRoof: Color,
		colEnds: Color, intRoofPart: int) -> void:
	var fltX0: float = rctOn.position.x
	var fltX1: float = rctOn.end.x
	var fltZ0: float = rctOn.position.y
	var fltZ1: float = rctOn.end.y
	var vc2Mid: Vector2 = rctOn.get_center()
	var vc3A: Vector3 = _at(objHome, fltX0, fltY, fltZ0)
	var vc3B: Vector3 = _at(objHome, fltX1, fltY, fltZ0)
	var vc3C: Vector3 = _at(objHome, fltX1, fltY, fltZ1)
	var vc3D: Vector3 = _at(objHome, fltX0, fltY, fltZ1)
	var intWas: int = objOut.intPart
	var fltTop: float = fltY + (rctOn.size.y if bolAcross else rctOn.size.x) * 0.5 * fltPitch
	if bolAcross:
		var vc3P: Vector3 = _at(objHome, fltX0, fltTop, vc2Mid.y)
		var vc3Q: Vector3 = _at(objHome, fltX1, fltTop, vc2Mid.y)
		objOut.intPart = intRoofPart
		objOut.quad_out(vc3A, vc3B, vc3Q, vc3P, _way(objHome, 0.0, 1.0, -fltPitch), colRoof)
		objOut.quad_out(vc3C, vc3D, vc3P, vc3Q, _way(objHome, 0.0, 1.0, fltPitch), colRoof)
		objOut.intPart = CityMeshBuilder.Part.WALL
		objOut.tri_out(vc3D, vc3A, vc3P, _way(objHome, -1.0, 0.0, 0.0), colEnds)
		objOut.tri_out(vc3B, vc3C, vc3Q, _way(objHome, 1.0, 0.0, 0.0), colEnds)
	else:
		var vc3P: Vector3 = _at(objHome, vc2Mid.x, fltTop, fltZ0)
		var vc3Q: Vector3 = _at(objHome, vc2Mid.x, fltTop, fltZ1)
		objOut.intPart = intRoofPart
		objOut.quad_out(vc3D, vc3A, vc3P, vc3Q, _way(objHome, -fltPitch, 1.0, 0.0), colRoof)
		objOut.quad_out(vc3B, vc3C, vc3Q, vc3P, _way(objHome, fltPitch, 1.0, 0.0), colRoof)
		objOut.intPart = CityMeshBuilder.Part.WALL
		objOut.tri_out(vc3A, vc3B, vc3P, _way(objHome, 0.0, 0.0, -1.0), colEnds)
		objOut.tri_out(vc3C, vc3D, vc3Q, _way(objHome, 0.0, 0.0, 1.0), colEnds)
	objOut.intPart = intWas


# ---------------------------------------------------------------- suburb

static func _suburb_house(objHome: CityHomes.Home, objLot: CityCellData.Lot, fltFoot: float, objLow: CityMeshBuilder, objFine: CityMeshBuilder,
		objCol: CityMeshBuilder) -> void:
	var colWall: Color = _wall_colour(objHome, objLot)
	var colRoof: Color = _pick(objHome, ARR_ROOFS, 24)
	var fltFloor: float = Y_DRIVE + 0.04
	var fltTop: float = fltFloor + FLT_WALL
	var fltBody: float = objHome.fltFront + CityHomes.FLT_WING
	_walls(objHome, objHome.area(objHome.fltX0, objHome.fltX1, fltBody, objHome.fltRear), fltFoot, fltTop, colWall, objLow, objCol)
	_walls(objHome, objHome.area(objHome.fltGarage0, objHome.fltGarage1, objHome.fltFront, fltBody), fltFoot, fltTop, colWall, objLow, objCol)

	# The roof of the house, and the garage's running into it.
	var rctMain: Rect2 = Rect2(objHome.fltX0, fltBody, objHome.fltX1 - objHome.fltX0, objHome.fltRear - fltBody).grow(FLT_EAVE)
	var rctWing: Rect2 = Rect2(objHome.fltGarage0 - FLT_EAVE, objHome.fltFront - FLT_EAVE, objHome.fltGarage1 - objHome.fltGarage0 + FLT_EAVE * 2.0,
		CityHomes.FLT_WING)
	var bolFlat: bool = objHome.intRoof == CityHomes.Roof.FLAT
	var fltThick: float = 0.34 if bolFlat else FLT_SOFFIT
	for objB: CityMeshBuilder in [objLow, objCol]:
		objB.intPart = CityMeshBuilder.Part.TRIM
		_eaves(objHome, objB, rctMain, fltTop, fltThick, COL_TRIM)
		_eaves(objHome, objB, rctWing, fltTop, fltThick, COL_TRIM)
		if bolFlat:
			continue
		objB.intPart = CityMeshBuilder.Part.ROOF
		var fltY: float = fltTop + fltThick
		if objHome.intRoof == CityHomes.Roof.HIP:
			_hip(objHome, objB, rctMain, fltY, FLT_PITCH, colRoof)
		else:
			_gable(objHome, objB, rctMain, fltY, FLT_PITCH, true, colRoof, colWall, CityMeshBuilder.Part.ROOF)
		_wing_roof(objHome, objB, rctWing, fltY, colRoof, colWall)

	# The garage door, in panels.
	objFine.intPart = CityMeshBuilder.Part.PLAIN
	var fltGarageMid: float = (objHome.fltGarage0 + objHome.fltGarage1) * 0.5
	var fltGarageWide: float = objHome.fltGarage1 - objHome.fltGarage0 - 1.0
	for intI: int in range(3):
		_panel(objHome, objFine, Face.FRONT, objHome.fltFront, fltGarageMid, fltGarageWide, fltFloor + 0.72 * float(intI), fltFloor + 0.72 * float(intI) + 0.67, 0.05, COL_TRIM)
	_front_door(objHome, objLot, objFine, fltBody, objHome.fltEntry, fltFloor)

	# Windows along the rest of the front, the back with a glass door to the yard, and the side away from the garage.
	var bolGarageRight: bool = objHome.fltGarage1 >= objHome.fltX1 - 0.01
	var fltFrom: float = objHome.fltX0 + 0.5 if bolGarageRight else objHome.fltEntry + 1.3
	var fltTo: float = objHome.fltEntry - 0.9 if bolGarageRight else objHome.fltX1 - 0.5
	var intFront: int = floori((fltTo - fltFrom) / 2.9)
	for intI: int in range(maxi(intFront, 1 if fltTo - fltFrom > 1.8 else 0)):
		var fltAt: float = lerpf(fltFrom, fltTo, (float(intI) + 0.5) / float(maxi(intFront, 1)))
		_window(objHome, objFine, Face.FRONT, fltBody, fltAt, minf(1.9, fltTo - fltFrom - 0.4), fltFloor + 0.85, fltFloor + 2.15, 30 + intI)
	for intI: int in range(3):
		var fltAt: float = lerpf(objHome.fltX0, objHome.fltX1, (float(intI) + 0.5) / 3.0)
		_window(objHome, objFine, Face.BACK, objHome.fltRear, fltAt, 2.4 if intI == 1 else 1.4, fltFloor + (0.12 if intI == 1 else 0.95), fltFloor + 2.15, 40 + intI)
	var fltDeep: float = (fltBody + objHome.fltRear) * 0.5
	_window(objHome, objFine, Face.LEFT if bolGarageRight else Face.RIGHT, objHome.fltX0 if bolGarageRight else objHome.fltX1, fltDeep, 1.3, fltFloor + 0.95, fltFloor + 2.1, 45)
	_mailbox(objHome, objFine)


## The garage's gable towards the street. Its slopes end where they meet the slope of the main roof, which has the
## same pitch, so no two of them share a plane.
static func _wing_roof(objHome: CityHomes.Home, objOut: CityMeshBuilder, rctOn: Rect2, fltY: float, colRoof: Color, colEnd: Color) -> void:
	var fltHalf: float = rctOn.size.x * 0.5
	var fltTop: float = fltY + fltHalf * FLT_PITCH
	var fltMid: float = rctOn.position.x + fltHalf
	var fltZ0: float = rctOn.position.y
	var fltZ1: float = rctOn.end.y
	var vc3Ridge0: Vector3 = _at(objHome, fltMid, fltTop, fltZ0)
	var vc3Ridge1: Vector3 = _at(objHome, fltMid, fltTop, fltZ1 + fltHalf)
	for fltSide: float in [-1.0, 1.0]:
		objOut.quad_out(_at(objHome, fltMid + fltSide * fltHalf, fltY, fltZ0), _at(objHome, fltMid + fltSide * fltHalf, fltY, fltZ1), vc3Ridge1, vc3Ridge0,
			_way(objHome, fltSide * FLT_PITCH, 1.0, 0.0), colRoof)
	objOut.intPart = CityMeshBuilder.Part.WALL
	objOut.tri_out(_at(objHome, rctOn.position.x, fltY, fltZ0), _at(objHome, rctOn.end.x, fltY, fltZ0), vc3Ridge0, _way(objHome, 0.0, 0.0, -1.0), colEnd)


static func _mailbox(objHome: CityHomes.Home, objFine: CityMeshBuilder) -> void:
	objFine.intPart = CityMeshBuilder.Part.PLAIN
	# It stands on its own bit of ground.
	var fltWas: float = objFine.fltPad
	objFine.set_pad_at(objHome.spot(0.85, 0.3))
	_box(objHome, objFine, Vector3(0.85, Y_YARD + 0.5, 0.3), Vector3(0.09, 1.0, 0.09), COL_TIMBER)
	_box(objHome, objFine, Vector3(0.85, Y_YARD + 1.1, 0.3), Vector3(0.22, 0.24, 0.48), _pick(objHome, ARR_DOORS, 25).lightened(0.15))
	objFine.fltPad = fltWas


# ---------------------------------------------------------------- Keys

static func _keys_home(objHome: CityHomes.Home, objLot: CityCellData.Lot, fltFoot: float, objLow: CityMeshBuilder, objFine: CityMeshBuilder,
		objCol: CityMeshBuilder) -> void:
	var colWall: Color = _wall_colour(objHome, objLot)
	var colRoof: Color = _pick(objHome, ARR_KEYS_ROOFS, 24)
	var colShutter: Color = _pick(objHome, ARR_DOORS, 26)
	var fltFloor: float = Y_YARD + FLT_STILTS
	var fltTop: float = fltFloor + FLT_KEYS_WALL
	var fltX0: float = objHome.fltX0
	var fltX1: float = objHome.fltX1
	var fltFront: float = objHome.fltFront
	var fltBody: float = fltFront + CityHomes.FLT_PORCH
	var fltRear: float = objHome.fltRear

	# The stilts and the floor they carry, the porch's posts and its rail.
	objLow.intPart = CityMeshBuilder.Part.PLAIN
	for fltX: float in [fltX0 + 0.2, (fltX0 + fltX1) * 0.5, fltX1 - 0.2]:
		for fltZ: float in [fltFront + 0.2, (fltFront + fltRear) * 0.5, fltRear - 0.2]:
			var pckPost: PackedVector2Array = objHome.area(fltX - 0.13, fltX + 0.13, fltZ - 0.13, fltZ + 0.13)
			objLow.prism(pckPost, fltFoot, fltFloor - 0.26, COL_TIMBER, COL_TIMBER, false, 0.0)
			objCol.prism(pckPost, fltFoot, fltFloor - 0.26, Color.WHITE, Color.WHITE, false, 0.0)
	var pckFloor: PackedVector2Array = objHome.area(fltX0, fltX1, fltFront, fltRear)
	CityPeopleMesh._slab(objLow, pckFloor, fltFloor - 0.26, fltFloor, COL_DECK)
	CityPeopleMesh._slab(objCol, pckFloor, fltFloor - 0.26, fltFloor, Color.WHITE)
	_walls(objHome, objHome.area(fltX0, fltX1, fltBody, fltRear), fltFloor, fltTop, colWall, objLow, objCol)
	objFine.intPart = CityMeshBuilder.Part.PLAIN
	for fltX: float in [fltX0 + 0.12, objHome.fltEntry - 0.82, objHome.fltEntry + 0.82, fltX1 - 0.12]:
		_box(objHome, objFine, Vector3(fltX, (fltFloor + fltTop) * 0.5, fltFront + 0.12), Vector3(0.12, FLT_KEYS_WALL, 0.12), COL_TRIM)
	var fltHalf: float = CityHomes.FLT_STAIRS_WIDE * 0.5
	for arrRail: Array in [[fltX0, fltFront, objHome.fltEntry - fltHalf, fltFront], [objHome.fltEntry + fltHalf, fltFront, fltX1, fltFront],
			[fltX0, fltFront, fltX0, fltBody], [fltX1, fltFront, fltX1, fltBody]]:
		var vc2P: Vector2 = Vector2(float(arrRail[0]), float(arrRail[1]) + 0.12)
		var vc2Q: Vector2 = Vector2(float(arrRail[2]), float(arrRail[3]) + (0.12 if arrRail[1] == arrRail[3] else 0.0))
		_rail(objHome, vc2P, vc2Q, fltFloor, fltFloor, objFine, objCol)

	# A metal roof over the house and the porch.
	var rctRoof: Rect2 = Rect2(fltX0, fltFront, fltX1 - fltX0, fltRear - fltFront).grow(0.45)
	var bolAcross: bool = objHome.roll(27) < 0.6
	for objB: CityMeshBuilder in [objLow, objCol]:
		objB.set_people(CityPeople.Kind.HUMAN)
		objB.intPart = CityMeshBuilder.Part.PLAIN
		_eaves(objHome, objB, rctRoof, fltTop, FLT_SOFFIT, COL_TRIM)
		_gable(objHome, objB, rctRoof, fltTop + FLT_SOFFIT, FLT_KEYS_PITCH, bolAcross, colRoof, colWall, CityMeshBuilder.Part.METAL)

	_front_door(objHome, objLot, objFine, fltBody, objHome.fltEntry, fltFloor)
	# The windows, with shutters.
	var bolLeftEntry: bool = objHome.fltEntry < (fltX0 + fltX1) * 0.5
	_window(objHome, objFine, Face.FRONT, fltBody, lerpf(fltX0, fltX1, 0.7 if bolLeftEntry else 0.3), 1.3, fltFloor + 0.85, fltFloor + 2.05, 30, true, colShutter)
	for fltShare: float in [0.27, 0.73]:
		_window(objHome, objFine, Face.BACK, fltRear, lerpf(fltX0, fltX1, fltShare), 1.1, fltFloor + 0.9, fltFloor + 2.05, 40 + int(fltShare * 4.0), true, colShutter)
	for intFace: Face in [Face.LEFT, Face.RIGHT]:
		_window(objHome, objFine, intFace, fltX0 if intFace == Face.LEFT else fltX1, (fltBody + fltRear) * 0.5, 1.2, fltFloor + 0.9, fltFloor + 2.05, 45 + intFace, true, colShutter)
	_stairs(objHome, fltFloor, objFine, objCol)


## A rail at two heights between two spots (x, z), and what is solid about it.
static func _rail(objHome: CityHomes.Home, vc2P: Vector2, vc2Q: Vector2, fltYa: float, fltYb: float, objFine: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var vc2A: Vector2 = objHome.spot(vc2P.x, vc2P.y)
	var vc2B: Vector2 = objHome.spot(vc2Q.x, vc2Q.y)
	if vc2A.distance_to(vc2B) < 0.3:
		return
	for fltUp: float in [FLT_RAIL - 0.09, FLT_RAIL * 0.5]:
		objFine.wall(vc2A, vc2B, fltYa + fltUp, fltYb + fltUp, 0.09, 0.07, COL_TRIM)
	objCol.wall(vc2A, vc2B, fltYa, fltYb, FLT_RAIL, 0.07, Color.WHITE)


## Up from the yard to the porch, towards the house: a slope to walk on, with steps drawn on it.
static func _stairs(objHome: CityHomes.Home, fltFloor: float, objFine: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltFront: float = objHome.fltFront
	var fltZ0: float = fltFront - FLT_STAIR_RUN
	var vc2Foot: Vector2 = objHome.spot(objHome.fltEntry, fltZ0)
	var fltBase: float = Y_PATH
	if objFine.bolTerrain:
		fltBase += objFine.ground_at(vc2Foot.x, vc2Foot.y) - objFine.fltPad
	var fltHalf: float = CityHomes.FLT_STAIRS_WIDE * 0.5
	var fltLeft: float = objHome.fltEntry - fltHalf
	var fltRight: float = objHome.fltEntry + fltHalf
	var fltRise: float = (fltFloor - fltBase) / float(INT_STEPS)
	var fltTread: float = FLT_STAIR_RUN / float(INT_STEPS)
	objFine.intPart = CityMeshBuilder.Part.PLAIN
	for intI: int in range(INT_STEPS):
		var fltZa: float = fltZ0 + fltTread * float(intI)
		var fltZb: float = fltZa + fltTread
		var fltYa: float = fltBase + fltRise * float(intI)
		var fltYb: float = fltYa + fltRise
		objFine.quad_out(_at(objHome, fltLeft, fltYa, fltZa), _at(objHome, fltRight, fltYa, fltZa), _at(objHome, fltRight, fltYb, fltZa),
			_at(objHome, fltLeft, fltYb, fltZa), _way(objHome, 0.0, 0.0, -1.0), COL_DECK.darkened(0.25))
		objFine.quad_out(_at(objHome, fltLeft, fltYb, fltZa), _at(objHome, fltRight, fltYb, fltZa), _at(objHome, fltRight, fltYb, fltZb),
			_at(objHome, fltLeft, fltYb, fltZb), Vector3.UP, COL_DECK)
	# The boards at the sides hide the steps' ends, and there is one underneath.
	var vc3Down: Vector3 = Vector3(0.0, -0.3, 0.0)
	var vc3Up: Vector3 = Vector3(0.0, fltRise + 0.05, 0.0)
	for fltX: float in [fltLeft, fltRight]:
		var vc3P: Vector3 = _at(objHome, fltX, fltBase, fltZ0)
		var vc3Q: Vector3 = _at(objHome, fltX, fltFloor, fltFront)
		var fltSide: float = -1.0 if fltX == fltLeft else 1.0
		for fltFace: float in [fltSide, -fltSide]:
			objFine.quad_out(vc3P + vc3Down, vc3Q + vc3Down, vc3Q, vc3P + vc3Up, _way(objHome, fltFace, 0.0, 0.0), COL_TIMBER)
		_rail(objHome, Vector2(fltX, fltZ0), Vector2(fltX, fltFront + 0.1), fltBase, fltFloor, objFine, objCol)
	objFine.quad_out(_at(objHome, fltLeft, fltBase - 0.3, fltZ0), _at(objHome, fltRight, fltBase - 0.3, fltZ0), _at(objHome, fltRight, fltFloor - 0.3, fltFront),
		_at(objHome, fltLeft, fltFloor - 0.3, fltFront), _way(objHome, 0.0, -1.0, 0.7), COL_TIMBER)
	# Solid: the slope, on both sides of it. It runs on into the ground, so there is no lip to stumble on.
	var fltUnder: float = fltBase - 0.4 * (fltFloor - fltBase) / FLT_STAIR_RUN
	var arrSlope: Array[Vector3] = [_at(objHome, fltLeft, fltUnder, fltZ0 - 0.4), _at(objHome, fltRight, fltUnder, fltZ0 - 0.4), _at(objHome, fltRight, fltFloor, fltFront),
		_at(objHome, fltLeft, fltFloor, fltFront)]
	objCol.quad_out(arrSlope[0], arrSlope[1], arrSlope[2], arrSlope[3], _way(objHome, 0.0, 1.0, -0.7), Color.WHITE)
	objCol.quad_out(arrSlope[0] + vc3Down, arrSlope[1] + vc3Down, arrSlope[2] + vc3Down, arrSlope[3] + vc3Down, _way(objHome, 0.0, -1.0, 0.7), Color.WHITE)
