class_name CityGarageMesh
extends RefCounted
## Builds the garages (CityGarages says where), on a worker thread like CityBuildings: a placeholder
## canopy over a row of fuel pumps, a shop with a lit front, an open repair bay with a lift and tools,
## and a tall sign at the corner. The lights are in the colour of whoever's garage it is.
##
## In its own frame: x along the street, y up from the pavement, z out of the front, the middle of
## its ground at 0, 0. The forecourt is its flat lot, which follows the ground; the pumps and the
## building each stand level.
##
## A water garage is the ferry terminal's hall (CityPlaceholders.ferry_terminal) made over for the jetski: pumps along
## both edges of its pier under canopies, and a dock cut into the pier's end that you ride into, under the hall's roof.

const Y_SLAB: float = 0.15
const FLT_CANOPY_HIGH: float = 5.2
const FLT_ROOF: float = 5.4
const FLT_DOOR: float = 4.3
const FLT_WALL: float = 0.35
## A water garage: its deck, its roof's underside and its canopies', and how deep its walls go under the water.
const Y_DECK: float = CityBuildings.Y_DECK
const FLT_HALL_HIGH: float = 6.0
const FLT_SIDE_CANOPY: float = 4.4
const FLT_CANOPY_OUT: float = 4.0
const FLT_UNDER_WATER: float = 2.0
const COL_STEEL: Color = Color(0.7, 0.72, 0.74, 0.02)
const COL_WALL: Color = Color(0.42, 0.43, 0.45, 0.02)
const COL_ROOF: Color = Color(0.16, 0.16, 0.18, 0.0)
const COL_DARK: Color = Color(0.08, 0.08, 0.09, 0.0)
const COL_FLOOR: Color = Color(0.3, 0.3, 0.31, 0.0)
const COL_CONCRETE: Color = Color(0.5, 0.5, 0.49, 0.0)
const COL_WHITE: Color = Color(0.85, 0.86, 0.84, 0.06)
const COL_GLASS: Color = Color(1.0, 0.86, 0.6, 0.9)
const COL_LAMP: Color = Color(1.0, 0.95, 0.86, 3.0)
const COL_SCREEN: Color = Color(0.4, 0.9, 1.0, 2.5)
const COL_TOOLS: Color = Color(0.6, 0.12, 0.08, 0.0)
const COL_HUMAN: Color = Color(1.0, 0.55, 0.12, 2.5)


static func build(objData: CityCellData, objLow: CityMeshBuilder, objFine: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	for objGarage: CityCellData.Garage in objData.arrGarages:
		if objGarage.bolWater:
			_build_on_water(objData, objGarage, objLow, objFine, objCol)
		else:
			_build_one(objGarage, objLow, objFine, objCol)


static func _build_one(objGarage: CityCellData.Garage, objLow: CityMeshBuilder, objFine: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var vc2F: Vector2 = objGarage.vc2Front
	var xfSite: Transform3D = Transform3D(Basis(Vector3(vc2F.y, 0.0, -vc2F.x), Vector3.UP, Vector3(vc2F.x, 0.0, vc2F.y)),
		Vector3(objGarage.vc2Mid.x, Y_SLAB, objGarage.vc2Mid.y))
	var resPeople: CityPeople = CityGen.people(objGarage.objBlock.intPeople)
	var colLight: Color = COL_HUMAN if resPeople == null else resPeople.light_colour(2.5)
	var vc2H: Vector2 = objGarage.vc2Size * 0.5
	_forecourt(xfSite, vc2H, colLight, objGarage, objLow, objFine, objCol)
	_building(xfSite, vc2H, colLight, objGarage, objLow, objFine, objCol)
	for objB: CityMeshBuilder in [objLow, objFine, objCol]:
		objB.clear_pad()


## Stands what comes next on the ground at a spot of the garage.
static func _stand(objGarage: CityCellData.Garage, vc2Local: Vector2, arrInto: Array[CityMeshBuilder]) -> float:
	var vc2At: Vector2 = objGarage.spot(vc2Local)
	var fltLevel: float = arrInto[0].ground_at(vc2At.x, vc2At.y)
	for objB: CityMeshBuilder in arrInto:
		objB.fltPad = fltLevel
	return fltLevel


## A box drawn and solid.
static func _solid(objOut: CityMeshBuilder, objCol: CityMeshBuilder, xfSite: Transform3D, vc3At: Vector3, vc3Size: Vector3, colIn: Color) -> void:
	CityPlaceholders.box(objOut, xfSite, vc3At, vc3Size, colIn)
	CityPlaceholders.box(objCol, xfSite, vc3At, vc3Size, Color.WHITE)


static func _forecourt(xfSite: Transform3D, vc2H: Vector2, colLight: Color, objGarage: CityCellData.Garage, objLow: CityMeshBuilder,
		objFine: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltZ: float = vc2H.y - CityGarages.FLT_PUMPS
	var fltHalf: float = vc2H.x - 5.0
	_stand(objGarage, Vector2(0.0, fltZ), [objLow, objFine, objCol])
	# The canopy.
	_solid(objLow, objCol, xfSite, Vector3(0.0, FLT_CANOPY_HIGH + 0.35, fltZ), Vector3(fltHalf * 2.0, 0.7, 11.0), COL_WHITE)
	CityPlaceholders.box(objFine, xfSite, Vector3(0.0, FLT_CANOPY_HIGH + 0.35, fltZ), Vector3(fltHalf * 2.0 + 0.2, 0.22, 11.2), colLight)
	for fltSide: float in [-2.6, 2.6]:
		CityPlaceholders.box(objFine, xfSite, Vector3(0.0, FLT_CANOPY_HIGH - 0.04, fltZ + fltSide), Vector3(fltHalf * 2.0 - 3.0, 0.08, 0.6), COL_LAMP)
	# The island, its posts and the pumps.
	_solid(objLow, objCol, xfSite, Vector3(0.0, 0.0, fltZ), Vector3(fltHalf * 1.35, 0.5, 1.1), COL_CONCRETE)
	for fltX: float in [-0.6, 0.6]:
		_solid(objLow, objCol, xfSite, Vector3(fltHalf * fltX, FLT_CANOPY_HIGH * 0.5, fltZ), Vector3(0.4, FLT_CANOPY_HIGH, 0.4), COL_STEEL)
	for fltX: float in [-0.36, 0.0, 0.36]:
		_solid(objFine, objCol, xfSite, Vector3(fltHalf * fltX, 1.1, fltZ), Vector3(0.95, 1.75, 0.6), COL_STEEL)
		CityPlaceholders.box(objFine, xfSite, Vector3(fltHalf * fltX, 2.08, fltZ), Vector3(1.05, 0.22, 0.7), colLight)
		for fltFace: float in [-1.0, 1.0]:
			CityPlaceholders.box(objFine, xfSite, Vector3(fltHalf * fltX, 1.5, fltZ + fltFace * 0.31), Vector3(0.6, 0.35, 0.04), COL_SCREEN)
			# The hose, on its hook.
			CityPlaceholders.box(objFine, xfSite, Vector3(fltHalf * fltX + 0.52, 1.0, fltZ + fltFace * 0.12), Vector3(0.09, 1.1, 0.09), COL_DARK)
	# The sign at the street's corner.
	var fltPole: float = -vc2H.x + 1.0
	_solid(objLow, objCol, xfSite, Vector3(fltPole, 3.6, vc2H.y - 1.0), Vector3(0.35, 7.6, 0.35), COL_STEEL)
	CityPlaceholders.box(objLow, xfSite, Vector3(fltPole, 7.6, vc2H.y - 1.0), Vector3(0.5, 3.4, 1.9), COL_DARK)
	CityPlaceholders.box(objFine, xfSite, Vector3(fltPole, 9.4, vc2H.y - 1.0), Vector3(0.6, 0.2, 2.0), colLight)
	CityPlaceholders.box(objFine, xfSite, Vector3(fltPole, 5.8, vc2H.y - 1.0), Vector3(0.6, 0.2, 2.0), colLight)


static func _building(xfSite: Transform3D, vc2H: Vector2, colLight: Color, objGarage: CityCellData.Garage, objLow: CityMeshBuilder,
		objFine: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltBack: float = -vc2H.y
	var fltFront: float = fltBack + CityGarages.FLT_BUILDING
	var fltSplit: float = vc2H.x - CityGarages.FLT_BAY # The wall between the shop and the bay.
	var fltDeep: float = CityGarages.FLT_BUILDING
	# Level with the ground in front of the bay's door, on a base that goes down where it falls away.
	_stand(objGarage, Vector2((fltSplit + vc2H.x) * 0.5, fltFront), [objLow, objFine, objCol])
	_solid(objLow, objCol, xfSite, Vector3(0.0, -0.95, (fltBack + fltFront) * 0.5), Vector3(vc2H.x * 2.0 - 0.1, 2.04, fltDeep), COL_FLOOR)
	# The shop, on the left seen from inside the bay: a plain box with a lit glass front.
	var fltShop: float = fltSplit + vc2H.x
	var fltShopX: float = -vc2H.x + fltShop * 0.5
	var fltZ: float = (fltBack + fltFront) * 0.5
	_solid(objLow, objCol, xfSite, Vector3(fltShopX, FLT_ROOF * 0.5, fltZ), Vector3(fltShop - 0.1, FLT_ROOF, fltDeep - 0.1), COL_WALL)
	CityPlaceholders.box(objFine, xfSite, Vector3(fltShopX, 1.75, fltFront + 0.02), Vector3(fltShop - 1.6, 2.5, 0.1), COL_GLASS)
	var intPanes: int = maxi(roundi((fltShop - 1.6) / 2.2), 1)
	for intI: int in range(intPanes + 1):
		CityPlaceholders.box(objFine, xfSite, Vector3(fltShopX + (fltShop - 1.6) * (float(intI) / float(intPanes) - 0.5), 1.75, fltFront + 0.09), Vector3(0.1, 2.6, 0.08), COL_DARK)
	# The bay: three walls and a roof.
	var fltBayX: float = (fltSplit + vc2H.x) * 0.5
	var fltWide: float = CityGarages.FLT_BAY
	_solid(objLow, objCol, xfSite, Vector3(fltBayX, FLT_ROOF * 0.5, fltBack + FLT_WALL * 0.5 + 0.05), Vector3(fltWide - 0.1, FLT_ROOF, FLT_WALL), COL_WALL)
	_solid(objLow, objCol, xfSite, Vector3(vc2H.x - FLT_WALL * 0.5 - 0.05, FLT_ROOF * 0.5, fltZ), Vector3(FLT_WALL, FLT_ROOF, fltDeep - 0.1), COL_WALL)
	_solid(objLow, objCol, xfSite, Vector3(fltBayX, (FLT_DOOR + FLT_ROOF) * 0.5, fltFront - 0.25), Vector3(fltWide - 0.1, FLT_ROOF - FLT_DOOR, 0.4), COL_WALL)
	_solid(objLow, objCol, xfSite, Vector3(0.0, FLT_ROOF + 0.15, fltZ), Vector3(vc2H.x * 2.0 + 0.1, 0.3, fltDeep + 0.3), COL_ROOF)
	CityPlaceholders.box(objFine, xfSite, Vector3(0.0, FLT_ROOF - 0.1, fltFront + 0.1), Vector3(vc2H.x * 2.0, 0.18, 0.12), colLight)
	# Its door, rolled up, and lamps inside.
	CityPlaceholders.box(objFine, xfSite, Vector3(fltBayX, FLT_DOOR + 0.1, fltFront - 0.55), Vector3(fltWide - 1.0, 0.5, 0.5), COL_STEEL)
	for fltAcross: float in [-0.25, 0.25]:
		CityPlaceholders.box(objFine, xfSite, Vector3(fltBayX + fltWide * fltAcross, FLT_ROOF - 0.25, fltZ), Vector3(0.35, 0.1, fltDeep - 2.5), COL_LAMP)
	# A bench and tools along the back, tyres, and striped edges to the door.
	_solid(objFine, objCol, xfSite, Vector3(fltBayX - 1.5, 0.5, fltBack + 0.85), Vector3(5.0, 0.9, 0.7), COL_TOOLS)
	CityPlaceholders.box(objFine, xfSite, Vector3(fltBayX - 1.5, 2.1, fltBack + 0.46), Vector3(5.0, 1.5, 0.08), COL_DARK)
	for intI: int in range(5):
		CityPlaceholders.box(objFine, xfSite, Vector3(fltBayX - 3.5 + float(intI), 2.1, fltBack + 0.55), Vector3(0.12, 0.6 + 0.12 * float(intI % 3), 0.06), COL_STEEL)
	for intI: int in range(3):
		var vc3Tyre: Vector3 = xfSite * Vector3(vc2H.x - 1.2, 0.1 + 0.28 * float(intI), fltBack + 1.2)
		objFine.tube(vc3Tyre, vc3Tyre + Vector3.UP * 0.26, 0.42, 0.42, 10, COL_DARK)
	for fltX: float in [fltSplit + 0.12, vc2H.x - 0.25]:
		for intI: int in range(6):
			CityPlaceholders.box(objFine, xfSite, Vector3(fltX, 0.35 + 0.5 * float(intI), fltFront + 0.03), Vector3(0.24, 0.25, 0.08), COL_WHITE if intI % 2 == 0 else COL_DARK)


# ---------------------------------------------------------------- on the water

## In its own frame: x across the pier, y up from its deck, z out to the open water, the hall's middle at 0, 0.
static func _build_on_water(objData: CityCellData, objGarage: CityCellData.Garage, objLow: CityMeshBuilder, objFine: CityMeshBuilder,
		objCol: CityMeshBuilder) -> void:
	# It stands at the water's level, not on the hills.
	var arrInto: Array[CityMeshBuilder] = [objLow, objFine, objCol]
	var arrOn: Array[bool] = []
	for objB: CityMeshBuilder in arrInto:
		arrOn.append(objB.bolTerrain)
		objB.bolTerrain = false
	var vc2F: Vector2 = objGarage.vc2Front
	var xfSite: Transform3D = Transform3D(Basis(Vector3(vc2F.y, 0.0, -vc2F.x), Vector3.UP, Vector3(vc2F.x, 0.0, vc2F.y)),
		Vector3(objGarage.vc2Mid.x, Y_DECK, objGarage.vc2Mid.y))
	var resPeople: CityPeople = CityGen.people(objGarage.objBlock.intPeople)
	var colLight: Color = COL_HUMAN if resPeople == null else resPeople.light_colour(2.5)
	_pier(xfSite, objData.fltWaterLevel - Y_DECK, objLow, objFine, objCol)
	_hall(xfSite, colLight, objLow, objFine, objCol)
	for fltSide: float in [-1.0, 1.0]:
		_water_pumps(xfSite, fltSide, colLight, objLow, objFine, objCol)
	for intI: int in range(arrInto.size()):
		arrInto[intI].bolTerrain = arrOn[intI]


## The deck, on piles, with the dock cut out of its end.
static func _pier(xfSite: Transform3D, fltWater: float, objLow: CityMeshBuilder, objFine: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltEnd: float = CityGarages.FLT_HALL * 0.5
	var fltDock: float = fltEnd - CityGarages.FLT_DOCK
	var fltRoot: float = fltEnd - CityGarages.FLT_PIER - CityPort.FLT_INLAND
	var fltWide: float = CityGarages.FLT_PIER_WIDE
	var fltSlip: float = CityGarages.FLT_DOCK_WIDE
	var fltStrip: float = (fltWide - fltSlip) * 0.5
	_solid(objLow, objCol, xfSite, Vector3(0.0, -0.3, (fltRoot + fltDock) * 0.5), Vector3(fltWide, 0.6, fltDock - fltRoot), COL_CONCRETE)
	# The dock's sides and back go down into the water.
	var fltFoot: float = fltWater - FLT_UNDER_WATER
	_solid(objLow, objCol, xfSite, Vector3(0.0, (fltFoot - 0.6) * 0.5, fltDock - 0.25), Vector3(fltSlip + 0.6, -0.6 - fltFoot, 0.5), COL_WALL)
	for fltSide: float in [-1.0, 1.0]:
		_solid(objLow, objCol, xfSite, Vector3(fltSide * (fltSlip + fltStrip) * 0.5, -0.3, (fltDock + fltEnd) * 0.5),
			Vector3(fltStrip, 0.6, CityGarages.FLT_DOCK), COL_CONCRETE)
		_solid(objLow, objCol, xfSite, Vector3(fltSide * (fltSlip * 0.5 + 0.15), (fltFoot - 0.6) * 0.5, (fltDock + fltEnd) * 0.5),
			Vector3(0.3, -0.6 - fltFoot, CityGarages.FLT_DOCK), COL_WALL)
		# Tyres to bump against, and a striped edge.
		for intI: int in range(4):
			var vc3Tyre: Vector3 = Vector3(fltSide * fltSlip * 0.5, fltWater + 0.75, fltDock + 1.5 + 3.0 * float(intI))
			objFine.tube(xfSite * vc3Tyre, xfSite * (vc3Tyre - Vector3(fltSide * 0.22, 0.0, 0.0)), 0.42, 0.42, 10, COL_DARK)
		for intI: int in range(12):
			CityPlaceholders.box(objFine, xfSite, Vector3(fltSide * (fltSlip * 0.5 + 0.12), 0.02, fltDock + 0.5 + float(intI)), Vector3(0.24, 0.06, 1.0),
				COL_WHITE if intI % 2 == 0 else COL_DARK)
	var fltZ: float = fltRoot + CityPort.FLT_INLAND + 3.0
	while fltZ < fltEnd:
		for fltShare: float in [-0.5, 0.0, 0.5]:
			if fltShare == 0.0 and fltZ > fltDock - 1.0:
				continue
			_solid(objLow, objCol, xfSite, Vector3(fltShare * (fltWide - 1.2), (fltFoot - 0.6) * 0.5, fltZ), Vector3(0.6, -0.6 - fltFoot, 0.6), CityPlaceholders.COL_PILE)
		fltZ += 8.0


static func _hall(xfSite: Transform3D, colLight: Color, objLow: CityMeshBuilder, objFine: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltEnd: float = CityGarages.FLT_HALL * 0.5
	var fltDock: float = fltEnd - CityGarages.FLT_DOCK
	var fltWide: float = CityGarages.FLT_HALL_WIDE
	var fltShopLong: float = CityGarages.FLT_HALL - CityGarages.FLT_DOCK
	var fltShopZ: float = (fltDock - fltEnd) * 0.5
	var fltDockZ: float = (fltDock + fltEnd) * 0.5
	# The shop, towards the land: solid, with lit glass down both sides and at its end.
	_solid(objLow, objCol, xfSite, Vector3(0.0, FLT_HALL_HIGH * 0.5, fltShopZ), Vector3(fltWide, FLT_HALL_HIGH, fltShopLong), COL_WALL)
	CityPlaceholders.box(objFine, xfSite, Vector3(0.0, 1.8, fltShopZ - 0.03), Vector3(fltWide + 0.08, 2.5, fltShopLong - 1.6), COL_GLASS)
	CityPlaceholders.box(objFine, xfSite, Vector3(0.0, 1.8, -fltEnd - 0.02), Vector3(fltWide - 1.6, 2.5, 0.08), COL_GLASS)
	for intI: int in range(7):
		CityPlaceholders.box(objFine, xfSite, Vector3(0.0, 1.8, -fltEnd + 0.8 + (fltShopLong - 1.6) * float(intI) / 6.0), Vector3(fltWide + 0.2, 2.6, 0.12), COL_DARK)
	for intI: int in range(6):
		CityPlaceholders.box(objFine, xfSite, Vector3((fltWide - 1.6) * (float(intI) / 5.0 - 0.5), 1.8, -fltEnd - 0.05), Vector3(0.12, 2.6, 0.1), COL_DARK)
	# The walls over the dock, the beam across its mouth, and one roof over it all.
	for fltSide: float in [-1.0, 1.0]:
		_solid(objLow, objCol, xfSite, Vector3(fltSide * (fltWide - FLT_WALL) * 0.5, FLT_HALL_HIGH * 0.5, fltDockZ), Vector3(FLT_WALL, FLT_HALL_HIGH, CityGarages.FLT_DOCK), COL_WALL)
	_solid(objLow, objCol, xfSite, Vector3(0.0, (FLT_DOOR + FLT_HALL_HIGH) * 0.5, fltEnd - 0.2), Vector3(fltWide, FLT_HALL_HIGH - FLT_DOOR, 0.4), COL_WALL)
	_solid(objLow, objCol, xfSite, Vector3(0.0, FLT_HALL_HIGH + 0.3, 0.0), Vector3(fltWide + 1.6, 0.6, CityGarages.FLT_HALL + 1.6), COL_ROOF)
	CityPlaceholders.box(objFine, xfSite, Vector3(0.0, FLT_HALL_HIGH + 0.3, 0.0), Vector3(fltWide + 1.8, 0.2, CityGarages.FLT_HALL + 1.8), colLight)
	CityPlaceholders.box(objFine, xfSite, Vector3(0.0, FLT_DOOR + 0.1, fltEnd - 0.65), Vector3(fltWide - 1.0, 0.5, 0.5), COL_STEEL)
	for fltX: float in [-2.4, 2.4]:
		CityPlaceholders.box(objFine, xfSite, Vector3(fltX, FLT_HALL_HIGH - 0.06, fltDockZ), Vector3(0.35, 0.1, CityGarages.FLT_DOCK - 2.5), COL_LAMP)
	# A hoist on a rail over the dock, and tools and a bench on the quay beside it.
	CityPlaceholders.box(objFine, xfSite, Vector3(0.0, FLT_HALL_HIGH - 0.35, fltDockZ), Vector3(0.3, 0.4, CityGarages.FLT_DOCK - 1.0), COL_STEEL)
	CityPlaceholders.box(objFine, xfSite, Vector3(0.0, FLT_HALL_HIGH - 0.8, fltDock + 3.0), Vector3(0.9, 0.6, 0.9), colLight)
	CityPlaceholders.box(objFine, xfSite, Vector3(0.0, FLT_HALL_HIGH - 1.7, fltDock + 3.0), Vector3(0.08, 1.4, 0.08), COL_DARK)
	_solid(objFine, objCol, xfSite, Vector3(-fltWide * 0.5 + 0.75, 0.45, fltDockZ - 1.0), Vector3(0.7, 0.9, 5.0), COL_TOOLS)
	CityPlaceholders.box(objFine, xfSite, Vector3(-fltWide * 0.5 + FLT_WALL + 0.05, 2.1, fltDockZ - 1.0), Vector3(0.08, 1.5, 5.0), COL_DARK)
	for intI: int in range(5):
		CityPlaceholders.box(objFine, xfSite, Vector3(-fltWide * 0.5 + FLT_WALL + 0.12, 2.1, fltDockZ - 3.0 + float(intI)), Vector3(0.06, 0.6 + 0.12 * float(intI % 3), 0.12), COL_STEEL)


## Pumps on one edge of the deck, under a canopy that reaches out over the water.
static func _water_pumps(xfSite: Transform3D, fltSide: float, colLight: Color, objLow: CityMeshBuilder, objFine: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var fltEdge: float = CityGarages.FLT_PIER_WIDE * 0.5
	var fltIn: float = CityGarages.FLT_HALL_WIDE * 0.5
	var fltLong: float = CityGarages.FLT_HALL - CityGarages.FLT_DOCK
	var fltZ: float = CityGarages.FLT_DOCK * -0.5
	var fltOut: float = fltEdge + FLT_CANOPY_OUT
	var fltMid: float = fltSide * (fltIn + fltOut) * 0.5
	_solid(objLow, objCol, xfSite, Vector3(fltMid, FLT_SIDE_CANOPY + 0.25, fltZ), Vector3(fltOut - fltIn, 0.5, fltLong), COL_WHITE)
	CityPlaceholders.box(objFine, xfSite, Vector3(fltMid, FLT_SIDE_CANOPY + 0.25, fltZ), Vector3(fltOut - fltIn + 0.2, 0.18, fltLong + 0.2), colLight)
	CityPlaceholders.box(objFine, xfSite, Vector3(fltSide * (fltEdge + 0.6), FLT_SIDE_CANOPY - 0.04, fltZ), Vector3(0.6, 0.08, fltLong - 3.0), COL_LAMP)
	for fltAlong: float in [-0.42, 0.42]:
		_solid(objLow, objCol, xfSite, Vector3(fltSide * (fltEdge - 0.4), FLT_SIDE_CANOPY * 0.5, fltZ + fltLong * fltAlong), Vector3(0.35, FLT_SIDE_CANOPY, 0.35), COL_STEEL)
	for fltAlong: float in [-0.25, 0.0, 0.25]:
		var fltPump: float = fltZ + fltLong * fltAlong
		_solid(objFine, objCol, xfSite, Vector3(fltSide * (fltEdge - 0.5), 0.9, fltPump), Vector3(0.6, 1.8, 0.95), COL_STEEL)
		CityPlaceholders.box(objFine, xfSite, Vector3(fltSide * (fltEdge - 0.5), 1.9, fltPump), Vector3(0.7, 0.22, 1.05), colLight)
		for fltFace: float in [-1.0, 1.0]:
			CityPlaceholders.box(objFine, xfSite, Vector3(fltSide * (fltEdge - 0.5) + fltFace * 0.31, 1.3, fltPump), Vector3(0.04, 0.35, 0.6), COL_SCREEN)
		CityPlaceholders.box(objFine, xfSite, Vector3(fltSide * (fltEdge - 0.38), 0.85, fltPump + 0.52), Vector3(0.09, 1.1, 0.09), COL_DARK)
