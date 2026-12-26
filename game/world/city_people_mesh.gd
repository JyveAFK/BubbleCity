class_name CityPeopleMesh
extends RefCounted
## Buildings in their people's own shape (Jyve, 2026-12-25), on a worker thread like
## CityBuildings, which asks build() for each lot first and makes the ordinary building if the
## answer is no:
##
## - Dwarves, art deco: set back in steps, stone fins with brass caps up the front, a sunburst
##   over the parapet, a brass crown.
## - Orcs, brutalist: heavy concrete slabs with dark gaps between, blades and long slots, a blind
##   tower, red and checkerboard panels, tusks.
## - Goblins, dieselpunk: sawtooth workshops and piled up towers, with pipes, tanks, chimneys,
##   patched plates and a big fan.
## - The orc nightclub (Lot.bolNightclub, CityCommunities): a bunker with checks, a stave gable
##   with a troll's hand in it, tusks round the door and red neon.
## - Elves, high elves, dark elves and the undead: city_people_mesh_elves.gd.
## - Trolls, gnomes, mindflayers, the Dark order, those from another dimension, and the corporate
##   tower with a dragon's door at the top (Lot.bolDragonTower): city_people_mesh_others.gd.
##
## A building fills its lot to the ground, so its door, shop front and address stay as they are on
## any other (CityBuildings._door), and stays within the lot's height but for masts and chimneys
## (kept down near airports). Masses with windows and the parts that make the outline go in the
## lot's own surface (objBig), small ones in "details" (objFine, close up only). Every part says
## what it is made of (CityMeshBuilder.Part), for textures.
##
## To add a people: a function here, and a line in OWN and in build().

const OWN: Array[int] = [CityPeople.Kind.DWARF, CityPeople.Kind.ORC, CityPeople.Kind.GOBLIN,
	CityPeople.Kind.ELF, CityPeople.Kind.HIGH_ELF, CityPeople.Kind.DARK_ELF, CityPeople.Kind.UNDEAD,
	CityPeople.Kind.TROLL, CityPeople.Kind.GNOME, CityPeople.Kind.MINDFLAYER, CityPeople.Kind.DARK_ORDER, CityPeople.Kind.OTHERWORLD]
const Y_SLAB: float = 0.15
## The ground floor: doors, awnings and signs keep to it.
const FLT_GROUND: float = 4.4
## Lots whose ground falls more than this keep the ordinary building, which steps up the hill.
const FLT_MAX_FALL: float = 4.0
const COL_METAL: Color = Color(0.4, 0.38, 0.36, 0.0)
const COL_DARK: Color = Color(0.05, 0.05, 0.055, 0.0)
const COL_BONE: Color = Color(0.72, 0.66, 0.52, 0.02)
const COL_TIMBER: Color = Color(0.13, 0.08, 0.05, 0.0)
const COL_SHINGLE: Color = Color(0.09, 0.075, 0.07, 0.0)
const COL_CONCRETE: Color = Color(0.3, 0.29, 0.27, 0.0)
## How far under the top of an orc slab's brow its walls stop, metres.
const FLT_UNDER_BROW: float = 0.15
const COL_ORC_RED: Color = Color(0.72, 0.05, 0.03, 0.0)
const COL_ORC_PALE: Color = Color(0.82, 0.78, 0.68, 0.0)
const COL_CORPORATE: Color = Color(0.25, 0.75, 1.0, 3.0)
const COL_EMBER: Color = Color(1.0, 0.35, 0.08, 2.0)


## One building being made.
class Site:
	extends RefCounted
	var objBig: CityMeshBuilder
	var objFine: CityMeshBuilder
	## For middling parts that shape the building but are not missed from far off: objFine on low
	## buildings, there being so many of them, and objBig on tall ones, seen to the horizon.
	var objTrim: CityMeshBuilder
	var objCol: CityMeshBuilder
	## Its outline (CityGeom's winding), and about how deep it is from an edge to the middle.
	var pckLot: PackedVector2Array
	var fltDeep: float = 0.0
	## Its top, over the ground it stands on, metres, and how far masts and chimneys may pass it.
	var fltTop: float = 0.0
	var fltOver: float = 0.0
	## How high the walls stand at the lot's edge, over the pavement (Lot.fltStreetWall).
	var fltStreetWall: float = 0.0
	## The street front: from vc2A along vc2Along for fltFront, facing vc2Out.
	var vc2A: Vector2
	var vc2Along: Vector2
	var vc2Out: Vector2
	var fltFront: float = 0.0
	## Where the door is along it.
	var fltDoor: float = 0.0
	var colWall: Color
	var colLight: Color
	var intPeople: int = 0
	var fltLit: float = 0.5
	var fltSeed: float = 0.0
	var intSeed: int = 0

	func roll(intSalt: int) -> float:
		return CitySettings.rand01([intSeed, 800, intSalt])

	## A spot on the front: metres along it, up, and out from it.
	func at(fltX: float, fltY: float, fltZ: float) -> Vector3:
		var vc2P: Vector2 = vc2A + vc2Along * fltX + vc2Out * fltZ
		return Vector3(vc2P.x, fltY, vc2P.y)


## Builds the lot's building if it is one of these; false (and nothing built) if it isn't.
static func build(objData: CityCellData, objLot: CityCellData.Lot, colLot: Color, objBig: CityMeshBuilder, objFine: CityMeshBuilder,
		objCol: CityMeshBuilder, intSeed: int, fltSeed: float) -> bool:
	if (not OWN.has(objLot.intPeople) and not objLot.bolDragonTower) or objLot.fltHeight < 6.0 or CityGen.objLayout == null:
		return false
	if objLot.intType == CityCellData.LotType.KIOSK or objLot.intType == CityCellData.LotType.LANDMARK:
		return false
	if not objLot.bolNightclub and not objLot.bolDragonTower and objLot.intWalled < 0 and CitySettings.rand01([intSeed, 799]) >= CityGen.objLayout.resSettings.fltOwnShapes:
		return false
	var objSite: Site = site_for(objData, objLot, colLot, objBig, objFine, objCol, intSeed, fltSeed)
	if objSite == null:
		return false
	if objLot.bolNightclub:
		_nightclub(objSite)
	elif objLot.bolDragonTower:
		CityPeopleMeshOthers.dragon_tower(objSite)
	else:
		shape(objSite, objLot.intType == CityCellData.LotType.SHOP)
	finish(objSite, objData, objLot)
	return true


## A people's building on a Site that is set up (CityCrossingMesh stands them over the road too).
static func shape(objSite: Site, bolShop: bool = false) -> void:
	match objSite.intPeople:
		CityPeople.Kind.DWARF:
			_dwarf(objSite)
		CityPeople.Kind.ORC:
			_orc(objSite)
		CityPeople.Kind.GOBLIN:
			_goblin(objSite, bolShop)
		CityPeople.Kind.ELF:
			CityPeopleMeshElves.elf(objSite)
		CityPeople.Kind.HIGH_ELF:
			CityPeopleMeshElves.high_elf(objSite)
		CityPeople.Kind.DARK_ELF, CityPeople.Kind.UNDEAD:
			CityPeopleMeshElves.gothic(objSite, objSite.intPeople == CityPeople.Kind.UNDEAD)
		CityPeople.Kind.TROLL:
			CityPeopleMeshOthers.troll(objSite)
		CityPeople.Kind.GNOME:
			CityPeopleMeshOthers.gnome(objSite)
		CityPeople.Kind.MINDFLAYER:
			CityPeopleMeshOthers.mindflayer(objSite)
		CityPeople.Kind.DARK_ORDER:
			CityPeopleMeshOthers.dark_order(objSite)
		CityPeople.Kind.OTHERWORLD:
			CityPeopleMeshOthers.otherworld(objSite)


## Sets a building up: its Site, level with the street at its door on a slope, with the ground under it
## made up and its foot solid. Null if the lot is too small or too steep. Call finish() when it is built.
static func site_for(objData: CityCellData, objLot: CityCellData.Lot, colLot: Color, objBig: CityMeshBuilder, objFine: CityMeshBuilder,
		objCol: CityMeshBuilder, intSeed: int, fltSeed: float) -> Site:
	var pckLot: PackedVector2Array = CityGeom.positive(objLot.pckPolygon)
	var fltAround: float = 0.0
	for intI: int in range(pckLot.size()):
		fltAround += pckLot[intI].distance_to(pckLot[(intI + 1) % pckLot.size()])
	var fltDeep: float = CityGeom.area(pckLot) * 2.0 / maxf(fltAround, 1.0)
	if fltDeep < 3.2:
		return null
	# Level: on flat lots the lowest ground, on sloping ones the street at the door.
	var fltLow: float = INF
	var fltHigh: float = -INF
	for vc2P: Vector2 in pckLot:
		var fltG: float = objBig.ground_at(vc2P.x, vc2P.y)
		fltLow = minf(fltLow, fltG)
		fltHigh = maxf(fltHigh, fltG)
	if fltHigh - fltLow > FLT_MAX_FALL:
		return null
	var bolSlope: bool = fltHigh - fltLow >= CityBuildings.FLT_TERRACE_RISE
	var fltLevel: float = objBig.ground_at(objLot.vc2Door.x, objLot.vc2Door.y) if bolSlope else fltLow
	if objBig.bolTerrain:
		for objB: CityMeshBuilder in [objBig, objFine, objCol]:
			objB.fltPad = fltLevel

	var objSite: Site = Site.new()
	objSite.objBig = objBig
	objSite.objFine = objFine
	objSite.objTrim = objBig if objLot.fltHeight >= CityBlockout.FLT_TALL else objFine
	objSite.objCol = objCol
	objSite.pckLot = pckLot
	objSite.fltDeep = fltDeep
	objSite.fltTop = Y_SLAB + objLot.fltHeight
	objSite.fltOver = 1.0 if objData.arrLowSites.is_empty() else 0.0
	var arrEdge: Array[Vector2] = CityBuildings._edge_at(pckLot, objLot.vc2Door)
	objSite.vc2A = arrEdge[0]
	objSite.fltFront = arrEdge[0].distance_to(arrEdge[1])
	objSite.vc2Along = (arrEdge[1] - arrEdge[0]).normalized()
	objSite.vc2Out = arrEdge[2]
	objSite.fltDoor = (objLot.vc2Door - arrEdge[0]).dot(objSite.vc2Along)
	objSite.colWall = colLot
	objSite.colLight = CityGen.people(objLot.intPeople).light_colour(3.0) if objLot.intPeople != CityPeople.Kind.HUMAN else COL_CORPORATE
	objSite.intPeople = objLot.intPeople
	objSite.fltLit = objLot.fltLit
	objSite.fltSeed = fltSeed
	objSite.intSeed = intSeed
	if bolSlope:
		CityBuildings._plinth(pckLot, fltLevel, objBig)
	if objLot.intWalled != CityWalledBlocks.Role.GATE:
		# (A gatehouse has a way through.)
		objCol.prism(pckLot, -CityBuildings.FLT_SOLID_FOOT if bolSlope else 0.0, Y_SLAB + FLT_GROUND, Color.WHITE, Color.WHITE, false, 0.0)
	return objSite


## Its door, and the builders set back for the next building.
static func finish(objSite: Site, objData: CityCellData, objLot: CityCellData.Lot) -> void:
	objLot.fltStreetWall = objSite.fltStreetWall
	for objB: CityMeshBuilder in [objSite.objBig, objSite.objFine]:
		objB.set_people(CityPeople.Kind.HUMAN)
	if objLot.strAddress != "":
		CityBuildings._door(objData, objLot, objSite.objFine, objSite.intSeed)
	for objB: CityMeshBuilder in [objSite.objBig, objSite.objFine, objSite.objCol]:
		objB.clear_pad()


# ---------------------------------------------------------------- materials

static func _stone(objSite: Site, objOut: CityMeshBuilder) -> void:
	objOut.set_people(objSite.intPeople, false, objSite.fltSeed)
	objOut.intPart = CityMeshBuilder.Part.TRIM


static func _metal(objSite: Site, objOut: CityMeshBuilder) -> void:
	objOut.set_people(objSite.intPeople, true)


## Beams, braces and masts.
static func _struts(objSite: Site, objOut: CityMeshBuilder) -> void:
	objOut.set_struts(objSite.intPeople)


## Wood: none of the textures suits it.
static func _timber(objOut: CityMeshBuilder) -> void:
	objOut.set_people(CityPeople.Kind.HUMAN)
	objOut.intPart = CityMeshBuilder.Part.PLAIN


static func _light(objSite: Site, objOut: CityMeshBuilder, intSalt: int = 0) -> void:
	objOut.set_people(objSite.intPeople, false, objSite.roll(700 + intSalt))


## Paint in checks: the colour given and near black, a metre a side.
static func _checks(objSite: Site, objOut: CityMeshBuilder) -> void:
	objOut.set_people(CityPeople.Kind.HUMAN)
	objOut.intPart = CityMeshBuilder.Part.TRIM
	objOut.vc2PlainUv = Vector2(float(CityBuildings.WindowStyle.CHECKS) + 0.99 * objSite.fltSeed, 0.0)


# ---------------------------------------------------------------- parts

## The outline with every edge moved fltBy metres in (or out, below 0). Empty if nothing is left.
static func _inset(pckPoly: PackedVector2Array, fltBy: float) -> PackedVector2Array:
	if fltBy >= 0.0:
		return CityGeom.inset_convex(pckPoly, fltBy)
	var pckP: PackedVector2Array = CityGeom.positive(pckPoly)
	var intCount: int = pckP.size()
	var pckOut: PackedVector2Array = PackedVector2Array()
	for intI: int in range(intCount):
		var vc2In: Vector2 = (pckP[intI] - pckP[(intI + intCount - 1) % intCount]).normalized()
		var vc2On: Vector2 = (pckP[(intI + 1) % intCount] - pckP[intI]).normalized()
		var vc2Na: Vector2 = Vector2(vc2In.y, -vc2In.x)
		var vc2Nb: Vector2 = Vector2(vc2On.y, -vc2On.x)
		# The corner moves along the two edges' middle normal, no further than twice the way.
		pckOut.append(pckP[intI] + (vc2Na + vc2Nb) / maxf(1.0 + vc2Na.dot(vc2Nb), 0.5) * -fltBy)
	return pckOut


## A solid mass from fltY0 to fltY1 with windows (CityBuildings.WindowStyle; NONE: blind), its top
## moved over by vc2Lean. intPart: what the walls are made of.
static func _mass(objSite: Site, pckPoly: PackedVector2Array, fltY0: float, fltY1: float, colIn: Color, intStyle: int, bolSolid: bool = true,
		vc2Lean: Vector2 = Vector2.ZERO, intPart: int = CityMeshBuilder.Part.WALL) -> void:
	if pckPoly.size() < 3 or fltY1 - fltY0 < 0.05:
		return
	objSite.objBig.set_people(CityPeople.Kind.HUMAN)
	objSite.objBig.intPart = intPart
	objSite.objBig.building(pckPoly, fltY0, fltY1, colIn, colIn.lightened(0.1), intStyle, objSite.fltLit, objSite.fltSeed,
		CityBuildings.ARR_COLUMNS[intStyle], objSite.intPeople, vc2Lean)
	if bolSolid:
		objSite.objCol.prism(pckPoly, fltY0, fltY1, Color.WHITE, Color.WHITE, false, 0.0)


## A slab or band with its underside too, in whatever the builder is set to.
static func _slab(objOut: CityMeshBuilder, pckPoly: PackedVector2Array, fltY0: float, fltY1: float, colIn: Color, bolFloor: bool = true) -> void:
	if pckPoly.size() < 3:
		return
	objOut.prism(pckPoly, fltY0, fltY1, colIn, colIn, false, 0.0)
	if not bolFloor:
		return
	for intI: int in range(1, pckPoly.size() - 1):
		objOut.tri_out(Vector3(pckPoly[0].x, fltY0, pckPoly[0].y), Vector3(pckPoly[intI].x, fltY0, pckPoly[intI].y),
			Vector3(pckPoly[intI + 1].x, fltY0, pckPoly[intI + 1].y), Vector3.DOWN, colIn)


## A mass whose top slopes: its height at vc2P is fltY1 + fltSlope x (how far along vc2Dir vc2P is
## past fltFrom). For sawtooth roofs and gables. The walls are blind, in the builder's setting.
static func _wedge(objOut: CityMeshBuilder, pckPoly: PackedVector2Array, fltY0: float, fltY1: float, vc2Dir: Vector2, fltFrom: float,
		fltSlope: float, colWall: Color, colRoof: Color, intRoof: int = CityMeshBuilder.Part.ROOF) -> void:
	var intCount: int = pckPoly.size()
	if intCount < 3:
		return
	var arrTop: Array[Vector3] = []
	for vc2P: Vector2 in pckPoly:
		arrTop.append(Vector3(vc2P.x, fltY1 + fltSlope * (vc2Dir.dot(vc2P) - fltFrom), vc2P.y))
	for intI: int in range(intCount):
		var vc3A: Vector3 = arrTop[intI]
		var vc3B: Vector3 = arrTop[(intI + 1) % intCount]
		var vc3Out: Vector3 = Vector3(vc3B.z - vc3A.z, 0.0, vc3A.x - vc3B.x)
		if vc3Out.length_squared() < 0.0001:
			continue
		var vc3Fa: Vector3 = Vector3(vc3A.x, fltY0, vc3A.z)
		var vc3Fb: Vector3 = Vector3(vc3B.x, fltY0, vc3B.z)
		if vc3A.y - fltY0 > 0.02:
			objOut.tri_out(vc3Fa, vc3B, vc3A, vc3Out, colWall)
		if vc3B.y - fltY0 > 0.02:
			objOut.tri_out(vc3Fa, vc3Fb, vc3B, vc3Out, colWall)
	var intWas: int = objOut.intPart
	objOut.intPart = intRoof
	var vc3N: Vector3 = Vector3(-fltSlope * vc2Dir.x, 1.0, -fltSlope * vc2Dir.y)
	for intI: int in range(1, intCount - 1):
		objOut.tri_out(arrTop[0], arrTop[intI], arrTop[intI + 1], vc3N, colRoof)
	objOut.intPart = intWas


## An upright standing out from a wall: three sides and a top (its back is in the wall).
## vc2At: its middle on the wall.
static func _fin(objOut: CityMeshBuilder, vc2At: Vector2, vc2Along: Vector2, vc2Out: Vector2, fltWide: float, fltProud: float,
		fltY0: float, fltY1: float, colIn: Color, bolFoot: bool = false) -> void:
	var vc2P: Vector2 = vc2At - vc2Along * (fltWide * 0.5)
	var vc2Q: Vector2 = vc2At + vc2Along * (fltWide * 0.5)
	var vc2S: Vector2 = vc2Q + vc2Out * fltProud
	var vc2R: Vector2 = vc2P + vc2Out * fltProud
	var arrRound: Array[Vector2] = [vc2P, vc2R, vc2S, vc2Q]
	for intI: int in range(3):
		var vc2A: Vector2 = arrRound[intI]
		var vc2B: Vector2 = arrRound[intI + 1]
		var vc2Face: Vector2 = [-vc2Along, vc2Out, vc2Along][intI]
		objOut.quad_out(Vector3(vc2A.x, fltY0, vc2A.y), Vector3(vc2B.x, fltY0, vc2B.y), Vector3(vc2B.x, fltY1, vc2B.y),
			Vector3(vc2A.x, fltY1, vc2A.y), Vector3(vc2Face.x, 0.0, vc2Face.y), colIn)
	objOut.quad_out(Vector3(vc2P.x, fltY1, vc2P.y), Vector3(vc2Q.x, fltY1, vc2Q.y), Vector3(vc2S.x, fltY1, vc2S.y),
		Vector3(vc2R.x, fltY1, vc2R.y), Vector3.UP, colIn)
	if bolFoot:
		objOut.quad_out(Vector3(vc2P.x, fltY0, vc2P.y), Vector3(vc2Q.x, fltY0, vc2Q.y), Vector3(vc2S.x, fltY0, vc2S.y),
			Vector3(vc2R.x, fltY0, vc2R.y), Vector3.DOWN, colIn)


## A thin panel on the front of a wall: from fltX0 to fltX1 along it, fltY0 up to fltY1.
static func _panel(objOut: CityMeshBuilder, vc2A: Vector2, vc2Along: Vector2, vc2Out: Vector2, fltX0: float, fltX1: float, fltY0: float,
		fltY1: float, fltProud: float, colIn: Color) -> void:
	if fltX1 - fltX0 < 0.05 or fltY1 - fltY0 < 0.05:
		return
	_fin(objOut, vc2A + vc2Along * ((fltX0 + fltX1) * 0.5), vc2Along, vc2Out, fltX1 - fltX0, fltProud, fltY0, fltY1, colIn, true)


## A box on the front, its middle at (along, up, out).
static func _front_box(objSite: Site, objOut: CityMeshBuilder, vc3At: Vector3, vc3Size: Vector3, colIn: Color, fltTurn: float = 0.0) -> void:
	var basWall: Basis = Basis(Vector3(objSite.vc2Along.x, 0.0, objSite.vc2Along.y), Vector3.UP, Vector3(objSite.vc2Out.x, 0.0, objSite.vc2Out.y))
	objOut.box_xf(Transform3D(basWall * Basis(Vector3.BACK, fltTurn), objSite.at(vc3At.x, vc3At.y, vc3At.z)), vc3Size, colIn)


## The part of an outline between two shares (0 to 1) of its length along vc2Dir.
static func _between(pckPoly: PackedVector2Array, vc2Dir: Vector2, fltFrom: float, fltTo: float) -> PackedVector2Array:
	var vc2Span: Vector2 = _span(pckPoly, vc2Dir)
	var pckOut: PackedVector2Array = CityGeom.clip_half_plane(pckPoly, vc2Dir, lerpf(vc2Span.x, vc2Span.y, fltTo))
	pckOut = CityGeom.clip_half_plane(pckOut, -vc2Dir, -lerpf(vc2Span.x, vc2Span.y, fltFrom))
	return pckOut if pckOut.size() >= 3 and CityGeom.area(pckOut) > 1.0 else PackedVector2Array()


## How far along vc2Dir an outline starts and ends.
static func _span(pckPoly: PackedVector2Array, vc2Dir: Vector2) -> Vector2:
	var vc2Out: Vector2 = Vector2(INF, -INF)
	for vc2P: Vector2 in pckPoly:
		vc2Out.x = minf(vc2Out.x, vc2Dir.dot(vc2P))
		vc2Out.y = maxf(vc2Out.y, vc2Dir.dot(vc2P))
	return vc2Out


## A tusk or horn: a curve of tapering pieces from vc3Foot, starting towards vc3Up and bending
## over towards vc3Lean.
static func _tusk(objOut: CityMeshBuilder, vc3Foot: Vector3, vc3Up: Vector3, vc3Lean: Vector3, fltLong: float, fltThick: float, intPieces: int,
		intSides: int) -> void:
	var vc3At: Vector3 = vc3Foot
	var fltStep: float = fltLong / float(intPieces)
	# Bone: no brickwork on it.
	objOut.intPart = CityMeshBuilder.Part.PLAIN
	for intI: int in range(intPieces):
		var fltT: float = float(intI) / float(intPieces)
		var vc3Way: Vector3 = vc3Up.slerp(vc3Lean, fltT * 0.85).normalized()
		var vc3To: Vector3 = vc3At + vc3Way * fltStep
		# Each piece starts a little inside the one before, so the bends have no gaps.
		objOut.tube(vc3At - vc3Way * (fltThick * 0.25 if intI > 0 else 0.0), vc3To, fltThick * (1.0 - fltT * fltT), fltThick * (1.0 - pow(fltT + 1.0 / float(intPieces), 2.0)), intSides, COL_BONE,
			false, fltStep * float(intI))
		vc3At = vc3To


# ---------------------------------------------------------------- dwarves

## Art deco: tiers stepping in, fins, brass, a sunburst and a crown.
static func _dwarf(objSite: Site) -> void:
	var fltH: float = objSite.fltTop - Y_SLAB
	var arrUpTo: Array[float] = [1.0]
	if fltH >= 70.0:
		arrUpTo = [0.3, 0.62, 0.84, 0.94, 1.0]
	elif fltH >= 30.0:
		arrUpTo = [0.5, 0.78, 0.92, 1.0]
	elif fltH >= 14.0:
		arrUpTo = [0.68, 0.9, 1.0]
	elif fltH >= 9.0:
		arrUpTo = [0.8, 1.0]
	objSite.fltStreetWall = fltH * arrUpTo[0]
	var fltStep: float = clampf(objSite.fltDeep * 0.15, 0.9, 5.0)
	var colStone: Color = objSite.colWall.lightened(0.18)
	var pckTier: PackedVector2Array = objSite.pckLot
	var fltY: float = Y_SLAB
	for intTier: int in range(arrUpTo.size()):
		var fltTo: float = Y_SLAB + fltH * arrUpTo[intTier]
		_mass(objSite, pckTier, fltY, fltTo, objSite.colWall, CityBuildings.WindowStyle.DECO)
		# The coping: stone, with a thin brass line under it.
		_stone(objSite, objSite.objBig)
		_slab(objSite.objBig, _inset(pckTier, -0.18), fltTo - 0.7, fltTo + 0.25, colStone)
		_dwarf_fins(objSite, pckTier, maxf(fltY, Y_SLAB + FLT_GROUND), fltTo, colStone, intTier)
		var pckNext: PackedVector2Array = _inset(pckTier, fltStep * (1.0 if intTier < 2 else 0.8))
		if pckNext.size() < 3 or CityGeom.area(pckNext) < 12.0:
			fltY = fltTo
			break
		fltY = fltTo
		if intTier < arrUpTo.size() - 1:
			pckTier = pckNext
	_dwarf_sunburst(objSite, Y_SLAB + fltH * arrUpTo[0])
	_dwarf_front(objSite)
	_dwarf_crown(objSite, pckTier, fltY)


## Stone fins up each wall of a tier, in line with the brass uprights, their caps standing over
## the coping. Tall towers get wider ones, further apart.
static func _dwarf_fins(objSite: Site, pckTier: PackedVector2Array, fltY0: float, fltY1: float, colStone: Color, intTier: int) -> void:
	var fltColumn: float = CityBuildings.ARR_COLUMNS[CityBuildings.WindowStyle.DECO]
	var intEvery: int = 4 if objSite.fltTop > 60.0 else 2
	var fltWide: float = 0.9 if objSite.fltTop > 60.0 else 0.5
	for intI: int in range(pckTier.size()):
		var vc2A: Vector2 = pckTier[intI]
		var vc2D: Vector2 = pckTier[(intI + 1) % pckTier.size()] - vc2A
		var fltLen: float = vc2D.length()
		if fltLen < fltColumn * 2.0:
			continue
		var vc2U: Vector2 = vc2D / fltLen
		var vc2Out: Vector2 = Vector2(vc2U.y, -vc2U.x)
		var intColumns: int = maxi(1, roundi(fltLen / fltColumn))
		# None at the sides of the lowest tier, where the neighbours stand close.
		if intTier == 0 and vc2Out.dot(objSite.vc2Out) < 0.7:
			continue
		var fltProud: float = fltWide * 0.6
		for intC: int in range(intEvery, intColumns, intEvery):
			var vc2At: Vector2 = vc2A + vc2D * (float(intC) / float(intColumns))
			_stone(objSite, objSite.objTrim)
			_fin(objSite.objTrim, vc2At, vc2U, vc2Out, fltWide, fltProud, fltY0, fltY1 + 0.5, colStone)
			_metal(objSite, objSite.objTrim)
			_fin(objSite.objTrim, vc2At, vc2U, vc2Out, fltWide * 0.6, fltProud + 0.06, fltY1 - 0.9, fltY1 + 1.3, COL_METAL)


## A half sun over the first tier's parapet, on the street side: brass rays with amber between.
static func _dwarf_sunburst(objSite: Site, fltY: float) -> void:
	var fltR: float = clampf(objSite.fltFront * 0.22, 1.2, 5.0)
	if objSite.fltFront < 5.0:
		return
	const INT_RAYS: int = 9
	var fltMid: float = objSite.fltFront * 0.5
	var fltFoot: float = fltY + 0.2
	for intI: int in range(INT_RAYS):
		var fltA0: float = PI * float(intI) / float(INT_RAYS)
		var fltA1: float = PI * float(intI + 1) / float(INT_RAYS)
		var fltLong: float = fltR * (1.0 if intI % 2 == 0 else 0.72)
		if intI % 2 == 0:
			_metal(objSite, objSite.objBig)
		else:
			_light(objSite, objSite.objBig)
		var colRay: Color = COL_METAL if intI % 2 == 0 else objSite.colLight * Color(1.0, 1.0, 1.0, 0.5)
		for fltSide: float in [1.0, -1.0]:
			var fltZ: float = 0.12 + fltSide * 0.1
			objSite.objBig.tri_out(objSite.at(fltMid, fltFoot, fltZ), objSite.at(fltMid + cos(fltA0) * fltLong, fltFoot + sin(fltA0) * fltLong, fltZ),
				objSite.at(fltMid + cos(fltA1) * fltLong, fltFoot + sin(fltA1) * fltLong, fltZ),
				Vector3(objSite.vc2Out.x, 0.0, objSite.vc2Out.y) * fltSide, colRay)


## Close up on the street side: a stepped brass portal round the door and a row of brass
## chevrons over the ground floor.
static func _dwarf_front(objSite: Site) -> void:
	var objOut: CityMeshBuilder = objSite.objFine
	var fltHalf: float = 2.3 if objSite.fltTop >= 60.0 else 1.05
	var fltHigh: float = 3.75 if objSite.fltTop >= 60.0 else 2.95
	var fltX: float = clampf(objSite.fltDoor, minf(1.5, objSite.fltFront * 0.5), maxf(objSite.fltFront - 1.5, objSite.fltFront * 0.5))
	for intI: int in range(3):
		var fltOut: float = float(intI) * 0.24
		if intI == 1:
			_light(objSite, objOut, 1)
		else:
			_metal(objSite, objOut)
		var colIn: Color = COL_METAL if intI != 1 else objSite.colLight
		var fltThick: float = 0.22 if intI != 1 else 0.08
		var fltProud: float = 0.34 - 0.08 * float(intI)
		for fltSide: float in [-1.0, 1.0]:
			_panel(objOut, objSite.vc2A, objSite.vc2Along, objSite.vc2Out, fltX + fltSide * (fltHalf + fltOut) - fltThick * 0.5,
				fltX + fltSide * (fltHalf + fltOut) + fltThick * 0.5, Y_SLAB, fltHigh - fltOut * 0.9, fltProud, colIn)
	var intTeeth: int = maxi(2, roundi(objSite.fltFront / 1.2))
	var fltTooth: float = objSite.fltFront / float(intTeeth)
	_metal(objSite, objOut)
	var vc3Out: Vector3 = Vector3(objSite.vc2Out.x, 0.0, objSite.vc2Out.y)
	for intI: int in range(intTeeth):
		var fltAt: float = float(intI) * fltTooth
		objOut.tri_out(objSite.at(fltAt, FLT_GROUND + 0.1, 0.1), objSite.at(fltAt + fltTooth, FLT_GROUND + 0.1, 0.1),
			objSite.at(fltAt + fltTooth * 0.5, FLT_GROUND + 0.9, 0.1), vc3Out, COL_METAL)


## The top: a stepped brass cap with a lit ring and a mast.
static func _dwarf_crown(objSite: Site, pckTop: PackedVector2Array, fltY: float) -> void:
	var fltDeep: float = CityGeom.area(pckTop) / maxf(_span(pckTop, objSite.vc2Along).y - _span(pckTop, objSite.vc2Along).x, 1.0) * 0.5
	var fltTall: float = clampf(objSite.fltTop * 0.035, 0.5, 3.2)
	var fltAt: float = fltY + 0.2
	for intI: int in range(3):
		var pckStep: PackedVector2Array = _inset(pckTop, fltDeep * (0.35 + 0.2 * float(intI)))
		if pckStep.size() < 3:
			break
		_metal(objSite, objSite.objBig)
		_slab(objSite.objBig, pckStep, fltAt, fltAt + fltTall, COL_METAL, false)
		_light(objSite, objSite.objBig)
		_slab(objSite.objBig, _inset(pckStep, -0.05), fltAt + fltTall * 0.45, fltAt + fltTall * 0.55, objSite.colLight)
		fltAt += fltTall
	if objSite.fltOver > 0.0 and objSite.fltTop > 20.0:
		var vc2C: Vector2 = CityGeom.centroid(pckTop)
		var fltMast: float = clampf(objSite.fltTop * 0.14, 4.0, 26.0)
		_struts(objSite, objSite.objBig)
		objSite.objBig.tube(Vector3(vc2C.x, fltAt - 0.2, vc2C.y), Vector3(vc2C.x, fltAt + fltMast, vc2C.y), fltMast * 0.035, 0.05, 6, COL_METAL, false)


# ---------------------------------------------------------------- orcs

## Brutalist: a heavy foot, slabs with dark gaps between them, blades down the long sides, one blind tower with
## the paint on it.
static func _orc(objSite: Site) -> void:
	var fltH: float = objSite.fltTop - Y_SLAB
	# Mostly raw concrete; the odd colour goes on whole blocks of it.
	var colBody: Color = COL_CONCRETE.darkened(0.25 * objSite.roll(1))
	var arrOdd: Array[Color] = CityGen.people(CityPeople.Kind.ORC).arrWalls
	var colOdd: Color = COL_ORC_RED
	if arrOdd.size() > 1:
		# Not the first, the concrete. In linear, so the paint is as strong as its swatch.
		colOdd = arrOdd[1 + CitySettings.hash_ints([objSite.intSeed, 806]) % (arrOdd.size() - 1)].srgb_to_linear().lightened(0.06)
		colOdd.a = 0.0
	var fltFoot: float = minf(Y_SLAB + FLT_GROUND, Y_SLAB + fltH * 0.6)
	_mass(objSite, objSite.pckLot, Y_SLAB, fltFoot, colBody, CityBuildings.WindowStyle.NONE, false)
	# The blind tower takes one end of the lot, all the way up; the slabs the rest.
	var bolFlip: bool = objSite.roll(2) < 0.5
	var fltShare: float = clampf(7.0 / maxf(objSite.fltFront, 1.0), 0.2, 0.36)
	var bolTower: bool = objSite.fltFront >= 9.0 and fltH >= 9.0
	var pckBody: PackedVector2Array = objSite.pckLot
	if bolTower:
		var pckStair: PackedVector2Array = _between(objSite.pckLot, objSite.vc2Along, 0.0 if bolFlip else 1.0 - fltShare, fltShare if bolFlip else 1.0)
		pckBody = _between(objSite.pckLot, objSite.vc2Along, fltShare if bolFlip else 0.0, 1.0 if bolFlip else 1.0 - fltShare)
		if pckStair.size() < 3 or pckBody.size() < 3:
			pckBody = objSite.pckLot
			bolTower = false
		else:
			_mass(objSite, pckStair, fltFoot, objSite.fltTop, colOdd, CityBuildings.WindowStyle.NONE)
			_orc_paint(objSite, fltShare, bolFlip, fltFoot)
	var fltBodyTop: float = Y_SLAB + fltH * (0.86 if bolTower else 1.0)
	var intSlabs: int = clampi(roundi((fltBodyTop - fltFoot) / 16.0), 1, 5)
	var fltEach: float = (fltBodyTop - fltFoot) / float(intSlabs)
	objSite.fltStreetWall = fltFoot + fltEach - Y_SLAB
	for intI: int in range(intSlabs):
		var fltY0: float = fltFoot + fltEach * float(intI)
		var fltY1: float = fltY0 + fltEach
		var fltGap: float = minf(1.3, fltEach * 0.2)
		# The dark gap the slab floats on, lit red at the back.
		_mass(objSite, _inset(pckBody, minf(1.4, objSite.fltDeep * 0.3)), fltY0, fltY0 + fltGap, COL_DARK, CityBuildings.WindowStyle.NONE, false)
		_light(objSite, objSite.objBig, intI)
		_slab(objSite.objBig, _inset(pckBody, minf(1.3, objSite.fltDeep * 0.29)), fltY0 + fltGap * 0.55, fltY0 + fltGap * 0.75, objSite.colLight, false)
		var pckSlab: PackedVector2Array = _inset(pckBody, 0.7 if intI % 2 == 0 else minf(1.9, objSite.fltDeep * 0.35))
		if pckSlab.size() < 3:
			continue
		# Its walls stop a little short of the brow's top, or its roof and the brow's flicker. Solid all the way up.
		_mass(objSite, pckSlab, fltY0 + fltGap, fltY1 - FLT_UNDER_BROW, colBody if intI % 2 == 0 else colBody.lerp(colOdd, 0.6), CityBuildings.WindowStyle.SLOT, false)
		objSite.objCol.prism(pckSlab, fltY0 + fltGap, fltY1, Color.WHITE, Color.WHITE, false, 0.0)
		# Its floor and its brow run out to the edge of the lot.
		_stone(objSite, objSite.objBig)
		_slab(objSite.objBig, pckBody, fltY0 + fltGap, fltY0 + fltGap + 0.5, colBody.lightened(0.08))
		_slab(objSite.objBig, pckBody, fltY1 - 0.9, fltY1, colBody.lightened(0.08))
		if intI % 2 == 0:
			_orc_blades(objSite, pckSlab, fltY0 + fltGap + 0.5, fltY1 - 0.9, colBody)
	_orc_foot(objSite, colBody)
	if objSite.roll(5) < 0.6:
		_orc_roof_tusks(objSite, pckBody, fltBodyTop)


## Concrete blades down the slab's walls, as deep as its floor and brow.
static func _orc_blades(objSite: Site, pckSlab: PackedVector2Array, fltY0: float, fltY1: float, colBody: Color) -> void:
	_stone(objSite, objSite.objTrim)
	for intI: int in range(pckSlab.size()):
		var vc2A: Vector2 = pckSlab[intI]
		var vc2D: Vector2 = pckSlab[(intI + 1) % pckSlab.size()] - vc2A
		var intBays: int = maxi(1, roundi(vc2D.length() / CityBuildings.ARR_COLUMNS[CityBuildings.WindowStyle.SLOT]))
		if vc2D.length() < 4.0:
			continue
		var vc2U: Vector2 = vc2D.normalized()
		for intB: int in range(intBays + 1):
			_fin(objSite.objTrim, vc2A + vc2D * (float(intB) / float(intBays)), vc2U, Vector2(vc2U.y, -vc2U.x), 0.4, 0.62, fltY0, fltY1, colBody)


## The blind tower's street side: a checkerboard or a red stripe (red goes faster), top to bottom.
static func _orc_paint(objSite: Site, fltShare: float, bolFlip: bool, fltFoot: float) -> void:
	var fltWide: float = objSite.fltFront * fltShare
	var fltX0: float = 0.0 if bolFlip else objSite.fltFront - fltWide
	var fltH: float = objSite.fltTop - fltFoot
	var objOut: CityMeshBuilder = objSite.objBig
	if objSite.roll(3) < 0.55:
		_checks(objSite, objOut)
		# Whole squares only.
		var fltPanel: float = maxf(2.0, floorf(fltWide - 0.8))
		var fltHigh: float = floorf(minf(fltH - 1.5, maxf(4.0, fltH * 0.45)))
		_square_panel(objSite, fltX0 + (fltWide - fltPanel) * 0.5, objSite.fltTop - 0.8 - fltHigh, fltPanel, fltHigh,
			COL_ORC_PALE if objSite.roll(4) < 0.6 else COL_ORC_RED.lightened(0.1))
	else:
		_stone(objSite, objOut)
		for intI: int in range(2):
			var fltX: float = fltX0 + fltWide * (0.3 + 0.4 * float(intI))
			_panel(objOut, objSite.vc2A, objSite.vc2Along, objSite.vc2Out, fltX - fltWide * 0.11, fltX + fltWide * 0.11, fltFoot + 0.3, objSite.fltTop - 0.6, 0.08,
				COL_ORC_RED)
	_light(objSite, objOut, 9)
	_panel(objOut, objSite.vc2A, objSite.vc2Along, objSite.vc2Out, fltX0 + (0.2 if not bolFlip else fltWide - 0.35), fltX0 + (0.35 if not bolFlip else fltWide - 0.2),
		fltFoot + 0.5, objSite.fltTop - 0.8, 0.12, objSite.colLight * Color(1.0, 1.0, 1.0, 0.6))


## A painted panel on the front whose checks start at its corner.
static func _square_panel(objSite: Site, fltX: float, fltY: float, fltWide: float, fltHigh: float, colIn: Color, fltProud: float = 0.08) -> void:
	var objOut: CityMeshBuilder = objSite.objBig
	var fltLift: float = objOut.fltPad if objOut.bolTerrain and not is_nan(objOut.fltPad) else 0.0
	var vc2A: Vector2 = objSite.vc2A + objSite.vc2Along * fltX
	# The texture runs against the front's own direction (CityMeshBuilder._wrap_wall).
	objOut.vc2TexShift = Vector2(vc2A.dot(objSite.vc2Along), fltY + fltLift)
	_panel(objOut, objSite.vc2A, objSite.vc2Along, objSite.vc2Out, fltX, fltX + fltWide, fltY, fltY + fltHigh, fltProud, colIn)
	objOut.vc2TexShift = Vector2.ZERO


## Sloping buttresses along the street side, clear of the door.
static func _orc_foot(objSite: Site, colBody: Color) -> void:
	var intCount: int = floori(objSite.fltFront / 5.0)
	_stone(objSite, objSite.objTrim)
	for intI: int in range(intCount + 1):
		var fltX: float = 0.5 + (objSite.fltFront - 1.0) * float(intI) / float(maxi(intCount, 1))
		if absf(fltX - objSite.fltDoor) < 3.4 or (intI > 0 and intI < intCount and objSite.fltFront < 14.0):
			continue
		for fltSide: float in [-1.0, 1.0]:
			objSite.objTrim.tri_out(objSite.at(fltX + fltSide * 0.45, Y_SLAB, 0.0), objSite.at(fltX + fltSide * 0.45, Y_SLAB, 1.1),
				objSite.at(fltX + fltSide * 0.45, FLT_GROUND, 0.0), Vector3(objSite.vc2Along.x, 0.0, objSite.vc2Along.y) * fltSide, colBody)
		objSite.objTrim.quad_out(objSite.at(fltX - 0.45, Y_SLAB, 1.1), objSite.at(fltX + 0.45, Y_SLAB, 1.1), objSite.at(fltX + 0.45, FLT_GROUND, 0.0),
			objSite.at(fltX - 0.45, FLT_GROUND, 0.0), Vector3(objSite.vc2Out.x, 0.25, objSite.vc2Out.y), colBody)


static func _orc_roof_tusks(objSite: Site, pckBody: PackedVector2Array, fltY: float) -> void:
	_stone(objSite, objSite.objTrim)
	var fltLong: float = clampf(objSite.fltTop * 0.12, 1.8, 7.0)
	var vc2C: Vector2 = CityGeom.centroid(pckBody)
	for vc2P: Vector2 in _inset(pckBody, fltLong * 0.16):
		var vc2Away: Vector2 = (vc2P - vc2C).normalized()
		_tusk(objSite.objTrim, Vector3(vc2P.x, fltY - 0.2, vc2P.y), Vector3(vc2Away.x * 0.5, 0.8, vc2Away.y * 0.5).normalized(),
			Vector3(-vc2Away.x * 0.4, 1.0, -vc2Away.y * 0.4).normalized(), fltLong, fltLong * 0.14, 3, 6)


# ---------------------------------------------------------------- goblins

## Dieselpunk: low ones are sawtooth workshops, tall ones are piled up out of odd boxes. Both
## are hung with pipes, tanks, plates and chimneys.
static func _goblin(objSite: Site, bolShop: bool) -> void:
	var fltH: float = objSite.fltTop - Y_SLAB
	var pckRoof: PackedVector2Array = objSite.pckLot
	var fltRoof: float = objSite.fltTop
	if fltH < 24.0:
		var fltWalls: float = Y_SLAB + maxf(fltH * 0.72, minf(fltH - 1.2, FLT_GROUND + 0.4))
		_mass(objSite, objSite.pckLot, Y_SLAB, fltWalls, objSite.colWall, CityBuildings.WindowStyle.SHOP if bolShop else CityBuildings.WindowStyle.WORKS)
		_goblin_sawtooth(objSite, fltWalls)
		objSite.fltStreetWall = fltWalls - Y_SLAB
		fltRoof = fltWalls
	else:
		# Each box is pushed in by its own amount on every side.
		var intBoxes: int = clampi(roundi(fltH / 14.0), 2, 6)
		var fltY: float = Y_SLAB
		for intI: int in range(intBoxes):
			var fltTo: float = Y_SLAB + fltH * (float(intI + 1) / float(intBoxes) + (0.0 if intI == intBoxes - 1 else (objSite.roll(20 + intI) - 0.5) * 0.12))
			if intI == 0:
				objSite.fltStreetWall = fltTo - Y_SLAB
			else:
				var pckInsets: PackedFloat32Array = PackedFloat32Array()
				for intE: int in range(objSite.pckLot.size()):
					pckInsets.append(objSite.fltDeep * (0.05 + 0.32 * objSite.roll(30 + intI * 10 + intE)))
				pckRoof = CityGeom.inset_edges(objSite.pckLot, pckInsets)
				if pckRoof.size() < 3:
					pckRoof = _inset(objSite.pckLot, objSite.fltDeep * 0.2)
			_mass(objSite, pckRoof, fltY, fltTo, objSite.colWall.lightened(0.06 * float(intI % 3)), CityBuildings.WindowStyle.WORKS)
			if intI > 0:
				# It can stand out over the one below.
				_stone(objSite, objSite.objBig)
				CityPeopleMeshOthers._underside(objSite.objBig, pckRoof, fltY, objSite.colWall)
			_metal(objSite, objSite.objBig)
			_slab(objSite.objBig, _inset(pckRoof, -0.15), fltTo - 0.35, fltTo + 0.2, COL_METAL)
			if intI > 0:
				_goblin_frame(objSite, pckRoof, fltY, fltTo)
			fltY = fltTo
		fltRoof = objSite.fltTop
		_goblin_riser(objSite)
	_goblin_roof(objSite, pckRoof, fltRoof)
	_goblin_front(objSite, minf(fltRoof, Y_SLAB + 24.0))


## Sawtooth roofs across the lot, their tall sides glazed and lit.
static func _goblin_sawtooth(objSite: Site, fltY: float) -> void:
	var vc2Dir: Vector2 = objSite.vc2Along
	var vc2Span: Vector2 = _span(objSite.pckLot, vc2Dir)
	var intTeeth: int = clampi(roundi((vc2Span.y - vc2Span.x) / 6.0), 1, 8)
	var fltTooth: float = (vc2Span.y - vc2Span.x) / float(intTeeth)
	var fltRise: float = minf(objSite.fltTop - fltY, fltTooth * 0.6)
	for intI: int in range(intTeeth):
		var pckStrip: PackedVector2Array = _between(objSite.pckLot, vc2Dir, float(intI) / float(intTeeth), float(intI + 1) / float(intTeeth))
		if pckStrip.size() < 3:
			continue
		objSite.objBig.set_people(CityPeople.Kind.HUMAN)
		var fltFrom: float = vc2Span.x + fltTooth * float(intI)
		_wedge(objSite.objBig, pckStrip, fltY, fltY + 0.15, vc2Dir, fltFrom, (fltRise - 0.15) / fltTooth, objSite.colWall, objSite.colWall.darkened(0.2),
			CityMeshBuilder.Part.METAL)
		# The glass, a little proud of the tall side: panes in two rows, some of them out.
		var vc2Cut: PackedVector2Array = CityGeom.clip_line_convex(vc2Dir * (fltFrom + fltTooth - 0.05), Vector2(-vc2Dir.y, vc2Dir.x), objSite.pckLot)
		if vc2Cut.size() < 2 or vc2Cut[0].distance_to(vc2Cut[1]) < 3.0:
			continue
		var vc2W: Vector2 = vc2Cut[1] - vc2Cut[0]
		var intPanes: int = maxi(1, roundi(vc2W.length() / 2.2))
		for intP: int in range(intPanes):
			if objSite.roll(60 + intI * 40 + intP) < 0.25:
				continue
			_light(objSite, objSite.objBig, intP)
			var vc2P: Vector2 = vc2Cut[0] + vc2W * ((float(intP) + 0.1) / float(intPanes)) + vc2Dir * 0.09
			var vc2Q: Vector2 = vc2Cut[0] + vc2W * ((float(intP) + 0.9) / float(intPanes)) + vc2Dir * 0.09
			objSite.objBig.quad_out(Vector3(vc2P.x, fltY + fltRise * 0.3, vc2P.y), Vector3(vc2Q.x, fltY + fltRise * 0.3, vc2Q.y),
				Vector3(vc2Q.x, fltY + fltRise * 0.85, vc2Q.y), Vector3(vc2P.x, fltY + fltRise * 0.85, vc2P.y), Vector3(vc2Dir.x, 0.0, vc2Dir.y),
				objSite.colLight * Color(1.0, 0.95, 0.9, 0.22))


## An iron frame round a tower's box: posts at the corners and a brace across each long side.
static func _goblin_frame(objSite: Site, pckBox: PackedVector2Array, fltY0: float, fltY1: float) -> void:
	_struts(objSite, objSite.objTrim)
	var pckOut: PackedVector2Array = _inset(pckBox, -0.12)
	for intI: int in range(pckOut.size()):
		var vc2P: Vector2 = pckOut[intI]
		var vc2Q: Vector2 = pckOut[(intI + 1) % pckOut.size()]
		if vc2P.distance_to(vc2Q) < 5.0:
			continue
		objSite.objTrim.tube(Vector3(vc2P.x, fltY0, vc2P.y), Vector3(vc2P.x, fltY1, vc2P.y), 0.24, 0.24, 4, COL_METAL, false)
		if objSite.roll(90 + intI + int(fltY0)) < 0.5:
			objSite.objTrim.tube(Vector3(vc2P.x, fltY0 + 0.3, vc2P.y), Vector3(vc2Q.x, fltY1 - 0.5, vc2Q.y), 0.14, 0.14, 4, COL_METAL, false)


## A fat pipe up the front of a tower, into the wall near the top.
static func _goblin_riser(objSite: Site) -> void:
	var fltR: float = clampf(objSite.fltDeep * 0.06, 0.35, 0.8)
	var fltX: float = objSite.fltFront * (0.12 if objSite.fltDoor > objSite.fltFront * 0.5 else 0.88)
	var fltTo: float = lerpf(Y_SLAB, objSite.fltTop, 0.55 + 0.3 * objSite.roll(15))
	_metal(objSite, objSite.objBig)
	objSite.objBig.tube(objSite.at(fltX, Y_SLAB, fltR + 0.1), objSite.at(fltX, fltTo, fltR + 0.1), fltR, fltR, 10, COL_METAL, false)
	objSite.objBig.tube(objSite.at(fltX, fltTo - fltR, fltR + 0.1), objSite.at(fltX, fltTo + fltR * 1.5, -objSite.fltDeep * 0.6), fltR, fltR, 10, COL_METAL)
	var fltY: float = Y_SLAB + 3.0
	while fltY < fltTo - 1.0:
		objSite.objBig.tube(objSite.at(fltX, fltY, fltR + 0.1), objSite.at(fltX, fltY + 0.35, fltR + 0.1), fltR * 1.25, fltR * 1.25, 10, COL_METAL)
		fltY += 7.0


## Chimneys with embers in them, and a tank lying on its side.
static func _goblin_roof(objSite: Site, pckRoof: PackedVector2Array, fltY: float) -> void:
	var fltSize: float = clampf(objSite.fltDeep / 9.0, 0.45, 1.3)
	for intI: int in range(1 + int(objSite.roll(40) * 2.99)):
		var varSpot: Variant = CityBuildings._roof_spot(pckRoof, objSite.intSeed, 810 + intI, 1.6 * fltSize)
		if varSpot == null:
			continue
		var vc2P: Vector2 = varSpot
		var fltTall: float = lerpf(4.0, 9.0, objSite.roll(42 + intI)) * fltSize + (objSite.fltTop - fltY)
		if objSite.fltOver <= 0.0:
			fltTall = objSite.fltTop - fltY
		if fltTall < 1.0:
			continue
		var fltR: float = lerpf(0.55, 0.95, objSite.roll(46 + intI)) * fltSize
		_metal(objSite, objSite.objTrim)
		objSite.objTrim.tube(Vector3(vc2P.x, fltY - 0.1, vc2P.y), Vector3(vc2P.x, fltY + fltTall, vc2P.y), fltR * 1.15, fltR, 10, COL_METAL)
		objSite.objTrim.tube(Vector3(vc2P.x, fltY + fltTall - 0.9 * fltSize, vc2P.y), Vector3(vc2P.x, fltY + fltTall - 0.4 * fltSize, vc2P.y), fltR * 1.3, fltR * 1.3, 10,
			COL_METAL)
		_light(objSite, objSite.objTrim, intI)
		objSite.objTrim.tube(Vector3(vc2P.x, fltY + fltTall - 0.05, vc2P.y), Vector3(vc2P.x, fltY + fltTall + 0.06, vc2P.y), fltR * 0.75, fltR * 0.7, 8, COL_EMBER)
	if objSite.roll(50) < 0.7 and objSite.fltOver > 0.0:
		var varTank: Variant = CityBuildings._roof_spot(pckRoof, objSite.intSeed, 820, 3.2 * fltSize)
		if varTank != null:
			var vc2T: Vector2 = varTank
			var vc3Half: Vector3 = Vector3(objSite.vc2Along.x, 0.0, objSite.vc2Along.y) * 2.6 * fltSize
			var vc3Mid: Vector3 = Vector3(vc2T.x, fltY + (objSite.fltTop - fltY) * 0.7 + 1.9 * fltSize, vc2T.y)
			_metal(objSite, objSite.objTrim)
			objSite.objTrim.tube(vc3Mid - vc3Half, vc3Mid + vc3Half, 1.4 * fltSize, 1.4 * fltSize, 12, COL_METAL)
			for fltEnd: float in [-1.0, 1.0]:
				_metal(objSite, objSite.objTrim)
				objSite.objTrim.tube(vc3Mid + vc3Half * fltEnd, vc3Mid + vc3Half * fltEnd * 1.2, 1.4 * fltSize, 0.7 * fltSize, 12, COL_METAL)
				var vc3Leg: Vector3 = vc3Mid + vc3Half * fltEnd * 0.7
				_struts(objSite, objSite.objTrim)
				objSite.objTrim.box(Vector3(vc3Leg.x, (fltY + vc3Mid.y) * 0.5, vc3Leg.z), vc3Half.normalized() * 0.15, Vector3(0.0, (vc3Mid.y - fltY) * 0.5, 0.0),
					Vector3(objSite.vc2Out.x, 0.0, objSite.vc2Out.y) * 1.1 * fltSize, COL_METAL)


## The street side: pipes along the wall with bends down to the ground, patched plates, a cabin
## bolted on, and a big fan.
static func _goblin_front(objSite: Site, fltTop: float) -> void:
	var objOut: CityMeshBuilder = objSite.objFine
	var fltW: float = objSite.fltFront
	var fltY: float = Y_SLAB + FLT_GROUND + 0.25
	_metal(objSite, objOut)
	for intI: int in range(2):
		var fltR: float = 0.2 - 0.06 * float(intI)
		var fltAt: float = fltY + 0.5 * float(intI)
		if fltAt + 0.3 > fltTop:
			break
		var fltX1: float = fltW - 0.4 - 0.5 * float(intI)
		var fltX0: float = 0.4 + 0.5 * float(intI)
		var fltOut: float = fltR + 0.12
		objOut.tube(objSite.at(fltX0, fltAt, fltOut), objSite.at(fltX1, fltAt, fltOut), fltR, fltR, 8, COL_METAL)
		# Down to the ground at the end away from the door, and up the wall at the other.
		var fltDown: float = fltX0 if objSite.fltDoor > fltW * 0.5 else fltX1
		var fltUp: float = fltX1 if objSite.fltDoor > fltW * 0.5 else fltX0
		if absf(fltDown - objSite.fltDoor) > 1.6:
			objOut.tube(objSite.at(fltDown, Y_SLAB, fltOut), objSite.at(fltDown, fltAt, fltOut), fltR, fltR, 8, COL_METAL)
		objOut.tube(objSite.at(fltUp, fltAt, fltOut), objSite.at(fltUp, fltTop - 0.3, fltOut), fltR, fltR, 8, COL_METAL)
	var intPlates: int = clampi(roundi(fltW * (fltTop - fltY) / 45.0), 1, 7)
	for intI: int in range(intPlates):
		var fltPw: float = lerpf(0.9, 2.4, objSite.roll(70 + intI))
		var fltPh: float = lerpf(0.7, 1.8, objSite.roll(80 + intI))
		if fltW < fltPw + 1.0 or fltTop - fltY < fltPh + 1.4:
			continue
		var fltPx: float = lerpf(0.5 + fltPw * 0.5, fltW - 0.5 - fltPw * 0.5, objSite.roll(100 + intI))
		var fltPy: float = lerpf(fltY + 1.0 + fltPh * 0.5, fltTop - 0.4 - fltPh * 0.5, objSite.roll(110 + intI))
		_front_box(objSite, objOut, Vector3(fltPx, fltPy, 0.05), Vector3(fltPw, fltPh, 0.09), COL_METAL, (objSite.roll(120 + intI) - 0.5) * 0.12)
	if fltW > 9.0 and fltTop - fltY > 6.5:
		_goblin_cabin(objSite, fltW * lerpf(0.25, 0.4, objSite.roll(130)), fltTop - 2.6)
	if fltW > 11.0 and fltTop - fltY > 5.5:
		_goblin_fan(objSite, fltW * 0.72, minf(fltTop - 2.6, fltY + 4.5), 1.7)


static func _goblin_cabin(objSite: Site, fltX: float, fltY: float) -> void:
	var objOut: CityMeshBuilder = objSite.objTrim
	_metal(objSite, objOut)
	_front_box(objSite, objOut, Vector3(fltX, fltY, 0.75), Vector3(3.2, 2.5, 1.6), COL_METAL)
	_front_box(objSite, objOut, Vector3(fltX, fltY + 1.35, 0.85), Vector3(3.6, 0.15, 2.0), COL_METAL)
	_struts(objSite, objOut)
	for fltSide: float in [-1.2, 1.2]:
		objOut.tube(objSite.at(fltX + fltSide, fltY - 2.6, 0.0), objSite.at(fltX + fltSide, fltY - 1.2, 1.4), 0.1, 0.1, 4, COL_METAL, false)
	_light(objSite, objOut, 3)
	_front_box(objSite, objOut, Vector3(fltX, fltY + 0.2, 1.56), Vector3(2.2, 0.9, 0.05), objSite.colLight * Color(1.0, 1.0, 1.0, 0.3))


static func _goblin_fan(objSite: Site, fltX: float, fltY: float, fltR: float) -> void:
	var objOut: CityMeshBuilder = objSite.objFine
	_metal(objSite, objOut)
	objOut.tube(objSite.at(fltX, fltY, 0.0), objSite.at(fltX, fltY, 0.45), fltR * 1.12, fltR * 1.12, 16, COL_METAL)
	_stone(objSite, objOut)
	objOut.intPart = CityMeshBuilder.Part.PLAIN
	objOut.tube(objSite.at(fltX, fltY, 0.4), objSite.at(fltX, fltY, 0.47), fltR, fltR, 16, COL_DARK)
	_light(objSite, objOut, 4)
	objOut.tube(objSite.at(fltX, fltY, 0.4), objSite.at(fltX, fltY, 0.5), fltR * 0.5, fltR * 0.5, 12, COL_EMBER)
	_metal(objSite, objOut)
	for intI: int in range(6):
		var fltA: float = TAU * float(intI) / 6.0 + objSite.roll(140)
		_front_box(objSite, objOut, Vector3(fltX + cos(fltA) * fltR * 0.52, fltY + sin(fltA) * fltR * 0.52, 0.52), Vector3(fltR * 0.9, fltR * 0.3, 0.05), COL_METAL, fltA)
	objOut.tube(objSite.at(fltX, fltY, 0.45), objSite.at(fltX, fltY, 0.75), fltR * 0.22, fltR * 0.16, 8, COL_METAL)


# ---------------------------------------------------------------- the nightclub

## An orc bunker with a troll's stave roof on it: checks round the walls, tusks round the door,
## and a red neon skull.
static func _nightclub(objSite: Site) -> void:
	var fltH: float = objSite.fltTop - Y_SLAB
	var fltWall: float = Y_SLAB + maxf(fltH * 0.52, 6.0)
	objSite.fltStreetWall = fltWall - Y_SLAB
	var objBig: CityMeshBuilder = objSite.objBig
	_mass(objSite, objSite.pckLot, Y_SLAB, fltWall, COL_CONCRETE.darkened(0.3), CityBuildings.WindowStyle.NONE)
	# The parapet, and a line of red under it all the way round.
	_stone(objSite, objBig)
	_slab(objBig, _inset(objSite.pckLot, -0.2), fltWall - 0.5, fltWall + 0.6, COL_CONCRETE.darkened(0.15))
	_light(objSite, objBig)
	_slab(objBig, _inset(objSite.pckLot, -0.08), fltWall - 0.8, fltWall - 0.62, objSite.colLight, false)
	_nightclub_roof(objSite, fltWall)
	# Checks either side of the door.
	var fltDoor: float = clampf(objSite.fltDoor, minf(4.0, objSite.fltFront * 0.5), maxf(objSite.fltFront - 4.0, objSite.fltFront * 0.5))
	for fltSide: float in [-1.0, 1.0]:
		var fltRoom: float = fltDoor - 3.2 if fltSide < 0.0 else objSite.fltFront - fltDoor - 3.2
		var fltPanel: float = floorf(minf(fltRoom, 7.0))
		if fltPanel < 1.0:
			continue
		_checks(objSite, objBig)
		_square_panel(objSite, fltDoor - 3.0 - fltPanel if fltSide < 0.0 else fltDoor + 3.0, Y_SLAB + 0.6, fltPanel, 3.0, COL_ORC_PALE)
		_light(objSite, objBig, 1)
		_panel(objBig, objSite.vc2A, objSite.vc2Along, objSite.vc2Out, fltDoor - 3.0 - fltPanel if fltSide < 0.0 else fltDoor + 3.0,
			fltDoor - 3.0 if fltSide < 0.0 else fltDoor + 3.0 + fltPanel, Y_SLAB + 3.75, Y_SLAB + 3.9, 0.16, objSite.colLight)
	# Two great tusks meeting over the way in.
	_stone(objSite, objBig)
	var vc3Along: Vector3 = Vector3(objSite.vc2Along.x, 0.0, objSite.vc2Along.y)
	var vc3Out: Vector3 = Vector3(objSite.vc2Out.x, 0.0, objSite.vc2Out.y)
	for fltSide: float in [-1.0, 1.0]:
		_tusk(objBig, objSite.at(fltDoor + fltSide * 2.2, Y_SLAB, 0.75), (Vector3.UP + vc3Along * fltSide * 0.35).normalized(),
			(Vector3.UP * 0.35 - vc3Along * fltSide).normalized(), 6.6, 0.55, 7, 10)
		_metal(objSite, objBig)
		objBig.tube(objSite.at(fltDoor + fltSide * 2.2, Y_SLAB, 0.75), objSite.at(fltDoor + fltSide * 2.3, Y_SLAB + 0.5, 0.75), 0.75, 0.7, 10, COL_METAL)
		_stone(objSite, objBig)
	_nightclub_skull(objSite, fltDoor, fltWall + 2.2, vc3Out)


## Three stave roofs one over another, gable to the street, with horns where the ridge ends. The
## lower two are skirts either side of the tier above; the last runs up to the ridge.
static func _nightclub_roof(objSite: Site, fltWall: float) -> void:
	var objBig: CityMeshBuilder = objSite.objBig
	var vc2Dir: Vector2 = objSite.vc2Along
	var vc2Deep: Vector2 = Vector2(-vc2Dir.y, vc2Dir.x)
	var pckTier: PackedVector2Array = _inset(objSite.pckLot, 1.2)
	if pckTier.size() < 3:
		return
	var vc2Whole: Vector2 = _span(pckTier, vc2Dir)
	var fltMid: float = (vc2Whole.x + vc2Whole.y) * 0.5
	var fltHalf: float = (vc2Whole.y - vc2Whole.x) * 0.5
	var fltLeft: float = maxf(objSite.fltTop - fltWall, 4.5)
	var fltY: float = fltWall
	# How much of the half width each tier's roof covers, and how much of the height.
	var arrWide: Array[float] = [0.3, 0.27, 0.43]
	var arrWalls: Array[float] = [0.1, 0.13, 0.13]
	var arrRise: Array[float] = [0.12, 0.14, 0.38]
	for intI: int in range(3):
		var fltWallTop: float = fltY + fltLeft * arrWalls[intI]
		var fltNext: float = fltHalf * (1.0 - arrWide[0] - (arrWide[1] if intI > 0 else 0.0)) if intI < 2 else 0.0
		_timber(objBig)
		_slab(objBig, pckTier, fltY - 0.3, fltWallTop + 0.05, COL_TIMBER, false)
		_light(objSite, objBig, 2 + intI)
		_slab(objBig, _inset(pckTier, -0.04), lerpf(fltY, fltWallTop, 0.35), lerpf(fltY, fltWallTop, 0.65), objSite.colLight * Color(1.0, 1.0, 1.0, 0.35), false)
		_timber(objBig)
		var pckEaves: PackedVector2Array = _inset(pckTier, -0.55)
		var vc2Span: Vector2 = _span(pckEaves, vc2Dir)
		var fltSlope: float = fltLeft * arrRise[intI] / maxf((vc2Span.y - vc2Span.x) * 0.5 - fltNext, 0.5)
		for fltSide: float in [-1.0, 1.0]:
			var pckHalf: PackedVector2Array = CityGeom.clip_half_plane(pckEaves, -vc2Dir * fltSide, -(fltMid * fltSide + fltNext))
			var fltEave: float = vc2Span.y if fltSide > 0.0 else -vc2Span.x
			_wedge(objBig, pckHalf, fltWallTop, fltWallTop + 0.15, -vc2Dir * fltSide, -fltEave, fltSlope, COL_TIMBER, COL_SHINGLE, CityMeshBuilder.Part.PLAIN)
			_slab(objBig, pckHalf, fltWallTop - 0.02, fltWallTop + 0.02, COL_TIMBER)
		var fltTop: float = fltWallTop + 0.15 + fltLeft * arrRise[intI]
		if intI == 2:
			var vc2Ridge: PackedVector2Array = CityGeom.clip_line_convex(vc2Dir * fltMid, vc2Deep, pckEaves)
			for intE: int in range(vc2Ridge.size()):
				var vc2Away: Vector2 = (vc2Ridge[intE] - vc2Ridge[1 - intE]).normalized()
				_nightclub_horn(objSite, vc2Ridge[intE], fltTop, vc2Away, 2.6)
			return
		# The next tier stands between the skirts, its ends a little further back.
		pckTier = CityGeom.clip_half_plane(CityGeom.clip_half_plane(pckTier, vc2Dir, fltMid + fltNext), -vc2Dir, -(fltMid - fltNext))
		var vc2Ends: Vector2 = _span(pckTier, vc2Deep)
		pckTier = CityGeom.clip_half_plane(CityGeom.clip_half_plane(pckTier, vc2Deep, vc2Ends.y - 0.7), -vc2Deep, -(vc2Ends.x + 0.7))
		if pckTier.size() < 3:
			return
		fltY = fltTop
		# What fills the middle between the skirts, up to where the next one starts.
		var pckMiddle: PackedVector2Array = CityGeom.clip_half_plane(CityGeom.clip_half_plane(pckEaves, vc2Dir, fltMid + fltNext), -vc2Dir, -(fltMid - fltNext))
		_slab(objBig, _inset(pckMiddle, 0.5), fltWallTop - 0.1, fltTop, COL_TIMBER, false)


static func _nightclub_horn(objSite: Site, vc2At: Vector2, fltY: float, vc2Away: Vector2, fltLong: float) -> void:
	_stone(objSite, objSite.objBig)
	_tusk(objSite.objBig, Vector3(vc2At.x, fltY - 0.3, vc2At.y), Vector3(vc2Away.x, 0.45, vc2Away.y).normalized(),
		Vector3(-vc2Away.x * 0.2, 1.0, -vc2Away.y * 0.2).normalized(), fltLong, fltLong * 0.1, 4, 6)


## A skull with tusks in red neon on a dark board over the door.
static func _nightclub_skull(objSite: Site, fltX: float, fltY: float, vc3Out: Vector3) -> void:
	var objOut: CityMeshBuilder = objSite.objBig
	objOut.set_people(CityPeople.Kind.HUMAN)
	objOut.intPart = CityMeshBuilder.Part.METAL
	_front_box(objSite, objOut, Vector3(fltX, fltY, 0.35), Vector3(4.4, 4.0, 0.25), COL_DARK)
	_light(objSite, objOut, 6)
	# The outline, as points round the head from the crown.
	var arrHead: Array[Vector2] = [Vector2(-0.7, 1.7), Vector2(0.7, 1.7), Vector2(1.5, 1.0), Vector2(1.5, 0.0), Vector2(0.95, -0.5), Vector2(0.9, -1.3),
		Vector2(-0.9, -1.3), Vector2(-0.95, -0.5), Vector2(-1.5, 0.0), Vector2(-1.5, 1.0)]
	for intI: int in range(arrHead.size()):
		_neon(objSite, Vector2(fltX, fltY) + arrHead[intI], Vector2(fltX, fltY) + arrHead[(intI + 1) % arrHead.size()])
	for fltSide: float in [-1.0, 1.0]:
		var vc2C: Vector2 = Vector2(fltX, fltY)
		# Slanted eyes, and the tusks.
		objOut.tri_out(objSite.at(vc2C.x + fltSide * 0.25, vc2C.y + 0.25, 0.52), objSite.at(vc2C.x + fltSide * 1.05, vc2C.y + 0.75, 0.52),
			objSite.at(vc2C.x + fltSide * 0.95, vc2C.y + 0.1, 0.52), vc3Out, objSite.colLight)
		_neon(objSite, vc2C + Vector2(fltSide * 0.45, -0.9), vc2C + Vector2(fltSide * 0.95, -0.75))
		_neon(objSite, vc2C + Vector2(fltSide * 0.95, -0.75), vc2C + Vector2(fltSide * 1.15, 0.0))


## A lit tube on the skull's board.
static func _neon(objSite: Site, vc2P: Vector2, vc2Q: Vector2) -> void:
	objSite.objBig.tube(objSite.at(vc2P.x, vc2P.y, 0.56), objSite.at(vc2Q.x, vc2Q.y, 0.56), 0.075, 0.075, 5, objSite.colLight, false)
