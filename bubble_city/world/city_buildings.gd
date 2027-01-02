class_name CityBuildings
extends RefCounted
## M3's meshes for one cell (DESIGN.md 4), filled on a worker thread like CityStreets:
##
## - The city's buildings stay the procedural blockout Jyve likes (one prism per lot from the
##   height profile, coloured by type), now with windows from the building shader in a style
##   per lot type (curtain walls on towers, pointed gothic windows, shop fronts, high
##   warehouse strips), each building lit from its own seed. A building that belongs to a people
##   (Lot.intPeople, CityCommunities) has their wall colours, metal, trim and lights.
## - Details close up: a lit door at every address, awnings and neon signs on shops, roof
##   clutter (antennas with beacons on towers, plant rooms, water tanks, small gothic spires,
##   and a tall spire on gothic landmarks), and stacks of containers on container yards.
## - Cables strung across the streets between facing buildings, 15 to 60 m up (lower over
##   alleys), dense in the gothic quarter and alleys, sparse over arterials, some hung with
##   lanterns. One mesh per chunk.
## - The working waterfront: piers on piles with bollards and lamps, container quays with
##   gantry cranes and stacks, and a ferry terminal (CityPort plans where).
## - Out past the city: the village and farm buildings (SolarPunkGlider's placeholders,
##   CityPlaceholders) and the village lanes (CityVillages plans where).

## METAL is not a window: a plain part in its people's metal (CityMeshBuilder.set_people).
## CHECKS is a plain part painted in checks; SLOT, DECO and WORKS are the orcs', dwarves' and
## goblins' own windows, VINE, RIBBON, LANCET and RUIN the elves', high elves', dark elves' and
## undead's; STAVE, SASH, POD, TEMPLE and SHARD the trolls', gnomes', mindflayers', Dark order's and
## those from another dimension (CityPeopleMesh). CLOCK is a clock's dial (CityMeshBuilder.dial). At most 32.
enum WindowStyle { NONE, OFFICE, TOWER, GOTHIC, SHOP, WAREHOUSE, PANE, METAL, CHECKS, SLOT, DECO, WORKS, VINE, RIBBON, LANCET, RUIN,
	STAVE, SASH, POD, TEMPLE, SHARD, CLOCK }
## UV.x also carries whose building it is: the style plus this times the CityPeople.Kind.
const INT_PEOPLE_STEP: int = 32

## Window column widths by WindowStyle, metres (the building shader uses the same).
const ARR_COLUMNS: Array[float] = [0.0, 3.0, 1.8, 3.2, 3.0, 4.0, 0.0, 0.0, 0.0, 4.5, 2.4, 3.4, 2.8, 1.5, 2.6, 3.0,
	2.6, 2.2, 3.2, 2.0, 4.0, 0.0]
const Y_SLAB: float = 0.15
## Lots that rise more than this (metres) are terraced, each terrace at least this deep.
const FLT_TERRACE_RISE: float = 1.2
const FLT_TERRACE_DEPTH: float = 6.0
const COL_PLINTH: Color = Color(0.2, 0.19, 0.2, 0.0)
## Piers' decks: a few centimetres under the shore park's top (CityStreets.Y_PARK, 0.17), so
## where a deck runs in under the park the two never fight (Jyve, 2026-12-19).
const Y_DECK: float = 0.13

const COL_DOOR: Color = Color(0.05, 0.05, 0.06, 0.0)
const COL_DOOR_LAMP: Color = Color(1.0, 0.78, 0.5, 2.5)
const COL_RUNES: Array[Color] = [Color(0.35, 0.65, 1.0, 3.0), Color(0.7, 0.35, 1.0, 3.0), Color(0.3, 1.0, 0.6, 3.0)]
const COL_NEON: Array[Color] = [Color(1.0, 0.15, 0.6, 3.5), Color(0.1, 0.9, 1.0, 3.5), Color(1.0, 0.55, 0.1, 3.0),
	Color(0.55, 1.0, 0.2, 3.0), Color(0.75, 0.3, 1.0, 3.5)]
const COL_AWNINGS: Array[Color] = [Color(0.5, 0.12, 0.12, 0.0), Color(0.12, 0.3, 0.35, 0.0), Color(0.4, 0.35, 0.1, 0.0),
	Color(0.2, 0.2, 0.22, 0.0)]
const COL_PIZZA_RED: Color = Color(0.75, 0.06, 0.05, 0.25)
const COL_PIZZA_WHITE: Color = Color(0.85, 0.82, 0.75, 0.25)
const COL_PIZZA_CHEESE: Color = Color(1.0, 0.72, 0.2, 3.0)
const COL_PIZZA_SPOT: Color = Color(0.9, 0.08, 0.05, 2.5)
const COL_PIZZA_CRUST: Color = Color(0.8, 0.42, 0.14, 1.5)
const COL_ROOF_KIT: Color = Color(0.3, 0.3, 0.32, 0.0)
const COL_TANK: Color = Color(0.36, 0.28, 0.22, 0.0)
const COL_ANTENNA: Color = Color(0.4, 0.4, 0.42, 0.0)
const COL_BEACON: Color = Color(1.0, 0.08, 0.04, 4.0)
const COL_SPIRE: Color = Color(0.25, 0.22, 0.28, 0.0)
const COL_CABLE: Color = Color(0.04, 0.04, 0.05, 0.0)
const COL_LANTERNS: Array[Color] = [Color(1.0, 0.6, 0.25, 3.0), Color(1.0, 0.2, 0.3, 3.0), Color(0.3, 0.9, 1.0, 3.0), Color(0.8, 0.4, 1.0, 3.0)]
const COL_LANE: Color = Color(0.11, 0.105, 0.1, 0.0)
## Farm tracks: bare earth.
const COL_TRACK: Color = Color(0.2, 0.15, 0.1, 0.0)
const COL_LAMP: Color = Color(1.0, 0.85, 0.6, 3.0)
const COL_POLE: Color = Color(0.12, 0.12, 0.13, 0.0)

## Cables: how far apart along a road (metres) by road class, and by district style for
## streets; how high (metres) at least over streets and over alleys, and at most.
const FLT_CABLE_ARTERIAL: float = 70.0
const FLT_CABLE_ALLEY: float = 9.0
const ARR_CABLE_STREET: Array[float] = [30.0, 26.0, 12.0, 20.0, 60.0, 36.0]
const FLT_CABLE_LOW: float = 15.0
const FLT_CABLE_LOW_ALLEY: float = 6.0
const FLT_CABLE_LOW_GOTHIC: float = 8.0
const FLT_CABLE_HIGH: float = 60.0
const INT_CABLE_SEGMENTS: int = 6
## How far a terraced building's collision goes down under its level, metres.
## Less than the depth of the drains, which run under some lots.
const FLT_SOLID_FOOT: float = 3.0
## The lot lookup's bucket size, metres.
const FLT_BUCKET: float = 20.0


## The window style for a lot type in a district style.
static func window_style(intLotType: int, intDistrictStyle: int) -> int:
	match intLotType:
		CityCellData.LotType.SKYSCRAPER:
			return WindowStyle.TOWER
		CityCellData.LotType.GOTHIC:
			return WindowStyle.GOTHIC
		CityCellData.LotType.SHOP:
			return WindowStyle.SHOP
		CityCellData.LotType.WAREHOUSE:
			return WindowStyle.WAREHOUSE
		CityCellData.LotType.LANDMARK:
			return WindowStyle.GOTHIC if intDistrictStyle == CityDistrictStyle.Style.GOTHIC else WindowStyle.OFFICE
		CityCellData.LotType.KIOSK:
			return WindowStyle.NONE
	return WindowStyle.OFFICE


## What to add to a UV.x for whose building it is (CityPeople.Kind; 0 for humans).
static func people_uv(intPeople: int) -> float:
	return float(maxi(intPeople, 0) * INT_PEOPLE_STEP)


## The UV for lit window panes (WindowStyle.PANE) on a building with this seed.
static func pane_uv(intSeed: int) -> Vector2:
	return Vector2(float(WindowStyle.PANE) + 0.99 * CitySettings.rand01([intSeed, 91]), 0.45)


# ---------------------------------------------------------------- buildings and details

## A building's own number, 0 to 1, and its seed.
static func _lot_roll(objData: CityCellData, objLot: CityCellData.Lot) -> float:
	return CitySettings.rand01([objData.intSeed, objLot.intIndex, int(objLot.vc2Door.x * 10.0), 92])


static func _lot_seed(objData: CityCellData, objLot: CityCellData.Lot) -> int:
	return CitySettings.hash_ints([objData.intSeed, objLot.intIndex, int(_lot_roll(objData, objLot) * 100000.0)])


## Its walls' colour: its type's, or its people's.
static func lot_colour(objData: CityCellData, objLot: CityCellData.Lot) -> Color:
	var colLot: Color = CityBlockout.COL_LOTS.get(objLot.intType, CityBlockout.COL_LOTS[CityCellData.LotType.EMPTY])
	var resPeople: CityPeople = CityGen.people(objLot.intPeople)
	if resPeople == null:
		return colLot
	return resPeople.light_colour(colLot.a) if objLot.intType == CityCellData.LotType.KIOSK else resPeople.wall_colour(colLot, _lot_seed(objData, objLot))


## One building lot: the prism with its windows (into objOut: the low or tall surface) and
## its details close up (objDetails). Its walls and roof are solid (objCol, M5), not the details.
static func building(objData: CityCellData, objLot: CityCellData.Lot, objOut: CityMeshBuilder, objDetails: CityMeshBuilder,
		objCol: CityMeshBuilder) -> void:
	var intStyle: int = window_style(objLot.intType, objData.intStyle)
	var fltSeed: float = _lot_roll(objData, objLot)
	var fltTop: float = Y_SLAB + objLot.fltHeight
	var intSeed: int = _lot_seed(objData, objLot)
	var colLot: Color = lot_colour(objData, objLot)
	if CityWalledMesh.build(objData, objLot, colLot, objOut, objDetails, objCol, intSeed, fltSeed):
		return
	# Some peoples have buildings of their own shape.
	if CityPeopleMesh.build(objData, objLot, colLot, objOut, objDetails, objCol, intSeed, fltSeed):
		return
	var colRoof: Color = colLot.lightened(0.15)
	# On a slope the building steps up the hill in terraces (M4); on flatter lots it all stands
	# on the lowest ground under the lot.
	var arrSteps: Array[PackedVector2Array] = _terraces(objLot, objOut)
	if not arrSteps.is_empty():
		var pckRoofPiece: PackedVector2Array = arrSteps[0]
		var fltRoofLevel: float = 0.0
		var fltDoorLevel: float = 0.0
		var fltDoorNear: float = INF
		for pckStep: PackedVector2Array in arrSteps:
			var vc2Mid: Vector2 = CityGeom.centroid(pckStep)
			var fltLevel: float = objOut.ground_at(vc2Mid.x, vc2Mid.y)
			var fltNear: float = CityGeom.closest_on_boundary(pckStep, objLot.vc2Door).distance_squared_to(objLot.vc2Door)
			# The terrace with the door meets the street at the door.
			if fltNear < fltDoorNear:
				fltDoorNear = fltNear
				fltLevel = objOut.ground_at(objLot.vc2Door.x, objLot.vc2Door.y)
				fltDoorLevel = fltLevel
			objOut.fltPad = fltLevel
			objOut.building(pckStep, Y_SLAB, fltTop, colLot, colRoof, intStyle, objLot.fltLit, fltSeed, ARR_COLUMNS[intStyle], objLot.intPeople)
			_plinth(pckStep, fltLevel, objOut)
			# Solid down past the lowest ground, so the plinth under it is too.
			objCol.fltPad = fltLevel
			objCol.prism(pckStep, -FLT_SOLID_FOOT, fltTop, Color.WHITE, Color.WHITE, false, 0.0)
			if CityGeom.area(pckStep) >= CityGeom.area(pckRoofPiece):
				pckRoofPiece = pckStep
				fltRoofLevel = fltLevel
		if objLot.strAddress != "":
			objDetails.fltPad = fltDoorLevel
			_door(objData, objLot, objDetails, intSeed)
		objDetails.fltPad = fltRoofLevel
		_roof(objData, objLot, pckRoofPiece, fltTop, objOut, objDetails, objCol, intSeed)
		objOut.clear_pad()
		objDetails.clear_pad()
		objCol.clear_pad()
		return
	objCol.set_pad(objLot.pckPolygon)
	objOut.set_pad(objLot.pckPolygon)
	objDetails.set_pad(objLot.pckPolygon)
	var fltFoot: float = 0.0
	if objOut.bolFacets and objLot.strAddress != "":
		# On a map with steep streets the lowest ground can be metres under the door: it stands level with the street there
		# instead, on a wall down to the ground.
		var fltAtDoor: float = objOut.ground_at(objLot.vc2Door.x, objLot.vc2Door.y)
		fltFoot = minf(objOut.fltPad - fltAtDoor, 0.0)
		for objB: CityMeshBuilder in [objOut, objDetails, objCol] as Array[CityMeshBuilder]:
			objB.fltPad = fltAtDoor
		_plinth(objLot.pckPolygon, fltAtDoor, objOut)
	objCol.prism(objLot.pckPolygon, fltFoot, fltTop, Color.WHITE, Color.WHITE, false, 0.0)
	objCol.clear_pad()
	if objLot.intType == CityCellData.LotType.KIOSK:
		# Kiosks keep their glow: a lit box on the corner.
		objOut.prism(objLot.pckPolygon, Y_SLAB, fltTop, colLot, colRoof, false, 0.0)
	else:
		objOut.building(objLot.pckPolygon, Y_SLAB, fltTop, colLot, colRoof, intStyle, objLot.fltLit, fltSeed, ARR_COLUMNS[intStyle], objLot.intPeople)
	if objLot.strAddress != "":
		_door(objData, objLot, objDetails, intSeed)
	_roof(objData, objLot, objLot.pckPolygon, fltTop, objOut, objDetails, objCol, intSeed)
	objOut.clear_pad()
	objDetails.clear_pad()


## The strips, across the slope, that a building on this lot steps up in: empty for one level
## (flat enough, too small, a tower or a kiosk).
static func _terraces(objLot: CityCellData.Lot, objOut: CityMeshBuilder) -> Array[PackedVector2Array]:
	var arrOut: Array[PackedVector2Array] = []
	if not objOut.bolTerrain or objLot.intType == CityCellData.LotType.KIOSK or objLot.fltHeight >= 60.0:
		return arrOut
	var pckPoly: PackedVector2Array = objLot.pckPolygon
	var vc2Centre: Vector2 = CityGeom.centroid(pckPoly)
	var fltLow: float = INF
	var fltHigh: float = -INF
	# Which way the ground rises: a plane fitted to the heights at the corners.
	var fltXx: float = 0.0
	var fltXz: float = 0.0
	var fltZz: float = 0.0
	var vc2Sum: Vector2 = Vector2.ZERO
	for vc2P: Vector2 in pckPoly:
		var fltH: float = objOut.ground_at(vc2P.x, vc2P.y)
		fltLow = minf(fltLow, fltH)
		fltHigh = maxf(fltHigh, fltH)
		var vc2R: Vector2 = vc2P - vc2Centre
		fltXx += vc2R.x * vc2R.x
		fltXz += vc2R.x * vc2R.y
		fltZz += vc2R.y * vc2R.y
		vc2Sum += vc2R * fltH
	if fltHigh - fltLow < FLT_TERRACE_RISE:
		return arrOut
	var fltDet: float = fltXx * fltZz - fltXz * fltXz
	if absf(fltDet) < 0.001:
		return arrOut
	var vc2Up: Vector2 = Vector2(vc2Sum.x * fltZz - vc2Sum.y * fltXz, vc2Sum.y * fltXx - vc2Sum.x * fltXz).normalized()
	if vc2Up == Vector2.ZERO:
		return arrOut
	var fltFrom: float = INF
	var fltTo: float = -INF
	for vc2P: Vector2 in pckPoly:
		fltFrom = minf(fltFrom, vc2Up.dot(vc2P))
		fltTo = maxf(fltTo, vc2Up.dot(vc2P))
	var intSteps: int = mini(ceili((fltHigh - fltLow) / FLT_TERRACE_RISE), mini(floori((fltTo - fltFrom) / FLT_TERRACE_DEPTH), 4))
	if intSteps < 2:
		return arrOut
	var fltDepth: float = (fltTo - fltFrom) / float(intSteps)
	for intI: int in range(intSteps):
		var pckStep: PackedVector2Array = CityGeom.clip_half_plane(pckPoly, vc2Up, fltFrom + fltDepth * float(intI + 1))
		pckStep = CityGeom.clip_half_plane(pckStep, -vc2Up, -(fltFrom + fltDepth * float(intI)))
		if pckStep.size() >= 3 and CityGeom.area(pckStep) > 4.0:
			arrOut.append(pckStep)
	return arrOut


## The retaining wall under one terrace, down to the ground wherever it is lower than the
## terrace's level (objOut's pad must be that level).
static func _plinth(pckStep: PackedVector2Array, fltLevel: float, objOut: CityMeshBuilder) -> void:
	var pckP: PackedVector2Array = CityGeom.positive(pckStep)
	for intI: int in range(pckP.size()):
		var vc2A: Vector2 = pckP[intI]
		var vc2D: Vector2 = pckP[(intI + 1) % pckP.size()] - vc2A
		if vc2D.length_squared() < 0.01:
			continue
		var vc2Out: Vector2 = Vector2(vc2D.y, -vc2D.x).normalized()
		var intCuts: int = maxi(1, ceili(vc2D.length() / 8.0))
		for intC: int in range(intCuts):
			var vc2P: Vector2 = vc2A + vc2D * (float(intC) / float(intCuts))
			var vc2Q: Vector2 = vc2A + vc2D * (float(intC + 1) / float(intCuts))
			var fltP: float = minf(objOut.ground_at(vc2P.x, vc2P.y) - fltLevel, 0.0)
			var fltQ: float = minf(objOut.ground_at(vc2Q.x, vc2Q.y) - fltLevel, 0.0)
			objOut.quad_out(Vector3(vc2P.x, fltP, vc2P.y), Vector3(vc2Q.x, fltQ, vc2Q.y), Vector3(vc2Q.x, Y_SLAB, vc2Q.y),
				Vector3(vc2P.x, Y_SLAB, vc2P.y), Vector3(vc2Out.x, 0.0, vc2Out.y), COL_PLINTH)


## The edge of a polygon nearest a point on it: [a, b, outward normal].
static func _edge_at(pckPoly: PackedVector2Array, vc2P: Vector2) -> Array[Vector2]:
	var pckP: PackedVector2Array = CityGeom.positive(pckPoly)
	var intCount: int = pckP.size()
	var fltBest: float = INF
	var vc2BestA: Vector2 = pckP[0]
	var vc2BestB: Vector2 = pckP[1 % intCount]
	var vc2BestOut: Vector2 = Vector2.RIGHT
	for intI: int in range(intCount):
		var vc2A: Vector2 = pckP[intI]
		var vc2B: Vector2 = pckP[(intI + 1) % intCount]
		if vc2A.distance_squared_to(vc2B) < 0.0001:
			continue
		var fltD: float = CityGeom.closest_on_segment(vc2P, vc2A, vc2B).distance_squared_to(vc2P)
		if fltD < fltBest:
			fltBest = fltD
			var vc2D: Vector2 = (vc2B - vc2A).normalized()
			vc2BestA = vc2A
			vc2BestB = vc2B
			vc2BestOut = Vector2(vc2D.y, -vc2D.x)
	var arrOut: Array[Vector2] = [vc2BestA, vc2BestB, vc2BestOut]
	return arrOut


## A door at the lot's address: a dark doorway with a lamp over it (glowing runes instead on
## some gothic doors, by the district's fantasy amount); shops also get an awning and a neon
## sign over the shop window.
static func _door(objData: CityCellData, objLot: CityCellData.Lot, objOut: CityMeshBuilder, intSeed: int) -> void:
	objOut.set_people(objLot.intPeople, false, CitySettings.rand01([intSeed, 115]))
	_door_parts(objData, objLot, objOut, intSeed)
	objOut.set_people(CityPeople.Kind.HUMAN)


static func _door_parts(objData: CityCellData, objLot: CityCellData.Lot, objOut: CityMeshBuilder, intSeed: int) -> void:
	var resPeople: CityPeople = CityGen.people(objLot.intPeople)
	var arrEdge: Array[Vector2] = _edge_at(objLot.pckPolygon, objLot.vc2Door)
	var vc2Along: Vector2 = (arrEdge[1] - arrEdge[0]).normalized()
	var vc2Out: Vector2 = arrEdge[2]
	var fltEdgeLen: float = arrEdge[0].distance_to(arrEdge[1])
	# Keep the door on the wall, a little in from its corners.
	var fltT: float = clampf((objLot.vc2Door - arrEdge[0]).dot(vc2Along), minf(1.5, fltEdgeLen * 0.5), maxf(fltEdgeLen - 1.5, fltEdgeLen * 0.5))
	var vc2At: Vector2 = arrEdge[0] + vc2Along * fltT
	var basWall: Basis = Basis(Vector3(vc2Along.x, 0.0, vc2Along.y), Vector3.UP, Vector3(vc2Out.x, 0.0, vc2Out.y))
	var xfDoor: Transform3D = Transform3D(basWall, Vector3(vc2At.x, Y_SLAB, vc2At.y))
	var bolTall: bool = objLot.fltHeight >= 60.0
	var fltDoorW: float = 4.0 if bolTall else 1.6
	var fltDoorH: float = 3.6 if bolTall else 2.5
	CityPlaceholders.box(objOut, xfDoor, Vector3(0.0, fltDoorH * 0.5, 0.06), Vector3(fltDoorW, fltDoorH, 0.14), COL_DOOR)
	var bolRunes: bool = objLot.intType == CityCellData.LotType.GOTHIC and CitySettings.rand01([intSeed, 1]) < objData.fltFantasy * 0.6
	if bolRunes:
		var colRune: Color = _their_light(resPeople, COL_RUNES[CitySettings.hash_ints([intSeed, 2]) % COL_RUNES.size()], intSeed, 111)
		# A glowing frame of runes round the doorway.
		CityPlaceholders.box(objOut, xfDoor, Vector3(-fltDoorW * 0.5 - 0.15, fltDoorH * 0.5, 0.08), Vector3(0.12, fltDoorH, 0.08), colRune)
		CityPlaceholders.box(objOut, xfDoor, Vector3(fltDoorW * 0.5 + 0.15, fltDoorH * 0.5, 0.08), Vector3(0.12, fltDoorH, 0.08), colRune)
		CityPlaceholders.box(objOut, xfDoor, Vector3(0.0, fltDoorH + 0.15, 0.08), Vector3(fltDoorW + 0.42, 0.12, 0.08), colRune)
	else:
		CityPlaceholders.box(objOut, xfDoor, Vector3(0.0, fltDoorH + 0.35, 0.25), Vector3(0.5, 0.2, 0.3),
			COL_DOOR_LAMP if resPeople == null else resPeople.light_colour(COL_DOOR_LAMP.a))
	if objLot.bolPizza:
		_pizza_sign(objOut, xfDoor, fltDoorH, minf(fltEdgeLen - 0.6, 6.0), Y_SLAB + objLot.fltHeight)
		return
	if objLot.intType == CityCellData.LotType.SHOP and objLot.fltHeight >= 3.4 and fltEdgeLen > 4.0:
		var fltW: float = minf(fltEdgeLen - 1.0, 7.0)
		var vc2Mid: Vector2 = arrEdge[0] + vc2Along * (fltEdgeLen * 0.5)
		var xfShop: Transform3D = Transform3D(basWall, Vector3(vc2Mid.x, Y_SLAB, vc2Mid.y))
		var colAwning: Color = COL_AWNINGS[CitySettings.hash_ints([intSeed, 3]) % COL_AWNINGS.size()]
		if resPeople != null:
			# Their own light's colour, as dark cloth.
			colAwning = colAwning.lerp(resPeople.light_colour(0.0).darkened(0.6), 0.7)
		CityPlaceholders.box_turned(objOut, xfShop, Basis(Vector3.RIGHT, 0.3), Vector3(0.0, 3.05, 0.75), Vector3(fltW, 0.08, 1.6), colAwning)
		# Talisman and herbalist shops among the noodle bars: their signs glow in the runes'
		# colours.
		var colSign: Color = COL_NEON[CitySettings.hash_ints([intSeed, 4]) % COL_NEON.size()]
		if CitySettings.rand01([intSeed, 5]) < objData.fltFantasy * 0.5:
			colSign = COL_RUNES[CitySettings.hash_ints([intSeed, 6]) % COL_RUNES.size()]
		colSign = _their_light(resPeople, colSign, intSeed, 112)
		var fltSignY: float = minf(4.1, Y_SLAB + objLot.fltHeight - 0.6)
		if CitySettings.rand01([intSeed, 7]) < 0.5:
			CityPlaceholders.box(objOut, xfShop, Vector3(0.0, fltSignY, 0.12), Vector3(minf(fltW * 0.6, 3.5), 0.6, 0.12), colSign)
		else:
			# A blade sign standing out from the wall.
			CityPlaceholders.box(objOut, xfShop, Vector3(fltW * 0.5 - 0.3, fltSignY + 0.6, 0.7), Vector3(0.12, 2.2, 1.1), colSign)


## A sign's or lantern's colour: colUsual, or for most of a people's own, their light.
static func _their_light(resPeople: CityPeople, colUsual: Color, intSeed: int, intSalt: int) -> Color:
	if resPeople == null or CitySettings.rand01([intSeed, intSalt]) >= resPeople.fltLightShare:
		return colUsual
	return resPeople.light_colour(colUsual.a)


## A pizza shop's front (M6): a red and white awning over the door and a glowing slice of pizza
## on a blade sign, so you can tell it from down the street. fltTop: the building's roof.
static func _pizza_sign(objOut: CityMeshBuilder, xfDoor: Transform3D, fltDoorH: float, fltWidth: float, fltTop: float) -> void:
	var intStripes: int = maxi(3, roundi(fltWidth / 0.6))
	var fltStripe: float = fltWidth / float(intStripes)
	for intI: int in range(intStripes):
		CityPlaceholders.box_turned(objOut, xfDoor, Basis(Vector3.RIGHT, 0.3),
			Vector3((float(intI) + 0.5) * fltStripe - fltWidth * 0.5, fltDoorH + 0.55, 0.75), Vector3(fltStripe, 0.08, 1.6),
			COL_PIZZA_RED if intI % 2 == 0 else COL_PIZZA_WHITE)
	# The slice hangs point down, square to the wall, lit from inside and seen from both ways
	# along the street. Lower on a low building, so it keeps to the wall.
	var fltFoot: float = minf(fltDoorH + 1.3, fltTop - Y_SLAB - 1.0)
	var vc3Point: Vector3 = Vector3(0.0, fltFoot, 1.15)
	var vc3In: Vector3 = Vector3(0.0, fltFoot + 2.4, 0.25)
	var vc3Far: Vector3 = Vector3(0.0, fltFoot + 2.4, 2.05)
	for fltSide: float in [1.0, -1.0]:
		var vc3Off: Vector3 = Vector3(fltSide * 0.09, 0.0, 0.0)
		CityPlaceholders.tri(objOut, xfDoor, vc3Point + vc3Off, vc3In + vc3Off, vc3Far + vc3Off, Vector3(fltSide, 0.0, 0.0), COL_PIZZA_CHEESE)
		for vc3Spot: Vector3 in [Vector3(0.0, fltFoot + 1.0, 1.15), Vector3(0.0, fltFoot + 1.8, 0.8), Vector3(0.0, fltFoot + 1.75, 1.5)]:
			CityPlaceholders.box(objOut, xfDoor, vc3Spot + Vector3(fltSide * 0.11, 0.0, 0.0), Vector3(0.04, 0.3, 0.3), COL_PIZZA_SPOT)
	CityPlaceholders.box(objOut, xfDoor, Vector3(0.0, fltFoot + 2.5, 1.1), Vector3(0.3, 0.3, 2.1), COL_PIZZA_CRUST)


## A spot on the roof for something fltR across: near the middle, moved by the seed, kept
## inside the roof.
static func _roof_spot(pckPoly: PackedVector2Array, intSeed: int, intSalt: int, fltR: float) -> Variant:
	var vc2C: Vector2 = CityGeom.centroid(pckPoly)
	var pckIn: PackedVector2Array = CityGeom.inset_convex(pckPoly, fltR + 0.5)
	if pckIn.size() < 3:
		return null
	for intTry: int in range(4):
		var fltA: float = CitySettings.rand01([intSeed, intSalt, intTry]) * TAU
		var fltD: float = CitySettings.rand01([intSeed, intSalt, intTry, 1])
		var rctBox: Rect2 = CityStreets._box(pckIn)
		var vc2P: Vector2 = vc2C + Vector2(cos(fltA), sin(fltA)) * fltD * minf(rctBox.size.x, rctBox.size.y) * 0.45
		if CityGeom.contains_convex(pckIn, vc2P):
			return vc2P
	if CityGeom.contains_convex(pckIn, vc2C):
		return vc2C
	return null


## Roof clutter by type: towers get a plant room and antennas with red beacons, others plant
## boxes and water tanks, gothic houses a small spire now and then, gothic landmarks a tall one.
## Some have a landing pad for flying craft instead (RoofPads), and a few corporate towers a mast for blimps (DockingSpires, partly into
## objBig, which is seen from afar).
## On a people's building all of it is in their metal, but for the beacons, the runes and the
## wooden tanks.
static func _roof(objData: CityCellData, objLot: CityCellData.Lot, pckRoof: PackedVector2Array, fltTop: float, objBig: CityMeshBuilder,
		objOut: CityMeshBuilder, objCol: CityMeshBuilder, intSeed: int) -> void:
	if DockingSpires.build(objData, objLot, pckRoof, fltTop, objBig, objOut, objCol, intSeed):
		return
	if RoofPads.build(objData, objLot, pckRoof, fltTop, objOut, objCol, intSeed):
		return
	objOut.set_people(objLot.intPeople, true)
	_roof_parts(objData, objLot, pckRoof, fltTop, objOut, intSeed)
	objOut.set_people(CityPeople.Kind.HUMAN)


static func _roof_parts(objData: CityCellData, objLot: CityCellData.Lot, pckRoof: PackedVector2Array, fltTop: float, objOut: CityMeshBuilder,
		intSeed: int) -> void:
	var fltArea: float = CityGeom.area(pckRoof)
	match objLot.intType:
		CityCellData.LotType.SKYSCRAPER:
			var varPlant: Variant = _roof_spot(pckRoof, intSeed, 10, 5.0)
			if varPlant != null:
				var vc2P: Vector2 = varPlant
				objOut.box(Vector3(vc2P.x, fltTop + 2.5, vc2P.y), Vector3(4.5, 0.0, 0.0), Vector3(0.0, 2.5, 0.0), Vector3(0.0, 0.0, 4.5), COL_ROOF_KIT)
			var intAntennas: int = 1 + CitySettings.hash_ints([intSeed, 11]) % 3
			for intA: int in range(intAntennas):
				var varSpot: Variant = _roof_spot(pckRoof, intSeed, 12 + intA, 1.0)
				if varSpot == null:
					continue
				var vc2S: Vector2 = varSpot
				var fltH: float = lerpf(8.0, 30.0, CitySettings.rand01([intSeed, 20 + intA])) * (1.0 if intA == 0 else 0.5)
				objOut.set_struts(objLot.intPeople)
				objOut.box(Vector3(vc2S.x, fltTop + fltH * 0.5, vc2S.y), Vector3(0.25, 0.0, 0.0), Vector3(0.0, fltH * 0.5, 0.0), Vector3(0.0, 0.0, 0.25), COL_ANTENNA)
				objOut.set_people(CityPeople.Kind.HUMAN)
				objOut.box(Vector3(vc2S.x, fltTop + fltH + 0.3, vc2S.y), Vector3(0.35, 0.0, 0.0), Vector3(0.0, 0.3, 0.0), Vector3(0.0, 0.0, 0.35), COL_BEACON)
				objOut.set_people(objLot.intPeople, true)
		CityCellData.LotType.LANDMARK:
			if objData.intStyle == CityDistrictStyle.Style.GOTHIC or objData.fltFantasy >= 0.5:
				var rctBox: Rect2 = CityStreets._box(pckRoof)
				var fltR: float = minf(rctBox.size.x, rctBox.size.y) * 0.16
				var vc2C: Vector2 = CityGeom.centroid(pckRoof)
				objOut.cone(Vector3(vc2C.x, fltTop, vc2C.y), fltR, 0.0, objLot.fltHeight * 0.7, 8, COL_SPIRE, COL_SPIRE.lightened(0.2))
				objOut.set_people(objLot.intPeople)
				objOut.box(Vector3(vc2C.x, fltTop + objLot.fltHeight * 0.7 + 0.5, vc2C.y), Vector3(0.4, 0.0, 0.0), Vector3(0.0, 0.5, 0.0), Vector3(0.0, 0.0, 0.4),
					_their_light(CityGen.people(objLot.intPeople), COL_RUNES[CitySettings.hash_ints([intSeed, 30]) % COL_RUNES.size()], intSeed, 113))
				objOut.set_people(objLot.intPeople, true)
		CityCellData.LotType.GOTHIC:
			if CitySettings.rand01([intSeed, 31]) < 0.35:
				var varSpot: Variant = _roof_spot(pckRoof, intSeed, 32, 1.4)
				if varSpot != null:
					var vc2S: Vector2 = varSpot
					var fltR: float = lerpf(0.9, 1.6, CitySettings.rand01([intSeed, 33]))
					objOut.cone(Vector3(vc2S.x, fltTop, vc2S.y), fltR, 0.0, lerpf(3.5, 8.0, CitySettings.rand01([intSeed, 34])), 4, COL_SPIRE, COL_SPIRE)
	if objLot.intType == CityCellData.LotType.SKYSCRAPER or objLot.intType == CityCellData.LotType.KIOSK or fltArea < 80.0:
		return
	var intUnits: int = CitySettings.hash_ints([intSeed, 40]) % 4
	for intU: int in range(intUnits):
		var bolTank: bool = CitySettings.rand01([intSeed, 41 + intU]) < 0.35
		var varSpot: Variant = _roof_spot(pckRoof, intSeed, 50 + intU, 2.0)
		if varSpot == null:
			continue
		var vc2S: Vector2 = varSpot
		if bolTank:
			# A wooden water tank on legs, with a conical lid.
			objOut.set_struts(CityPeople.Kind.HUMAN)
			for vc2Leg: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
				objOut.box(Vector3(vc2S.x + vc2Leg.x, fltTop + 0.8, vc2S.y + vc2Leg.y), Vector3(0.1, 0.0, 0.0), Vector3(0.0, 0.8, 0.0), Vector3(0.0, 0.0, 0.1), COL_POLE)
			objOut.set_people(CityPeople.Kind.HUMAN)
			objOut.cone(Vector3(vc2S.x, fltTop + 1.6, vc2S.y), 1.5, 1.5, 2.6, 8, COL_TANK, COL_TANK)
			objOut.cone(Vector3(vc2S.x, fltTop + 4.2, vc2S.y), 1.6, 0.0, 1.0, 8, COL_TANK.darkened(0.3), COL_TANK.darkened(0.3))
			objOut.set_people(objLot.intPeople, true)
		else:
			var fltA: float = CitySettings.rand01([intSeed, 60 + intU]) * PI
			var vc3X: Vector3 = Vector3(cos(fltA), 0.0, sin(fltA))
			var vc3Z: Vector3 = Vector3(-sin(fltA), 0.0, cos(fltA))
			objOut.box(Vector3(vc2S.x, fltTop + 0.7, vc2S.y), vc3X * 1.2, Vector3(0.0, 0.7, 0.0), vc3Z * 0.8, COL_ROOF_KIT)


## A container yard: rows of stacked containers on the lot, lined up with its longest edge,
## with driving lanes between every pair of rows. Each stack is one solid box (objCol).
static func containers(objData: CityCellData, objLot: CityCellData.Lot, objOut: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var pckP: PackedVector2Array = CityGeom.positive(objLot.pckPolygon)
	var intCount: int = pckP.size()
	var vc2U: Vector2 = Vector2.RIGHT
	var fltLong: float = 0.0
	for intI: int in range(intCount):
		var vc2D: Vector2 = pckP[(intI + 1) % intCount] - pckP[intI]
		if vc2D.length() > fltLong:
			fltLong = vc2D.length()
			vc2U = vc2D.normalized()
	var vc2V: Vector2 = Vector2(-vc2U.y, vc2U.x)
	var fltU0: float = INF
	var fltU1: float = -INF
	var fltV0: float = INF
	var fltV1: float = -INF
	for vc2P: Vector2 in pckP:
		fltU0 = minf(fltU0, vc2P.dot(vc2U))
		fltU1 = maxf(fltU1, vc2P.dot(vc2U))
		fltV0 = minf(fltV0, vc2P.dot(vc2V))
		fltV1 = maxf(fltV1, vc2P.dot(vc2V))
	var vc3S: Vector3 = CityPlaceholders.VC3_CONTAINER
	var fltStepU: float = vc3S.x + 0.6
	var fltStepV: float = vc3S.z + 0.25
	var basC: Basis = Basis(Vector3(vc2U.x, 0.0, vc2U.y), Vector3.UP, Vector3(vc2V.x, 0.0, vc2V.y))
	var intRow: int = 0
	var fltV: float = fltV0 + 2.0 + fltStepV * 0.5
	while fltV < fltV1 - 2.0:
		var intCol: int = 0
		var fltU: float = fltU0 + 2.0 + fltStepU * 0.5
		while fltU < fltU1 - 2.0:
			var vc2C: Vector2 = vc2U * fltU + vc2V * fltV
			var bolInside: bool = true
			for vc2K: Vector2 in [vc2U * (vc3S.x * 0.5) + vc2V * (vc3S.z * 0.5), vc2U * (vc3S.x * 0.5) - vc2V * (vc3S.z * 0.5)]:
				if not CityGeom.contains_convex(pckP, vc2C + vc2K) or not CityGeom.contains_convex(pckP, vc2C - vc2K):
					bolInside = false
			if bolInside:
				var intStack: int = CitySettings.hash_ints([objData.intSeed, objLot.intIndex, intRow, intCol]) % 5
				for intLevel: int in range(intStack):
					var intC: int = CitySettings.hash_ints([objData.intSeed, objLot.intIndex, intRow, intCol, intLevel])
					CityPlaceholders.container(objOut, Transform3D(basC, Vector3(vc2C.x, Y_SLAB + 0.05 + float(intLevel) * vc3S.y, vc2C.y)), Vector3.ZERO, intC)
				_solid_stack(objCol, vc2C, vc2U, vc2V, Y_SLAB + 0.05, intStack)
				objData.note_stack(vc2C, vc2U, Y_SLAB + 0.05 + (0.0 if is_nan(objOut.fltPad) else objOut.fltPad), intStack)
			fltU += fltStepU
			intCol += 1
		intRow += 1
		# A lane for the straddle carriers after every second row.
		fltV += fltStepV + (6.0 if intRow % 2 == 0 else 0.0)


## The collision of a stack of intStack containers standing at height fltY, its middle at vc2At.
static func _solid_stack(objCol: CityMeshBuilder, vc2At: Vector2, vc2U: Vector2, vc2V: Vector2, fltY: float, intStack: int) -> void:
	if intStack <= 0:
		return
	var vc3Half: Vector3 = CityPlaceholders.VC3_CONTAINER * 0.5
	var fltHalfY: float = vc3Half.y * float(intStack)
	objCol.box(Vector3(vc2At.x, fltY + fltHalfY, vc2At.y), Vector3(vc2U.x, 0.0, vc2U.y) * vc3Half.x, Vector3(0.0, fltHalfY, 0.0),
		Vector3(vc2V.x, 0.0, vc2V.y) * vc3Half.z, Color.WHITE)


# ---------------------------------------------------------------- cables

## Cables across the cell's ground roads between buildings that face each other.
static func cables(objData: CityCellData, objOut: CityMeshBuilder) -> void:
	var dicLots: Dictionary[Vector2i, Array] = _lot_buckets(objData)
	var intRoad: int = 0
	for objRoad: CityCellData.Road in objData.arrRoads:
		intRoad += 1
		if objRoad.intDeck != CityCellData.Deck.GROUND or objRoad.intClass == CityCellData.RoadClass.DIAGONAL:
			continue
		var fltLen: float = objRoad.length()
		if fltLen < 20.0:
			continue
		objOut.intStreet = CityMeshBuilder.street_turn(objRoad.strName)
		var fltSpacing: float = FLT_CABLE_ARTERIAL
		var fltLow: float = FLT_CABLE_LOW
		match objRoad.intClass:
			CityCellData.RoadClass.ALLEY:
				fltSpacing = FLT_CABLE_ALLEY
				fltLow = FLT_CABLE_LOW_ALLEY
			CityCellData.RoadClass.STREET:
				fltSpacing = ARR_CABLE_STREET[clampi(objData.intStyle, 0, ARR_CABLE_STREET.size() - 1)]
				# The gothic quarter's houses are low (9 to 22 m), so its cables hang lower.
				if objData.intStyle == CityDistrictStyle.Style.GOTHIC:
					fltLow = FLT_CABLE_LOW_GOTHIC
		var vc2D: Vector2 = objRoad.direction()
		var vc2N: Vector2 = Vector2(-vc2D.y, vc2D.x)
		var fltReach: float = objRoad.fltWidth * 0.5 + (0.6 if objRoad.intClass == CityCellData.RoadClass.ALLEY else CityGen.objLayout.resSettings.fltPavementWidth) + 1.2
		var intStation: int = 0
		var fltS: float = 10.0 + fltSpacing * 0.5 * CitySettings.rand01([objData.intSeed, intRoad, 700])
		while fltS < fltLen - 10.0:
			var intSeed: int = CitySettings.hash_ints([objData.intSeed, intRoad, intStation, 701])
			fltS += fltSpacing * lerpf(0.7, 1.3, CitySettings.rand01([intSeed, 1]))
			intStation += 1
			if CitySettings.rand01([intSeed, 2]) > 0.75 or CityCrossings.near(objData, objRoad.vc2A + vc2D * fltS, 5.0):
				continue
			var fltSkew: float = (CitySettings.rand01([intSeed, 3]) - 0.5) * minf(fltSpacing * 0.5, 8.0)
			var vc2A: Vector2 = objRoad.vc2A + vc2D * (fltS - fltSkew * 0.5) + vc2N * fltReach
			var vc2B: Vector2 = objRoad.vc2A + vc2D * (fltS + fltSkew * 0.5) - vc2N * fltReach
			var objLotA: CityCellData.Lot = _lot_at(dicLots, vc2A)
			var objLotB: CityCellData.Lot = _lot_at(dicLots, vc2B)
			var fltTop: float = minf(_roof_height(objLotA), _roof_height(objLotB)) - 1.0
			var fltHigh: float = minf(fltTop, FLT_CABLE_HIGH)
			if fltHigh < fltLow:
				continue
			var intCables: int = 1 + CitySettings.hash_ints([intSeed, 4]) % (3 if objRoad.intClass == CityCellData.RoadClass.ALLEY or objData.intStyle == CityDistrictStyle.Style.GOTHIC else 2)
			# The lanterns belong to whoever's building the cable hangs from: either end's.
			var intPeople: int = CityPeople.Kind.HUMAN
			if objLotA != null and objLotB != null:
				intPeople = objLotA.intPeople if objLotA.intPeople != CityPeople.Kind.HUMAN else objLotB.intPeople
			var fltY: float = lerpf(fltLow, fltHigh, pow(CitySettings.rand01([intSeed, 5]), 1.5))
			for intC: int in range(intCables):
				var fltYA: float = clampf(fltY + float(intC) * 0.7, fltLow, fltHigh)
				var fltYB: float = clampf(fltYA + (CitySettings.rand01([intSeed, 6, intC]) - 0.5) * 4.0, fltLow, fltHigh)
				var vc2Shift: Vector2 = vc2D * (float(intC) * 0.5)
				var bolLanterns: bool = CitySettings.rand01([intSeed, 7, intC]) < 0.1 + objData.fltFantasy * 0.4
				_cable(objOut, Vector3(vc2A.x + vc2Shift.x, fltYA, vc2A.y + vc2Shift.y), Vector3(vc2B.x + vc2Shift.x, fltYB, vc2B.y + vc2Shift.y),
					lerpf(0.04, 0.1, CitySettings.rand01([intSeed, 8, intC])), bolLanterns, CitySettings.hash_ints([intSeed, 9, intC]), intPeople)


## The cell's building lots in FLT_BUCKET squares, for finding the building at a spot.
static func _lot_buckets(objData: CityCellData) -> Dictionary[Vector2i, Array]:
	var dicOut: Dictionary[Vector2i, Array] = {}
	for objBlock: CityCellData.Block in objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.fltHeight <= 0.0 or objLot.intType == CityCellData.LotType.KIOSK or objLot.intLandmark >= 0 or objLot.intPart >= 0:
				continue
			var rctBox: Rect2 = CityStreets._box(objLot.pckPolygon)
			for intZ: int in range(floori(rctBox.position.y / FLT_BUCKET), floori(rctBox.end.y / FLT_BUCKET) + 1):
				for intX: int in range(floori(rctBox.position.x / FLT_BUCKET), floori(rctBox.end.x / FLT_BUCKET) + 1):
					var vc2iKey: Vector2i = Vector2i(intX, intZ)
					if not dicOut.has(vc2iKey):
						dicOut[vc2iKey] = []
					dicOut[vc2iKey].append(objLot)
	return dicOut


## How high a cable can hang from a building: its roof, or its first step back (0 if there is none).
static func _roof_height(objLot: CityCellData.Lot) -> float:
	if objLot == null:
		return 0.0
	return Y_SLAB + (objLot.fltStreetWall if objLot.fltStreetWall > 0.0 else objLot.fltHeight)


## The building standing at a spot (null if none).
static func _lot_at(dicLots: Dictionary[Vector2i, Array], vc2P: Vector2) -> CityCellData.Lot:
	var vc2iKey: Vector2i = Vector2i(floori(vc2P.x / FLT_BUCKET), floori(vc2P.y / FLT_BUCKET))
	if not dicLots.has(vc2iKey):
		return null
	for varLot: Variant in dicLots[vc2iKey]:
		var objLot: CityCellData.Lot = varLot
		if CityGeom.contains_convex(objLot.pckPolygon, vc2P):
			return objLot
	return null


## One sagging cable from A to B (a parabola close enough to a catenary), as thin boxes,
## some hung with lanterns.
static func _cable(objOut: CityMeshBuilder, vc3A: Vector3, vc3B: Vector3, fltSagShare: float, bolLanterns: bool, intSeed: int,
		intPeople: int) -> void:
	var fltSpan: float = Vector2(vc3B.x - vc3A.x, vc3B.z - vc3A.z).length()
	var fltSag: float = fltSpan * fltSagShare
	var fltThick: float = 0.07
	var vc3Prev: Vector3 = vc3A
	for intI: int in range(1, INT_CABLE_SEGMENTS + 1):
		var fltT: float = float(intI) / float(INT_CABLE_SEGMENTS)
		var vc3P: Vector3 = vc3A.lerp(vc3B, fltT) - Vector3(0.0, fltSag * 4.0 * fltT * (1.0 - fltT), 0.0)
		_segment(objOut, vc3Prev, vc3P, fltThick, COL_CABLE)
		vc3Prev = vc3P
	if not bolLanterns:
		return
	var colLantern: Color = _their_light(CityGen.people(intPeople), COL_LANTERNS[intSeed % COL_LANTERNS.size()], intSeed, 114)
	objOut.set_people(intPeople, false, CitySettings.rand01([intSeed, 115]))
	var intCount: int = maxi(1, floori(fltSpan / 2.5) - 1)
	for intL: int in range(intCount):
		var fltT: float = float(intL + 1) / float(intCount + 1)
		var vc3P: Vector3 = vc3A.lerp(vc3B, fltT) - Vector3(0.0, fltSag * 4.0 * fltT * (1.0 - fltT) + 0.35, 0.0)
		objOut.box(vc3P, Vector3(0.16, 0.0, 0.0), Vector3(0.0, 0.22, 0.0), Vector3(0.0, 0.0, 0.16), colLantern)
	objOut.set_people(CityPeople.Kind.HUMAN)


## A thin box from A to B.
static func _segment(objOut: CityMeshBuilder, vc3A: Vector3, vc3B: Vector3, fltThick: float, colIn: Color) -> void:
	var vc3D: Vector3 = vc3B - vc3A
	var fltLen: float = vc3D.length()
	if fltLen < 0.01:
		return
	var vc3X: Vector3 = vc3D / fltLen
	var vc3Z: Vector3 = vc3X.cross(Vector3.UP)
	if vc3Z.length_squared() < 0.0001:
		vc3Z = Vector3.FORWARD
	vc3Z = vc3Z.normalized()
	var vc3Y: Vector3 = vc3Z.cross(vc3X).normalized()
	objOut.box((vc3A + vc3B) * 0.5, vc3X * (fltLen * 0.5 + fltThick * 0.5), vc3Y * (fltThick * 0.5), vc3Z * (fltThick * 0.5), colIn)


# ---------------------------------------------------------------- waterfront

## The cell's piers (CityPort): decks on piles with bollards (and their collision), lamps on
## plain piers, gantry cranes and stacks on container quays, the hall on the ferry terminal.
static func piers(objData: CityCellData, objLow: CityMeshBuilder, objTall: CityMeshBuilder, objDetails: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	# Piers and quays stand at the water's level, not on the hills (M4).
	var arrOn: Array[bool] = [objLow.bolTerrain, objTall.bolTerrain, objDetails.bolTerrain, objCol.bolTerrain]
	objLow.bolTerrain = false
	objTall.bolTerrain = false
	objDetails.bolTerrain = false
	objCol.bolTerrain = false
	_piers_at_water(objData, objLow, objTall, objDetails, objCol)
	objLow.bolTerrain = arrOn[0]
	objTall.bolTerrain = arrOn[1]
	objDetails.bolTerrain = arrOn[2]
	objCol.bolTerrain = arrOn[3]


static func _piers_at_water(objData: CityCellData, objLow: CityMeshBuilder, objTall: CityMeshBuilder, objDetails: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltWater: float = objData.fltWaterLevel
	for objPier: CityCellData.Pier in objData.arrPiers:
		if objPier.intKind == CityCellData.PierKind.GARAGE:
			continue # CityGarageMesh builds all of it.
		var bolPlain: bool = objPier.intKind == CityCellData.PierKind.PIER
		var colDeck: Color = CityPlaceholders.COL_DECK if bolPlain else CityPlaceholders.COL_CONCRETE
		objLow.prism(objPier.pckPolygon, Y_DECK - 0.6, Y_DECK, colDeck.darkened(0.3), colDeck, false, 0.0)
		objCol.prism(objPier.pckPolygon, Y_DECK - 0.6, Y_DECK, colDeck, colDeck, false, 0.0)
		var vc2Dir: Vector2 = objPier.vc2Dir
		var vc2Side: Vector2 = Vector2(-vc2Dir.y, vc2Dir.x)
		var fltHalf: float = objPier.fltWidth * 0.5
		var basPier: Basis = Basis(Vector3(vc2Side.x, 0.0, vc2Side.y), Vector3.UP, Vector3(vc2Dir.x, 0.0, vc2Dir.y))
		# Piles under the deck, and bollards along both edges.
		var intAcross: int = maxi(2, ceili(objPier.fltWidth / 8.0) + 1)
		# (From where the deck leaves the land: its first few metres run in under the park.)
		var fltS: float = CityPort.FLT_INLAND + 3.0
		while fltS <= objPier.fltLength - 1.0:
			for intK: int in range(intAcross):
				var fltO: float = lerpf(-fltHalf + 0.6, fltHalf - 0.6, float(intK) / float(intAcross - 1))
				var vc2P: Vector2 = objPier.vc2Root + vc2Dir * fltS + vc2Side * fltO
				var fltPileH: float = (Y_DECK - 0.6) - (fltWater - 2.0)
				objLow.box(Vector3(vc2P.x, fltWater - 2.0 + fltPileH * 0.5, vc2P.y), Vector3(0.3, 0.0, 0.0), Vector3(0.0, fltPileH * 0.5, 0.0), Vector3(0.0, 0.0, 0.3), CityPlaceholders.COL_PILE)
			for fltSideK: float in [-1.0, 1.0]:
				var vc2B: Vector2 = objPier.vc2Root + vc2Dir * fltS + vc2Side * ((fltHalf - 0.5) * fltSideK)
				objDetails.cone(Vector3(vc2B.x, Y_DECK, vc2B.y), 0.22, 0.22, 0.6, 6, CityPlaceholders.COL_BOLLARD, CityPlaceholders.COL_BOLLARD)
			fltS += 8.0
		match objPier.intKind:
			CityCellData.PierKind.PIER:
				var fltL: float = CityPort.FLT_INLAND + 6.0
				while fltL < objPier.fltLength:
					var vc2L: Vector2 = objPier.vc2Root + vc2Dir * fltL + vc2Side * (fltHalf - 1.2) * (1.0 if int(fltL / 14.0) % 2 == 0 else -1.0)
					objDetails.box(Vector3(vc2L.x, Y_DECK + 2.0, vc2L.y), Vector3(0.08, 0.0, 0.0), Vector3(0.0, 2.0, 0.0), Vector3(0.0, 0.0, 0.08), COL_POLE)
					objDetails.box(Vector3(vc2L.x, Y_DECK + 4.1, vc2L.y), Vector3(0.25, 0.0, 0.0), Vector3(0.0, 0.15, 0.0), Vector3(0.0, 0.0, 0.25), COL_LAMP)
					fltL += 14.0
			CityCellData.PierKind.CRANES:
				# Cranes along one long side, facing out over the water to where ships berth
				# (CityPort picks the side and the spots); stacks of containers on the rest.
				var fltCraneSide: float = objPier.fltCraneSide
				var vc2Out: Vector2 = vc2Side * fltCraneSide
				var basCrane: Basis = Basis(Vector3(vc2Dir.x, 0.0, vc2Dir.y), Vector3.UP, Vector3(vc2Out.x, 0.0, vc2Out.y))
				for intC: int in range(objPier.pckCranes.size()):
					var vc2C: Vector2 = objPier.vc2Root + vc2Dir * objPier.pckCranes[intC] + vc2Out * fltHalf
					for objInto: CityMeshBuilder in [objTall, objCol]:
						CityPlaceholders.gantry_crane(objInto, Transform3D(basCrane, Vector3(vc2C.x, Y_DECK, vc2C.y)),
							CitySettings.hash_ints([objPier.intSeed, 20, intC]))
				var vc3S: Vector3 = CityPlaceholders.VC3_CONTAINER
				var basStack: Basis = Basis(Vector3(vc2Dir.x, 0.0, vc2Dir.y), Vector3.UP, Vector3(vc2Side.x, 0.0, vc2Side.y))
				var fltV: float = -fltHalf + 2.0 + vc3S.z * 0.5
				var intRow: int = 0
				# Rows on the far side from the cranes, clear of their legs (19 m in).
				while fltV < fltHalf - 2.0:
					if not objPier.pckCranes.is_empty() and fltV * fltCraneSide > fltHalf - 20.0:
						fltV += vc3S.z + 0.25
						intRow += 1
						continue
					var fltU: float = 8.0
					var intCol: int = 0
					while fltU < objPier.fltLength - 8.0:
						var vc2P: Vector2 = objPier.vc2Root + vc2Dir * fltU + vc2Side * fltV
						var intStack: int = CitySettings.hash_ints([objPier.intSeed, 30, intRow, intCol]) % 4
						for intLevel: int in range(intStack):
							CityPlaceholders.container(objLow, Transform3D(basStack, Vector3(vc2P.x, Y_DECK + float(intLevel) * vc3S.y, vc2P.y)), Vector3.ZERO,
								CitySettings.hash_ints([objPier.intSeed, 31, intRow, intCol, intLevel]))
						_solid_stack(objCol, vc2P, vc2Dir, vc2Side, Y_DECK, intStack)
						objData.note_stack(vc2P, vc2Dir, Y_DECK, intStack)
						fltU += vc3S.x + 0.6
						intCol += 1
					fltV += vc3S.z + 0.25
					intRow += 1
			CityCellData.PierKind.PORT, CityCellData.PierKind.DOCK, CityCellData.PierKind.STOP:
				FerryMesh.landing(objPier, objLow, objDetails, objCol)
			CityCellData.PierKind.FERRY:
				var fltHall: float = objPier.fltLength * 0.45
				var vc2H: Vector2 = objPier.vc2Root + vc2Dir * (objPier.fltLength - fltHall * 0.5 - 4.0)
				for objInto: CityMeshBuilder in [objLow, objCol]:
					CityPlaceholders.ferry_terminal(objInto, Transform3D(basPier, Vector3(vc2H.x, Y_DECK, vc2H.y)), objPier.fltWidth - 4.0, fltHall)


# ---------------------------------------------------------------- out past the city

## The village and farm buildings standing in a cell with no city, and its village lanes
## (clipped to the outline, so they meet the next cell's exactly). The buildings are solid; the
## lanes lie on the ground, which is.
static func rural(objData: CityCellData, objVillage: CityMeshBuilder, objRoads: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	for objB: CityCellData.RuralBuilding in objData.arrRural:
		var xfB: Transform3D = Transform3D(Basis(Vector3.UP, objB.fltAngle), Vector3(objB.vc2Position.x, 0.0, objB.vc2Position.y))
		for objInto: CityMeshBuilder in [objVillage, objCol]:
			objInto.set_pad_at(objB.vc2Position)
			CityPlaceholders.rural(objInto, objB.intKind, xfB, objB.intSeed, pane_uv(objB.intSeed))
			objInto.clear_pad()
	for objRoad: CityCellData.Road in objData.arrVillageRoads:
		var pckLane: PackedVector2Array = CityGeom.clip_convex(CityGeom.ribbon(objRoad.vc2A, objRoad.vc2B, objRoad.fltWidth), objData.pckPolygon)
		if pckLane.size() >= 3:
			var fltTop: float = 0.03 if objRoad.intClass == CityCellData.RoadClass.STREET else 0.05
			objRoads.flat(pckLane, objRoad.fltTop if objRoad.fltTop > 0.0 else fltTop, COL_TRACK if objRoad.bolDirt else COL_LANE)
