class_name CityPeopleMeshOthers
extends RefCounted
## The last of the peoples' buildings, for CityPeopleMesh (which sets each Site up, has the shared
## parts, and says what the rules are):
##
## - Trolls, stave churches: tarred plank walls on rough stone, steep shingle roofs one over another,
##   log posts, crossed prows on the gables.
## - Gnomes, steampunk Victorian: brick with sash windows, mansard roofs, chimneys with copper pots,
##   boilers and pipes, gear wheels, and a clock.
## - Mindflayers, Gaudi: no straight walls, balconies in waves, bone columns, a humped tile roof,
##   tentacles for chimneys; towers end in tall round spires.
## - The Dark order, deco crossed with ancient Egypt: pylons either side of the door, walls stepping
##   in under gold cornices, a winged disc, obelisks, a gold capstone.
## - Another dimension, deconstructivist: blocks broken apart and leaning, propped on long struts,
##   blades of metal through them.
## - The dragon tower (Lot.bolDragonTower), a corporation's: a great firelit hall near the top, with
##   a landing ledge, fires, and two horns over it.

const Style: Dictionary = CityBuildings.WindowStyle
const PMesh: GDScript = preload("res://game/world/city_people_mesh.gd")
const EMesh: GDScript = preload("res://game/world/city_people_mesh_elves.gd")
const Y_SLAB: float = 0.15
const FLT_GROUND: float = 4.4
const COL_METAL: Color = Color(0.4, 0.38, 0.36, 0.0)
const COL_DARK: Color = Color(0.03, 0.03, 0.035, 0.0)
## The dragon tower's plates, if it is nobody's in particular: dark bronze.
const COL_PLATE: Color = Color(0.2, 0.13, 0.08, 0.0)
const COL_ROUGH: Color = Color(0.2, 0.19, 0.18, 0.0)


# ---------------------------------------------------------------- parts

## A roof or battered wall all round between two outlines with the same corners: pckLow at fltY0,
## pckHigh at fltY1. False (and nothing built) if the outlines don't match.
static func _skirt(objOut: CityMeshBuilder, pckLow: PackedVector2Array, fltY0: float, pckHigh: PackedVector2Array, fltY1: float, colIn: Color) -> bool:
	if pckLow.size() < 3 or pckLow.size() != pckHigh.size():
		return false
	for intI: int in range(pckLow.size()):
		var intJ: int = (intI + 1) % pckLow.size()
		var vc2D: Vector2 = pckLow[intJ] - pckLow[intI]
		if vc2D.length_squared() < 0.0004:
			continue
		var vc2Out: Vector2 = Vector2(vc2D.y, -vc2D.x).normalized()
		var fltIn: float = vc2Out.dot(pckLow[intI] - pckHigh[intI])
		objOut.quad_out(Vector3(pckLow[intI].x, fltY0, pckLow[intI].y), Vector3(pckLow[intJ].x, fltY0, pckLow[intJ].y),
			Vector3(pckHigh[intJ].x, fltY1, pckHigh[intJ].y), Vector3(pckHigh[intI].x, fltY1, pckHigh[intI].y),
			Vector3(vc2Out.x * (fltY1 - fltY0), fltIn, vc2Out.y * (fltY1 - fltY0)), colIn)
	return true


## The underside of a roof that stands out past its walls: without it you see up through the gap.
static func _underside(objOut: CityMeshBuilder, pckEaves: PackedVector2Array, fltY: float, colIn: Color) -> void:
	for intI: int in range(1, pckEaves.size() - 1):
		objOut.tri_out(Vector3(pckEaves[0].x, fltY, pckEaves[0].y), Vector3(pckEaves[intI].x, fltY, pckEaves[intI].y),
			Vector3(pckEaves[intI + 1].x, fltY, pckEaves[intI + 1].y), Vector3.DOWN, colIn)


## A pointed roof: every edge of an outline up to one spot.
static func _peak(objOut: CityMeshBuilder, pckLow: PackedVector2Array, fltY0: float, vc3Tip: Vector3, colIn: Color) -> void:
	for intI: int in range(pckLow.size()):
		var vc2P: Vector2 = pckLow[intI]
		var vc2Q: Vector2 = pckLow[(intI + 1) % pckLow.size()]
		var vc3P: Vector3 = Vector3(vc2P.x, fltY0, vc2P.y)
		var vc3Q: Vector3 = Vector3(vc2Q.x, fltY0, vc2Q.y)
		var vc3N: Vector3 = (vc3Q - vc3P).cross(vc3Tip - vc3P)
		if vc3N.length_squared() < 0.0001:
			continue
		var vc2Out: Vector2 = Vector2(vc2Q.y - vc2P.y, vc2P.x - vc2Q.x)
		objOut.tri_out(vc3P, vc3Q, vc3Tip, vc3N * (1.0 if vc3N.x * vc2Out.x + vc3N.z * vc2Out.y >= 0.0 else -1.0), colIn)


## A wheel with teeth flat on the front, its middle at vc3At (along, up, out).
static func _gear(objSite: CityPeopleMesh.Site, objOut: CityMeshBuilder, vc3At: Vector3, fltR: float, intTeeth: int, fltTurn: float) -> void:
	PMesh._metal(objSite, objOut)
	objOut.tube(objSite.at(vc3At.x, vc3At.y, vc3At.z - 0.12), objSite.at(vc3At.x, vc3At.y, vc3At.z + 0.12), fltR * 0.86, fltR * 0.86, 12, COL_METAL)
	for intI: int in range(intTeeth):
		var fltA: float = TAU * float(intI) / float(intTeeth) + fltTurn
		PMesh._front_box(objSite, objOut, Vector3(vc3At.x + cos(fltA) * fltR * 0.92, vc3At.y + sin(fltA) * fltR * 0.92, vc3At.z), Vector3(fltR * 0.28, fltR * 0.24, 0.2), COL_METAL, fltA)
	PMesh._struts(objSite, objOut)
	objOut.tube(objSite.at(vc3At.x, vc3At.y, vc3At.z + 0.1), objSite.at(vc3At.x, vc3At.y, vc3At.z + 0.3), fltR * 0.2, fltR * 0.2, 8, COL_METAL)


# ---------------------------------------------------------------- trolls

static func troll(objSite: CityPeopleMesh.Site) -> void:
	var fltH: float = objSite.fltTop - Y_SLAB
	var objBig: CityMeshBuilder = objSite.objBig
	var colRoof: Color = Color(0.09, 0.075, 0.07, 0.0)
	var intTiers: int = 1 if fltH < 9.0 else (2 if fltH < 20.0 else clampi(roundi(fltH / 13.0), 3, 7))
	# The last roof runs to a point and takes a good share of the height.
	var fltPeak: float = clampf(fltH * (0.42 if intTiers < 3 else 0.2), 2.2, 24.0)
	var fltEach: float = (fltH - fltPeak) / float(intTiers)
	var fltStep: float = clampf(objSite.fltDeep * 0.55 / float(intTiers), 0.9, 3.4)
	var pckTier: PackedVector2Array = objSite.pckLot
	var fltY: float = Y_SLAB
	PMesh._stone(objSite, objBig)
	PMesh._slab(objBig, PMesh._inset(objSite.pckLot, -0.15), Y_SLAB, Y_SLAB + 0.8, COL_ROUGH, false)
	for intI: int in range(intTiers):
		var fltTo: float = Y_SLAB + fltEach * float(intI + 1)
		var pckNext: PackedVector2Array = PMesh._inset(pckTier, fltStep)
		var bolLast: bool = intI == intTiers - 1 or pckNext.size() != pckTier.size() or CityGeom.area(pckNext) < 16.0
		var fltRoof: float = minf(fltStep * 1.5, fltEach * 0.4)
		var fltWall: float = fltTo if bolLast else fltTo - fltRoof * 0.7
		PMesh._mass(objSite, pckTier, fltY, fltWall, objSite.colWall, Style.STAVE, true, Vector2.ZERO, CityMeshBuilder.Part.PLAIN)
		if intI == 0:
			objSite.fltStreetWall = fltWall - Y_SLAB
		_troll_posts(objSite, pckTier, maxf(fltY, Y_SLAB), fltWall, intI)
		PMesh._timber(objBig)
		# Eaves over the wall, sweeping up to the next tier; on the ground tier they keep off the neighbours.
		var pckEaves: PackedVector2Array = PMesh._inset(pckTier, -0.25 if intI == 0 else -0.8)
		if bolLast:
			var vc2C: Vector2 = CityGeom.centroid(pckTier)
			_troll_top(objSite, pckEaves, fltWall - 0.3, objSite.fltTop + (fltPeak * 0.35 if objSite.fltOver > 0.0 else 0.0), vc2C, colRoof)
			break
		_skirt(objBig, pckEaves, fltWall - 0.35, pckNext, fltTo + fltRoof * 0.3, colRoof)
		_underside(objBig, pckEaves, fltWall - 0.35, colRoof)
		PMesh._light(objSite, objBig, intI)
		PMesh._slab(objBig, PMesh._inset(pckTier, -0.05), fltWall - 0.75, fltWall - 0.6, objSite.colLight * Color(1.0, 1.0, 1.0, 0.5), false)
		pckTier = pckNext
		fltY = fltTo
	_troll_porch(objSite, colRoof)


## Log posts at the corners of a tier.
static func _troll_posts(objSite: CityPeopleMesh.Site, pckTier: PackedVector2Array, fltY0: float, fltY1: float, intTier: int) -> void:
	var objOut: CityMeshBuilder = objSite.objTrim
	PMesh._timber(objOut)
	for vc2P: Vector2 in pckTier:
		objOut.tube(Vector3(vc2P.x, fltY0, vc2P.y), Vector3(vc2P.x, fltY1, vc2P.y), 0.32, 0.26, 6, PMesh.COL_TIMBER, false)
	if intTier > 0 or objSite.fltFront < 8.0:
		return
	# Crossed braces along the front, over the door.
	var intBays: int = clampi(roundi(objSite.fltFront / 5.0), 2, 6)
	for intI: int in range(intBays):
		var fltX0: float = objSite.fltFront * float(intI) / float(intBays)
		var fltX1: float = objSite.fltFront * float(intI + 1) / float(intBays)
		if fltY1 - FLT_GROUND < 1.5:
			break
		var fltTo: float = minf(fltY1 - 0.3, FLT_GROUND + 3.0)
		CityBuildings._segment(objOut, objSite.at(fltX0, FLT_GROUND, 0.1), objSite.at(fltX1, fltTo, 0.1), 0.2, PMesh.COL_TIMBER)
		CityBuildings._segment(objOut, objSite.at(fltX1, FLT_GROUND, 0.1), objSite.at(fltX0, fltTo, 0.1), 0.2, PMesh.COL_TIMBER)


## The top roof: steep, up to a small turret with a spire and an iron point.
static func _troll_top(objSite: CityPeopleMesh.Site, pckEaves: PackedVector2Array, fltY: float, fltTop: float, vc2C: Vector2, colRoof: Color) -> void:
	var objBig: CityMeshBuilder = objSite.objBig
	var fltRise: float = fltTop - fltY
	var fltR: float = sqrt(CityGeom.area(pckEaves) / PI)
	var pckNeck: PackedVector2Array = PackedVector2Array()
	for vc2P: Vector2 in pckEaves:
		pckNeck.append(vc2C + (vc2P - vc2C) * 0.26)
	_skirt(objBig, pckEaves, fltY, pckNeck, fltY + fltRise * 0.46, colRoof)
	_underside(objBig, pckEaves, fltY, colRoof)
	PMesh._slab(objBig, pckNeck, fltY + fltRise * 0.44, fltY + fltRise * 0.58, PMesh.COL_TIMBER, false)
	var pckCap: PackedVector2Array = PackedVector2Array()
	for vc2P: Vector2 in pckEaves:
		pckCap.append(vc2C + (vc2P - vc2C) * 0.36)
	_peak(objBig, pckCap, fltY + fltRise * 0.55, Vector3(vc2C.x, fltTop, vc2C.y), colRoof)
	_underside(objBig, pckCap, fltY + fltRise * 0.55, colRoof)
	PMesh._light(objSite, objBig, 9)
	PMesh._slab(objBig, PMesh._inset(pckNeck, -0.04), fltY + fltRise * 0.49, fltY + fltRise * 0.53, objSite.colLight, false)
	PMesh._struts(objSite, objSite.objTrim)
	objSite.objTrim.tube(Vector3(vc2C.x, fltTop - 0.2, vc2C.y), Vector3(vc2C.x, fltTop + fltR * 0.3, vc2C.y), 0.09, 0.03, 4, COL_METAL, false)


## A gabled porch round the door with prows crossed over it, like a dragon ship's.
static func _troll_porch(objSite: CityPeopleMesh.Site, colRoof: Color) -> void:
	var objOut: CityMeshBuilder = objSite.objTrim
	var vc3Door: Vector3 = EMesh._doorway(objSite)
	var fltHalf: float = vc3Door.y + 1.0
	var fltEave: float = vc3Door.z + 0.25
	var fltHigh: float = fltEave + fltHalf * 1.5
	PMesh._timber(objOut)
	EMesh._gable(objSite, objOut, vc3Door.x, fltHalf, fltEave, fltHigh, -0.2, 1.1, colRoof)
	for fltSide: float in [-1.0, 1.0]:
		objOut.tube(objSite.at(vc3Door.x + fltSide * (fltHalf - 0.25), Y_SLAB, 0.9), objSite.at(vc3Door.x + fltSide * (fltHalf - 0.25), fltEave + 0.1, 0.9), 0.17, 0.14, 6, PMesh.COL_TIMBER, false)
		var arrProw: Array[Vector3] = []
		for vc2P: Vector2 in [Vector2(1.08, -0.12), Vector2(0.0, 1.0), Vector2(-0.4, 1.5), Vector2(-0.8, 1.62), Vector2(-0.95, 1.4)]:
			arrProw.append(objSite.at(vc3Door.x + fltSide * vc2P.x * fltHalf, lerpf(fltEave, fltHigh, vc2P.y), 1.15))
		EMesh._vine(objOut, arrProw, 0.17, 0.08, 4, PMesh.COL_TIMBER)
	PMesh._light(objSite, objOut, 4)
	PMesh._front_box(objSite, objOut, Vector3(vc3Door.x, fltEave + 0.55, 1.12), Vector3(0.4, 0.4, 0.12), objSite.colLight, PI * 0.25)


# ---------------------------------------------------------------- gnomes

static func gnome(objSite: CityPeopleMesh.Site) -> void:
	var fltH: float = objSite.fltTop - Y_SLAB
	var objBig: CityMeshBuilder = objSite.objBig
	var colStone: Color = Color(0.42, 0.36, 0.28, 0.0)
	var colSlate: Color = Color(0.12, 0.13, 0.15, 0.0)
	var arrUpTo: Array[float] = [0.74]
	if fltH >= 45.0:
		arrUpTo = [0.4, 0.66, 0.84]
	elif fltH >= 18.0:
		arrUpTo = [0.8]
	var pckTier: PackedVector2Array = objSite.pckLot
	var fltY: float = Y_SLAB
	var fltIn: float = clampf(objSite.fltDeep * 0.13, 0.6, 2.4)
	for intI: int in range(arrUpTo.size()):
		var fltTo: float = Y_SLAB + maxf(fltH * arrUpTo[intI], minf(FLT_GROUND + 0.2, fltH * 0.8))
		PMesh._mass(objSite, pckTier, fltY, fltTo, objSite.colWall, Style.SASH)
		PMesh._stone(objSite, objBig)
		PMesh._slab(objBig, PMesh._inset(pckTier, -0.22), fltTo - 0.5, fltTo + 0.1, colStone)
		if intI == 0:
			objSite.fltStreetWall = fltTo - Y_SLAB
			_gnome_bays(objSite, fltTo, colStone)
		# A mansard: steep slate all round, then flat, with a copper rail.
		var fltRise: float = clampf((objSite.fltTop - fltTo) * (0.8 if intI == arrUpTo.size() - 1 else 0.3), 0.8, 5.5)
		var pckTop: PackedVector2Array = PMesh._inset(pckTier, fltIn)
		if pckTop.size() != pckTier.size() or CityGeom.area(pckTop) < 9.0:
			fltY = fltTo
			break
		PMesh._stone(objSite, objBig)
		objBig.intPart = CityMeshBuilder.Part.ROOF
		_skirt(objBig, PMesh._inset(pckTier, 0.05), fltTo + 0.1, pckTop, fltTo + fltRise, colSlate)
		objBig.flat(pckTop, fltTo + fltRise, colSlate)
		PMesh._metal(objSite, objSite.objTrim)
		PMesh._slab(objSite.objTrim, PMesh._inset(pckTop, -0.08), fltTo + fltRise - 0.12, fltTo + fltRise + 0.12, COL_METAL, false)
		pckTier = pckTop
		fltY = fltTo + fltRise
	if fltH >= 45.0:
		_gnome_clock_tower(objSite, pckTier, fltY, colStone, colSlate)
	else:
		_gnome_gable(objSite, objSite.fltStreetWall + Y_SLAB, colStone)
	_gnome_works(objSite, pckTier, fltY)


## Iron and glass bays up the front, between the door and the ends.
static func _gnome_bays(objSite: CityPeopleMesh.Site, fltTop: float, colStone: Color) -> void:
	var fltY1: float = minf(fltTop - 0.9, Y_SLAB + FLT_GROUND + 16.0)
	if fltY1 - FLT_GROUND < 2.4 or objSite.fltFront < 10.0:
		return
	for fltShare: float in [0.2, 0.8]:
		var fltX: float = objSite.fltFront * fltShare
		var pckBay: PackedVector2Array = PackedVector2Array()
		for vc2P: Vector2 in [Vector2(-1.7, -0.2), Vector2(-1.1, 0.75), Vector2(1.1, 0.75), Vector2(1.7, -0.2)]:
			var vc3P: Vector3 = objSite.at(fltX + vc2P.x, 0.0, vc2P.y)
			pckBay.append(Vector2(vc3P.x, vc3P.z))
		pckBay = CityGeom.positive(pckBay)
		PMesh._mass(objSite, pckBay, Y_SLAB + FLT_GROUND, fltY1, colStone, Style.SASH, false)
		PMesh._metal(objSite, objSite.objTrim)
		PMesh._slab(objSite.objTrim, PMesh._inset(pckBay, -0.12), Y_SLAB + FLT_GROUND - 0.25, Y_SLAB + FLT_GROUND + 0.05, COL_METAL)
		var vc3Tip: Vector3 = objSite.at(fltX, fltY1 + 1.3, 0.0)
		_peak(objSite.objTrim, PMesh._inset(pckBay, -0.12), fltY1, vc3Tip, COL_METAL)


## A clock's face on the front of something: dial, hands and a rim.
static func _clock(objSite: CityPeopleMesh.Site, objOut: CityMeshBuilder, vc3Mid: Vector3, vc3Out: Vector3, fltR: float) -> void:
	PMesh._metal(objSite, objOut)
	objOut.tube(vc3Mid, vc3Mid + vc3Out * 0.2, fltR * 1.15, fltR * 1.15, 12, COL_METAL)
	PMesh._light(objSite, objOut, 8)
	objOut.tube(vc3Mid, vc3Mid + vc3Out * 0.25, fltR, fltR, 12, Color(1.0, 0.86, 0.55, 0.9))
	PMesh._struts(objSite, objOut)
	var vc3Side: Vector3 = Vector3.UP.cross(vc3Out)
	for vc2Hand: Vector2 in [Vector2(objSite.roll(80) * TAU, 0.82), Vector2(objSite.roll(81) * TAU, 0.55)]:
		var vc3Way: Vector3 = vc3Side * sin(vc2Hand.x) + Vector3.UP * cos(vc2Hand.x)
		CityBuildings._segment(objOut, vc3Mid + vc3Out * 0.3, vc3Mid + vc3Out * 0.3 + vc3Way * fltR * vc2Hand.y, fltR * 0.09, COL_DARK)


## A stepped gable with a clock or a gear in it.
static func _gnome_gable(objSite: CityPeopleMesh.Site, fltY: float, colStone: Color) -> void:
	var fltHalf: float = clampf(objSite.fltFront * 0.2, 1.6, 4.0)
	if objSite.fltFront < 6.0:
		return
	var fltHigh: float = clampf(objSite.fltTop - fltY + 0.8, 2.2, fltHalf * 1.7)
	var fltX: float = objSite.fltFront * 0.5
	PMesh._stone(objSite, objSite.objBig)
	objSite.objBig.intPart = CityMeshBuilder.Part.WALL
	EMesh._gable(objSite, objSite.objBig, fltX, fltHalf, fltY, fltY + fltHigh, -clampf(objSite.fltDeep * 0.3, 1.0, 3.0), 0.15, objSite.colWall)
	PMesh._stone(objSite, objSite.objTrim)
	for fltSide: float in [-1.0, 1.0]:
		var arrCope: Array[Vector3] = [objSite.at(fltX + fltSide * (fltHalf + 0.1), fltY - 0.1, 0.15), objSite.at(fltX, fltY + fltHigh + 0.1, 0.15)]
		EMesh._vine(objSite.objTrim, arrCope, 0.18, 0.18, 4, colStone)
	if objSite.roll(82) < 0.5:
		_clock(objSite, objSite.objTrim, objSite.at(fltX, fltY + fltHigh * 0.36, 0.1), Vector3(objSite.vc2Out.x, 0.0, objSite.vc2Out.y), fltHalf * 0.36)
	else:
		_gear(objSite, objSite.objTrim, Vector3(fltX, fltY + fltHigh * 0.36, 0.3), fltHalf * 0.42, 10, objSite.roll(83))


## A tower's clock house: a square brick turret with a face each way and a pointed slate roof.
static func _gnome_clock_tower(objSite: CityPeopleMesh.Site, pckTop: PackedVector2Array, fltY: float, colStone: Color, colSlate: Color) -> void:
	var objBig: CityMeshBuilder = objSite.objBig
	var vc2C: Vector2 = CityGeom.centroid(pckTop)
	var fltHalf: float = clampf(sqrt(CityGeom.area(pckTop)) * 0.32, 2.0, 7.0)
	var vc2X: Vector2 = objSite.vc2Along * fltHalf
	var vc2Z: Vector2 = objSite.vc2Out * fltHalf
	var pckHouse: PackedVector2Array = CityGeom.positive(PackedVector2Array([vc2C - vc2X - vc2Z, vc2C + vc2X - vc2Z, vc2C + vc2X + vc2Z, vc2C - vc2X + vc2Z]))
	var fltTall: float = maxf((objSite.fltTop - fltY) * 0.75, fltHalf * 2.3)
	PMesh._mass(objSite, pckHouse, fltY, fltY + fltTall, objSite.colWall, Style.NONE)
	PMesh._stone(objSite, objBig)
	PMesh._slab(objBig, PMesh._inset(pckHouse, -0.4), fltY + fltTall - 0.6, fltY + fltTall + 0.3, colStone)
	objBig.intPart = CityMeshBuilder.Part.ROOF
	_peak(objBig, PMesh._inset(pckHouse, -0.3), fltY + fltTall + 0.3, Vector3(vc2C.x, fltY + fltTall + fltHalf * (3.0 if objSite.fltOver > 0.0 else 1.0), vc2C.y), colSlate)
	for vc2Way: Vector2 in [objSite.vc2Out, -objSite.vc2Out, objSite.vc2Along, -objSite.vc2Along]:
		var vc2F: Vector2 = vc2C + vc2Way * fltHalf
		_clock(objSite, objBig, Vector3(vc2F.x, fltY + fltTall - fltHalf * 1.1, vc2F.y), Vector3(vc2Way.x, 0.0, vc2Way.y), fltHalf * 0.7)


## Chimneys with copper pots, a boiler, a pipe down the front and a pair of gears by the door.
static func _gnome_works(objSite: CityPeopleMesh.Site, pckRoof: PackedVector2Array, fltY: float) -> void:
	var objOut: CityMeshBuilder = objSite.objTrim
	var fltSize: float = clampf(objSite.fltDeep / 9.0, 0.6, 1.3)
	for intI: int in range(2):
		var varSpot: Variant = CityBuildings._roof_spot(pckRoof, objSite.intSeed, 830 + intI, 1.0)
		if varSpot == null or objSite.fltTop >= 60.0:
			continue
		var vc2P: Vector2 = varSpot
		var fltTall: float = (2.2 + 1.6 * objSite.roll(84 + intI)) * fltSize if objSite.fltOver > 0.0 else 1.0
		PMesh._stone(objSite, objOut)
		objOut.intPart = CityMeshBuilder.Part.WALL
		objOut.box(Vector3(vc2P.x, fltY + fltTall * 0.5, vc2P.y), Vector3(objSite.vc2Along.x, 0.0, objSite.vc2Along.y) * 0.8 * fltSize, Vector3(0.0, fltTall * 0.5, 0.0),
			Vector3(objSite.vc2Out.x, 0.0, objSite.vc2Out.y) * 0.45 * fltSize, objSite.colWall)
		PMesh._metal(objSite, objOut)
		for fltSide: float in [-0.4, 0.4]:
			var vc3Pot: Vector3 = Vector3(vc2P.x + objSite.vc2Along.x * fltSide * fltSize, fltY + fltTall, vc2P.y + objSite.vc2Along.y * fltSide * fltSize)
			objOut.tube(vc3Pot, vc3Pot + Vector3(0.0, 0.9 * fltSize, 0.0), 0.2 * fltSize, 0.27 * fltSize, 6, COL_METAL)
	var fltW: float = objSite.fltFront
	if fltW < 8.0:
		return
	# The pipe: up from a boiler on the pavement side, along, and into the wall.
	var fltX: float = fltW - 0.8 if objSite.fltDoor < fltW * 0.5 else 0.8
	var fltIn: float = -1.0 if objSite.fltDoor < fltW * 0.5 else 1.0
	var fltHigh: float = minf(objSite.fltStreetWall - 0.8, 11.0)
	PMesh._metal(objSite, objSite.objFine)
	objSite.objFine.tube(objSite.at(fltX, Y_SLAB, 0.45), objSite.at(fltX, Y_SLAB + 2.0, 0.45), 0.42, 0.42, 10, COL_METAL, false)
	objSite.objFine.tube(objSite.at(fltX, Y_SLAB + 2.0, 0.45), objSite.at(fltX, Y_SLAB + 2.4, 0.45), 0.42, 0.14, 10, COL_METAL, false)
	var arrPipe: Array[Vector3] = [objSite.at(fltX, Y_SLAB + 2.3, 0.45), objSite.at(fltX, fltHigh - 0.5, 0.45), objSite.at(fltX + fltIn * 0.5, fltHigh, 0.45),
		objSite.at(fltX + fltIn * 2.4, fltHigh, 0.45), objSite.at(fltX + fltIn * 2.8, fltHigh, 0.0)]
	EMesh._vine(objSite.objFine, arrPipe, 0.14, 0.14, 6, COL_METAL)
	_gear(objSite, objSite.objFine, Vector3(fltX + fltIn * 1.9, 2.6, 0.2), 0.8, 9, 0.0)
	_gear(objSite, objSite.objFine, Vector3(fltX + fltIn * 3.05, 3.35, 0.2), 0.55, 7, 0.3)


# ---------------------------------------------------------------- mindflayers

static func mindflayer(objSite: CityPeopleMesh.Site) -> void:
	var fltH: float = objSite.fltTop - Y_SLAB
	var objBig: CityMeshBuilder = objSite.objBig
	var fltY0: float = Y_SLAB + FLT_GROUND
	var bolTower: bool = fltH >= 45.0
	var colLight: Color = objSite.colWall.lightened(0.25)
	PMesh._mass(objSite, objSite.pckLot, Y_SLAB, minf(fltY0, objSite.fltTop - 0.6), objSite.colWall, Style.POD)
	var fltBody: float = Y_SLAB + fltH * (0.55 if bolTower else 0.8)
	var pckBody: PackedVector2Array = _wide_round(objSite, 0.9)
	objSite.fltStreetWall = FLT_GROUND
	if pckBody.size() < 3 or fltBody - fltY0 < 1.5:
		fltBody = fltY0
		pckBody = objSite.pckLot
	else:
		# Balconies in waves: each floor's lip swells and shrinks against the one below.
		var intFloors: int = clampi(roundi((fltBody - fltY0) / (4.0 if not bolTower else 8.0)), 1, 9)
		var fltEach: float = (fltBody - fltY0) / float(intFloors)
		PMesh._mass(objSite, pckBody, fltY0, fltBody, objSite.colWall, Style.POD)
		objSite.fltStreetWall = fltBody - Y_SLAB
		for intI: int in range(intFloors + 1):
			var fltY: float = fltY0 + fltEach * float(intI)
			var pckLip: PackedVector2Array = PMesh._inset(pckBody, -0.35 - 0.45 * (0.5 + 0.5 * sin(float(intI) * 1.9 + objSite.fltSeed * 6.0)))
			# From afar a low building needs only the lip under its roof.
			var objLip: CityMeshBuilder = objBig if intI == intFloors else objSite.objTrim
			PMesh._stone(objSite, objLip)
			PMesh._slab(objLip, pckLip, fltY - 0.35, fltY + 0.3, colLight)
	if bolTower:
		_mindflayer_spires(objSite, pckBody, fltBody, colLight)
	else:
		_mindflayer_hump(objSite, pckBody, fltBody, colLight)
	_mindflayer_front(objSite, fltY0, colLight)


## The lot's outline with its corners rounded right off, standing back fltBy metres.
static func _wide_round(objSite: CityPeopleMesh.Site, fltBy: float) -> PackedVector2Array:
	var pckIn: PackedVector2Array = PMesh._inset(objSite.pckLot, fltBy)
	return EMesh._round(pckIn, clampf(objSite.fltDeep * 0.8, 1.5, 9.0), 3 if objSite.fltTop >= CityBlockout.FLT_TALL else 2) if pckIn.size() >= 3 else pckIn


## A roof like an animal's back in bright tile, with an eye in it and tentacles for chimneys.
static func _mindflayer_hump(objSite: CityPeopleMesh.Site, pckBody: PackedVector2Array, fltY: float, colLight: Color) -> void:
	var objBig: CityMeshBuilder = objSite.objBig
	var fltRise: float = objSite.fltTop - fltY
	PMesh._metal(objSite, objBig)
	# From the wall's own top edge, so there is no gap to see up into from the street.
	var pckLow: PackedVector2Array = CityGeom.positive(pckBody)
	var vc2C: Vector2 = CityGeom.centroid(pckBody)
	var arrShape: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.84, 0.55), Vector2(0.45, 0.9)]
	var pckWas: PackedVector2Array = pckLow
	for intI: int in range(1, arrShape.size()):
		var pckNow: PackedVector2Array = PackedVector2Array()
		for vc2P: Vector2 in pckLow:
			pckNow.append(vc2C + (vc2P - vc2C) * arrShape[intI].x)
		_skirt(objBig, pckWas, fltY if intI == 1 else fltY + 0.3 + fltRise * arrShape[intI - 1].y, pckNow, fltY + 0.3 + fltRise * arrShape[intI].y, COL_METAL)
		pckWas = pckNow
	_peak(objBig, pckWas, fltY + 0.3 + fltRise * 0.9, Vector3(vc2C.x, fltY + 0.3 + fltRise, vc2C.y), COL_METAL)
	_tentacles(objSite, objSite.objTrim, pckBody, fltY + fltRise * 0.4, clampf(fltRise * 1.4 + 1.5, 2.5, 7.0) if objSite.fltOver > 0.0 else fltRise * 0.6, 4 if objSite.fltTop >= CityBlockout.FLT_TALL else 2)
	# The eye, looking down on the street.
	var fltR: float = clampf(objSite.fltFront * 0.09, 0.6, 1.8)
	_eye(objSite, objSite.objTrim, objSite.at(objSite.fltFront * 0.5, fltY + 0.3 + fltR * 0.7, -0.5), fltR, colLight)


static func _eye(objSite: CityPeopleMesh.Site, objOut: CityMeshBuilder, vc3Mid: Vector3, fltR: float, colLid: Color) -> void:
	var vc3Out: Vector3 = Vector3(objSite.vc2Out.x, 0.0, objSite.vc2Out.y)
	PMesh._stone(objSite, objOut)
	objOut.tube(vc3Mid - vc3Out * fltR, vc3Mid + vc3Out * 0.35, fltR * 1.1, fltR * 1.3, 10, colLid)
	PMesh._light(objSite, objOut, 6)
	objOut.tube(vc3Mid, vc3Mid + vc3Out * 0.45, fltR, fltR * 0.9, 10, objSite.colLight * Color(1.0, 1.0, 1.0, 0.5))
	objOut.set_people(CityPeople.Kind.HUMAN)
	objOut.intPart = CityMeshBuilder.Part.PLAIN
	PMesh._front_box(objSite, objOut, Vector3((vc3Mid - objSite.at(0.0, 0.0, 0.0)).dot(Vector3(objSite.vc2Along.x, 0.0, objSite.vc2Along.y)), vc3Mid.y, (vc3Mid - objSite.at(0.0, 0.0, 0.0)).dot(vc3Out) + 0.47),
		Vector3(fltR * 0.28, fltR * 1.4, 0.06), COL_DARK)


## Tentacles up from the corners of a roof, each curling its own way.
static func _tentacles(objSite: CityPeopleMesh.Site, objOut: CityMeshBuilder, pckRoof: PackedVector2Array, fltY: float, fltLong: float, intCount: int) -> void:
	var vc2C: Vector2 = CityGeom.centroid(pckRoof)
	PMesh._struts(objSite, objOut)
	for intI: int in range(intCount):
		@warning_ignore("integer_division")
		var vc2P: Vector2 = pckRoof[(intI * pckRoof.size() / intCount + 1) % pckRoof.size()].lerp(vc2C, 0.3)
		var vc2Away: Vector2 = (vc2P - vc2C).normalized()
		var vc3A: Vector3 = Vector3(vc2Away.x, 0.0, vc2Away.y)
		var vc3B: Vector3 = Vector3(-vc2Away.y, 0.0, vc2Away.x) * (1.0 if objSite.roll(90 + intI) < 0.5 else -1.0)
		var fltSize: float = fltLong * lerpf(0.7, 1.1, objSite.roll(94 + intI))
		var arrAt: Array[Vector3] = []
		for vc3T: Vector3 in [Vector3(0.0, 0.0, 0.0), Vector3(0.14, 0.32, 0.05), Vector3(0.06, 0.62, 0.2), Vector3(0.12, 0.86, 0.12), Vector3(0.3, 0.98, 0.02), Vector3(0.42, 0.86, 0.06), Vector3(0.34, 0.76, 0.1)]:
			arrAt.append(Vector3(vc2P.x, fltY, vc2P.y) + (vc3A * vc3T.x + Vector3.UP * vc3T.y + vc3B * vc3T.z) * fltSize)
		EMesh._vine(objOut, EMesh._smooth(arrAt, 2), fltSize * 0.075, fltSize * 0.015, 4 if objSite.fltTop >= CityBlockout.FLT_TALL else 3, COL_METAL)


## A tower's top: a cluster of tall round spires, thick low down, with lit balls on their points.
static func _mindflayer_spires(objSite: CityPeopleMesh.Site, pckBody: PackedVector2Array, fltY: float, colLight: Color) -> void:
	var objBig: CityMeshBuilder = objSite.objBig
	var vc2C: Vector2 = CityGeom.centroid(pckBody)
	var fltR: float = sqrt(CityGeom.area(pckBody) / PI)
	var fltLeft: float = objSite.fltTop - fltY
	for intI: int in range(5):
		var fltA: float = TAU * (float(intI) + objSite.fltSeed) / 4.0
		var vc2P: Vector2 = vc2C if intI == 4 else vc2C + Vector2(cos(fltA), sin(fltA)) * fltR * 0.52
		var fltWide: float = fltR * (0.46 if intI == 4 else 0.34)
		var fltTall: float = fltLeft * (1.0 if intI == 4 else 0.6 + 0.24 * objSite.roll(100 + intI))
		var pckProfile: PackedVector2Array = PackedVector2Array()
		for vc2T: Vector2 in [Vector2(0.94, 0.0), Vector2(1.0, 0.25), Vector2(0.8, 0.55), Vector2(0.46, 0.8), Vector2(0.16, 0.95), Vector2(0.05, 1.0)]:
			pckProfile.append(Vector2(vc2T.x * fltWide, vc2T.y * fltTall))
		PMesh._stone(objSite, objBig)
		EMesh._lathe(objBig, Vector3(vc2P.x, fltY, vc2P.y), pckProfile, 10, objSite.colWall if intI % 2 == 0 else colLight)
		# Rings of light round it, and the ball.
		PMesh._light(objSite, objBig, 20 + intI)
		for vc2Ring: Vector2 in [Vector2(0.25, 1.02), Vector2(0.55, 0.82)]:
			objBig.tube(Vector3(vc2P.x, fltY + fltTall * vc2Ring.x, vc2P.y), Vector3(vc2P.x, fltY + fltTall * vc2Ring.x + 0.5, vc2P.y), fltWide * vc2Ring.y, fltWide * vc2Ring.y, 10,
				objSite.colLight * Color(1.0, 1.0, 1.0, 0.6), false)
		var fltBall: float = clampf(fltWide * 0.2, 0.4, 1.6)
		EMesh._lathe(objBig, Vector3(vc2P.x, fltY + fltTall - fltBall * 0.3, vc2P.y), PackedVector2Array([Vector2(0.0, 0.0), Vector2(fltBall, fltBall * 0.7), Vector2(fltBall, fltBall * 1.3), Vector2(0.0, fltBall * 2.0)]),
			6, objSite.colLight * Color(1.0, 1.0, 1.0, 0.6))
	_tentacles(objSite, objBig, pckBody, fltY, fltLeft * 0.4, 4)


## The street side: columns like bones along the ground floor, clear of the door.
static func _mindflayer_front(objSite: CityPeopleMesh.Site, fltY0: float, colLight: Color) -> void:
	var objOut: CityMeshBuilder = objSite.objFine
	var intCount: int = clampi(floori(objSite.fltFront / 3.6), 1, 8)
	PMesh._stone(objSite, objOut)
	for intI: int in range(intCount + 1):
		var fltX: float = lerpf(0.5, objSite.fltFront - 0.5, float(intI) / float(intCount))
		if absf(fltX - objSite.fltDoor) < EMesh._doorway(objSite).y + 0.8:
			continue
		var vc3Foot: Vector3 = objSite.at(fltX, Y_SLAB, 0.35)
		EMesh._lathe(objOut, vc3Foot, PackedVector2Array([Vector2(0.5, 0.0), Vector2(0.22, 1.0), Vector2(0.17, 2.4), Vector2(0.55, minf(fltY0 - 0.5, objSite.fltTop - 0.9))]), 4, colLight)


# ---------------------------------------------------------------- the Dark order

static func dark_order(objSite: CityPeopleMesh.Site) -> void:
	var fltH: float = objSite.fltTop - Y_SLAB
	var objBig: CityMeshBuilder = objSite.objBig
	var bolTower: bool = fltH >= 45.0
	var arrUpTo: Array[float] = [0.7, 0.92]
	if bolTower:
		arrUpTo = [0.22, 0.5, 0.72, 0.87]
	elif fltH >= 18.0:
		arrUpTo = [0.45, 0.72, 0.9]
	var fltStep: float = clampf(objSite.fltDeep * 0.15, 0.7, 4.5)
	var pckTier: PackedVector2Array = objSite.pckLot
	var fltY: float = Y_SLAB
	for intI: int in range(arrUpTo.size()):
		var fltTo: float = Y_SLAB + maxf(fltH * arrUpTo[intI], minf(FLT_GROUND + 0.2, fltH * 0.8))
		if intI > 0:
			var pckNext: PackedVector2Array = PMesh._inset(pckTier, fltStep)
			if pckNext.size() < 3 or CityGeom.area(pckNext) < 14.0 or fltTo - fltY < 0.6:
				break
			pckTier = pckNext
		else:
			objSite.fltStreetWall = fltTo - Y_SLAB
		PMesh._mass(objSite, pckTier, fltY, fltTo, objSite.colWall, Style.TEMPLE)
		# The cornice: black stone flaring out, a gold edge on it.
		var pckLip: PackedVector2Array = PMesh._inset(pckTier, -0.3)
		PMesh._stone(objSite, objBig)
		_skirt(objBig, pckTier, fltTo - 0.8, pckLip, fltTo - 0.05, objSite.colWall.lightened(0.1))
		PMesh._metal(objSite, objBig)
		PMesh._slab(objBig, pckLip, fltTo - 0.05, fltTo + 0.25, COL_METAL)
		if intI > 0 or bolTower:
			_order_blades(objSite, pckTier, maxf(fltY, Y_SLAB + FLT_GROUND), fltTo - 0.8)
		fltY = fltTo
	# The capstone, gold, on a lit neck.
	var vc2C: Vector2 = CityGeom.centroid(pckTier)
	var pckCap: PackedVector2Array = PMesh._inset(pckTier, fltStep * 0.6)
	if pckCap.size() >= 3:
		PMesh._light(objSite, objBig, 1)
		PMesh._slab(objBig, PMesh._inset(pckCap, 0.3), fltY + 0.2, fltY + 0.7, objSite.colLight, false)
		PMesh._metal(objSite, objBig)
		_peak(objBig, pckCap, fltY + 0.65, Vector3(vc2C.x, objSite.fltTop + (fltH * 0.05 if objSite.fltOver > 0.0 else 0.0), vc2C.y), COL_METAL)
	_order_pylons(objSite)


## Gold uprights either side of each corner, and a crimson line down every other bay.
static func _order_blades(objSite: CityPeopleMesh.Site, pckTier: PackedVector2Array, fltY0: float, fltY1: float) -> void:
	if fltY1 - fltY0 < 1.0:
		return
	var objOut: CityMeshBuilder = objSite.objTrim
	var fltWide: float = 0.35 if objSite.fltTop < 60.0 else 0.8
	for intI: int in range(pckTier.size()):
		var vc2A: Vector2 = pckTier[intI]
		var vc2D: Vector2 = pckTier[(intI + 1) % pckTier.size()] - vc2A
		var fltLen: float = vc2D.length()
		if fltLen < 4.0:
			continue
		var vc2U: Vector2 = vc2D / fltLen
		var vc2Out: Vector2 = Vector2(vc2U.y, -vc2U.x)
		PMesh._metal(objSite, objOut)
		for fltX: float in [fltWide * 1.5, fltLen - fltWide * 1.5]:
			PMesh._fin(objOut, vc2A + vc2U * fltX, vc2U, vc2Out, fltWide, fltWide * 0.7, fltY0, fltY1, COL_METAL)
		if vc2Out.dot(objSite.vc2Out) > 0.7:
			PMesh._light(objSite, objOut, intI)
			PMesh._panel(objOut, vc2A, vc2U, vc2Out, fltLen * 0.5 - 0.08, fltLen * 0.5 + 0.08, fltY0, fltY1, 0.1, objSite.colLight)


## The way in: two battered pylons with a winged disc between, and an obelisk at each end.
static func _order_pylons(objSite: CityPeopleMesh.Site) -> void:
	var objBig: CityMeshBuilder = objSite.objBig
	var objOut: CityMeshBuilder = objSite.objTrim
	var vc3Door: Vector3 = EMesh._doorway(objSite)
	var fltTall: float = clampf(objSite.fltStreetWall + 1.6, 6.0, 17.0) if objSite.fltTop > 8.0 else objSite.fltTop
	var fltWide: float = clampf(objSite.fltFront * 0.16, 1.1, 3.6)
	var fltHigh: float = minf(fltTall - 1.0, vc3Door.z + 2.6)
	for fltSide: float in [-1.0, 1.0]:
		var fltMid: float = vc3Door.x + fltSide * (vc3Door.y + 0.5 + fltWide * 0.5)
		if fltMid - fltWide * 0.5 < 0.0 or fltMid + fltWide * 0.5 > objSite.fltFront:
			continue
		var pckLow: PackedVector2Array = PackedVector2Array()
		var pckHigh: PackedVector2Array = PackedVector2Array()
		for vc2P: Vector2 in [Vector2(-0.5, -0.3), Vector2(0.5, -0.3), Vector2(0.5, 0.95), Vector2(-0.5, 0.95)]:
			var vc3L: Vector3 = objSite.at(fltMid + vc2P.x * fltWide, 0.0, vc2P.y)
			var vc3H: Vector3 = objSite.at(fltMid + vc2P.x * fltWide * 0.78, 0.0, minf(vc2P.y, 0.55))
			pckLow.append(Vector2(vc3L.x, vc3L.z))
			pckHigh.append(Vector2(vc3H.x, vc3H.z))
		pckLow = CityGeom.positive(pckLow)
		pckHigh = CityGeom.positive(pckHigh)
		PMesh._stone(objSite, objBig)
		_skirt(objBig, pckLow, Y_SLAB, pckHigh, fltTall, objSite.colWall.lightened(0.06))
		PMesh._metal(objSite, objBig)
		PMesh._slab(objBig, PMesh._inset(pckHigh, -0.18), fltTall - 0.05, fltTall + 0.35, COL_METAL)
		PMesh._light(objSite, objOut, 3)
		PMesh._front_box(objSite, objOut, Vector3(fltMid, lerpf(Y_SLAB, fltTall, 0.55), 0.8), Vector3(0.16, fltTall * 0.5, 0.12), objSite.colLight)
		# The wing, in three feathers, each longer than the one below it.
		PMesh._metal(objSite, objOut)
		for intF: int in range(3):
			var fltLong: float = (vc3Door.y + 0.5) * (0.95 - 0.2 * float(intF)) + 0.6
			PMesh._front_box(objSite, objOut, Vector3(vc3Door.x + fltSide * (0.4 + fltLong * 0.5), fltHigh + 0.18 - 0.3 * float(intF), 1.0), Vector3(fltLong, 0.22, 0.12), COL_METAL, fltSide * 0.16)
	PMesh._light(objSite, objOut, 5)
	objOut.tube(objSite.at(vc3Door.x, fltHigh, 0.7), objSite.at(vc3Door.x, fltHigh, 1.15), 0.5, 0.5, 12, objSite.colLight * Color(1.0, 1.0, 1.0, 0.7))
	if objSite.fltFront < 15.0:
		return
	for fltX: float in [0.9, objSite.fltFront - 0.9]:
		if absf(fltX - vc3Door.x) < vc3Door.y + fltWide + 1.6:
			continue
		var fltUp: float = fltTall * 1.15
		PMesh._stone(objSite, objOut)
		objOut.tube(objSite.at(fltX, Y_SLAB, 0.5), objSite.at(fltX, fltUp, 0.5), 0.6, 0.38, 4, objSite.colWall.lightened(0.06), false)
		PMesh._metal(objSite, objOut)
		objOut.tube(objSite.at(fltX, fltUp, 0.5), objSite.at(fltX, fltUp + 0.9, 0.5), 0.38, 0.0, 4, COL_METAL, false)


# ---------------------------------------------------------------- another dimension

static func otherworld(objSite: CityPeopleMesh.Site) -> void:
	var fltH: float = objSite.fltTop - Y_SLAB
	var objBig: CityMeshBuilder = objSite.objBig
	var fltFoot: float = minf(Y_SLAB + FLT_GROUND, objSite.fltTop - 0.6)
	PMesh._mass(objSite, objSite.pckLot, Y_SLAB, fltFoot, objSite.colWall, Style.SHARD)
	objSite.fltStreetWall = fltFoot - Y_SLAB
	if fltH < 7.0:
		_otherworld_blades(objSite, fltFoot)
		return
	# Broken along the street into pieces, each cut again by height, and each leaning.
	var intPieces: int = 1 if objSite.fltFront < 9.0 else (2 if objSite.fltFront < 20.0 else 3)
	var intHigh: int = clampi(roundi(fltH / 26.0), 1, 4)
	var fltLast: float = 0.0
	for intP: int in range(intPieces):
		var fltTo: float = 1.0 if intP == intPieces - 1 else float(intP + 1) / float(intPieces) + (objSite.roll(110 + intP) - 0.5) * 0.18
		var pckPiece: PackedVector2Array = PMesh._between(objSite.pckLot, objSite.vc2Along, fltLast + (0.03 if intP > 0 else 0.0), fltTo)
		fltLast = fltTo
		if pckPiece.size() < 3:
			continue
		var fltTop: float = lerpf(fltFoot, objSite.fltTop, 1.0 if intP == objSite.intSeed % intPieces else 0.5 + 0.4 * objSite.roll(114 + intP))
		var fltEach: float = (fltTop - fltFoot) / float(intHigh)
		for intI: int in range(intHigh):
			var fltIn: float = objSite.fltDeep * (0.16 + 0.1 * float(intI % 2))
			var pckBlock: PackedVector2Array = PMesh._inset(pckPiece, fltIn)
			if pckBlock.size() < 3 or CityGeom.area(pckBlock) < 9.0:
				pckBlock = pckPiece
				fltIn = 0.0
			# It can lean as far as it stands back; its foot starts the other way over.
			var fltA: float = TAU * objSite.roll(120 + intP * 8 + intI)
			var vc2Lean: Vector2 = Vector2(cos(fltA), sin(fltA)) * minf(fltIn * 0.9, fltEach * 0.3)
			var fltGap: float = clampf(fltEach * 0.08, 0.3, 1.6)
			var fltY0: float = fltFoot + fltEach * float(intI)
			var colBlock: Color = objSite.colWall if (intP + intI) % 2 == 0 else objSite.colWall.darkened(0.45)
			PMesh._light(objSite, objBig, intP * 4 + intI)
			PMesh._slab(objBig, PMesh._inset(pckBlock, 0.4), fltY0, fltY0 + fltGap, objSite.colLight * Color(1.0, 1.0, 1.0, 0.45), false)
			PMesh._mass(objSite, Transform2D(0.0, -vc2Lean) * pckBlock, fltY0 + fltGap, fltY0 + fltEach, colBlock, Style.SHARD, false, vc2Lean * 2.0)
			objSite.objCol.prism(pckBlock, fltY0, fltY0 + fltEach, Color.WHITE, Color.WHITE, false, 0.0)
			# Its underside shows, being off the one below.
			PMesh._stone(objSite, objBig)
			PMesh._slab(objBig, Transform2D(0.0, -vc2Lean) * pckBlock, fltY0 + fltGap - 0.1, fltY0 + fltGap, colBlock)
	_otherworld_blades(objSite, fltFoot)


## Plates of metal driven through the building at a slant, and props from the street to the wall.
static func _otherworld_blades(objSite: CityPeopleMesh.Site, fltFoot: float) -> void:
	var objOut: CityMeshBuilder = objSite.objTrim
	var fltLong: float = clampf(objSite.fltTop * 0.5, 4.0, 34.0)
	var basWall: Basis = Basis(Vector3(objSite.vc2Along.x, 0.0, objSite.vc2Along.y), Vector3.UP, Vector3(objSite.vc2Out.x, 0.0, objSite.vc2Out.y))
	for intI: int in range(2):
		var fltX: float = objSite.fltFront * lerpf(0.2, 0.8, objSite.roll(150 + intI))
		var fltTurn: float = lerpf(0.3, 0.75, objSite.roll(152 + intI)) * (1.0 if intI == 0 else -1.0)
		var vc3Mid: Vector3 = objSite.at(fltX, minf(lerpf(fltFoot, objSite.fltTop, 0.55 + 0.25 * float(intI)), objSite.fltTop), -objSite.fltDeep * lerpf(0.15, 0.6, float(intI)))
		PMesh._metal(objSite, objOut)
		objOut.box_xf(Transform3D(basWall * Basis(Vector3.BACK, fltTurn) * Basis(Vector3.UP, 0.4), vc3Mid), Vector3(fltLong * 0.16, fltLong, 0.25), COL_METAL)
		PMesh._light(objSite, objOut, 40 + intI)
		objOut.box_xf(Transform3D(basWall * Basis(Vector3.BACK, fltTurn) * Basis(Vector3.UP, 0.4), vc3Mid), Vector3(0.14, fltLong * 1.01, 0.4), objSite.colLight)
	PMesh._struts(objSite, objOut)
	var fltHigh: float = minf(objSite.fltTop * 0.7, 26.0)
	if fltHigh < FLT_GROUND + 1.0:
		return
	for intI: int in range(3):
		var fltX: float = objSite.fltFront * (0.12 + 0.38 * float(intI))
		if absf(fltX - objSite.fltDoor) < 2.6:
			continue
		var fltLean: float = (objSite.roll(160 + intI) - 0.5) * objSite.fltFront * 0.5
		objOut.tube(objSite.at(fltX, Y_SLAB, 0.6), objSite.at(clampf(fltX + fltLean, 0.5, objSite.fltFront - 0.5), fltHigh * lerpf(0.7, 1.0, objSite.roll(163 + intI)), -objSite.fltDeep * 0.3),
			0.16, 0.16, 4, COL_METAL, false)


# ---------------------------------------------------------------- the dragon tower

## A corporation's tower for a dragon on the board: dark, plated, two shoulders, and near the top a
## hall open to the street with a ledge to land on.
static func dragon_tower(objSite: CityPeopleMesh.Site) -> void:
	var fltH: float = objSite.fltTop - Y_SLAB
	var objBig: CityMeshBuilder = objSite.objBig
	var colBody: Color = Color(0.07, 0.075, 0.09, 0.0)
	var colFire: Color = Color(1.0, 0.36, 0.06, 2.4)
	var fltHall: float = clampf(fltH * 0.13, 14.0, 30.0)
	var fltCrown: float = fltHall * 0.45
	var fltFloor: float = objSite.fltTop - fltHall - fltCrown
	PMesh._mass(objSite, objSite.pckLot, Y_SLAB, Y_SLAB + fltH * 0.12, colBody, Style.TOWER)
	objSite.fltStreetWall = fltH * 0.12
	PMesh._metal(objSite, objBig)
	PMesh._slab(objBig, PMesh._inset(objSite.pckLot, -0.2), Y_SLAB + fltH * 0.12 - 0.8, Y_SLAB + fltH * 0.12 + 0.4, COL_PLATE)
	var fltBack: float = clampf(objSite.fltDeep * 0.16, 1.2, 4.0)
	var pckBody: PackedVector2Array = PMesh._inset(objSite.pckLot, fltBack)
	PMesh._mass(objSite, pckBody, Y_SLAB + fltH * 0.12, fltFloor, colBody, Style.TOWER)
	# Shoulders: a slab up each side, one higher than the other, cut off at a slant.
	for intI: int in range(2):
		var pckSide: PackedVector2Array = PMesh._between(PMesh._inset(objSite.pckLot, 0.3), objSite.vc2Along, 0.0 if intI == 0 else 0.86, 0.14 if intI == 0 else 1.0)
		if pckSide.size() < 3:
			continue
		var fltTo: float = lerpf(Y_SLAB, fltFloor, 0.86 if intI == 0 else 0.68)
		PMesh._mass(objSite, pckSide, Y_SLAB + fltH * 0.12, fltTo, colBody.lightened(0.05), Style.NONE)
		PMesh._metal(objSite, objBig)
		var fltSide: float = 1.0 if intI == 0 else -1.0
		var vc2Dir: Vector2 = objSite.vc2Along * fltSide
		var vc2Span: Vector2 = PMesh._span(pckSide, vc2Dir)
		PMesh._wedge(objBig, pckSide, fltTo, fltTo + 0.3, vc2Dir, vc2Span.x, fltH * 0.05 / maxf(vc2Span.y - vc2Span.x, 1.0), COL_PLATE, COL_PLATE, CityMeshBuilder.Part.METAL)
	# Scales of plate up the front, thicker towards the top, with a line of light down the middle.
	PMesh._light(objSite, objBig, 1)
	var vc2Front: Vector2 = PMesh._span(pckBody, objSite.vc2Along)
	var fltWide: float = vc2Front.y - vc2Front.x
	var fltMid: float = (vc2Front.x + vc2Front.y) * 0.5 - objSite.vc2A.dot(objSite.vc2Along)
	PMesh._panel(objBig, objSite.vc2A - objSite.vc2Out * fltBack, objSite.vc2Along, objSite.vc2Out, fltMid - 0.4, fltMid + 0.4, Y_SLAB + fltH * 0.13, fltFloor - 3.0, 0.4, objSite.colLight)
	PMesh._metal(objSite, objBig)
	for intI: int in range(9):
		var fltT: float = float(intI) / 8.0
		var fltHalf: float = fltWide * lerpf(0.06, 0.26, fltT)
		var fltY: float = lerpf(fltH * 0.5, fltFloor - 5.0 - fltWide * 0.26, fltT)
		for fltSide: float in [-1.0, 1.0]:
			objBig.quad_out(objSite.at(fltMid + fltSide * 0.9, fltY, 1.2 - fltBack), objSite.at(fltMid + fltSide * (0.9 + fltHalf), fltY + fltHalf * 0.9, 0.35 - fltBack),
				objSite.at(fltMid + fltSide * (0.9 + fltHalf * 0.8), fltY + fltHalf * 0.9 + 3.2, 0.25 - fltBack), objSite.at(fltMid + fltSide * 0.9, fltY + 3.6, 0.35 - fltBack),
				Vector3(objSite.vc2Out.x, 0.2, objSite.vc2Out.y), COL_PLATE)
	_dragon_hall(objSite, pckBody, fltFloor, fltHall, fltBack, fltMid, fltWide, colBody, colFire)
	_dragon_crown(objSite, pckBody, fltFloor + fltHall, fltCrown, colBody)


## The hall: open to the front between two thick walls, fires in it, the ledge out over
## the street with landing lights.
static func _dragon_hall(objSite: CityPeopleMesh.Site, pckBody: PackedVector2Array, fltFloor: float, fltHall: float, fltBack: float, fltMid: float, fltWide: float,
		colBody: Color, colFire: Color) -> void:
	var objBig: CityMeshBuilder = objSite.objBig
	for intI: int in range(2):
		var pckWall: PackedVector2Array = PMesh._between(pckBody, objSite.vc2Along, 0.0 if intI == 0 else 0.84, 0.16 if intI == 0 else 1.0)
		PMesh._mass(objSite, pckWall, fltFloor, fltFloor + fltHall, colBody, Style.NONE)
	# The back wall, a glow in the depth of it.
	var pckRear: PackedVector2Array = PMesh._between(PMesh._between(pckBody, objSite.vc2Out, 0.0, 0.12), objSite.vc2Along, 0.15, 0.85)
	PMesh._mass(objSite, pckRear, fltFloor, fltFloor + fltHall, colBody, Style.NONE)
	if pckRear.size() >= 3:
		PMesh._light(objSite, objBig, 2)
		var pckGlow: PackedVector2Array = Transform2D(0.0, objSite.vc2Out * 0.3) * PMesh._between(pckRear, objSite.vc2Along, 0.08, 0.92)
		for intI: int in range(3):
			PMesh._slab(objBig, pckGlow, fltFloor + fltHall * (0.2 + 0.26 * float(intI)), fltFloor + fltHall * (0.23 + 0.26 * float(intI)), colFire * Color(1.0, 1.0, 1.0, 0.5), false)
		# Firelight on the hall's walls, brightest low down.
		objBig.set_people(CityPeople.Kind.HUMAN)
		objBig.intPart = CityMeshBuilder.Part.WALL
		# The clear floor between the walls, cut at the same lines as they are, drawn in a hand's breadth so
		# the two never share a plane.
		var pckLining: PackedVector2Array = PMesh._between(pckBody, objSite.vc2Along, 0.16, 0.84)
		var vc2Deep: Vector2 = PMesh._span(pckBody, objSite.vc2Out)
		var vc2Clear: Vector2 = PMesh._span(pckLining, objSite.vc2Out)
		pckLining = PMesh._inset(PMesh._between(pckLining, objSite.vc2Out, (lerpf(vc2Deep.x, vc2Deep.y, 0.12) - vc2Clear.x) / maxf(vc2Clear.y - vc2Clear.x, 0.1), 1.0), 0.12)
		for intI: int in range(4):
			var colGlow: Color = Color(0.5, 0.17, 0.05, 0.42 - 0.1 * float(intI))
			var fltY0: float = fltFloor + 0.5 + (fltHall - 0.7) * float(intI) / 4.0
			var fltY1: float = fltFloor + 0.5 + (fltHall - 0.7) * float(intI + 1) / 4.0
			for intE: int in range(pckLining.size()):
				var vc2P: Vector2 = pckLining[intE]
				var vc2D: Vector2 = pckLining[(intE + 1) % pckLining.size()] - vc2P
				var vc2In: Vector2 = Vector2(-vc2D.y, vc2D.x).normalized()
				# Not across the way in.
				if vc2In.dot(objSite.vc2Out) > -0.7:
					objBig.quad_out(Vector3(vc2P.x, fltY0, vc2P.y), Vector3(vc2P.x + vc2D.x, fltY0, vc2P.y + vc2D.y), Vector3(vc2P.x + vc2D.x, fltY1, vc2P.y + vc2D.y),
						Vector3(vc2P.x, fltY1, vc2P.y), Vector3(vc2In.x, 0.0, vc2In.y), colGlow)
	# Floor and ledge, and three claws under it.
	var fltOut: float = clampf(fltWide * 0.3, 5.0, 10.0)
	var fltHalf: float = fltWide * 0.3
	PMesh._metal(objSite, objBig)
	PMesh._slab(objBig, PMesh._inset(pckBody, -0.5), fltFloor - 0.6, fltFloor + 0.5, COL_PLATE)
	var pckLedge: PackedVector2Array = PackedVector2Array()
	for vc2P: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 0.45), Vector2(0.6, 1.0), Vector2(-0.6, 1.0), Vector2(-1.0, 0.45)]:
		var vc3P: Vector3 = objSite.at(fltMid + vc2P.x * fltHalf, 0.0, -fltBack + (vc2P.y * fltOut if vc2P.y > 0.0 else -1.0))
		pckLedge.append(Vector2(vc3P.x, vc3P.z))
	pckLedge = CityGeom.positive(pckLedge)
	PMesh._slab(objBig, pckLedge, fltFloor - 0.5, fltFloor + 0.7, COL_PLATE)
	objSite.objCol.prism(pckLedge, fltFloor - 0.5, fltFloor + 0.7, Color.WHITE, Color.WHITE, false, 0.0)
	PMesh._light(objSite, objBig, 3)
	PMesh._slab(objBig, PMesh._inset(pckLedge, -0.06), fltFloor + 0.1, fltFloor + 0.35, colFire, false)
	PMesh._struts(objSite, objBig)
	for fltSide: float in [-0.8, 0.0, 0.8]:
		var arrClaw: Array[Vector3] = [objSite.at(fltMid + fltSide * fltHalf, fltFloor - fltOut * 1.5, -fltBack), objSite.at(fltMid + fltSide * fltHalf, fltFloor - fltOut * 0.8, -fltBack + fltOut * 0.55),
			objSite.at(fltMid + fltSide * fltHalf, fltFloor - 0.6, -fltBack + fltOut * 0.85), objSite.at(fltMid + fltSide * fltHalf * 0.9, fltFloor + 1.8, -fltBack + fltOut * 1.05)]
		EMesh._vine(objBig, arrClaw, 0.75, 0.1, 6, COL_PLATE)
	# Fires in bowls either side of the way in.
	for fltSide: float in [-1.0, 1.0]:
		var vc3Bowl: Vector3 = objSite.at(fltMid + fltSide * fltHalf * 0.85, fltFloor + 0.6, -fltBack - 2.0)
		PMesh._metal(objSite, objBig)
		objBig.tube(vc3Bowl, vc3Bowl + Vector3(0.0, 2.4, 0.0), 0.7, 2.1, 8, COL_PLATE)
		PMesh._light(objSite, objBig, 5)
		objBig.tube(vc3Bowl + Vector3(0.0, 2.3, 0.0), vc3Bowl + Vector3(0.0, 7.0, 0.0), 1.7, 0.0, 6, colFire, false)


## Over the hall: a heavy lintel, the corporation's mark, and two horns.
static func _dragon_crown(objSite: CityPeopleMesh.Site, pckBody: PackedVector2Array, fltY: float, fltHigh: float, colBody: Color) -> void:
	var objBig: CityMeshBuilder = objSite.objBig
	PMesh._stone(objSite, objBig)
	PMesh._slab(objBig, pckBody, fltY - 0.1, fltY + 0.1, colBody)
	PMesh._mass(objSite, pckBody, fltY, fltY + fltHigh * 0.55, colBody, Style.NONE)
	var pckTop: PackedVector2Array = PMesh._inset(pckBody, objSite.fltDeep * 0.2)
	PMesh._metal(objSite, objBig)
	PMesh._slab(objBig, PMesh._inset(pckBody, -0.4), fltY + fltHigh * 0.5, fltY + fltHigh * 0.62, COL_PLATE)
	if pckTop.size() == pckBody.size():
		_skirt(objBig, pckBody, fltY + fltHigh * 0.62, pckTop, fltY + fltHigh, COL_PLATE)
		objBig.flat(pckTop, fltY + fltHigh, COL_PLATE)
	# The mark: a slit pupil in a ring.
	var vc2Span: Vector2 = PMesh._span(pckBody, objSite.vc2Along)
	var vc2C: Vector2 = CityGeom.centroid(pckBody)
	var fltFront: float = PMesh._span(pckBody, objSite.vc2Out).y - objSite.vc2A.dot(objSite.vc2Out)
	var fltX: float = (vc2Span.x + vc2Span.y) * 0.5 - objSite.vc2A.dot(objSite.vc2Along)
	var fltR: float = fltHigh * 0.24
	PMesh._light(objSite, objBig, 7)
	objBig.tube(objSite.at(fltX, fltY + fltHigh * 0.27, fltFront - 0.2), objSite.at(fltX, fltY + fltHigh * 0.27, fltFront + 0.4), fltR, fltR, 12, objSite.colLight * Color(1.0, 1.0, 1.0, 0.6))
	objBig.set_people(CityPeople.Kind.HUMAN)
	objBig.intPart = CityMeshBuilder.Part.PLAIN
	PMesh._front_box(objSite, objBig, Vector3(fltX, fltY + fltHigh * 0.27, fltFront + 0.42), Vector3(fltR * 0.3, fltR * 1.7, 0.1), COL_DARK)
	if objSite.fltOver <= 0.0:
		return
	PMesh._struts(objSite, objBig)
	for fltSide: float in [-1.0, 1.0]:
		var arrHorn: Array[Vector3] = []
		var fltW: float = (vc2Span.y - vc2Span.x) * 0.5
		var vc3Foot: Vector3 = Vector3(vc2C.x, fltY + fltHigh * 0.6, vc2C.y) + Vector3(objSite.vc2Along.x, 0.0, objSite.vc2Along.y) * fltSide * fltW * 0.72
		for vc3T: Vector3 in [Vector3(0.0, 0.0, 0.0), Vector3(0.28, 0.55, 0.0), Vector3(0.34, 1.1, -0.15), Vector3(0.16, 1.7, -0.3), Vector3(-0.12, 2.15, -0.35)]:
			arrHorn.append(vc3Foot + Vector3(objSite.vc2Along.x, 0.0, objSite.vc2Along.y) * fltSide * vc3T.x * fltHigh + Vector3(0.0, vc3T.y * fltHigh, 0.0)
				+ Vector3(objSite.vc2Out.x, 0.0, objSite.vc2Out.y) * vc3T.z * fltHigh)
		EMesh._vine(objBig, EMesh._smooth(arrHorn, 2), fltHigh * 0.17, 0.1, 6, COL_PLATE)
