class_name CitySewerMesh
extends RefCounted
## The storm drains in 3D (CitySewer): the arched tunnels under the roads, their domed chambers, the manholes' shafts
## and the cisterns under the parks in the "sewer" surface (drawn
## on their own render layer so the sun does not shine through the ground into them), and the
## trench entrances open to the sky: walls, ramp, floor, the pipe mouth and the railings go in
## "low" and "details", with collision for all of it. Everything is placed below the ground by
## the same lift every other surface uses, so on hills the tunnels follow the slope. Runs on a
## worker thread: it only fills CityMeshBuilder arrays.

## The trench railings' and posts' collision is this tall, and this many posts stand across the
## top of the ramp (gaps of 2.25 m: a car's ball is 3 m across), M5.
const FLT_SOLID_RAIL: float = 2.2
const INT_POSTS: int = 3
## Tunnels and cisterns are cut into pieces about this long so they follow the hills, metres.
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
## The mark the water leaves along the tunnels' walls goes this high, metres over the floor.
const FLT_TIDE: float = 1.0
## The chambers' walls are as high as the tunnels, and their domes rise this much more, metres.
const FLT_DOME: float = 1.5
## A manhole's shaft ends this far under the street, in a plate that lets a little light through.
const FLT_SHAFT_TOP: float = 0.3
const FLT_RUNG: float = 0.4
const COL_SKY: Color = Color(0.55, 0.78, 1.0, 1.8)
## A cistern's columns are about this far apart along it, and this thick; its lamps are cold, not to be taken for a tunnel's.
const FLT_COLUMNS: float = 8.0
const FLT_COLUMN_HALF: float = 0.5
const COL_LAMP_CISTERN: Color = Color(0.3, 0.9, 1.0, 2.6)


static func build(objData: CityCellData, dicB: Dictionary[String, CityMeshBuilder]) -> void:
	var objPlan: CitySewer = objData.objSewer
	if objPlan == null or objPlan.is_empty():
		return
	for objTube: CitySewer.Tube in objPlan.arrTubes:
		if objTube.bolDraw:
			_tube(objPlan, objTube, dicB["sewer"], dicB["collision"])
	for objManhole: CitySewer.Manhole in objPlan.arrManholes:
		_shaft(objManhole, dicB["sewer"])
	for objCistern: CitySewer.Cistern in objPlan.arrCisterns:
		_cistern(objCistern, dicB["sewer"], dicB["collision"])
	for objHub: CitySewer.Hub in objPlan.arrHubs:
		_hub(objHub, dicB["sewer"], dicB["collision"])
	for objEntrance: CitySewer.Entrance in objPlan.arrEntrances:
		_trench(objEntrance, dicB["low"], dicB["details"], dicB["collision"])


# ---------------------------------------------------------------- tunnels

## One tunnel: floor, arched roof and the two walls (left out where another tunnel opens into
## this one), a water channel down the floor, end walls where it just stops, and lamps.
static func _tube(objPlan: CitySewer, objTube: CitySewer.Tube, objVis: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltLength: float = objTube.length()
	if fltLength < 0.5:
		return
	var vc2D: Vector2 = objTube.direction()
	var vc2N: Vector2 = objTube.side()
	var fltHalf: float = objTube.fltWidth * 0.5
	var fltYFloor: float = -CitySewer.FLT_FLOOR
	var fltYTop: float = fltYFloor + CitySewer.FLT_HEIGHT
	var fltYTide: float = fltYFloor + FLT_TIDE
	var fltYSpring: float = fltYFloor + CitySewer.FLT_SPRING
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
		_quad(objVis, objCol, _v3(vc2LA, fltYFloor), _v3(vc2LB, fltYFloor), _v3(vc2RB, fltYFloor), _v3(vc2RA, fltYFloor), Vector3.UP, COL_FLOOR)
		# The walls face into the tunnel, dark as high as the water has been.
		for arrWall: Array in [[objTube.arrOpenLeft, vc2LA, vc2LB, -vc2N], [objTube.arrOpenRight, vc2RA, vc2RB, vc2N]]:
			var arrOpen: Array[Vector2] = arrWall[0]
			if CitySewer.is_open(arrOpen, fltMid):
				continue
			var vc2A: Vector2 = arrWall[1]
			var vc2B: Vector2 = arrWall[2]
			var vc2In: Vector2 = arrWall[3]
			var vc3In: Vector3 = Vector3(vc2In.x, 0.0, vc2In.y)
			objVis.quad_out(_v3(vc2A, fltYFloor), _v3(vc2B, fltYFloor), _v3(vc2B, fltYTide), _v3(vc2A, fltYTide), vc3In, COL_STAIN)
			objVis.quad_out(_v3(vc2A, fltYTide), _v3(vc2B, fltYTide), _v3(vc2B, fltYSpring), _v3(vc2A, fltYSpring), vc3In, COL_CONCRETE_LIGHT)
			objCol.quad_out(_v3(vc2A, fltYFloor), _v3(vc2B, fltYFloor), _v3(vc2B, fltYSpring), _v3(vc2A, fltYSpring), vc3In, COL_CONCRETE)
		# The water channel (visual only).
		var vc2CL: Vector2 = vc2N * 0.45
		objVis.quad_out(_v3(vc2PA + vc2CL, fltYFloor + 0.03), _v3(vc2PB + vc2CL, fltYFloor + 0.03), _v3(vc2PB - vc2CL, fltYFloor + 0.03),
			_v3(vc2PA - vc2CL, fltYFloor + 0.03), Vector3.UP, COL_WATER)
	_vault(objPlan, objTube, objVis, objCol)
	# End walls: up to the roof, or inside another tunnel, down from it to that one's.
	if not objTube.bolOpenA:
		_cap(objPlan, objTube, 0.0, objVis, objCol)
	if not objTube.bolOpenB:
		_cap(objPlan, objTube, fltLength, objVis, objCol)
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


## The arched roof, in flat strips along the tunnel. Where another tunnel opens into this one the higher roof of the
## two is the one that is there: as all of them rise alike from wall to middle (CitySewer.vault_y), that is the
## one whose middle is nearer, as a share of its half width, and the two meet along straight lines.
static func _vault(objPlan: CitySewer, objTube: CitySewer.Tube, objVis: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltLength: float = objTube.length()
	var fltHalf: float = objTube.fltWidth * 0.5
	var vc2D: Vector2 = objTube.direction()
	var vc2N: Vector2 = objTube.side()
	for intI: int in range(CitySewer.FLT_VAULT.size() - 1):
		var fltK0: float = CitySewer.FLT_VAULT[intI]
		var fltK1: float = CitySewer.FLT_VAULT[intI + 1]
		# Seen from above: x along the tunnel, y across it. The ends stand on the mitres, like the walls'.
		var pckStrip: PackedVector2Array = PackedVector2Array([
			Vector2(lerpf(objTube.fltMitreAR, objTube.fltMitreAL, (fltK0 + 1.0) * 0.5), fltK0 * fltHalf),
			Vector2(fltLength + lerpf(objTube.fltMitreBR, objTube.fltMitreBL, (fltK0 + 1.0) * 0.5), fltK0 * fltHalf),
			Vector2(fltLength + lerpf(objTube.fltMitreBR, objTube.fltMitreBL, (fltK1 + 1.0) * 0.5), fltK1 * fltHalf),
			Vector2(lerpf(objTube.fltMitreAR, objTube.fltMitreAL, (fltK1 + 1.0) * 0.5), fltK1 * fltHalf)])
		var arrPieces: Array[PackedVector2Array] = [pckStrip]
		for intOther: int in objTube.pckMet:
			var objOther: CitySewer.Tube = objPlan.arrTubes[intOther]
			var vc2E: Vector2 = objOther.direction()
			var vc2M: Vector2 = objOther.side()
			var vc2From: Vector2 = objTube.vc2A - objOther.vc2A
			# How far across and along the other one a point of the strip is: a slope and a start each.
			var vc2Across: Vector2 = Vector2(vc2D.dot(vc2M), vc2N.dot(vc2M))
			var vc2Along: Vector2 = Vector2(vc2D.dot(vc2E), vc2N.dot(vc2E))
			# Nearer its middle than this strip's points are to theirs.
			var vc2Less: Vector2 = Vector2(0.0, signf(fltK0 + fltK1) * objOther.fltWidth * 0.5 / fltHalf)
			var arrInside: Array[Vector3] = [_plane(vc2Across - vc2Less, -vc2From.dot(vc2M)), _plane(-vc2Across - vc2Less, vc2From.dot(vc2M)),
				_plane(-vc2Along, vc2From.dot(vc2E)), _plane(vc2Along, objOther.length() - vc2From.dot(vc2E))]
			arrPieces = _without(arrPieces, arrInside)
		var arrSolid: Array[PackedVector2Array] = arrPieces
		if intI == CitySewer.INT_MANHOLE_STRIP:
			# The holes of the shafts are only to look up: you climb them without walking (WalkController.climb_way).
			for objManhole: CitySewer.Manhole in objPlan.arrManholes:
				if objManhole.objTube == objTube:
					arrPieces = _without(arrPieces, [_plane(Vector2.RIGHT, objManhole.fltAt + CitySewer.FLT_MANHOLE_HALF),
						_plane(Vector2.LEFT, CitySewer.FLT_MANHOLE_HALF - objManhole.fltAt)] as Array[Vector3])
		var fltRise: float = CitySewer.vault_y(fltK1) - CitySewer.vault_y(fltK0)
		var vc3In: Vector3 = Vector3(vc2N.x * fltRise, -(fltK1 - fltK0) * fltHalf, vc2N.y * fltRise)
		_strips(objTube, arrPieces, vc3In, objVis)
		_strips(objTube, arrSolid, vc3In, objCol)


## Pieces of a tunnel's roof, as seen from above (x along it, y across), cut every FLT_STEP to follow the hills.
static func _strips(objTube: CitySewer.Tube, arrPieces: Array[PackedVector2Array], vc3In: Vector3, objOut: CityMeshBuilder) -> void:
	var vc2D: Vector2 = objTube.direction()
	var vc2N: Vector2 = objTube.side()
	for pckPiece: PackedVector2Array in arrPieces:
		var pckRest: PackedVector2Array = pckPiece
		var fltCut: float = FLT_STEP
		while pckRest.size() >= 3:
			# Cut where the floor and the walls are.
			var pckNow: PackedVector2Array = pckRest
			if fltCut < objTube.length() - 0.5:
				pckNow = CityGeom.clip_half_plane(pckRest, Vector2.RIGHT, fltCut)
				pckRest = CityGeom.clip_half_plane(pckRest, Vector2.LEFT, -fltCut)
			else:
				pckRest = PackedVector2Array()
			fltCut += FLT_STEP
			if pckNow.size() < 3 or absf(CityGeom.area(pckNow)) < 0.0005:
				continue
			var pckAt: PackedVector3Array = PackedVector3Array()
			for vc2P: Vector2 in pckNow:
				pckAt.append(_v3(objTube.vc2A + vc2D * vc2P.x + vc2N * vc2P.y, CitySewer.vault_y(vc2P.y / (objTube.fltWidth * 0.5)) - CitySewer.FLT_FLOOR))
			for intI: int in range(1, pckAt.size() - 1):
				objOut.tri_out(pckAt[0], pckAt[intI], pckAt[intI + 1], vc3In, COL_CONCRETE)


## The half plane vc2Slope . p <= fltMost, as (normal x, normal y, how far out).
static func _plane(vc2Slope: Vector2, fltMost: float) -> Vector3:
	var fltSize: float = maxf(vc2Slope.length(), 0.000001)
	return Vector3(vc2Slope.x / fltSize, vc2Slope.y / fltSize, fltMost / fltSize)


## Convex pieces without the part that is inside all of arrPlanes (_plane()), in convex pieces again.
static func _without(arrPieces: Array[PackedVector2Array], arrPlanes: Array[Vector3]) -> Array[PackedVector2Array]:
	var arrOut: Array[PackedVector2Array] = []
	for pckPiece: PackedVector2Array in arrPieces:
		var pckIn: PackedVector2Array = pckPiece
		var arrLeft: Array[PackedVector2Array] = []
		for vc3Plane: Vector3 in arrPlanes:
			var vc2Normal: Vector2 = Vector2(vc3Plane.x, vc3Plane.y)
			var pckBeyond: PackedVector2Array = CityGeom.clip_half_plane(pckIn, -vc2Normal, -vc3Plane.z)
			if pckBeyond.size() >= 3 and absf(CityGeom.area(pckBeyond)) > 0.0005:
				arrLeft.append(pckBeyond)
			pckIn = CityGeom.clip_half_plane(pckIn, vc2Normal, vc3Plane.z)
			if pckIn.size() < 3:
				break
		if pckIn.size() < 3 or absf(CityGeom.area(pckIn)) < 0.0005:
			arrOut.append(pckPiece) # None of it is inside: it stays whole.
		else:
			arrOut.append_array(arrLeft)
	return arrOut


## The wall at a tunnel's end (fltAt: 0 or its length), facing into it. Inside another tunnel only what is left between
## the two roofs is walled, where the end is not exactly in that one's middle.
static func _cap(objPlan: CitySewer, objTube: CitySewer.Tube, fltAt: float, objVis: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var bolInside: bool = _inside_other(objTube, fltAt)
	var vc2End: Vector2 = objTube.vc2A if fltAt <= 0.0 else objTube.vc2B
	var vc2Face: Vector2 = objTube.direction() if fltAt <= 0.0 else -objTube.direction()
	var vc2N: Vector2 = objTube.side()
	for intI: int in range(CitySewer.FLT_VAULT.size() - 1):
		var arrFoot: Array[Vector3] = []
		var arrHead: Array[Vector3] = []
		var fltGap: float = 0.0
		for intK: int in [intI, intI + 1]:
			var fltK: float = CitySewer.FLT_VAULT[intK]
			var vc2P: Vector2 = vc2End + vc2N * (fltK * objTube.fltWidth * 0.5)
			var fltHead: float = CitySewer.vault_y(fltK)
			var fltFoot: float = 0.0
			if bolInside:
				fltFoot = fltHead
				for intOther: int in objTube.pckMet:
					var objOther: CitySewer.Tube = objPlan.arrTubes[intOther]
					var fltShare: float = (vc2P - objOther.vc2A).dot(objOther.side()) / (objOther.fltWidth * 0.5)
					var fltAlong: float = (vc2P - objOther.vc2A).dot(objOther.direction())
					if absf(fltShare) <= 1.0 and fltAlong >= 0.0 and fltAlong <= objOther.length():
						fltFoot = minf(fltFoot, CitySewer.vault_y(fltShare))
			fltGap = maxf(fltGap, fltHead - fltFoot)
			arrFoot.append(_v3(vc2P, fltFoot - CitySewer.FLT_FLOOR))
			arrHead.append(_v3(vc2P, fltHead - CitySewer.FLT_FLOOR))
		if fltGap > 0.005:
			_quad(objVis, objCol, arrFoot[0], arrFoot[1], arrHead[1], arrHead[0], Vector3(vc2Face.x, 0.0, vc2Face.y), COL_STAIN)


## A round chamber where tunnels meet end to end: floor, a dome with a lamp, wall between the mouths of the tunnels
## and over their arches, and water across the floor from each. It is made in slices from the middle; each mouth's
## edges and the corners of its arch are at the edge of one, so that everything meets.
static func _hub(objHub: CitySewer.Hub, objVis: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltR: float = CitySewer.FLT_HUB_RADIUS
	var fltYFloor: float = -CitySewer.FLT_FLOOR
	var fltYTop: float = fltYFloor + CitySewer.FLT_HEIGHT
	var arrAngles: Array[float] = []
	for intI: int in range(16):
		arrAngles.append(TAU * float(intI) / 16.0)
	for vc2Arm: Vector2 in objHub.arrArms:
		for fltK: float in CitySewer.FLT_VAULT:
			arrAngles.append(fposmod(vc2Arm.x + asin(sin(vc2Arm.y) * fltK), TAU))
		var vc2Out: Vector2 = Vector2.from_angle(vc2Arm.x)
		var vc2Bank: Vector2 = Vector2(-vc2Out.y, vc2Out.x) * 0.45
		var vc2Mouth: Vector2 = objHub.vc2P + vc2Out * (fltR * cos(vc2Arm.y))
		objVis.quad_out(_v3(objHub.vc2P + vc2Bank, fltYFloor + 0.03), _v3(vc2Mouth + vc2Bank, fltYFloor + 0.03), _v3(vc2Mouth - vc2Bank, fltYFloor + 0.03),
			_v3(objHub.vc2P - vc2Bank, fltYFloor + 0.03), Vector3.UP, COL_WATER)
	arrAngles.sort()
	var fltFrom: float = arrAngles[0]
	for intI: int in range(1, arrAngles.size() + 1):
		var bolLast: bool = intI == arrAngles.size()
		var fltTo: float = arrAngles[0] + TAU if bolLast else arrAngles[intI]
		if fltTo - fltFrom < 0.0005:
			continue
		var vc2DirA: Vector2 = Vector2.from_angle(fltFrom)
		var vc2DirB: Vector2 = Vector2.from_angle(fltTo)
		var vc2A: Vector2 = objHub.vc2P + vc2DirA * fltR
		var vc2B: Vector2 = objHub.vc2P + vc2DirB * fltR
		var vc2InA: Vector2 = objHub.vc2P + vc2DirA * (fltR * 0.6)
		var vc2InB: Vector2 = objHub.vc2P + vc2DirB * (fltR * 0.6)
		var vc2In: Vector2 = -(vc2DirA + vc2DirB)
		_tri(objVis, objCol, _v3(objHub.vc2P, fltYFloor), _v3(vc2B, fltYFloor), _v3(vc2A, fltYFloor), Vector3.UP, COL_FLOOR)
		# The dome: a steep ring, and nearly flat inside it.
		_quad(objVis, objCol, _v3(vc2A, fltYTop), _v3(vc2B, fltYTop), _v3(vc2InB, fltYTop + FLT_DOME * 0.8), _v3(vc2InA, fltYTop + FLT_DOME * 0.8),
			Vector3(vc2In.x * FLT_DOME, -fltR * 0.8, vc2In.y * FLT_DOME), COL_CONCRETE)
		_tri(objVis, objCol, _v3(objHub.vc2P, fltYTop + FLT_DOME), _v3(vc2InA, fltYTop + FLT_DOME * 0.8), _v3(vc2InB, fltYTop + FLT_DOME * 0.8), Vector3.DOWN, COL_CONCRETE)
		var fltFootA: float = 0.0
		var fltFootB: float = 0.0
		for vc2Arm: Vector2 in objHub.arrArms:
			if absf(angle_difference(vc2Arm.x, (fltFrom + fltTo) * 0.5)) < vc2Arm.y:
				fltFootA = maxf(fltFootA, CitySewer.vault_y(sin(angle_difference(vc2Arm.x, fltFrom)) / sin(vc2Arm.y)))
				fltFootB = maxf(fltFootB, CitySewer.vault_y(sin(angle_difference(vc2Arm.x, fltTo)) / sin(vc2Arm.y)))
		_quad(objVis, objCol, _v3(vc2A, fltYFloor + fltFootA), _v3(vc2B, fltYFloor + fltFootB), _v3(vc2B, fltYTop), _v3(vc2A, fltYTop),
			Vector3(vc2In.x, 0.0, vc2In.y), COL_CONCRETE_LIGHT)
		fltFrom = fltTo
	objVis.box(_v3(objHub.vc2P, fltYTop + FLT_DOME - 0.12), Vector3(0.3, 0.0, 0.0), Vector3(0.0, 0.07, 0.0), Vector3(0.0, 0.0, 0.3), COL_LAMP)


# ---------------------------------------------------------------- manholes

## A manhole from below: the shaft up from the hole in the roof, a plate with some of the street's light in it, and the
## ladder. The cover in the street is one of the street's things (CityClutter). Only to look at.
static func _shaft(objManhole: CitySewer.Manhole, objVis: CityMeshBuilder) -> void:
	var fltHalf: float = objManhole.objTube.fltWidth * 0.5
	var fltK0: float = CitySewer.FLT_VAULT[CitySewer.INT_MANHOLE_STRIP]
	var fltK1: float = CitySewer.FLT_VAULT[CitySewer.INT_MANHOLE_STRIP + 1]
	var vc2Mid: Vector2 = objManhole.vc2P
	var vc2Across: Vector2 = objManhole.vc2Side * ((fltK1 - fltK0) * fltHalf * 0.5)
	var vc2Along: Vector2 = objManhole.vc2Along * CitySewer.FLT_MANHOLE_HALF
	var fltY0: float = CitySewer.vault_y(fltK0) - CitySewer.FLT_FLOOR
	var fltY1: float = CitySewer.vault_y(fltK1) - CitySewer.FLT_FLOOR
	var arrRound: Array[Vector2] = [vc2Mid - vc2Across - vc2Along, vc2Mid - vc2Across + vc2Along, vc2Mid + vc2Across + vc2Along, vc2Mid + vc2Across - vc2Along]
	var arrFoot: Array[float] = [fltY0, fltY0, fltY1, fltY1]
	for intI: int in range(4):
		var intNext: int = (intI + 1) % 4
		var vc2In: Vector2 = vc2Mid - (arrRound[intI] + arrRound[intNext]) * 0.5
		objVis.quad_out(_v3(arrRound[intI], arrFoot[intI]), _v3(arrRound[intNext], arrFoot[intNext]), _v3(arrRound[intNext], -FLT_SHAFT_TOP),
			_v3(arrRound[intI], -FLT_SHAFT_TOP), Vector3(vc2In.x, 0.0, vc2In.y), COL_STAIN)
	objVis.quad_out(_v3(arrRound[0], -FLT_SHAFT_TOP), _v3(arrRound[1], -FLT_SHAFT_TOP), _v3(arrRound[2], -FLT_SHAFT_TOP), _v3(arrRound[3], -FLT_SHAFT_TOP),
		Vector3.DOWN, COL_SKY)
	# The ladder, straight up just inside the shaft's outer wall.
	var vc2Ladder: Vector2 = vc2Mid + vc2Across * 0.75
	var vc2Rail: Vector2 = objManhole.vc2Along * 0.22
	for fltSide: float in [-1.0, 1.0]:
		objVis.tube(_v3(vc2Ladder + vc2Rail * fltSide, -CitySewer.FLT_FLOOR), _v3(vc2Ladder + vc2Rail * fltSide, -FLT_SHAFT_TOP), 0.025, 0.025, 3, COL_RAIL, false)
	var fltY: float = FLT_RUNG - CitySewer.FLT_FLOOR
	while fltY < -FLT_SHAFT_TOP - 0.2:
		objVis.tube(_v3(vc2Ladder - vc2Rail, fltY), _v3(vc2Ladder + vc2Rail, fltY), 0.018, 0.018, 3, COL_RAIL, false)
		fltY += FLT_RUNG


# ---------------------------------------------------------------- cisterns

## A cistern under a park: a hall on rows of columns with an arched roof over each bay, a sunken floor for the water, and
## at each end where a tunnel comes in a ledge to stand on and a ramp down along the wall. CityCisterns fills it.
static func _cistern(objC: CitySewer.Cistern, objVis: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltL: float = objC.vc2Half.x
	var fltW: float = objC.vc2Half.y
	var fltYPit: float = -CitySewer.FLT_CISTERN_FLOOR
	var fltYLedge: float = -CitySewer.FLT_FLOOR
	var fltYSpring: float = -CitySewer.FLT_CISTERN_SPRING
	var fltYFull: float = fltYPit + CitySewer.FLT_CISTERN_FULL
	var vc2Pit: Vector2 = objC.pit()
	var vc3U: Vector3 = Vector3(objC.vc2U.x, 0.0, objC.vc2U.y)
	var vc3V: Vector3 = Vector3(objC.vc2V.x, 0.0, objC.vc2V.y)
	var arrV: Array[float] = _bay_lines(objC)
	# Floor, side walls and roof, in lengths that follow the hills, with one starting at each ledge.
	var arrU: Array[float] = [-fltL]
	for fltStop: float in [vc2Pit.x, vc2Pit.y, fltL]:
		var fltStart: float = arrU.back()
		var intCuts: int = ceili((fltStop - fltStart) / (FLT_STEP * 0.5))
		for intI: int in range(1, intCuts + 1):
			arrU.append(lerpf(fltStart, fltStop, float(intI) / float(intCuts)))
	for intI: int in range(arrU.size() - 1):
		var fltU0: float = arrU[intI]
		var fltU1: float = arrU[intI + 1]
		var fltMid: float = (fltU0 + fltU1) * 0.5
		var fltYFloor: float = fltYPit if fltMid > vc2Pit.x and fltMid < vc2Pit.y else fltYLedge
		for intV: int in range(arrV.size() - 1):
			var fltV0: float = arrV[intV]
			var fltV1: float = arrV[intV + 1]
			var fltY0: float = _bay_y(objC, fltV0)
			var fltY1: float = _bay_y(objC, fltV1)
			_quad(objVis, objCol, _v3(objC.at(fltU0, fltV0), fltY0), _v3(objC.at(fltU1, fltV0), fltY0), _v3(objC.at(fltU1, fltV1), fltY1),
				_v3(objC.at(fltU0, fltV1), fltY1), vc3V * (fltY1 - fltY0) - Vector3.UP * (fltV1 - fltV0), COL_CONCRETE)
		var intWide: int = ceili(fltW * 2.0 / (FLT_STEP * 0.5))
		for intV: int in range(intWide):
			var fltV0: float = lerpf(-fltW, fltW, float(intV) / float(intWide))
			var fltV1: float = lerpf(-fltW, fltW, float(intV + 1) / float(intWide))
			_quad(objVis, objCol, _v3(objC.at(fltU0, fltV0), fltYFloor), _v3(objC.at(fltU1, fltV0), fltYFloor), _v3(objC.at(fltU1, fltV1), fltYFloor),
				_v3(objC.at(fltU0, fltV1), fltYFloor), Vector3.UP, COL_FLOOR)
		for fltSide: float in [-1.0, 1.0]:
			var vc2A: Vector2 = objC.at(fltU0, fltW * fltSide)
			var vc2B: Vector2 = objC.at(fltU1, fltW * fltSide)
			if fltYFloor < fltYFull:
				_quad(objVis, objCol, _v3(vc2A, fltYFloor), _v3(vc2B, fltYFloor), _v3(vc2B, fltYFull), _v3(vc2A, fltYFull), vc3V * -fltSide, COL_STAIN)
			_quad(objVis, objCol, _v3(vc2A, maxf(fltYFloor, fltYFull)), _v3(vc2B, maxf(fltYFloor, fltYFull)), _v3(vc2B, fltYSpring), _v3(vc2A, fltYSpring),
				vc3V * -fltSide, COL_CONCRETE_LIGHT)
	_cistern_end(objC, -1.0, objC.bolMouthA, objVis, objCol)
	_cistern_end(objC, 1.0, objC.bolMouthB, objVis, objCol)
	# The columns, between the bays, with a lamp and the mark of the highest water on each.
	var intAlong: int = maxi(2, roundi(fltL * 2.0 / FLT_COLUMNS))
	for intI: int in range(intAlong):
		var fltU: float = lerpf(-fltL, fltL, (float(intI) + 0.5) / float(intAlong))
		var bolPit: bool = fltU > vc2Pit.x - FLT_COLUMN_HALF and fltU < vc2Pit.y + FLT_COLUMN_HALF
		var fltYFoot: float = fltYPit if bolPit else fltYLedge
		for intV: int in range(1, objC.bays()):
			var vc2At: Vector2 = objC.at(fltU, lerpf(-fltW, fltW, float(intV) / float(objC.bays())))
			_post(vc2At, vc3U, vc3V, FLT_COLUMN_HALF, fltYFoot, fltYSpring, COL_CONCRETE_LIGHT, objVis)
			_post(vc2At, vc3U, vc3V, FLT_COLUMN_HALF, fltYFoot, fltYSpring, COL_CONCRETE_LIGHT, objCol)
			_post(vc2At, vc3U, vc3V, FLT_COLUMN_HALF + 0.03, -6.6, -6.3, COL_LAMP_CISTERN, objVis)
			if bolPit:
				_post(vc2At, vc3U, vc3V, FLT_COLUMN_HALF + 0.02, fltYFull, fltYFull + 0.12, COL_WARNING, objVis)


## The four sides of a square post.
static func _post(vc2At: Vector2, vc3U: Vector3, vc3V: Vector3, fltHalf: float, fltY0: float, fltY1: float, colIn: Color, objOut: CityMeshBuilder) -> void:
	for arrFace: Array in [[vc3U, vc3V], [-vc3U, vc3V], [vc3V, vc3U], [-vc3V, vc3U]]:
		var vc3Out: Vector3 = arrFace[0]
		var vc3Side: Vector3 = arrFace[1]
		var vc3Mid: Vector3 = _v3(vc2At, 0.0) + vc3Out * fltHalf
		var vc3A: Vector3 = vc3Mid - vc3Side * fltHalf
		var vc3B: Vector3 = vc3Mid + vc3Side * fltHalf
		objOut.quad_out(vc3A + Vector3.UP * fltY0, vc3B + Vector3.UP * fltY0, vc3B + Vector3.UP * fltY1, vc3A + Vector3.UP * fltY1, vc3Out, colIn)


## Where the strips of a cistern's roof meet, across it.
static func _bay_lines(objC: CitySewer.Cistern) -> Array[float]:
	var arrOut: Array[float] = [-objC.vc2Half.y]
	var fltBay: float = objC.vc2Half.y * 2.0 / float(objC.bays())
	for intBay: int in range(objC.bays()):
		for intK: int in range(1, CitySewer.FLT_VAULT.size()):
			arrOut.append(-objC.vc2Half.y + fltBay * (float(intBay) + (CitySewer.FLT_VAULT[intK] + 1.0) * 0.5))
	return arrOut


## The height of its roof at fltV across it, metres (below 0: under the park).
static func _bay_y(objC: CitySewer.Cistern, fltV: float) -> float:
	var fltBay: float = objC.vc2Half.y * 2.0 / float(objC.bays())
	var fltIn: float = clampf((fltV + objC.vc2Half.y) / fltBay, 0.0, float(objC.bays()))
	var fltShare: float = (fltIn - minf(floorf(fltIn + 0.0001), float(objC.bays() - 1))) * 2.0 - 1.0
	var fltUp: float = (CitySewer.vault_y(fltShare) - CitySewer.FLT_SPRING) / (CitySewer.FLT_HEIGHT - CitySewer.FLT_SPRING)
	return lerpf(-CitySewer.FLT_CISTERN_SPRING, -CitySewer.FLT_CISTERN_TOP, fltUp)


## A cistern's end wall, and if a tunnel comes in there its mouth, the ledge's edge with a railing, and the ramp.
static func _cistern_end(objC: CitySewer.Cistern, fltSign: float, bolMouth: bool, objVis: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltU: float = objC.vc2Half.x * fltSign
	var fltW: float = objC.vc2Half.y
	var fltMouth: float = CitySewer.FLT_BRANCH_WIDTH * 0.5
	var fltYPit: float = -CitySewer.FLT_CISTERN_FLOOR
	var fltYLedge: float = -CitySewer.FLT_FLOOR
	var vc3In: Vector3 = Vector3(objC.vc2U.x, 0.0, objC.vc2U.y) * -fltSign
	var arrV: Array[float] = _bay_lines(objC)
	if bolMouth:
		for fltK: float in CitySewer.FLT_VAULT:
			arrV.append(fltK * fltMouth)
	arrV.sort()
	for intI: int in range(arrV.size() - 1):
		var fltV0: float = arrV[intI]
		var fltV1: float = arrV[intI + 1]
		if fltV1 - fltV0 < 0.0005:
			continue
		var fltFoot0: float = fltYLedge if bolMouth else fltYPit
		var fltFoot1: float = fltFoot0
		if bolMouth and absf(fltV0 + fltV1) * 0.5 < fltMouth:
			fltFoot0 += CitySewer.vault_y(fltV0 / fltMouth)
			fltFoot1 += CitySewer.vault_y(fltV1 / fltMouth)
		_quad(objVis, objCol, _v3(objC.at(fltU, fltV0), fltFoot0), _v3(objC.at(fltU, fltV1), fltFoot1), _v3(objC.at(fltU, fltV1), _bay_y(objC, fltV1)),
			_v3(objC.at(fltU, fltV0), _bay_y(objC, fltV0)), vc3In, COL_CONCRETE)
	if not bolMouth:
		return
	# The ledge's face down into the pit.
	var fltEdge: float = fltU - CitySewer.FLT_CISTERN_LEDGE * fltSign
	_quad(objVis, objCol, _v3(objC.at(fltEdge, -fltW), fltYPit), _v3(objC.at(fltEdge, fltW), fltYPit), _v3(objC.at(fltEdge, fltW), fltYLedge),
		_v3(objC.at(fltEdge, -fltW), fltYLedge), vc3In, COL_STAIN)
	# The ramp goes down from the ledge along one wall; the one at the other end is along the other wall.
	var fltRun: float = (fltYLedge - fltYPit) * CitySewer.FLT_RAMP_RUN
	var fltFoot: float = fltEdge - fltRun * fltSign
	var fltWall: float = fltW * fltSign
	var fltOpen: float = (fltW - CitySewer.FLT_CISTERN_RAMP) * fltSign
	_quad(objVis, objCol, _v3(objC.at(fltEdge, fltWall), fltYLedge), _v3(objC.at(fltEdge, fltOpen), fltYLedge), _v3(objC.at(fltFoot, fltOpen), fltYPit),
		_v3(objC.at(fltFoot, fltWall), fltYPit), Vector3.UP + vc3In / CitySewer.FLT_RAMP_RUN, COL_CONCRETE_LIGHT)
	_tri(objVis, objCol, _v3(objC.at(fltEdge, fltOpen), fltYPit), _v3(objC.at(fltFoot, fltOpen), fltYPit), _v3(objC.at(fltEdge, fltOpen), fltYLedge),
		Vector3(objC.vc2V.x, 0.0, objC.vc2V.y) * -fltSign, COL_STAIN)
	# The railing along the ledge, as far as the ramp.
	var vc2From: Vector2 = objC.at(fltEdge + 0.1 * fltSign, -fltWall)
	var vc2To: Vector2 = objC.at(fltEdge + 0.1 * fltSign, fltOpen)
	for fltUp: float in [0.45, 1.0]:
		objVis.wall(vc2From, vc2To, fltYLedge + fltUp, fltYLedge + fltUp, 0.07, 0.06, COL_RAIL)
	var intPosts: int = maxi(1, ceili(vc2From.distance_to(vc2To) / 4.0))
	for intI: int in range(intPosts + 1):
		objVis.box(_v3(vc2From.lerp(vc2To, float(intI) / float(intPosts)), fltYLedge + 0.5), Vector3(0.04, 0.0, 0.0), Vector3(0.0, 0.5, 0.0), Vector3(0.0, 0.0, 0.04), COL_RAIL)
	objCol.wall(vc2From, vc2To, fltYLedge, fltYLedge, 1.1, 0.1, COL_RAIL)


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
	# The corners over the tunnel's arch.
	for intI: int in range(CitySewer.FLT_VAULT.size() - 1):
		var fltV0: float = CitySewer.FLT_VAULT[intI] * fltMouth
		var fltV1: float = CitySewer.FLT_VAULT[intI + 1] * fltMouth
		_quad(objLow, objCol, _v3(objE.at(fltL + fltMouthOut, fltV0), fltYFloor + CitySewer.vault_y(CitySewer.FLT_VAULT[intI])),
			_v3(objE.at(fltL + fltMouthOut, fltV1), fltYFloor + CitySewer.vault_y(CitySewer.FLT_VAULT[intI + 1])),
			_v3(objE.at(fltL + fltMouthOut, fltV1), fltMouthTop), _v3(objE.at(fltL + fltMouthOut, fltV0), fltMouthTop), vc3Back, COL_CONCRETE)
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
