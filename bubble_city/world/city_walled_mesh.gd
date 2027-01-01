class_name CityWalledMesh
extends RefCounted
## The ring and the gatehouse of a walled block (CityWalledBlocks), on a worker thread like
## CityPeopleMesh, whose Site and parts it uses. The tower in the courtyard is one of the people's
## ordinary buildings, made there.
##
## - Houses fill their lots with no gaps, so the street side is one wall. High and low ones take
##   turns: the high ones' upper floors reach out over the low ones' roofs, and the stones along
##   each seam lock like teeth. Each people has its own windows, roof and front.
## - The gatehouse: two towers with a storey or more across between them, over a passage you can
##   drive through, its arch and its towers' tops in the people's own shape, a portcullis up in
##   the arch, lamps inside.
##
## Everything is in the builders' UV1 (metres) and Parts (stone, metal, struts), so textures and
## each people's tint go on as on any building. Small parts stay in the "details" surface.
##
## To change a people's look: _roof() and _front() for the houses, _arch_line() and _gate_tops()
## for the gate.

const Style: Dictionary = CityBuildings.WindowStyle
const PMesh: GDScript = preload("res://bubble_city/world/city_people_mesh.gd")
const EMesh: GDScript = preload("res://bubble_city/world/city_people_mesh_elves.gd")
const OMesh: GDScript = preload("res://bubble_city/world/city_people_mesh_others.gd")
const Y_SLAB: float = 0.15
const FLT_GROUND: float = 4.4
const COL_METAL: Color = Color(0.4, 0.38, 0.36, 0.0)
const COL_DARK: Color = Color(0.03, 0.03, 0.035, 0.0)
const COL_ROOF_TROLL: Color = Color(0.09, 0.075, 0.07, 0.0)
const COL_SLATE: Color = Color(0.12, 0.13, 0.15, 0.0)
const COL_GNOME_STONE: Color = Color(0.42, 0.36, 0.28, 0.0)
## How far a high house's upper floors reach over the low one beside it, metres, and how much
## higher it has to be.
const FLT_REACH_OVER: float = 1.5
const FLT_STEP_UP: float = 2.4
## How far those floors stand out from the wall below, metres.
const FLT_JETTY: float = 0.12
## How far the gate's towers stand out over the pavement, metres.
const FLT_PROUD: float = 0.7
## How far the feet of the Dark order's leaning towers spread, metres.
const FLT_LEAN: float = 0.65
## By CityPeople.Kind: their windows, and how much of a house's height is wall (the rest is roof).
const ARR_WINDOWS: Array[int] = [Style.OFFICE, Style.DECO, Style.VINE, Style.RIBBON, Style.SASH, Style.WORKS, Style.STAVE, Style.SLOT,
	Style.LANCET, Style.RUIN, Style.TEMPLE, Style.POD, Style.SHARD]
const ARR_WALL_SHARE: Array[float] = [0.95, 0.9, 0.8, 0.84, 0.76, 0.72, 0.6, 0.9, 0.7, 0.74, 0.92, 0.76, 0.74]


## Builds the lot if it is a house or the gatehouse of a walled block; false if it isn't.
static func build(objData: CityCellData, objLot: CityCellData.Lot, colLot: Color, objBig: CityMeshBuilder, objFine: CityMeshBuilder,
		objCol: CityMeshBuilder, intSeed: int, fltSeed: float) -> bool:
	if objLot.intWalled == CityWalledBlocks.Role.BASE:
		return true # The gate tower's, built whole by CityCrossingMesh.
	if objLot.intWalled != CityWalledBlocks.Role.HOUSE and objLot.intWalled != CityWalledBlocks.Role.GATE and objLot.intWalled != CityWalledBlocks.Role.WING:
		return false
	var objSite: CityPeopleMesh.Site = PMesh.site_for(objData, objLot, colLot, objBig, objFine, objCol, intSeed, fltSeed)
	if objSite == null:
		return false
	if objLot.intPeople == CityPeople.Kind.ORC:
		objSite.colWall = orc_wall(objSite)
	if objLot.intWalled == CityWalledBlocks.Role.GATE:
		_gate(objSite)
	else:
		_house(objSite, objLot)
	PMesh.finish(objSite, objData, objLot)
	return true


## Lamps along the way from the gate to the tower, two rows of them, in the people's light.
static func yard(objLot: CityCellData.Lot, objFine: CityMeshBuilder) -> void:
	if objLot.intType != CityCellData.LotType.PLAZA:
		return
	var vc2Front: Vector2 = objLot.vc2Front
	var vc2Side: Vector2 = Vector2(-vc2Front.y, vc2Front.x)
	var vc2Deep: Vector2 = PMesh._span(objLot.pckPolygon, vc2Front)
	var vc2Wide: Vector2 = PMesh._span(objLot.pckPolygon, vc2Side)
	if vc2Wide.y - vc2Wide.x < 7.0 or vc2Deep.y - vc2Deep.x < 3.0:
		return
	var colLight: Color = CityGen.people(objLot.intPeople).light_colour(3.0)
	var intRows: int = clampi(roundi((vc2Deep.y - vc2Deep.x) / 9.0), 1, 4)
	for intI: int in range(intRows):
		var fltAt: float = lerpf(vc2Deep.x, vc2Deep.y, (float(intI) + 0.5) / float(intRows))
		for fltAcross: float in [vc2Wide.x + 0.7, vc2Wide.y - 0.7]:
			var vc2P: Vector2 = vc2Front * fltAt + vc2Side * fltAcross
			if not CityGeom.contains_convex(objLot.pckPolygon, vc2P):
				continue
			objFine.set_pad_at(vc2P)
			var vc3P: Vector3 = Vector3(vc2P.x, Y_SLAB, vc2P.y)
			objFine.set_struts(objLot.intPeople)
			objFine.tube(vc3P, vc3P + Vector3(0.0, 0.5, 0.0), 0.28, 0.14, 8, COL_METAL, false)
			objFine.tube(vc3P + Vector3(0.0, 0.4, 0.0), vc3P + Vector3(0.0, 3.0, 0.0), 0.09, 0.07, 6, COL_METAL, false)
			objFine.set_people(objLot.intPeople, true)
			objFine.tube(vc3P + Vector3(0.0, 3.0, 0.0), vc3P + Vector3(0.0, 3.12, 0.0), 0.16, 0.3, 8, COL_METAL)
			objFine.tube(vc3P + Vector3(0.0, 3.62, 0.0), vc3P + Vector3(0.0, 4.0, 0.0), 0.36, 0.0, 8, COL_METAL)
			objFine.set_people(objLot.intPeople, false, CitySettings.rand01([int(vc2P.x * 10.0), int(vc2P.y * 10.0), 90]))
			objFine.tube(vc3P + Vector3(0.0, 3.1, 0.0), vc3P + Vector3(0.0, 3.64, 0.0), 0.22, 0.26, 8, colLight, false)
	objFine.set_people(CityPeople.Kind.HUMAN)
	objFine.clear_pad()


# ---------------------------------------------------------------- parts

## Raw concrete, with the odd house painted.
static func orc_wall(objSite: CityPeopleMesh.Site) -> Color:
	return PMesh.COL_CONCRETE.darkened(0.25 * objSite.roll(1)) if objSite.roll(2) < 0.7 else _orc_paint(objSite)


static func _orc_paint(objSite: CityPeopleMesh.Site) -> Color:
	var arrOdd: Array[Color] = CityGen.people(CityPeople.Kind.ORC).arrWalls
	if arrOdd.size() < 2:
		return PMesh.COL_ORC_RED
	var colOut: Color = arrOdd[1 + int(objSite.roll(3) * 0.999 * float(arrOdd.size() - 1))].srgb_to_linear().lightened(0.06)
	colOut.a = 0.0
	return colOut


## The stone their walls are trimmed with.
static func _stone_colour(objSite: CityPeopleMesh.Site) -> Color:
	match objSite.intPeople:
		CityPeople.Kind.GNOME:
			return COL_GNOME_STONE
		CityPeople.Kind.TROLL:
			return OMesh.COL_ROUGH
		CityPeople.Kind.HIGH_ELF:
			return objSite.colWall.lerp(Color(0.62, 0.55, 0.42, 0.0), 0.65)
		CityPeople.Kind.MINDFLAYER:
			return objSite.colWall.lightened(0.25)
	return objSite.colWall.lightened(0.15)


## What their walls are made of: the trolls' are planks, which the stone texture doesn't suit.
static func _wall_part(objSite: CityPeopleMesh.Site) -> int:
	return CityMeshBuilder.Part.PLAIN if objSite.intPeople == CityPeople.Kind.TROLL else CityMeshBuilder.Part.WALL


## A rectangle on the front: from fltX0 to fltX1 along it, fltZ0 (behind) to fltZ1 out from it.
static func _rect(objSite: CityPeopleMesh.Site, fltX0: float, fltX1: float, fltZ0: float, fltZ1: float) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	for vc2P: Vector2 in [Vector2(fltX0, fltZ0), Vector2(fltX1, fltZ0), Vector2(fltX1, fltZ1), Vector2(fltX0, fltZ1)]:
		pckOut.append(objSite.vc2A + objSite.vc2Along * vc2P.x + objSite.vc2Out * vc2P.y)
	return CityGeom.positive(pckOut)


## A Site for a part of a building, as if it stood on its own: its outline, its front from fltX0 to
## fltX1 on the whole one's and fltZ out from it, and its top.
static func _part_site(objSite: CityPeopleMesh.Site, pckPart: PackedVector2Array, fltX0: float, fltX1: float, fltZ: float, fltTop: float, intSalt: int) -> CityPeopleMesh.Site:
	var objOut: CityPeopleMesh.Site = CityPeopleMesh.Site.new()
	objOut.objBig = objSite.objBig
	objOut.objFine = objSite.objFine
	objOut.objTrim = objSite.objTrim
	objOut.objCol = objSite.objCol
	objOut.pckLot = pckPart
	var fltAround: float = 0.0
	for intI: int in range(pckPart.size()):
		fltAround += pckPart[intI].distance_to(pckPart[(intI + 1) % pckPart.size()])
	objOut.fltDeep = CityGeom.area(pckPart) * 2.0 / maxf(fltAround, 1.0)
	objOut.fltTop = fltTop
	objOut.fltOver = objSite.fltOver
	objOut.fltStreetWall = objSite.fltStreetWall
	objOut.vc2A = objSite.vc2A + objSite.vc2Along * fltX0 + objSite.vc2Out * fltZ
	objOut.vc2Along = objSite.vc2Along
	objOut.vc2Out = objSite.vc2Out
	objOut.fltFront = fltX1 - fltX0
	objOut.fltDoor = objSite.fltDoor - fltX0
	objOut.colWall = objSite.colWall
	objOut.colLight = objSite.colLight
	objOut.intPeople = objSite.intPeople
	objOut.fltLit = objSite.fltLit
	objOut.fltSeed = objSite.fltSeed
	objOut.intSeed = CitySettings.hash_ints([objSite.intSeed, intSalt])
	return objOut


## A steep roof with a ridge: gable ends to the street, or (bolLevel) its eaves.
static func _ridge(objSite: CityPeopleMesh.Site, fltY0: float, fltY1: float, colRoof: Color, bolLevel: bool) -> void:
	var vc2Dir: Vector2 = objSite.vc2Out if bolLevel else objSite.vc2Along
	var vc2Span: Vector2 = PMesh._span(objSite.pckLot, vc2Dir)
	var fltMid: float = (vc2Span.x + vc2Span.y) * 0.5
	var fltSlope: float = (fltY1 - fltY0) / maxf((vc2Span.y - vc2Span.x) * 0.5, 0.5)
	for fltSide: float in [-1.0, 1.0]:
		var pckHalf: PackedVector2Array = CityGeom.clip_half_plane(objSite.pckLot, -vc2Dir * fltSide, -fltMid * fltSide)
		PMesh._wedge(objSite.objBig, pckHalf, fltY0, fltY0 + 0.05, -vc2Dir * fltSide, -(vc2Span.y if fltSide > 0.0 else -vc2Span.x), fltSlope, objSite.colWall, colRoof,
			objSite.objBig.intPart)


# ---------------------------------------------------------------- houses

static func _house(objSite: CityPeopleMesh.Site, objLot: CityCellData.Lot) -> void:
	var fltH: float = objSite.fltTop - Y_SLAB
	var fltShare: float = ARR_WALL_SHARE[objSite.intPeople]
	var fltEave: float = Y_SLAB + fltH * fltShare
	var intStyle: int = ARR_WINDOWS[objSite.intPeople]
	var intPart: int = _wall_part(objSite)
	objSite.fltStreetWall = fltEave - Y_SLAB
	# The upper floors reach out over a lower neighbour's walls, on either side.
	var arrOver: Array[float] = [0.0, 0.0]
	var fltJoin: float = 0.0
	for intI: int in range(2):
		var fltBeside: float = objLot.vc2Beside[intI]
		if fltBeside > 0.0 and fltBeside * fltShare < fltEave - Y_SLAB - FLT_STEP_UP:
			arrOver[intI] = FLT_REACH_OVER
			fltJoin = maxf(fltJoin, Y_SLAB + fltBeside * fltShare)
	var objTop: CityPeopleMesh.Site = objSite
	if fltJoin > 0.0:
		var pckUpper: PackedVector2Array = PackedVector2Array()
		for vc2P: Vector2 in objSite.pckLot:
			var fltX: float = (vc2P - objSite.vc2A).dot(objSite.vc2Along)
			# Only the ends that meet a neighbour square on: a corner is cut on the slant.
			if arrOver[0] > 0.0 and fltX < 0.05:
				vc2P -= objSite.vc2Along * arrOver[0]
			elif arrOver[1] > 0.0 and fltX > objSite.fltFront - 0.05:
				vc2P += objSite.vc2Along * arrOver[1]
			pckUpper.append(vc2P)
		# A little proud of the ring's line, so the end over a neighbour is never level with its gable.
		pckUpper = PMesh._inset(pckUpper, -FLT_JETTY)
		PMesh._mass(objSite, objSite.pckLot, Y_SLAB, fltJoin, objSite.colWall, intStyle, true, Vector2.ZERO, intPart)
		PMesh._mass(objSite, pckUpper, fltJoin, fltEave, objSite.colWall, intStyle, true, Vector2.ZERO, intPart)
		# What it stands on, out over the neighbours.
		PMesh._stone(objSite, objSite.objBig)
		objSite.objBig.intPart = intPart if intPart == CityMeshBuilder.Part.PLAIN else CityMeshBuilder.Part.TRIM
		PMesh._slab(objSite.objBig, PMesh._inset(pckUpper, -0.14), fltJoin - 0.3, fltJoin + 0.15, _stone_colour(objSite))
		objTop = _part_site(objSite, pckUpper, -arrOver[0] - FLT_JETTY, objSite.fltFront + arrOver[1] + FLT_JETTY, FLT_JETTY, objSite.fltTop, 1)
	else:
		PMesh._mass(objSite, objSite.pckLot, Y_SLAB, fltEave, objSite.colWall, intStyle, true, Vector2.ZERO, intPart)
	_roof(objTop, fltEave, objLot)
	_front(objSite, fltEave)
	_seam(objSite, objLot, fltShare)
	_back(objSite)


## Stones across the seam with the next house, long and short in turn, like fingers locked.
static func _seam(objSite: CityPeopleMesh.Site, objLot: CityCellData.Lot, fltShare: float) -> void:
	if objLot.vc2Beside.y <= 0.0:
		return
	var objOut: CityMeshBuilder = objSite.objFine
	PMesh._stone(objSite, objOut)
	if objSite.intPeople == CityPeople.Kind.TROLL:
		objOut.intPart = CityMeshBuilder.Part.PLAIN
	var fltTo: float = Y_SLAB + minf(objLot.vc2Beside.y, objLot.fltHeight) * fltShare - 0.5
	var fltEach: float = 0.95
	var intStones: int = clampi(floori((fltTo - Y_SLAB) / fltEach), 0, 14)
	var colStone: Color = _stone_colour(objSite)
	for intI: int in range(intStones):
		var fltY: float = Y_SLAB + fltEach * float(intI)
		var fltSide: float = 0.35 if intI % 2 == 0 else -0.35
		PMesh._fin(objOut, objSite.vc2A + objSite.vc2Along * (objSite.fltFront + fltSide), objSite.vc2Along, objSite.vc2Out, 1.1, 0.16 if intI % 2 == 0 else 0.12,
			fltY, fltY + fltEach - 0.05, colStone.darkened(0.12 * float(intI % 2)))


## The courtyard side: a back door with a lamp.
static func _back(objSite: CityPeopleMesh.Site) -> void:
	var fltIn: float = -INF
	var vc2A: Vector2 = Vector2.ZERO
	var vc2B: Vector2 = Vector2.ZERO
	for intI: int in range(objSite.pckLot.size()):
		var vc2P: Vector2 = objSite.pckLot[intI]
		var vc2Q: Vector2 = objSite.pckLot[(intI + 1) % objSite.pckLot.size()]
		var vc2D: Vector2 = vc2Q - vc2P
		if vc2D.length() < 2.6 or Vector2(vc2D.y, -vc2D.x).normalized().dot(-objSite.vc2Out) < 0.95:
			continue
		if vc2D.length() > fltIn:
			fltIn = vc2D.length()
			vc2A = vc2P
			vc2B = vc2Q
	if fltIn < 0.0:
		return
	var vc2Mid: Vector2 = (vc2A + vc2B) * 0.5
	var vc2Along: Vector2 = (vc2B - vc2A).normalized()
	var objOut: CityMeshBuilder = objSite.objFine
	objOut.set_people(CityPeople.Kind.HUMAN)
	objOut.intPart = CityMeshBuilder.Part.PLAIN
	PMesh._fin(objOut, vc2Mid, vc2Along, -objSite.vc2Out, 1.2, 0.08, Y_SLAB, Y_SLAB + 2.3, COL_DARK)
	PMesh._light(objSite, objOut, 11)
	PMesh._fin(objOut, vc2Mid, vc2Along, -objSite.vc2Out, 0.4, 0.3, Y_SLAB + 2.6, Y_SLAB + 2.8, objSite.colLight, true)


## The street side, by people: what goes round the door and up the wall.
static func _front(objSite: CityPeopleMesh.Site, fltEave: float) -> void:
	match objSite.intPeople:
		CityPeople.Kind.DWARF:
			PMesh._dwarf_front(objSite)
		CityPeople.Kind.ORC:
			PMesh._orc_foot(objSite, objSite.colWall)
		CityPeople.Kind.GOBLIN:
			PMesh._goblin_front(objSite, fltEave)
		CityPeople.Kind.ELF:
			EMesh._elf_door(objSite)
		CityPeople.Kind.HIGH_ELF:
			EMesh._high_elf_front(objSite, _stone_colour(objSite))
		CityPeople.Kind.DARK_ELF, CityPeople.Kind.UNDEAD:
			EMesh._gothic_door(objSite, _stone_colour(objSite), objSite.intPeople == CityPeople.Kind.UNDEAD)
		CityPeople.Kind.TROLL:
			OMesh._troll_porch(objSite, COL_ROOF_TROLL)
		CityPeople.Kind.GNOME:
			OMesh._gnome_bays(objSite, fltEave, COL_GNOME_STONE)
		CityPeople.Kind.MINDFLAYER:
			OMesh._mindflayer_front(objSite, Y_SLAB + FLT_GROUND, _stone_colour(objSite))


## A house's top, by people. Every other house has the grander one.
static func _roof(objSite: CityPeopleMesh.Site, fltEave: float, objLot: CityCellData.Lot) -> void:
	var objBig: CityMeshBuilder = objSite.objBig
	var objTrim: CityMeshBuilder = objSite.objTrim
	var colStone: Color = _stone_colour(objSite)
	var fltLeft: float = objSite.fltTop - fltEave
	var fltMid: float = objSite.fltFront * 0.5
	var bolGrand: bool = objLot.intIndex % 2 == 1
	var pckLot: PackedVector2Array = objSite.pckLot
	PMesh._stone(objSite, objBig)
	match objSite.intPeople:
		CityPeople.Kind.DWARF:
			PMesh._slab(objBig, PMesh._inset(pckLot, -0.18), fltEave - 0.6, fltEave + 0.25, colStone)
			PMesh._dwarf_fins(objSite, pckLot, Y_SLAB + FLT_GROUND, fltEave, colStone, 0)
			if bolGrand:
				PMesh._dwarf_sunburst(objSite, fltEave)
			else:
				# A stepped parapet, the brass on its top step.
				for intI: int in range(2):
					var fltHalf: float = objSite.fltFront * (0.3 - 0.13 * float(intI))
					PMesh._stone(objSite, objBig)
					PMesh._slab(objBig, _rect(objSite, fltMid - fltHalf, fltMid + fltHalf, -0.7, 0.1), fltEave + 0.2, fltEave + 0.2 + (fltLeft + 0.6) * (0.55 + 0.45 * float(intI)), colStone, false)
				PMesh._metal(objSite, objBig)
				PMesh._slab(objBig, _rect(objSite, fltMid - objSite.fltFront * 0.19, fltMid + objSite.fltFront * 0.19, -0.8, 0.2), fltEave + 0.8 + fltLeft, fltEave + 1.05 + fltLeft, COL_METAL)
		CityPeople.Kind.ORC:
			PMesh._slab(objBig, PMesh._inset(pckLot, -0.45), fltEave - 1.1, fltEave + 0.1, objSite.colWall.lightened(0.08))
			PMesh._orc_blades(objSite, pckLot, Y_SLAB + FLT_GROUND, fltEave - 1.1, objSite.colWall)
			# Blocks along the parapet, like teeth.
			var intTeeth: int = maxi(2, roundi(objSite.fltFront / 3.2))
			PMesh._stone(objSite, objBig)
			for intI: int in range(intTeeth):
				var fltX: float = objSite.fltFront * (float(intI) + 0.5) / float(intTeeth)
				PMesh._slab(objBig, _rect(objSite, fltX - 0.85, fltX + 0.85, -1.0, 0.4), fltEave, objSite.fltTop, objSite.colWall.lightened(0.08), false)
			PMesh._light(objSite, objBig, 1)
			PMesh._slab(objBig, PMesh._inset(pckLot, -0.08), fltEave - 1.45, fltEave - 1.25, objSite.colLight, false)
			if bolGrand:
				PMesh._checks(objSite, objBig)
				var fltWide: float = maxf(2.0, floorf(objSite.fltFront * 0.4))
				PMesh._square_panel(objSite, fltMid - fltWide * 0.5, fltEave - 5.0, fltWide, 3.0, PMesh.COL_ORC_PALE if objSite.roll(4) < 0.6 else PMesh.COL_ORC_RED.lightened(0.1), 0.7)
		CityPeople.Kind.GOBLIN:
			PMesh._metal(objSite, objBig)
			PMesh._slab(objBig, PMesh._inset(pckLot, -0.15), fltEave - 0.35, fltEave + 0.05, COL_METAL)
			PMesh._goblin_sawtooth(objSite, fltEave)
			if bolGrand:
				PMesh._goblin_roof(objSite, pckLot, fltEave)
		CityPeople.Kind.ELF:
			PMesh._slab(objBig, PMesh._inset(pckLot, -0.25), fltEave - 0.4, fltEave + 0.15, colStone)
			PMesh._light(objSite, objBig)
			PMesh._slab(objBig, PMesh._inset(pckLot, -0.29), fltEave - 0.18, fltEave - 0.06, objSite.colLight, false)
			if bolGrand:
				EMesh._elf_gable(objSite, fltEave + 0.1, fltLeft, 0.0, colStone)
			else:
				var vc2C: Vector2 = CityGeom.centroid(pckLot)
				PMesh._metal(objSite, objBig)
				EMesh._bell(objBig, Vector3(vc2C.x, fltEave, vc2C.y), objSite.fltDeep * 0.62, fltLeft * 1.8, 12, COL_METAL)
		CityPeople.Kind.HIGH_ELF:
			PMesh._light(objSite, objBig, 2)
			PMesh._slab(objBig, PMesh._inset(pckLot, -0.05), fltEave - 0.5, fltEave - 0.3, objSite.colLight * Color(1.0, 1.0, 1.0, 0.6), false)
			var intTrays: int = floori((fltEave - Y_SLAB - FLT_GROUND) / 3.6)
			PMesh._stone(objSite, objBig)
			for intI: int in range(intTrays + 1):
				# A neighbour's trays run into these: never at quite the same height.
				var fltY: float = Y_SLAB + FLT_GROUND + 3.6 * float(intI) + (0.08 if bolGrand else 0.0)
				if fltY + 1.0 < fltEave:
					# From the wall out, not inside it: their ends would be level with the house's sides.
					PMesh._slab(objBig, _rect(objSite, 0.0, objSite.fltFront, 0.0, 0.75), fltY - 0.25, fltY + 0.75, colStone)
			EMesh._high_elf_roof(objSite, pckLot, fltEave, colStone)
		CityPeople.Kind.DARK_ELF, CityPeople.Kind.UNDEAD:
			var bolRuin: bool = objSite.intPeople == CityPeople.Kind.UNDEAD
			PMesh._slab(objBig, PMesh._inset(pckLot, -0.16), fltEave - 0.45, fltEave + 0.15, colStone)
			EMesh._buttresses(objSite, pckLot, Y_SLAB, fltEave, colStone, 0, bolRuin)
			if bolRuin and not bolGrand:
				EMesh._broken_wall(objSite, pckLot, fltEave + 0.1, fltLeft, 0)
			elif bolGrand:
				EMesh._gothic_front(objSite, fltEave, colStone, bolRuin)
			else:
				objBig.intPart = CityMeshBuilder.Part.ROOF
				_ridge(objSite, fltEave + 0.1, objSite.fltTop, colStone.darkened(0.25), true)
		CityPeople.Kind.TROLL:
			PMesh._slab(objBig, PMesh._inset(pckLot, -0.15), Y_SLAB, Y_SLAB + 0.8, OMesh.COL_ROUGH, false)
			OMesh._troll_posts(objSite, pckLot, Y_SLAB, fltEave, 0)
			PMesh._timber(objBig)
			_ridge(objSite, fltEave, objSite.fltTop, COL_ROOF_TROLL, not bolGrand)
			PMesh._light(objSite, objBig, 1)
			PMesh._slab(objBig, PMesh._inset(pckLot, -0.05), fltEave - 0.6, fltEave - 0.45, objSite.colLight * Color(1.0, 1.0, 1.0, 0.5), false)
			if bolGrand:
				_prows(objSite, fltEave, objSite.fltTop)
		CityPeople.Kind.GNOME:
			PMesh._slab(objBig, PMesh._inset(pckLot, -0.22), fltEave - 0.5, fltEave + 0.1, colStone)
			var pckTop: PackedVector2Array = PMesh._inset(pckLot, minf(objSite.fltDeep * 0.22, 1.8))
			if pckTop.size() == pckLot.size():
				objBig.intPart = CityMeshBuilder.Part.ROOF
				OMesh._skirt(objBig, PMesh._inset(pckLot, 0.05), fltEave + 0.1, pckTop, objSite.fltTop, COL_SLATE)
				objBig.flat(pckTop, objSite.fltTop, COL_SLATE)
				PMesh._metal(objSite, objTrim)
				PMesh._slab(objTrim, PMesh._inset(pckTop, -0.08), objSite.fltTop - 0.12, objSite.fltTop + 0.12, COL_METAL, false)
				OMesh._gnome_works(objSite, pckTop, objSite.fltTop)
			if bolGrand:
				OMesh._gnome_gable(objSite, fltEave, colStone)
		CityPeople.Kind.MINDFLAYER:
			var intFloors: int = maxi(1, roundi((fltEave - Y_SLAB - FLT_GROUND) / 4.0))
			for intI: int in range(intFloors + 1):
				# Lips in waves, each floor's against the one below.
				var fltY: float = lerpf(Y_SLAB + FLT_GROUND, fltEave, float(intI) / float(intFloors))
				var objLip: CityMeshBuilder = objBig if intI == intFloors else objTrim
				PMesh._stone(objSite, objLip)
				PMesh._slab(objLip, EMesh._bow(objSite, 0.2, objSite.fltFront - 0.2, -0.3, 0.75 + 0.5 * sin(float(intI) * 1.9 + objSite.fltSeed * 6.0), 6), fltY - 0.35, fltY + 0.3, colStone)
			OMesh._mindflayer_hump(objSite, pckLot, fltEave, colStone)
		CityPeople.Kind.DARK_ORDER:
			var pckLip: PackedVector2Array = PMesh._inset(pckLot, -0.35)
			OMesh._skirt(objBig, pckLot, fltEave - 0.9, pckLip, fltEave - 0.05, objSite.colWall.lightened(0.1))
			PMesh._metal(objSite, objBig)
			PMesh._slab(objBig, pckLip, fltEave - 0.05, fltEave + 0.25, COL_METAL)
			OMesh._order_blades(objSite, pckLot, Y_SLAB + FLT_GROUND, fltEave - 0.9)
			var vc2C: Vector2 = CityGeom.centroid(pckLot)
			var pckCap: PackedVector2Array = PMesh._inset(pckLot, objSite.fltDeep * 0.35)
			if bolGrand and pckCap.size() >= 3:
				PMesh._metal(objSite, objBig)
				OMesh._peak(objBig, pckCap, fltEave + 0.25, Vector3(vc2C.x, objSite.fltTop + 1.6, vc2C.y), COL_METAL)
		CityPeople.Kind.OTHERWORLD:
			# Cut off at a slant, each its own way.
			var vc2Dir: Vector2 = (objSite.vc2Along * (1.0 if bolGrand else -1.0) + objSite.vc2Out * (objSite.roll(5) - 0.5)).normalized()
			var vc2Span: Vector2 = PMesh._span(pckLot, vc2Dir)
			objBig.intPart = CityMeshBuilder.Part.WALL
			PMesh._wedge(objBig, pckLot, fltEave, fltEave + 0.1, vc2Dir, vc2Span.x, fltLeft / maxf(vc2Span.y - vc2Span.x, 1.0), objSite.colWall, objSite.colWall.darkened(0.45),
				CityMeshBuilder.Part.METAL)
			PMesh._light(objSite, objBig, 1)
			PMesh._slab(objBig, PMesh._inset(pckLot, -0.05), fltEave - 0.3, fltEave - 0.1, objSite.colLight * Color(1.0, 1.0, 1.0, 0.6), false)
			if objLot.intIndex % 3 == 0:
				OMesh._otherworld_blades(objSite, Y_SLAB + FLT_GROUND)


## Boards up a gable, crossing over its point like a dragon ship's prows.
static func _prows(objSite: CityPeopleMesh.Site, fltY0: float, fltY1: float) -> void:
	PMesh._timber(objSite.objTrim)
	var fltHalf: float = objSite.fltFront * 0.5
	for fltSide: float in [-1.0, 1.0]:
		var arrAt: Array[Vector3] = []
		for vc2P: Vector2 in [Vector2(1.04, -0.05), Vector2(0.0, 1.03), Vector2(-0.16, 1.25), Vector2(-0.32, 1.32), Vector2(-0.4, 1.2)]:
			arrAt.append(objSite.at(fltHalf + fltSide * vc2P.x * fltHalf, lerpf(fltY0, fltY1, vc2P.y), 0.15))
		EMesh._vine(objSite.objTrim, arrAt, 0.24, 0.1, 4, PMesh.COL_TIMBER)


# ---------------------------------------------------------------- the gatehouse

static func _gate(objSite: CityPeopleMesh.Site) -> void:
	# The way through: wide and high enough for the car, with room over it for the arch.
	var fltWay: float = clampf(objSite.fltFront * 0.38, 4.8, 7.2)
	if objSite.intPeople == CityPeople.Kind.DARK_ORDER:
		fltWay += 2.0 * FLT_LEAN # Their pylons' feet spread into it.
	var fltArch: float = Y_SLAB + clampf(fltWay * 1.2, 5.8, 8.2)
	_gatehouse(objSite, fltWay, fltArch, Y_SLAB + maxf((objSite.fltTop - Y_SLAB) * 0.72, fltArch + 4.0), true)


## The gatehouse over a way fltWay wide, its underside at fltArch and the top of its floors at
## fltMidTop. bolTopped: those end in something of their own; otherwise they are left flat, for
## something to stand on.
static func _gatehouse(objSite: CityPeopleMesh.Site, fltWay: float, fltArch: float, fltMidTop: float, bolTopped: bool) -> void:
	var fltW: float = objSite.fltFront
	var fltDeep: float = PMesh._span(objSite.pckLot, objSite.vc2Out).y - PMesh._span(objSite.pckLot, objSite.vc2Out).x
	var fltH: float = objSite.fltTop - Y_SLAB
	var fltX0: float = (fltW - fltWay) * 0.5
	var fltX1: float = fltX0 + fltWay
	var intStyle: int = ARR_WINDOWS[objSite.intPeople]
	var intPart: int = _wall_part(objSite)
	var colStone: Color = _stone_colour(objSite)
	objSite.fltStreetWall = fltMidTop - Y_SLAB
	var arrTowers: Array[PackedVector2Array] = [_rect(objSite, 0.0, fltX0, -fltDeep, FLT_PROUD), _rect(objSite, fltX1, fltW, -fltDeep, FLT_PROUD)]
	# The towers' shafts stop short of their tops, by people (_gate_tops).
	var fltShaft: float = Y_SLAB + fltH * 0.84
	for intI: int in range(2):
		PMesh._mass(objSite, arrTowers[intI], Y_SLAB, fltArch + 0.8, objSite.colWall, Style.NONE, true, Vector2.ZERO, intPart)
		PMesh._mass(objSite, arrTowers[intI], fltArch + 0.8, fltShaft, objSite.colWall, intStyle, true, Vector2.ZERO, intPart)
		# A heavy foot, and a course where the windows start.
		PMesh._stone(objSite, objSite.objBig)
		PMesh._slab(objSite.objBig, PMesh._inset(arrTowers[intI], -0.12), Y_SLAB, Y_SLAB + 0.9, colStone, false)
		PMesh._slab(objSite.objBig, PMesh._inset(arrTowers[intI], -0.16), fltArch + 0.6, fltArch + 1.0, colStone)
	# The floors across between them, a little in from the towers' backs, and the underside you drive beneath.
	var pckMid: PackedVector2Array = _rect(objSite, fltX0, fltX1, 0.1 - fltDeep, 0.0)
	PMesh._mass(objSite, pckMid, fltArch, fltMidTop, objSite.colWall, intStyle, true, Vector2.ZERO, intPart)
	PMesh._stone(objSite, objSite.objBig)
	PMesh._slab(objSite.objBig, _rect(objSite, fltX0 - 0.03, fltX1 + 0.03, -fltDeep - 0.03, 0.03), fltArch - 0.02, fltArch + 0.1, colStone.darkened(0.2))
	PMesh._slab(objSite.objBig, _rect(objSite, fltX0, fltX1, -0.4, 0.3), fltArch + 0.6, fltArch + 1.0, colStone)
	_arch(objSite, fltX0, fltX1, fltDeep, fltArch, colStone)
	_portcullis(objSite, fltX0, fltX1, fltArch)
	_gate_lamps(objSite, fltX0, fltX1, fltDeep, fltArch)
	_gate_tops(objSite, arrTowers, pckMid, fltX0, fltX1, fltShaft, fltMidTop, fltDeep, colStone, bolTopped)


## The arch's shape, by people: from the left foot to the right, x from -1 to 1 across the way and y
## from 0 (where it leaves the wall) to 1 (the underside).
static func _arch_line(intPeople: int) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	match intPeople:
		CityPeople.Kind.DWARF:
			return PackedVector2Array([Vector2(-1.0, 0.0), Vector2(-1.0, 0.25), Vector2(-0.8, 0.25), Vector2(-0.8, 0.6), Vector2(-0.55, 0.6), Vector2(-0.55, 1.0),
				Vector2(0.55, 1.0), Vector2(0.55, 0.6), Vector2(0.8, 0.6), Vector2(0.8, 0.25), Vector2(1.0, 0.25), Vector2(1.0, 0.0)])
		CityPeople.Kind.ORC, CityPeople.Kind.HIGH_ELF:
			return PackedVector2Array([Vector2(-1.0, 0.85), Vector2(-0.88, 1.0), Vector2(0.88, 1.0), Vector2(1.0, 0.85)])
		CityPeople.Kind.GOBLIN:
			return PackedVector2Array([Vector2(-1.0, 0.1), Vector2(-0.62, 1.0), Vector2(0.62, 1.0), Vector2(1.0, 0.1)])
		CityPeople.Kind.DARK_ORDER:
			return PackedVector2Array([Vector2(-1.0, -0.95), Vector2(-0.72, 1.0), Vector2(0.72, 1.0), Vector2(1.0, -0.95)])
		CityPeople.Kind.OTHERWORLD:
			return PackedVector2Array([Vector2(-1.0, 0.0), Vector2(-0.45, 0.45), Vector2(0.5, 1.0), Vector2(1.0, 0.7)])
	const INT_STEPS: int = 12
	for intI: int in range(INT_STEPS + 1):
		var fltT: float = -cos(PI * float(intI) / float(INT_STEPS))
		var fltY: float = sqrt(maxf(1.0 - fltT * fltT, 0.0))
		match intPeople:
			CityPeople.Kind.DARK_ELF, CityPeople.Kind.UNDEAD, CityPeople.Kind.TROLL:
				# Two arcs to a point.
				fltY = sqrt(maxf(1.0 - pow((absf(fltT) + 0.7) / 1.7, 2.0), 0.0)) / sqrt(1.0 - pow(0.7 / 1.7, 2.0))
			CityPeople.Kind.MINDFLAYER:
				fltY = 1.0 - fltT * fltT
			CityPeople.Kind.GNOME:
				fltY = 0.45 + 0.55 * fltY
		pckOut.append(Vector2(fltT, fltY))
	return pckOut


## Fills in over the arch, front and back, lines its underside all the way through, and runs a rib and a
## line of light round it on both faces. It leaves the walls at fltSpringAt (NAN: about half way up);
## bolFeet: the ribs run on down to the ground.
static func _arch(objSite: CityPeopleMesh.Site, fltX0: float, fltX1: float, fltDeep: float, fltTop: float, colStone: Color, fltSpringAt: float = NAN,
		bolFeet: bool = true) -> void:
	var objBig: CityMeshBuilder = objSite.objBig
	var fltMid: float = (fltX0 + fltX1) * 0.5
	var fltHalf: float = (fltX1 - fltX0) * 0.5
	var fltSpring: float = lerpf(Y_SLAB, fltTop, 0.52) if is_nan(fltSpringAt) else fltSpringAt
	# Somewhere under the arch, which its underside faces.
	var fltUnder: float = minf(Y_SLAB, fltSpring - 4.0)
	var vc3Out: Vector3 = Vector3(objSite.vc2Out.x, 0.0, objSite.vc2Out.y)
	var arrLine: Array[Vector2] = []
	for vc2P: Vector2 in _arch_line(objSite.intPeople):
		arrLine.append(Vector2(fltMid + vc2P.x * fltHalf, lerpf(fltSpring, fltTop, vc2P.y)))
	for intI: int in range(arrLine.size() - 1):
		var vc2P: Vector2 = arrLine[intI]
		var vc2Q: Vector2 = arrLine[intI + 1]
		PMesh._stone(objSite, objBig)
		if vc2Q.x - vc2P.x > 0.01 and (fltTop - vc2P.y > 0.01 or fltTop - vc2Q.y > 0.01):
			for fltZ: float in [0.0, -fltDeep]:
				objBig.quad_out(objSite.at(vc2P.x, vc2P.y, fltZ), objSite.at(vc2Q.x, vc2Q.y, fltZ), objSite.at(vc2Q.x, fltTop, fltZ), objSite.at(vc2P.x, fltTop, fltZ),
					vc3Out * (1.0 if fltZ == 0.0 else -1.0), colStone)
		if vc2P.y > fltTop - 0.01 and vc2Q.y > fltTop - 0.01:
			continue # The underside itself.
		if absf(vc2Q.x - vc2P.x) < 0.01 and absf(absf(vc2P.x - fltMid) - fltHalf) < 0.01:
			continue # The tower's own wall.
		var vc3Way: Vector3 = objSite.at(vc2Q.x, vc2Q.y, 0.0) - objSite.at(vc2P.x, vc2P.y, 0.0)
		var vc3In: Vector3 = vc3Way.cross(vc3Out)
		if vc3In.dot(objSite.at(fltMid, fltUnder, 0.0) - objSite.at((vc2P.x + vc2Q.x) * 0.5, (vc2P.y + vc2Q.y) * 0.5, 0.0)) < 0.0:
			vc3In = -vc3In
		objBig.quad_out(objSite.at(vc2P.x, vc2P.y, 0.0), objSite.at(vc2Q.x, vc2Q.y, 0.0), objSite.at(vc2Q.x, vc2Q.y, -fltDeep), objSite.at(vc2P.x, vc2P.y, -fltDeep),
			vc3In, colStone.darkened(0.2))
	for fltFace: float in [0.0, -fltDeep]:
		var fltSign: float = 1.0 if fltFace == 0.0 else -1.0
		var arrRib: Array[Vector3] = []
		var arrGlow: Array[Vector3] = []
		if bolFeet:
			arrRib.append(objSite.at(fltX0 + 0.05, Y_SLAB, fltFace + 0.1 * fltSign))
			arrGlow.append(objSite.at(fltX0 + 0.05, Y_SLAB + 0.9, fltFace + 0.34 * fltSign))
		for vc2P: Vector2 in arrLine:
			arrRib.append(objSite.at(vc2P.x, vc2P.y, fltFace + 0.1 * fltSign))
			arrGlow.append(objSite.at(vc2P.x, vc2P.y, fltFace + 0.34 * fltSign))
		if bolFeet:
			arrRib.append(objSite.at(fltX1 - 0.05, Y_SLAB, fltFace + 0.1 * fltSign))
			arrGlow.append(objSite.at(fltX1 - 0.05, Y_SLAB + 0.9, fltFace + 0.34 * fltSign))
		PMesh._metal(objSite, objSite.objTrim)
		if objSite.intPeople == CityPeople.Kind.TROLL:
			PMesh._timber(objSite.objTrim)
		EMesh._vine(objSite.objTrim, arrRib, 0.26, 0.26, 6, COL_METAL if objSite.intPeople != CityPeople.Kind.TROLL else PMesh.COL_TIMBER)
		PMesh._light(objSite, objSite.objBig if fltSign > 0.0 else objSite.objFine, 2)
		EMesh._vine(objSite.objBig if fltSign > 0.0 else objSite.objFine, arrGlow, 0.06, 0.06, 4, objSite.colLight)


## How high the arch's underside is at a spot across the way (-1 to 1), 0 to 1 as in _arch_line().
static func _arch_at(pckLine: PackedVector2Array, fltT: float) -> float:
	for intI: int in range(pckLine.size() - 1):
		if fltT >= pckLine[intI].x and fltT < pckLine[intI + 1].x:
			return lerpf(pckLine[intI].y, pckLine[intI + 1].y, (fltT - pckLine[intI].x) / (pckLine[intI + 1].x - pckLine[intI].x))
	return 0.0


## The portcullis, drawn up into the arch: only its points show.
static func _portcullis(objSite: CityPeopleMesh.Site, fltX0: float, fltX1: float, fltTop: float) -> void:
	var objOut: CityMeshBuilder = objSite.objFine
	var pckLine: PackedVector2Array = _arch_line(objSite.intPeople)
	var fltSpring: float = lerpf(Y_SLAB, fltTop, 0.52)
	var fltFoot: float = fltTop - 1.3
	var intBars: int = maxi(5, roundi((fltX1 - fltX0) / 0.75))
	PMesh._struts(objSite, objOut)
	for intI: int in range(1, intBars):
		var fltT: float = float(intI) / float(intBars)
		var fltHead: float = lerpf(fltSpring, fltTop, _arch_at(pckLine, fltT * 2.0 - 1.0))
		if fltHead < fltFoot + 0.3:
			continue
		var fltX: float = lerpf(fltX0, fltX1, fltT)
		objOut.tube(objSite.at(fltX, fltFoot, -1.4), objSite.at(fltX, fltHead + 0.1, -1.4), 0.08, 0.08, 4, COL_METAL, false)
		objOut.tube(objSite.at(fltX, fltFoot, -1.4), objSite.at(fltX, fltFoot - 0.35, -1.4), 0.1, 0.0, 4, COL_METAL, false)


## Lamps down both walls of the passage.
static func _gate_lamps(objSite: CityPeopleMesh.Site, fltX0: float, fltX1: float, fltDeep: float, fltTop: float) -> void:
	var objOut: CityMeshBuilder = objSite.objFine
	var fltY: float = minf(lerpf(Y_SLAB, fltTop, 0.45), 3.2)
	var intLamps: int = maxi(1, roundi(fltDeep / 5.0))
	for intI: int in range(intLamps):
		var fltZ: float = -fltDeep * (float(intI) + 0.5) / float(intLamps)
		for fltX: float in [fltX0 + 0.12, fltX1 - 0.12]:
			PMesh._metal(objSite, objOut)
			PMesh._front_box(objSite, objOut, Vector3(fltX, fltY - 0.35, fltZ), Vector3(0.3, 0.12, 0.4), COL_METAL)
			PMesh._light(objSite, objOut, 3 + intI)
			PMesh._front_box(objSite, objOut, Vector3(fltX, fltY, fltZ), Vector3(0.24, 0.6, 0.3), objSite.colLight)


## What the gatehouse ends in, by people: the tops of its two towers and of the floors between them.
static func _gate_tops(objSite: CityPeopleMesh.Site, arrTowers: Array[PackedVector2Array], pckMid: PackedVector2Array, fltX0: float, fltX1: float, fltShaft: float,
		fltMidTop: float, fltDeep: float, colStone: Color, bolTopped: bool) -> void:
	var objBig: CityMeshBuilder = objSite.objBig
	var fltW: float = objSite.fltFront
	var fltMid: float = fltW * 0.5
	var fltTop: float = objSite.fltTop
	var fltLeft: float = fltTop - fltShaft
	var vc3Out: Vector3 = Vector3(objSite.vc2Out.x, 0.0, objSite.vc2Out.y)
	var vc3Along: Vector3 = Vector3(objSite.vc2Along.x, 0.0, objSite.vc2Along.y)
	# The towers and the middle as buildings of their own, for the parts that work on those.
	var arrSites: Array[CityPeopleMesh.Site] = [_part_site(objSite, arrTowers[0], 0.0, fltX0, FLT_PROUD, fltTop, 21), _part_site(objSite, arrTowers[1], fltX1, fltW, FLT_PROUD, fltTop, 22)]
	var objMid: CityPeopleMesh.Site = _part_site(objSite, pckMid, fltX0, fltX1, 0.0, fltMidTop + fltLeft, 23)
	var fltHalf: float = fltX0 * 0.5
	# Over the arch, where a sign or an emblem goes.
	var fltMark: float = (lerpf(Y_SLAB, fltMidTop, 0.5) + fltMidTop) * 0.5
	for intI: int in range(2):
		var objTower: CityPeopleMesh.Site = arrSites[intI]
		var pckTower: PackedVector2Array = arrTowers[intI]
		var vc2C: Vector2 = CityGeom.centroid(pckTower)
		var vc3C: Vector3 = Vector3(vc2C.x, fltShaft, vc2C.y)
		var fltSide: float = -1.0 if intI == 0 else 1.0
		PMesh._stone(objSite, objBig)
		match objSite.intPeople:
			CityPeople.Kind.DWARF:
				PMesh._slab(objBig, PMesh._inset(pckTower, -0.3), fltShaft - 0.7, fltShaft + 0.25, colStone)
				PMesh._dwarf_fins(objTower, pckTower, Y_SLAB + 0.9, fltShaft, colStone, 0)
				PMesh._dwarf_crown(objTower, PMesh._inset(pckTower, 0.3), fltShaft)
			CityPeople.Kind.ORC:
				PMesh._slab(objBig, PMesh._inset(pckTower, -0.5), fltShaft - 1.2, fltTop, objSite.colWall.lightened(0.08))
				PMesh._light(objSite, objBig, 5)
				PMesh._slab(objBig, PMesh._inset(pckTower, -0.08), fltShaft - 1.6, fltShaft - 1.35, objSite.colLight, false)
				PMesh._orc_roof_tusks(objTower, pckTower, fltTop)
				# A pair of great tusks rising either side of the way in.
				PMesh._stone(objSite, objBig)
				PMesh._tusk(objBig, objSite.at(fltMid + fltSide * ((fltX1 - fltX0) * 0.5 + 0.55), Y_SLAB, FLT_PROUD + 0.4), (Vector3.UP + vc3Along * fltSide * 0.3).normalized(),
					(Vector3.UP * 0.5 - vc3Along * fltSide).normalized(), 7.4, 0.55, 7, 10)
			CityPeople.Kind.GOBLIN:
				PMesh._metal(objSite, objBig)
				PMesh._slab(objBig, PMesh._inset(pckTower, -0.25), fltShaft - 0.4, fltShaft + 0.2, COL_METAL)
				PMesh._goblin_frame(objTower, pckTower, Y_SLAB, fltShaft)
				# A chimney as wide as the tower lets it be, with a fire in it.
				PMesh._metal(objSite, objBig)
				objBig.tube(vc3C, vc3C + Vector3(0.0, fltLeft * 1.5, 0.0), fltHalf * 0.72, fltHalf * 0.55, 12, COL_METAL)
				objBig.tube(vc3C + Vector3(0.0, fltLeft * 1.15, 0.0), vc3C + Vector3(0.0, fltLeft * 1.3, 0.0), fltHalf * 0.72, fltHalf * 0.72, 12, COL_METAL)
				PMesh._light(objSite, objBig, 6)
				objBig.tube(vc3C + Vector3(0.0, fltLeft * 1.49, 0.0), vc3C + Vector3(0.0, fltLeft * 1.52, 0.0), fltHalf * 0.42, fltHalf * 0.4, 10, PMesh.COL_EMBER)
			CityPeople.Kind.ELF:
				PMesh._slab(objBig, PMesh._inset(pckTower, -0.3), fltShaft - 0.45, fltShaft + 0.2, colStone)
				PMesh._light(objSite, objBig, 5)
				objBig.tube(vc3C, vc3C + Vector3(0.0, fltLeft * 0.35, 0.0), fltHalf * 0.85, fltHalf * 0.85, 12, objSite.colLight * Color(1.0, 1.0, 1.0, 0.4), false)
				PMesh._metal(objSite, objBig)
				EMesh._bell(objBig, vc3C + Vector3(0.0, fltLeft * 0.33, 0.0), fltHalf * 1.1, fltLeft * 1.7, 12, COL_METAL)
			CityPeople.Kind.HIGH_ELF:
				EMesh._high_elf_roof(objTower, pckTower, fltShaft, colStone)
				EMesh._high_elf_glass(objTower, fltHalf, fltHalf * 0.7, Y_SLAB + 0.9, fltShaft)
			CityPeople.Kind.DARK_ELF, CityPeople.Kind.UNDEAD:
				var bolRuin: bool = objSite.intPeople == CityPeople.Kind.UNDEAD
				PMesh._slab(objBig, PMesh._inset(pckTower, -0.2), fltShaft - 0.45, fltShaft + 0.15, colStone)
				EMesh._buttresses(objTower, pckTower, Y_SLAB, fltShaft, colStone, 1, bolRuin)
				if bolRuin and intI == objSite.intSeed % 2:
					EMesh._broken_wall(objTower, pckTower, fltShaft + 0.1, fltLeft * 1.2, 0)
				else:
					EMesh._gothic_crown(objTower, pckTower, fltShaft, colStone, false)
			CityPeople.Kind.TROLL:
				PMesh._timber(objBig)
				var pckNeck: PackedVector2Array = PMesh._inset(pckTower, fltHalf * 0.4)
				var pckEaves: PackedVector2Array = PMesh._inset(pckTower, -0.7)
				if OMesh._skirt(objBig, pckEaves, fltShaft - 0.5, pckNeck, fltShaft + fltLeft * 0.5, COL_ROOF_TROLL):
					OMesh._underside(objBig, pckEaves, fltShaft - 0.5, COL_ROOF_TROLL)
				else:
					pckNeck = pckTower
				PMesh._slab(objBig, pckNeck, fltShaft, fltShaft + fltLeft * 0.95, PMesh.COL_TIMBER, false)
				PMesh._light(objSite, objBig, 5)
				PMesh._slab(objBig, PMesh._inset(pckNeck, -0.04), fltShaft + fltLeft * 0.62, fltShaft + fltLeft * 0.76, objSite.colLight, false)
				PMesh._timber(objBig)
				OMesh._peak(objBig, PMesh._inset(pckNeck, -0.6), fltShaft + fltLeft * 0.9, Vector3(vc2C.x, fltTop + fltLeft * 1.1, vc2C.y), COL_ROOF_TROLL)
				OMesh._underside(objBig, PMesh._inset(pckNeck, -0.6), fltShaft + fltLeft * 0.9, COL_ROOF_TROLL)
				OMesh._troll_posts(objTower, pckTower, Y_SLAB, fltShaft, 1)
			CityPeople.Kind.GNOME:
				PMesh._slab(objBig, PMesh._inset(pckTower, -0.35), fltShaft - 0.6, fltShaft + 0.3, colStone)
				objBig.intPart = CityMeshBuilder.Part.ROOF
				OMesh._peak(objBig, PMesh._inset(pckTower, -0.25), fltShaft + 0.3, Vector3(vc2C.x, fltTop + fltLeft * 0.9, vc2C.y), COL_SLATE)
				PMesh._metal(objSite, objBig)
				EMesh._spire(objBig, Vector3(vc2C.x, fltTop + fltLeft * 0.8, vc2C.y), 0.22, 2.2, 6, COL_METAL)
				OMesh._gear(objTower, objSite.objTrim, Vector3(fltHalf, fltShaft - fltHalf * 1.1, 0.15), fltHalf * 0.6, 10, objTower.roll(83))
			CityPeople.Kind.MINDFLAYER:
				PMesh._slab(objBig, PMesh._inset(pckTower, -0.45), fltShaft - 0.4, fltShaft + 0.3, colStone)
				var pckProfile: PackedVector2Array = PackedVector2Array()
				for vc2T: Vector2 in [Vector2(0.92, 0.0), Vector2(1.0, 0.25), Vector2(0.8, 0.55), Vector2(0.44, 0.8), Vector2(0.14, 0.95), Vector2(0.04, 1.0)]:
					pckProfile.append(Vector2(vc2T.x * fltHalf, vc2T.y * fltLeft * 2.4))
				PMesh._metal(objSite, objBig)
				EMesh._lathe(objBig, vc3C, pckProfile, 10, COL_METAL)
				PMesh._light(objSite, objBig, 5)
				objBig.tube(vc3C + Vector3(0.0, fltLeft * 0.6, 0.0), vc3C + Vector3(0.0, fltLeft * 0.75, 0.0), fltHalf * 1.02, fltHalf * 1.0, 10, objSite.colLight * Color(1.0, 1.0, 1.0, 0.6), false)
				OMesh._tentacles(objTower, objSite.objTrim, pckTower, fltShaft, fltLeft * 1.3, 2)
			CityPeople.Kind.DARK_ORDER:
				# Pylons: their walls lean in, under a gold cornice and a pyramid. The wide ones of a gate
				# over the road stand straight and keep their windows.
				if bolTopped:
					OMesh._skirt(objBig, PMesh._inset(pckTower, -FLT_LEAN), Y_SLAB, PMesh._inset(pckTower, -0.05), fltShaft - 1.0, objSite.colWall.lightened(0.06))
				OMesh._skirt(objBig, pckTower, fltShaft - 1.0, PMesh._inset(pckTower, -0.45), fltShaft, objSite.colWall.lightened(0.1))
				PMesh._metal(objSite, objBig)
				PMesh._slab(objBig, PMesh._inset(pckTower, -0.45), fltShaft, fltShaft + 0.35, COL_METAL)
				OMesh._peak(objBig, PMesh._inset(pckTower, 0.5), fltShaft + 0.35, Vector3(vc2C.x, fltTop + fltLeft * 0.4, vc2C.y), COL_METAL)
				PMesh._light(objSite, objBig, 5)
				PMesh._front_box(objSite, objBig, Vector3(fltMid + fltSide * ((fltX1 - fltX0) * 0.5 + fltHalf), lerpf(Y_SLAB, fltShaft, 0.5), FLT_PROUD + 0.62), Vector3(0.2, fltShaft * 0.55, 0.5), objSite.colLight)
			CityPeople.Kind.OTHERWORLD:
				# One leans out over the street, the other back over the courtyard.
				var vc2Lean: Vector2 = objSite.vc2Out * fltSide * 0.9
				PMesh._light(objSite, objBig, 5)
				PMesh._slab(objBig, PMesh._inset(pckTower, 0.4), fltShaft, fltShaft + 0.6, objSite.colLight * Color(1.0, 1.0, 1.0, 0.45), false)
				PMesh._mass(objSite, Transform2D(0.0, -vc2Lean * 0.5) * pckTower, fltShaft + 0.6, fltTop + fltLeft * (0.3 if intI == 0 else 1.1), objSite.colWall.darkened(0.45), Style.SHARD, false, vc2Lean * 2.0)
				PMesh._stone(objSite, objBig)
				PMesh._slab(objBig, Transform2D(0.0, -vc2Lean * 0.5) * pckTower, fltShaft + 0.5, fltShaft + 0.6, colStone)
				OMesh._otherworld_blades(objTower, Y_SLAB + FLT_GROUND)
	if not bolTopped:
		return
	PMesh._stone(objSite, objBig)
	match objSite.intPeople:
		CityPeople.Kind.DWARF:
			PMesh._slab(objBig, PMesh._inset(pckMid, -0.18), fltMidTop - 0.6, fltMidTop + 0.25, colStone)
			PMesh._dwarf_sunburst(objMid, fltMidTop)
		CityPeople.Kind.ORC:
			PMesh._slab(objBig, PMesh._inset(pckMid, -0.4), fltMidTop - 1.0, fltMidTop + 0.2, objSite.colWall.lightened(0.08))
			PMesh._checks(objSite, objBig)
			var fltWide: float = maxf(2.0, floorf(fltX1 - fltX0 - 0.6))
			PMesh._square_panel(objSite, fltMid - fltWide * 0.5, fltMidTop - 4.4, fltWide, 3.0, PMesh.COL_ORC_RED.lightened(0.1))
		CityPeople.Kind.GOBLIN:
			PMesh._goblin_sawtooth(objMid, fltMidTop)
			PMesh._goblin_fan(objSite, fltMid, fltMark, minf((fltX1 - fltX0) * 0.36, 2.2))
		CityPeople.Kind.ELF:
			EMesh._elf_gable(objMid, fltMidTop, fltLeft * 1.1, 0.05, colStone)
		CityPeople.Kind.HIGH_ELF:
			PMesh._slab(objBig, _rect(objSite, fltX0, fltX1, -0.5, 1.2), fltMidTop - 1.0, fltMidTop + 0.1, colStone)
			PMesh._metal(objSite, objBig)
			PMesh._slab(objBig, _rect(objSite, fltX0, fltX1, -0.5, 1.28), fltMidTop - 0.1, fltMidTop + 0.12, COL_METAL)
		CityPeople.Kind.DARK_ELF, CityPeople.Kind.UNDEAD:
			var bolRuin: bool = objSite.intPeople == CityPeople.Kind.UNDEAD
			PMesh._slab(objBig, PMesh._inset(pckMid, -0.16), fltMidTop - 0.45, fltMidTop + 0.15, colStone)
			if bolRuin:
				EMesh._ribs(objMid, pckMid, fltMidTop)
			objMid.fltTop = fltMidTop + fltLeft * 1.6
			EMesh._gable(objMid, objBig, objMid.fltFront * 0.5, objMid.fltFront * 0.46, fltMidTop, fltMidTop + objMid.fltFront * 0.95, -1.6, 0.25, objSite.colWall)
			# The rose window, over the arch.
			var fltR: float = minf(objMid.fltFront * 0.3, 1.9)
			PMesh._stone(objSite, objSite.objTrim)
			objSite.objTrim.tube(objSite.at(fltMid, fltMark, -0.1), objSite.at(fltMid, fltMark, 0.32), fltR * 1.18, fltR * 1.18, 14, colStone)
			PMesh._light(objSite, objSite.objTrim, 7)
			objSite.objTrim.tube(objSite.at(fltMid, fltMark, 0.0), objSite.at(fltMid, fltMark, 0.36), fltR, fltR, 14, objSite.colLight * Color(1.0, 1.0, 1.0, 0.5))
			PMesh._struts(objSite, objSite.objTrim)
			for intK: int in range(4):
				PMesh._front_box(objSite, objSite.objTrim, Vector3(fltMid, fltMark, 0.38), Vector3(fltR * 2.0, 0.1, 0.08), COL_METAL, PI * float(intK) / 4.0)
		CityPeople.Kind.TROLL:
			PMesh._timber(objBig)
			_ridge(objMid, fltMidTop, fltMidTop + fltLeft * 1.5, COL_ROOF_TROLL, false)
			_prows(objMid, fltMidTop, fltMidTop + fltLeft * 1.5)
		CityPeople.Kind.GNOME:
			PMesh._slab(objBig, PMesh._inset(pckMid, -0.22), fltMidTop - 0.5, fltMidTop + 0.1, colStone)
			OMesh._clock(objSite, objBig, objSite.at(fltMid, fltMark, 0.0), vc3Out, minf((fltX1 - fltX0) * 0.36, 2.4))
			OMesh._gnome_gable(objMid, fltMidTop, colStone)
		CityPeople.Kind.MINDFLAYER:
			PMesh._slab(objBig, EMesh._bow(objSite, fltX0, fltX1, -0.3, 1.1, 8), fltMidTop - 0.5, fltMidTop + 0.3, colStone)
			OMesh._eye(objSite, objBig, objSite.at(fltMid, fltMark, 0.1), minf((fltX1 - fltX0) * 0.26, 1.7), colStone)
		CityPeople.Kind.DARK_ORDER:
			PMesh._metal(objSite, objBig)
			PMesh._slab(objBig, _rect(objSite, fltX0, fltX1, -fltDeep, 0.3), fltMidTop - 0.05, fltMidTop + 0.3, COL_METAL)
			# The winged disc.
			for fltSide: float in [-1.0, 1.0]:
				for intF: int in range(3):
					var fltLong: float = (fltX1 - fltX0) * (0.46 - 0.09 * float(intF))
					PMesh._front_box(objSite, objBig, Vector3(fltMid + fltSide * (0.3 + fltLong * 0.5), fltMark + 0.3 - 0.42 * float(intF), 0.2), Vector3(fltLong, 0.32, 0.3), COL_METAL, fltSide * 0.16)
			PMesh._light(objSite, objBig, 7)
			objBig.tube(objSite.at(fltMid, fltMark, 0.0), objSite.at(fltMid, fltMark, 0.5), 0.8, 0.8, 14, objSite.colLight * Color(1.0, 1.0, 1.0, 0.7))
		CityPeople.Kind.OTHERWORLD:
			objBig.intPart = CityMeshBuilder.Part.WALL
			var vc2Span: Vector2 = PMesh._span(pckMid, objSite.vc2Along)
			PMesh._wedge(objBig, pckMid, fltMidTop, fltMidTop + 0.1, objSite.vc2Along, vc2Span.x, fltLeft / maxf(vc2Span.y - vc2Span.x, 1.0), objSite.colWall, objSite.colWall.darkened(0.45),
				CityMeshBuilder.Part.METAL)
