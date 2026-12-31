class_name CityAirportMesh
extends RefCounted
## Builds the airports and skyports (M6; CityAirports says where), on a worker thread. Every
## district an airport lies in builds its own part: the ground is cut at the district's outline,
## and each building, light and piece of wall belongs to the district its middle is in.
##
## All of it is in the site's own frame, like a landmark's (CityLandmarkMesh, whose parts are
## used here): x along the runway, z out of the front (the terminal's side), 0, 0 the middle,
## heights over the levelled ground. No aircraft or vehicles are shown (Jyve, 2026-12-24), and
## the gates stand open, so the runway, taxiways and hangars can be driven on.

## The ground's layers over the district's asphalt, metres (nothing to bump over).
const Y_GRASS: float = 0.03
const Y_PAVED: float = 0.05
const Y_RUNWAY: float = 0.065
const Y_PAINT: float = 0.085
const COL_GRASS: Color = Color(0.09, 0.17, 0.08, 0.01)
const COL_APRON: Color = Color(0.3, 0.3, 0.31, 0.0)
const COL_TAXI: Color = Color(0.2, 0.2, 0.215, 0.0)
const COL_RUNWAY: Color = Color(0.11, 0.11, 0.12, 0.0)
const COL_PAINT: Color = Color(0.85, 0.85, 0.82, 0.2)
const COL_YELLOW: Color = Color(0.95, 0.72, 0.15, 0.25)
const COL_WALL: Color = Color(0.36, 0.36, 0.38, 0.0)
const COL_WALL_TOP: Color = Color(0.2, 0.21, 0.23, 0.0)
const COL_FENCE: Color = Color(0.4, 0.43, 0.46, 0.02)
const COL_SHELL: Color = Color(0.42, 0.46, 0.5, 0.01)
const COL_GLASS: Color = Color(0.62, 0.86, 1.0, 0.55)
const COL_LIGHT_WHITE: Color = Color(1.0, 0.95, 0.85, 4.0)
const COL_LIGHT_BLUE: Color = Color(0.15, 0.35, 1.0, 4.0)
const COL_LIGHT_GREEN: Color = Color(0.1, 1.0, 0.35, 4.0)
const COL_LIGHT_RED: Color = Color(1.0, 0.08, 0.04, 4.0)
const COL_BARRIER: Color = Color(0.85, 0.1, 0.07, 0.3)

## The middle of the signboard over a landing pad's fuel post, metres up (GarageService writes on it).
const FLT_BOARD: float = 3.4
const COL_POST: Color = Color(0.72, 0.5, 0.06, 0.02)
const FLT_WALL_HEIGHT: float = 5.0
const FLT_GATE_HALF: float = 7.0
const FLT_RUNWAY_WIDTH: float = 45.0
const FLT_TAXI_T: float = -30.0
const FLT_TAXI_WIDTH: float = 20.0
## The apron, from the taxiway's side to the buildings, and the road inside the wall.
const FLT_APRON_FROM: float = 0.0
const FLT_APRON_TO: float = 84.0
const FLT_INNER_ROAD: float = 9.0
const FLT_INNER_WIDTH: float = 7.0
const FLT_HANGAR_RADIUS: float = 26.0
const FLT_HANGAR_DEPTH: float = 52.0

## Which strokes make each digit: top, top right, bottom right, bottom, bottom left, top left, middle.
const ARR_DIGITS: Array[int] = [0b0111111, 0b0000110, 0b1011011, 0b1001111, 0b1100110, 0b1101101, 0b1111101, 0b0000111, 0b1111111, 0b1101111]


## The part of one site in one district.
class Part:
	extends RefCounted
	var objSite: CityAirports.Site
	var objData: CityCellData
	## The frame the buildings are made in.
	var objFrame: CityLandmarkMesh.Site
	var objGround: CityMeshBuilder
	var objPaint: CityMeshBuilder
	## Lights and small parts seen from a good way off.
	var objLow: CityMeshBuilder

	func owns(fltS: float, fltT: float) -> bool:
		return CityGeom.contains_convex(objData.pckPolygon, objSite.in_cell(objData, Vector2(fltS, fltT)))


static func build(objData: CityCellData, dicB: Dictionary[String, CityMeshBuilder]) -> void:
	for varSite: Variant in objData.arrLowSites:
		var objSite: CityAirports.Site = varSite
		if objSite.intKind == CityAirports.Kind.GOLF or not objSite.dicCells.has(objData.vc2iCell):
			continue
		var objPart: Part = Part.new()
		objPart.objSite = objSite
		objPart.objData = objData
		objPart.objGround = dicB["slabs"]
		objPart.objPaint = dicB["markings"]
		objPart.objLow = dicB["low"]
		var objFrame: CityLandmarkMesh.Site = CityLandmarkMesh.Site.new()
		var vc2Mid: Vector2 = objSite.in_cell(objData, Vector2.ZERO)
		objFrame.xfSite = Transform3D(Basis(Vector3(objSite.vc2Along.x, 0.0, objSite.vc2Along.y), Vector3.UP,
			Vector3(objSite.vc2Front.x, 0.0, objSite.vc2Front.y)), Vector3(vc2Mid.x, 0.0, vc2Mid.y))
		objFrame.objBig = dicB["tall"]
		objFrame.objFine = dicB["details"]
		objFrame.objCol = dicB["collision"]
		objFrame.fltLit = 0.7
		objFrame.intSeed = objSite.intSeed
		objPart.objFrame = objFrame
		var arrUsed: Array[CityMeshBuilder] = [objPart.objGround, objPart.objPaint, objPart.objLow, objFrame.objBig, objFrame.objFine, objFrame.objCol]
		for objB: CityMeshBuilder in arrUsed:
			objB.fltPad = objSite.fltLevel
		if objSite.intKind == CityAirports.Kind.AIRPORT:
			_airport(objPart)
		else:
			_skyport(objPart)
		for objB: CityMeshBuilder in arrUsed:
			objB.clear_pad()


# ---------------------------------------------------------------- parts

## A flat rectangle of ground from (s0, t0) to (s1, t1), cut to the district.
static func _flat(objPart: Part, objOut: CityMeshBuilder, fltS0: float, fltS1: float, fltT0: float, fltT1: float, fltY: float, colIn: Color) -> void:
	var pckRect: PackedVector2Array = PackedVector2Array()
	for vc2P: Vector2 in [Vector2(fltS0, fltT0), Vector2(fltS1, fltT0), Vector2(fltS1, fltT1), Vector2(fltS0, fltT1)]:
		pckRect.append(objPart.objSite.in_cell(objPart.objData, vc2P))
	var pckIn: PackedVector2Array = CityGeom.clip_convex(pckRect, objPart.objData.pckPolygon)
	if pckIn.size() >= 3:
		objOut.flat(pckIn, fltY, colIn)


static func _paint(objPart: Part, fltS0: float, fltS1: float, fltT0: float, fltT1: float, colIn: Color) -> void:
	_flat(objPart, objPart.objPaint, minf(fltS0, fltS1), maxf(fltS0, fltS1), minf(fltT0, fltT1), maxf(fltT0, fltT1), Y_PAINT, colIn)


## A flat ring (or, from 0, a disc) of ground.
static func _ring(objPart: Part, objOut: CityMeshBuilder, vc2At: Vector2, fltR0: float, fltR1: float, fltY: float, colIn: Color) -> void:
	const INT_SIDES: int = 28
	for intI: int in range(INT_SIDES):
		var vc2A: Vector2 = Vector2.RIGHT.rotated(TAU * float(intI) / float(INT_SIDES))
		var vc2B: Vector2 = Vector2.RIGHT.rotated(TAU * float(intI + 1) / float(INT_SIDES))
		var pckQ: PackedVector2Array = PackedVector2Array()
		for vc2P: Vector2 in [vc2At + vc2A * fltR0, vc2At + vc2A * fltR1, vc2At + vc2B * fltR1, vc2At + vc2B * fltR0]:
			pckQ.append(objPart.objSite.in_cell(objPart.objData, vc2P))
		if fltR0 <= 0.0:
			pckQ.remove_at(3)
		objOut.flat(pckQ, fltY, colIn)


## A box with its middle at (s, y, t), if that is in the district.
static func _box(objPart: Part, objOut: CityMeshBuilder, vc3At: Vector3, vc3Size: Vector3, colIn: Color) -> void:
	if objPart.owns(vc3At.x, vc3At.z):
		CityPlaceholders.box(objOut, objPart.objFrame.xfSite, vc3At, vc3Size, colIn)


## A ground light on a short post.
static func _light(objPart: Part, fltS: float, fltT: float, colIn: Color) -> void:
	_box(objPart, objPart.objLow, Vector3(fltS, 0.35, fltT), Vector3(0.4, 0.5, 0.4), colIn)


## A tall mast with floodlights.
static func _mast(objPart: Part, fltS: float, fltT: float, fltH: float) -> void:
	_box(objPart, objPart.objLow, Vector3(fltS, fltH * 0.5, fltT), Vector3(0.4, fltH, 0.4), COL_WALL_TOP)
	_box(objPart, objPart.objLow, Vector3(fltS, fltH, fltT), Vector3(3.2, 0.7, 0.8), COL_LIGHT_WHITE)


## A straight wall (or, for a skyport, a fence) from one spot to another, in pieces.
static func _wall(objPart: Part, vc2A: Vector2, vc2B: Vector2, bolFence: bool) -> void:
	var fltLen: float = vc2A.distance_to(vc2B)
	if fltLen < 0.1:
		return
	var vc2D: Vector2 = (vc2B - vc2A) / fltLen
	var bolAlong: bool = absf(vc2D.x) > 0.5
	var intParts: int = maxi(1, roundi(fltLen / (4.0 if bolFence else 12.0)))
	var fltPart: float = fltLen / float(intParts)
	for intI: int in range(intParts):
		var vc2M: Vector2 = vc2A + vc2D * ((float(intI) + 0.5) * fltPart)
		if not objPart.owns(vc2M.x, vc2M.y):
			continue
		var fltH: float = 2.8 if bolFence else FLT_WALL_HEIGHT
		if bolFence:
			for fltY: float in [0.3, 1.5, 2.7]:
				_box(objPart, objPart.objLow, Vector3(vc2M.x, fltY, vc2M.y), Vector3(fltPart, 0.07, 0.07) if bolAlong else Vector3(0.07, 0.07, fltPart), COL_FENCE)
			_box(objPart, objPart.objLow, Vector3(vc2M.x, fltH * 0.5, vc2M.y), Vector3(0.12, fltH, 0.12), COL_FENCE)
			# Its wires, close up.
			for intW: int in range(1, 8):
				var vc2W: Vector2 = vc2M + vc2D * ((float(intW) / 8.0 - 0.5) * fltPart)
				_box(objPart, objPart.objFrame.objFine, Vector3(vc2W.x, 1.5, vc2W.y), Vector3(0.03, 2.4, 0.03), COL_FENCE)
		else:
			_box(objPart, objPart.objFrame.objBig, Vector3(vc2M.x, fltH * 0.5 - 0.2, vc2M.y),
				Vector3(fltPart, fltH + 0.4, 0.5) if bolAlong else Vector3(0.5, fltH + 0.4, fltPart), COL_WALL)
			_box(objPart, objPart.objFrame.objBig, Vector3(vc2M.x, fltH + 0.1, vc2M.y),
				Vector3(fltPart, 0.3, 0.8) if bolAlong else Vector3(0.8, 0.3, fltPart), COL_WALL_TOP)
			if intI % 2 == 0:
				_box(objPart, objPart.objLow, Vector3(vc2M.x, fltH + 0.45, vc2M.y), Vector3(0.5, 0.4, 0.5), Color(1.0, 0.7, 0.35, 2.5))
		var vc2Size: Vector2 = Vector2(fltPart, 0.5) if bolAlong else Vector2(0.5, fltPart)
		objPart.objFrame.objCol.prism(CityLandmarkMesh._rect(objPart.objFrame, vc2M.x, vc2M.y, vc2Size.x, vc2Size.y), -0.2, fltH, Color.WHITE, Color.WHITE, false, 0.0)


## The wall all round, open at the gates and (airports) where the terminal's forecourt is.
static func _walls(objPart: Part, bolFence: bool, fltOpenFrom: float, fltOpenTo: float) -> void:
	var vc2H: Vector2 = objPart.objSite.vc2Half
	for fltSide: float in [1.0, -1.0]:
		var arrCuts: Array[Vector2] = []
		for vc2Gate: Vector2 in objPart.objSite.arrGates:
			if vc2Gate.y == fltSide:
				arrCuts.append(Vector2(vc2Gate.x - FLT_GATE_HALF, vc2Gate.x + FLT_GATE_HALF))
		if fltSide > 0.0 and fltOpenTo > fltOpenFrom:
			arrCuts.append(Vector2(fltOpenFrom, fltOpenTo))
		arrCuts.sort()
		var fltAt: float = -vc2H.x
		for vc2Cut: Vector2 in arrCuts:
			_wall(objPart, Vector2(fltAt, fltSide * vc2H.y), Vector2(vc2Cut.x, fltSide * vc2H.y), bolFence)
			fltAt = vc2Cut.y
		_wall(objPart, Vector2(fltAt, fltSide * vc2H.y), Vector2(vc2H.x, fltSide * vc2H.y), bolFence)
		_wall(objPart, Vector2(fltSide * vc2H.x, -vc2H.y), Vector2(fltSide * vc2H.x, vc2H.y), bolFence)


## A gate with its checkpoint: open, the barriers up. The way through is paved from the public
## road to the road inside.
static func _gate(objPart: Part, vc2Gate: Vector2, fltInTo: float) -> void:
	var fltS: float = vc2Gate.x
	var fltWay: float = vc2Gate.y
	var fltWall: float = objPart.objSite.vc2Half.y * fltWay
	var fltRoad: float = fltWall + fltWay * (CityAirports.FLT_ROAD_OUT - CityAirports.FLT_ROAD_WIDTH * 0.5 + 0.3)
	_flat(objPart, objPart.objGround, fltS - FLT_GATE_HALF + 0.6, fltS + FLT_GATE_HALF - 0.6, minf(fltRoad, fltInTo), maxf(fltRoad, fltInTo), Y_PAVED, COL_TAXI)
	var fltIn: float = fltWall - fltWay * 5.0
	if not objPart.owns(fltS, fltIn):
		return
	var objBig: CityMeshBuilder = objPart.objFrame.objBig
	var xfAt: Transform3D = objPart.objFrame.xfSite
	for fltSide: float in [-1.0, 1.0]:
		CityPlaceholders.box(objBig, xfAt, Vector3(fltS + fltSide * FLT_GATE_HALF, 3.1, fltWall), Vector3(1.2, 6.4, 1.2), COL_WALL_TOP)
		CityPlaceholders.box(objBig, xfAt, Vector3(fltS + fltSide * FLT_GATE_HALF, 6.5, fltWall), Vector3(0.7, 0.5, 0.7), COL_LIGHT_GREEN)
		# The barrier, up, in red and white.
		for intI: int in range(5):
			var fltUp: float = 1.2 + float(intI) * 1.1
			CityPlaceholders.box_turned(objPart.objLow, xfAt, Basis(Vector3.BACK, fltSide * 0.25), Vector3(fltS + fltSide * (1.3 + float(intI) * 0.28), fltUp, fltIn),
				Vector3(0.14, 1.12, 0.14), COL_BARRIER if intI % 2 == 0 else COL_PAINT)
	# The guards' booth between the lanes, under a lit roof.
	CityPlaceholders.box(objBig, xfAt, Vector3(fltS, 0.65, fltIn), Vector3(1.8, 1.3, 3.6), COL_WALL)
	CityPlaceholders.box(objBig, xfAt, Vector3(fltS, 1.9, fltIn), Vector3(1.7, 1.2, 3.5), COL_GLASS)
	CityPlaceholders.box(objBig, xfAt, Vector3(fltS, 2.65, fltIn), Vector3(2.0, 0.3, 3.8), COL_WALL_TOP)
	CityPlaceholders.box(objBig, xfAt, Vector3(fltS, 5.6, fltIn), Vector3(FLT_GATE_HALF * 2.0 + 1.0, 0.45, 6.5), COL_WALL_TOP)
	CityPlaceholders.box(objPart.objLow, xfAt, Vector3(fltS, 5.32, fltIn), Vector3(FLT_GATE_HALF * 2.0 - 1.0, 0.1, 0.8), COL_LIGHT_WHITE)
	for vc2Post: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
		CityPlaceholders.box(objBig, xfAt, Vector3(fltS + vc2Post.x * FLT_GATE_HALF, 2.7, fltIn + vc2Post.y * 2.9), Vector3(0.35, 5.6, 0.35), COL_WALL_TOP)
	objPart.objFrame.objCol.prism(CityLandmarkMesh._rect(objPart.objFrame, fltS, fltIn, 1.8, 3.6), -0.2, 2.8, Color.WHITE, Color.WHITE, false, 0.0)


# ---------------------------------------------------------------- an airport

static func _airport(objPart: Part) -> void:
	var objSite: CityAirports.Site = objPart.objSite
	var vc2H: Vector2 = objSite.vc2Half
	var fltOut: float = CityAirports.FLT_ROAD_OUT - CityAirports.FLT_ROAD_WIDTH * 0.5
	_flat(objPart, objPart.objGround, -vc2H.x - fltOut, vc2H.x + fltOut, -vc2H.y - fltOut, vc2H.y + fltOut, Y_GRASS, COL_GRASS)
	_runway(objPart)
	_taxiways(objPart)
	_inner_road(objPart)
	_walls(objPart, false, objSite.fltTerminal - CityAirports.FLT_FORECOURT_HALF, objSite.fltTerminal + CityAirports.FLT_FORECOURT_HALF)
	for vc2Gate: Vector2 in objSite.arrGates:
		_gate(objPart, vc2Gate, (vc2H.y - FLT_INNER_ROAD) * vc2Gate.y)
	_forecourt(objPart)
	if objPart.owns(objSite.fltTerminal, CityAirports.FLT_BUILDING_T):
		_terminal(objPart)
	for fltHangar: float in objSite.pckHangars:
		if objPart.owns(fltHangar, CityAirports.FLT_BUILDING_T):
			_hangar(objPart, fltHangar)
	if objPart.owns(objSite.fltTower, CityAirports.FLT_BUILDING_T):
		_tower(objPart, objSite.fltTower)
	_tower_pads(objPart)
	DockingSpires.at_airport(objPart)


static func _runway(objPart: Part) -> void:
	var fltT: float = CityAirports.FLT_RUNWAY_T
	var fltHalf: float = CityAirports.FLT_RUNWAY_HALF
	var fltW: float = FLT_RUNWAY_WIDTH * 0.5
	_flat(objPart, objPart.objGround, -fltHalf - 45.0, fltHalf + 45.0, fltT - fltW - 4.0, fltT + fltW + 4.0, Y_PAVED, COL_TAXI)
	_flat(objPart, objPart.objGround, -fltHalf, fltHalf, fltT - fltW, fltT + fltW, Y_RUNWAY, COL_RUNWAY)
	for fltSide: float in [-1.0, 1.0]:
		_paint(objPart, -fltHalf, fltHalf, fltT + fltSide * (fltW - 1.0), fltT + fltSide * (fltW - 1.9), COL_PAINT)
	var fltS: float = -fltHalf + 130.0
	while fltS < fltHalf - 130.0:
		_paint(objPart, fltS, fltS + 30.0, fltT - 0.45, fltT + 0.45, COL_PAINT)
		fltS += 50.0
	for fltEnd: float in [-1.0, 1.0]:
		# Going away from this end is the way a plane lands on it.
		var fltWay: float = -fltEnd
		for intI: int in range(6):
			for fltSide: float in [-1.0, 1.0]:
				var fltAt: float = fltT + fltSide * (3.0 + float(intI) * 3.0)
				_paint(objPart, fltEnd * (fltHalf - 6.0), fltEnd * (fltHalf - 36.0), fltAt - 0.9, fltAt + 0.9, COL_PAINT)
		for fltSide: float in [-1.0, 1.0]:
			_paint(objPart, fltEnd * (fltHalf - 300.0), fltEnd * (fltHalf - 345.0), fltT + fltSide * 5.0, fltT + fltSide * 11.0, COL_PAINT)
		_number(objPart, fltEnd, fltWay)
		for intI: int in range(16):
			var fltAt: float = fltT - fltW + (float(intI) + 0.5) * FLT_RUNWAY_WIDTH / 16.0
			_light(objPart, fltEnd * (fltHalf + 1.5), fltAt, COL_LIGHT_GREEN if intI % 2 == 0 else COL_LIGHT_RED)
		# The lit way in, as far as the wall.
		for intI: int in range(1, 6):
			for fltOff: float in [-6.0, -3.0, 0.0, 3.0, 6.0]:
				_light(objPart, fltEnd * (fltHalf + 6.0 + float(intI) * 13.0), fltT + fltOff, COL_LIGHT_WHITE)
		for intI: int in range(4):
			_light(objPart, fltEnd * (fltHalf - 310.0), fltT + fltWay * (fltW + 9.0 + float(intI) * 4.0), COL_LIGHT_WHITE if intI < 2 else COL_LIGHT_RED)
	for intI: int in range(27):
		for fltSide: float in [-1.0, 1.0]:
			_light(objPart, lerpf(-fltHalf, fltHalf, float(intI) / 26.0), fltT + fltSide * (fltW + 1.5), COL_LIGHT_WHITE)


## The runway's number at one end: its compass direction in tens of degrees.
static func _number(objPart: Part, fltEnd: float, fltWay: float) -> void:
	var vc2Dir: Vector2 = objPart.objSite.vc2Along * fltWay
	# North is -z.
	var intTens: int = posmod(roundi(rad_to_deg(atan2(vc2Dir.x, -vc2Dir.y)) / 10.0), 36)
	if intTens == 0:
		intTens = 36
	@warning_ignore("integer_division")
	var arrDigits: Array[int] = [intTens / 10, intTens % 10]
	for intD: int in range(2):
		var intStrokes: int = ARR_DIGITS[arrDigits[intD]]
		# Each stroke: its middle and size, to the right and up as the pilot sees it.
		var fltX: float = -4.0 if intD == 0 else 4.0
		var arrStrokes: Array[Vector4] = [Vector4(0.0, 6.0, 5.0, 1.4), Vector4(2.0, 3.0, 1.2, 6.0), Vector4(2.0, -3.0, 1.2, 6.0), Vector4(0.0, -6.0, 5.0, 1.4),
			Vector4(-2.0, -3.0, 1.2, 6.0), Vector4(-2.0, 3.0, 1.2, 6.0), Vector4(0.0, 0.0, 5.0, 1.4)]
		for intK: int in range(7):
			if (intStrokes >> intK) & 1 == 0:
				continue
			var vc4S: Vector4 = arrStrokes[intK]
			var fltUp: float = fltEnd * (CityAirports.FLT_RUNWAY_HALF - 58.0) + fltWay * vc4S.y
			var fltRight: float = CityAirports.FLT_RUNWAY_T + fltWay * (fltX + vc4S.x)
			_paint(objPart, fltUp - vc4S.w * 0.5, fltUp + vc4S.w * 0.5, fltRight - vc4S.z * 0.5, fltRight + vc4S.z * 0.5, COL_PAINT)


static func _taxiways(objPart: Part) -> void:
	var objSite: CityAirports.Site = objPart.objSite
	var fltT: float = FLT_TAXI_T
	var fltW: float = FLT_TAXI_WIDTH * 0.5
	var fltEnd: float = CityAirports.FLT_RUNWAY_HALF - 15.0
	_flat(objPart, objPart.objGround, -fltEnd - fltW, fltEnd + fltW, fltT - fltW, fltT + fltW, Y_PAVED, COL_TAXI)
	_paint(objPart, -fltEnd, fltEnd, fltT - 0.2, fltT + 0.2, COL_YELLOW)
	var fltEdge: float = CityAirports.FLT_RUNWAY_T + FLT_RUNWAY_WIDTH * 0.5
	for fltShare: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		var fltS: float = fltShare * fltEnd
		_flat(objPart, objPart.objGround, fltS - fltW, fltS + fltW, fltEdge, fltT, Y_PAVED, COL_TAXI)
		_paint(objPart, fltS - 0.2, fltS + 0.2, fltEdge + 2.0, fltT, COL_YELLOW)
		for fltHold: float in [16.0, 17.2]:
			_paint(objPart, fltS - fltW + 1.0, fltS + fltW - 1.0, fltEdge + fltHold, fltEdge + fltHold + 0.4, COL_YELLOW)
	for intI: int in range(54):
		var fltS: float = lerpf(-fltEnd, fltEnd, float(intI) / 53.0)
		_light(objPart, fltS, fltT + fltW + 1.0, COL_LIGHT_BLUE)
		if fmod(absf(fltS) + fltW, fltEnd * 0.5) > FLT_TAXI_WIDTH + 2.0:
			_light(objPart, fltS, fltT - fltW - 1.0, COL_LIGHT_BLUE)
	# The aprons by the terminal, the hangars and the tower, joined to the taxiway.
	var arrAprons: Array[Vector2] = [Vector2(objSite.fltTerminal - 95.0, objSite.fltTerminal + 95.0),
		Vector2(objSite.pckHangars[0] - 34.0, objSite.pckHangars[objSite.pckHangars.size() - 1] + 34.0)]
	for vc2Apron: Vector2 in arrAprons:
		_flat(objPart, objPart.objGround, vc2Apron.x, vc2Apron.y, FLT_APRON_FROM, FLT_APRON_TO, Y_PAVED, COL_APRON)
		for fltShare: float in [0.2, 0.8]:
			var fltS: float = lerpf(vc2Apron.x, vc2Apron.y, fltShare)
			_flat(objPart, objPart.objGround, fltS - fltW, fltS + fltW, fltT, FLT_APRON_FROM, Y_PAVED, COL_TAXI)
			_paint(objPart, fltS - 0.2, fltS + 0.2, fltT, FLT_APRON_FROM + 20.0, COL_YELLOW)
		_paint(objPart, vc2Apron.x + 6.0, vc2Apron.y - 6.0, FLT_APRON_FROM + 20.0, FLT_APRON_FROM + 20.4, COL_YELLOW)
		for fltS: float in [vc2Apron.x + 3.0, vc2Apron.y - 3.0]:
			_mast(objPart, fltS, FLT_APRON_TO - 4.0, 18.0)
	# A strip along the front of all the buildings joins the aprons (and the tower) up.
	var fltFrom: float = minf(minf(arrAprons[0].x, arrAprons[1].x), objSite.fltTower - 10.0)
	var fltTo: float = maxf(maxf(arrAprons[0].y, arrAprons[1].y), objSite.fltTower + 10.0)
	_flat(objPart, objPart.objGround, fltFrom, fltTo, FLT_APRON_TO - 14.0, FLT_APRON_TO, Y_PAVED, COL_APRON)
	# Stands marked out in front of the terminal.
	for intI: int in range(5):
		var fltS: float = objSite.fltTerminal + (float(intI) - 2.0) * 34.0
		_paint(objPart, fltS - 0.2, fltS + 0.2, FLT_APRON_FROM + 20.0, 62.0, COL_YELLOW)
		_paint(objPart, fltS - 3.0, fltS + 3.0, 61.6, 62.2, COL_YELLOW)


## The road just inside the wall, joining the gates to the aprons.
static func _inner_road(objPart: Part) -> void:
	var objSite: CityAirports.Site = objPart.objSite
	var fltS: float = objSite.vc2Half.x - FLT_INNER_ROAD
	var fltT: float = objSite.vc2Half.y - FLT_INNER_ROAD
	var fltW: float = FLT_INNER_WIDTH * 0.5
	_flat(objPart, objPart.objGround, -fltS - fltW, fltS + fltW, -fltT - fltW, -fltT + fltW, Y_PAVED, COL_TAXI)
	for fltSide: float in [-1.0, 1.0]:
		_flat(objPart, objPart.objGround, fltSide * fltS - fltW, fltSide * fltS + fltW, -fltT, fltT, Y_PAVED, COL_TAXI)
		# Along the front as far as the forecourt's wall, then in to the terminal's apron.
		var fltStop: float = objSite.fltTerminal + fltSide * (CityAirports.FLT_FORECOURT_HALF + 6.0)
		_flat(objPart, objPart.objGround, minf(fltStop - fltSide * fltW, fltSide * fltS), maxf(fltStop - fltSide * fltW, fltSide * fltS), fltT - fltW, fltT + fltW, Y_PAVED, COL_TAXI)
		_flat(objPart, objPart.objGround, fltStop - fltW, fltStop + fltW, FLT_APRON_TO - 10.0, fltT, Y_PAVED, COL_TAXI)
	# And past each side of the hangars.
	for fltAt: float in [objSite.pckHangars[0] - 33.0, objSite.pckHangars[objSite.pckHangars.size() - 1] + 33.0]:
		_flat(objPart, objPart.objGround, fltAt - 3.0, fltAt + 3.0, FLT_APRON_TO - 10.0, fltT, Y_PAVED, COL_TAXI)


## The terminal's public side: a paved forecourt open to the road, with the wall drawn in to the
## terminal's ends so the runway side stays shut.
static func _forecourt(objPart: Part) -> void:
	var objSite: CityAirports.Site = objPart.objSite
	var fltS: float = objSite.fltTerminal
	var fltHalf: float = CityAirports.FLT_FORECOURT_HALF
	var fltRoad: float = objSite.vc2Half.y + CityAirports.FLT_ROAD_OUT - CityAirports.FLT_ROAD_WIDTH * 0.5 + 0.3
	_flat(objPart, objPart.objGround, fltS - fltHalf, fltS + fltHalf, CityAirports.FLT_BUILDING_T, fltRoad, Y_PAVED, COL_APRON)
	for fltSide: float in [-1.0, 1.0]:
		_wall(objPart, Vector2(fltS + fltSide * fltHalf, CityAirports.FLT_BUILDING_T), Vector2(fltS + fltSide * fltHalf, objSite.vc2Half.y), false)
		_wall(objPart, Vector2(fltS + fltSide * CityAirports.FLT_TERMINAL_HALF, CityAirports.FLT_BUILDING_T), Vector2(fltS + fltSide * fltHalf, CityAirports.FLT_BUILDING_T), false)
	# Parking bays along the road, with ways in between them.
	for intI: int in range(49):
		var fltAt: float = fltS + (float(intI) - 24.0) * 2.8
		if absf(absf(fltAt - fltS) - 40.0) < 8.0:
			continue
		_paint(objPart, fltAt - 0.06, fltAt + 0.06, 163.0, 168.0, COL_PAINT)
	for fltOff: float in [-66.0, -22.0, 22.0, 66.0]:
		_mast(objPart, fltS + fltOff, 154.0, 9.0)


## The terminal: a glass hall under a row of arched roofs, with walkways out over the apron.
static func _terminal(objPart: Part) -> void:
	var objF: CityLandmarkMesh.Site = objPart.objFrame
	var fltS: float = objPart.objSite.fltTerminal
	var fltT: float = CityAirports.FLT_BUILDING_T
	var fltHalf: float = CityAirports.FLT_TERMINAL_HALF
	CityLandmarkMesh._mass(objF, CityLandmarkMesh._rect(objF, fltS, fltT, fltHalf * 2.0, 42.0), -0.4, 6.0, Color(0.5, 0.53, 0.57, 0.02), CityBuildings.WindowStyle.SHOP)
	CityLandmarkMesh._mass(objF, CityLandmarkMesh._rect(objF, fltS, fltT, fltHalf * 2.0 - 8.0, 36.0), 6.0, 10.0, Color(0.3, 0.38, 0.45, 0.03), CityBuildings.WindowStyle.TOWER)
	CityLandmarkMesh._box(objF, true, Vector3(fltS, 6.1, fltT), Vector3(fltHalf * 2.0 + 2.0, 0.5, 45.0), COL_SHELL.lightened(0.3))
	for intI: int in range(6):
		var fltAt: float = fltS + (float(intI) - 2.5) * 23.6
		CityLandmarkMesh._vault(objF, fltAt, fltT, 11.6, 40.0, 10.0, false, 4, COL_SHELL.lightened(0.35), COL_WALL_TOP)
		for fltWay: float in [-1.0, 1.0]:
			CityLandmarkMesh._vault_end(objF, fltAt, fltT + fltWay * 19.4, 11.2, 10.0, false, fltWay, COL_GLASS)
	objF.objCol.prism(CityLandmarkMesh._rect(objF, fltS, fltT, fltHalf * 2.0 - 8.0, 36.0), 10.0, 18.0, Color.WHITE, Color.WHITE, false, 0.0)
	# The canopy over the doors, and the airport's lit sign.
	var fltFront: float = fltT + 21.0
	CityLandmarkMesh._box(objF, true, Vector3(fltS, 5.0, fltFront + 5.0), Vector3(120.0, 0.6, 10.0), COL_WALL_TOP)
	CityLandmarkMesh._box(objF, true, Vector3(fltS, 4.65, fltFront + 5.0), Vector3(116.0, 0.1, 1.0), COL_LIGHT_WHITE)
	CityLandmarkMesh._box(objF, true, Vector3(fltS, 7.4, fltFront + 0.6), Vector3(46.0, 1.8, 0.5), Color(0.15, 0.75, 1.0, 3.0))
	for intI: int in range(9):
		CityLandmarkMesh._box(objF, true, Vector3(fltS + (float(intI) - 4.0) * 14.0, 2.3, fltFront + 9.3), Vector3(0.5, 5.0, 0.5), COL_SHELL)
	for fltOff: float in [-42.0, -14.0, 14.0, 42.0]:
		CityLandmarkMesh._way_in(objF, fltS + fltOff, fltFront, 6.0, 3.4)
	for intI: int in range(5):
		# The walkways to the stands, on legs, with nothing at the end of them.
		var fltAt: float = fltS + (float(intI) - 2.0) * 34.0
		CityLandmarkMesh._box(objF, true, Vector3(fltAt + 6.0, 4.4, fltT - 32.0), Vector3(3.2, 3.0, 24.0), COL_SHELL)
		CityLandmarkMesh._box(objF, true, Vector3(fltAt + 6.0, 4.6, fltT - 32.0), Vector3(3.3, 1.1, 23.0), COL_GLASS)
		CityLandmarkMesh._box(objF, true, Vector3(fltAt + 6.0, 4.4, fltT - 45.0), Vector3(4.6, 3.6, 4.0), COL_WALL_TOP)
		CityLandmarkMesh._box(objF, true, Vector3(fltAt + 6.0, 1.3, fltT - 44.0), Vector3(1.0, 3.2, 1.0), COL_WALL_TOP)
		CityLandmarkMesh._box(objF, true, Vector3(fltAt + 6.0, 6.6, fltT - 45.0), Vector3(0.6, 0.6, 0.6), COL_LIGHT_RED)


## An arched hangar, hollow and open towards the runway.
static func _hangar(objPart: Part, fltS: float) -> void:
	const INT_SIDES: int = 10
	var objF: CityLandmarkMesh.Site = objPart.objFrame
	var fltFront: float = CityAirports.FLT_BUILDING_T - FLT_HANGAR_DEPTH * 0.5 + 5.0
	var fltBack: float = fltFront + FLT_HANGAR_DEPTH - 5.0
	var fltR: float = FLT_HANGAR_RADIUS
	_flat(objPart, objPart.objGround, fltS - fltR, fltS + fltR, FLT_APRON_TO, fltBack, Y_PAVED, COL_APRON)
	for intI: int in range(INT_SIDES):
		var vc2A: Vector2 = Vector2.RIGHT.rotated(PI * float(intI) / float(INT_SIDES))
		var vc2B: Vector2 = Vector2.RIGHT.rotated(PI * float(intI + 1) / float(INT_SIDES))
		var vc3Out: Vector3 = Vector3(vc2A.x + vc2B.x, vc2A.y + vc2B.y, 0.0)
		for bolInner: bool in [false, true]:
			var fltAt: float = fltR - (0.5 if bolInner else 0.0)
			var arrQ: Array = [Vector3(fltS + vc2A.x * fltAt, vc2A.y * fltAt, fltFront), Vector3(fltS + vc2B.x * fltAt, vc2B.y * fltAt, fltFront),
				Vector3(fltS + vc2B.x * fltAt, vc2B.y * fltAt, fltBack), Vector3(fltS + vc2A.x * fltAt, vc2A.y * fltAt, fltBack)]
			CityPlaceholders.quad(objF.objBig, objF.xfSite, arrQ, -vc3Out if bolInner else vc3Out, COL_SHELL.darkened(0.25) if bolInner else COL_SHELL)
			if not bolInner:
				CityPlaceholders.quad(objF.objCol, objF.xfSite, arrQ, vc3Out, Color.WHITE)
			# The closed end, both faces.
			var vc3Way: Vector3 = Vector3(0.0, 0.0, -1.0 if bolInner else 1.0)
			CityPlaceholders.tri(objF.objBig, objF.xfSite, Vector3(fltS, 0.0, fltBack), Vector3(fltS + vc2A.x * fltR, vc2A.y * fltR, fltBack),
				Vector3(fltS + vc2B.x * fltR, vc2B.y * fltR, fltBack), vc3Way, COL_SHELL.darkened(0.35 if bolInner else 0.1))
		CityPlaceholders.tri(objF.objCol, objF.xfSite, Vector3(fltS, 0.0, fltBack), Vector3(fltS + vc2A.x * fltR, vc2A.y * fltR, fltBack),
			Vector3(fltS + vc2B.x * fltR, vc2B.y * fltR, fltBack), Vector3.BACK, Color.WHITE)
		# The mouth's rim.
		var vc3Lift: Vector3 = Vector3(0.0, -CityLandmarkMesh.Y_SLAB, 0.0)
		CityLandmarkMesh._bar(objF, true, Vector3(fltS + vc2A.x * (fltR - 0.2), vc2A.y * (fltR - 0.2), fltFront) + vc3Lift,
			Vector3(fltS + vc2B.x * (fltR - 0.2), vc2B.y * (fltR - 0.2), fltFront) + vc3Lift, 0.9, COL_WALL_TOP)
	for fltDeep: float in [10.0, 24.0, 38.0]:
		CityLandmarkMesh._box(objF, true, Vector3(fltS, 20.0, fltFront + fltDeep), Vector3(24.0, 0.3, 0.6), COL_LIGHT_WHITE)
	CityLandmarkMesh._box(objF, true, Vector3(fltS, fltR + 0.4, fltFront + 1.0), Vector3(0.6, 0.6, 0.6), COL_LIGHT_RED)


static func _tower(objPart: Part, fltS: float) -> void:
	var objF: CityLandmarkMesh.Site = objPart.objFrame
	var fltT: float = CityAirports.FLT_BUILDING_T
	CityLandmarkMesh._mass(objF, CityLandmarkMesh._rect(objF, fltS, fltT, 22.0, 16.0), -0.4, 7.0, Color(0.5, 0.53, 0.57, 0.02), CityBuildings.WindowStyle.OFFICE)
	CityLandmarkMesh._cone(objF, true, Vector3(fltS, 6.8, fltT), 4.2, 3.0, 35.0, 12, COL_SHELL.lightened(0.4))
	CityLandmarkMesh._cone(objF, true, Vector3(fltS, 41.8, fltT), 3.0, 6.0, 3.6, 12, COL_SHELL)
	CityLandmarkMesh._cone(objF, true, Vector3(fltS, 45.4, fltT), 6.0, 7.6, 4.2, 12, Color(0.5, 1.0, 0.8, 0.8))
	CityLandmarkMesh._cone(objF, true, Vector3(fltS, 49.6, fltT), 8.4, 8.0, 0.9, 12, COL_WALL_TOP)
	CityLandmarkMesh._cone(objF, true, Vector3(fltS, 50.5, fltT), 0.35, 0.2, 9.0, 6, COL_WALL_TOP)
	CityLandmarkMesh._box(objF, true, Vector3(fltS, 60.0, fltT), Vector3(1.0, 1.0, 1.0), COL_LIGHT_RED)
	CityLandmarkMesh._box_turned(objF, true, Basis(Vector3.UP, objF.roll(8) * TAU), Vector3(fltS, 52.6, fltT), Vector3(6.0, 1.6, 0.6), COL_WALL)
	CityLandmarkMesh._way_in(objF, fltS, fltT + 8.0, 2.0, 2.8)
	objF.objCol.prism(CityLandmarkMesh._round(objF, fltS, fltT, 3.8, 10), 6.0, 42.0, Color.WHITE, Color.WHITE, false, 0.0)
	objF.objCol.prism(CityLandmarkMesh._round(objF, fltS, fltT, 7.6, 10), 42.0, 50.6, Color.WHITE, Color.WHITE, false, 0.0)


## The landing pads before the tower, joined to the apron.
static func _tower_pads(objPart: Part) -> void:
	var arrPads: Array[CityAirports.Pad] = CityAirports.pads(objPart.objSite)
	var fltS: float = objPart.objSite.fltTower
	_flat(objPart, objPart.objGround, fltS - 2.5, fltS + 2.5, arrPads[-1].vc2At.y, 70.0, Y_PAVED, COL_APRON)
	for objPad: CityAirports.Pad in arrPads:
		_ring(objPart, objPart.objGround, objPad.vc2At, 0.0, objPad.fltRadius, Y_RUNWAY, COL_RUNWAY)
		_ring(objPart, objPart.objPaint, objPad.vc2At, objPad.fltRadius - 1.6, objPad.fltRadius - 0.8, Y_PAINT, COL_PAINT)
		_ring(objPart, objPart.objPaint, objPad.vc2At, 4.0, 4.6, Y_PAINT, COL_YELLOW)
		for intK: int in range(12):
			var vc2L: Vector2 = objPad.vc2At + Vector2.RIGHT.rotated(TAU * float(intK) / 12.0) * (objPad.fltRadius + 0.6)
			_light(objPart, vc2L.x, vc2L.y, Color(0.1, 0.9, 1.0, 4.0) if intK % 3 > 0 else COL_LIGHT_WHITE)
		_fuel_post(objPart, objPad)


## Beside a landing pad: a post with a lit panel and a hose towards the pad, under a signboard.
static func _fuel_post(objPart: Part, objPad: CityAirports.Pad) -> void:
	var vc3At: Vector3 = Vector3(objPad.vc2Post.x, 0.0, objPad.vc2Post.y)
	_box(objPart, objPart.objLow, vc3At + Vector3(0.0, 1.1, 0.0), Vector3(2.2, 2.2, 1.0), COL_POST)
	_box(objPart, objPart.objLow, vc3At + Vector3(0.0, 1.5, -0.52), Vector3(1.5, 0.7, 0.06), Color(0.1, 0.9, 1.0, 3.0))
	_box(objPart, objPart.objLow, vc3At + Vector3(0.0, 1.45, -0.62), Vector3(0.12, 0.7, 0.14), COL_WALL_TOP)
	for fltSide: float in [-1.0, 1.0]:
		_box(objPart, objPart.objLow, vc3At + Vector3(fltSide * 0.9, 3.05, 0.0), Vector3(0.14, 1.7, 0.14), COL_WALL_TOP)
	_box(objPart, objPart.objLow, vc3At + Vector3(0.0, FLT_BOARD, 0.0), Vector3(6.6, 1.05, 0.2), COL_WALL_TOP)
	if objPart.owns(vc3At.x, vc3At.z):
		objPart.objFrame.objCol.prism(CityLandmarkMesh._rect(objPart.objFrame, vc3At.x, vc3At.z, 2.2, 1.0), -0.2, 2.2, Color.WHITE, Color.WHITE, false, 0.0)


# ---------------------------------------------------------------- a skyport

## Three landing pads and a small terminal behind a fence with one gate.
static func _skyport(objPart: Part) -> void:
	var objSite: CityAirports.Site = objPart.objSite
	var objF: CityLandmarkMesh.Site = objPart.objFrame
	var vc2H: Vector2 = objSite.vc2Half
	var fltOut: float = CityAirports.FLT_ROAD_OUT - CityAirports.FLT_ROAD_WIDTH * 0.5
	_flat(objPart, objPart.objGround, -vc2H.x - fltOut, vc2H.x + fltOut, -vc2H.y - fltOut, vc2H.y + fltOut, Y_GRASS, COL_GRASS)
	_flat(objPart, objPart.objGround, -vc2H.x + 3.0, vc2H.x - 3.0, -vc2H.y + 3.0, vc2H.y - 3.0, Y_PAVED, COL_TAXI)
	_walls(objPart, true, 0.0, 0.0)
	for vc2Gate: Vector2 in objSite.arrGates:
		_gate(objPart, vc2Gate, (vc2H.y - 4.0) * vc2Gate.y)
	var arrPads: Array[CityAirports.Pad] = CityAirports.pads(objSite)
	for intI: int in range(arrPads.size()):
		var vc2At: Vector2 = arrPads[intI].vc2At
		_fuel_post(objPart, arrPads[intI])
		_ring(objPart, objPart.objGround, vc2At, 0.0, CityAirports.FLT_PORT_RADIUS, Y_RUNWAY, COL_RUNWAY)
		var objPad: RoofPads.Pad = RoofPads.Pad.new()
		objPad.fltX = objSite.world_x(vc2At)
		objPad.fltZ = objSite.world_z(vc2At)
		objPad.fltY = objSite.fltLevel + Y_RUNWAY
		objPad.bolPort = true
		objPart.objData.arrRoofPads.append(objPad)
		_ring(objPart, objPart.objPaint, vc2At, 17.2, 18.2, Y_PAINT, COL_PAINT)
		_ring(objPart, objPart.objPaint, vc2At, 6.0, 6.7, Y_PAINT, COL_YELLOW)
		for intK: int in range(12):
			var vc2L: Vector2 = vc2At + Vector2.RIGHT.rotated(TAU * float(intK) / 12.0) * 19.6
			_light(objPart, vc2L.x, vc2L.y, Color(0.1, 0.9, 1.0, 4.0) if intK % 3 > 0 else COL_LIGHT_WHITE)
		# The pad's number of strokes, like a dice.
		for intK: int in range(intI + 1):
			var fltAt: float = vc2At.x + (float(intK) - float(intI) * 0.5) * 2.0
			_paint(objPart, fltAt - 0.5, fltAt + 0.5, vc2At.y - 2.5, vc2At.y + 2.5, COL_PAINT)
	for fltS: float in [-74.0, -25.0, 25.0, 74.0]:
		_mast(objPart, fltS, -2.0, 11.0)
	CityLandmarkMesh._mass(objF, CityLandmarkMesh._rect(objF, -22.0, 30.0, 56.0, 18.0), -0.4, 5.0, Color(0.5, 0.53, 0.57, 0.02), CityBuildings.WindowStyle.SHOP)
	CityLandmarkMesh._box(objF, true, Vector3(-22.0, 5.3, 30.0), Vector3(62.0, 0.6, 25.0), COL_SHELL.lightened(0.35))
	CityLandmarkMesh._box(objF, true, Vector3(-22.0, 6.6, 39.5), Vector3(22.0, 1.6, 0.4), Color(0.1, 0.9, 1.0, 3.0))
	CityLandmarkMesh._way_in(objF, -22.0, 39.0, 5.0, 3.2)
	CityLandmarkMesh._way_in(objF, -22.0, 20.7, 5.0, 3.2)
	CityLandmarkMesh._cone(objF, true, Vector3(-60.0, -0.4, 30.0), 2.4, 1.9, 13.0, 10, COL_SHELL.lightened(0.4))
	CityLandmarkMesh._cone(objF, true, Vector3(-60.0, 12.6, 30.0), 2.6, 4.4, 3.0, 10, Color(0.5, 1.0, 0.8, 0.8))
	CityLandmarkMesh._cone(objF, true, Vector3(-60.0, 15.6, 30.0), 4.9, 4.6, 0.6, 10, COL_WALL_TOP)
	CityLandmarkMesh._box(objF, true, Vector3(-60.0, 18.0, 30.0), Vector3(0.2, 4.4, 0.2), COL_WALL_TOP)
	CityLandmarkMesh._box(objF, true, Vector3(-60.0, 20.4, 30.0), Vector3(0.7, 0.7, 0.7), COL_LIGHT_RED)
	objF.objCol.prism(CityLandmarkMesh._round(objF, -60.0, 30.0, 2.4, 8), -0.2, 16.0, Color.WHITE, Color.WHITE, false, 0.0)
