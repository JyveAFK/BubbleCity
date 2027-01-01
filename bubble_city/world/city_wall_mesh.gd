class_name CityWallMesh
extends RefCounted
## The giant walls in 3D (CityHighways routes with bolWall): sheer sides with a heavier foot, a
## ledge under a walkway with parapets, buttresses, warning lights, gates with a raised door,
## and round towers beside the gates, at the corners and at the water's edge, which CityWallTowers
## builds: the plain wall stops short of those. The extra-wide gates for highways (CityHighways.Pass) have no doors or towers
## with ramps, only an opening high over the deck. Also the sea wall (CitySeaWall).
## CityHighwayMesh calls these with the builders set for absolute heights.
##
## Like the highways, a wall is cut into short stretches and each cell draws the ones whose
## middle is inside it. Everything is in the "highway" surface (drawn to the horizon) and is
## collision too, except the lights.

## The wall's side from the top down, as [out from half the thickness, down from the top]; the
## foot's last two are measured up from the ground's level instead (FLT_FOOT).
const FLT_PARAPET_HEIGHT: float = 1.4
const FLT_LEDGE: float = 10.0
const FLT_LEAN: float = 1.8
const FLT_FOOT: float = 7.0
const FLT_FOOT_OUT: float = 1.6
## Foundations go this far under the lowest ground.
const FLT_DEEP: float = 4.0
## Buttresses and lights stand on every so many stretches.
const INT_RIB_EVERY: int = 3
const INT_LIGHT_EVERY: int = 6
const FLT_RIB_OUT: float = 3.0
## A gate's opening is this high over the ground.
const FLT_GATE_HEIGHT: float = 9.5
const FLT_TOWER_RADIUS: float = 28.0
const FLT_END_RADIUS: float = 21.0
const INT_TOWER_SIDES: int = 24

const COL_WALL: Color = Color(0.3, 0.3, 0.32, 0.0)
const COL_LEDGE: Color = Color(0.38, 0.38, 0.4, 0.0)
const COL_FOOT: Color = Color(0.2, 0.2, 0.22, 0.0)
const COL_RIB: Color = Color(0.25, 0.25, 0.27, 0.0)
const COL_DOOR: Color = Color(0.3, 0.17, 0.08, 0.0)
const COL_WARN: Color = Color(1.0, 0.12, 0.08, 4.0)
const COL_LIGHT: Color = Color(1.0, 0.72, 0.38, 3.0)


# ---------------------------------------------------------------- along a wall

static func route(objData: CityCellData, objHighways: CityHighways, objRoute: CityHighways.Route, vc2Shift: Vector2, objOut: CityHighwayMesh.Out) -> void:
	var arrBreaks: Array[CityWallGates.Break] = CityWallGates.breaks(objHighways, objRoute)
	var intLast: int = objRoute.pckS.size() - 1
	for intK: int in range(intLast):
		if objRoute.stands(intK) and objRoute.stands(intK + 1):
			_stretch(objData, objHighways, objRoute, vc2Shift, arrBreaks, objRoute.pckS[intK], objRoute.pckS[intK + 1], intK, objOut)
	# On to the corners' towers.
	var intEnds: int = ceili(objRoute.fltInset0 / CityHighways.FLT_STEP)
	for intK: int in range(intEnds):
		var fltS0: float = objRoute.fltInset0 * float(intK) / float(intEnds)
		var fltS1: float = objRoute.fltInset0 * float(intK + 1) / float(intEnds)
		if objRoute.bolTie0:
			_stretch(objData, objHighways, objRoute, vc2Shift, arrBreaks, fltS0, fltS1, 1, objOut)
		if objRoute.bolTie1:
			_stretch(objData, objHighways, objRoute, vc2Shift, arrBreaks, objRoute.fltLength - fltS1, objRoute.fltLength - fltS0, 1, objOut)
	# A tower wherever it stops, open towards the wall and with a look-out the other way.
	for intK: int in CityWallGates.ends(objRoute):
		var vc2C: Vector2 = objRoute.pckC[intK] + vc2Shift
		if not CityHighwayMesh._mine(objData, vc2C):
			continue
		var objHere: CityHighwayMesh.Cut = _cut(objHighways, objData, objRoute, vc2Shift, arrBreaks, objRoute.pckS[intK])
		var arrOpen: Array[CityWallTowers.Opening] = []
		for intStep: int in [-1, 1]:
			var fltWay: float = (objRoute.tangent_at(objRoute.pckS[intK]) * float(intStep)).angle()
			if CityWallGates.goes_on(objRoute, intK, intStep):
				fltWay = (objRoute.point_at(objRoute.pckS[intK] + CityWallGates.FLT_HALL_END * float(intStep)) - objRoute.pckC[intK]).angle()
				arrOpen.append(CityWallTowers.Opening.new(fltWay, 0.0, CityWallTowers.FLT_ARCH_END))
				_apron(objHighways, objData, objRoute, vc2Shift, arrBreaks, objRoute.pckS[intK], float(intStep), CityWallGates.FLT_FLOOR_END, objHere.fltTop, objOut)
			else:
				arrOpen.append(CityWallTowers.Opening.new(fltWay, CityWallTowers.FLT_SILL, CityWallTowers.FLT_ARCH_END))
		CityWallTowers.hall(vc2C, FLT_END_RADIUS, CityWallGates.FLT_HALL_END, 6.0, CityWallTowers.FLT_CEILING_END, objHere.fltTop, objHere.fltLevel, _tower_low(objHighways, vc2C, FLT_END_RADIUS, objOut), arrOpen, objOut)
		_tower_lights(vc2C, FLT_END_RADIUS, objHere.fltTop + 6.0, objOut)
	for objGate: CityWallGates.Gate in objData.arrWallGates:
		if objGate.objRoute == objRoute:
			_gate(objHighways, objData, objGate, objOut)
			_climb_floor(objHighways, objData, objGate, objOut)
	for objPass: CityHighways.Pass in objRoute.arrPasses:
		for bolStart: bool in [true, false]:
			if CityHighwayMesh._mine(objData, objRoute.point_at(objPass.fltFrom if bolStart else objPass.fltTo) + vc2Shift):
				_pass_side(objHighways, objData, objRoute, vc2Shift, arrBreaks, objPass, bolStart, objOut)


## The walkway either side of the tower with a gate's ramp: drawn with the gate, even if the tower is in the next district.
static func _climb_floor(objHighways: CityHighways, objData: CityCellData, objGate: CityWallGates.Gate, objOut: CityHighwayMesh.Out) -> void:
	for fltWay: float in [1.0, -1.0]:
		_apron(objHighways, objData, objGate.objRoute, objGate.vc2Shift, objGate.arrBreaks, objGate.fltAt + objGate.fltClimb * CityWallGates.FLT_CLIMB_OFF, fltWay, CityWallGates.FLT_CLIMB_FLOOR, objGate.fltTop, objOut)


## Joins the walkway to the round floor of the tower at fltAt, on its side fltWay (1 or -1).
static func _apron(objHighways: CityHighways, objData: CityCellData, objRoute: CityHighways.Route, vc2Shift: Vector2, arrBreaks: Array[CityWallGates.Break], fltAt: float, fltWay: float, fltRadius: float, fltFloor: float, objOut: CityHighwayMesh.Out) -> void:
	var objCut: CityHighwayMesh.Cut = _cut(objHighways, objData, objRoute, vc2Shift, arrBreaks, fltAt + fltWay * (fltRadius + 0.2))
	CityWallTowers.apron(objCut, objRoute.point_at(fltAt) + vc2Shift, fltRadius, fltFloor, objRoute.fltHalf - 0.4, objOut)


## The tower where three walls meet: a hall with an archway to each.
static func corner(objData: CityCellData, objHighways: CityHighways, objX: CityHighways.Interchange, vc2Shift: Vector2, objOut: CityHighwayMesh.Out) -> void:
	var vc2C: Vector2 = objX.vc2At + vc2Shift
	if not objX.bolStands or not CityHighwayMesh._mine(objData, vc2C):
		return
	var fltX: float = objData.fltOriginX + vc2C.x
	var fltZ: float = objData.fltOriginZ + vc2C.y
	var fltWalk: float = CityWallGates.walk_height(objHighways, fltX, fltZ)
	var arrOpen: Array[CityWallTowers.Opening] = []
	for intI: int in range(objX.arrRoutes.size()):
		var objRoute: CityHighways.Route = objX.arrRoutes[intI]
		if objRoute == null or not (objRoute.bolTie0 if objX.arrAtStart[intI] else objRoute.bolTie1):
			continue
		# The route's own metres may start from another district.
		var fltAt: float = 0.0 if objX.arrAtStart[intI] else objRoute.fltLength
		# Towards where the wall really is at the hall's rim: it can bend on its way in.
		var fltRim: float = CityWallGates.FLT_HALL_CORNER * (1.0 if objX.arrAtStart[intI] else -1.0)
		arrOpen.append(CityWallTowers.Opening.new((objRoute.point_at(fltAt + fltRim) - objRoute.point_at(fltAt)).angle(), 0.0, CityWallTowers.FLT_ARCH_CORNER))
		_apron(objHighways, objData, objRoute, vc2C - objRoute.point_at(fltAt), CityWallGates.breaks(objHighways, objRoute), fltAt, 1.0 if objX.arrAtStart[intI] else -1.0, CityWallGates.FLT_FLOOR_CORNER, fltWalk, objOut)
	CityWallTowers.hall(vc2C, FLT_TOWER_RADIUS, CityWallGates.FLT_HALL_CORNER, 12.0, CityWallTowers.FLT_CEILING_CORNER, fltWalk, objHighways.wall_base(fltX, fltZ), _tower_low(objHighways, vc2C, FLT_TOWER_RADIUS, objOut), arrOpen, objOut)
	_tower_lights(vc2C, FLT_TOWER_RADIUS, fltWalk + 12.0, objOut)


static func _cut(objHighways: CityHighways, objData: CityCellData, objRoute: CityHighways.Route, vc2Shift: Vector2, arrBreaks: Array[CityWallGates.Break], fltS: float) -> CityHighwayMesh.Cut:
	var vc2C: Vector2 = objRoute.point_at(fltS) + vc2Shift
	var fltX: float = objData.fltOriginX + vc2C.x
	var fltZ: float = objData.fltOriginZ + vc2C.y
	var objCut: CityHighwayMesh.Cut = CityHighwayMesh._cut(vc2C, objRoute.right_at(fltS), 0.0)
	objCut.fltLevel = objHighways.wall_base(fltX, fltZ)
	objCut.fltTop = CityWallGates.top_at(objHighways, arrBreaks, fltS, fltX, fltZ)
	return objCut


## One stretch, cut again where a gate's opening starts and ends and where a tower takes over.
static func _stretch(objData: CityCellData, objHighways: CityHighways, objRoute: CityHighways.Route, vc2Shift: Vector2, arrBreaks: Array[CityWallGates.Break], fltS0: float, fltS1: float, intK: int, objOut: CityHighwayMesh.Out) -> void:
	if not CityHighwayMesh._mine(objData, objRoute.point_at((fltS0 + fltS1) * 0.5) + vc2Shift):
		return
	var arrAt: Array[float] = [fltS0, fltS1]
	for fltGate: float in objRoute.pckCross:
		for fltEdge: float in [fltGate - CityHighways.FLT_GATE_HALF, fltGate + CityHighways.FLT_GATE_HALF]:
			if fltEdge > fltS0 + 0.01 and fltEdge < fltS1 - 0.01:
				arrAt.append(fltEdge)
	for objPass: CityHighways.Pass in objRoute.arrPasses:
		for fltEdge: float in [objPass.fltFrom, objPass.fltTo]:
			if fltEdge > fltS0 + 0.01 and fltEdge < fltS1 - 0.01:
				arrAt.append(fltEdge)
	for objBreak: CityWallGates.Break in arrBreaks:
		for fltOff: float in [-objBreak.fltFloor, -objBreak.fltBody, objBreak.fltBody, objBreak.fltFloor]:
			if objBreak.fltAt + fltOff > fltS0 + 0.01 and objBreak.fltAt + fltOff < fltS1 - 0.01:
				arrAt.append(objBreak.fltAt + fltOff)
	arrAt.sort()
	for intI: int in range(arrAt.size() - 1):
		var fltMid: float = (arrAt[intI] + arrAt[intI + 1]) * 0.5
		var bolBody: bool = true
		var bolWalk: bool = true
		for objBreak: CityWallGates.Break in arrBreaks:
			bolBody = bolBody and absf(fltMid - objBreak.fltAt) > objBreak.fltBody
			bolWalk = bolWalk and absf(fltMid - objBreak.fltAt) > objBreak.fltFloor
		if not bolBody:
			continue
		var fltUnder: float = -INF
		for fltGate: float in objRoute.pckCross:
			if absf(fltMid - fltGate) < CityHighways.FLT_GATE_HALF:
				fltUnder = gate_top(objRoute, vc2Shift, fltGate, objOut)
		for objPass: CityHighways.Pass in objRoute.arrPasses:
			if fltMid > objPass.fltFrom and fltMid < objPass.fltTo:
				fltUnder = objPass.fltTop
		var objA: CityHighwayMesh.Cut = _cut(objHighways, objData, objRoute, vc2Shift, arrBreaks, arrAt[intI])
		var objB: CityHighwayMesh.Cut = _cut(objHighways, objData, objRoute, vc2Shift, arrBreaks, arrAt[intI + 1])
		_slab(objA, objB, objRoute.fltHalf, fltUnder, bolWalk, objOut)
		if objRoute.in_pass(fltMid):
			_pass_lintel(objA, objB, objRoute.fltHalf, fltUnder, objOut)
	for objBreak: CityWallGates.Break in arrBreaks:
		if absf(fltS0 - objBreak.fltAt) < objBreak.fltFloor + 3.0:
			return
	var fltNear: float = CityHighways._gap_to(fltS0, objRoute.pckCross)
	if intK % INT_RIB_EVERY == 0 and fltNear > CityHighways.FLT_GATE_HALF + 16.0 and not objRoute.in_pass(fltS0, 14.0):
		_ribs(_cut(objHighways, objData, objRoute, vc2Shift, arrBreaks, fltS0), objRoute.fltHalf, objOut)
	if intK % INT_LIGHT_EVERY == 0:
		var objCut: CityHighwayMesh.Cut = _cut(objHighways, objData, objRoute, vc2Shift, arrBreaks, fltS0)
		for fltSide: float in [1.0, -1.0]:
			_light(objCut.at3(fltSide * (objRoute.fltHalf + 0.6), FLT_PARAPET_HEIGHT + 0.4), 0.5, COL_WARN, objOut)


## The wall's side at a cut, from the top down: Vector2(out from the middle, height).
static func _outline(objCut: CityHighwayMesh.Cut, fltHalf: float, fltBottom: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(fltHalf + 0.8, objCut.fltTop + FLT_PARAPET_HEIGHT),
		Vector2(fltHalf + 0.8, objCut.fltTop - FLT_LEDGE * 0.6),
		Vector2(fltHalf - FLT_LEAN, objCut.fltTop - FLT_LEDGE),
		Vector2(fltHalf, objCut.fltLevel + FLT_FOOT + 2.0),
		Vector2(fltHalf + FLT_FOOT_OUT, objCut.fltLevel + FLT_FOOT),
		Vector2(fltHalf + FLT_FOOT_OUT, fltBottom)])


## A stretch of plain wall between two cuts. fltUnder: the height it is open up to, for a gate
## (-INF: down into the ground). bolWalk: false beside a round tower, whose own floor comes this far.
static func _slab(objA: CityHighwayMesh.Cut, objB: CityHighwayMesh.Cut, fltHalf: float, fltUnder: float, bolWalk: bool, objOut: CityHighwayMesh.Out) -> void:
	var arrCol: Array[Color] = [COL_LEDGE, COL_LEDGE, COL_WALL, COL_LEDGE, COL_FOOT]
	var bolGate: bool = is_finite(fltUnder)
	for objTo: CityMeshBuilder in [objOut.objHigh, objOut.objCol]:
		for fltSide: float in [1.0, -1.0]:
			var pckA: PackedVector2Array = _outline(objA, fltHalf, fltUnder if bolGate else _low(objA, fltHalf, objOut))
			var pckB: PackedVector2Array = _outline(objB, fltHalf, fltUnder if bolGate else _low(objB, fltHalf, objOut))
			if bolGate:
				# Whatever of the side hangs lower than the opening's top is cut off there.
				_raise(pckA, fltUnder)
				_raise(pckB, fltUnder)
			var vc3Out: Vector3 = Vector3(objA.vc2N.x, 0.0, objA.vc2N.y) * fltSide
			for intI: int in range(pckA.size() - 1):
				if pckA[intI].y - pckA[intI + 1].y < 0.01 and pckB[intI].y - pckB[intI + 1].y < 0.01:
					continue
				var vc3Face: Vector3 = vc3Out
				if intI == 1:
					vc3Face = vc3Out + Vector3.DOWN * 0.5
				elif intI == 3:
					vc3Face = vc3Out + Vector3.UP
				objTo.quad_out(_at(objA, pckA[intI], fltSide), _at(objB, pckB[intI], fltSide), _at(objB, pckB[intI + 1], fltSide), _at(objA, pckA[intI + 1], fltSide), vc3Face, arrCol[intI])
			# The parapet's top and inner face.
			var vc2Pa: Vector2 = pckA[0]
			var vc2Pb: Vector2 = pckB[0]
			var vc2In: Vector2 = Vector2(-1.2, 0.0)
			var vc2Down: Vector2 = Vector2(-1.2, -FLT_PARAPET_HEIGHT - (0.0 if bolWalk else 0.8))
			objTo.quad_out(_at(objA, vc2Pa, fltSide), _at(objB, vc2Pb, fltSide), _at(objB, vc2Pb + vc2In, fltSide), _at(objA, vc2Pa + vc2In, fltSide), Vector3.UP, COL_LEDGE)
			objTo.quad_out(_at(objA, vc2Pa + vc2In, fltSide), _at(objB, vc2Pb + vc2In, fltSide), _at(objB, vc2Pb + vc2Down, fltSide), _at(objA, vc2Pa + vc2Down, fltSide), -vc3Out, COL_LEDGE)
		var fltWalk: float = fltHalf - 0.4
		if bolWalk:
			objTo.quad_out(objA.at3(-fltWalk), objA.at3(fltWalk), objB.at3(fltWalk), objB.at3(-fltWalk), Vector3.UP, COL_WALL)
		if not bolGate:
			continue
		# The opening's roof, and its sides where it starts and stops.
		var fltW: float = fltHalf + FLT_FOOT_OUT
		objTo.quad_out(_at(objA, Vector2(fltW, fltUnder), -1.0), _at(objA, Vector2(fltW, fltUnder), 1.0), _at(objB, Vector2(fltW, fltUnder), 1.0), _at(objB, Vector2(fltW, fltUnder), -1.0),
			Vector3.DOWN, COL_FOOT)


static func _at(objCut: CityHighwayMesh.Cut, vc2P: Vector2, fltSide: float) -> Vector3:
	var vc2At: Vector2 = objCut.at(vc2P.x * fltSide)
	return Vector3(vc2At.x, vc2P.y, vc2At.y)


## Moves the points of a side that are under fltUnder up to it.
static func _raise(pckSide: PackedVector2Array, fltUnder: float) -> void:
	for intI: int in range(pckSide.size()):
		pckSide[intI].y = maxf(pckSide[intI].y, fltUnder)


## How deep a wall's foot goes at a cut.
static func _low(objCut: CityHighwayMesh.Cut, fltHalf: float, objOut: CityHighwayMesh.Out) -> float:
	var fltLow: float = minf(objOut.ground(objCut.vc2C), minf(objOut.ground(objCut.at(fltHalf)), objOut.ground(objCut.at(-fltHalf))))
	return minf(fltLow - FLT_DEEP, CityGen.objLayout.objRegion.resPreset.fltWaterLevel - 6.0 if fltLow < 1.0 else INF)


static func _ribs(objCut: CityHighwayMesh.Cut, fltHalf: float, objOut: CityHighwayMesh.Out) -> void:
	var vc3N: Vector3 = Vector3(objCut.vc2N.x, 0.0, objCut.vc2N.y)
	var vc3T: Vector3 = Vector3(objCut.vc2N.y, 0.0, -objCut.vc2N.x)
	var fltBottom: float = _low(objCut, fltHalf, objOut)
	var fltTop: float = objCut.fltTop - FLT_LEDGE * 0.6
	for fltSide: float in [1.0, -1.0]:
		var vc2C: Vector2 = objCut.at(fltSide * (fltHalf - FLT_LEAN))
		var vc3C: Vector3 = Vector3(vc2C.x, (fltTop + fltBottom) * 0.5, vc2C.y)
		for objTo: CityMeshBuilder in [objOut.objHigh, objOut.objCol]:
			objTo.box(vc3C, vc3T * 1.6, Vector3(0.0, (fltTop - fltBottom) * 0.5, 0.0), vc3N * (FLT_RIB_OUT + FLT_LEAN), COL_RIB)


static func _light(vc3At: Vector3, fltSize: float, colIn: Color, objOut: CityHighwayMesh.Out) -> void:
	objOut.objHigh.box(vc3At, Vector3.RIGHT * fltSize, Vector3.UP * fltSize, Vector3.BACK * fltSize, colIn)


## How deep a round tower's foundations go.
static func _tower_low(objHighways: CityHighways, vc2C: Vector2, fltRadius: float, objOut: CityHighwayMesh.Out) -> float:
	var fltLow: float = INF
	for intK: int in range(8):
		fltLow = minf(fltLow, objOut.ground(vc2C + Vector2.from_angle(TAU * float(intK) / 8.0) * fltRadius))
	return minf(fltLow - FLT_DEEP, objHighways.objRegion.resPreset.fltWaterLevel - 6.0)


static func _tower_lights(vc2C: Vector2, fltRadius: float, fltTop: float, objOut: CityHighwayMesh.Out) -> void:
	for intK: int in range(8):
		var vc2Rim: Vector2 = vc2C + Vector2.from_angle(TAU * (float(intK) + 0.5) / 8.0) * (fltRadius - 0.6)
		_light(Vector3(vc2Rim.x, fltTop + 0.5, vc2Rim.y), 0.6, COL_WARN, objOut)


# ---------------------------------------------------------------- gates

## How high a gate's opening goes: clear of the highest ground in it, and the same for every
## cell that draws a part of it.
static func gate_top(objRoute: CityHighways.Route, vc2Shift: Vector2, fltGate: float, objOut: CityHighwayMesh.Out) -> float:
	var fltG: float = -INF
	var vc2C: Vector2 = objRoute.point_at(fltGate) + vc2Shift
	for intK: int in range(-2, 3):
		fltG = maxf(fltG, objOut.ground(vc2C + objRoute.right_at(fltGate) * (objRoute.fltHalf * 0.55 * float(intK))))
	return fltG + FLT_GATE_HEIGHT


## The gate's sides, the towers either side of it on both faces, the lintel between them, its
## raised door and its lights.
## The door on the route's right is the one that works, so WallGates makes it instead; and one of the sides has the doorway to the
## ramp (CityWallTowers).
static func _gate(objHighways: CityHighways, objData: CityCellData, objGate: CityWallGates.Gate, objOut: CityHighwayMesh.Out) -> void:
	var objRoute: CityHighways.Route = objGate.objRoute
	var vc2Shift: Vector2 = objGate.vc2Shift
	var fltGate: float = objGate.fltAt
	var arrBreaks: Array[CityWallGates.Break] = objGate.arrBreaks
	var fltUnder: float = gate_top(objRoute, vc2Shift, fltGate, objOut)
	var fltHalf: float = objRoute.fltHalf
	var fltOpen: float = CityHighways.FLT_GATE_HALF
	var objMid: CityHighwayMesh.Cut = _cut(objHighways, objData, objRoute, vc2Shift, arrBreaks, fltGate)
	var vc2T: Vector2 = objRoute.tangent_at(fltGate)
	var vc3T: Vector3 = Vector3(vc2T.x, 0.0, vc2T.y)
	var vc3N: Vector3 = Vector3(objMid.vc2N.x, 0.0, objMid.vc2N.y)
	var fltLow: float = _low(objMid, fltHalf + 5.0, objOut)
	CityWallTowers.climb(objGate, objHighways.wall_base(objGate.world_x(objGate.vc2Climb), objGate.world_z(objGate.vc2Climb)), fltLow, objOut)
	for fltEnd: float in [-1.0, 1.0]:
		if fltEnd == objGate.fltClimb:
			continue
		var objEdge: CityHighwayMesh.Cut = _cut(objHighways, objData, objRoute, vc2Shift, arrBreaks, fltGate + fltEnd * fltOpen)
		var fltW: float = fltHalf + FLT_FOOT_OUT
		for objTo: CityMeshBuilder in [objOut.objHigh, objOut.objCol]:
			objTo.quad_out(_at(objEdge, Vector2(fltW, fltLow), -1.0), _at(objEdge, Vector2(fltW, fltLow), 1.0), _at(objEdge, Vector2(fltW, fltUnder), 1.0), _at(objEdge, Vector2(fltW, fltUnder), -1.0),
				vc3T * -fltEnd, COL_FOOT)
	for fltSide: float in [1.0, -1.0]:
		# Set out from the wall's face so they show; the opening between them stays its full width.
		var vc2Face: Vector2 = objMid.at(fltSide * (fltHalf + 1.5))
		var fltHigh: float = fltUnder + 17.0
		for objTo: CityMeshBuilder in [objOut.objHigh, objOut.objCol]:
			for fltEnd: float in [-1.0, 1.0]:
				var vc2P: Vector2 = vc2Face + vc2T * (fltEnd * (fltOpen + 4.3))
				objTo.box(Vector3(vc2P.x, (fltLow + fltHigh) * 0.5, vc2P.y), vc3T * 4.0, Vector3(0.0, (fltHigh - fltLow) * 0.5, 0.0), vc3N * 3.8, COL_RIB)
				objTo.box(Vector3(vc2P.x, fltHigh + 0.8, vc2P.y), vc3T * 4.6, Vector3(0.0, 0.8, 0.0), vc3N * 4.4, COL_LEDGE)
			objTo.box(Vector3(vc2Face.x, fltUnder + 5.0, vc2Face.y), vc3T * (fltOpen + 0.4), Vector3(0.0, 4.4, 0.0), vc3N * 2.6, COL_LEDGE)
		# The door on the far side, up in its slot for good, its lower edge showing.
		var vc2Door: Vector2 = objMid.at(fltSide * (fltHalf - CityWallGates.FLT_DOOR_IN))
		if fltSide < 0.0:
			objOut.objHigh.box(Vector3(vc2Door.x, fltUnder + 0.2, vc2Door.y), vc3T * (fltOpen - 0.1), Vector3(0.0, 1.2, 0.0), vc3N * 0.7, COL_DOOR)
		for intL: int in range(-2, 3):
			var vc2L: Vector2 = objMid.at(fltSide * (fltHalf + 4.2)) + vc2T * (float(intL) * 3.2)
			_light(Vector3(vc2L.x, fltUnder + 1.2, vc2L.y), 0.35, COL_LIGHT, objOut)
		for fltEnd: float in [-1.0, 1.0]:
			var vc2P: Vector2 = vc2Face + vc2T * (fltEnd * (fltOpen + 4.3))
			_light(Vector3(vc2P.x, fltHigh + 2.2, vc2P.y), 0.6, COL_WARN, objOut)
	# Lights along the tunnel's roof.
	for intL: int in range(-1, 2):
		var vc2L: Vector2 = objMid.at(float(intL) * fltHalf * 0.5)
		objOut.objHigh.box(Vector3(vc2L.x, fltUnder - 0.1, vc2L.y), vc3T * 2.5, Vector3(0.0, 0.12, 0.0), vc3N * 0.25, COL_LIGHT)


## One side of an extra-wide gate: the end of the wall there, and a square tower on each face.
static func _pass_side(objHighways: CityHighways, objData: CityCellData, objRoute: CityHighways.Route, vc2Shift: Vector2, arrBreaks: Array[CityWallGates.Break],
		objPass: CityHighways.Pass, bolStart: bool, objOut: CityHighwayMesh.Out) -> void:
	var fltAt: float = objPass.fltFrom if bolStart else objPass.fltTo
	var objEdge: CityHighwayMesh.Cut = _cut(objHighways, objData, objRoute, vc2Shift, arrBreaks, fltAt)
	var vc2T: Vector2 = objRoute.tangent_at(fltAt) * (1.0 if bolStart else -1.0)
	var vc3T: Vector3 = Vector3(vc2T.x, 0.0, vc2T.y)
	var vc3N: Vector3 = Vector3(objEdge.vc2N.x, 0.0, objEdge.vc2N.y)
	var fltHalf: float = objRoute.fltHalf
	var fltW: float = fltHalf + FLT_FOOT_OUT
	var fltLow: float = _low(objEdge, fltHalf + 5.0, objOut)
	var fltHigh: float = minf(objPass.fltTop + 14.0, objEdge.fltTop - 1.0)
	for objTo: CityMeshBuilder in [objOut.objHigh, objOut.objCol]:
		objTo.quad_out(_at(objEdge, Vector2(fltW, fltLow), -1.0), _at(objEdge, Vector2(fltW, fltLow), 1.0), _at(objEdge, Vector2(fltW, objPass.fltTop), 1.0),
			_at(objEdge, Vector2(fltW, objPass.fltTop), -1.0), vc3T, COL_FOOT)
		for fltSide: float in [1.0, -1.0]:
			var vc2P: Vector2 = objEdge.at(fltSide * (fltHalf + 1.5)) - vc2T * 4.6
			objTo.box(Vector3(vc2P.x, (fltLow + fltHigh) * 0.5, vc2P.y), vc3T * 4.3, Vector3(0.0, (fltHigh - fltLow) * 0.5, 0.0), vc3N * 3.8, COL_RIB)
			objTo.box(Vector3(vc2P.x, fltHigh + 0.8, vc2P.y), vc3T * 4.9, Vector3(0.0, 0.8, 0.0), vc3N * 4.4, COL_LEDGE)
	for fltSide: float in [1.0, -1.0]:
		var vc2P: Vector2 = objEdge.at(fltSide * (fltHalf + 1.5)) - vc2T * 4.6
		_light(Vector3(vc2P.x, fltHigh + 2.2, vc2P.y), 0.6, COL_WARN, objOut)
		# A strip of light up its inside edge, to be seen from the road.
		var vc2L: Vector2 = objEdge.at(fltSide * (fltHalf + 5.4)) - vc2T * 0.9
		objOut.objHigh.box(Vector3(vc2L.x, objPass.fltTop - 5.0, vc2L.y), vc3T * 0.25, Vector3.UP * 4.0, vc3N * 0.25, COL_LIGHT)


## The heavy beam over an extra-wide gate, on both faces, with lights along it and one in the roof.
static func _pass_lintel(objA: CityHighwayMesh.Cut, objB: CityHighwayMesh.Cut, fltHalf: float, fltUnder: float, objOut: CityHighwayMesh.Out) -> void:
	const FLT_OUT: float = 2.6
	const FLT_TALL: float = 5.0
	for fltSide: float in [1.0, -1.0]:
		var fltIn: float = (fltHalf - FLT_LEAN) * fltSide
		var fltFace: float = (fltHalf + FLT_FOOT_OUT + FLT_OUT) * fltSide
		var arrIn: Array[Vector2] = [objA.at(fltIn), objB.at(fltIn)]
		var arrFace: Array[Vector2] = [objA.at(fltFace), objB.at(fltFace)]
		var vc3Out: Vector3 = Vector3(objA.vc2N.x, 0.0, objA.vc2N.y) * fltSide
		var fltLow: float = fltUnder + 0.3
		var fltTop: float = fltUnder + FLT_TALL
		for objTo: CityMeshBuilder in [objOut.objHigh, objOut.objCol]:
			objTo.quad_out(_up(arrFace[0], fltLow), _up(arrFace[1], fltLow), _up(arrFace[1], fltTop), _up(arrFace[0], fltTop), vc3Out, COL_LEDGE)
			objTo.quad_out(_up(arrIn[0], fltTop), _up(arrIn[1], fltTop), _up(arrFace[1], fltTop), _up(arrFace[0], fltTop), Vector3.UP, COL_LEDGE)
			objTo.quad_out(_up(arrIn[0], fltLow), _up(arrIn[1], fltLow), _up(arrFace[1], fltLow), _up(arrFace[0], fltLow), Vector3.DOWN, COL_LEDGE)
		if arrFace[0].distance_to(arrFace[1]) > 6.0:
			var vc2L: Vector2 = (arrFace[0] + arrFace[1]) * 0.5
			_light(_up(vc2L, fltLow - 0.2) - vc3Out * 0.5, 0.4, COL_LIGHT, objOut)
	if objA.vc2C.distance_to(objB.vc2C) > 6.0:
		var vc2Roof: Vector2 = (objA.vc2C + objB.vc2C) * 0.5
		var vc3N: Vector3 = Vector3(objA.vc2N.x, 0.0, objA.vc2N.y)
		objOut.objHigh.box(_up(vc2Roof, fltUnder - 0.1), vc3N * 3.0, Vector3.UP * 0.12, vc3N.cross(Vector3.UP) * 0.3, COL_LIGHT)


static func _up(vc2At: Vector2, fltY: float) -> Vector3:
	return Vector3(vc2At.x, fltY, vc2At.y)


# ---------------------------------------------------------------- the sea wall

static func sea_wall(objData: CityCellData, objHighways: CityHighways, objOut: CityHighwayMesh.Out) -> void:
	var arrOpenings: Array[CitySeaWall.Opening] = []
	var arrPieces: Array[CitySeaWall.Piece] = objHighways.objSeaWall.pieces(objData, arrOpenings)
	var fltWater: float = objHighways.objRegion.resPreset.fltWaterLevel
	var fltBed: float = fltWater - 8.0
	for objPiece: CitySeaWall.Piece in arrPieces:
		var intN: int = objPiece.pckPoly.size()
		var fltBottom: float = objPiece.fltUnder if is_finite(objPiece.fltUnder) else fltBed
		var vc3Mid: Vector3 = Vector3.ZERO
		for intI: int in range(intN):
			vc3Mid += Vector3(objPiece.pckPoly[intI].x, objPiece.pckTop[intI], objPiece.pckPoly[intI].y) / float(intN)
		for intI: int in range(intN):
			var intJ: int = (intI + 1) % intN
			var vc2A: Vector2 = objPiece.pckPoly[intI]
			var vc2B: Vector2 = objPiece.pckPoly[intJ]
			if vc2A.distance_to(vc2B) < 0.01:
				continue
			var fltTa: float = objPiece.pckTop[intI]
			var fltTb: float = objPiece.pckTop[intJ]
			for objTo: CityMeshBuilder in [objOut.objHigh, objOut.objCol]:
				objTo.tri_out(vc3Mid, Vector3(vc2A.x, fltTa, vc2A.y), Vector3(vc2B.x, fltTb, vc2B.y), Vector3.UP, COL_WALL)
				if is_finite(objPiece.fltUnder):
					objTo.tri_out(Vector3(vc3Mid.x, fltBottom, vc3Mid.z), Vector3(vc2A.x, fltBottom, vc2A.y), Vector3(vc2B.x, fltBottom, vc2B.y), Vector3.DOWN, COL_FOOT)
			var fltFace: float = 0.0
			if absf(objPiece.pckSea[intI] - CitySeaWall.FLT_NEAR) < 0.0005 and absf(objPiece.pckSea[intJ] - CitySeaWall.FLT_NEAR) < 0.0005:
				fltFace = -1.0
			elif absf(objPiece.pckSea[intI] - CitySeaWall.FLT_FAR) < 0.0005 and absf(objPiece.pckSea[intJ] - CitySeaWall.FLT_FAR) < 0.0005:
				fltFace = 1.0
			if fltFace != 0.0:
				_sea_face(objPiece, vc2A, vc2B, fltTa, fltTb, fltFace, fltBottom, fltWater, objOut)
			elif not is_finite(objPiece.fltUnder):
				_sea_jamb(vc2A, vc2B, fltBed, arrOpenings, objOut)


## A stretch of the sea wall's face: a dark foot in the water, the wall, and a ledge with a
## parapet, with a buttress on some.
static func _sea_face(objPiece: CitySeaWall.Piece, vc2A: Vector2, vc2B: Vector2, fltTa: float, fltTb: float, fltFace: float, fltBottom: float, fltWater: float, objOut: CityHighwayMesh.Out) -> void:
	var vc3Out: Vector3 = Vector3(objPiece.vc2Out.x, 0.0, objPiece.vc2Out.y) * fltFace
	var fltFoot: float = maxf(fltBottom, fltWater + FLT_FOOT)
	var arrBands: Array = [[fltBottom, fltBottom, fltFoot, fltFoot, COL_FOOT], [fltFoot, fltFoot, fltTa - FLT_LEDGE * 0.6, fltTb - FLT_LEDGE * 0.6, COL_WALL],
		[fltTa - FLT_LEDGE * 0.6, fltTb - FLT_LEDGE * 0.6, fltTa, fltTb, COL_LEDGE]]
	for objTo: CityMeshBuilder in [objOut.objHigh, objOut.objCol]:
		for arrBand: Array in arrBands:
			if float(arrBand[2]) - float(arrBand[0]) > 0.01:
				objTo.quad_out(Vector3(vc2A.x, arrBand[0], vc2A.y), Vector3(vc2B.x, arrBand[1], vc2B.y), Vector3(vc2B.x, arrBand[3], vc2B.y), Vector3(vc2A.x, arrBand[2], vc2A.y), vc3Out, arrBand[4])
		objTo.wall(vc2A, vc2B, fltTa, fltTb, FLT_PARAPET_HEIGHT, 1.2, COL_LEDGE)
	if is_finite(objPiece.fltUnder) or vc2A.distance_to(vc2B) < 9.0 or (objPiece.vc2iSquare.x + objPiece.vc2iSquare.y) % 3 != 0:
		return
	var vc2C: Vector2 = (vc2A + vc2B) * 0.5
	var vc2T: Vector2 = (vc2B - vc2A).normalized()
	var fltTop: float = (fltTa + fltTb) * 0.5
	var fltRib: float = fltTop - FLT_LEDGE * 0.6
	for objTo: CityMeshBuilder in [objOut.objHigh, objOut.objCol]:
		objTo.box(Vector3(vc2C.x, (fltRib + fltBottom) * 0.5, vc2C.y), Vector3(vc2T.x, 0.0, vc2T.y) * 1.6, Vector3(0.0, (fltRib - fltBottom) * 0.5, 0.0), Vector3(-vc2T.y, 0.0, vc2T.x) * FLT_RIB_OUT, COL_RIB)
	_light(Vector3(vc2C.x, fltTop + FLT_PARAPET_HEIGHT + 0.4, vc2C.y), 0.5, COL_WARN, objOut)


## The side of an opening, if an edge of the wall runs along one: up to its roof.
static func _sea_jamb(vc2A: Vector2, vc2B: Vector2, fltBed: float, arrOpenings: Array[CitySeaWall.Opening], objOut: CityHighwayMesh.Out) -> void:
	var vc2C: Vector2 = (vc2A + vc2B) * 0.5
	for objOpening: CitySeaWall.Opening in arrOpenings:
		var bolOn: bool = false
		for intI: int in range(objOpening.pckPoly.size()):
			var vc2P: Vector2 = objOpening.pckPoly[intI]
			var vc2Q: Vector2 = objOpening.pckPoly[(intI + 1) % objOpening.pckPoly.size()]
			if CityGeom.closest_on_segment(vc2A, vc2P, vc2Q).distance_to(vc2A) < 0.02 and CityGeom.closest_on_segment(vc2B, vc2P, vc2Q).distance_to(vc2B) < 0.02:
				bolOn = true
		if not bolOn:
			continue
		var vc2In: Vector2 = CityGeom.centroid(objOpening.pckPoly) - vc2C
		var vc2N: Vector2 = CityHighways.right_of((vc2B - vc2A).normalized())
		if vc2N.dot(vc2In) < 0.0:
			vc2N = -vc2N
		for objTo: CityMeshBuilder in [objOut.objHigh, objOut.objCol]:
			objTo.quad_out(Vector3(vc2A.x, fltBed, vc2A.y), Vector3(vc2B.x, fltBed, vc2B.y), Vector3(vc2B.x, objOpening.fltUnder, vc2B.y), Vector3(vc2A.x, objOpening.fltUnder, vc2A.y),
				Vector3(vc2N.x, 0.0, vc2N.y), COL_FOOT)
