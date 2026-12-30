class_name CityWallTowers
extends RefCounted
## The round towers in the giant walls that you can go into (CityWallGates has the sums): beside each gate the one with a ramp
## winding up from the passage to the walkway, and at the corners and the ends of a wall a hall at the walkway's height with an
## archway towards each wall. CityWallMesh calls these; everything is drawn and is collision too, except the lights.
##
## Both are built from slices round their middle. All heights are absolute.

const INT_SIDES: int = 24
const FLT_FOOT_RADIUS: float = 18.5
const FLT_RAIL: float = 1.1
const FLT_RAIL_THICK: float = 0.3
const FLT_SLAB: float = 0.4
## The halls: the archway's height, and the ceiling's and the roof's over the walkway. For the corners, and for the ends (which have
## a look-out opposite the wall, over a sill).
const FLT_ARCH_CORNER: float = 8.0
const FLT_ARCH_END: float = 4.6
const FLT_CEILING_CORNER: float = 10.0
const FLT_CEILING_END: float = 5.2
const FLT_SILL: float = 1.3

const COL_FLOOR: Color = Color(0.34, 0.34, 0.36, 0.0)
const COL_INSIDE: Color = Color(0.4, 0.38, 0.36, 0.0)
const COL_RAMP: Color = Color(0.26, 0.26, 0.28, 0.0)
const COL_RAIL: Color = Color(0.55, 0.42, 0.12, 0.0)
const COL_LAMP: Color = Color(1.0, 0.78, 0.5, 2.5)
const COL_HUT: Color = Color(0.22, 0.25, 0.28, 0.0)


static func _v3(vc2At: Vector2, fltY: float) -> Vector3:
	return Vector3(vc2At.x, fltY, vc2At.y)


## A flat piece facing vc3Out, drawn and solid.
static func _quad(vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, vc3D: Vector3, vc3Out: Vector3, colIn: Color, objOut: CityHighwayMesh.Out) -> void:
	for objTo: CityMeshBuilder in [objOut.objHigh, objOut.objCol]:
		objTo.quad_out(vc3A, vc3B, vc3C, vc3D, vc3Out, colIn)


## An upright face between two spots, from fltLow to fltHigh at each.
static func _face(vc2A: Vector2, vc2B: Vector2, vc2Low: Vector2, vc2High: Vector2, vc2Out: Vector2, colIn: Color, objOut: CityHighwayMesh.Out) -> void:
	_quad(_v3(vc2A, vc2Low.x), _v3(vc2B, vc2Low.y), _v3(vc2B, vc2High.y), _v3(vc2A, vc2High.x), _v3(vc2Out, 0.0), colIn, objOut)


# ---------------------------------------------------------------- where the walkway meets a round floor

## The walkway from where the wall's own stops to a round tower's floor of fltRadius round vc2C at fltFloor. objCut: the wall there.
static func apron(objCut: CityHighwayMesh.Cut, vc2C: Vector2, fltRadius: float, fltFloor: float, fltWalk: float, objOut: CityHighwayMesh.Out) -> void:
	var intParts: int = 12
	# A little under the floor's rim, which is cut into other lengths.
	var fltArc: float = fltRadius - 0.35
	var fltJoin: float = fltFloor - 0.015
	var vc2Along: Vector2 = Vector2(objCut.vc2N.y, -objCut.vc2N.x)
	if vc2Along.dot(objCut.vc2C - vc2C) < 0.0:
		vc2Along = -vc2Along
	for intK: int in range(intParts):
		var fltU0: float = lerpf(-fltWalk, fltWalk, float(intK) / float(intParts))
		var fltU1: float = lerpf(-fltWalk, fltWalk, float(intK + 1) / float(intParts))
		var vc2A: Vector2 = vc2C + objCut.vc2N * fltU0 + vc2Along * sqrt(maxf(fltArc * fltArc - fltU0 * fltU0, 0.0))
		var vc2B: Vector2 = vc2C + objCut.vc2N * fltU1 + vc2Along * sqrt(maxf(fltArc * fltArc - fltU1 * fltU1, 0.0))
		_quad(_v3(vc2A, fltJoin), _v3(vc2B, fltJoin), objCut.at3(fltU1), objCut.at3(fltU0), Vector3.UP, CityWallMesh.COL_WALL, objOut)


# ---------------------------------------------------------------- the tower with the ramp

static func climb(objGate: CityWallGates.Gate, fltLevel: float, fltLow: float, objOut: CityHighwayMesh.Out) -> void:
	var objClimb: CityWallGates.Climb = CityWallGates.climb_of(objGate, objOut.ground)
	_climb_outside(objGate, objClimb, fltLevel, fltLow, objOut)
	_climb_way_in(objGate, objClimb, fltLow, objOut)
	_climb_ramp(objClimb, objOut)
	_climb_top(objClimb, objOut)


## It bulges a little out of the wall on both faces.
static func _climb_outside(objGate: CityWallGates.Gate, objClimb: CityWallGates.Climb, fltLevel: float, fltLow: float, objOut: CityHighwayMesh.Out) -> void:
	var fltTop: float = objClimb.fltTop
	var pckSide: PackedVector2Array = PackedVector2Array([Vector2(FLT_FOOT_RADIUS, fltLow), Vector2(FLT_FOOT_RADIUS, fltLevel + CityWallMesh.FLT_FOOT),
		Vector2(CityWallGates.FLT_CLIMB_OUT, fltLevel + CityWallMesh.FLT_FOOT + 2.0), Vector2(CityWallGates.FLT_CLIMB_OUT, fltTop - CityWallMesh.FLT_LEDGE),
		Vector2(CityWallGates.FLT_CLIMB_LEDGE, fltTop - CityWallMesh.FLT_LEDGE * 0.6), Vector2(CityWallGates.FLT_CLIMB_LEDGE, fltTop + CityWallMesh.FLT_PARAPET_HEIGHT)])
	var arrCol: Array[Color] = [CityWallMesh.COL_FOOT, CityWallMesh.COL_LEDGE, CityWallMesh.COL_WALL, CityWallMesh.COL_LEDGE, CityWallMesh.COL_LEDGE]
	var fltWide: float = PI * 0.25
	var fltRim: float = 0.6
	for fltSide: float in [1.0, -1.0]:
		var fltMid: float = (objGate.objRoute.right_at(objGate.fltAt + objGate.fltClimb * CityWallGates.FLT_CLIMB_OFF) * fltSide).angle()
		for intK: int in range(8):
			var vc2A: Vector2 = Vector2.from_angle(fltMid - fltWide + fltWide * float(intK) * 0.25)
			var vc2B: Vector2 = Vector2.from_angle(fltMid - fltWide + fltWide * float(intK + 1) * 0.25)
			var vc3Out: Vector3 = _v3(vc2A + vc2B, 0.0)
			for intI: int in range(pckSide.size() - 1):
				var vc2P: Vector2 = pckSide[intI]
				var vc2Q: Vector2 = pckSide[intI + 1]
				_quad(_v3(objClimb.vc2Mid + vc2A * vc2P.x, vc2P.y), _v3(objClimb.vc2Mid + vc2B * vc2P.x, vc2P.y), _v3(objClimb.vc2Mid + vc2B * vc2Q.x, vc2Q.y), _v3(objClimb.vc2Mid + vc2A * vc2Q.x, vc2Q.y),
					vc3Out, arrCol[intI], objOut)
			# Its parapet, where it stands clear of the wall's own.
			vc2A = Vector2.from_angle(fltMid - fltRim + fltRim * float(intK) * 0.25)
			vc2B = Vector2.from_angle(fltMid - fltRim + fltRim * float(intK + 1) * 0.25)
			var vc2Rim: Vector2 = Vector2.ONE * (fltTop + CityWallMesh.FLT_PARAPET_HEIGHT)
			var fltIn: float = CityWallGates.FLT_CLIMB_FLOOR
			_quad(_v3(objClimb.vc2Mid + vc2A * fltIn, vc2Rim.x), _v3(objClimb.vc2Mid + vc2B * fltIn, vc2Rim.x), _v3(objClimb.vc2Mid + vc2B * CityWallGates.FLT_CLIMB_LEDGE, vc2Rim.x),
				_v3(objClimb.vc2Mid + vc2A * CityWallGates.FLT_CLIMB_LEDGE, vc2Rim.x), Vector3.UP, CityWallMesh.COL_LEDGE, objOut)
			_face(objClimb.vc2Mid + vc2A * fltIn, objClimb.vc2Mid + vc2B * fltIn, Vector2.ONE * (fltTop - 0.5), vc2Rim, -(vc2A + vc2B), CityWallMesh.COL_LEDGE, objOut)


## The side of the gate's passage with the doorway in it, and the short way through to the tower.
static func _climb_way_in(objGate: CityWallGates.Gate, objClimb: CityWallGates.Climb, fltLow: float, objOut: CityHighwayMesh.Out) -> void:
	var fltUnder: float = CityWallMesh.gate_top(objGate.objRoute, objGate.vc2Shift, objGate.fltAt, objOut)
	var fltEdge: float = objGate.fltClimb * CityHighways.FLT_GATE_HALF
	var fltFar: float = objGate.objRoute.fltHalf + CityWallMesh.FLT_FOOT_OUT
	var fltDoor: float = CityWallGates.FLT_DOORWAY
	var fltHead: float = objClimb.fltFloor + CityWallGates.FLT_DOORWAY_HIGH
	var vc2Out: Vector2 = objGate.vc2T * -objGate.fltClimb
	var arrSide: Array[Vector2] = [objGate.spot(fltEdge, -fltFar), objGate.inside(fltEdge, -fltDoor), objGate.inside(fltEdge, fltDoor), objGate.spot(fltEdge, fltFar)]
	_face(arrSide[0], arrSide[1], Vector2.ONE * fltLow, Vector2.ONE * fltUnder, vc2Out, CityWallMesh.COL_FOOT, objOut)
	_face(arrSide[2], arrSide[3], Vector2.ONE * fltLow, Vector2.ONE * fltUnder, vc2Out, CityWallMesh.COL_FOOT, objOut)
	_face(arrSide[1], arrSide[2], Vector2.ONE * fltHead, Vector2.ONE * fltUnder, vc2Out, CityWallMesh.COL_FOOT, objOut)
	var fltTurn: float = door_angle()
	var vc2In0: Vector2 = objClimb.at(-fltTurn, CityWallGates.FLT_CLIMB_IN)
	var vc2In1: Vector2 = objClimb.at(fltTurn, CityWallGates.FLT_CLIMB_IN)
	# Which of the two is on the same side as arrSide[1].
	if (vc2In1 - vc2In0).dot(arrSide[2] - arrSide[1]) < 0.0:
		var vc2Other: Vector2 = vc2In0
		vc2In0 = vc2In1
		vc2In1 = vc2Other
	var fltA: float = objOut.ground(arrSide[1]) + CityStreets.Y_KERB + 0.01
	var fltB: float = objOut.ground(arrSide[2]) + CityStreets.Y_KERB + 0.01
	_quad(_v3(arrSide[1], fltA), _v3(arrSide[2], fltB), _v3(vc2In1, objClimb.fltFloor), _v3(vc2In0, objClimb.fltFloor), Vector3.UP, COL_RAMP, objOut)
	_quad(_v3(arrSide[1], fltHead), _v3(arrSide[2], fltHead), _v3(vc2In1, fltHead), _v3(vc2In0, fltHead), Vector3.DOWN, COL_INSIDE, objOut)
	var vc2Across: Vector2 = arrSide[2] - arrSide[1]
	_face(arrSide[1], vc2In0, Vector2(minf(fltA, fltHead) - 1.0, objClimb.fltFloor - 1.0), Vector2.ONE * fltHead, vc2Across, COL_INSIDE, objOut)
	_face(arrSide[2], vc2In1, Vector2(minf(fltB, fltHead) - 1.0, objClimb.fltFloor - 1.0), Vector2.ONE * fltHead, -vc2Across, COL_INSIDE, objOut)
	# Up the kerb in front of it.
	var arrKerb: Array[Vector2] = []
	for vc2At: Vector2 in [Vector2(2.9, -fltDoor), Vector2(2.9, fltDoor), Vector2(1.0, fltDoor), Vector2(1.0, -fltDoor)]:
		arrKerb.append(objGate.inside(objGate.fltClimb * (CityHighways.FLT_GATE_HALF - vc2At.x), vc2At.y))
	var arrUp: Array[float] = [0.0, 0.0, CityStreets.Y_KERB + 0.02, CityStreets.Y_KERB + 0.02]
	_quad(_v3(arrKerb[0], objOut.ground(arrKerb[0]) + arrUp[0]), _v3(arrKerb[1], objOut.ground(arrKerb[1]) + arrUp[1]), _v3(arrKerb[2], objOut.ground(arrKerb[2]) + arrUp[2]), _v3(arrKerb[3], objOut.ground(arrKerb[3]) + arrUp[3]),
		Vector3.UP, COL_RAMP, objOut)
	# A lit frame round the doorway.
	var vc3T: Vector3 = _v3(objGate.vc2T, 0.0)
	var vc3N: Vector3 = _v3(objGate.vc2N, 0.0)
	var vc2Frame: Vector2 = objGate.inside(objGate.fltClimb * (CityHighways.FLT_GATE_HALF - 0.05), 0.0)
	objOut.objHigh.box(_v3(vc2Frame, fltHead + 0.12), vc3T * 0.1, Vector3.UP * 0.12, vc3N * (fltDoor + 0.25), COL_LAMP)
	for fltSide: float in [1.0, -1.0]:
		objOut.objHigh.box(_v3(vc2Frame + objGate.vc2N * (fltSide * (fltDoor + 0.12)), (fltHead + fltA) * 0.5), vc3T * 0.1, Vector3.UP * ((fltHead - fltA) * 0.5), vc3N * 0.12, COL_LAMP)


## Half the doorway's angle where it comes into the tower.
static func door_angle() -> float:
	return asin(CityWallGates.FLT_DOORWAY / CityWallGates.FLT_CLIMB_IN)


static func _climb_ramp(objClimb: CityWallGates.Climb, objOut: CityHighwayMesh.Out) -> void:
	var fltCore: float = CityWallGates.FLT_CLIMB_CORE
	var fltIn: float = CityWallGates.FLT_CLIMB_IN
	var fltBack: float = -CityWallGates.FLT_FLAT_BACK
	var fltDoor: float = door_angle()
	var fltDeep: float = objClimb.fltFloor - 1.5
	var fltHead: float = objClimb.fltFloor + CityWallGates.FLT_DOORWAY_HIGH
	# The round walls, inside and out.
	for intK: int in range(INT_SIDES):
		var fltA: float = fltDoor + (TAU - fltDoor * 2.0) * float(intK) / float(INT_SIDES)
		var fltB: float = fltDoor + (TAU - fltDoor * 2.0) * float(intK + 1) / float(INT_SIDES)
		var vc2Out: Vector2 = objClimb.at((fltA + fltB) * 0.5, 1.0) - objClimb.vc2Mid
		_face(objClimb.at(fltA, fltIn), objClimb.at(fltB, fltIn), Vector2.ONE * fltDeep, Vector2.ONE * objClimb.fltTop, -vc2Out, COL_INSIDE, objOut)
		var fltC: float = TAU * float(intK) / float(INT_SIDES)
		var fltD: float = TAU * float(intK + 1) / float(INT_SIDES)
		_face(objClimb.at(fltC, fltCore), objClimb.at(fltD, fltCore), Vector2.ONE * fltDeep, Vector2.ONE * objClimb.fltTop, objClimb.at((fltC + fltD) * 0.5, 1.0) - objClimb.vc2Mid, COL_INSIDE, objOut)
	_face(objClimb.at(-fltDoor, fltIn), objClimb.at(fltDoor, fltIn), Vector2.ONE * fltHead, Vector2.ONE * objClimb.fltTop, objClimb.vc2Mid - objClimb.at(0.0, 1.0), COL_INSIDE, objOut)
	# The ramp, from behind the doorway to the top.
	var intSteps: int = ceili((objClimb.fltEnd - fltBack) / 0.13)
	for intK: int in range(intSteps):
		var fltA: float = lerpf(fltBack, objClimb.fltEnd, float(intK) / float(intSteps))
		var fltB: float = lerpf(fltBack, objClimb.fltEnd, float(intK + 1) / float(intSteps))
		var fltYa: float = objClimb.height(fltA)
		var fltYb: float = objClimb.height(fltB)
		_quad(_v3(objClimb.at(fltA, fltCore), fltYa), _v3(objClimb.at(fltA, fltIn), fltYa), _v3(objClimb.at(fltB, fltIn), fltYb), _v3(objClimb.at(fltB, fltCore), fltYb), Vector3.UP, COL_RAMP, objOut)
		if fltB > TAU + fltBack - 0.2:
			_quad(_v3(objClimb.at(fltA, fltCore), fltYa - FLT_SLAB), _v3(objClimb.at(fltA, fltIn), fltYa - FLT_SLAB), _v3(objClimb.at(fltB, fltIn), fltYb - FLT_SLAB), _v3(objClimb.at(fltB, fltCore), fltYb - FLT_SLAB),
				Vector3.DOWN, COL_INSIDE, objOut)
		if intK % 6 == 3:
			# A lamp on the wall and a stripe on the core.
			var vc2Lamp: Vector2 = objClimb.at(fltA, fltIn - 0.08)
			var vc2To: Vector2 = Vector2.from_angle(objClimb.fltDoor + fltA)
			objOut.objHigh.box(_v3(vc2Lamp, fltYa + 3.0), _v3(vc2To, 0.0) * 0.08, Vector3.UP * 0.12, _v3(vc2To.orthogonal(), 0.0) * 0.9, COL_LAMP)
	# Behind the doorway's floor, up to the ramp's next turn over it.
	var fltOver: float = minf(objClimb.height(TAU + fltBack), objClimb.fltTop)
	_face(objClimb.at(fltBack, fltCore), objClimb.at(fltBack, fltIn), Vector2.ONE * objClimb.fltFloor, Vector2.ONE * fltOver, objClimb.at(0.0, 1.0) - objClimb.at(fltBack, 1.0), COL_INSIDE, objOut)


## The tower's top: the floor round the hole, the rails, and the guards' hut.
static func _climb_top(objClimb: CityWallGates.Climb, objOut: CityHighwayMesh.Out) -> void:
	var fltTop: float = objClimb.fltTop
	var fltCore: float = CityWallGates.FLT_CLIMB_CORE
	var fltIn: float = CityWallGates.FLT_CLIMB_IN
	var fltFrom: float = objClimb.hole_from()
	var fltHole: float = objClimb.fltEnd - fltFrom
	var vc3Mid: Vector3 = _v3(objClimb.vc2Mid, fltTop)
	var intHole: int = ceili(fltHole / 0.2)
	var intRest: int = ceili((TAU - fltHole) / 0.2)
	for intK: int in range(intHole + intRest):
		var bolHole: bool = intK < intHole
		var fltA: float = fltFrom + fltHole * float(intK) / float(intHole) if bolHole else objClimb.fltEnd + (TAU - fltHole) * float(intK - intHole) / float(intRest)
		var fltB: float = fltFrom + fltHole * float(intK + 1) / float(intHole) if bolHole else objClimb.fltEnd + (TAU - fltHole) * float(intK + 1 - intHole) / float(intRest)
		var vc2C0: Vector2 = objClimb.at(fltA, fltCore)
		var vc2C1: Vector2 = objClimb.at(fltB, fltCore)
		var vc2I0: Vector2 = objClimb.at(fltA, fltIn)
		var vc2I1: Vector2 = objClimb.at(fltB, fltIn)
		for objTo: CityMeshBuilder in [objOut.objHigh, objOut.objCol]:
			objTo.tri_out(vc3Mid, _v3(vc2C0, fltTop), _v3(vc2C1, fltTop), Vector3.UP, COL_FLOOR)
		_quad(_v3(vc2I0, fltTop), _v3(vc2I1, fltTop), _v3(objClimb.at(fltB, CityWallGates.FLT_CLIMB_FLOOR), fltTop), _v3(objClimb.at(fltA, CityWallGates.FLT_CLIMB_FLOOR), fltTop), Vector3.UP, COL_FLOOR, objOut)
		if bolHole:
			for objTo: CityMeshBuilder in [objOut.objHigh, objOut.objCol]:
				var fltR0: float = fltCore - FLT_RAIL_THICK * 0.5
				var fltR1: float = fltIn + FLT_RAIL_THICK * 0.5
				objTo.wall(objClimb.at(fltA, fltR0), objClimb.at(fltB, fltR0), fltTop, fltTop, FLT_RAIL, FLT_RAIL_THICK, COL_RAIL)
				objTo.wall(objClimb.at(fltA, fltR1), objClimb.at(fltB, fltR1), fltTop, fltTop, FLT_RAIL, FLT_RAIL_THICK, COL_RAIL)
			continue
		_quad(_v3(vc2C0, fltTop), _v3(vc2C1, fltTop), _v3(vc2I1, fltTop), _v3(vc2I0, fltTop), Vector3.UP, COL_FLOOR, objOut)
		var fltY: float = fltTop - CityWallGates.FLT_TOP_THICK
		_quad(_v3(vc2C0, fltY), _v3(vc2C1, fltY), _v3(vc2I1, fltY), _v3(vc2I0, fltY), Vector3.DOWN, COL_INSIDE, objOut)
	# The hole's low end: the floor's edge, and a rail over it.
	_face(objClimb.at(fltFrom, fltCore), objClimb.at(fltFrom, fltIn), Vector2.ONE * (fltTop - CityWallGates.FLT_TOP_THICK), Vector2.ONE * fltTop, objClimb.at(fltFrom + 0.1, 1.0) - objClimb.at(fltFrom, 1.0), COL_RAIL, objOut)
	for objTo: CityMeshBuilder in [objOut.objHigh, objOut.objCol]:
		var fltRail: float = fltFrom - 0.015
		objTo.wall(objClimb.at(fltRail, fltCore - FLT_RAIL_THICK), objClimb.at(fltRail, fltIn + FLT_RAIL_THICK), fltTop, fltTop, FLT_RAIL, FLT_RAIL_THICK, COL_RAIL)
	# The hut: lit slits on all sides under an overhanging roof, and a beacon.
	var vc2X: Vector2 = Vector2.from_angle(objClimb.fltDoor)
	var vc3X: Vector3 = _v3(vc2X, 0.0)
	var vc3Z: Vector3 = _v3(vc2X.orthogonal(), 0.0)
	for objTo: CityMeshBuilder in [objOut.objHigh, objOut.objCol]:
		objTo.box(vc3Mid + Vector3.UP * 1.45, vc3X * 2.2, Vector3.UP * 1.45, vc3Z * 2.2, COL_HUT)
		objTo.box(vc3Mid + Vector3.UP * 3.05, vc3X * 2.8, Vector3.UP * 0.15, vc3Z * 2.8, CityWallMesh.COL_LEDGE)
	objOut.objHigh.box(vc3Mid + Vector3.UP * 1.9, vc3X * 2.24, Vector3.UP * 0.35, vc3Z * 1.7, COL_LAMP)
	objOut.objHigh.box(vc3Mid + Vector3.UP * 1.9, vc3X * 1.7, Vector3.UP * 0.35, vc3Z * 2.24, COL_LAMP)
	objOut.objHigh.box(vc3Mid + Vector3.UP * 4.4, vc3X * 0.08, Vector3.UP * 1.2, vc3Z * 0.08, CityWallMesh.COL_RIB)
	CityWallMesh._light(vc3Mid + Vector3.UP * 5.8, 0.4, CityWallMesh.COL_WARN, objOut)


# ---------------------------------------------------------------- the halls

## A way out of a hall: its direction, and its height from the walkway. bolSill: only a look-out.
class Opening:
	extends RefCounted
	var fltAngle: float = 0.0
	var fltFrom: float = 0.0
	var fltTo: float = 0.0

	func _init(fltWay: float, fltLow: float, fltHigh: float) -> void:
		fltAngle = fltWay
		fltFrom = fltLow
		fltTo = fltHigh


## A round tower of fltRadius, fltOver higher than the walkway, solid up to that and with a hall of fltIn metres over it. fltWalk:
## the walkway's height, fltLevel the ground's, fltLow the foundation's.
static func hall(vc2C: Vector2, fltRadius: float, fltIn: float, fltOver: float, fltCeiling: float, fltWalk: float, fltLevel: float, fltLow: float, arrOpen: Array[Opening], objOut: CityHighwayMesh.Out) -> void:
	var fltTop: float = fltWalk + fltOver
	var pckSide: PackedVector2Array = PackedVector2Array([Vector2(fltRadius, fltLow), Vector2(fltRadius, fltLevel + CityWallMesh.FLT_FOOT), Vector2(fltRadius - 1.0, fltLevel + CityWallMesh.FLT_FOOT),
		Vector2(fltRadius - 3.0, fltTop - 9.0), Vector2(fltRadius, fltTop - 6.0), Vector2(fltRadius, fltTop)])
	var arrCol: Array[Color] = [CityWallMesh.COL_FOOT, CityWallMesh.COL_FOOT, CityWallMesh.COL_WALL, CityWallMesh.COL_LEDGE, CityWallMesh.COL_LEDGE]
	var fltHalf: float = asin(CityWallGates.FLT_ARCH / fltIn)
	arrOpen.sort_custom(func(objA: Opening, objB: Opening) -> bool: return fposmod(objA.fltAngle, TAU) < fposmod(objB.fltAngle, TAU))
	var vc3Floor: Vector3 = _v3(vc2C, fltWalk)
	for intO: int in range(maxi(arrOpen.size(), 1)):
		var objHere: Opening = arrOpen[intO] if not arrOpen.is_empty() else null
		var fltStart: float = fposmod(objHere.fltAngle, TAU) if objHere != null else 0.0
		var fltNext: float = fposmod(arrOpen[(intO + 1) % arrOpen.size()].fltAngle, TAU) if objHere != null else TAU
		if fltNext <= fltStart:
			fltNext += TAU
		# The opening itself in two slices, then the wall on to the next one.
		var pckAt: PackedFloat32Array = PackedFloat32Array([fltStart - fltHalf, fltStart, fltStart + fltHalf]) if objHere != null else PackedFloat32Array([fltStart])
		var intWall: int = maxi(ceili((fltNext - fltHalf - pckAt[-1]) / (TAU / float(INT_SIDES))), 1)
		var fltWallFrom: float = pckAt[-1]
		var fltWallTo: float = fltNext - fltHalf if objHere != null else TAU
		for intK: int in range(intWall):
			pckAt.append(lerpf(fltWallFrom, fltWallTo, float(intK + 1) / float(intWall)))
		for intK: int in range(pckAt.size() - 1):
			var bolOpen: bool = objHere != null and intK < 2
			var vc2Gap: Vector2 = Vector2(fltWalk + objHere.fltFrom, fltWalk + objHere.fltTo) if bolOpen else Vector2(INF, INF)
			_slice(vc2C, pckAt[intK], pckAt[intK + 1], pckSide, arrCol, fltIn, Vector2(fltWalk, fltWalk + fltCeiling), vc2Gap, objOut)
			var vc2A: Vector2 = vc2C + Vector2.from_angle(pckAt[intK]) * fltIn
			var vc2B: Vector2 = vc2C + Vector2.from_angle(pckAt[intK + 1]) * fltIn
			for objTo: CityMeshBuilder in [objOut.objHigh, objOut.objCol]:
				objTo.tri_out(vc3Floor, _v3(vc2A, fltWalk), _v3(vc2B, fltWalk), Vector3.UP, COL_FLOOR)
				objTo.tri_out(vc3Floor + Vector3.UP * fltCeiling, _v3(vc2A, fltWalk + fltCeiling), _v3(vc2B, fltWalk + fltCeiling), Vector3.DOWN, COL_INSIDE)
				objTo.tri_out(_v3(vc2C, fltTop), _v3(vc2C + (vc2A - vc2C) * fltRadius / fltIn, fltTop), _v3(vc2C + (vc2B - vc2C) * fltRadius / fltIn, fltTop), Vector3.UP, CityWallMesh.COL_LEDGE)
			if not bolOpen and intK % 2 == 1:
				var vc2Lamp: Vector2 = (vc2A + vc2B) * 0.5
				var vc2To: Vector2 = (vc2Lamp - vc2C).normalized()
				objOut.objHigh.box(_v3(vc2Lamp - vc2To * 0.1, fltWalk + fltCeiling * 0.62), _v3(vc2To, 0.0) * 0.1, Vector3.UP * 0.18, _v3(vc2To.orthogonal(), 0.0) * 1.2, COL_LAMP)
		if objHere != null:
			for fltEnd: float in [-1.0, 1.0]:
				_jamb(vc2C, fltStart + fltEnd * fltHalf, -fltEnd, pckSide, fltIn, fltWalk + objHere.fltFrom, fltWalk + objHere.fltTo, objOut)


## One slice of a hall's round wall: outside from the foundation up, inside from the floor to the ceiling (vc2Room), left open
## between the two heights of vc2Gap, with a floor and a lintel there.
static func _slice(vc2C: Vector2, fltA: float, fltB: float, pckSide: PackedVector2Array, arrCol: Array[Color], fltIn: float, vc2Room: Vector2, vc2Gap: Vector2, objOut: CityHighwayMesh.Out) -> void:
	var vc2A: Vector2 = Vector2.from_angle(fltA)
	var vc2B: Vector2 = Vector2.from_angle(fltB)
	var vc3Out: Vector3 = _v3(vc2A + vc2B, 0.0)
	for intI: int in range(pckSide.size() - 1):
		var vc2P: Vector2 = pckSide[intI]
		var vc2Q: Vector2 = pckSide[intI + 1]
		for vc2Part: Vector2 in _outside(vc2P.y, vc2Q.y, vc2Gap):
			var fltR0: float = _radius_at(vc2P, vc2Q, vc2Part.x) if vc2Q.y > vc2P.y else vc2P.x
			var fltR1: float = _radius_at(vc2P, vc2Q, vc2Part.y) if vc2Q.y > vc2P.y else vc2Q.x
			_quad(_v3(vc2C + vc2A * fltR0, vc2Part.x), _v3(vc2C + vc2B * fltR0, vc2Part.x), _v3(vc2C + vc2B * fltR1, vc2Part.y), _v3(vc2C + vc2A * fltR1, vc2Part.y),
				vc3Out + (Vector3.UP * 4.0 if vc2Q.y <= vc2P.y else Vector3.ZERO), arrCol[intI], objOut)
	for vc2Part: Vector2 in _outside(vc2Room.x, vc2Room.y, vc2Gap):
		_face(vc2C + vc2A * fltIn, vc2C + vc2B * fltIn, Vector2.ONE * vc2Part.x, Vector2.ONE * vc2Part.y, -(vc2A + vc2B), COL_INSIDE, objOut)
	if not is_finite(vc2Gap.x):
		return
	for intEnd: int in range(2):
		var fltY: float = vc2Gap[intEnd]
		var fltR: float = _profile_at(pckSide, fltY)
		_quad(_v3(vc2C + vc2A * fltIn, fltY), _v3(vc2C + vc2B * fltIn, fltY), _v3(vc2C + vc2B * fltR, fltY), _v3(vc2C + vc2A * fltR, fltY), Vector3.UP if intEnd == 0 else Vector3.DOWN,
			COL_FLOOR if intEnd == 0 else COL_INSIDE, objOut)


## The side of an opening, through the thickness of the wall. fltFace: 1 or -1, which way round it faces.
static func _jamb(vc2C: Vector2, fltAngle: float, fltFace: float, pckSide: PackedVector2Array, fltIn: float, fltFrom: float, fltTo: float, objOut: CityHighwayMesh.Out) -> void:
	var vc2To: Vector2 = Vector2.from_angle(fltAngle)
	var vc2Out: Vector2 = Vector2(-vc2To.y, vc2To.x) * fltFace
	var pckY: PackedFloat32Array = PackedFloat32Array([fltFrom])
	for vc2P: Vector2 in pckSide:
		if vc2P.y > fltFrom + 0.01 and vc2P.y < fltTo - 0.01:
			pckY.append(vc2P.y)
	pckY.append(fltTo)
	for intI: int in range(pckY.size() - 1):
		_quad(_v3(vc2C + vc2To * fltIn, pckY[intI]), _v3(vc2C + vc2To * _profile_at(pckSide, pckY[intI]), pckY[intI]), _v3(vc2C + vc2To * _profile_at(pckSide, pckY[intI + 1]), pckY[intI + 1]),
			_v3(vc2C + vc2To * fltIn, pckY[intI + 1]), _v3(vc2Out, 0.0), CityWallMesh.COL_LEDGE, objOut)


## What of the heights fltLow to fltHigh is outside a gap, as [from, to] pairs.
static func _outside(fltLow: float, fltHigh: float, vc2Gap: Vector2) -> Array[Vector2]:
	if not is_finite(vc2Gap.x) or vc2Gap.x >= fltHigh or vc2Gap.y <= fltLow:
		return [Vector2(fltLow, fltHigh)]
	var arrOut: Array[Vector2] = []
	if vc2Gap.x > fltLow + 0.01:
		arrOut.append(Vector2(fltLow, vc2Gap.x))
	if vc2Gap.y < fltHigh - 0.01:
		arrOut.append(Vector2(vc2Gap.y, fltHigh))
	return arrOut


static func _radius_at(vc2P: Vector2, vc2Q: Vector2, fltY: float) -> float:
	return remap(fltY, vc2P.y, vc2Q.y, vc2P.x, vc2Q.x)


static func _profile_at(pckSide: PackedVector2Array, fltY: float) -> float:
	for intI: int in range(pckSide.size() - 1):
		if fltY >= pckSide[intI].y and fltY <= pckSide[intI + 1].y and pckSide[intI + 1].y > pckSide[intI].y:
			return _radius_at(pckSide[intI], pckSide[intI + 1], fltY)
	return pckSide[-1].x
