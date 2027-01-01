class_name CityPeopleMeshElves
extends RefCounted
## The elves' buildings and the undead's, for CityPeopleMesh (which sets each Site up, has the
## shared parts, and says what the rules are):
##
## - Elves, art nouveau: round corners, bows that swell out of the front, vines of silver climbing
##   between them, a flowing gable, bell domes; towers end in a bud of petals.
## - High elves, Frank Lloyd Wright: long level trays one over another with ribbons of glass set back
##   between them, wide low roofs, a tall stone chimney block, copper edges.
## - Dark elves, gothic: tiers of black stone, buttresses with pinnacles, a sharp gable with a rose
##   window, a crown of spires and steel thorns.
## - The undead, gothic gone to ruin: the same bones, but broken off at the top, spires snapped, a
##   rib cage over the roof.

const Style: Dictionary = CityBuildings.WindowStyle
const PMesh: GDScript = preload("res://bubble_city/world/city_people_mesh.gd")
const Y_SLAB: float = 0.15
const FLT_GROUND: float = 4.4
const COL_METAL: Color = Color(0.4, 0.38, 0.36, 0.0)
const COL_BONE: Color = Color(0.72, 0.66, 0.52, 0.02)
const COL_DARK: Color = Color(0.03, 0.03, 0.035, 0.0)


# ---------------------------------------------------------------- parts

## An outline with its corners rounded off, by up to fltR metres, in intSteps pieces.
static func _round(pckPoly: PackedVector2Array, fltR: float, intSteps: int) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	var intCount: int = pckPoly.size()
	for intI: int in range(intCount):
		var vc2P: Vector2 = pckPoly[intI]
		var vc2Before: Vector2 = pckPoly[(intI + intCount - 1) % intCount]
		var vc2After: Vector2 = pckPoly[(intI + 1) % intCount]
		var vc2A: Vector2 = vc2P + (vc2Before - vc2P).limit_length(minf(fltR, vc2P.distance_to(vc2Before) * 0.45))
		var vc2B: Vector2 = vc2P + (vc2After - vc2P).limit_length(minf(fltR, vc2P.distance_to(vc2After) * 0.45))
		for intS: int in range(intSteps + 1):
			var fltT: float = float(intS) / float(intSteps)
			pckOut.append(vc2A.lerp(vc2P, fltT).lerp(vc2P.lerp(vc2B, fltT), fltT))
	return pckOut


## A bow on the front: half an oval from fltX0 to fltX1 along it, its ends fltZ0 out from the lot's
## edge (below 0: behind it) and its middle fltZ1.
static func _bow(objSite: CityPeopleMesh.Site, fltX0: float, fltX1: float, fltZ0: float, fltZ1: float, intSteps: int) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	for intI: int in range(intSteps + 1):
		var fltA: float = PI * float(intI) / float(intSteps)
		var vc3P: Vector3 = objSite.at(lerpf(fltX0, fltX1, 0.5 - 0.5 * cos(fltA)), 0.0, lerpf(fltZ0, fltZ1, sin(fltA)))
		pckOut.append(Vector2(vc3P.x, vc3P.z))
	return CityGeom.positive(pckOut)


## Round pieces one over another on a middle line: pckProfile holds (radius, height over vc3Foot).
static func _lathe(objOut: CityMeshBuilder, vc3Foot: Vector3, pckProfile: PackedVector2Array, intSides: int, colIn: Color) -> void:
	var fltAlong: float = 0.0
	for intI: int in range(pckProfile.size() - 1):
		var vc2P: Vector2 = pckProfile[intI]
		var vc2Q: Vector2 = pckProfile[intI + 1]
		objOut.tube(vc3Foot + Vector3(0.0, vc2P.y, 0.0), vc3Foot + Vector3(0.0, vc2Q.y, 0.0), vc2P.x, vc2Q.x, intSides, colIn, false, fltAlong)
		fltAlong += vc2P.distance_to(vc2Q)


## A bell shaped dome: fltR at the foot, drawn up to a point fltHigh up.
static func _bell(objOut: CityMeshBuilder, vc3Foot: Vector3, fltR: float, fltHigh: float, intSides: int, colIn: Color) -> void:
	var pckProfile: PackedVector2Array = PackedVector2Array()
	for vc2P: Vector2 in [Vector2(1.0, 0.0), Vector2(1.06, 0.1), Vector2(0.92, 0.26), Vector2(0.55, 0.42), Vector2(0.24, 0.55), Vector2(0.09, 0.72), Vector2(0.0, 1.0)]:
		pckProfile.append(Vector2(vc2P.x * fltR, vc2P.y * fltHigh))
	_lathe(objOut, vc3Foot, pckProfile, intSides, colIn)
	# Closed underneath, where it is wider than what it stands on.
	for intI: int in range(intSides):
		var fltA: float = TAU * float(intI) / float(intSides)
		var fltB: float = TAU * float(intI + 1) / float(intSides)
		objOut.tri_out(vc3Foot, vc3Foot + Vector3(cos(fltA), 0.0, sin(fltA)) * fltR, vc3Foot + Vector3(cos(fltB), 0.0, sin(fltB)) * fltR, Vector3.DOWN, colIn)


## The same bend with intCuts pieces between each two points in place of one straight one.
static func _smooth(arrAt: Array[Vector3], intCuts: int) -> Array[Vector3]:
	var arrOut: Array[Vector3] = []
	var intLast: int = arrAt.size() - 1
	for intI: int in range(intLast):
		for intC: int in range(intCuts):
			arrOut.append(arrAt[intI].cubic_interpolate(arrAt[intI + 1], arrAt[maxi(intI - 1, 0)], arrAt[mini(intI + 2, intLast)], float(intC) / float(intCuts)))
	arrOut.append(arrAt[intLast])
	return arrOut


## A bent bar through the points given, fltR0 thick at the start and fltR1 at the end.
static func _vine(objOut: CityMeshBuilder, arrAt: Array[Vector3], fltR0: float, fltR1: float, intSides: int, colIn: Color) -> void:
	var fltAlong: float = 0.0
	var intLast: int = arrAt.size() - 1
	for intI: int in range(intLast):
		var vc3Way: Vector3 = (arrAt[intI + 1] - arrAt[intI]).normalized()
		var fltA: float = lerpf(fltR0, fltR1, float(intI) / float(intLast))
		# Each piece starts a little inside the one before, so the bends have no gaps.
		objOut.tube(arrAt[intI] - vc3Way * (fltA * 0.3 if intI > 0 else 0.0), arrAt[intI + 1], fltA, lerpf(fltR0, fltR1, float(intI + 1) / float(intLast)), intSides,
			colIn, false, fltAlong)
		fltAlong += arrAt[intI].distance_to(arrAt[intI + 1])


## A sharp spire on vc3Foot.
static func _spire(objOut: CityMeshBuilder, vc3Foot: Vector3, fltR: float, fltHigh: float, intSides: int, colIn: Color) -> void:
	objOut.tube(vc3Foot, vc3Foot + Vector3(0.0, fltHigh, 0.0), fltR, 0.0, intSides, colIn, false)


## A pointed gable on the front: its middle and half its width along, from fltY0 up to fltY1 at the
## point, from fltZ0 (behind) out to fltZ1.
static func _gable(objSite: CityPeopleMesh.Site, objOut: CityMeshBuilder, fltX: float, fltHalf: float, fltY0: float, fltY1: float, fltZ0: float, fltZ1: float,
		colIn: Color) -> void:
	var vc3Out: Vector3 = Vector3(objSite.vc2Out.x, 0.0, objSite.vc2Out.y)
	var vc3Along: Vector3 = Vector3(objSite.vc2Along.x, 0.0, objSite.vc2Along.y)
	for fltZ: float in [fltZ0, fltZ1]:
		objOut.tri_out(objSite.at(fltX - fltHalf, fltY0, fltZ), objSite.at(fltX + fltHalf, fltY0, fltZ), objSite.at(fltX, fltY1, fltZ),
			vc3Out * (1.0 if fltZ == fltZ1 else -1.0), colIn)
	for fltSide: float in [-1.0, 1.0]:
		objOut.quad_out(objSite.at(fltX + fltSide * fltHalf, fltY0, fltZ0), objSite.at(fltX + fltSide * fltHalf, fltY0, fltZ1), objSite.at(fltX, fltY1, fltZ1),
			objSite.at(fltX, fltY1, fltZ0), vc3Along * fltSide * (fltY1 - fltY0) + Vector3.UP * fltHalf, colIn)


## Where to put a door's surround along the front, and half its width and its height.
static func _doorway(objSite: CityPeopleMesh.Site) -> Vector3:
	var bolTall: bool = objSite.fltTop >= 60.0
	return Vector3(clampf(objSite.fltDoor, minf(1.5, objSite.fltFront * 0.5), maxf(objSite.fltFront - 1.5, objSite.fltFront * 0.5)),
		2.3 if bolTall else 1.05, 3.7 if bolTall else 2.75)


# ---------------------------------------------------------------- elves

static func elf(objSite: CityPeopleMesh.Site) -> void:
	var fltH: float = objSite.fltTop - Y_SLAB
	var fltY0: float = Y_SLAB + FLT_GROUND
	var colStone: Color = objSite.colWall.lightened(0.2)
	var objBig: CityMeshBuilder = objSite.objBig
	var bolTower: bool = fltH >= 45.0
	PMesh._mass(objSite, objSite.pckLot, Y_SLAB, minf(fltY0, objSite.fltTop - 0.6), objSite.colWall, Style.VINE)
	PMesh._stone(objSite, objBig)
	PMesh._slab(objBig, PMesh._inset(objSite.pckLot, -0.12), fltY0 - 0.35, fltY0 + 0.05, colStone)
	# The walls above stand back a little, so the bows can swell out to the lot's edge.
	var fltBack: float = clampf(objSite.fltDeep * 0.14, 0.7, 1.7)
	var pckBody: PackedVector2Array = PMesh._inset(objSite.pckLot, fltBack)
	var fltBody: float = Y_SLAB + fltH * (0.84 if fltH < 24.0 else (0.88 if not bolTower else 0.62))
	if pckBody.size() < 3 or fltBody - fltY0 < 2.0:
		# A shop with only the ground floor: the gable does it all.
		objSite.fltStreetWall = FLT_GROUND
		_elf_gable(objSite, fltY0, clampf(objSite.fltTop - fltY0, 0.8, 2.6), 0.0, colStone)
		_elf_door(objSite)
		return
	var fltR: float = clampf(objSite.fltDeep * 0.45, 1.2, 6.0)
	pckBody = _round(pckBody, fltR, 3)
	PMesh._mass(objSite, pckBody, fltY0, fltBody, objSite.colWall, Style.VINE)
	objSite.fltStreetWall = fltBody - Y_SLAB
	PMesh._stone(objSite, objBig)
	PMesh._slab(objBig, PMesh._inset(pckBody, -0.3), fltBody - 0.45, fltBody + 0.2, colStone)
	PMesh._light(objSite, objBig)
	PMesh._slab(objBig, PMesh._inset(pckBody, -0.34), fltBody - 0.2, fltBody - 0.08, objSite.colLight, false)
	_elf_bows(objSite, fltY0, fltBody, fltBack, fltR, colStone)
	if bolTower:
		_elf_tower(objSite, pckBody, fltBody, colStone)
	else:
		_elf_gable(objSite, fltBody + 0.15, clampf(objSite.fltTop - fltBody, 1.4, 5.0), -fltBack - 0.1, colStone)
		var vc2C: Vector2 = CityGeom.centroid(pckBody)
		var fltDome: float = clampf(objSite.fltDeep * 0.5, 1.4, 4.0)
		PMesh._stone(objSite, objBig)
		objBig.tube(Vector3(vc2C.x, fltBody, vc2C.y), Vector3(vc2C.x, fltBody + fltDome * 0.5, vc2C.y), fltDome * 0.9, fltDome * 0.9, 12, colStone, false)
		PMesh._light(objSite, objBig, 2)
		objBig.tube(Vector3(vc2C.x, fltBody + fltDome * 0.2, vc2C.y), Vector3(vc2C.x, fltBody + fltDome * 0.38, vc2C.y), fltDome * 0.93, fltDome * 0.93, 12,
			objSite.colLight * Color(1.0, 1.0, 1.0, 0.4), false)
		PMesh._metal(objSite, objBig)
		_bell(objBig, Vector3(vc2C.x, fltBody + fltDome * 0.5, vc2C.y), fltDome, fltDome * (1.5 if objSite.fltOver > 0.0 else 0.9), 12, COL_METAL)
	_elf_door(objSite)


## Bows up the front with a small bell on each, and a silver vine between them.
static func _elf_bows(objSite: CityPeopleMesh.Site, fltY0: float, fltY1: float, fltBack: float, fltR: float, colStone: Color) -> void:
	var objBig: CityMeshBuilder = objSite.objTrim
	var fltFrom: float = fltBack + fltR * 0.35
	var fltWide: float = objSite.fltFront - fltFrom * 2.0
	if fltWide < 3.0:
		return
	var intBows: int = clampi(roundi(fltWide / 7.5), 1, 4)
	var fltEach: float = fltWide / float(intBows)
	for intI: int in range(intBows):
		var fltX0: float = fltFrom + fltEach * (float(intI) + 0.13)
		var fltX1: float = fltFrom + fltEach * (float(intI) + 0.87)
		var fltMid: float = (fltX0 + fltX1) * 0.5
		# Every other one ends lower.
		var fltTop: float = fltY1 - (0.9 if intI % 2 == 0 else minf(3.4, (fltY1 - fltY0) * 0.3))
		if fltTop - fltY0 < 2.2:
			continue
		var pckBow: PackedVector2Array = _bow(objSite, fltX0, fltX1, -fltBack - 0.3, 0.25, 6)
		PMesh._mass(objSite, pckBow, fltY0, fltTop, objSite.colWall.lightened(0.1), Style.VINE, false)
		PMesh._stone(objSite, objBig)
		PMesh._slab(objBig, _bow(objSite, fltX0 - 0.2, fltX1 + 0.2, -fltBack - 0.3, 0.5, 6), fltTop - 0.3, fltTop + 0.1, colStone)
		PMesh._metal(objSite, objBig)
		var vc3Cap: Vector3 = objSite.at(fltMid, fltTop + 0.08, -fltBack * 0.5)
		_bell(objBig, vc3Cap, minf((fltX1 - fltX0) * 0.36, fltBack * 0.95 + 0.4), clampf(fltEach * 0.36, 1.2, 2.8), 8, COL_METAL)
	# Vines in the gaps, swaying as they climb, and curling over at the top.
	var objVine: CityMeshBuilder = objSite.objTrim
	PMesh._struts(objSite, objVine)
	for intI: int in range(0, intBows + 1, 1 if fltY1 < 45.0 else 2):
		var fltX: float = fltFrom + fltEach * float(intI)
		var fltSide: float = 1.0 if intI % 2 == 0 else -1.0
		var fltTall: float = (fltY1 - fltY0) * (0.96 if intI % 2 == 0 else 0.78)
		var intPieces: int = clampi(roundi(fltTall / 3.0), 5, 18)
		var fltThick: float = clampf(fltTall * 0.012, 0.09, 0.28)
		var arrAt: Array[Vector3] = [objSite.at(fltX, 0.4, 0.12), objSite.at(fltX, fltY0 - 0.3, 0.3)]
		if absf(fltX - objSite.fltDoor) < 3.0:
			arrAt.remove_at(0)
		for intP: int in range(1, intPieces + 1):
			var fltT: float = float(intP) / float(intPieces)
			arrAt.append(objSite.at(fltX + sin(fltT * minf(fltTall * 0.45, 16.0) + float(intI)) * fltEach * 0.08, fltY0 + fltTall * fltT, -fltBack + 0.22))
		var arrCurl: Array[Vector3] = [arrAt[-1]]
		for vc2Curl: Vector2 in [Vector2(0.5, 0.9), Vector2(1.3, 1.1), Vector2(1.7, 0.5), Vector2(1.4, 0.0), Vector2(0.95, 0.25)]:
			arrCurl.append(objSite.at(fltX + vc2Curl.x * fltSide, fltY0 + fltTall + vc2Curl.y, -fltBack + 0.4))
		_vine(objVine, arrAt, fltThick, fltThick * 0.8, 4, COL_METAL)
		_vine(objVine, _smooth(arrCurl, 2), fltThick * 0.8, fltThick * 0.4, 4, COL_METAL)


## The gable: one flowing line up from both ends to a round head in the middle, with a light along it.
static func _elf_gable(objSite: CityPeopleMesh.Site, fltY: float, fltHigh: float, fltZ: float, colStone: Color) -> void:
	var objBig: CityMeshBuilder = objSite.objBig
	var objTrim: CityMeshBuilder = objSite.objTrim
	const INT_STEPS: int = 12
	var fltIn: float = maxf(0.0, -fltZ) * 1.6
	var fltX0: float = fltIn
	var fltX1: float = objSite.fltFront - fltIn
	if fltX1 - fltX0 < 3.0:
		return
	var vc3Out: Vector3 = Vector3(objSite.vc2Out.x, 0.0, objSite.vc2Out.y)
	var vc3Along: Vector3 = Vector3(objSite.vc2Along.x, 0.0, objSite.vc2Along.y)
	var arrLine: Array[Vector3] = []
	PMesh._stone(objSite, objBig)
	for intI: int in range(INT_STEPS + 1):
		var fltT: float = float(intI) / float(INT_STEPS)
		var fltC: float = absf(fltT * 2.0 - 1.0)
		var fltUp: float = fltHigh * (0.1 + 0.9 * (1.0 - smoothstep(0.12, 0.8, fltC)) + 0.16 * smoothstep(0.82, 1.0, fltC))
		arrLine.append(objSite.at(lerpf(fltX0, fltX1, fltT), fltY + fltUp, fltZ + 0.12))
	var vc3Back: Vector3 = vc3Out * -0.4
	for intI: int in range(INT_STEPS):
		var vc3A: Vector3 = arrLine[intI]
		var vc3B: Vector3 = arrLine[intI + 1]
		var vc3Fa: Vector3 = Vector3(vc3A.x, fltY, vc3A.z)
		var vc3Fb: Vector3 = Vector3(vc3B.x, fltY, vc3B.z)
		objBig.quad_out(vc3Fa, vc3Fb, vc3B, vc3A, vc3Out, colStone)
		objBig.quad_out(vc3Fa + vc3Back, vc3Fb + vc3Back, vc3B + vc3Back, vc3A + vc3Back, -vc3Out, colStone)
		objBig.quad_out(vc3A, vc3B, vc3B + vc3Back, vc3A + vc3Back, (vc3B - vc3A).cross(vc3Out) * signf((vc3B - vc3A).cross(vc3Out).y), colStone)
	for fltSide: float in [0.0, 1.0]:
		var vc3E: Vector3 = arrLine[0] if fltSide == 0.0 else arrLine[INT_STEPS]
		objBig.quad_out(Vector3(vc3E.x, fltY, vc3E.z), vc3E, vc3E + vc3Back, Vector3(vc3E.x, fltY, vc3E.z) + vc3Back, vc3Along * (fltSide * 2.0 - 1.0), colStone)
	PMesh._metal(objSite, objTrim)
	_vine(objTrim, arrLine, 0.13, 0.13, 4, COL_METAL)
	# An eye of coloured glass in the head.
	if fltHigh > 1.8:
		var fltEye: float = minf(fltHigh * 0.27, (fltX1 - fltX0) * 0.08)
		var fltX: float = (fltX0 + fltX1) * 0.5
		objTrim.tube(objSite.at(fltX, fltY + fltHigh * 0.58, fltZ + 0.05), objSite.at(fltX, fltY + fltHigh * 0.58, fltZ + 0.24), fltEye * 1.2, fltEye * 1.2, 10, COL_METAL)
		PMesh._light(objSite, objTrim, 5)
		objTrim.tube(objSite.at(fltX, fltY + fltHigh * 0.58, fltZ + 0.1), objSite.at(fltX, fltY + fltHigh * 0.58, fltZ + 0.3), fltEye, fltEye, 10,
			objSite.colLight * Color(1.0, 1.0, 1.0, 0.5))


## A tower: rounder and slimmer as it goes up, and a bud of petals round a light at the top.
static func _elf_tower(objSite: CityPeopleMesh.Site, pckBody: PackedVector2Array, fltFrom: float, colStone: Color) -> void:
	var objBig: CityMeshBuilder = objSite.objBig
	var fltLeft: float = objSite.fltTop - fltFrom
	var pckTier: PackedVector2Array = pckBody
	var fltY: float = fltFrom
	for fltShare: float in [0.36, 0.66, 0.84]:
		var pckNext: PackedVector2Array = PMesh._inset(pckTier, objSite.fltDeep * 0.13)
		if pckNext.size() < 3 or CityGeom.area(pckNext) < 20.0:
			break
		pckTier = pckNext
		var fltTo: float = fltFrom + fltLeft * fltShare
		PMesh._mass(objSite, pckTier, fltY, fltTo, objSite.colWall, Style.VINE)
		PMesh._stone(objSite, objBig)
		PMesh._slab(objBig, PMesh._inset(pckTier, -0.35), fltTo - 0.5, fltTo + 0.2, colStone)
		fltY = fltTo
	var vc2C: Vector2 = CityGeom.centroid(pckTier)
	var fltR: float = sqrt(CityGeom.area(pckTier) / PI) * 0.82
	var fltHigh: float = (objSite.fltTop - fltY) * (1.0 if objSite.fltOver <= 0.0 else 1.6)
	PMesh._light(objSite, objBig, 3)
	_lathe(objBig, Vector3(vc2C.x, fltY + 0.1, vc2C.y), PackedVector2Array([Vector2(fltR * 0.5, 0.0), Vector2(fltR * 0.62, fltHigh * 0.25), Vector2(fltR * 0.3, fltHigh * 0.55), Vector2(0.0, fltHigh * 0.8)]),
		10, objSite.colLight * Color(1.0, 1.0, 1.0, 0.45))
	PMesh._metal(objSite, objBig)
	const INT_PETALS: int = 8
	# How far out and how high each petal is along its length, and half its width.
	var arrOut: Array[Vector3] = [Vector3(0.78, 0.0, 0.3), Vector3(1.12, 0.22, 0.42), Vector3(1.1, 0.46, 0.38), Vector3(0.78, 0.7, 0.24), Vector3(0.62, 0.86, 0.12), Vector3(0.74, 1.0, 0.0)]
	for intI: int in range(INT_PETALS):
		var fltA: float = TAU * float(intI) / float(INT_PETALS)
		var vc3D: Vector3 = Vector3(cos(fltA), 0.0, sin(fltA))
		var vc3W: Vector3 = Vector3(-vc3D.z, 0.0, vc3D.x)
		for intP: int in range(arrOut.size() - 1):
			var vc3P: Vector3 = Vector3(vc2C.x, fltY, vc2C.y) + vc3D * arrOut[intP].x * fltR + Vector3(0.0, arrOut[intP].y * fltHigh, 0.0)
			var vc3Q: Vector3 = Vector3(vc2C.x, fltY, vc2C.y) + vc3D * arrOut[intP + 1].x * fltR + Vector3(0.0, arrOut[intP + 1].y * fltHigh, 0.0)
			var vc3N: Vector3 = (vc3Q - vc3P).cross(vc3W).normalized()
			for fltSide: float in [-1.0, 1.0]:
				objBig.quad_out(vc3P - vc3W * arrOut[intP].z * fltR, vc3P + vc3W * arrOut[intP].z * fltR, vc3Q + vc3W * arrOut[intP + 1].z * fltR,
					vc3Q - vc3W * arrOut[intP + 1].z * fltR, vc3N * fltSide, COL_METAL)


## Round the door: a hoop, wider in the middle than at the foot, in silver with a light inside it.
static func _elf_door(objSite: CityPeopleMesh.Site) -> void:
	var vc3Door: Vector3 = _doorway(objSite)
	for intI: int in range(2):
		var arrAt: Array[Vector3] = []
		var fltOut: float = 0.12 if intI == 0 else 0.34
		var fltRise: float = minf(vc3Door.z + 0.55 + fltOut, FLT_GROUND - 0.1)
		for intP: int in range(13):
			var fltA: float = lerpf(-0.72, PI + 0.72, float(intP) / 12.0)
			var fltMid: float = fltRise - vc3Door.y * 1.25 - fltOut
			arrAt.append(objSite.at(vc3Door.x + cos(fltA) * (vc3Door.y * 1.2 + fltOut), maxf(fltMid + sin(fltA) * (vc3Door.y * 1.25 + fltOut), Y_SLAB), 0.2 - 0.04 * float(intI)))
		if intI == 0:
			PMesh._light(objSite, objSite.objFine, 1)
		else:
			PMesh._struts(objSite, objSite.objFine)
		_vine(objSite.objFine, arrAt, 0.05 if intI == 0 else 0.13, 0.05 if intI == 0 else 0.13, 5, objSite.colLight if intI == 0 else COL_METAL)


# ---------------------------------------------------------------- high elves

static func high_elf(objSite: CityPeopleMesh.Site) -> void:
	var fltH: float = objSite.fltTop - Y_SLAB
	var objBig: CityMeshBuilder = objSite.objBig
	var colTray: Color = objSite.colWall.lerp(Color(0.62, 0.55, 0.42, 0.0), 0.65)
	var colStone: Color = objSite.colWall.darkened(0.25)
	var fltFoot: float = minf(Y_SLAB + FLT_GROUND, objSite.fltTop - 0.9)
	var bolTower: bool = fltH >= 45.0
	PMesh._mass(objSite, objSite.pckLot, Y_SLAB, fltFoot, objSite.colWall, Style.RIBBON)
	objSite.fltStreetWall = fltFoot - Y_SLAB
	# The chimney block takes a slice of the lot off the middle, all the way up and past the roof.
	var fltAt: float = lerpf(0.22, 0.34, objSite.roll(1)) if objSite.roll(2) < 0.5 else lerpf(0.66, 0.78, objSite.roll(1))
	var fltHalf: float = clampf(2.2 / maxf(objSite.fltFront, 1.0), 0.06, 0.14)
	var pckCore: PackedVector2Array = PMesh._between(objSite.pckLot, objSite.vc2Along, fltAt - fltHalf, fltAt + fltHalf)
	var fltBack: float = clampf(objSite.fltDeep * 0.22, 0.8, 2.6)
	# How far the trays draw in by the top.
	var fltSlim: float = (0.5 if bolTower else 0.2) * objSite.fltDeep * 0.6
	# Its back ends inside the glass of even the top storey: level with any of them, the two flicker.
	var fltCoreIn: float = (0.05 + fltSlim + fltBack + 0.3) / maxf(objSite.fltDeep, 1.0)
	pckCore = PMesh._between(pckCore, objSite.vc2Out, fltCoreIn, 1.0) if pckCore.size() >= 3 else pckCore
	var fltRoof: float = objSite.fltTop - clampf(fltH * 0.12, 0.6, 5.0)
	var intTrays: int = maxi(0, roundi((fltRoof - fltFoot) / (3.6 if not bolTower else 10.5)))
	var fltEach: float = (fltRoof - fltFoot) / float(maxi(intTrays, 1))
	var pckRoof: PackedVector2Array = objSite.pckLot
	for intI: int in range(intTrays):
		var fltY0: float = fltFoot + fltEach * float(intI)
		# Every other tray stops short of one end, turn and turn about; towers slim down as they rise.
		var fltThin: float = float(intI) / float(intTrays) * fltSlim
		var pckTray: PackedVector2Array = PMesh._inset(objSite.pckLot, 0.05 + fltThin)
		if pckTray.size() < 3:
			pckTray = pckRoof
		var fltCut: float = 0.14 if intI % 4 == 1 else 0.0
		var fltCutB: float = 0.14 if intI % 4 == 3 else 0.0
		var pckPart: PackedVector2Array = PMesh._between(pckTray, objSite.vc2Along, fltCut, 1.0 - fltCutB)
		if pckPart.size() >= 3:
			pckTray = pckPart
		pckRoof = pckTray
		var pckGlass: PackedVector2Array = PMesh._inset(pckTray, fltBack)
		if pckGlass.size() < 3:
			pckGlass = pckTray
		PMesh._mass(objSite, pckGlass, fltY0, fltY0 + fltEach, objSite.colWall, Style.RIBBON)
		# The tray: a deep pale edge all round, a copper line under its lip.
		PMesh._stone(objSite, objBig)
		PMesh._slab(objBig, pckTray, fltY0 - 0.25, fltY0 + 0.95, colTray)
		objSite.objCol.prism(pckTray, fltY0 - 0.25, fltY0 + 0.95, Color.WHITE, Color.WHITE, false, 0.0)
		PMesh._metal(objSite, objBig)
		PMesh._slab(objBig, PMesh._inset(pckTray, -0.07), fltY0 + 0.78, fltY0 + 0.99, COL_METAL, false)
		PMesh._light(objSite, objBig, intI)
		PMesh._slab(objBig, PMesh._inset(pckTray, 0.12), fltY0 - 0.36, fltY0 - 0.24, objSite.colLight * Color(1.0, 1.0, 1.0, 0.7), false)
		if bolTower:
			_high_elf_louvres(objSite, pckGlass, fltY0 + 0.95, fltY0 + fltEach - 0.25)
	_high_elf_roof(objSite, pckRoof, fltFoot if intTrays == 0 else fltRoof, colTray)
	if pckCore.size() >= 3 and fltH > 7.0:
		var fltUp: float = objSite.fltTop + (minf(fltH * 0.06, 3.0) if objSite.fltOver > 0.0 else 0.0)
		PMesh._mass(objSite, pckCore, fltFoot, fltUp, colStone, Style.NONE)
		PMesh._stone(objSite, objBig)
		PMesh._slab(objBig, PMesh._inset(pckCore, -0.2), fltUp - 0.5, fltUp + 0.1, colTray)
		_high_elf_glass(objSite, fltAt * objSite.fltFront, fltHalf * objSite.fltFront, fltFoot, fltUp)
	_high_elf_front(objSite, colTray)


## Copper uprights before the glass of a tower, in its corners.
static func _high_elf_louvres(objSite: CityPeopleMesh.Site, pckGlass: PackedVector2Array, fltY0: float, fltY1: float) -> void:
	PMesh._struts(objSite, objSite.objBig)
	for intI: int in range(pckGlass.size()):
		var vc2A: Vector2 = pckGlass[intI]
		var vc2D: Vector2 = pckGlass[(intI + 1) % pckGlass.size()] - vc2A
		if vc2D.length() < 6.0:
			continue
		var vc2U: Vector2 = vc2D.normalized()
		for fltX: float in [0.5, 1.7, 2.9]:
			PMesh._fin(objSite.objBig, vc2A + vc2U * fltX, vc2U, Vector2(vc2U.y, -vc2U.x), 0.16, 0.7, fltY0, fltY1, COL_METAL)


## A wide, low roof: eaves out to the lot's edge, hardly any slope, a smaller one on top.
static func _high_elf_roof(objSite: CityPeopleMesh.Site, pckRoof: PackedVector2Array, fltY: float, colTray: Color) -> void:
	var objBig: CityMeshBuilder = objSite.objBig
	var fltRise: float = objSite.fltTop - fltY
	var pckEaves: PackedVector2Array = PMesh._inset(pckRoof, -0.15)
	var fltAt: float = fltY
	for intI: int in range(2):
		PMesh._metal(objSite, objBig)
		PMesh._slab(objBig, pckEaves, fltAt - 0.12, fltAt + 0.2, COL_METAL)
		PMesh._light(objSite, objBig, 30 + intI)
		PMesh._slab(objBig, PMesh._inset(pckEaves, 0.2), fltAt - 0.24, fltAt - 0.11, objSite.colLight * Color(1.0, 1.0, 1.0, 0.7), false)
		PMesh._stone(objSite, objBig)
		objBig.intPart = CityMeshBuilder.Part.ROOF
		var fltIn: float = objSite.fltDeep * (0.45 if intI == 0 else 0.35)
		var pckTop: PackedVector2Array = PMesh._inset(pckEaves, fltIn)
		if pckTop.size() != pckEaves.size() or CityGeom.area(pckTop) < 6.0:
			return
		var fltTo: float = fltAt + 0.2 + fltRise * 0.3
		for intE: int in range(pckEaves.size()):
			var intF: int = (intE + 1) % pckEaves.size()
			var vc2D: Vector2 = pckEaves[intF] - pckEaves[intE]
			objBig.quad_out(Vector3(pckEaves[intE].x, fltAt + 0.2, pckEaves[intE].y), Vector3(pckEaves[intF].x, fltAt + 0.2, pckEaves[intF].y),
				Vector3(pckTop[intF].x, fltTo, pckTop[intF].y), Vector3(pckTop[intE].x, fltTo, pckTop[intE].y),
				Vector3(vc2D.y, vc2D.length() * fltIn / maxf(fltTo - fltAt - 0.2, 0.1), -vc2D.x), colTray.darkened(0.35))
		if intI == 0:
			# A band of glass lifts the upper roof off the lower one.
			var fltBand: float = fltRise * 0.22
			PMesh._light(objSite, objBig, 33)
			PMesh._slab(objBig, PMesh._inset(pckTop, 0.3), fltTo - 0.1, fltTo + fltBand, objSite.colLight * Color(1.0, 1.0, 1.0, 0.3), false)
			fltAt = fltTo + fltBand
			pckEaves = PMesh._inset(pckTop, -objSite.fltDeep * 0.16)
		else:
			PMesh._slab(objBig, pckTop, fltTo - 0.1, fltTo, colTray.darkened(0.35), false)


## Leaded glass up the front of the chimney block: squares and lines climbing like a tree.
static func _high_elf_glass(objSite: CityPeopleMesh.Site, fltX: float, fltHalf: float, fltY0: float, fltY1: float) -> void:
	var objOut: CityMeshBuilder = objSite.objBig
	var fltW: float = fltHalf * 0.8
	PMesh._light(objSite, objOut, 40)
	var fltTop: float = lerpf(fltY0, fltY1, 0.86)
	PMesh._panel(objOut, objSite.vc2A, objSite.vc2Along, objSite.vc2Out, fltX - 0.09, fltX + 0.09, fltY0 + 0.6, fltTop, 0.1, objSite.colLight)
	# The squares only show close up.
	objOut = objSite.objFine
	PMesh._light(objSite, objOut, 40)
	var intRows: int = clampi(roundi((fltTop - fltY0) / 1.6), 2, 14)
	for intI: int in range(intRows):
		var fltY: float = lerpf(fltTop, fltY0 + 1.5, float(intI) / float(intRows))
		var fltOut: float = fltW * (0.35 + 0.55 * float(intI % 3) / 2.0)
		for fltSide: float in [-1.0, 1.0]:
			PMesh._front_box(objSite, objOut, Vector3(fltX + fltSide * fltOut, fltY, 0.05), Vector3(0.36, 0.36, 0.1), objSite.colLight * Color(1.0, 1.0, 1.0, 0.8))


## Street side: a flat canopy over the door on two copper posts, and long planters.
static func _high_elf_front(objSite: CityPeopleMesh.Site, colTray: Color) -> void:
	var objOut: CityMeshBuilder = objSite.objFine
	var vc3Door: Vector3 = _doorway(objSite)
	var fltHalf: float = vc3Door.y + 0.9
	PMesh._stone(objSite, objOut)
	PMesh._front_box(objSite, objOut, Vector3(vc3Door.x, vc3Door.z + 0.5, 0.75), Vector3(fltHalf * 2.0, 0.28, 1.5), colTray)
	PMesh._struts(objSite, objOut)
	PMesh._front_box(objSite, objOut, Vector3(vc3Door.x, vc3Door.z + 0.66, 0.77), Vector3(fltHalf * 2.0 + 0.1, 0.08, 1.56), COL_METAL)
	for fltSide: float in [-1.0, 1.0]:
		PMesh._front_box(objSite, objOut, Vector3(vc3Door.x + fltSide * (fltHalf - 0.15), (vc3Door.z + 0.36 + Y_SLAB) * 0.5, 1.3), Vector3(0.14, vc3Door.z + 0.36 - Y_SLAB, 0.14), COL_METAL)
	PMesh._stone(objSite, objOut)
	for arrRun: Array in [[0.4, vc3Door.x - fltHalf - 0.4], [vc3Door.x + fltHalf + 0.4, objSite.fltFront - 0.4]]:
		if float(arrRun[1]) - float(arrRun[0]) > 1.5:
			PMesh._panel(objOut, objSite.vc2A, objSite.vc2Along, objSite.vc2Out, arrRun[0], arrRun[1], Y_SLAB, Y_SLAB + 0.55, 0.6, colTray)


# ---------------------------------------------------------------- dark elves and the undead

## Gothic for both: bolRuin leaves out what has fallen down.
static func gothic(objSite: CityPeopleMesh.Site, bolRuin: bool) -> void:
	var fltH: float = objSite.fltTop - Y_SLAB
	var objBig: CityMeshBuilder = objSite.objBig
	var intStyle: int = Style.RUIN if bolRuin else Style.LANCET
	var colStone: Color = objSite.colWall.lightened(0.12)
	var arrUpTo: Array[float] = [0.7]
	if fltH >= 45.0:
		arrUpTo = [0.34, 0.58, 0.76]
	elif fltH >= 14.0:
		arrUpTo = [0.56, 0.76]
	if bolRuin:
		arrUpTo[-1] += 0.08
	var fltStep: float = clampf(objSite.fltDeep * 0.17, 0.7, 4.0)
	var pckTier: PackedVector2Array = objSite.pckLot
	var fltY: float = Y_SLAB
	for intTier: int in range(arrUpTo.size()):
		var fltTo: float = Y_SLAB + maxf(fltH * arrUpTo[intTier], minf(FLT_GROUND + 0.3, fltH * 0.85))
		if intTier > 0:
			var pckNext: PackedVector2Array = PMesh._inset(pckTier, fltStep)
			if pckNext.size() < 3 or CityGeom.area(pckNext) < 14.0:
				break
			pckTier = pckNext
		else:
			objSite.fltStreetWall = fltTo - Y_SLAB
		PMesh._mass(objSite, pckTier, fltY, fltTo, objSite.colWall, intStyle)
		PMesh._stone(objSite, objBig)
		PMesh._slab(objBig, PMesh._inset(pckTier, -0.16), fltTo - 0.45, fltTo + 0.15, colStone)
		_buttresses(objSite, pckTier, fltY, fltTo, colStone, intTier, bolRuin)
		if bolRuin and (intTier == arrUpTo.size() - 1 or fltH >= 24.0):
			# Most of a storey or more is missing off the top one.
			_broken_wall(objSite, pckTier, fltTo + 0.1, clampf(fltH * 0.14, 1.2, 16.0) if intTier == arrUpTo.size() - 1 else clampf(fltH * 0.07, 1.0, 5.0), intTier)
		fltY = fltTo
		if intTier == 0:
			_gothic_front(objSite, fltTo, colStone, bolRuin)
	if bolRuin:
		_ribs(objSite, pckTier, fltY)
	_gothic_crown(objSite, pckTier, fltY, colStone, bolRuin)
	_gothic_door(objSite, colStone, bolRuin)


## Buttresses at a tier's corners and every few windows, in two steps, each with a pinnacle.
static func _buttresses(objSite: CityPeopleMesh.Site, pckTier: PackedVector2Array, fltY0: float, fltY1: float, colStone: Color, intTier: int, bolRuin: bool) -> void:
	var objBig: CityMeshBuilder = objSite.objTrim
	var fltColumn: float = CityBuildings.ARR_COLUMNS[Style.RUIN if bolRuin else Style.LANCET]
	var fltWide: float = clampf(objSite.fltTop * 0.012, 0.5, 1.1)
	var intEvery: int = 2 if objSite.fltTop < 60.0 else 3
	for intE: int in range(pckTier.size()):
		var vc2A: Vector2 = pckTier[intE]
		var vc2D: Vector2 = pckTier[(intE + 1) % pckTier.size()] - vc2A
		var fltLen: float = vc2D.length()
		if fltLen < 3.0:
			continue
		var vc2U: Vector2 = vc2D / fltLen
		var vc2Out: Vector2 = Vector2(vc2U.y, -vc2U.x)
		var bolFront: bool = vc2Out.dot(objSite.vc2Out) > 0.7
		# None at the sides of the lowest tier, where the neighbours stand close.
		if intTier == 0 and not bolFront:
			continue
		var intColumns: int = maxi(1, roundi(fltLen / fltColumn))
		# Away from the street only at the corners, but for towers, which are seen from all round.
		var intStep: int = intEvery if bolFront or objSite.fltTop >= 45.0 else intColumns
		for intC: int in range(0, intColumns + 1, intStep):
			var fltX: float = clampf(fltLen * float(intC) / float(intColumns), fltWide * 0.5, fltLen - fltWide * 0.5)
			var vc2At: Vector2 = vc2A + vc2U * fltX
			if intTier == 0 and absf((vc2At - objSite.vc2A).dot(objSite.vc2Along) - objSite.fltDoor) < (3.2 if objSite.fltTop >= 60.0 else 1.9) + fltWide:
				continue
			var fltRoll: float = objSite.roll(200 + intTier * 60 + intE * 12 + intC)
			var fltTop: float = fltY1 + 0.6
			if bolRuin and fltRoll < 0.35:
				fltTop = lerpf(fltY0, fltY1, 0.45 + fltRoll)
			var fltKnee: float = minf(lerpf(fltY0, fltY1, 0.45), fltTop)
			PMesh._stone(objSite, objBig)
			if fltTop - fltY0 > 7.0:
				PMesh._fin(objBig, vc2At, vc2U, vc2Out, fltWide, fltWide * 1.1, fltY0, fltKnee, colStone)
				PMesh._fin(objBig, vc2At, vc2U, vc2Out, fltWide * 0.8, fltWide * 0.7, fltKnee, fltTop, colStone)
			else:
				PMesh._fin(objBig, vc2At, vc2U, vc2Out, fltWide * 0.8, fltWide * 0.7, fltY0, fltTop, colStone)
			if fltTop < fltY1:
				continue
			var vc3Foot: Vector3 = Vector3(vc2At.x + vc2Out.x * fltWide * 0.35, fltTop, vc2At.y + vc2Out.y * fltWide * 0.35)
			var fltPin: float = fltWide * (4.6 if not bolRuin else 2.0 + 2.6 * fltRoll)
			_spire(objBig, vc3Foot, fltWide * 0.62, fltPin, 4, colStone)
			if not bolRuin and bolFront and fltKnee - fltY0 > 3.0:
				# A sliver of light down its face.
				PMesh._light(objSite, objBig, intC)
				PMesh._panel(objBig, vc2At + vc2Out * fltWide * 0.7, vc2U, vc2Out, -0.05, 0.05, fltKnee + 0.4, fltY1 - 0.4, 0.05, objSite.colLight)


## The top of a ruined tier's walls: jagged, open to the sky.
static func _broken_wall(objSite: CityPeopleMesh.Site, pckTier: PackedVector2Array, fltY: float, fltHigh: float, intTier: int) -> void:
	var objBig: CityMeshBuilder = objSite.objTrim
	var pckIn: PackedVector2Array = PMesh._inset(pckTier, 0.45)
	if pckIn.size() != pckTier.size():
		return
	PMesh._stone(objSite, objBig)
	for intE: int in range(pckTier.size()):
		var intF: int = (intE + 1) % pckTier.size()
		var vc2D: Vector2 = pckTier[intF] - pckTier[intE]
		var intBits: int = clampi(roundi(vc2D.length() / maxf(1.7, fltHigh * 0.28)), 1, 9)
		var vc3Out: Vector3 = Vector3(vc2D.y, 0.0, -vc2D.x)
		for intB: int in range(intBits):
			var arrH: Array[float] = []
			for intK: int in range(2):
				# Tall at the corners, low and ragged between.
				var fltT: float = float(intB + intK) / float(intBits)
				var fltCorner: float = pow(absf(fltT * 2.0 - 1.0), 2.0)
				arrH.append(fltHigh * maxf(0.0, fltCorner * 0.75 + objSite.roll(400 + intTier * 97 + intE * 20 + intB + intK * (1 if intB < intBits - 1 else 0)) * 0.7 - 0.25))
			if arrH[0] + arrH[1] < 0.15:
				continue
			var fltT0: float = float(intB) / float(intBits)
			var fltT1: float = float(intB + 1) / float(intBits)
			var vc2A: Vector2 = pckTier[intE].lerp(pckTier[intF], fltT0)
			var vc2B: Vector2 = pckTier[intE].lerp(pckTier[intF], fltT1)
			var vc2Ai: Vector2 = pckIn[intE].lerp(pckIn[intF], fltT0)
			var vc2Bi: Vector2 = pckIn[intE].lerp(pckIn[intF], fltT1)
			var vc3At: Vector3 = Vector3(vc2A.x, fltY + arrH[0], vc2A.y)
			var vc3Bt: Vector3 = Vector3(vc2B.x, fltY + arrH[1], vc2B.y)
			var vc3Ait: Vector3 = Vector3(vc2Ai.x, fltY + arrH[0], vc2Ai.y)
			var vc3Bit: Vector3 = Vector3(vc2Bi.x, fltY + arrH[1], vc2Bi.y)
			objBig.quad_out(Vector3(vc2A.x, fltY, vc2A.y), Vector3(vc2B.x, fltY, vc2B.y), vc3Bt, vc3At, vc3Out, objSite.colWall)
			objBig.quad_out(Vector3(vc2Ai.x, fltY, vc2Ai.y), Vector3(vc2Bi.x, fltY, vc2Bi.y), vc3Bit, vc3Ait, -vc3Out, objSite.colWall.darkened(0.3))
			objBig.quad_out(vc3At, vc3Bt, vc3Bit, vc3Ait, Vector3.UP, objSite.colWall.darkened(0.15))
			for intK: int in range(2):
				if arrH[intK] < 0.05:
					continue
				var vc3P: Vector3 = vc3At if intK == 0 else vc3Bt
				var vc3Q: Vector3 = vc3Ait if intK == 0 else vc3Bit
				if (intB == 0 and intK == 0) or (intB == intBits - 1 and intK == 1):
					objBig.quad_out(Vector3(vc3P.x, fltY, vc3P.z), vc3P, vc3Q, Vector3(vc3Q.x, fltY, vc3Q.z), Vector3(vc2D.x, 0.0, vc2D.y) * (-1.0 if intK == 0 else 1.0),
						objSite.colWall)


## A sharp gable over the front with a rose window.
static func _gothic_front(objSite: CityPeopleMesh.Site, fltY: float, colStone: Color, bolRuin: bool) -> void:
	if objSite.fltFront < 6.0:
		return
	var objBig: CityMeshBuilder = objSite.objBig
	var objTrim: CityMeshBuilder = objSite.objTrim
	var fltHalf: float = clampf(objSite.fltFront * 0.2, 1.8, 5.5)
	var fltX: float = objSite.fltFront * 0.5
	var fltHigh: float = minf(fltHalf * 2.3, maxf(objSite.fltTop - fltY, 2.5))
	PMesh._stone(objSite, objBig)
	_gable(objSite, objBig, fltX, fltHalf, fltY, fltY + fltHigh, -clampf(objSite.fltDeep * 0.3, 1.0, 4.0), 0.3, objSite.colWall)
	# Copings up both slopes, with a point on top.
	for fltSide: float in [-1.0, 1.0]:
		var arrCope: Array[Vector3] = [objSite.at(fltX + fltSide * (fltHalf + 0.15), fltY - 0.2, 0.3), objSite.at(fltX, fltY + fltHigh + 0.15, 0.3)]
		if bolRuin and objSite.roll(240) < 0.6 and fltSide > 0.0:
			# The upper half of it has fallen.
			arrCope[1] = arrCope[0].lerp(arrCope[1], 0.45)
		_vine(objTrim, arrCope, 0.2, 0.2, 4, colStone)
	if not bolRuin:
		PMesh._metal(objSite, objTrim)
		_spire(objTrim, objSite.at(fltX, fltY + fltHigh, 0.25), 0.22, fltHalf * 0.7, 4, COL_METAL)
	var fltR: float = fltHalf * 0.42
	var fltMid: float = fltY + fltHigh * 0.3
	PMesh._stone(objSite, objTrim)
	objTrim.tube(objSite.at(fltX, fltMid, 0.2), objSite.at(fltX, fltMid, 0.48), fltR * 1.18, fltR * 1.18, 12, colStone)
	if bolRuin:
		objTrim.intPart = CityMeshBuilder.Part.PLAIN
		objTrim.tube(objSite.at(fltX, fltMid, 0.3), objSite.at(fltX, fltMid, 0.5), fltR, fltR, 12, COL_DARK)
	else:
		PMesh._light(objSite, objTrim, 6)
		objTrim.tube(objSite.at(fltX, fltMid, 0.3), objSite.at(fltX, fltMid, 0.5), fltR, fltR, 12, objSite.colLight * Color(1.0, 1.0, 1.0, 0.5))
	PMesh._struts(objSite, objTrim)
	for intI: int in range(4):
		if bolRuin and objSite.roll(250 + intI) < 0.4:
			continue
		PMesh._front_box(objSite, objTrim, Vector3(fltX, fltMid, 0.52), Vector3(fltR * 2.0, 0.09, 0.08), COL_METAL, PI * float(intI) / 4.0)


## The top: a great spire with smaller ones at the corners; steel thorns curling round it, or in a ruin
## most of them snapped off.
static func _gothic_crown(objSite: CityPeopleMesh.Site, pckTop: PackedVector2Array, fltY: float, colStone: Color, bolRuin: bool) -> void:
	var objBig: CityMeshBuilder = objSite.objBig
	var objTrim: CityMeshBuilder = objSite.objTrim
	var fltLeft: float = maxf(objSite.fltTop - fltY, 1.5) * (1.0 if objSite.fltOver <= 0.0 else 1.25)
	var fltR: float = clampf(sqrt(CityGeom.area(pckTop) / PI) * 0.5, 0.8, 7.0)
	var vc2C: Vector2 = CityGeom.centroid(pckTop)
	var vc3C: Vector3 = Vector3(vc2C.x, fltY, vc2C.y)
	PMesh._stone(objSite, objBig)
	if bolRuin:
		if objSite.roll(260) < 0.6:
			# Snapped off part of the way up, and hollow.
			var fltStub: float = fltLeft * lerpf(0.4, 0.65, objSite.roll(261))
			var vc3Lean: Vector3 = Vector3(objSite.roll(262) - 0.5, 0.0, objSite.roll(263) - 0.5) * fltStub * 0.16
			objBig.tube(vc3C, vc3C + Vector3(0.0, fltStub, 0.0) + vc3Lean, fltR, fltR * 0.5, 8, colStone, false)
			objBig.intPart = CityMeshBuilder.Part.PLAIN
			objBig.tube(vc3C + Vector3(0.0, fltStub * 0.9, 0.0) + vc3Lean * 0.9, vc3C + Vector3(0.0, fltStub + 0.02, 0.0) + vc3Lean, fltR * 0.49, fltR * 0.49, 8, COL_DARK)
			PMesh._stone(objSite, objBig)
			for intI: int in range(3):
				var fltA: float = TAU * (float(intI) + objSite.roll(264 + intI)) / 3.0
				_spire(objBig, vc3C + Vector3(0.0, fltStub - 0.2, 0.0) + vc3Lean + Vector3(cos(fltA), 0.0, sin(fltA)) * fltR * 0.36, fltR * 0.2, fltR * (0.5 + objSite.roll(267 + intI)), 4, colStone)
		else:
			_spire(objBig, vc3C, fltR, fltLeft, 8, colStone)
	else:
		objBig.tube(vc3C, vc3C + Vector3(0.0, fltLeft * 0.2, 0.0), fltR, fltR * 0.92, 8, colStone, false)
		PMesh._light(objSite, objBig, 7)
		objBig.tube(vc3C + Vector3(0.0, fltLeft * 0.08, 0.0), vc3C + Vector3(0.0, fltLeft * 0.12, 0.0), fltR * 1.03, fltR * 1.03, 8, objSite.colLight, false)
		PMesh._stone(objSite, objBig)
		objBig.tube(vc3C + Vector3(0.0, fltLeft * 0.2, 0.0), vc3C + Vector3(0.0, fltLeft * 0.24, 0.0), fltR * 1.15, fltR, 8, colStone)
		_spire(objBig, vc3C + Vector3(0.0, fltLeft * 0.24, 0.0), fltR, fltLeft * 0.76, 8, colStone.darkened(0.2))
	var pckCorner: PackedVector2Array = PMesh._inset(pckTop, fltR * 0.28)
	for intI: int in range(pckCorner.size()):
		var vc3P: Vector3 = Vector3(pckCorner[intI].x, fltY, pckCorner[intI].y)
		if bolRuin and objSite.roll(270 + intI) < 0.55:
			continue
		if pckCorner[intI].distance_to(vc2C) < fltR * 1.1:
			continue
		PMesh._stone(objSite, objTrim)
		objTrim.tube(vc3P, vc3P + Vector3(0.0, fltLeft * 0.14, 0.0), fltR * 0.27, fltR * 0.27, 4, colStone, false)
		_spire(objTrim, vc3P + Vector3(0.0, fltLeft * 0.14, 0.0), fltR * 0.32, fltLeft * 0.38, 4, colStone.darkened(0.2))
		if not bolRuin:
			# A thorn from the corner, leaning in over the great spire.
			PMesh._struts(objSite, objTrim)
			var vc3In: Vector3 = (vc3C - vc3P).normalized()
			var arrAt: Array[Vector3] = []
			for vc2T: Vector2 in [Vector2(-0.05, 0.0), Vector2(-0.3, 0.16), Vector2(-0.34, 0.34), Vector2(-0.12, 0.52), Vector2(0.35, 0.66)]:
				arrAt.append(vc3P + vc3In * vc2T.x * fltR * 1.4 + Vector3(0.0, vc2T.y * fltLeft, 0.0))
			_vine(objTrim, _smooth(arrAt, 2) if fltR > 2.5 else arrAt, fltR * 0.1, 0.02, 4, COL_METAL)


## Ribs of bone in pairs over the roof, along the lot's depth or its width, whichever is longer.
static func _ribs(objSite: CityPeopleMesh.Site, pckTop: PackedVector2Array, fltY: float) -> void:
	var vc2Long: Vector2 = objSite.vc2Along
	var vc2Wide: Vector2 = objSite.vc2Out
	var vc2SpanA: Vector2 = PMesh._span(pckTop, vc2Long)
	var vc2SpanB: Vector2 = PMesh._span(pckTop, vc2Wide)
	if vc2SpanB.y - vc2SpanB.x > vc2SpanA.y - vc2SpanA.x:
		vc2Long = objSite.vc2Out
		vc2Wide = objSite.vc2Along
	var vc2C: Vector2 = CityGeom.centroid(pckTop)
	var fltLong: float = PMesh._span(pckTop, vc2Long).y - vc2C.dot(vc2Long)
	var fltHalf: float = (PMesh._span(pckTop, vc2Wide).y - PMesh._span(pckTop, vc2Wide).x) * 0.42
	var fltHigh: float = minf(maxf(objSite.fltTop - fltY, 2.0), fltHalf * 1.5)
	var intPairs: int = clampi(roundi(fltLong * 2.0 / 2.6), 2, 4 if fltHalf < 6.0 else 6)
	objSite.objTrim.set_people(CityPeople.Kind.HUMAN)
	objSite.objTrim.intPart = CityMeshBuilder.Part.PLAIN
	for intI: int in range(intPairs):
		var fltAt: float = lerpf(-0.85, 0.85, float(intI) / float(maxi(intPairs - 1, 1))) * fltLong
		var fltSize: float = 1.0 - 0.3 * pow(fltAt / fltLong, 2.0)
		for fltSide: float in [-1.0, 1.0]:
			if objSite.roll(300 + intI * 2 + int(fltSide)) < 0.15:
				continue
			var arrAt: Array[Vector3] = []
			for vc2T: Vector2 in [Vector2(0.88, 0.0), Vector2(1.06, 0.3), Vector2(1.0, 0.62), Vector2(0.72, 0.88), Vector2(0.3, 1.0)]:
				var vc2P: Vector2 = vc2C + vc2Long * fltAt + vc2Wide * fltSide * vc2T.x * fltHalf * fltSize
				arrAt.append(Vector3(vc2P.x, fltY + vc2T.y * fltHigh * fltSize, vc2P.y))
			_vine(objSite.objTrim, _smooth(arrAt, 2) if fltHalf > 6.0 else arrAt, clampf(fltHalf * 0.075, 0.16, 0.6), 0.05, 4, COL_BONE)


## A pointed arch round the door.
static func _gothic_door(objSite: CityPeopleMesh.Site, colStone: Color, bolRuin: bool) -> void:
	var vc3Door: Vector3 = _doorway(objSite)
	for intI: int in range(3):
		var fltOut: float = 0.12 + 0.26 * float(intI)
		var fltPoint: float = minf(vc3Door.z + vc3Door.y * 1.1 + fltOut, FLT_GROUND - 0.12 + 0.2 * float(intI))
		var bolLight: bool = intI == 1
		if bolLight:
			PMesh._light(objSite, objSite.objFine, 1)
		else:
			PMesh._stone(objSite, objSite.objFine)
		for fltSide: float in [-1.0, 1.0]:
			if bolRuin and bolLight and fltSide > 0.0:
				continue
			var fltX: float = vc3Door.x + fltSide * (vc3Door.y + fltOut)
			var arrAt: Array[Vector3] = [objSite.at(fltX, Y_SLAB, 0.2), objSite.at(fltX, vc3Door.z * 0.72, 0.2),
				objSite.at(vc3Door.x + fltSide * (vc3Door.y + fltOut) * 0.72, lerpf(vc3Door.z * 0.72, fltPoint, 0.62), 0.2), objSite.at(vc3Door.x, fltPoint, 0.2)]
			_vine(objSite.objFine, arrAt, 0.05 if bolLight else 0.14, 0.05 if bolLight else 0.14, 4, objSite.colLight if bolLight else colStone)
