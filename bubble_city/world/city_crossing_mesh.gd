class_name CityCrossingMesh
extends RefCounted
## The buildings over the road (CityCrossings), on a worker thread like CityWalledMesh, whose
## houses, arches and gatehouses they are made from:
##
## - A bridge: two floors across the street in the people's own walls, windows and roof, on an arch
##   that springs from the houses at its ends (those are CityWalledMesh's houses, as lots).
## - A gate tower: the people's gatehouse made as wide as the street, its two sides on the lots
##   there, and one of their ordinary towers standing on the floors over the road.
##
## What stands over the road is built as if on the ground, with the builders' pad (the lift given to
## every vertex) raised to where it stands, so any people's roof or tower can go up there.
## Undersides are solid too.

const PMesh: GDScript = preload("res://bubble_city/world/city_people_mesh.gd")
const EMesh: GDScript = preload("res://bubble_city/world/city_people_mesh_elves.gd")
const WMesh: GDScript = preload("res://bubble_city/world/city_walled_mesh.gd")
const Y_SLAB: float = 0.15
const COL_METAL: Color = Color(0.4, 0.38, 0.36, 0.0)
## How far a bridge's ends run into the houses, and how far its arch comes down their walls.
const FLT_INTO: float = 0.3
const FLT_ARCH: float = 2.4
## How far a bridge's sides stand in from its houses' (they are as wide as CityCrossings has the
## bridge), metres: level with them, the two walls flicker where it runs into them.
const FLT_BRIDGE_IN: float = 0.65


static func build(objData: CityCellData, objLow: CityMeshBuilder, objTall: CityMeshBuilder, objFine: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	for objCrossing: CityCellData.Crossing in objData.arrCrossings:
		for objB: CityMeshBuilder in [objLow, objTall, objFine]:
			objB.intStreet = CityMeshBuilder.street_turn(objCrossing.objLotA.strStreet)
		if objCrossing.intKind == CityCrossings.Kind.GATE_TOWER:
			_gate_tower(objData, objCrossing, objTall, objFine, objCol)
		else:
			_bridge(objData, objCrossing, objTall if objCrossing.objLotA.fltHeight >= CityBlockout.FLT_TALL else objLow, objFine, objCol)


## A Site for something standing fltLift over the cell's zero, on pckPart, facing along the road.
## Lifts the builders there: _lower() puts them back.
static func _site(objCrossing: CityCellData.Crossing, pckPart: PackedVector2Array, fltLift: float, fltTop: float, objBig: CityMeshBuilder, objFine: CityMeshBuilder,
		objCol: CityMeshBuilder, colWall: Color, intSalt: int) -> CityPeopleMesh.Site:
	var objSite: CityPeopleMesh.Site = CityPeopleMesh.Site.new()
	for objB: CityMeshBuilder in [objBig, objFine, objCol]:
		# (Even in a flat city, where they are otherwise not lifted at all.)
		objB.bolTerrain = true
		objB.fltPad = fltLift
	objSite.objBig = objBig
	objSite.objFine = objFine
	objSite.objTrim = objBig if fltTop >= CityBlockout.FLT_TALL else objFine
	objSite.objCol = objCol
	objSite.pckLot = pckPart
	var vc2Wide: Vector2 = PMesh._span(pckPart, objCrossing.vc2Front)
	# The front runs so that it faces out (CityGeom's winding).
	objSite.vc2Out = objCrossing.vc2Front
	objSite.vc2Along = Vector2(-objSite.vc2Out.y, objSite.vc2Out.x)
	var vc2Span: Vector2 = PMesh._span(pckPart, objSite.vc2Along)
	objSite.fltFront = vc2Span.y - vc2Span.x
	objSite.vc2A = objSite.vc2Along * vc2Span.x + objSite.vc2Out * vc2Wide.y
	objSite.fltDoor = objSite.fltFront * 0.5
	var fltAround: float = (objSite.fltFront + vc2Wide.y - vc2Wide.x) * 2.0
	objSite.fltDeep = CityGeom.area(pckPart) * 2.0 / maxf(fltAround, 1.0)
	objSite.fltTop = Y_SLAB + fltTop
	objSite.fltOver = 1.0
	objSite.colWall = colWall
	objSite.colLight = CityGen.people(objCrossing.intPeople).light_colour(3.0)
	objSite.intPeople = objCrossing.intPeople
	objSite.fltLit = objCrossing.fltLit
	objSite.intSeed = CitySettings.hash_ints([objCrossing.intSeed, intSalt])
	objSite.fltSeed = CitySettings.rand01([objSite.intSeed, 1])
	if objSite.intPeople == CityPeople.Kind.ORC:
		objSite.colWall = WMesh.orc_wall(objSite)
	return objSite


static func _lower(arrBuilders: Array[CityMeshBuilder], bolTerrain: bool) -> void:
	for objB: CityMeshBuilder in arrBuilders:
		objB.clear_pad()
		objB.bolTerrain = bolTerrain
		objB.set_people(CityPeople.Kind.HUMAN)


## The lowest and highest the ground is under an outline, as the meshes have it.
static func _ground(objOut: CityMeshBuilder, pckPoly: PackedVector2Array) -> Vector2:
	var vc2Out: Vector2 = Vector2(INF, -INF)
	var vc2C: Vector2 = CityGeom.centroid(pckPoly)
	for intI: int in range(pckPoly.size()):
		for vc2P: Vector2 in [pckPoly[intI], (pckPoly[intI] + pckPoly[(intI + 1) % pckPoly.size()]) * 0.5, vc2C]:
			var fltG: float = objOut.ground_at(vc2P.x, vc2P.y)
			vc2Out = Vector2(minf(vc2Out.x, fltG), maxf(vc2Out.y, fltG))
	return vc2Out


## A solid underside.
static func _solid_floor(objCol: CityMeshBuilder, pckPoly: PackedVector2Array, fltY: float) -> void:
	objCol.quad_out(Vector3(pckPoly[0].x, fltY, pckPoly[0].y), Vector3(pckPoly[1].x, fltY, pckPoly[1].y), Vector3(pckPoly[2].x, fltY, pckPoly[2].y),
		Vector3(pckPoly[3].x, fltY, pckPoly[3].y), Vector3.DOWN, Color.WHITE)


# ---------------------------------------------------------------- bridges

static func _bridge(objData: CityCellData, objCrossing: CityCellData.Crossing, objBig: CityMeshBuilder, objFine: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var bolTerrain: bool = objBig.bolTerrain
	var fltWide: float = objCrossing.fltWide - 2.0 * FLT_BRIDGE_IN
	var pckOver: PackedVector2Array = objCrossing.outline(objCrossing.fltHalf, objCrossing.fltWide)
	var fltLift: float = _ground(objBig, pckOver).y + objCrossing.fltUnder - Y_SLAB
	var fltShare: float = WMesh.ARR_WALL_SHARE[objCrossing.intPeople]
	var fltEave: float = Y_SLAB + CityCrossings.FLT_BRIDGE_WALLS
	var pckBody: PackedVector2Array = objCrossing.outline(objCrossing.fltHalf + FLT_INTO, fltWide)
	var objSite: CityPeopleMesh.Site = _site(objCrossing, pckBody, fltLift, CityCrossings.FLT_BRIDGE_WALLS / fltShare, objBig, objFine, objCol,
		CityBuildings.lot_colour(objData, objCrossing.objLotA), 1)
	if objBig.bolSurfaceUv and objCrossing.objLotA.fltHeight >= CityBlockout.FLT_TALL:
		objSite.objTrim = objBig
	var colStone: Color = WMesh._stone_colour(objSite)
	PMesh._mass(objSite, pckBody, Y_SLAB, fltEave, objSite.colWall, WMesh.ARR_WINDOWS[objSite.intPeople], true, Vector2.ZERO, WMesh._wall_part(objSite))
	WMesh._roof(objSite, fltEave, objCrossing.objLotA)
	# What it stands on.
	PMesh._stone(objSite, objBig)
	PMesh._slab(objBig, objCrossing.outline(objCrossing.fltHalf + FLT_INTO, fltWide + 0.4), Y_SLAB - 0.35, Y_SLAB + 0.4, colStone)
	_solid_floor(objCol, pckBody, Y_SLAB - 0.35)
	var fltRise: float = FLT_ARCH if objSite.intPeople != CityPeople.Kind.DARK_ORDER else FLT_ARCH * 0.6
	WMesh._arch(objSite, FLT_INTO, objSite.fltFront - FLT_INTO, fltWide, Y_SLAB - 0.3, colStone, Y_SLAB - 0.3 - fltRise, false)
	_lanterns(objSite, fltWide)
	_lower([objBig, objFine, objCol], bolTerrain)


## A pair of lanterns hung under a bridge, over the pavements.
static func _lanterns(objSite: CityPeopleMesh.Site, fltDeep: float) -> void:
	for fltShare: float in [0.27, 0.73]:
		var vc3At: Vector3 = objSite.at(objSite.fltFront * fltShare, Y_SLAB, -fltDeep * 0.5)
		PMesh._struts(objSite, objSite.objFine)
		objSite.objFine.tube(vc3At, vc3At + Vector3(0.0, -1.0, 0.0), 0.05, 0.05, 4, COL_METAL, false)
		PMesh._metal(objSite, objSite.objFine)
		objSite.objFine.tube(vc3At + Vector3(0.0, -1.15, 0.0), vc3At + Vector3(0.0, -0.95, 0.0), 0.36, 0.1, 8, COL_METAL)
		PMesh._light(objSite, objSite.objFine, int(fltShare * 10.0))
		objSite.objFine.tube(vc3At + Vector3(0.0, -1.7, 0.0), vc3At + Vector3(0.0, -1.14, 0.0), 0.2, 0.28, 8, objSite.colLight)


# ---------------------------------------------------------------- gate towers

static func _gate_tower(objData: CityCellData, objCrossing: CityCellData.Crossing, objBig: CityMeshBuilder, objFine: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var bolTerrain: bool = objBig.bolTerrain
	var pckWhole: PackedVector2Array = objCrossing.outline(objCrossing.fltHalf + objCrossing.fltBase, objCrossing.fltWide)
	var vc2Ground: Vector2 = _ground(objBig, pckWhole)
	# It stands on the lowest ground under it; the arch is the higher for that, so the road at the
	# top of the slope has its room too.
	var fltSlope: float = vc2Ground.y - vc2Ground.x
	var colWall: Color = CityBuildings.lot_colour(objData, objCrossing.objLotA)
	var objSite: CityPeopleMesh.Site = _site(objCrossing, pckWhole, vc2Ground.x, objCrossing.fltHeight + fltSlope, objBig, objFine, objCol, colWall, 2)
	objSite.objTrim = objBig
	var fltArch: float = Y_SLAB + objCrossing.fltUnder + fltSlope
	var fltFloors: float = Y_SLAB + (objCrossing.fltHeight + fltSlope) * 0.72
	WMesh._gatehouse(objSite, objCrossing.fltHalf * 2.0, fltArch, fltFloors, false)
	for objLot: CityCellData.Lot in [objCrossing.objLotA, objCrossing.objLotB]:
		objLot.fltStreetWall = objSite.fltStreetWall
	_solid_floor(objCol, objCrossing.outline(objCrossing.fltHalf, objCrossing.fltWide - 0.2), fltArch)
	_doors(objSite, objCrossing)
	# The terrace round the tower's foot.
	PMesh._stone(objSite, objBig)
	PMesh._slab(objBig, objCrossing.outline(objCrossing.fltHalf, objCrossing.fltWide + 0.5), fltFloors - 0.7, fltFloors + 0.3, WMesh._stone_colour(objSite))
	var pckTower: PackedVector2Array = objCrossing.outline(objCrossing.fltHalf - 0.6, objCrossing.fltWide - 1.8)
	var objTower: CityPeopleMesh.Site = _site(objCrossing, pckTower, vc2Ground.x + fltFloors + 0.3 - Y_SLAB, objCrossing.fltTower, objBig, objFine, objCol, colWall, 3)
	objTower.objTrim = objBig
	PMesh.shape(objTower)
	_lower([objBig, objFine, objCol], bolTerrain)


## A door into each side from the way through, with a lamp over it.
static func _doors(objSite: CityPeopleMesh.Site, objCrossing: CityCellData.Crossing) -> void:
	for fltSide: float in [-1.0, 1.0]:
		var vc2In: Vector2 = -objSite.vc2Along * fltSide
		var vc2At: Vector2 = objCrossing.vc2Mid - vc2In * objCrossing.fltHalf
		var objOut: CityMeshBuilder = objSite.objFine
		objOut.set_people(CityPeople.Kind.HUMAN)
		objOut.intPart = CityMeshBuilder.Part.PLAIN
		PMesh._fin(objOut, vc2At, objSite.vc2Out, vc2In, 2.4, 0.1, Y_SLAB, Y_SLAB + 3.0, WMesh.COL_DARK)
		PMesh._metal(objSite, objOut)
		for fltEdge: float in [-1.35, 1.35]:
			PMesh._fin(objOut, vc2At + objSite.vc2Out * fltEdge, objSite.vc2Out, vc2In, 0.3, 0.25, Y_SLAB, Y_SLAB + 3.3, COL_METAL)
		PMesh._fin(objOut, vc2At, objSite.vc2Out, vc2In, 3.4, 0.35, Y_SLAB + 3.0, Y_SLAB + 3.3, COL_METAL, true)
		PMesh._light(objSite, objOut, 12)
		PMesh._fin(objOut, vc2At, objSite.vc2Out, vc2In, 1.2, 0.3, Y_SLAB + 3.45, Y_SLAB + 3.75, objSite.colLight, true)
