class_name CityLandmarkAreaMesh
extends RefCounted
## Builds the parts of the whole landmark districts (M6, CityLandmarkAreas says which and where),
## on a worker thread. Like CityLandmarkMesh, whose helpers it uses: each part is made in its own
## frame (x along its front, y up from the pavement, z out of its front, the middle of its ground
## at 0, 0), big shapes in the "low" or "tall" surface by its height, small ones in "details".
## Nothing here moves.

const COL_PLASTER: Array[Color] = [Color(0.78, 0.66, 0.44, 0.02), Color(0.76, 0.52, 0.28, 0.02), Color(0.8, 0.74, 0.6, 0.02),
	Color(0.7, 0.42, 0.26, 0.02), Color(0.74, 0.72, 0.66, 0.02), Color(0.46, 0.18, 0.12, 0.0)]
const COL_TIMBER: Color = Color(0.1, 0.065, 0.045, 0.0)
const COL_TILES: Array[Color] = [Color(0.36, 0.13, 0.08, 0.0), Color(0.28, 0.12, 0.09, 0.0), Color(0.17, 0.14, 0.14, 0.0)]
const COL_SHOPS: Array[Color] = [Color(0.45, 0.04, 0.04, 0.02), Color(0.04, 0.2, 0.13, 0.02), Color(0.05, 0.08, 0.2, 0.02), Color(0.07, 0.06, 0.06, 0.0)]
const COL_COBBLES: Color = Color(0.15, 0.135, 0.125, 0.0)
const COL_GUTTER: Color = Color(0.25, 0.235, 0.22, 0.0)
const COL_SHOP_GLASS: Color = Color(1.0, 0.7, 0.36, 0.75)
const COL_SLUM: Array[Color] = [Color(0.36, 0.34, 0.31, 0.02), Color(0.42, 0.37, 0.3, 0.02), Color(0.3, 0.33, 0.33, 0.02), Color(0.4, 0.3, 0.26, 0.02),
	Color(0.33, 0.37, 0.31, 0.02)]
const COL_TIN: Array[Color] = [Color(0.4, 0.22, 0.13, 0.0), Color(0.18, 0.3, 0.38, 0.0), Color(0.22, 0.34, 0.25, 0.0), Color(0.48, 0.45, 0.4, 0.0),
	Color(0.5, 0.36, 0.14, 0.0), Color(0.36, 0.12, 0.1, 0.0)]
const COL_LAUNDRY: Array[Color] = [Color(0.75, 0.74, 0.7, 0.02), Color(0.6, 0.18, 0.16, 0.02), Color(0.2, 0.32, 0.6, 0.02), Color(0.75, 0.6, 0.2, 0.02)]
const COL_NEON: Array[Color] = [Color(1.0, 0.15, 0.6, 3.5), Color(0.1, 0.9, 1.0, 3.5), Color(1.0, 0.55, 0.1, 3.0), Color(0.55, 1.0, 0.2, 3.0)]
const COL_BULB: Color = Color(1.0, 0.82, 0.45, 3.5)
const COL_STRIPE_RED: Color = Color(0.72, 0.07, 0.06, 0.25)
const COL_STRIPE_WHITE: Color = Color(0.88, 0.84, 0.76, 0.25)
const COL_FRAME: Color = Color(0.72, 0.72, 0.76, 0.05)
const COL_PIPE: Color = Color(0.5, 0.52, 0.55, 0.0)
const COL_TANK: Color = Color(0.66, 0.67, 0.68, 0.02)
const COL_WORK_LIGHT: Color = Color(1.0, 0.86, 0.6, 3.5)
const COL_FLAME: Array[Color] = [Color(1.0, 0.26, 0.03, 4.0), Color(1.0, 0.55, 0.08, 5.0), Color(1.0, 0.88, 0.5, 6.0)]
const COL_HULLS: Array[Color] = [Color(0.12, 0.2, 0.32, 0.0), Color(0.42, 0.1, 0.07, 0.0), Color(0.1, 0.28, 0.24, 0.0), Color(0.55, 0.52, 0.46, 0.0)]


static func build(objData: CityCellData, objLot: CityCellData.Lot, objSlabs: CityMeshBuilder, objBig: CityMeshBuilder, objFine: CityMeshBuilder,
		objCol: CityMeshBuilder) -> void:
	if objLot.intPart == CityLandmarkAreas.Part.LANE:
		_lane(objLot, objSlabs)
		return
	if objLot.intPart == CityLandmarkAreas.Part.GRAVE_PATH:
		CityGraveyardMesh.path(objLot, objSlabs)
		return
	var objSite: CityLandmarkMesh.Site = CityLandmarkMesh.Site.new()
	var vc2F: Vector2 = objLot.vc2Front
	var vc2Mid: Vector2 = objLot.vc2Door - vc2F * objLot.vc2Size.y * 0.5
	objSite.xfSite = Transform3D(Basis(Vector3(vc2F.y, 0.0, -vc2F.x), Vector3.UP, Vector3(vc2F.x, 0.0, vc2F.y)), Vector3(vc2Mid.x, 0.0, vc2Mid.y))
	objSite.objBig = objBig
	objSite.objFine = objFine
	objSite.objCol = objCol
	objSite.fltW = objLot.vc2Size.x
	objSite.fltD = objLot.vc2Size.y
	objSite.fltH = objLot.fltHeight
	objSite.fltLit = objLot.fltLit
	objSite.intSeed = CitySettings.hash_ints([objData.intSeed, 660, objLot.intIndex, roundi(vc2Mid.x * 4.0), roundi(vc2Mid.y * 4.0)])
	# Level with the ground at its front, on a base down to where the ground falls away.
	var fltLevel: float = objBig.ground_at(objLot.vc2Door.x, objLot.vc2Door.y)
	for objB: CityMeshBuilder in [objBig, objFine, objCol]:
		objB.fltPad = fltLevel
	objBig.prism(objLot.pckPolygon, 0.0, CityLandmarkMesh.Y_SLAB + 0.07, CityLandmarkMesh.COL_BASE, CityLandmarkMesh.COL_BASE, false, 0.0)
	CityBuildings._plinth(objLot.pckPolygon, fltLevel, objBig)
	objCol.prism(objLot.pckPolygon, -CityBuildings.FLT_SOLID_FOOT, CityLandmarkMesh.Y_SLAB + 0.07, Color.WHITE, Color.WHITE, false, 0.0)
	match objLot.intPart:
		CityLandmarkAreas.Part.CLUBHOUSE:
			CityGolfMesh.clubhouse(objSite)
		CityLandmarkAreas.Part.GRAVE_WALL:
			CityGraveyardMesh.wall(objSite)
		CityLandmarkAreas.Part.GRAVE_GATE:
			CityGraveyardMesh.gate(objSite)
		CityLandmarkAreas.Part.TOMB:
			CityGraveyardMesh.tomb(objSite)
		CityLandmarkAreas.Part.CHAPEL:
			CityGraveyardMesh.chapel(objSite)
		CityLandmarkAreas.Part.MAUSOLEUM:
			CityGraveyardMesh.mausoleum(objSite)
		CityLandmarkAreas.Part.TIMBER_HOUSE:
			_timber_house(objSite)
		CityLandmarkAreas.Part.SLUM_TOWER:
			_slum_tower(objSite, objLot.fltJoin)
		CityLandmarkAreas.Part.SLUM_WALL:
			_slum_wall(objSite)
		CityLandmarkAreas.Part.BIG_WHEEL:
			_big_wheel(objSite)
		CityLandmarkAreas.Part.COASTER:
			_coaster(objSite)
		CityLandmarkAreas.Part.BIG_TOP:
			_big_top(objSite)
		CityLandmarkAreas.Part.CAROUSEL:
			_carousel(objSite)
		CityLandmarkAreas.Part.SWING_TOWER:
			_swing_tower(objSite)
		CityLandmarkAreas.Part.HELTER_SKELTER:
			_helter_skelter(objSite)
		CityLandmarkAreas.Part.DODGEMS:
			_dodgems(objSite)
		CityLandmarkAreas.Part.STALL:
			_stall(objSite)
		CityLandmarkAreas.Part.FAIR_GATE:
			_fair_gate(objSite)
		CityLandmarkAreas.Part.BOAT_HOME:
			_boat_home(objSite)
		CityLandmarkAreas.Part.STACK_HOME:
			_stack_home(objSite)
		CityLandmarkAreas.Part.SHACK:
			_shack(objSite, Vector3.ZERO, Vector3(4.6, 2.5, 3.6), 1)
		CityLandmarkAreas.Part.FLARE_STACK:
			_flare_stack(objSite)
		CityLandmarkAreas.Part.COLUMNS:
			_columns(objSite)
		CityLandmarkAreas.Part.FURNACE:
			_furnace(objSite)
		CityLandmarkAreas.Part.SPHERES:
			_spheres(objSite)
		CityLandmarkAreas.Part.TANK:
			_tank(objSite)
		CityLandmarkAreas.Part.PIPE_RACK:
			_pipe_rack(objSite)
	for objB: CityMeshBuilder in [objBig, objFine, objCol]:
		objB.clear_pad()


# ---------------------------------------------------------------- parts

## A flat strip on a wall that faces out of the front, from one spot (x, y) to another.
static func _strip(objSite: CityLandmarkMesh.Site, vc2A: Vector2, vc2B: Vector2, fltZ: float, fltWide: float, colIn: Color) -> void:
	var vc2S: Vector2 = (vc2B - vc2A).normalized().rotated(PI * 0.5) * fltWide * 0.5
	var fltY: float = CityLandmarkMesh.Y_SLAB
	CityPlaceholders.quad(objSite.objFine, objSite.xfSite, [Vector3(vc2A.x + vc2S.x, fltY + vc2A.y + vc2S.y, fltZ), Vector3(vc2B.x + vc2S.x, fltY + vc2B.y + vc2S.y, fltZ),
		Vector3(vc2B.x - vc2S.x, fltY + vc2B.y - vc2S.y, fltZ), Vector3(vc2A.x - vc2S.x, fltY + vc2A.y - vc2S.y, fltZ)], Vector3.BACK, colIn)


## A flat window on the front: a pale frame, and a pane lit or not by its own number.
static func _window(objSite: CityLandmarkMesh.Site, fltX: float, fltY: float, fltZ: float, fltW: float, fltH: float, intIndex: int) -> void:
	_strip(objSite, Vector2(fltX - fltW * 0.5 - 0.1, fltY), Vector2(fltX + fltW * 0.5 + 0.1, fltY), fltZ + 0.03, fltH + 0.2, Color(0.7, 0.68, 0.62, 0.02))
	var vc2Uv: Vector2 = CityBuildings.pane_uv(CitySettings.hash_ints([objSite.intSeed, 50, intIndex]))
	var vc3A: Vector3 = objSite.xfSite * Vector3(fltX - fltW * 0.5, CityLandmarkMesh.Y_SLAB + fltY - fltH * 0.5, fltZ + 0.05)
	var vc3B: Vector3 = objSite.xfSite * Vector3(fltX + fltW * 0.5, CityLandmarkMesh.Y_SLAB + fltY - fltH * 0.5, fltZ + 0.05)
	var vc3Up: Vector3 = Vector3(0.0, fltH, 0.0)
	var colPane: Color = Color(0.3, 0.32, 0.36, 0.0)
	objSite.objFine.tri_out(vc3A, vc3B, vc3B + vc3Up, objSite.xfSite.basis.z, colPane, vc2Uv)
	objSite.objFine.tri_out(vc3A, vc3B + vc3Up, vc3A + vc3Up, objSite.xfSite.basis.z, colPane, vc2Uv)
	_strip(objSite, Vector2(fltX, fltY - fltH * 0.5), Vector2(fltX, fltY + fltH * 0.5), fltZ + 0.06, 0.07, Color(0.7, 0.68, 0.62, 0.02))


## A cone (or a drum, or a ring of one) in stripes of two colours.
static func _striped(objSite: CityLandmarkMesh.Site, vc3Foot: Vector3, fltR0: float, fltR1: float, fltHeight: float, intSides: int, colA: Color, colB: Color) -> void:
	var fltSlope: float = (fltR0 - fltR1) / maxf(fltHeight, 0.01)
	var vc3At: Vector3 = vc3Foot + Vector3(0.0, CityLandmarkMesh.Y_SLAB, 0.0)
	for intI: int in range(intSides):
		var vc2A: Vector2 = Vector2.RIGHT.rotated(TAU * float(intI) / float(intSides))
		var vc2B: Vector2 = Vector2.RIGHT.rotated(TAU * float(intI + 1) / float(intSides))
		var vc2M: Vector2 = (vc2A + vc2B) * 0.5
		CityPlaceholders.quad(objSite.objBig, objSite.xfSite, [vc3At + Vector3(vc2A.x * fltR0, 0.0, vc2A.y * fltR0), vc3At + Vector3(vc2B.x * fltR0, 0.0, vc2B.y * fltR0),
			vc3At + Vector3(vc2B.x * fltR1, fltHeight, vc2B.y * fltR1), vc3At + Vector3(vc2A.x * fltR1, fltHeight, vc2A.y * fltR1)],
			Vector3(vc2M.x, fltSlope, vc2M.y), colA if intI % 2 == 0 else colB)


## Bulbs in a ring.
static func _bulbs(objSite: CityLandmarkMesh.Site, vc3Mid: Vector3, fltR: float, intCount: int, fltSize: float, colIn: Color) -> void:
	for intI: int in range(intCount):
		var fltA: float = TAU * float(intI) / float(intCount)
		CityLandmarkMesh._box(objSite, false, vc3Mid + Vector3(cos(fltA) * fltR, 0.0, sin(fltA) * fltR), Vector3.ONE * fltSize, colIn)


static func _solid(objSite: CityLandmarkMesh.Site, pckPoly: PackedVector2Array, fltY0: float, fltY1: float) -> void:
	objSite.objCol.prism(pckPoly, CityLandmarkMesh.Y_SLAB + fltY0, CityLandmarkMesh.Y_SLAB + fltY1, Color.WHITE, Color.WHITE, false, 0.0)


static func _pick(objSite: CityLandmarkMesh.Site, arrColours: Array[Color], intSalt: int) -> Color:
	return arrColours[CitySettings.hash_ints([objSite.intSeed, intSalt]) % arrColours.size()]


# ---------------------------------------------------------------- crooked timber lanes

## Cobbles laid over the block's paving, with a pale gutter down the middle.
static func _lane(objLot: CityCellData.Lot, objSlabs: CityMeshBuilder) -> void:
	objSlabs.flat(objLot.pckPolygon, CityLandmarkMesh.Y_SLAB + 0.08, COL_COBBLES)
	var vc2Mid: Vector2 = objLot.vc2Door - objLot.vc2Front * objLot.vc2Size.y * 0.5
	var vc2Along: Vector2 = Vector2(objLot.vc2Front.y, -objLot.vc2Front.x) * (objLot.vc2Size.x * 0.5 - 0.5)
	objSlabs.flat(CityGeom.clip_convex(CityGeom.ribbon(vc2Mid - vc2Along, vc2Mid + vc2Along, 0.5), objLot.pckPolygon), CityLandmarkMesh.Y_SLAB + 0.1, COL_GUTTER)


## A timber-framed house whose floors each stand further out over the lane (Jyve's picture 1).
static func _timber_house(objSite: CityLandmarkMesh.Site) -> void:
	const FLT_GROUND: float = 2.7
	const FLT_STOREY: float = 2.45
	const FLT_OUT: float = 0.6
	var fltW: float = objSite.fltW
	var fltD: float = objSite.fltD
	var fltHw: float = fltW * 0.5
	var fltFront: float = fltD * 0.5
	var intUp: int = 1 if objSite.fltH < 9.0 else 2
	var intWall: int = CitySettings.hash_ints([objSite.intSeed, 10]) % COL_PLASTER.size()
	var colWall: Color = COL_PLASTER[intWall]
	# The last colour is brick: no frame showing, and it stands straight up.
	var bolBrick: bool = intWall == COL_PLASTER.size() - 1
	var colShop: Color = _pick(objSite, COL_SHOPS, 11)
	# The ground floor: a shop window, a door beside it, a beam over both.
	CityLandmarkMesh._mass(objSite, CityLandmarkMesh._rect(objSite, 0.0, 0.0, fltW, fltD), 0.0, FLT_GROUND, colShop if not bolBrick else colWall, CityBuildings.WindowStyle.NONE)
	var fltHand: float = 1.0 if objSite.roll(12) < 0.5 else -1.0
	var fltDoorX: float = fltHand * (fltHw - 0.95)
	_strip(objSite, Vector2(fltDoorX, 0.0), Vector2(fltDoorX, 2.1), fltFront + 0.04, 1.0, CityLandmarkMesh.COL_DARK)
	var fltShopW: float = fltW - 2.6
	var fltShopX: float = -fltHand * 0.85
	_strip(objSite, Vector2(fltShopX - fltShopW * 0.5, 1.4), Vector2(fltShopX + fltShopW * 0.5, 1.4), fltFront + 0.04, 1.5, COL_SHOP_GLASS)
	var intBars: int = maxi(roundi(fltShopW / 0.8), 2)
	for intI: int in range(intBars + 1):
		var fltX: float = fltShopX + (float(intI) / float(intBars) - 0.5) * fltShopW
		_strip(objSite, Vector2(fltX, 0.65), Vector2(fltX, 2.15), fltFront + 0.06, 0.09, colShop.lightened(0.05))
	_strip(objSite, Vector2(fltShopX - fltShopW * 0.5, 1.5), Vector2(fltShopX + fltShopW * 0.5, 1.5), fltFront + 0.06, 0.07, colShop.lightened(0.05))
	# A sign hung out over the lane, and a lamp by the door.
	CityLandmarkMesh._box(objSite, false, Vector3(-fltDoorX * 0.9, 2.45, fltFront + 0.75), Vector3(0.06, 0.06, 1.5), CityLandmarkMesh.COL_IRON)
	CityLandmarkMesh._box(objSite, false, Vector3(-fltDoorX * 0.9, 2.0, fltFront + 1.0), Vector3(0.08, 0.75, 0.75), _pick(objSite, COL_SHOPS, 13).lightened(0.12))
	CityLandmarkMesh._box(objSite, false, Vector3(fltDoorX, 2.3, fltFront + 0.2), Vector3(0.18, 0.26, 0.18), CityLandmarkMesh.COL_LAMP)
	var fltY: float = FLT_GROUND
	var fltZ: float = fltFront
	for intF: int in range(intUp):
		if not bolBrick:
			fltZ += FLT_OUT * lerpf(0.7, 1.0, objSite.roll(20 + intF))
		CityLandmarkMesh._mass(objSite, CityLandmarkMesh._rect(objSite, 0.0, (fltZ - fltFront) * 0.5, fltW, fltD + fltZ - fltFront), fltY, fltY + FLT_STOREY, colWall,
			CityBuildings.WindowStyle.NONE)
		var intWindows: int = 2 if fltW > 6.4 else 1
		for intW: int in range(intWindows):
			var fltX: float = (float(intW) + 0.5 - float(intWindows) * 0.5) * fltW * 0.5
			_window(objSite, fltX, fltY + 1.35, fltZ, 1.0, 1.3, intF * 4 + intW)
		if not bolBrick:
			_frame(objSite, fltY, FLT_STOREY, fltZ, intF)
			# The ends of the floor's joists, showing under it.
			for intJ: int in range(4):
				CityLandmarkMesh._box(objSite, false, Vector3((float(intJ) / 3.0 - 0.5) * (fltW - 0.5), fltY - 0.1, fltZ - 0.25), Vector3(0.2, 0.2, 0.45), COL_TIMBER)
		else:
			_strip(objSite, Vector2(-fltHw, fltY), Vector2(fltHw, fltY), fltZ + 0.04, 0.25, colWall.darkened(0.35))
		fltY += FLT_STOREY
	_house_roof(objSite, fltY, fltZ, colWall, bolBrick)


## The dark frame on one floor's front: sills, posts, and braces that differ from house to house.
static func _frame(objSite: CityLandmarkMesh.Site, fltY: float, fltTall: float, fltZ: float, intFloor: int) -> void:
	var fltHw: float = objSite.fltW * 0.5 - 0.12
	var fltAt: float = fltZ + 0.04
	_strip(objSite, Vector2(-fltHw, fltY + 0.13), Vector2(fltHw, fltY + 0.13), fltAt, 0.26, COL_TIMBER)
	_strip(objSite, Vector2(-fltHw, fltY + fltTall - 0.1), Vector2(fltHw, fltY + fltTall - 0.1), fltAt, 0.2, COL_TIMBER)
	for fltX: float in [-fltHw, 0.0, fltHw]:
		if fltX != 0.0 or objSite.fltW > 6.4:
			_strip(objSite, Vector2(fltX, fltY), Vector2(fltX, fltY + fltTall), fltAt, 0.24, COL_TIMBER)
	var bolUp: bool = objSite.roll(30 + intFloor) < 0.5
	for fltSide: float in [-1.0, 1.0]:
		var vc2Low: Vector2 = Vector2(fltSide * (fltHw if bolUp else fltHw - 1.0), fltY + 0.3)
		var vc2High: Vector2 = Vector2(fltSide * (fltHw - 1.0 if bolUp else fltHw), fltY + fltTall - 0.25)
		_strip(objSite, vc2Low, vc2High, fltZ + 0.025, 0.2, COL_TIMBER)


## A steep tiled roof, its gable to the lane or along it, with a chimney.
static func _house_roof(objSite: CityLandmarkMesh.Site, fltY: float, fltZ: float, colWall: Color, bolBrick: bool) -> void:
	var fltFoot: float = CityLandmarkMesh.Y_SLAB + fltY
	var fltHw: float = objSite.fltW * 0.5
	var fltBack: float = -objSite.fltD * 0.5
	var colTile: Color = _pick(objSite, COL_TILES, 14)
	if objSite.roll(15) < 0.65:
		var fltRise: float = fltHw * lerpf(1.1, 1.5, objSite.roll(16))
		for fltSide: float in [-1.0, 1.0]:
			CityPlaceholders.quad(objSite.objBig, objSite.xfSite, [Vector3(fltSide * (fltHw + 0.02), fltFoot - 0.05, fltBack), Vector3(fltSide * (fltHw + 0.02), fltFoot - 0.05, fltZ + 0.3),
				Vector3(0.0, fltFoot + fltRise, fltZ + 0.3), Vector3(0.0, fltFoot + fltRise, fltBack)], Vector3(fltSide * fltRise, fltHw, 0.0), colTile)
			CityLandmarkMesh._bar(objSite, false, Vector3(fltSide * fltHw, fltY, fltZ + 0.2), Vector3(0.0, fltY + fltRise - 0.1, fltZ + 0.2), 0.2, COL_TIMBER, CityMeshBuilder.Part.PLAIN)
		for arrEnd: Array in [[fltZ, Vector3.BACK], [fltBack, Vector3.FORWARD]]:
			CityPlaceholders.tri(objSite.objBig, objSite.xfSite, Vector3(-fltHw, fltFoot, float(arrEnd[0])), Vector3(fltHw, fltFoot, float(arrEnd[0])),
				Vector3(0.0, fltFoot + fltRise, float(arrEnd[0])), arrEnd[1], colWall)
		if fltHw > 2.8:
			_window(objSite, 0.0, fltY + fltRise * 0.32, fltZ, 0.7, 0.9, 40)
		if not bolBrick:
			_strip(objSite, Vector2(0.0, fltY + fltRise * 0.5), Vector2(0.0, fltY + fltRise - 0.2), fltZ + 0.04, 0.2, COL_TIMBER)
	else:
		var fltDeep: float = fltZ + 0.35 - fltBack
		var fltMid: float = (fltZ + 0.35 + fltBack) * 0.5
		var fltRise: float = fltDeep * 0.45
		for arrSide: Array in [[fltZ + 0.35, 1.0], [fltBack, -1.0]]:
			CityPlaceholders.quad(objSite.objBig, objSite.xfSite, [Vector3(-fltHw, fltFoot - 0.05, float(arrSide[0])), Vector3(fltHw, fltFoot - 0.05, float(arrSide[0])),
				Vector3(fltHw, fltFoot + fltRise, fltMid), Vector3(-fltHw, fltFoot + fltRise, fltMid)], Vector3(0.0, fltDeep * 0.5, float(arrSide[1]) * fltRise), colTile)
		for fltSide: float in [-1.0, 1.0]:
			CityPlaceholders.tri(objSite.objBig, objSite.xfSite, Vector3(fltSide * fltHw, fltFoot, fltZ + 0.35), Vector3(fltSide * fltHw, fltFoot, fltBack),
				Vector3(fltSide * fltHw, fltFoot + fltRise, fltMid), Vector3(fltSide, 0.0, 0.0), colWall)
		CityLandmarkMesh._box(objSite, false, Vector3(0.0, fltY, fltZ + 0.3), Vector3(objSite.fltW, 0.22, 0.2), COL_TIMBER)
	CityLandmarkMesh._box(objSite, true, Vector3(fltHw * 0.55, fltY + 2.6, fltBack + 1.6), Vector3(0.8, 5.2, 0.8), COL_PLASTER[5].darkened(0.2))


# ---------------------------------------------------------------- walled slum

## A stack of flats built onto over the years: patched walls, cages and boxes hung on every side,
## signs at the foot, shacks and tanks on the roof, and footbridges to the next (fltJoin high).
static func _slum_tower(objSite: CityLandmarkMesh.Site, fltJoin: float) -> void:
	var fltW: float = objSite.fltW
	var fltD: float = objSite.fltD
	var fltH: float = objSite.fltH
	var intTiers: int = 2 if fltW < 8.0 else 3
	var fltY: float = 0.0
	for intT: int in range(intTiers):
		var fltTop: float = fltH if intT == intTiers - 1 else roundf(fltH * (float(intT) + 1.0 + (objSite.roll(10 + intT) - 0.5) * 0.4) / float(intTiers) / 2.8) * 2.8
		var vc2In: Vector2 = Vector2(objSite.roll(14 + intT), objSite.roll(18 + intT)) * 3.0 - Vector2.ONE * 1.0
		if intT == 0:
			vc2In = Vector2.ZERO
		var pckTier: PackedVector2Array = CityLandmarkMesh._rect(objSite, (objSite.roll(22 + intT) - 0.5) * vc2In.x, (objSite.roll(26 + intT) - 0.5) * vc2In.y, fltW - vc2In.x, fltD - vc2In.y)
		var colTier: Color = _pick(objSite, COL_SLUM, 30 + intT)
		CityLandmarkMesh._mass(objSite, pckTier, fltY, fltTop, colTier, CityBuildings.WindowStyle.OFFICE)
		if intT > 0:
			# It can stand out over the one below: closed underneath, or you see into it.
			var intWas: int = objSite.objBig.intPart
			objSite.objBig.intPart = CityMeshBuilder.Part.ROOF
			CityPeopleMeshOthers._underside(objSite.objBig, pckTier, CityLandmarkMesh.Y_SLAB + fltY, colTier.darkened(0.2))
			objSite.objBig.intPart = intWas
		fltY = fltTop
	# Balcony cages, sheds and patches of tin on all four sides: some of them run up several floors.
	var intStuck: int = clampi(roundi((fltW + fltD) * fltH / 75.0), 6, 15)
	for intI: int in range(intStuck):
		var intSide: int = CitySettings.hash_ints([objSite.intSeed, 40, intI]) % 4
		var bolX: bool = intSide % 2 == 0
		var fltSign: float = 1.0 if intSide < 2 else -1.0
		var bolTall: bool = intI % 3 == 0
		var fltWide: float = lerpf(1.6, 4.0, objSite.roll(100 + intI))
		var fltTall: float = lerpf(5.4, 14.0, objSite.roll(130 + intI)) if bolTall else lerpf(1.0, 2.4, objSite.roll(130 + intI))
		var fltDeep: float = lerpf(0.5, 1.0, objSite.roll(160 + intI))
		var fltAlong: float = (objSite.roll(190 + intI) - 0.5) * ((fltD if bolX else fltW) - fltWide - 0.4)
		var fltUp: float = 3.6 + objSite.roll(220 + intI) * maxf(fltH - fltTall - 4.5, 0.0) + fltTall * 0.5
		var fltOut: float = (fltW if bolX else fltD) * 0.5 + fltDeep * 0.5 - 0.35
		var vc3At: Vector3 = Vector3(fltOut * fltSign, fltUp, fltAlong) if bolX else Vector3(fltAlong, fltUp, fltOut * fltSign)
		CityLandmarkMesh._box(objSite, bolTall, vc3At, Vector3(fltDeep + 0.35, fltTall, fltWide) if bolX else Vector3(fltWide, fltTall, fltDeep + 0.35),
			COL_TIN[CitySettings.hash_ints([objSite.intSeed, 41, intI]) % COL_TIN.size()].lerp(COL_SLUM[0], 0.35))
		if bolTall:
			# A lit window in each of its floors.
			for intF: int in range(floori(fltTall / 2.8)):
				var vc3Pane: Vector3 = vc3At + Vector3(0.0, (float(intF) + 0.5) * 2.8 - fltTall * 0.5, 0.0) + (Vector3(1.0, 0.0, 0.0) if bolX else Vector3.BACK) * fltSign * (fltDeep + 0.35) * 0.5
				CityLandmarkMesh._pane(objSite, vc3Pane, Vector3(0.1, 1.0, fltWide * 0.6) if bolX else Vector3(fltWide * 0.6, 1.0, 0.1), intI * 8 + intF)
	# Pipes down the front, and signs standing out from it.
	for fltX: float in [-fltW * 0.42, fltW * 0.36]:
		CityLandmarkMesh._box(objSite, false, Vector3(fltX, fltH * 0.5, fltD * 0.5 + 0.12), Vector3(0.18, fltH, 0.18), COL_TIN[3].darkened(0.3))
	for intI: int in range(3):
		if objSite.roll(50 + intI) < 0.55:
			var fltX: float = (float(intI) - 1.0) * fltW * 0.3 + 0.6
			var fltTall: float = lerpf(2.0, 6.0, objSite.roll(54 + intI))
			CityLandmarkMesh._box(objSite, false, Vector3(fltX, 3.2 + fltTall * 0.5, fltD * 0.5 + 0.8), Vector3(0.25, fltTall, 1.3), _pick(objSite, COL_NEON, 58 + intI))
	CityLandmarkMesh._way_in(objSite, 0.0, fltD * 0.5, 1.6, 2.3)
	# The roof: shacks, a tank, aerials.
	for intI: int in range(2 if fltW > 8.0 else 1):
		var vc3Shack: Vector3 = Vector3(lerpf(2.6, 4.6, objSite.roll(60 + intI)), 2.3, lerpf(2.4, 4.0, objSite.roll(62 + intI)))
		var fltX: float = (objSite.roll(64 + intI) - 0.5) * (fltW - vc3Shack.x - 2.0)
		var fltZ: float = (0.25 if intI == 0 else -0.25) * (fltD - 2.0)
		CityLandmarkMesh._box(objSite, true, Vector3(fltX, fltH + 1.15, fltZ), vc3Shack, _pick(objSite, COL_TIN, 66 + intI))
		CityLandmarkMesh._pane(objSite, Vector3(fltX, fltH + 1.3, fltZ + vc3Shack.z * 0.5), Vector3(0.9, 0.8, 0.1), 60 + intI)
	CityLandmarkMesh._cone(objSite, false, Vector3(-fltW * 0.3, fltH, -fltD * 0.3), 0.9, 0.9, 1.9, 8, COL_TIN[2])
	for intI: int in range(3):
		var vc2At: Vector2 = Vector2(objSite.roll(70 + intI) - 0.5, objSite.roll(74 + intI) - 0.5) * (minf(fltW, fltD) - 1.6)
		CityLandmarkMesh._box(objSite, false, Vector3(vc2At.x, fltH + 2.2, vc2At.y), Vector3(0.07, 4.4, 0.07), CityLandmarkMesh.COL_IRON)
		CityLandmarkMesh._box(objSite, false, Vector3(vc2At.x, fltH + 4.0, vc2At.y), Vector3(1.2, 0.06, 0.06), CityLandmarkMesh.COL_IRON)
	if fltJoin <= 8.0:
		return
	for intI: int in range(2):
		var fltUp: float = 5.6 + floorf(objSite.roll(80 + intI) * (fltJoin - 8.0) / 2.8) * 2.8
		var fltZ: float = (0.22 if intI == 0 else -0.22) * fltD
		CityLandmarkMesh._box(objSite, false, Vector3(fltW * 0.5 + 1.2, fltUp, fltZ), Vector3(4.4, 0.16, 1.1), COL_TIN[0].darkened(0.2))
		for fltSide: float in [-0.5, 0.5]:
			CityLandmarkMesh._box(objSite, false, Vector3(fltW * 0.5 + 1.2, fltUp + 0.95, fltZ + fltSide), Vector3(4.4, 0.07, 0.07), CityLandmarkMesh.COL_IRON)
		for intL: int in range(3):
			CityLandmarkMesh._box(objSite, false, Vector3(fltW * 0.5 + 0.5 + float(intL) * 0.7, fltUp - 1.3, fltZ), Vector3(0.55, 0.9, 0.05), COL_LAUNDRY[(intL + intI) % COL_LAUNDRY.size()])


## A length of the wall round it: patched concrete, a rusty top rail, a lamp.
static func _slum_wall(objSite: CityLandmarkMesh.Site) -> void:
	CityLandmarkMesh._mass(objSite, CityLandmarkMesh._rect(objSite, 0.0, 0.0, objSite.fltW, objSite.fltD), 0.0, objSite.fltH, _pick(objSite, COL_SLUM, 10).darkened(0.25), CityBuildings.WindowStyle.NONE)
	CityLandmarkMesh._box(objSite, false, Vector3(0.0, objSite.fltH + 0.5, 0.0), Vector3(objSite.fltW, 0.08, 0.08), COL_TIN[0])
	for intI: int in range(maxi(floori(objSite.fltW / 3.5), 1)):
		var fltX: float = -objSite.fltW * 0.5 + 1.2 + float(intI) * 3.5
		CityLandmarkMesh._box(objSite, false, Vector3(fltX, objSite.fltH + 0.3, 0.0), Vector3(0.09, 0.7, 0.09), COL_TIN[0])
		if objSite.fltW > 3.6 and objSite.roll(20 + intI) < 0.4:
			CityLandmarkMesh._box(objSite, false, Vector3(fltX, lerpf(1.2, 3.0, objSite.roll(30 + intI)), objSite.fltD * 0.5 + 0.03), Vector3(1.9, 1.6, 0.08), COL_TIN[intI % COL_TIN.size()])
	CityLandmarkMesh._box(objSite, false, Vector3(0.0, objSite.fltH - 0.4, objSite.fltD * 0.5 + 0.2), Vector3(0.5, 0.2, 0.4), CityLandmarkMesh.COL_LAMP)


# ---------------------------------------------------------------- night fairground

## The big wheel: two lit rims, neon spokes and a ring of cabins on splayed legs.
static func _big_wheel(objSite: CityLandmarkMesh.Site) -> void:
	const INT_SPOKES: int = 16
	var fltR: float = 20.0
	var vc3Hub: Vector3 = Vector3(0.0, 24.5, 0.0)
	for fltZ: float in [-1.5, 1.5]:
		for intI: int in range(INT_SPOKES * 2):
			var vc2A: Vector2 = Vector2.RIGHT.rotated(TAU * float(intI) / float(INT_SPOKES * 2))
			var vc2B: Vector2 = Vector2.RIGHT.rotated(TAU * float(intI + 1) / float(INT_SPOKES * 2))
			CityLandmarkMesh._bar(objSite, true, vc3Hub + Vector3(vc2A.x * fltR, vc2A.y * fltR, fltZ), vc3Hub + Vector3(vc2B.x * fltR, vc2B.y * fltR, fltZ), 0.35, Color(COL_NEON[0], 2.2))
			CityLandmarkMesh._bar(objSite, true, vc3Hub + Vector3(vc2A.x, vc2A.y, 0.0) * fltR * 0.62 + Vector3(0.0, 0.0, fltZ),
				vc3Hub + Vector3(vc2B.x, vc2B.y, 0.0) * fltR * 0.62 + Vector3(0.0, 0.0, fltZ), 0.22, Color(COL_NEON[1], 2.2))
			if intI % 2 == 0:
				CityLandmarkMesh._bar(objSite, true, vc3Hub + Vector3(vc2A.x * 1.6, vc2A.y * 1.6, fltZ), vc3Hub + Vector3(vc2A.x * fltR, vc2A.y * fltR, fltZ), 0.24,
					Color(COL_NEON[1], 1.6) if intI % 4 == 0 else COL_FRAME)
		# The legs.
		for fltSide: float in [-1.0, 1.0]:
			CityLandmarkMesh._bar(objSite, true, Vector3(fltSide * 10.5, 0.0, signf(fltZ) * 6.0), vc3Hub + Vector3(0.0, 0.0, signf(fltZ) * 2.4), 0.9, COL_FRAME)
			_solid(objSite, CityLandmarkMesh._rect(objSite, fltSide * 9.8, signf(fltZ) * 5.8, 1.8, 1.4), 0.0, 4.0)
		CityLandmarkMesh._box(objSite, true, Vector3(0.0, 1.0, signf(fltZ) * 6.0), Vector3(21.0, 0.5, 0.5), COL_FRAME)
	CityLandmarkMesh._box(objSite, true, vc3Hub, Vector3(2.4, 2.4, 5.6), COL_BULB)
	for intI: int in range(INT_SPOKES):
		var vc2A: Vector2 = Vector2.RIGHT.rotated(TAU * float(intI) / float(INT_SPOKES))
		var vc3Pin: Vector3 = vc3Hub + Vector3(vc2A.x * fltR, vc2A.y * fltR, 0.0)
		CityLandmarkMesh._box(objSite, true, vc3Pin + Vector3(0.0, -1.5, 0.0), Vector3(2.0, 1.7, 2.0), COL_HULLS[intI % 3].lightened(0.25))
		CityLandmarkMesh._box(objSite, true, vc3Pin + Vector3(0.0, -0.75, 0.0), Vector3(2.02, 0.7, 2.02), Color(1.0, 0.8, 0.5, 0.9))
		CityLandmarkMesh._box(objSite, true, vc3Pin + Vector3(0.0, -0.3, 0.0), Vector3(2.3, 0.25, 2.3), COL_STRIPE_WHITE)
	# The platform you get on from.
	CityLandmarkMesh._box(objSite, true, Vector3(0.0, 0.5, 0.0), Vector3(12.0, 1.0, 7.0), COL_TIN[3])
	_solid(objSite, CityLandmarkMesh._rect(objSite, 0.0, 0.0, 12.0, 7.0), 0.0, 1.0)
	CityLandmarkMesh._box(objSite, true, Vector3(0.0, 4.2, 7.0), Vector3(9.0, 1.4, 0.4), COL_NEON[2])
	for fltX: float in [-4.0, 4.0]:
		CityLandmarkMesh._box(objSite, true, Vector3(fltX, 2.0, 7.0), Vector3(0.3, 4.0, 0.3), COL_FRAME)


## A small roller coaster: one lap of track that climbs, dips and swoops, on trestles.
static func _coaster(objSite: CityLandmarkMesh.Site) -> void:
	const INT_STEPS: int = 72
	var vc3Was: Vector3 = _track(objSite, 0.0)
	for intI: int in range(INT_STEPS):
		var vc3Next: Vector3 = _track(objSite, float(intI + 1) / float(INT_STEPS))
		var vc3D: Vector3 = vc3Next - vc3Was
		var vc3Side: Vector3 = Vector3(-vc3D.z, 0.0, vc3D.x).normalized() * 0.7
		for fltSide: float in [-1.0, 1.0]:
			CityLandmarkMesh._bar(objSite, true, vc3Was + vc3Side * fltSide, vc3Next + vc3Side * fltSide, 0.2, Color(COL_NEON[2], 0.9))
		CityLandmarkMesh._bar(objSite, true, vc3Was - vc3Side, vc3Was + vc3Side, 0.16, COL_FRAME)
		CityLandmarkMesh._bar(objSite, true, vc3Was - Vector3(0.0, 0.5, 0.0), vc3Next - Vector3(0.0, 0.5, 0.0), 0.3, COL_STRIPE_RED)
		if intI % 3 == 0:
			for fltSide: float in [-1.0, 1.0]:
				CityLandmarkMesh._bar(objSite, true, Vector3(vc3Was.x, 0.0, vc3Was.z) + vc3Side * fltSide * 1.8, vc3Was - Vector3(0.0, 0.5, 0.0) + vc3Side * fltSide * 0.5, 0.26, COL_FRAME)
			if vc3Was.y > 6.0:
				CityLandmarkMesh._bar(objSite, false, Vector3(vc3Was.x, vc3Was.y * 0.5, vc3Was.z) - vc3Side * 1.2, Vector3(vc3Was.x, vc3Was.y * 0.5, vc3Was.z) + vc3Side * 1.2, 0.16, COL_FRAME)
			CityLandmarkMesh._box(objSite, false, vc3Was + vc3Side * 1.3, Vector3.ONE * 0.25, COL_BULB)
		vc3Was = vc3Next
	# The station, under the low end.
	var fltZ: float = objSite.fltD * 0.5 - 3.0
	CityLandmarkMesh._box(objSite, true, Vector3(0.0, 0.5, fltZ - 3.2), Vector3(16.0, 1.0, 3.0), COL_TIN[3])
	CityLandmarkMesh._box(objSite, true, Vector3(0.0, 5.2, fltZ - 1.6), Vector3(17.0, 0.4, 6.4), COL_STRIPE_RED)
	CityLandmarkMesh._box(objSite, true, Vector3(0.0, 6.4, fltZ + 1.6), Vector3(12.0, 1.8, 0.3), COL_NEON[0])
	for fltX: float in [-8.0, 8.0]:
		CityLandmarkMesh._box(objSite, true, Vector3(fltX, 2.6, fltZ - 4.4), Vector3(0.4, 5.2, 0.4), COL_FRAME)
		CityLandmarkMesh._box(objSite, true, Vector3(fltX, 2.6, fltZ + 1.3), Vector3(0.4, 5.2, 0.4), COL_FRAME)
	_solid(objSite, CityLandmarkMesh._rect(objSite, 0.0, fltZ - 3.2, 16.0, 3.0), 0.0, 1.0)


## The coaster's track, fltT 0 to 1 round the lap: low through the station (at the front), then
## up over the hills, inside its ground.
static func _track(objSite: CityLandmarkMesh.Site, fltT: float) -> Vector3:
	var fltA: float = TAU * fltT + PI * 0.5
	var fltWay: float = absf(fltT * 2.0 - 1.0)
	# 0 through the station, 1 on the rest of the lap.
	var fltOpen: float = 1.0 - smoothstep(0.78, 0.95, fltWay)
	var fltY: float = 1.6 + fltOpen * (5.6 + 6.2 * cos(TAU * 3.0 * (fltT - 0.2)) * lerpf(1.0, 0.6, fltT))
	return Vector3(cos(fltA) * (objSite.fltW * 0.5 - 3.0), maxf(fltY, 1.6), sin(fltA) * (objSite.fltD * 0.5 - 3.0) * (1.0 - 0.35 * fltOpen * pow(cos(fltA), 2.0)))


## The big top: a striped tent on a round wall, two poles through its roof.
static func _big_top(objSite: CityLandmarkMesh.Site) -> void:
	const INT_SIDES: int = 24
	_striped(objSite, Vector3.ZERO, 15.5, 15.5, 4.0, INT_SIDES, COL_STRIPE_RED, COL_STRIPE_WHITE)
	_striped(objSite, Vector3(0.0, 4.0, 0.0), 16.4, 9.0, 4.4, INT_SIDES, COL_STRIPE_RED, COL_STRIPE_WHITE)
	_striped(objSite, Vector3(0.0, 8.4, 0.0), 9.0, 0.6, 5.6, INT_SIDES, COL_STRIPE_RED, COL_STRIPE_WHITE)
	_bulbs(objSite, Vector3(0.0, 4.0, 0.0), 16.45, 48, 0.24, COL_BULB)
	_bulbs(objSite, Vector3(0.0, 8.5, 0.0), 9.1, 24, 0.24, COL_BULB)
	CityLandmarkMesh._box(objSite, true, Vector3(0.0, 16.0, 0.0), Vector3(0.25, 4.0, 0.25), COL_FRAME)
	CityLandmarkMesh._box(objSite, true, Vector3(0.9, 17.4, 0.0), Vector3(1.8, 1.0, 0.08), COL_NEON[2])
	_solid(objSite, CityLandmarkMesh._round(objSite, 0.0, 0.0, 15.5, 12), 0.0, 8.0)
	CityLandmarkMesh._box(objSite, true, Vector3(0.0, 2.2, 15.6), Vector3(6.0, 4.4, 1.6), COL_STRIPE_WHITE)
	CityLandmarkMesh._box(objSite, true, Vector3(0.0, 5.0, 15.9), Vector3(7.0, 1.3, 1.2), COL_NEON[2])
	CityLandmarkMesh._way_in(objSite, 0.0, 16.4, 3.6, 3.4)


static func _carousel(objSite: CityLandmarkMesh.Site) -> void:
	const INT_SIDES: int = 16
	CityLandmarkMesh._cone(objSite, true, Vector3.ZERO, 8.0, 8.0, 0.6, INT_SIDES, COL_TIN[5])
	CityLandmarkMesh._cone(objSite, true, Vector3(0.0, 0.6, 0.0), 2.0, 2.0, 4.2, 12, Color(1.0, 0.82, 0.5, 0.9))
	_striped(objSite, Vector3(0.0, 4.4, 0.0), 8.5, 8.5, 0.9, INT_SIDES, COL_BULB, COL_STRIPE_RED)
	_striped(objSite, Vector3(0.0, 5.3, 0.0), 8.7, 0.3, 2.9, INT_SIDES, COL_STRIPE_RED, COL_STRIPE_WHITE)
	CityLandmarkMesh._cone(objSite, false, Vector3(0.0, 4.35, 0.0), 8.4, 8.4, 0.06, INT_SIDES, Color(1.0, 0.8, 0.5, 1.2))
	CityLandmarkMesh._cone(objSite, false, Vector3(0.0, 8.1, 0.0), 0.5, 0.0, 1.2, 8, CityLandmarkMesh.COL_GOLD)
	for intI: int in range(18):
		var fltR: float = 6.9 if intI % 3 > 0 else 4.6
		var fltA: float = TAU * float(intI) / 18.0
		var vc3At: Vector3 = Vector3(cos(fltA) * fltR, 1.7 + 0.4 * float(intI % 2), sin(fltA) * fltR)
		CityLandmarkMesh._box(objSite, false, Vector3(vc3At.x, 2.5, vc3At.z), Vector3(0.08, 3.8, 0.08), CityLandmarkMesh.COL_GOLD)
		var basTurn: Basis = Basis(Vector3.UP, -fltA)
		# A horse: body, neck and head.
		var colHorse: Color = COL_LAUNDRY[intI % COL_LAUNDRY.size()]
		CityLandmarkMesh._box_turned(objSite, false, basTurn, vc3At, Vector3(0.45, 0.55, 1.5), colHorse)
		CityLandmarkMesh._box_turned(objSite, false, basTurn, vc3At + basTurn * Vector3(0.0, 0.55, 0.75), Vector3(0.3, 0.9, 0.35), colHorse)
		CityLandmarkMesh._box_turned(objSite, false, basTurn, vc3At + basTurn * Vector3(0.0, 0.85, 1.05), Vector3(0.28, 0.3, 0.7), colHorse)
	_solid(objSite, CityLandmarkMesh._round(objSite, 0.0, 0.0, 8.0, 12), 0.0, 0.6)
	_solid(objSite, CityLandmarkMesh._round(objSite, 0.0, 0.0, 2.0, 8), 0.6, 5.0)


## A tall mast with chairs swung out on chains.
static func _swing_tower(objSite: CityLandmarkMesh.Site) -> void:
	var fltH: float = objSite.fltH
	CityLandmarkMesh._cone(objSite, true, Vector3.ZERO, 3.0, 2.4, 1.4, 12, COL_STRIPE_RED)
	CityLandmarkMesh._cone(objSite, true, Vector3(0.0, 1.4, 0.0), 0.9, 0.7, fltH - 1.4, 8, COL_FRAME)
	for intI: int in range(6):
		CityLandmarkMesh._cone(objSite, true, Vector3(0.0, 3.5 + float(intI) * 3.4, 0.0), 1.05, 1.05, 0.5, 8, Color(COL_NEON[intI % COL_NEON.size()], 2.5))
	var fltY: float = fltH - 7.0
	_striped(objSite, Vector3(0.0, fltY, 0.0), 3.0, 5.2, 1.4, 16, COL_BULB, COL_STRIPE_RED)
	_striped(objSite, Vector3(0.0, fltY + 1.4, 0.0), 5.2, 0.8, 1.8, 16, COL_STRIPE_RED, COL_STRIPE_WHITE)
	for intI: int in range(16):
		var vc2A: Vector2 = Vector2.RIGHT.rotated(TAU * float(intI) / 16.0)
		var vc3Seat: Vector3 = Vector3(vc2A.x * 8.9, fltY - 6.0, vc2A.y * 8.9)
		CityLandmarkMesh._bar(objSite, false, Vector3(vc2A.x * 5.0, fltY + 1.2, vc2A.y * 5.0), vc3Seat + Vector3(0.0, 0.8, 0.0), 0.06, COL_FRAME)
		CityLandmarkMesh._box(objSite, false, vc3Seat, Vector3(0.7, 0.8, 0.7), COL_NEON[intI % COL_NEON.size()].darkened(0.4))
	CityLandmarkMesh._box(objSite, true, Vector3(0.0, fltH + 0.4, 0.0), Vector3(0.9, 0.9, 0.9), CityLandmarkMesh.COL_BEACON)
	_solid(objSite, CityLandmarkMesh._round(objSite, 0.0, 0.0, 3.0, 8), 0.0, 1.4)
	_solid(objSite, CityLandmarkMesh._round(objSite, 0.0, 0.0, 0.9, 6), 1.4, fltH)


## A striped wooden tower with a slide wound round it.
static func _helter_skelter(objSite: CityLandmarkMesh.Site) -> void:
	const INT_TURN: int = 14
	for intI: int in range(5):
		CityLandmarkMesh._cone(objSite, true, Vector3(0.0, float(intI) * 2.0, 0.0), 3.0 - float(intI) * 0.22, 2.78 - float(intI) * 0.22, 2.0, 14, COL_STRIPE_RED if intI % 2 == 0 else COL_STRIPE_WHITE)
	_striped(objSite, Vector3(0.0, 11.4, 0.0), 2.6, 0.1, 2.8, 14, COL_STRIPE_RED, COL_STRIPE_WHITE)
	CityLandmarkMesh._cone(objSite, true, Vector3(0.0, 10.0, 0.0), 1.7, 1.7, 1.4, 14, COL_BULB)
	_bulbs(objSite, Vector3(0.0, 11.4, 0.0), 2.6, 14, 0.2, COL_NEON[1])
	for intI: int in range(INT_TURN * 2):
		var fltT0: float = float(intI) / float(INT_TURN * 2)
		var fltT1: float = float(intI + 1) / float(INT_TURN * 2)
		var vc2A: Vector2 = Vector2.RIGHT.rotated(fltT0 * TAU * 2.0) * lerpf(3.0, 4.3, fltT0)
		var vc2B: Vector2 = Vector2.RIGHT.rotated(fltT1 * TAU * 2.0) * lerpf(3.0, 4.3, fltT1)
		var vc3A: Vector3 = Vector3(vc2A.x, lerpf(9.8, 0.6, fltT0), vc2A.y)
		var vc3B: Vector3 = Vector3(vc2B.x, lerpf(9.8, 0.6, fltT1), vc2B.y)
		CityLandmarkMesh._bar(objSite, true, vc3A, vc3B, 0.95, COL_TIN[4])
		CityLandmarkMesh._bar(objSite, false, vc3A * Vector3(1.14, 1.0, 1.14) + Vector3(0.0, 0.6, 0.0), vc3B * Vector3(1.14, 1.0, 1.14) + Vector3(0.0, 0.6, 0.0), 0.14, COL_BULB)
	_solid(objSite, CityLandmarkMesh._round(objSite, 0.0, 0.0, 3.0, 8), 0.0, 11.0)
	CityLandmarkMesh._way_in(objSite, 0.0, 2.9, 1.3, 2.2)


## The dodgems' floor under a lit roof (no cars: no vehicles are shown yet).
static func _dodgems(objSite: CityLandmarkMesh.Site) -> void:
	var fltW: float = objSite.fltW - 1.0
	var fltD: float = objSite.fltD - 1.0
	CityLandmarkMesh._box(objSite, true, Vector3(0.0, 0.2, 0.0), Vector3(fltW, 0.4, fltD), Color(0.16, 0.17, 0.2, 0.0))
	for fltX: float in [-0.5, -0.17, 0.17, 0.5]:
		for fltZ: float in [-0.5, 0.5]:
			CityLandmarkMesh._box(objSite, true, Vector3(fltX * (fltW - 0.6), 2.4, fltZ * (fltD - 0.6)), Vector3(0.4, 4.2, 0.4), Color(COL_NEON[1], 1.4))
	CityLandmarkMesh._box(objSite, true, Vector3(0.0, 4.9, 0.0), Vector3(fltW, 0.9, fltD), COL_HULLS[0])
	CityLandmarkMesh._box(objSite, true, Vector3(0.0, 4.4, 0.0), Vector3(fltW - 1.0, 0.1, fltD - 1.0), Color(0.9, 0.85, 1.0, 1.3))
	for fltY: float in [4.5, 5.3]:
		CityLandmarkMesh._box(objSite, true, Vector3(0.0, fltY, 0.0), Vector3(fltW + 0.3, 0.16, fltD + 0.3), COL_NEON[0])
	CityLandmarkMesh._box(objSite, true, Vector3(0.0, 6.2, fltD * 0.5 - 0.3), Vector3(9.0, 1.6, 0.35), COL_NEON[2])
	_solid(objSite, CityLandmarkMesh._rect(objSite, 0.0, 0.0, fltW, fltD), 0.0, 0.4)
	_solid(objSite, CityLandmarkMesh._rect(objSite, 0.0, 0.0, fltW, fltD), 4.4, 5.35)


## A booth with a striped awning, a lit counter and a neon name.
static func _stall(objSite: CityLandmarkMesh.Site) -> void:
	var colStripe: Color = _pick(objSite, COL_TIN, 10).lightened(0.1)
	CityLandmarkMesh._box(objSite, true, Vector3(0.0, 1.3, -1.35), Vector3(4.2, 2.6, 0.2), colStripe)
	for fltX: float in [-2.0, 2.0]:
		CityLandmarkMesh._box(objSite, true, Vector3(fltX, 1.3, -0.4), Vector3(0.15, 2.6, 2.0), colStripe)
	CityLandmarkMesh._box(objSite, true, Vector3(0.0, 0.55, 0.6), Vector3(4.2, 1.1, 0.5), COL_STRIPE_WHITE)
	CityLandmarkMesh._box(objSite, false, Vector3(0.0, 1.7, -1.2), Vector3(3.8, 1.3, 0.1), COL_SHOP_GLASS)
	for intI: int in range(6):
		var fltX: float = (float(intI) - 2.5) * 0.74
		CityPlaceholders.quad(objSite.objBig, objSite.xfSite, [Vector3(fltX - 0.37, 2.95, -1.5), Vector3(fltX + 0.37, 2.95, -1.5), Vector3(fltX + 0.37, 2.45, 1.6), Vector3(fltX - 0.37, 2.45, 1.6)],
			Vector3(0.0, 1.0, 0.2), _pick(objSite, [COL_STRIPE_RED, COL_HULLS[0].lightened(0.2), COL_HULLS[2].lightened(0.15)], 11) if intI % 2 == 0 else COL_STRIPE_WHITE)
	for intI: int in range(5):
		CityLandmarkMesh._box(objSite, false, Vector3((float(intI) - 2.0) * 0.95, 2.2, 1.55), Vector3.ONE * 0.16, COL_BULB)
	CityLandmarkMesh._box(objSite, false, Vector3(0.0, 3.15, -0.3), Vector3(2.8, 0.55, 0.15), _pick(objSite, COL_NEON, 12))
	_solid(objSite, CityLandmarkMesh._rect(objSite, 0.0, -0.35, 4.3, 2.4), 0.0, 2.6)


static func _fair_gate(objSite: CityLandmarkMesh.Site) -> void:
	for fltSide: float in [-1.0, 1.0]:
		CityLandmarkMesh._box(objSite, true, Vector3(fltSide * 6.0, 3.0, 0.0), Vector3(1.5, 6.0, 1.5), COL_HULLS[0].lightened(0.1))
		CityLandmarkMesh._cone(objSite, true, Vector3(fltSide * 6.0, 6.0, 0.0), 1.1, 0.0, 2.2, 8, COL_STRIPE_RED)
		for intI: int in range(4):
			CityLandmarkMesh._box(objSite, false, Vector3(fltSide * 6.0, 0.9 + float(intI) * 1.5, 0.0), Vector3(1.6, 0.18, 1.6), COL_NEON[intI % 2])
		_solid(objSite, CityLandmarkMesh._rect(objSite, fltSide * 6.0, 0.0, 1.5, 1.5), 0.0, 6.0)
	for intI: int in range(10):
		var fltA0: float = PI * float(intI) / 10.0
		var fltA1: float = PI * float(intI + 1) / 10.0
		CityLandmarkMesh._bar(objSite, true, Vector3(cos(fltA0) * 5.4, 5.2 + sin(fltA0) * 3.4, 0.0), Vector3(cos(fltA1) * 5.4, 5.2 + sin(fltA1) * 3.4, 0.0), 0.5, COL_NEON[0] if intI % 2 == 0 else COL_BULB)
	CityLandmarkMesh._box(objSite, true, Vector3(0.0, 6.0, 0.0), Vector3(8.4, 1.5, 0.4), COL_NEON[2])


# ---------------------------------------------------------------- shanty town

## One side of a hull at a height: pointed at the bow (+x), square at the stern.
static func _hull(objSite: CityLandmarkMesh.Site, fltLong: float, fltHalf: float) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	for vc2P: Vector2 in [Vector2(-0.5, -0.8), Vector2(0.1, -1.0), Vector2(0.34, -0.66), Vector2(0.5, 0.0), Vector2(0.34, 0.66), Vector2(0.1, 1.0), Vector2(-0.5, 0.8)]:
		pckOut.append(CityLandmarkMesh._spot(objSite, vc2P.x * fltLong, vc2P.y * fltHalf))
	return CityGeom.positive(pckOut)


## An old boat dragged ashore and lived in: propped up, a hut on its deck, washing on the mast.
static func _boat_home(objSite: CityLandmarkMesh.Site) -> void:
	var colHull: Color = _pick(objSite, COL_HULLS, 10)
	var pckKeel: PackedVector2Array = _hull(objSite, 15.0, 0.9)
	var pckLine: PackedVector2Array = _hull(objSite, 17.6, 2.3)
	var pckDeck: PackedVector2Array = _hull(objSite, 20.0, 2.9)
	CityLandmarkMesh._loft(objSite, pckKeel, pckLine, 0.3, 1.5, COL_HULLS[1].darkened(0.2), false, true)
	CityLandmarkMesh._loft(objSite, pckLine, pckDeck, 1.5, 3.0, colHull, true)
	CityLandmarkMesh._loft(objSite, _hull(objSite, 20.2, 3.0), _hull(objSite, 20.2, 3.0), 2.9, 3.15, COL_LAUNDRY[0].darkened(0.3), false)
	_solid(objSite, _hull(objSite, 18.0, 2.5), 0.0, 3.0)
	for fltX: float in [-5.5, 0.0, 5.0]:
		for fltSide: float in [-1.0, 1.0]:
			CityLandmarkMesh._bar(objSite, false, Vector3(fltX, 0.0, fltSide * 3.2), Vector3(fltX, 2.1, fltSide * 2.2), 0.22, COL_TIMBER.lightened(0.12), CityMeshBuilder.Part.PLAIN)
	CityLandmarkMesh._box(objSite, true, Vector3(-4.6, 4.2, 0.0), Vector3(6.4, 2.4, 3.4), _pick(objSite, COL_TIN, 11))
	CityLandmarkMesh._box(objSite, true, Vector3(-4.6, 5.5, 0.0), Vector3(7.0, 0.16, 4.0), _pick(objSite, COL_TIN, 12))
	CityLandmarkMesh._box(objSite, true, Vector3(-6.2, 6.6, 0.0), Vector3(2.6, 2.0, 2.6), COL_LAUNDRY[0].darkened(0.2))
	for intI: int in range(3):
		for fltSide: float in [-1.0, 1.0]:
			CityLandmarkMesh._pane(objSite, Vector3(-6.6 + float(intI) * 2.0, 4.4, fltSide * 1.7), Vector3(1.0, 0.9, 0.1), intI * 2 + int(fltSide > 0.0))
	CityLandmarkMesh._pane(objSite, Vector3(-4.9, 6.8, 0.0), Vector3(0.1, 0.9, 1.8), 9)
	CityLandmarkMesh._box(objSite, true, Vector3(2.4, 5.8, 0.0), Vector3(0.22, 5.6, 0.22), COL_TIMBER.lightened(0.12))
	CityLandmarkMesh._bar(objSite, false, Vector3(2.4, 8.2, 0.0), Vector3(9.3, 3.4, 0.0), 0.05, CityLandmarkMesh.COL_IRON)
	for intI: int in range(5):
		CityLandmarkMesh._box(objSite, false, Vector3(-0.8 + float(intI) * 0.62, 5.3, 0.0), Vector3(0.5, 0.8, 0.05), COL_LAUNDRY[intI % COL_LAUNDRY.size()])
	CityLandmarkMesh._bar(objSite, false, Vector3(-1.3, 5.72, 0.0), Vector3(2.4, 5.72, 0.0), 0.05, CityLandmarkMesh.COL_IRON)
	CityLandmarkMesh._box(objSite, false, Vector3(2.4, 7.6, 0.25), Vector3(0.3, 0.4, 0.3), CityLandmarkMesh.COL_LAMP)
	# The ladder up.
	for fltX: float in [-0.35, 0.35]:
		CityLandmarkMesh._bar(objSite, false, Vector3(1.0 + fltX, 0.0, 3.4), Vector3(1.0 + fltX, 3.3, 2.7), 0.09, COL_TIMBER.lightened(0.2), CityMeshBuilder.Part.PLAIN)
	for intI: int in range(7):
		CityLandmarkMesh._box(objSite, false, Vector3(1.0, 0.4 + float(intI) * 0.45, 3.32 - float(intI) * 0.095), Vector3(0.7, 0.06, 0.06), COL_TIMBER.lightened(0.2))


## Containers stacked askew, windows cut in their sides, a tin roof or a shack on top.
static func _stack_home(objSite: CityLandmarkMesh.Site) -> void:
	const VC3_BOX: Vector3 = Vector3(12.19, 2.59, 2.44)
	var intLevels: int = maxi(roundi(objSite.fltH / 2.6), 1)
	for intL: int in range(intLevels):
		var fltY: float = float(intL) * 2.6
		var intRow: int = 2 if intL < intLevels - 1 or intL == 0 else 1
		for intR: int in range(intRow):
			var fltX: float = (objSite.roll(10 + intL * 2 + intR) - 0.5) * (0.6 if intL == 0 else 1.8)
			var fltZ: float = 1.3 - float(intR) * 2.6
			var colBox: Color = _pick(objSite, COL_TIN, 20 + intL * 2 + intR)
			CityLandmarkMesh._box(objSite, true, Vector3(fltX, fltY + 1.3, fltZ), VC3_BOX, colBox)
			_solid(objSite, CityLandmarkMesh._rect(objSite, fltX, fltZ, VC3_BOX.x, VC3_BOX.z), fltY, fltY + 2.6)
			# Ribs, windows and a door.
			for intI: int in range(9):
				CityLandmarkMesh._box(objSite, false, Vector3(fltX + (float(intI) - 4.0) * 1.36, fltY + 1.3, fltZ), Vector3(0.12, 2.4, 2.54), colBox.darkened(0.2))
			var fltFace: float = 1.0 if intR == 0 else -1.0
			for intI: int in range(3):
				if objSite.roll(40 + intL * 8 + intR * 4 + intI) < 0.75:
					CityLandmarkMesh._pane(objSite, Vector3(fltX + (float(intI) - 1.0) * 3.4 + 0.68, fltY + 1.5, fltZ + fltFace * 1.24), Vector3(1.1, 0.9, 0.12), intL * 8 + intR * 4 + intI)
		# A gallery along the front of each upper level, and the ladder to it.
		if intL > 0:
			CityLandmarkMesh._box(objSite, false, Vector3(0.0, fltY + 0.05, 2.62), Vector3(10.5, 0.1, 0.9), COL_TIMBER.lightened(0.15))
			CityLandmarkMesh._box(objSite, false, Vector3(0.0, fltY + 1.0, 3.0), Vector3(10.5, 0.07, 0.07), COL_TIN[0])
			for fltX: float in [-0.3, 0.3]:
				CityLandmarkMesh._bar(objSite, false, Vector3(4.4 - float(intL % 2) * 8.8 + fltX, fltY - 2.6, 2.95), Vector3(4.4 - float(intL % 2) * 8.8 + fltX, fltY + 0.9, 2.95), 0.08, COL_TIN[0])
			for intI: int in range(3):
				CityLandmarkMesh._box(objSite, false, Vector3(-1.4 + float(intI) * 0.65, fltY + 0.55, 3.06), Vector3(0.5, 0.75, 0.04), COL_LAUNDRY[(intI + intL) % COL_LAUNDRY.size()])
		CityLandmarkMesh._box(objSite, false, Vector3(3.0, fltY + 2.3, 2.62), Vector3(0.22, 0.26, 0.22), CityLandmarkMesh.COL_LAMP)
	if objSite.roll(30) < 0.6:
		_shack(objSite, Vector3((objSite.roll(31) - 0.5) * 5.0, float(intLevels) * 2.6, 1.0 if intLevels > 1 else 0.0), Vector3(4.2, 2.2, 2.6), 2)
	else:
		CityLandmarkMesh._cone(objSite, false, Vector3(-3.5, float(intLevels) * 2.6, 1.2), 0.8, 0.8, 1.7, 8, COL_TIN[1])


## A one-room hut of old tin with a sloping roof, a lit window and a stovepipe.
static func _shack(objSite: CityLandmarkMesh.Site, vc3At: Vector3, vc3Size: Vector3, intSalt: int) -> void:
	var colWall: Color = _pick(objSite, COL_TIN, 80 + intSalt)
	CityLandmarkMesh._box(objSite, true, vc3At + Vector3(0.0, vc3Size.y * 0.5, 0.0), vc3Size, colWall)
	CityLandmarkMesh._box_turned(objSite, true, Basis(Vector3.RIGHT, 0.14), vc3At + Vector3(0.0, vc3Size.y + 0.16, 0.0), Vector3(vc3Size.x + 0.6, 0.1, vc3Size.z + 0.7), _pick(objSite, COL_TIN, 84 + intSalt))
	CityLandmarkMesh._pane(objSite, vc3At + Vector3(vc3Size.x * 0.2, vc3Size.y * 0.58, vc3Size.z * 0.5), Vector3(1.1, 0.8, 0.12), 80 + intSalt)
	CityLandmarkMesh._box(objSite, false, vc3At + Vector3(-vc3Size.x * 0.25, 0.95, vc3Size.z * 0.5), Vector3(0.8, 1.9, 0.1), CityLandmarkMesh.COL_DARK)
	CityLandmarkMesh._box(objSite, false, vc3At + Vector3(-vc3Size.x * 0.25, 2.08, vc3Size.z * 0.5 + 0.15), Vector3(0.2, 0.2, 0.2), CityLandmarkMesh.COL_LAMP)
	CityLandmarkMesh._box(objSite, false, vc3At + Vector3(vc3Size.x * 0.36, vc3Size.y + 0.6, -vc3Size.z * 0.25), Vector3(0.18, 1.4, 0.18), CityLandmarkMesh.COL_IRON)
	if vc3At.y < 0.1:
		_solid(objSite, CityLandmarkMesh._rect(objSite, vc3At.x, vc3At.z, vc3Size.x, vc3Size.z), 0.0, vc3Size.y)


# ---------------------------------------------------------------- refinery

## A flame burning at the head of a tall lattice stack.
static func _flare_stack(objSite: CityLandmarkMesh.Site) -> void:
	const INT_BAYS: int = 8
	var fltTop: float = objSite.fltH - 8.0
	CityLandmarkMesh._cone(objSite, true, Vector3.ZERO, 0.8, 0.6, fltTop, 8, COL_PIPE)
	for intK: int in range(3):
		var vc2A: Vector2 = Vector2.RIGHT.rotated(TAU * float(intK) / 3.0)
		var vc2B: Vector2 = Vector2.RIGHT.rotated(TAU * float(intK + 1) / 3.0)
		CityLandmarkMesh._bar(objSite, true, Vector3(vc2A.x * 4.6, 0.0, vc2A.y * 4.6), Vector3(vc2A.x * 1.3, fltTop - 2.0, vc2A.y * 1.3), 0.35, COL_PIPE)
		for intB: int in range(INT_BAYS):
			var fltT0: float = float(intB) / float(INT_BAYS)
			var fltT1: float = float(intB + 1) / float(INT_BAYS)
			var fltR0: float = lerpf(4.6, 1.3, fltT0)
			var fltR1: float = lerpf(4.6, 1.3, fltT1)
			CityLandmarkMesh._bar(objSite, true, Vector3(vc2A.x * fltR0, fltT0 * (fltTop - 2.0), vc2A.y * fltR0), Vector3(vc2B.x * fltR1, fltT1 * (fltTop - 2.0), vc2B.y * fltR1), 0.18, COL_PIPE.darkened(0.2))
	for fltY: float in [fltTop * 0.5, fltTop - 3.0]:
		CityLandmarkMesh._cone(objSite, true, Vector3(0.0, fltY, 0.0), 2.4, 2.4, 0.25, 8, COL_PIPE.darkened(0.3))
		for intK: int in range(3):
			var vc2A: Vector2 = Vector2.RIGHT.rotated(TAU * float(intK) / 3.0) * 2.4
			CityLandmarkMesh._box(objSite, true, Vector3(vc2A.x, fltY + 0.5, vc2A.y), Vector3.ONE * 0.5, CityLandmarkMesh.COL_BEACON)
	CityLandmarkMesh._cone(objSite, true, Vector3(0.0, fltTop, 0.0), 0.9, 1.2, 1.0, 8, CityLandmarkMesh.COL_IRON)
	# The flame, leaning with the wind.
	var vc2Lean: Vector2 = Vector2.RIGHT.rotated(objSite.roll(10) * TAU)
	for intI: int in range(3):
		var fltSize: float = 1.0 - float(intI) * 0.26
		var vc3Was: Vector3 = Vector3(0.0, fltTop + 0.9, 0.0)
		for intS: int in range(4):
			var fltR0: float = ([0.9, 1.7, 1.5, 0.8] as Array[float])[intS] * fltSize
			var fltR1: float = ([1.7, 1.5, 0.8, 0.05] as Array[float])[intS] * fltSize
			var fltLean: float = float((intS + 1) * (intS + 1)) * 0.22 * fltSize
			var vc3Next: Vector3 = Vector3(vc2Lean.x * fltLean, vc3Was.y + 2.1 * fltSize, vc2Lean.y * fltLean)
			CityLandmarkMesh._loft(objSite, CityLandmarkMesh._round(objSite, vc3Was.x, vc3Was.z, fltR0, 7), CityLandmarkMesh._round(objSite, vc3Next.x, vc3Next.z, fltR1, 7),
				vc3Was.y, vc3Next.y, COL_FLAME[intI], false)
			vc3Was = vc3Next
	_solid(objSite, CityLandmarkMesh._round(objSite, 0.0, 0.0, 4.4, 6), 0.0, 6.0)
	_solid(objSite, CityLandmarkMesh._round(objSite, 0.0, 0.0, 1.6, 6), 6.0, fltTop)


## A row of distillation columns with platforms, lights and pipes between them.
static func _columns(objSite: CityLandmarkMesh.Site) -> void:
	var arrX: Array[float] = [-14.0, -5.5, 3.5, 12.5]
	var vc3Head: Vector3 = Vector3.ZERO
	for intI: int in range(arrX.size()):
		var fltR: float = lerpf(1.5, 2.8, objSite.roll(10 + intI))
		var fltTop: float = objSite.fltH * lerpf(0.55, 1.0, objSite.roll(20 + intI)) if intI != 1 else objSite.fltH
		var fltZ: float = (objSite.roll(30 + intI) - 0.5) * 4.0
		CityLandmarkMesh._cone(objSite, true, Vector3(arrX[intI], 0.0, fltZ), fltR + 0.4, fltR + 0.4, 2.0, 12, CityLandmarkMesh.COL_CONCRETE)
		CityLandmarkMesh._cone(objSite, true, Vector3(arrX[intI], 2.0, fltZ), fltR, fltR, fltTop * 0.6, 12, COL_TANK)
		CityLandmarkMesh._cone(objSite, true, Vector3(arrX[intI], 2.0 + fltTop * 0.6, fltZ), fltR * 0.8, fltR * 0.8, fltTop * 0.4 - 2.0, 12, COL_TANK.darkened(0.08))
		CityLandmarkMesh._cone(objSite, true, Vector3(arrX[intI], fltTop, fltZ), fltR * 0.8, fltR * 0.2, 1.4, 12, COL_TANK)
		_solid(objSite, CityLandmarkMesh._round(objSite, arrX[intI], fltZ, fltR + 0.4, 8), 0.0, fltTop)
		var fltY: float = 8.0
		while fltY < fltTop:
			CityLandmarkMesh._cone(objSite, true, Vector3(arrX[intI], fltY, fltZ), fltR + 1.2, fltR + 1.2, 0.2, 12, COL_PIPE.darkened(0.35))
			CityLandmarkMesh._cone(objSite, false, Vector3(arrX[intI], fltY + 1.0, fltZ), fltR + 1.2, fltR + 1.2, 0.08, 12, Color(0.75, 0.6, 0.1, 0.0))
			for intK: int in range(3):
				var vc2A: Vector2 = Vector2.RIGHT.rotated(TAU * float(intK) / 3.0 + fltY) * (fltR + 1.1)
				CityLandmarkMesh._box(objSite, true, Vector3(arrX[intI] + vc2A.x, fltY + 1.2, fltZ + vc2A.y), Vector3.ONE * 0.45, COL_WORK_LIGHT)
			fltY += 7.0
		CityLandmarkMesh._box(objSite, false, Vector3(arrX[intI] + fltR + 0.3, fltTop * 0.5, fltZ), Vector3(0.12, fltTop, 0.6), COL_PIPE.darkened(0.3))
		CityLandmarkMesh._box(objSite, true, Vector3(arrX[intI], fltTop + 2.0, fltZ), Vector3.ONE * 0.5, CityLandmarkMesh.COL_BEACON)
		# The pipe over from the last one, and down the side.
		var vc3Next: Vector3 = Vector3(arrX[intI], fltTop + 1.2, fltZ)
		if intI > 0:
			var fltLow: float = minf(vc3Head.y, vc3Next.y) * 0.72
			CityLandmarkMesh._bar(objSite, true, Vector3(vc3Head.x, fltLow, vc3Head.z), Vector3(vc3Next.x, fltLow, vc3Next.z), 0.6, COL_PIPE)
			CityLandmarkMesh._bar(objSite, true, Vector3(vc3Head.x, fltLow * 0.4, vc3Head.z), Vector3(vc3Next.x, fltLow * 0.5, vc3Next.z), 0.5, COL_TIN[4])
		vc3Head = vc3Next


## A furnace: a steel box with fire showing at its foot and two striped chimneys.
static func _furnace(objSite: CityLandmarkMesh.Site) -> void:
	CityLandmarkMesh._mass(objSite, CityLandmarkMesh._rect(objSite, 0.0, 0.0, 22.0, 11.0), 2.6, 13.0, COL_PIPE.darkened(0.25), CityBuildings.WindowStyle.NONE)
	CityLandmarkMesh._box(objSite, true, Vector3(0.0, 2.3, 0.0), Vector3(20.0, 0.7, 10.0), COL_FLAME[0].darkened(0.1))
	_solid(objSite, CityLandmarkMesh._rect(objSite, 0.0, 0.0, 22.0, 11.0), 0.0, 2.6)
	CityLandmarkMesh._pyramid(objSite, 0.0, 0.0, 22.0, 11.0, 13.0, 16.0, 0.5, COL_PIPE.darkened(0.35))
	for intI: int in range(6):
		var fltX: float = (float(intI) - 2.5) * 4.0
		for fltSide: float in [-1.0, 1.0]:
			CityLandmarkMesh._box(objSite, true, Vector3(fltX, 6.5, fltSide * 5.6), Vector3(0.45, 13.0, 0.45), COL_PIPE)
			CityLandmarkMesh._box(objSite, false, Vector3(fltX + 2.0, 5.0, fltSide * 5.55), Vector3(0.7, 0.5, 0.12), COL_FLAME[1])
	for fltX: float in [-5.0, 5.0]:
		for intS: int in range(6):
			var fltY: float = 14.0 + float(intS) * (objSite.fltH - 14.0) / 6.0
			CityLandmarkMesh._cone(objSite, true, Vector3(fltX, fltY, 0.0), 1.5 - float(intS) * 0.06, 1.44 - float(intS) * 0.06, (objSite.fltH - 14.0) / 6.0, 10,
				COL_TANK if intS % 2 == 0 or intS < 3 else COL_STRIPE_RED)
		CityLandmarkMesh._box(objSite, true, Vector3(fltX, objSite.fltH + 0.4, 0.0), Vector3.ONE * 0.6, CityLandmarkMesh.COL_BEACON)


## Two gas spheres on legs, with a walkway over the top.
static func _spheres(objSite: CityLandmarkMesh.Site) -> void:
	const INT_SIDES: int = 14
	const INT_RINGS: int = 8
	var fltR: float = 6.4
	var fltMid: float = fltR + 3.0
	for fltX: float in [-8.4, 8.4]:
		for intK: int in range(INT_RINGS):
			var fltA0: float = PI * (float(intK) / float(INT_RINGS) - 0.5)
			var fltA1: float = PI * (float(intK + 1) / float(INT_RINGS) - 0.5)
			CityLandmarkMesh._loft(objSite, CityLandmarkMesh._round(objSite, fltX, 0.0, maxf(cos(fltA0) * fltR, 0.05), INT_SIDES), CityLandmarkMesh._round(objSite, fltX, 0.0, maxf(cos(fltA1) * fltR, 0.05), INT_SIDES),
				fltMid + sin(fltA0) * fltR, fltMid + sin(fltA1) * fltR, COL_TANK if intK != 4 else COL_TANK.darkened(0.15), false)
		for intI: int in range(8):
			var vc2A: Vector2 = Vector2.RIGHT.rotated(TAU * float(intI) / 8.0) * (fltR - 0.2)
			CityLandmarkMesh._box(objSite, true, Vector3(fltX + vc2A.x, fltMid * 0.5, vc2A.y), Vector3(0.5, fltMid, 0.5), COL_PIPE)
		_bulbs(objSite, Vector3(fltX, fltMid, 0.0), fltR + 0.3, 8, 0.4, COL_WORK_LIGHT)
		_solid(objSite, CityLandmarkMesh._round(objSite, fltX, 0.0, fltR - 0.4, 8), 0.0, fltMid + fltR * 0.6)
	CityLandmarkMesh._box(objSite, true, Vector3(0.0, fltMid + fltR + 0.3, 0.0), Vector3(19.0, 0.2, 1.4), COL_PIPE.darkened(0.3))
	for fltZ: float in [-0.7, 0.7]:
		CityLandmarkMesh._box(objSite, false, Vector3(0.0, fltMid + fltR + 1.3, fltZ), Vector3(19.0, 0.08, 0.08), Color(0.75, 0.6, 0.1, 0.0))


## A storage tank inside its low wall, a stair wound up its side.
static func _tank(objSite: CityLandmarkMesh.Site) -> void:
	const INT_STEPS: int = 16
	var fltR: float = lerpf(9.0, 11.8, objSite.roll(10))
	var fltTop: float = objSite.fltH * lerpf(0.75, 1.0, objSite.roll(11))
	var colTank: Color = COL_TANK if objSite.roll(12) < 0.7 else COL_TIN[2].lightened(0.15)
	CityLandmarkMesh._cone(objSite, true, Vector3.ZERO, fltR, fltR, fltTop, 24, colTank)
	CityLandmarkMesh._cone(objSite, true, Vector3(0.0, fltTop, 0.0), fltR, 0.6, 1.3, 24, colTank.darkened(0.1))
	# A yellow rail round the roof's edge.
	for intI: int in range(16):
		var vc2From: Vector2 = Vector2.from_angle(TAU * float(intI) / 16.0) * (fltR - 0.15)
		var vc2To: Vector2 = Vector2.from_angle(TAU * float(intI + 1) / 16.0) * (fltR - 0.15)
		CityLandmarkMesh._bar(objSite, false, Vector3(vc2From.x, fltTop + 1.0, vc2From.y), Vector3(vc2To.x, fltTop + 1.0, vc2To.y), 0.1, Color(0.75, 0.6, 0.1, 0.0))
		CityLandmarkMesh._bar(objSite, false, Vector3(vc2From.x, fltTop, vc2From.y), Vector3(vc2From.x, fltTop + 1.0, vc2From.y), 0.08, Color(0.75, 0.6, 0.1, 0.0))
	CityLandmarkMesh._cone(objSite, false, Vector3(0.0, fltTop * 0.55, 0.0), fltR + 0.06, fltR + 0.06, 0.9, 24, _pick(objSite, COL_TIN, 13))
	_solid(objSite, CityLandmarkMesh._round(objSite, 0.0, 0.0, fltR, 14), 0.0, fltTop + 0.4)
	for intI: int in range(INT_STEPS):
		var fltA: float = PI * 0.5 + PI * float(intI) / float(INT_STEPS)
		var vc2A: Vector2 = Vector2(cos(fltA), sin(fltA)) * (fltR + 0.55)
		CityLandmarkMesh._box_turned(objSite, false, Basis(Vector3.UP, -fltA), Vector3(vc2A.x, (float(intI) + 0.5) / float(INT_STEPS) * fltTop, vc2A.y), Vector3(1.1, 0.25, 2.3), COL_PIPE.darkened(0.3))
		if intI % 4 == 1:
			CityLandmarkMesh._box(objSite, true, Vector3(vc2A.x, (float(intI) + 0.5) / float(INT_STEPS) * fltTop + 1.6, vc2A.y), Vector3.ONE * 0.35, COL_WORK_LIGHT)
	# The wall round it, open at the front for the pipes.
	var fltHalf: float = objSite.fltW * 0.5 - 0.3
	for arrWall: Array in [[0.0, -fltHalf, objSite.fltW, 0.5], [-fltHalf, 0.0, 0.5, objSite.fltD], [fltHalf, 0.0, 0.5, objSite.fltD], [-fltHalf * 0.6, fltHalf, objSite.fltW * 0.4, 0.5], [fltHalf * 0.6, fltHalf, objSite.fltW * 0.4, 0.5]]:
		CityLandmarkMesh._mass(objSite, CityLandmarkMesh._rect(objSite, float(arrWall[0]), float(arrWall[1]), float(arrWall[2]), float(arrWall[3])), 0.0, 1.3, CityLandmarkMesh.COL_CONCRETE.darkened(0.15), CityBuildings.WindowStyle.NONE)
	CityLandmarkMesh._bar(objSite, true, Vector3(0.0, 0.8, fltR - 0.5), Vector3(0.0, 0.8, fltHalf), 0.6, COL_PIPE)


## Two decks of pipes on steel frames, 7.5 m apart.
static func _pipe_rack(objSite: CityLandmarkMesh.Site) -> void:
	var intBays: int = maxi(roundi(objSite.fltW / 7.5), 1)
	var fltLong: float = objSite.fltW - 0.6
	for intI: int in range(intBays + 1):
		var fltX: float = (float(intI) / float(intBays) - 0.5) * fltLong
		for fltZ: float in [-2.5, 2.5]:
			CityLandmarkMesh._box(objSite, true, Vector3(fltX, 4.3, fltZ), Vector3(0.4, 8.6, 0.4), COL_PIPE.darkened(0.35))
			_solid(objSite, CityLandmarkMesh._rect(objSite, fltX, fltZ, 0.5, 0.5), 0.0, 5.0)
		for fltY: float in [5.0, 7.8]:
			CityLandmarkMesh._box(objSite, true, Vector3(fltX, fltY, 0.0), Vector3(0.35, 0.35, 5.4), COL_PIPE.darkened(0.35))
		CityLandmarkMesh._box(objSite, true, Vector3(fltX, 8.9, 2.5), Vector3.ONE * 0.4, COL_WORK_LIGHT)
	for intP: int in range(5):
		for fltY: float in [5.45, 8.2]:
			var fltThick: float = lerpf(0.3, 0.7, objSite.roll(10 + intP + int(fltY) * 5))
			var colPipe: Color = COL_PIPE if objSite.roll(60 + intP + int(fltY) * 5) < 0.6 else COL_TIN[(intP + int(fltY)) % COL_TIN.size()]
			CityLandmarkMesh._box(objSite, true, Vector3(0.0, fltY, -1.9 + float(intP) * 0.95), Vector3(fltLong, fltThick, fltThick), colPipe)
	_solid(objSite, CityLandmarkMesh._rect(objSite, 0.0, 0.0, fltLong, 5.0), 5.0, 8.4)
