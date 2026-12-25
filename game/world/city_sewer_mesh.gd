class_name CitySewerMesh
extends RefCounted
## The storm drains in 3D (CitySewer): the tunnels under the roads in the "sewer" surface (drawn
## on their own render layer so the sun does not shine through the ground into them), and the
## trench entrances open to the sky: walls, ramp, floor, the pipe mouth and the railings go in
## "low" and "details", with collision for all of it. Everything is placed below the ground by
## the same lift every other surface uses, so on hills the tunnels follow the slope. Runs on a
## worker thread: it only fills CityMeshBuilder arrays.

## Tunnels are cut into pieces about this long so they follow the hills.
## The trench railings' and posts' collision is this tall, and this many posts stand across the
## top of the ramp (gaps of 2.25 m: a car's ball is 3 m across), M5.
const FLT_SOLID_RAIL: float = 2.2
const INT_POSTS: int = 3
const FLT_STEP: float = 16.0
const FLT_LAMP_EVERY: float = 24.0
## The kerb of the block the trench is cut into (CityStreets.Y_KERB), the railing stands on it.
const Y_TOP: float = 0.15
## The trench's walls lean back, from just inside the edge of the hole at their foot to this far
## behind it at their top, which stops half way up the kerb, metres. The kerb round the hole
## (CityStreets) covers their top; walls standing in the kerb's own plane flicker against it.
const FLT_WALL_FOOT_IN: float = 0.01
const FLT_WALL_BACK: float = 0.03
const Y_WALL_TOP: float = 0.07
## The walls go this far below the floor, so no slit opens there on a slope, metres.
const FLT_WALL_UNDER: float = 0.3
## The long walls are cut into pieces about this long, so their tops follow the hills and stay
## behind the kerb.
const FLT_WALL_PIECE: float = 4.0

const COL_CONCRETE: Color = Color(0.2, 0.2, 0.21, 0.0)
const COL_CONCRETE_LIGHT: Color = Color(0.3, 0.3, 0.31, 0.0)
const COL_FLOOR: Color = Color(0.13, 0.13, 0.14, 0.0)
const COL_WATER: Color = Color(0.03, 0.1, 0.17, 0.35)
const COL_LAMP: Color = Color(1.0, 0.62, 0.28, 3.0)
const COL_RAIL: Color = Color(0.45, 0.46, 0.48, 0.0)
const COL_STAIN: Color = Color(0.14, 0.15, 0.13, 0.0)
const COL_MOUTH: Color = Color(0.05, 0.05, 0.06, 0.0)
const COL_WARNING: Color = Color(1.0, 0.45, 0.1, 2.2)


static func build(objData: CityCellData, dicB: Dictionary[String, CityMeshBuilder]) -> void:
	var objPlan: CitySewer = objData.objSewer
	if objPlan == null or objPlan.is_empty():
		return
	for objTube: CitySewer.Tube in objPlan.arrTubes:
		if objTube.bolDraw:
			_tube(objTube, dicB["sewer"], dicB["collision"])
	for objHub: CitySewer.Hub in objPlan.arrHubs:
		_hub(objHub, dicB["sewer"], dicB["collision"])
	for objEntrance: CitySewer.Entrance in objPlan.arrEntrances:
		_trench(objEntrance, dicB["low"], dicB["details"], dicB["collision"])


# ---------------------------------------------------------------- tunnels

## One tunnel: floor, ceiling and the two walls (left out where another tunnel opens into
## this one), a water channel down the floor, end walls where it just stops, and lamps.
static func _tube(objTube: CitySewer.Tube, objVis: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltLength: float = objTube.length()
	if fltLength < 0.5:
		return
	var vc2D: Vector2 = objTube.direction()
	var vc2N: Vector2 = objTube.side()
	var fltHalf: float = objTube.fltWidth * 0.5
	var fltYFloor: float = -CitySewer.FLT_FLOOR
	var fltYTop: float = fltYFloor + CitySewer.FLT_HEIGHT
	# Break points: the ends, every FLT_STEP, and where the walls open or close.
	var arrCuts: Array[float] = [0.0, fltLength]
	var fltAt: float = FLT_STEP
	while fltAt < fltLength - 0.5:
		arrCuts.append(fltAt)
		fltAt += FLT_STEP
	for arrOpen: Array[Vector2] in [objTube.arrOpenLeft, objTube.arrOpenRight]:
		for vc2Range: Vector2 in arrOpen:
			for fltEdge: float in [vc2Range.x, vc2Range.y]:
				if fltEdge > 0.05 and fltEdge < fltLength - 0.05:
					arrCuts.append(fltEdge)
	arrCuts.sort()
	for intI: int in range(arrCuts.size() - 1):
		var fltA: float = arrCuts[intI]
		var fltB: float = arrCuts[intI + 1]
		if fltB - fltA < 0.05:
			continue
		var fltMid: float = (fltA + fltB) * 0.5
		var vc2PA: Vector2 = objTube.vc2A + vc2D * fltA
		var vc2PB: Vector2 = objTube.vc2A + vc2D * fltB
		# At a slightly bent join the end corners stand on the mitre plane (Tube.fltMitre*).
		var fltShLA: float = objTube.fltMitreAL if intI == 0 else 0.0
		var fltShRA: float = objTube.fltMitreAR if intI == 0 else 0.0
		var fltShLB: float = objTube.fltMitreBL if intI == arrCuts.size() - 2 else 0.0
		var fltShRB: float = objTube.fltMitreBR if intI == arrCuts.size() - 2 else 0.0
		var vc2LA: Vector2 = vc2PA + vc2N * fltHalf + vc2D * fltShLA
		var vc2LB: Vector2 = vc2PB + vc2N * fltHalf + vc2D * fltShLB
		var vc2RA: Vector2 = vc2PA - vc2N * fltHalf + vc2D * fltShRA
		var vc2RB: Vector2 = vc2PB - vc2N * fltHalf + vc2D * fltShRB
		# Floor and ceiling.
		_quad(objVis, objCol, _v3(vc2LA, fltYFloor), _v3(vc2LB, fltYFloor), _v3(vc2RB, fltYFloor), _v3(vc2RA, fltYFloor), Vector3.UP, COL_FLOOR)
		_quad(objVis, objCol, _v3(vc2LA, fltYTop), _v3(vc2LB, fltYTop), _v3(vc2RB, fltYTop), _v3(vc2RA, fltYTop), Vector3.DOWN, COL_CONCRETE)
		# The walls face into the tunnel.
		if not CitySewer.is_open(objTube.arrOpenLeft, fltMid):
			_quad(objVis, objCol, _v3(vc2LA, fltYFloor), _v3(vc2LB, fltYFloor), _v3(vc2LB, fltYTop), _v3(vc2LA, fltYTop),
				Vector3(-vc2N.x, 0.0, -vc2N.y), COL_CONCRETE_LIGHT)
		if not CitySewer.is_open(objTube.arrOpenRight, fltMid):
			_quad(objVis, objCol, _v3(vc2RA, fltYFloor), _v3(vc2RB, fltYFloor), _v3(vc2RB, fltYTop), _v3(vc2RA, fltYTop),
				Vector3(vc2N.x, 0.0, vc2N.y), COL_CONCRETE_LIGHT)
		# The water channel (visual only).
		var vc2CL: Vector2 = vc2N * 0.45
		objVis.quad_out(_v3(vc2PA + vc2CL, fltYFloor + 0.03), _v3(vc2PB + vc2CL, fltYFloor + 0.03), _v3(vc2PB - vc2CL, fltYFloor + 0.03),
			_v3(vc2PA - vc2CL, fltYFloor + 0.03), Vector3.UP, COL_WATER)
	# End walls.
	if not objTube.bolOpenA and not _inside_other(objTube, 0.0):
		_cap(objTube, objTube.vc2A, vc2D, vc2N, fltHalf, fltYFloor, fltYTop, objVis, objCol)
	if not objTube.bolOpenB and not _inside_other(objTube, fltLength):
		_cap(objTube, objTube.vc2B, -vc2D, vc2N, fltHalf, fltYFloor, fltYTop, objVis, objCol)
	# Lamps on the ceiling where the walls are not open.
	var fltLamp: float = FLT_LAMP_EVERY * 0.5
	while fltLamp < fltLength:
		if not CitySewer.is_open(objTube.arrOpenLeft, fltLamp) and not CitySewer.is_open(objTube.arrOpenRight, fltLamp):
			var vc2Lamp: Vector2 = objTube.vc2A + vc2D * fltLamp
			objVis.box(_v3(vc2Lamp, fltYTop - 0.12), Vector3(vc2N.x * 0.15, 0.0, vc2N.y * 0.15), Vector3(0.0, 0.07, 0.0),
				Vector3(vc2D.x * 0.5, 0.0, vc2D.y * 0.5), COL_LAMP)
		fltLamp += FLT_LAMP_EVERY


## True if the tunnel's end at fltT is inside another tunnel (both its walls are open there).
static func _inside_other(objTube: CitySewer.Tube, fltT: float) -> bool:
	return CitySewer.is_open(objTube.arrOpenLeft, fltT) and CitySewer.is_open(objTube.arrOpenRight, fltT)


## An end wall at vc2At facing vc2Face (into the tunnel).
static func _cap(_objTube: CitySewer.Tube, vc2At: Vector2, vc2Face: Vector2, vc2N: Vector2, fltHalf: float, fltYFloor: float, fltYTop: float,
		objVis: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	_quad(objVis, objCol, _v3(vc2At + vc2N * fltHalf, fltYFloor), _v3(vc2At - vc2N * fltHalf, fltYFloor), _v3(vc2At - vc2N * fltHalf, fltYTop),
		_v3(vc2At + vc2N * fltHalf, fltYTop), Vector3(vc2Face.x, 0.0, vc2Face.y), COL_STAIN)


## A round chamber where tunnels meet end to end: floor and ceiling discs, a lamp, and wall
## between the mouths of the tunnels (each mouth as wide as its tunnel).
static func _hub(objHub: CitySewer.Hub, objVis: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltR: float = CitySewer.FLT_HUB_RADIUS
	var fltYFloor: float = -CitySewer.FLT_FLOOR
	var fltYTop: float = fltYFloor + CitySewer.FLT_HEIGHT
	var intSides: int = 24
	for intI: int in range(intSides):
		var vc2A: Vector2 = objHub.vc2P + Vector2.from_angle(TAU * float(intI) / float(intSides)) * fltR
		var vc2B: Vector2 = objHub.vc2P + Vector2.from_angle(TAU * float(intI + 1) / float(intSides)) * fltR
		_tri(objVis, objCol, _v3(objHub.vc2P, fltYFloor), _v3(vc2B, fltYFloor), _v3(vc2A, fltYFloor), Vector3.UP, COL_FLOOR)
		_tri(objVis, objCol, _v3(objHub.vc2P, fltYTop), _v3(vc2A, fltYTop), _v3(vc2B, fltYTop), Vector3.DOWN, COL_CONCRETE)
	var arrArms: Array[Vector2] = objHub.arrArms.duplicate()
	arrArms.sort_custom(func(vc2A: Vector2, vc2B: Vector2) -> bool: return vc2A.x < vc2B.x)
	for intI: int in range(arrArms.size()):
		var intNext: int = (intI + 1) % arrArms.size()
		var fltFrom: float = arrArms[intI].x + arrArms[intI].y
		var fltTo: float = arrArms[intNext].x - arrArms[intNext].y
		if intNext <= intI:
			fltTo += TAU
		if fltTo - fltFrom < 0.01:
			continue
		var intSteps: int = maxi(1, ceili((fltTo - fltFrom) / 0.35))
		for intS: int in range(intSteps):
			var fltA0: float = fltFrom + (fltTo - fltFrom) * float(intS) / float(intSteps)
			var fltA1: float = fltFrom + (fltTo - fltFrom) * float(intS + 1) / float(intSteps)
			var vc2P0: Vector2 = objHub.vc2P + Vector2.from_angle(fltA0) * fltR
			var vc2P1: Vector2 = objHub.vc2P + Vector2.from_angle(fltA1) * fltR
			var vc2In: Vector2 = -Vector2.from_angle((fltA0 + fltA1) * 0.5)
			_quad(objVis, objCol, _v3(vc2P0, fltYFloor), _v3(vc2P1, fltYFloor), _v3(vc2P1, fltYTop), _v3(vc2P0, fltYTop),
				Vector3(vc2In.x, 0.0, vc2In.y), COL_CONCRETE_LIGHT)
	objVis.box(_v3(objHub.vc2P, fltYTop - 0.12), Vector3(0.3, 0.0, 0.0), Vector3(0.0, 0.07, 0.0), Vector3(0.0, 0.0, 0.3), COL_LAMP)


static func _tri(objVis: CityMeshBuilder, objCol: CityMeshBuilder, vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, vc3Out: Vector3, colIn: Color) -> void:
	objVis.tri_out(vc3A, vc3B, vc3C, vc3Out, colIn)
	objCol.tri_out(vc3A, vc3B, vc3C, vc3Out, colIn)


# ---------------------------------------------------------------- trench entrances

## An open trench: sheer walls (the pipe mouth in the far one), a floor with a water strip, a
## ramp down from street level at the other end, railings along the top and warning lamps.
static func _trench(objE: CitySewer.Entrance, objLow: CityMeshBuilder, objDetails: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltL: float = objE.fltHalfLength
	var fltW: float = objE.fltHalfWidth
	var fltDepth: float = CitySewer.FLT_FLOOR
	var fltYFloor: float = -fltDepth
	var fltRamp: float = minf(fltDepth * CitySewer.FLT_RAMP_RUN, fltL * 2.0 - 5.0)
	# The ramp runs from the top at -L to the floor at -L + fltRamp; the floor is flat after it.
	var fltFlatFrom: float = -fltL + fltRamp
	# Floor (the flat part) and the water strip.
	var pckFlat: PackedVector2Array = PackedVector2Array([objE.at(fltFlatFrom, -fltW), objE.at(fltL, -fltW), objE.at(fltL, fltW), objE.at(fltFlatFrom, fltW)])
	objLow.flat(CityGeom.positive(pckFlat), fltYFloor, COL_FLOOR)
	objCol.flat(CityGeom.positive(pckFlat), fltYFloor, COL_FLOOR)
	var pckWater: PackedVector2Array = PackedVector2Array([objE.at(fltFlatFrom, -0.6), objE.at(fltL, -0.6), objE.at(fltL, 0.6), objE.at(fltFlatFrom, 0.6)])
	objLow.flat(CityGeom.positive(pckWater), fltYFloor + 0.03, COL_WATER)
	# The ramp, wide enough to reach the walls where they lean back.
	var fltRampW: float = fltW + FLT_WALL_BACK
	_quad(objLow, objCol, _v3(objE.at(-fltL, -fltRampW), 0.0), _v3(objE.at(fltFlatFrom, -fltRampW), fltYFloor), _v3(objE.at(fltFlatFrom, fltRampW), fltYFloor),
		_v3(objE.at(-fltL, fltRampW), 0.0), Vector3.UP, COL_FLOOR)
	# Chevrons across the ramp every few metres.
	var fltChevron: float = 2.0
	while fltChevron < fltRamp - 1.0:
		var fltFrac: float = fltChevron / fltRamp
		var fltU: float = -fltL + fltChevron
		var fltY: float = lerpf(0.0, fltYFloor, fltFrac) + 0.04
		objDetails.quad_out(_v3(objE.at(fltU, -fltW + 0.4), fltY), _v3(objE.at(fltU + 0.3, -fltW + 0.4), fltY - 0.15), _v3(objE.at(fltU + 0.3, fltW - 0.4), fltY - 0.15),
			_v3(objE.at(fltU, fltW - 0.4), fltY), Vector3.UP, COL_WARNING)
		fltChevron += 2.5
	# Walls, facing into the trench: both sides, the pipe end (with the mouth) and nothing at the ramp end.
	var fltYFoot: float = fltYFloor - FLT_WALL_UNDER
	var fltMouth: float = CitySewer.FLT_BRANCH_WIDTH * 0.5
	var fltMouthTop: float = fltYFloor + CitySewer.FLT_HEIGHT
	var fltFootOut: float = _lean(fltYFoot)
	var fltTopOut: float = _lean(Y_WALL_TOP)
	var fltMouthOut: float = _lean(fltMouthTop)
	var intPieces: int = maxi(1, ceili(fltL * 2.0 / FLT_WALL_PIECE))
	for fltSide: float in [1.0, -1.0]:
		var vc3In: Vector3 = Vector3(objE.vc2V.x, 0.0, objE.vc2V.y) * -fltSide
		for intPiece: int in range(intPieces):
			var fltU0: float = lerpf(-fltL, fltL, float(intPiece) / float(intPieces))
			var fltU1: float = lerpf(-fltL, fltL, float(intPiece + 1) / float(intPieces))
			# The last piece runs on to meet the end wall.
			if intPiece == intPieces - 1:
				fltU1 = fltL + FLT_WALL_BACK
			_quad(objLow, objCol, _v3(objE.at(fltU0, fltSide * (fltW + fltFootOut)), fltYFoot), _v3(objE.at(fltU1, fltSide * (fltW + fltFootOut)), fltYFoot),
				_v3(objE.at(fltU1, fltSide * (fltW + fltTopOut)), Y_WALL_TOP), _v3(objE.at(fltU0, fltSide * (fltW + fltTopOut)), Y_WALL_TOP), vc3In, COL_CONCRETE)
	var vc3Back: Vector3 = -Vector3(objE.vc2U.x, 0.0, objE.vc2U.y)
	var fltEndW: float = fltW + FLT_WALL_BACK
	for fltSide: float in [1.0, -1.0]:
		_quad(objLow, objCol, _v3(objE.at(fltL + fltFootOut, fltSide * fltEndW), fltYFoot), _v3(objE.at(fltL + fltFootOut, fltSide * fltMouth), fltYFoot),
			_v3(objE.at(fltL + fltTopOut, fltSide * fltMouth), Y_WALL_TOP), _v3(objE.at(fltL + fltTopOut, fltSide * fltEndW), Y_WALL_TOP), vc3Back, COL_CONCRETE)
	_quad(objLow, objCol, _v3(objE.at(fltL + fltMouthOut, fltMouth), fltMouthTop), _v3(objE.at(fltL + fltMouthOut, -fltMouth), fltMouthTop),
		_v3(objE.at(fltL + fltTopOut, -fltMouth), Y_WALL_TOP), _v3(objE.at(fltL + fltTopOut, fltMouth), Y_WALL_TOP), vc3Back, COL_CONCRETE)
	# A dark frame and a warning lamp over the mouth.
	_quad(objLow, objCol, _v3(objE.at(fltL - 0.02, fltMouth + 0.35), fltYFloor), _v3(objE.at(fltL - 0.02, fltMouth), fltYFloor), _v3(objE.at(fltL - 0.02, fltMouth), fltMouthTop + 0.35),
		_v3(objE.at(fltL - 0.02, fltMouth + 0.35), fltMouthTop + 0.35), vc3Back, COL_MOUTH)
	_quad(objLow, objCol, _v3(objE.at(fltL - 0.02, -fltMouth), fltYFloor), _v3(objE.at(fltL - 0.02, -fltMouth - 0.35), fltYFloor), _v3(objE.at(fltL - 0.02, -fltMouth - 0.35), fltMouthTop + 0.35),
		_v3(objE.at(fltL - 0.02, -fltMouth), fltMouthTop + 0.35), vc3Back, COL_MOUTH)
	_quad(objLow, objCol, _v3(objE.at(fltL - 0.02, fltMouth + 0.35), fltMouthTop), _v3(objE.at(fltL - 0.02, -fltMouth - 0.35), fltMouthTop), _v3(objE.at(fltL - 0.02, -fltMouth - 0.35), fltMouthTop + 0.35),
		_v3(objE.at(fltL - 0.02, fltMouth + 0.35), fltMouthTop + 0.35), vc3Back, COL_MOUTH)
	objDetails.box(_v3(objE.at(fltL - 0.25, 0.0), fltMouthTop + 1.0), Vector3(objE.vc2V.x * 0.4, 0.0, objE.vc2V.y * 0.4), Vector3(0.0, 0.12, 0.0),
		Vector3(objE.vc2U.x * 0.15, 0.0, objE.vc2U.y * 0.15), COL_WARNING)
	# Railings along the top of the two long sides and the pipe end, just outside the edge.
	var fltOut: float = 0.5
	_rail(objE.at(-fltL, fltW + fltOut), objE.at(fltL + fltOut, fltW + fltOut), objDetails)
	_rail(objE.at(-fltL, -fltW - fltOut), objE.at(fltL + fltOut, -fltW - fltOut), objDetails)
	_rail(objE.at(fltL + fltOut, fltW + fltOut), objE.at(fltL + fltOut, -fltW - fltOut), objDetails)
	# The railings are solid (M5), higher than they look so a car can't roll over them.
	for arrRail: Array in [[objE.at(-fltL, fltW + fltOut), objE.at(fltL + fltOut, fltW + fltOut)],
			[objE.at(-fltL, -fltW - fltOut), objE.at(fltL + fltOut, -fltW - fltOut)],
			[objE.at(fltL + fltOut, fltW + fltOut), objE.at(fltL + fltOut, -fltW - fltOut)]]:
		objCol.wall(arrRail[0], arrRail[1], Y_TOP, Y_TOP, FLT_SOLID_RAIL, 0.1, COL_RAIL)
	# Posts across the top of the ramp: people and bikes go between them, cars do not.
	var fltGap: float = fltW * 2.0 / float(INT_POSTS + 1)
	for intPost: int in range(INT_POSTS):
		var vc2Post: Vector2 = objE.at(-fltL + 0.4, -fltW + fltGap * float(intPost + 1))
		objDetails.box(_v3(vc2Post, 0.4), Vector3(0.09, 0.0, 0.0), Vector3(0.0, 0.7, 0.0), Vector3(0.0, 0.0, 0.09), COL_WARNING)
		objCol.box(_v3(vc2Post, FLT_SOLID_RAIL * 0.5), Vector3(0.09, 0.0, 0.0), Vector3(0.0, FLT_SOLID_RAIL * 0.5 + 0.4, 0.0), Vector3(0.0, 0.0, 0.09), COL_RAIL)


## How far outside the edge of the hole a trench wall stands at height fltY (see FLT_WALL_BACK).
static func _lean(fltY: float) -> float:
	return remap(fltY, -CitySewer.FLT_FLOOR - FLT_WALL_UNDER, Y_WALL_TOP, -FLT_WALL_FOOT_IN, FLT_WALL_BACK)


## A railing from vc2A to vc2B on the kerb: two rails on posts every 4 m.
static func _rail(vc2A: Vector2, vc2B: Vector2, objOut: CityMeshBuilder) -> void:
	var vc2D: Vector2 = vc2B - vc2A
	var fltLength: float = vc2D.length()
	if fltLength < 0.5:
		return
	objOut.wall(vc2A, vc2B, Y_TOP + 0.45, Y_TOP + 0.45, 0.07, 0.06, COL_RAIL)
	objOut.wall(vc2A, vc2B, Y_TOP + 1.0, Y_TOP + 1.0, 0.07, 0.06, COL_RAIL)
	var intPosts: int = maxi(1, ceili(fltLength / 4.0))
	for intI: int in range(intPosts + 1):
		var vc2P: Vector2 = vc2A + vc2D * (float(intI) / float(intPosts))
		objOut.box(Vector3(vc2P.x, Y_TOP + 0.55, vc2P.y), Vector3(0.05, 0.0, 0.0), Vector3(0.0, 0.55, 0.0), Vector3(0.0, 0.0, 0.05), COL_RAIL)


# ---------------------------------------------------------------- helpers

static func _v3(vc2P: Vector2, fltY: float) -> Vector3:
	return Vector3(vc2P.x, fltY, vc2P.y)


## A quad facing vc3Out into the visible surface and the collision.
static func _quad(objVis: CityMeshBuilder, objCol: CityMeshBuilder, vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, vc3D: Vector3, vc3Out: Vector3,
		colIn: Color) -> void:
	objVis.quad_out(vc3A, vc3B, vc3C, vc3D, vc3Out, colIn)
	objCol.quad_out(vc3A, vc3B, vc3C, vc3D, vc3Out, colIn)
