class_name CityShoreWaysMesh
extends RefCounted
## Meshes the ways out of the water (CityShoreWays): boat ramps with their paving across the shore
## park, stairs and beaches, into the "street" surface (lamps into "details") and the collision. The
## parapet's opening is CityStreets'. Their undersides stand on nothing: all of that is under water.

const COL_CONCRETE: Color = Color(0.36, 0.36, 0.35, 0.0)
const COL_GROOVE: Color = Color(0.27, 0.27, 0.27, 0.0)
const COL_STEP: Color = Color(0.45, 0.44, 0.42, 0.02)
const COL_RISER: Color = Color(0.3, 0.29, 0.28, 0.0)
const COL_SAND: Color = Color(0.5, 0.42, 0.27, 0.02)
const COL_SAND_WET: Color = Color(0.3, 0.25, 0.17, 0.02)
## Their sides go down this far under the water, metres.
const FLT_FOOT: float = 2.5
## Sand up to this far over the water is wet, metres.
const FLT_WASH: float = 0.35
## From a ferry landing's way in down to its deck, metres.
const FLT_DOWN: float = 1.5
## The sand goes round past the ends of its front edge by this much, to run in under the land.
const FLT_ROUND: float = PI * 0.5 + 0.6


static func build(objData: CityCellData, dicB: Dictionary[String, CityMeshBuilder]) -> void:
	var objStreet: CityMeshBuilder = dicB["street"]
	var objCol: CityMeshBuilder = dicB["collision"]
	for objWay: CityShoreWays.WayOut in objData.arrWaysOut:
		var fltFoot: float = objData.fltWaterLevel - FLT_FOOT
		match objWay.intKind:
			CityShoreWays.Kind.RAMP:
				_landing(objWay, objStreet, objCol, fltFoot, COL_CONCRETE, Vector2.ZERO)
				_ramp(objWay, objStreet, objCol, fltFoot)
				_paving(objWay, objStreet, objCol)
			CityShoreWays.Kind.STAIRS:
				_landing(objWay, objStreet, objCol, fltFoot, COL_STEP, Vector2.ZERO)
				_stairs(objWay, objStreet, objCol, fltFoot, CityShoreWays.step_rise(objWay.fltTop, objData.fltWaterLevel))
			CityShoreWays.Kind.BEACH:
				_landing(objWay, objStreet, objCol, fltFoot, COL_SAND, CityBlockout.VC2_UV_DRY)
				_beach(objData, objWay, objStreet, objCol)
			CityShoreWays.Kind.LANDING:
				_landing(objWay, objStreet, objCol, fltFoot, COL_CONCRETE, Vector2.ZERO)
				# Down onto the ferry's deck, which goes on from here.
				for objInto: CityMeshBuilder in [objStreet, objCol]:
					_slope(objWay, objInto, -objWay.fltHalf, objWay.fltHalf, 0.0, FLT_DOWN, objWay.fltTop, CityBuildings.Y_DECK, CityBuildings.Y_DECK - 0.3, COL_CONCRETE)
				_paving(objWay, objStreet, objCol)
		_lamps(objWay, dicB["details"])


## A spot in the way out's frame (along the shore, out over the water), at a height.
static func _at(objWay: CityShoreWays.WayOut, fltAlong: float, fltOut: float, fltY: float) -> Vector3:
	var vc2P: Vector2 = objWay.to_cell(fltAlong, fltOut)
	return Vector3(vc2P.x, fltY, vc2P.y)


## How high the top is solid: flush with the shore park where that is what lies behind it (its
## footpath is only drawn, 3 cm up), as a jetski run ashore catches on the smallest lip.
static func _solid_top(objWay: CityShoreWays.WayOut) -> float:
	return objWay.fltTop if objWay.intKind == CityShoreWays.Kind.RAMP else CityStreets.Y_PARK


## The level bit from the shoreline to the straight front edge.
static func _landing(objWay: CityShoreWays.WayOut, objOut: CityMeshBuilder, objCol: CityMeshBuilder, fltFoot: float, colTop: Color, vc2Uv: Vector2) -> void:
	for objInto: CityMeshBuilder in [objOut, objCol]:
		var fltY: float = objWay.fltTop if objInto == objOut else _solid_top(objWay)
		for intI: int in range(objWay.pckEdge.size() - 1):
			var vc2A: Vector2 = objWay.pckEdge[intI]
			var vc2B: Vector2 = objWay.pckEdge[intI + 1]
			objInto.tri_out(_at(objWay, vc2A.x, vc2A.y, fltY), _at(objWay, vc2B.x, vc2B.y, fltY), _at(objWay, vc2B.x, 0.0, fltY), Vector3.UP, colTop, vc2Uv)
			objInto.tri_out(_at(objWay, vc2A.x, vc2A.y, fltY), _at(objWay, vc2B.x, 0.0, fltY), _at(objWay, vc2A.x, 0.0, fltY), Vector3.UP, colTop, vc2Uv)
		var vc2Side: Vector2 = objWay.side()
		for intEnd: int in [0, objWay.pckEdge.size() - 1]:
			var vc2E: Vector2 = objWay.pckEdge[intEnd]
			if vc2E.y < -0.01:
				objInto.quad_out(_at(objWay, vc2E.x, vc2E.y, fltY), _at(objWay, vc2E.x, 0.0, fltY), _at(objWay, vc2E.x, 0.0, fltFoot),
					_at(objWay, vc2E.x, vc2E.y, fltFoot), Vector3(vc2Side.x, 0.0, vc2Side.y) * signf(vc2E.x), colTop)


## A solid block between two distances along the shore, its top sloping from fltY0 at fltOut0 to
## fltY1 at fltOut1.
static func _slope(objWay: CityShoreWays.WayOut, objOut: CityMeshBuilder, fltA: float, fltB: float, fltOut0: float, fltOut1: float,
		fltY0: float, fltY1: float, fltFoot: float, colIn: Color) -> void:
	var vc3Side: Vector3 = Vector3(objWay.side().x, 0.0, objWay.side().y)
	var vc3Out: Vector3 = Vector3(objWay.vc2Out.x, 0.0, objWay.vc2Out.y)
	objOut.quad_out(_at(objWay, fltA, fltOut0, fltY0), _at(objWay, fltB, fltOut0, fltY0), _at(objWay, fltB, fltOut1, fltY1), _at(objWay, fltA, fltOut1, fltY1),
		vc3Out * (fltY0 - fltY1) + Vector3.UP * (fltOut1 - fltOut0), colIn)
	for fltX: float in [fltA, fltB]:
		objOut.quad_out(_at(objWay, fltX, fltOut0, fltY0), _at(objWay, fltX, fltOut1, fltY1), _at(objWay, fltX, fltOut1, fltFoot), _at(objWay, fltX, fltOut0, fltFoot),
			vc3Side * (1.0 if fltX > (fltA + fltB) * 0.5 else -1.0), colIn)
	objOut.quad_out(_at(objWay, fltA, fltOut1, fltY1), _at(objWay, fltB, fltOut1, fltY1), _at(objWay, fltB, fltOut1, fltFoot), _at(objWay, fltA, fltOut1, fltFoot), vc3Out, colIn)
	# The end towards the land shows where it stands up over the top.
	objOut.quad_out(_at(objWay, fltA, fltOut0, fltY0), _at(objWay, fltB, fltOut0, fltY0), _at(objWay, fltB, fltOut0, fltFoot), _at(objWay, fltA, fltOut0, fltFoot), -vc3Out, colIn)


# ---------------------------------------------------------------- the three kinds

static func _ramp(objWay: CityShoreWays.WayOut, objOut: CityMeshBuilder, objCol: CityMeshBuilder, fltFoot: float) -> void:
	var fltH: float = objWay.fltHalf
	var fltIn: float = fltH - CityShoreWays.FLT_CHEEK
	var fltL: float = objWay.fltLength
	var fltEnd: float = objWay.fltTop - fltL * CityShoreWays.FLT_RAMP_SLOPE
	for objInto: CityMeshBuilder in [objOut, objCol]:
		_slope(objWay, objInto, -fltIn, fltIn, 0.0, fltL, objWay.fltTop, fltEnd, minf(fltFoot, fltEnd - 0.1), COL_CONCRETE)
		for fltSide: float in [-1.0, 1.0]:
			_slope(objWay, objInto, minf(fltIn * fltSide, fltH * fltSide), maxf(fltIn * fltSide, fltH * fltSide), 0.0, fltL,
				objWay.fltTop + 0.25, fltEnd + 0.25, minf(fltFoot, fltEnd - 0.1), COL_STEP)
	# Grooves across it, for grip.
	var fltS: float = 1.0
	while fltS < fltL - 6.0:
		var fltY: float = objWay.fltTop - fltS * CityShoreWays.FLT_RAMP_SLOPE + 0.02
		var fltY1: float = fltY - 0.22 * CityShoreWays.FLT_RAMP_SLOPE
		objOut.quad_out(_at(objWay, -fltIn + 0.3, fltS, fltY), _at(objWay, fltIn - 0.3, fltS, fltY), _at(objWay, fltIn - 0.3, fltS + 0.22, fltY1),
			_at(objWay, -fltIn + 0.3, fltS + 0.22, fltY1), Vector3.UP, COL_GROOVE)
		fltS += 1.0


## A boat ramp's way across the shore park (over its kerb) and the grass to the road.
static func _paving(objWay: CityShoreWays.WayOut, objOut: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltIn: float = objWay.fltHalf - CityShoreWays.FLT_CHEEK
	# [how far inland, height], from the shoreline to the road.
	var arrLine: Array[Vector2] = [Vector2(objWay.fltPark, objWay.fltTop), Vector2(objWay.fltPark + 1.3, 0.03), Vector2(objWay.fltInland, 0.03)]
	for objInto: CityMeshBuilder in [objOut, objCol]:
		# Level, from each bit of the shoreline back to a straight line, then on in lengths that
		# follow the ground.
		var fltFirst: float = CityShoreWays.FLT_BEND + 0.5
		for intI: int in range(objWay.pckEdge.size() - 1):
			var vc2A: Vector2 = objWay.pckEdge[intI]
			var vc2B: Vector2 = objWay.pckEdge[intI + 1]
			var fltA: float = clampf(vc2A.x, -fltIn, fltIn)
			var fltB: float = clampf(vc2B.x, -fltIn, fltIn)
			if fltB - fltA > 0.001:
				objInto.quad_out(_at(objWay, fltA, vc2A.lerp(vc2B, inverse_lerp(vc2A.x, vc2B.x, fltA)).y, objWay.fltTop),
					_at(objWay, fltB, vc2A.lerp(vc2B, inverse_lerp(vc2A.x, vc2B.x, fltB)).y, objWay.fltTop),
					_at(objWay, fltB, -fltFirst, objWay.fltTop), _at(objWay, fltA, -fltFirst, objWay.fltTop), Vector3.UP, COL_CONCRETE)
		var vc2From: Vector2 = Vector2(fltFirst, objWay.fltTop)
		for vc2To: Vector2 in arrLine:
			var intParts: int = maxi(1, ceili((vc2To.x - vc2From.x) / 3.0))
			for intK: int in range(intParts):
				var vc2P: Vector2 = vc2From.lerp(vc2To, float(intK) / float(intParts))
				var vc2Q: Vector2 = vc2From.lerp(vc2To, float(intK + 1) / float(intParts))
				objInto.quad_out(_at(objWay, -fltIn, -vc2P.x, vc2P.y), _at(objWay, fltIn, -vc2P.x, vc2P.y), _at(objWay, fltIn, -vc2Q.x, vc2Q.y),
					_at(objWay, -fltIn, -vc2Q.x, vc2Q.y), Vector3.UP, COL_CONCRETE)
				for fltX: float in [-fltIn, fltIn]:
					objOut.quad_out(_at(objWay, fltX, -vc2P.x, vc2P.y), _at(objWay, fltX, -vc2Q.x, vc2Q.y), _at(objWay, fltX, -vc2Q.x, vc2Q.y - 0.14),
						_at(objWay, fltX, -vc2P.x, vc2P.y - 0.14), Vector3(objWay.side().x, 0.0, objWay.side().y) * signf(fltX), COL_CONCRETE)
			vc2From = vc2To


static func _stairs(objWay: CityShoreWays.WayOut, objOut: CityMeshBuilder, objCol: CityMeshBuilder, fltFoot: float, fltRise: float) -> void:
	var fltH: float = objWay.fltHalf
	var fltIn: float = fltH - CityShoreWays.FLT_CHEEK
	var fltRun: float = CityShoreWays.FLT_STEP_RUN
	var intSteps: int = roundi(objWay.fltLength / fltRun)
	var vc3Out: Vector3 = Vector3(objWay.vc2Out.x, 0.0, objWay.vc2Out.y)
	for intI: int in range(intSteps):
		var fltY: float = objWay.fltTop - float(intI) * fltRise
		var fltS: float = float(intI) * fltRun
		objOut.quad_out(_at(objWay, -fltIn, fltS, fltY), _at(objWay, fltIn, fltS, fltY), _at(objWay, fltIn, fltS, fltY - fltRise), _at(objWay, -fltIn, fltS, fltY - fltRise),
			vc3Out, COL_RISER)
		objOut.quad_out(_at(objWay, -fltIn, fltS, fltY - fltRise), _at(objWay, fltIn, fltS, fltY - fltRise), _at(objWay, fltIn, fltS + fltRun, fltY - fltRise),
			_at(objWay, -fltIn, fltS + fltRun, fltY - fltRise), Vector3.UP, COL_STEP)
	var fltEnd: float = objWay.fltTop - float(intSteps) * fltRise
	var fltLow: float = minf(fltFoot, fltEnd - 0.1)
	# Solid as a smooth slope over the steps' edges.
	_slope(objWay, objCol, -fltIn, fltIn, 0.0, objWay.fltLength, _solid_top(objWay), fltEnd, fltLow, COL_STEP)
	for objInto: CityMeshBuilder in [objOut, objCol]:
		for fltSide: float in [-1.0, 1.0]:
			_slope(objWay, objInto, minf(fltIn * fltSide, fltH * fltSide), maxf(fltIn * fltSide, fltH * fltSide), 0.0, objWay.fltLength,
				objWay.fltTop + 0.5, fltEnd + 0.5, fltLow, COL_STEP)


## Sand falling away evenly from the front edge, round both its ends.
static func _beach(objData: CityCellData, objWay: CityShoreWays.WayOut, objOut: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltH: float = objWay.fltHalf
	# Where each line down the sand starts along the front edge, and which way it goes (0 straight out).
	var arrLines: Array[Vector2] = []
	for intI: int in range(9):
		arrLines.append(Vector2(-fltH, -FLT_ROUND * (1.0 - float(intI) / 9.0)))
	var intAcross: int = ceili(fltH * 2.0 / 4.0)
	for intI: int in range(intAcross + 1):
		arrLines.append(Vector2(lerpf(-fltH, fltH, float(intI) / float(intAcross)), 0.0))
	for intI: int in range(9):
		arrLines.append(Vector2(fltH, FLT_ROUND * float(intI + 1) / 9.0))
	# Heights over the water at each row: closer together where the wet sand starts.
	var fltDry: float = objWay.fltTop - objData.fltWaterLevel
	var arrHeights: Array[float] = [fltDry, fltDry * 0.72, fltDry * 0.45, FLT_WASH, 0.0, -FLT_WASH * 2.0, -CityShoreWays.FLT_DEEP]
	var fltPhase: float = CitySettings.rand01([objWay.intSeed, 21]) * TAU
	var arrGrid: Array[PackedVector3Array] = []
	var arrNormals: Array[PackedVector3Array] = []
	for intL: int in range(arrLines.size()):
		var vc2Way: Vector2 = Vector2(sin(arrLines[intL].y), cos(arrLines[intL].y))
		# A little further out here and there, so the water's edge isn't ruled.
		var fltReach: float = 1.0 - 0.09 * (1.0 + sin(float(intL) * 0.9 + fltPhase)) * 0.5 * clampf(cos(arrLines[intL].y) + 0.4, 0.0, 1.0)
		var pckLine: PackedVector3Array = PackedVector3Array()
		var pckN: PackedVector3Array = PackedVector3Array()
		var vc2World: Vector2 = objWay.side() * vc2Way.x + objWay.vc2Out * vc2Way.y
		for fltHeight: float in arrHeights:
			var fltD: float = (fltDry - fltHeight) / CityShoreWays.FLT_BEACH_SLOPE * fltReach
			pckLine.append(_at(objWay, arrLines[intL].x + vc2Way.x * fltD, maxf(vc2Way.y * fltD, -CityShoreWays.FLT_TUCK), objData.fltWaterLevel + fltHeight))
			pckN.append(Vector3(vc2World.x * CityShoreWays.FLT_BEACH_SLOPE, 1.0, vc2World.y * CityShoreWays.FLT_BEACH_SLOPE).normalized())
		arrGrid.append(pckLine)
		arrNormals.append(pckN)
	for intL: int in range(arrGrid.size() - 1):
		for intR: int in range(arrHeights.size() - 1):
			var colSand: Color = COL_SAND if arrHeights[intR + 1] >= FLT_WASH else COL_SAND_WET
			# Wet sand shines a little; dry sand is rough.
			var vc2Uv: Vector2 = CityBlockout.VC2_UV_DRY if arrHeights[intR + 1] >= FLT_WASH else Vector2.ZERO
			_sand(objOut, arrGrid, arrNormals, [Vector2i(intL, intR), Vector2i(intL + 1, intR), Vector2i(intL + 1, intR + 1)], colSand, vc2Uv)
			_sand(objOut, arrGrid, arrNormals, [Vector2i(intL, intR), Vector2i(intL + 1, intR + 1), Vector2i(intL, intR + 1)], colSand, vc2Uv)
			for arrTri: Array in [[Vector2i(intL, intR), Vector2i(intL + 1, intR), Vector2i(intL + 1, intR + 1)],
					[Vector2i(intL, intR), Vector2i(intL + 1, intR + 1), Vector2i(intL, intR + 1)]]:
				var pckTri: PackedVector3Array = PackedVector3Array()
				for vc2iAt: Vector2i in arrTri:
					var vc3P: Vector3 = arrGrid[vc2iAt.x][vc2iAt.y]
					pckTri.append(Vector3(vc3P.x, minf(vc3P.y, _solid_top(objWay)), vc3P.z))
				objCol.tri_out(pckTri[0], pckTri[1], pckTri[2], Vector3.UP, colSand)


## One smooth triangle of sand, facing up.
static func _sand(objOut: CityMeshBuilder, arrGrid: Array[PackedVector3Array], arrNormals: Array[PackedVector3Array], arrTri: Array[Vector2i], colIn: Color, vc2Uv: Vector2) -> void:
	var vc3A: Vector3 = arrGrid[arrTri[0].x][arrTri[0].y]
	var vc3B: Vector3 = arrGrid[arrTri[1].x][arrTri[1].y]
	var vc3C: Vector3 = arrGrid[arrTri[2].x][arrTri[2].y]
	var vc3Front: Vector3 = -((vc3B - vc3A).cross(vc3C - vc3A))
	if vc3Front.length_squared() < 0.000001:
		return
	var intB: int = 1 if vc3Front.y > 0.0 else 2
	var intC: int = 3 - intB
	objOut._tri_smooth(objOut._lift(vc3A), objOut._lift(arrGrid[arrTri[intB].x][arrTri[intB].y]), objOut._lift(arrGrid[arrTri[intC].x][arrTri[intC].y]),
		arrNormals[arrTri[0].x][arrTri[0].y], arrNormals[arrTri[intB].x][arrTri[intB].y], arrNormals[arrTri[intC].x][arrTri[intC].y], colIn, vc2Uv)


## A lamp either side of the opening, behind the parapet, so it can be found from the water.
static func _lamps(objWay: CityShoreWays.WayOut, objOut: CityMeshBuilder) -> void:
	for intEnd: int in [0, objWay.pckEdge.size() - 1]:
		var vc2E: Vector2 = objWay.pckEdge[intEnd]
		var vc3Foot: Vector3 = _at(objWay, vc2E.x + signf(vc2E.x) * 0.5, vc2E.y - 1.0, CityStreets.Y_PARK)
		objOut.box(vc3Foot + Vector3.UP * 2.0, Vector3(0.08, 0.0, 0.0), Vector3(0.0, 2.0, 0.0), Vector3(0.0, 0.0, 0.08), CityBuildings.COL_POLE)
		objOut.box(vc3Foot + Vector3.UP * 4.1, Vector3(0.25, 0.0, 0.0), Vector3(0.0, 0.15, 0.0), Vector3(0.0, 0.0, 0.25), CityBuildings.COL_LAMP)
