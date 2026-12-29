class_name CityGolfMesh
extends RefCounted
## Builds the golf courses (CityGolf says what is where), on a worker thread. Every district a course lies in
## builds the squares of ground, trees, lamps and pieces of path whose middles are in it.
##
## The ground is one mesh with its colours in the vertices: grass of five shades, sand, and the ponds' beds. A square
## where one meets another is cut in four, so the edges are soft and about 2 m sharp. It replaces the road
## sheet there (CityCellData.arrSiteHoles). The clubhouse is a lot of its own (CityLandmarkAreas.Part.CLUBHOUSE),
## built by CityLandmarkAreaMesh with clubhouse().

const Y_PATH: float = 0.05
const Y_PAVED: float = 0.04
const Y_KERB: float = 0.15
## Told apart by how light they are, not only by their colour: the greens lightest, then the fairways' two stripes.
const COL_ROUGH: Color = Color(0.055, 0.13, 0.05, 0.02)
const COL_ROUGH_DRY: Color = Color(0.09, 0.15, 0.05, 0.02)
const COL_FAIRWAY: Color = Color(0.13, 0.32, 0.1, 0.05)
const COL_FAIRWAY_DARK: Color = Color(0.1, 0.25, 0.085, 0.04)
const COL_GREEN: Color = Color(0.25, 0.52, 0.2, 0.1)
const COL_TEE: Color = Color(0.2, 0.43, 0.16, 0.08)
const COL_SAND: Color = Color(0.72, 0.62, 0.42, 0.08)
const COL_BED: Color = Color(0.09, 0.09, 0.06, 0.0)
const COL_RANGE: Color = Color(0.12, 0.29, 0.1, 0.05)
const COL_PATH: Color = Color(0.4, 0.38, 0.35, 0.03)
const COL_PAVED: Color = Color(0.2, 0.2, 0.215, 0.0)
const COL_PAVEMENT: Color = Color(0.3, 0.3, 0.31, 0.0)
const COL_KERB: Color = Color(0.42, 0.42, 0.43, 0.0)
const COL_HEDGE: Color = Color(0.05, 0.13, 0.05, 0.0)
const COL_POST: Color = Color(0.12, 0.13, 0.14, 0.0)
const COL_WHITE: Color = Color(0.85, 0.86, 0.84, 0.15)
const COL_WALL: Color = Color(0.62, 0.58, 0.5, 0.02)
const COL_ROOF: Color = Color(0.13, 0.17, 0.18, 0.0)
const COL_WOOD: Color = Color(0.3, 0.19, 0.11, 0.0)
const COL_LAMP: Color = Color(1.0, 0.85, 0.6, 3.0)
const COL_FLOOD: Color = Color(0.95, 0.97, 1.0, 3.5)
## The flags and the range's targets glow, each hole's in the next of these.
const ARR_NEON: Array[Color] = [Color(1.0, 0.2, 0.6, 2.5), Color(0.1, 0.9, 1.0, 2.5), Color(1.0, 0.65, 0.1, 2.5)]
const FLT_LAMP_STEP: float = 30.0
const FLT_TREE_STEP: float = 8.5
const FLT_NET: float = 13.0


## One district's part of a course.
class Part:
	extends RefCounted
	var objCourse: CityGolf
	var objSite: CityAirports.Site
	var objData: CityCellData
	var xfSite: Transform3D
	var objGround: CityMeshBuilder
	var objLow: CityMeshBuilder
	var objFine: CityMeshBuilder
	var objCol: CityMeshBuilder
	var objWater: CityMeshBuilder

	func owns(vc2At: Vector2) -> bool:
		return CityGeom.contains_convex(objData.pckPolygon, objSite.in_cell(objData, vc2At))

	## A box with its middle fltUp over the ground at a spot; solid if asked.
	func box(objOut: CityMeshBuilder, vc2At: Vector2, fltUp: float, vc3Size: Vector3, colIn: Color, bolSolid: bool = false) -> void:
		var vc3At: Vector3 = Vector3(vc2At.x, objCourse.height(vc2At) + fltUp, vc2At.y)
		CityPlaceholders.box(objOut, xfSite, vc3At, vc3Size, colIn)
		if bolSolid:
			CityPlaceholders.box(objCol, xfSite, vc3At, vc3Size, Color.WHITE)


static func build(objData: CityCellData, dicB: Dictionary[String, CityMeshBuilder]) -> void:
	for objSite: CityAirports.Site in objData.arrLowSites:
		if objSite.intKind != CityAirports.Kind.GOLF:
			continue
		var objPart: Part = Part.new()
		objPart.objSite = objSite
		objPart.objCourse = CityGolf.of(objSite)
		objPart.objData = objData
		var vc2Mid: Vector2 = objSite.in_cell(objData, Vector2.ZERO)
		objPart.xfSite = Transform3D(Basis(Vector3(objSite.vc2Along.x, 0.0, objSite.vc2Along.y), Vector3.UP,
			Vector3(objSite.vc2Front.x, 0.0, objSite.vc2Front.y)), Vector3(vc2Mid.x, 0.0, vc2Mid.y))
		objPart.objGround = dicB["slabs"]
		objPart.objLow = dicB["low"]
		objPart.objFine = dicB["details"]
		objPart.objCol = dicB["collision"]
		objPart.objWater = dicB["water"]
		var arrUsed: Array[CityMeshBuilder] = [objPart.objGround, objPart.objLow, objPart.objFine, objPart.objCol]
		for objB: CityMeshBuilder in arrUsed:
			objB.fltPad = objSite.fltLevel
		_ground(objPart)
		_ponds(objPart)
		_paths(objPart)
		_edge(objPart)
		_holes(objPart)
		_range(objPart)
		_trees(objPart)
		for objB: CityMeshBuilder in arrUsed:
			objB.clear_pad()


# ---------------------------------------------------------------- the ground

static func _colour(objCourse: CityGolf, vc2At: Vector2) -> Color:
	var vc2Is: Vector2 = objCourse.ground_at(vc2At)
	match int(vc2Is.x):
		CityGolf.Ground.POND:
			return COL_BED
		CityGolf.Ground.SAND:
			return COL_SAND
		CityGolf.Ground.GREEN:
			return COL_GREEN
		CityGolf.Ground.TEE:
			return COL_TEE
		CityGolf.Ground.RANGE:
			return COL_RANGE if fposmod(vc2At.x, 40.0) < 20.0 else COL_FAIRWAY_DARK
		CityGolf.Ground.FAIRWAY:
			# Mown in stripes across.
			return COL_FAIRWAY if fposmod(vc2At.x, 20.0) < 10.0 else COL_FAIRWAY_DARK
	return COL_ROUGH.lerp(COL_ROUGH_DRY, 0.5 + 0.5 * sin(vc2At.x / 13.0) * sin(vc2At.y / 11.0 + vc2At.x / 31.0))


static func _ground(objPart: Part) -> void:
	var objCourse: CityGolf = objPart.objCourse
	var fltStep: float = CityGolf.FLT_STEP
	var intWide: int = objCourse.intCols + 1
	# Each corner once: [colour, normal], and what it is.
	var dicCorners: Dictionary[int, Array] = {}
	for intJ: int in range(objCourse.intRows):
		for intI: int in range(objCourse.intCols):
			var bolSide: bool = intI == 0 or intI == objCourse.intCols - 1
			if bolSide and (intJ == 0 or intJ == objCourse.intRows - 1):
				continue # The corners are the road's (CityGolf.FLT_CORNER).
			var vc2Low: Vector2 = Vector2(float(intI), float(intJ)) * fltStep - objCourse.vc2Half
			if not objPart.owns(vc2Low + Vector2.ONE * fltStep * 0.5):
				continue
			var arrAt: Array[int] = [intJ * intWide + intI, intJ * intWide + intI + 1, (intJ + 1) * intWide + intI + 1, (intJ + 1) * intWide + intI]
			var arrQuad: Array[Array] = []
			for intK: int in range(4):
				if not dicCorners.has(arrAt[intK]):
					var vc2At: Vector2 = vc2Low + Vector2(float(intK == 1 or intK == 2), float(intK >= 2)) * fltStep
					dicCorners[arrAt[intK]] = [_colour(objCourse, vc2At), _normal(objPart, vc2At), int(objCourse.ground_at(vc2At).x), _place(objPart, vc2At)]
				arrQuad.append(dicCorners[arrAt[intK]])
			var bolOne: bool = arrQuad[0][2] == arrQuad[1][2] and arrQuad[1][2] == arrQuad[2][2] and arrQuad[2][2] == arrQuad[3][2]
			objPart.objCol._tri_raw(arrQuad[0][3], arrQuad[1][3], arrQuad[2][3], Vector3.UP, Color.WHITE, Vector2.ZERO)
			objPart.objCol._tri_raw(arrQuad[0][3], arrQuad[2][3], arrQuad[3][3], Vector3.UP, Color.WHITE, Vector2.ZERO)
			if bolOne and int(objCourse.ground_at(vc2Low + Vector2.ONE * fltStep * 0.5).x) == int(arrQuad[0][2]):
				_quad(objPart.objGround, arrQuad)
			else:
				_cut_square(objPart, vc2Low, arrQuad)


## A square in four parts: the corners it has, and five more spots between them.
static func _cut_square(objPart: Part, vc2Low: Vector2, arrQuad: Array[Array]) -> void:
	var fltHalf: float = CityGolf.FLT_STEP * 0.5
	var arrGrid: Array[Array] = []
	for intV: int in range(3):
		for intU: int in range(3):
			var vc2At: Vector2 = vc2Low + Vector2(float(intU), float(intV)) * fltHalf
			var arrA: Array = arrQuad[0]
			var arrB: Array = arrQuad[1]
			var arrC: Array = arrQuad[2]
			var arrD: Array = arrQuad[3]
			var vc3N: Vector3 = (arrA[1] as Vector3).lerp(arrB[1], float(intU) * 0.5).lerp((arrD[1] as Vector3).lerp(arrC[1], float(intU) * 0.5), float(intV) * 0.5)
			arrGrid.append([_colour(objPart.objCourse, vc2At), vc3N.normalized(), 0, _place(objPart, vc2At)])
	for intV: int in range(2):
		for intU: int in range(2):
			var intAt: int = intV * 3 + intU
			_quad(objPart.objGround, [arrGrid[intAt], arrGrid[intAt + 1], arrGrid[intAt + 4], arrGrid[intAt + 3]])


## Two triangles from four corners in order, each [colour, normal, -, place], cut from the first to the third.
static func _quad(objOut: CityMeshBuilder, arrQuad: Array[Array]) -> void:
	for intK: int in [0, 1, 2, 0, 2, 3]:
		objOut.pckVerts.append(arrQuad[intK][3])
		objOut.pckNormals.append(arrQuad[intK][1])
		objOut.pckColours.append(arrQuad[intK][0])
		objOut.pckUvs.append(CityBlockout.VC2_UV_DRY)
		objOut.pckUv2s.append(Vector2.ZERO)


## A spot of the ground in the district's metres, at its real height.
static func _place(objPart: Part, vc2At: Vector2) -> Vector3:
	var vc2In: Vector2 = objPart.objSite.in_cell(objPart.objData, vc2At)
	return Vector3(vc2In.x, objPart.objSite.fltLevel + objPart.objCourse.height(vc2At), vc2In.y)


static func _normal(objPart: Part, vc2At: Vector2) -> Vector3:
	var fltD: float = CityGolf.FLT_STEP
	var objCourse: CityGolf = objPart.objCourse
	var fltX: float = objCourse.height(vc2At + Vector2(fltD, 0.0)) - objCourse.height(vc2At - Vector2(fltD, 0.0))
	var fltZ: float = objCourse.height(vc2At + Vector2(0.0, fltD)) - objCourse.height(vc2At - Vector2(0.0, fltD))
	return objPart.xfSite.basis * Vector3(-fltX, fltD * 2.0, -fltZ).normalized()


## Lays a flat shape (convex, in the course's metres) on the ground, fltY over it: cut along the lattice, so it
## lies on every triangle exactly.
static func _drape(objPart: Part, pckShape: PackedVector2Array, fltY: float, colIn: Color) -> void:
	var objCourse: CityGolf = objPart.objCourse
	var fltStep: float = CityGolf.FLT_STEP
	var pckP: PackedVector2Array = CityGeom.positive(pckShape)
	var rctBox: Rect2 = CityHighwayStreets.box(pckP)
	var vc2iLow: Vector2i = Vector2i(((rctBox.position + objCourse.vc2Half) / fltStep).floor())
	var vc2iHigh: Vector2i = Vector2i(((rctBox.end + objCourse.vc2Half) / fltStep).floor())
	for intJ: int in range(vc2iLow.y, vc2iHigh.y + 1):
		for intI: int in range(vc2iLow.x, vc2iHigh.x + 1):
			var vc2A: Vector2 = Vector2(float(intI), float(intJ)) * fltStep - objCourse.vc2Half
			for vc2Other: Vector2 in [Vector2(fltStep, 0.0), Vector2(0.0, fltStep)]:
				var pckTri: PackedVector2Array = CityGeom.positive(PackedVector2Array([vc2A, vc2A + vc2Other, vc2A + Vector2.ONE * fltStep]))
				var pckOn: PackedVector2Array = CityGeom.clip_convex(pckP, pckTri)
				for intK: int in range(1, pckOn.size() - 1):
					var vc3Up: Vector3 = Vector3.UP * fltY
					objPart.objGround._tri_raw(_place(objPart, pckOn[0]) + vc3Up, _place(objPart, pckOn[intK]) + vc3Up,
						_place(objPart, pckOn[intK + 1]) + vc3Up, Vector3.UP, colIn, Vector2.ZERO)


static func _ponds(objPart: Part) -> void:
	const INT_SIDES: int = 28
	for objPond: CityGolf.Oval in objPart.objCourse.arrPonds:
		if not objPart.owns(objPond.vc2Mid):
			continue
		# A little under the bank, so the shore is where the ground comes up through it.
		var pckEdge: PackedVector2Array = PackedVector2Array()
		for intI: int in range(INT_SIDES):
			pckEdge.append(objPart.objSite.in_cell(objPart.objData, objPond.vc2Mid + objPond.vc2Half * 1.25 * Vector2.RIGHT.rotated(TAU * float(intI) / float(INT_SIDES))))
		objPart.objWater.flat(pckEdge, objPart.objSite.fltLevel + objPond.fltWater, CityStreets.COL_WATER)


static func _paths(objPart: Part) -> void:
	for pckLine: PackedVector2Array in objPart.objCourse.arrPaths:
		var fltLamp: float = FLT_LAMP_STEP * 0.5
		for intI: int in range(pckLine.size() - 1):
			var vc2A: Vector2 = pckLine[intI]
			var vc2B: Vector2 = pckLine[intI + 1]
			var vc2Mid: Vector2 = (vc2A + vc2B) * 0.5
			var vc2D: Vector2 = (vc2B - vc2A).normalized()
			fltLamp += vc2A.distance_to(vc2B)
			if objPart.owns(vc2Mid) and absf(vc2Mid.x) < objPart.objCourse.vc2Half.x and absf(vc2Mid.y) < objPart.objCourse.vc2Half.y:
				# Each piece runs on a little, so a bend has no notch.
				_drape(objPart, CityGeom.ribbon(vc2A - vc2D * 0.25, vc2B + vc2D * 0.25, CityGolf.FLT_PATH), Y_PATH, COL_PATH)
				if fltLamp >= FLT_LAMP_STEP:
					var vc2At: Vector2 = vc2Mid + vc2D.orthogonal() * (CityGolf.FLT_PATH * 0.5 + 0.6)
					objPart.box(objPart.objLow, vc2At, 0.45, Vector3(0.18, 0.95, 0.18), COL_POST)
					objPart.box(objPart.objLow, vc2At, 1.0, Vector3(0.3, 0.2, 0.3), COL_LAMP)
			if fltLamp >= FLT_LAMP_STEP:
				fltLamp -= FLT_LAMP_STEP


# ---------------------------------------------------------------- round the edge

## The pavement along the road and the hedge behind it, open at the gates and the forecourt.
static func _edge(objPart: Part) -> void:
	const FLT_PIECE: float = 15.0
	const FLT_VERGE: float = 4.0
	var vc2H: Vector2 = objPart.objCourse.vc2Half
	for intSide: int in range(4):
		# Along the side, and out of it.
		var vc2Out: Vector2 = [Vector2(0.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, -1.0), Vector2(-1.0, 0.0)][intSide]
		var vc2D: Vector2 = vc2Out.abs().orthogonal().abs()
		var fltEdge: float = absf(vc2H.dot(vc2Out))
		var fltEnd: float = absf(vc2H.dot(vc2D)) - CityGolf.FLT_CORNER
		var arrOpen: Array[Vector2] = []
		if intSide == 0:
			arrOpen.append(Vector2(CityGolf.FLT_CLUB_AT - CityGolf.FLT_FORECOURT, CityGolf.FLT_CLUB_AT + CityGolf.FLT_FORECOURT))
		for vc2Gate: Vector2 in objPart.objCourse.arrGates:
			if absf(vc2Gate.dot(vc2Out) - fltEdge) < 0.1:
				arrOpen.append(Vector2(vc2Gate.dot(vc2D) - CityGolf.FLT_GATE, vc2Gate.dot(vc2D) + CityGolf.FLT_GATE))
		var fltFrom: float = -fltEnd
		for vc2Open: Vector2 in arrOpen + ([Vector2(fltEnd, fltEnd)] as Array[Vector2]):
			var intParts: int = maxi(ceili((vc2Open.x - fltFrom) / FLT_PIECE), 1)
			var fltLong: float = (vc2Open.x - fltFrom) / float(intParts)
			for intI: int in range(intParts):
				var vc2At: Vector2 = vc2Out * fltEdge + vc2D * (fltFrom + fltLong * float(intI))
				if not objPart.owns(vc2At + vc2D * fltLong * 0.5):
					continue
				_raised(objPart, [vc2At, vc2At + vc2D * fltLong, vc2At + vc2D * fltLong + vc2Out * FLT_VERGE, vc2At + vc2Out * FLT_VERGE], COL_ROUGH_DRY)
				_raised(objPart, [vc2At + vc2Out * FLT_VERGE, vc2At + vc2D * fltLong + vc2Out * FLT_VERGE, vc2At + vc2D * fltLong + vc2Out * CityGolf.FLT_BAND,
					vc2At + vc2Out * CityGolf.FLT_BAND], COL_PAVEMENT)
				var vc2Hedge: Vector2 = vc2D * fltLong + vc2Out.abs() * 1.1
				objPart.box(objPart.objLow, vc2At + vc2D * fltLong * 0.5 + vc2Out * 0.6, 0.65, Vector3(vc2Hedge.x, 1.3, vc2Hedge.y), COL_HEDGE, true)
			if vc2Open.y > vc2Open.x:
				_way_in(objPart, vc2Out, vc2D, fltEdge, vc2Open)
			fltFrom = vc2Open.y
	for vc2Corner: Vector2 in CityAirports.ARR_QUARTERS:
		# The same bend as the road's inner edge.
		var fltR: float = CityAirports.FLT_ROAD_CORNER - CityAirports.FLT_ROAD_WIDTH * 0.5
		var vc2Mid: Vector2 = (vc2H + Vector2.ONE * (CityGolf.FLT_BAND - fltR)) * vc2Corner
		if not objPart.owns(vc2Mid + vc2Corner * fltR * 0.5):
			continue
		var arrFan: Array[Vector2] = [vc2Mid]
		for intI: int in range(7):
			arrFan.append(vc2Mid + Vector2.RIGHT.rotated(PI * 0.5 * float(intI) / 6.0) * vc2Corner * fltR)
		_raised(objPart, arrFan, COL_PAVEMENT)


## A kerbed slab by the road.
static func _raised(objPart: Part, arrShape: Array[Vector2], colIn: Color) -> void:
	var pckOut: PackedVector2Array = PackedVector2Array()
	for vc2P: Vector2 in arrShape:
		pckOut.append(objPart.objSite.in_cell(objPart.objData, vc2P))
	objPart.objGround.prism(pckOut, 0.0, Y_KERB, COL_KERB, colIn, false, 0.0)
	objPart.objCol.prism(pckOut, 0.0, Y_KERB, Color.WHITE, Color.WHITE, false, 0.0)


## Level ground, drawn and solid.
static func _paved(objPart: Part, vc2A: Vector2, vc2B: Vector2, fltY: float, colIn: Color) -> void:
	var pckOut: PackedVector2Array = PackedVector2Array()
	for vc2P: Vector2 in [vc2A, Vector2(vc2B.x, vc2A.y), vc2B, Vector2(vc2A.x, vc2B.y)]:
		pckOut.append(objPart.objSite.in_cell(objPart.objData, vc2P))
	objPart.objGround.flat(pckOut, fltY, colIn)
	objPart.objCol.flat(pckOut, fltY, Color.WHITE)


## From the road through the hedge: a gate for the carts, or the whole forecourt in front of the clubhouse.
static func _way_in(objPart: Part, vc2Out: Vector2, vc2D: Vector2, fltEdge: float, vc2Open: Vector2) -> void:
	var vc2Mid: Vector2 = vc2Out * fltEdge + vc2D * (vc2Open.x + vc2Open.y) * 0.5
	if not objPart.owns(vc2Mid):
		return
	var bolClub: bool = vc2Open.y - vc2Open.x > CityGolf.FLT_GATE * 2.0 + 1.0
	var fltIn: float = objPart.objCourse.vc2Half.y - CityGolf.FLT_CLUB_FRONT if bolClub else 0.0
	_paved(objPart, vc2Out * (fltEdge - fltIn) + vc2D * vc2Open.x, vc2Out * (fltEdge + CityGolf.FLT_BAND + 0.3) + vc2D * vc2Open.y, Y_PAVED, COL_PAVED if bolClub else COL_PATH)
	# Two lit posts.
	for fltAt: float in [vc2Open.x + 0.5, vc2Open.y - 0.5]:
		var vc2Post: Vector2 = vc2Out * (fltEdge + 0.6) + vc2D * fltAt
		objPart.box(objPart.objLow, vc2Post, 1.1, Vector3(0.7, 2.2, 0.7), COL_WALL, true)
		objPart.box(objPart.objLow, vc2Post, 2.35, Vector3(0.45, 0.35, 0.45), COL_LAMP)
	if not bolClub:
		return
	# Parking bays along the forecourt's road side, with a way through at each end, and lamps between them.
	for intI: int in range(24):
		var fltAt: float = _bay_line(intI)
		_paved(objPart, Vector2(fltAt - 0.06, CityGolf.FLT_CLUB_FRONT + 16.0), Vector2(fltAt + 0.06, CityGolf.FLT_CLUB_FRONT + 21.0), Y_PAVED + 0.02, COL_WHITE)
	for fltAt: float in [-22.0, 22.0]:
		var vc2Lamp: Vector2 = Vector2(CityGolf.FLT_CLUB_AT + fltAt, CityGolf.FLT_CLUB_FRONT + 21.8)
		objPart.box(objPart.objLow, vc2Lamp, 3.0, Vector3(0.2, 6.0, 0.2), COL_POST, true)
		objPart.box(objPart.objLow, vc2Lamp, 6.0, Vector3(0.6, 0.25, 1.8), COL_LAMP)


## Where a painted line between two parking bays is along the course.
static func _bay_line(intLine: int) -> float:
	return CityGolf.FLT_CLUB_AT + (float(intLine) - 11.5) * 2.8


## The members' cars, in some of the bays (called by CityClutter, whose parked cars these are).
static func cars(objPlot: StreetPlot) -> void:
	for objSite: CityAirports.Site in objPlot.objData.arrLowSites:
		if objSite.intKind != CityAirports.Kind.GOLF:
			continue
		for intI: int in range(23):
			var vc2At: Vector2 = objSite.in_cell(objPlot.objData, Vector2(_bay_line(intI) + 1.4, CityGolf.FLT_CLUB_FRONT + 18.6))
			if not CityGeom.contains_convex(objPlot.objData.pckPolygon, vc2At) or not objPlot.roll(0.5, objPlot.resSettings.fltParkedCars):
				continue
			var intKind: int = CityClutter.ARR_CARS[objPlot.rngRoll.randi() % CityClutter.ARR_CARS.size()]
			var intPaint: int = objPlot.rngRoll.randi() % TrafficModels.ARR_PAINT.size()
			objPlot.put_leaning(StreetKinds.PARKED[intKind], vc2At, Y_PAVED, objSite.vc2Front * (1.0 if objPlot.rngRoll.randf() < 0.6 else -1.0), 0.0,
				TrafficModels.ARR_PAINT[intPaint].srgb_to_linear())


# ---------------------------------------------------------------- the holes and the range

static func _holes(objPart: Part) -> void:
	for objHole: CityGolf.Hole in objPart.objCourse.arrHoles:
		var colNeon: Color = ARR_NEON[objHole.intNumber % ARR_NEON.size()]
		if objPart.owns(objHole.vc2Green):
			var vc2Pin: Vector2 = objHole.vc2Green + Vector2(objPart.objCourse.roll(50, objHole.intNumber) - 0.5, objPart.objCourse.roll(51, objHole.intNumber) - 0.5) * 9.0
			objPart.box(objPart.objLow, vc2Pin, 1.5, Vector3(0.07, 3.0, 0.07), COL_WHITE)
			objPart.box(objPart.objLow, vc2Pin + Vector2(0.55, 0.0), 2.65, Vector3(1.05, 0.65, 0.05), colNeon)
			objPart.box(objPart.objFine, vc2Pin, 0.02, Vector3(0.5, 0.05, 0.5), colNeon)
		if objPart.owns(objHole.vc2Tee):
			# The tee's sign, its number lit on both faces, and two markers.
			var fltWay: float = signf(objHole.direction().x)
			var vc2Sign: Vector2 = objHole.vc2Tee + Vector2(-fltWay * 4.0, 5.2)
			objPart.box(objPart.objLow, vc2Sign, 0.95, Vector3(0.14, 1.9, 1.3), COL_POST, true)
			for fltFace: float in [-1.0, 1.0]:
				_digit(objPart, vc2Sign, fltFace, objHole.intNumber, colNeon)
			for fltSide: float in [-2.6, 2.6]:
				objPart.box(objPart.objFine, objHole.vc2Tee + Vector2(fltWay * 1.5, fltSide), 0.12, Vector3(0.25, 0.25, 0.25), colNeon)


## A digit in lit strokes on one face of a tee's sign.
static func _digit(objPart: Part, vc2Sign: Vector2, fltFace: float, intDigit: int, colIn: Color) -> void:
	# To the right as you read it, up, wide, high: the strokes of CityAirportMesh.ARR_DIGITS.
	const ARR_STROKES: Array[Vector4] = [Vector4(0.0, 0.5, 0.5, 0.1), Vector4(0.22, 0.25, 0.1, 0.5), Vector4(0.22, -0.25, 0.1, 0.5), Vector4(0.0, -0.5, 0.5, 0.1),
		Vector4(-0.22, -0.25, 0.1, 0.5), Vector4(-0.22, 0.25, 0.1, 0.5), Vector4(0.0, 0.0, 0.5, 0.1)]
	for intK: int in range(7):
		if (CityAirportMesh.ARR_DIGITS[intDigit % 10] >> intK) & 1 == 0:
			continue
		var vc4S: Vector4 = ARR_STROKES[intK]
		var vc3At: Vector3 = Vector3(vc2Sign.x + fltFace * 0.08, objPart.objCourse.height(vc2Sign) + 1.2 + vc4S.y, vc2Sign.y - fltFace * vc4S.x)
		CityPlaceholders.box(objPart.objFine, objPart.xfSite, vc3At, Vector3(0.04, vc4S.w, vc4S.z), colIn)


## The driving range: a row of bays under a roof, lit targets out on the grass, floodlights and a high net round it.
static func _range(objPart: Part) -> void:
	var fltTee: float = CityGolf.FLT_RANGE_TEE
	var fltNear: float = CityGolf.FLT_RANGE_NEAR - 6.0
	var fltFar: float = CityGolf.FLT_RANGE_FAR + 4.0
	var fltEnd: float = -objPart.objCourse.vc2Half.x + 24.0
	const INT_BAYS: int = 14
	for intI: int in range(INT_BAYS):
		var fltAt: float = lerpf(fltFar, fltNear, (float(intI) + 0.5) / float(INT_BAYS))
		var fltWide: float = (fltNear - fltFar) / float(INT_BAYS)
		if not objPart.owns(Vector2(fltTee, fltAt)):
			continue
		objPart.box(objPart.objLow, Vector2(fltTee + 1.5, fltAt), 0.06, Vector3(6.0, 0.16, fltWide), COL_PATH, true)
		objPart.box(objPart.objLow, Vector2(fltTee + 1.5, fltAt), 3.1, Vector3(7.0, 0.25, fltWide), COL_ROOF, true)
		objPart.box(objPart.objFine, Vector2(fltTee - 1.6, fltAt), 2.92, Vector3(0.25, 0.1, fltWide - 0.6), COL_FLOOD)
		objPart.box(objPart.objFine, Vector2(fltTee - 0.4, fltAt), 0.16, Vector3(1.6, 0.04, 1.6), COL_GREEN)
		objPart.box(objPart.objFine, Vector2(fltTee + 0.5, fltAt - fltWide * 0.5), 0.65, Vector3(2.6, 1.1, 0.08), COL_WHITE)
		if intI % 3 == 0:
			objPart.box(objPart.objLow, Vector2(fltTee + 4.4, fltAt - fltWide * 0.5), 1.55, Vector3(0.22, 3.0, 0.22), COL_POST, true)
	for intI: int in range(4):
		# Four targets, further and further out: a lit ring round a pole.
		var vc2At: Vector2 = Vector2(lerpf(fltTee - 45.0, fltEnd + 20.0, float(intI) / 3.0), lerpf(fltFar + 16.0, fltNear - 16.0, objPart.objCourse.roll(52, intI)))
		if not objPart.owns(vc2At):
			continue
		var colNeon: Color = ARR_NEON[intI % ARR_NEON.size()]
		for intK: int in range(16):
			var vc2A: Vector2 = Vector2.RIGHT.rotated(TAU * float(intK) / 16.0)
			var vc2B: Vector2 = Vector2.RIGHT.rotated(TAU * float(intK + 1) / 16.0)
			_drape(objPart, PackedVector2Array([vc2At + vc2A * 5.4, vc2At + vc2A * 6.2, vc2At + vc2B * 6.2, vc2At + vc2B * 5.4]), 0.06, colNeon)
		objPart.box(objPart.objLow, vc2At, 1.6, Vector3(0.1, 3.2, 0.1), COL_WHITE)
		objPart.box(objPart.objLow, vc2At, 3.0, Vector3(0.1, 0.9, 1.4), colNeon)
	# The net: along the holes' side, across the far end, and along the road's side.
	_net(objPart, Vector2(fltTee, fltFar - 5.0), Vector2(fltEnd, fltFar - 5.0))
	_net(objPart, Vector2(fltEnd, fltFar - 5.0), Vector2(fltEnd, fltNear + 7.0))
	_net(objPart, Vector2(fltEnd, fltNear + 7.0), Vector2(fltTee, fltNear + 7.0))


static func _net(objPart: Part, vc2A: Vector2, vc2B: Vector2) -> void:
	var intParts: int = ceili(vc2A.distance_to(vc2B) / 16.0)
	var vc2D: Vector2 = (vc2B - vc2A) / float(intParts)
	for intI: int in range(intParts):
		var vc2At: Vector2 = vc2A + vc2D * float(intI)
		if not objPart.owns(vc2At + vc2D * 0.5):
			continue
		objPart.box(objPart.objLow, vc2At, FLT_NET * 0.5, Vector3(0.3, FLT_NET, 0.3), COL_POST, true)
		if intI % 3 == 0:
			objPart.box(objPart.objLow, vc2At, FLT_NET, Vector3(1.2, 0.5, 1.2), COL_FLOOD)
		for intK: int in range(9):
			objPart.box(objPart.objFine, vc2At + vc2D * 0.5, 0.6 + float(intK) * 1.5, Vector3(absf(vc2D.x) + 0.03, 0.03, absf(vc2D.y) + 0.03), COL_POST)
		for intK: int in range(1, 8):
			objPart.box(objPart.objFine, vc2At + vc2D * float(intK) / 8.0, FLT_NET * 0.5, Vector3(0.03, FLT_NET, 0.03), COL_POST)


# ---------------------------------------------------------------- the clubhouse

## In its lot's own frame (CityLandmarkMesh.Site): x along its front, z out of it. A long low house with a glass
## middle that looks out both ways, a veranda all round, and the carts by its side.
static func clubhouse(objHouse: CityLandmarkMesh.Site) -> void:
	var fltW: float = objHouse.fltW
	var fltD: float = objHouse.fltD
	CityLandmarkMesh._mass(objHouse, CityLandmarkMesh._rect(objHouse, 0.0, 0.0, fltW - 7.0, fltD - 6.0), 0.0, 3.8, COL_WALL, CityBuildings.WindowStyle.SHOP)
	CityLandmarkMesh._loft(objHouse, CityLandmarkMesh._rect(objHouse, 0.0, 0.0, fltW, fltD), CityLandmarkMesh._rect(objHouse, 0.0, 0.0, fltW - 14.0, 1.0), 3.8, 6.6, COL_ROOF, true, true)
	# The middle, higher, glass under its own roof.
	CityLandmarkMesh._mass(objHouse, CityLandmarkMesh._rect(objHouse, 0.0, 0.0, 13.0, fltD - 3.0), 0.0, 6.0, COL_WALL.lightened(0.15), CityBuildings.WindowStyle.TOWER)
	CityLandmarkMesh._loft(objHouse, CityLandmarkMesh._rect(objHouse, 0.0, 0.0, 16.0, fltD), CityLandmarkMesh._rect(objHouse, 0.0, 0.0, 1.0, fltD - 5.0), 6.0, 9.6, COL_ROOF.lightened(0.06), true, true)
	for fltWay: float in [-1.0, 1.0]:
		for intI: int in range(9):
			var fltX: float = (float(intI) - 4.0) * (fltW - 1.4) / 8.0
			CityLandmarkMesh._box(objHouse, false, Vector3(fltX, 1.9, fltWay * (fltD * 0.5 - 0.6)), Vector3(0.24, 3.8, 0.24), COL_WOOD)
			if intI < 8:
				CityLandmarkMesh._box(objHouse, false, Vector3(fltX + (fltW - 1.4) / 16.0, 3.55, fltWay * (fltD * 0.5 - 1.6)), Vector3(0.5, 0.16, 0.5), COL_LAMP)
	# The name over the door, and the flag in front of it.
	CityLandmarkMesh._box(objHouse, false, Vector3(0.0, 4.9, fltD * 0.5 - 1.2), Vector3(9.0, 0.9, 0.2), Color(0.1, 0.9, 1.0, 2.6))
	CityLandmarkMesh._way_in(objHouse, 0.0, fltD * 0.5 - 1.5, 3.0, 2.8)
	for intI: int in range(6):
		_cart(objHouse, Vector2(fltW * 0.5 + 3.0 + float(intI % 3) * 2.2, -5.0 + floorf(float(intI) / 3.0) * 3.8), ARR_NEON[intI % ARR_NEON.size()])


## A parked golf cart.
static func _cart(objHouse: CityLandmarkMesh.Site, vc2At: Vector2, colTrim: Color) -> void:
	const FLT_FLOOR: float = -CityLandmarkMesh.Y_SLAB
	var vc3At: Vector3 = Vector3(vc2At.x, FLT_FLOOR, vc2At.y)
	CityLandmarkMesh._box(objHouse, false, vc3At + Vector3(0.0, 0.5, 0.0), Vector3(1.2, 0.35, 2.4), COL_WHITE)
	CityLandmarkMesh._box(objHouse, false, vc3At + Vector3(0.0, 0.85, 0.35), Vector3(1.1, 0.5, 0.6), COL_WOOD)
	CityLandmarkMesh._box(objHouse, false, vc3At + Vector3(0.0, 1.95, 0.1), Vector3(1.2, 0.08, 1.7), COL_WHITE)
	CityLandmarkMesh._box(objHouse, false, vc3At + Vector3(0.0, 0.5, -1.22), Vector3(1.0, 0.1, 0.04), Color(colTrim.r, colTrim.g, colTrim.b, 1.5))
	for vc2Post: Vector2 in CityAirports.ARR_QUARTERS:
		CityLandmarkMesh._box(objHouse, false, vc3At + Vector3(vc2Post.x * 0.55, 1.3, 0.1 + vc2Post.y * 0.8), Vector3(0.05, 1.3, 0.05), COL_POST)
		CityLandmarkMesh._box(objHouse, false, vc3At + Vector3(vc2Post.x * 0.5, 0.22, vc2Post.y * 0.8), Vector3(0.18, 0.44, 0.44), COL_POST)
	objHouse.objCol.prism(CityLandmarkMesh._rect(objHouse, vc2At.x, vc2At.y, 1.2, 2.4), 0.0, 1.9, Color.WHITE, Color.WHITE, false, 0.0)


# ---------------------------------------------------------------- trees

## Thick round the edge, and in clumps between the holes.
static func _trees(objPart: Part) -> void:
	if objPart.objLow.objInstances == null:
		return
	var objCourse: CityGolf = objPart.objCourse
	var intCols: int = floori(objCourse.vc2Half.x * 2.0 / FLT_TREE_STEP)
	var intRows: int = floori(objCourse.vc2Half.y * 2.0 / FLT_TREE_STEP)
	for intJ: int in range(intRows):
		for intI: int in range(intCols):
			var intId: int = intJ * intCols + intI
			var vc2At: Vector2 = Vector2(float(intI) + 0.2 + 0.6 * objCourse.roll(60, intId), float(intJ) + 0.2 + 0.6 * objCourse.roll(61, intId)) * FLT_TREE_STEP - objCourse.vc2Half
			var fltIn: float = minf(objCourse.vc2Half.x - absf(vc2At.x), objCourse.vc2Half.y - absf(vc2At.y))
			var fltClump: float = 0.5 + 0.5 * sin(vc2At.x / 21.0 + objCourse.roll(62) * TAU) * cos(vc2At.y / 17.0 + objCourse.roll(63) * TAU)
			if objCourse.roll(64, intId) > (0.8 if fltIn < 12.0 else 0.15 + 0.6 * fltClump) or not objPart.owns(vc2At) or not objCourse.is_wooded(vc2At):
				continue
			var strKind: String = CityInstanceKinds.BROADLEAF
			var fltKind: float = objCourse.roll(65, intId)
			if fltKind < 0.2:
				strKind = CityInstanceKinds.BUSH
			elif fltKind < 0.5:
				strKind = CityInstanceKinds.PINE
			var fltSize: float = 0.85 + objCourse.roll(66, intId) * 0.7
			var fltShade: float = 0.8 + objCourse.roll(67, intId) * 0.35
			var vc2In: Vector2 = objPart.objSite.in_cell(objPart.objData, vc2At)
			objPart.objLow.instance(strKind, Transform3D(Basis(Vector3.UP, objCourse.roll(68, intId) * TAU).scaled(Vector3.ONE * fltSize),
				Vector3(vc2In.x, objCourse.height(vc2At), vc2In.y)), Color(fltShade, fltShade, fltShade, 1.0))
