class_name CityLandmarkMesh
extends RefCounted
## Builds the landmark buildings (M6, CityLandmarks says which and where), on a worker thread
## like CityBuildings: blockout masses with shader windows and enough detail to know each one by
## its shape from far off. The big parts go in the "tall" surface (seen to the horizon), small
## ones in "details" (up close only), and the masses are solid.
##
## Each building is made in its own frame: x along its street, y up from the pavement, z out of
## its front, the middle of its ground at 0, 0 (Site.xfSite takes that to the cell's metres). To
## add one: a Kind and its rows in CityLandmarks, a function here, and a line in build().

const Y_SLAB: float = 0.15
const COL_BASE: Color = Color(0.26, 0.25, 0.27, 0.0)
const COL_DARK: Color = Color(0.05, 0.05, 0.06, 0.0)
const COL_LAMP: Color = Color(1.0, 0.8, 0.52, 2.5)
const COL_BEACON: Color = Color(1.0, 0.08, 0.04, 4.0)
const COL_GOLD: Color = Color(0.86, 0.62, 0.2, 0.35)
const COL_BLACK_BRICK: Color = Color(0.075, 0.065, 0.075, 0.0)
const COL_LIMESTONE: Color = Color(0.62, 0.56, 0.45, 0.02)
const COL_SANDSTONE: Color = Color(0.4, 0.2, 0.14, 0.0)
const COL_RED_BRICK: Color = Color(0.44, 0.15, 0.1, 0.02)
const COL_PALE_STONE: Color = Color(0.7, 0.68, 0.62, 0.03)
const COL_VERDIGRIS: Color = Color(0.24, 0.52, 0.43, 0.12)
const COL_IRON: Color = Color(0.13, 0.15, 0.16, 0.0)
const COL_STEEL: Color = Color(0.34, 0.36, 0.4, 0.0)
const COL_CONCRETE: Color = Color(0.5, 0.5, 0.49, 0.0)
const COL_WHITE: Color = Color(0.82, 0.82, 0.8, 0.02)
const COL_WARM_GLASS: Color = Color(1.0, 0.72, 0.38, 0.7)
const COL_GREEN_GLASS: Color = Color(0.45, 0.85, 0.55, 0.65)
const COL_MOSAIC: Array[Color] = [Color(0.2, 0.5, 0.62, 0.06), Color(0.3, 0.62, 0.5, 0.06), Color(0.82, 0.72, 0.5, 0.04),
	Color(0.72, 0.42, 0.36, 0.05), Color(0.5, 0.42, 0.66, 0.06)]
const COL_NEON_PINK: Color = Color(1.0, 0.15, 0.6, 3.5)
const COL_NEON_CYAN: Color = Color(0.1, 0.9, 1.0, 3.5)
const COL_NEON_AMBER: Color = Color(1.0, 0.55, 0.1, 3.0)


## One landmark being built.
class Site:
	extends RefCounted
	var xfSite: Transform3D
	var objBig: CityMeshBuilder
	var objFine: CityMeshBuilder
	var objCol: CityMeshBuilder
	## Its ground (along the street, back from it) and height, metres.
	var fltW: float = 0.0
	var fltD: float = 0.0
	var fltH: float = 0.0
	var fltLit: float = 0.5
	var intSeed: int = 0

	func roll(intSalt: int) -> float:
		return CitySettings.rand01([intSeed, intSalt])


static func build(objData: CityCellData, objLot: CityCellData.Lot, objBig: CityMeshBuilder, objFine: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var objSite: Site = Site.new()
	var vc2Mid: Vector2 = CityGeom.centroid(objLot.pckPolygon)
	var vc2F: Vector2 = objLot.vc2Front
	objSite.xfSite = Transform3D(Basis(Vector3(vc2F.y, 0.0, -vc2F.x), Vector3.UP, Vector3(vc2F.x, 0.0, vc2F.y)), Vector3(vc2Mid.x, 0.0, vc2Mid.y))
	objSite.objBig = objBig
	objSite.objFine = objFine
	objSite.objCol = objCol
	objSite.fltW = CityLandmarks.ARR_SIZE[objLot.intLandmark].x
	objSite.fltD = CityLandmarks.ARR_SIZE[objLot.intLandmark].y
	objSite.fltH = objLot.fltHeight
	objSite.fltLit = objLot.fltLit
	objSite.intSeed = CitySettings.hash_ints([objData.intSeed, 620, objLot.intLandmark])
	# All of it stands level with the street at its front, on a base that goes down to the ground
	# where that falls away.
	var fltLevel: float = objBig.ground_at(objLot.vc2Door.x, objLot.vc2Door.y)
	for objB: CityMeshBuilder in [objBig, objFine, objCol]:
		objB.fltPad = fltLevel
	objBig.prism(objLot.pckPolygon, 0.0, Y_SLAB + 0.08, COL_BASE, COL_BASE, false, 0.0)
	CityBuildings._plinth(objLot.pckPolygon, fltLevel, objBig)
	objCol.prism(objLot.pckPolygon, -CityBuildings.FLT_SOLID_FOOT, Y_SLAB + 0.08, Color.WHITE, Color.WHITE, false, 0.0)
	match objLot.intLandmark:
		CityLandmarks.Kind.BLACK_GOLD:
			_black_gold(objSite)
		CityLandmarks.Kind.ARCHED_FRONT:
			_arched_front(objSite)
		CityLandmarks.Kind.CORNER_TURRET:
			_corner_turret(objSite)
		CityLandmarks.Kind.GREEN_SPIRE:
			_green_spire(objSite)
		CityLandmarks.Kind.TWIN_TOWERS:
			_twin_towers(objSite)
		CityLandmarks.Kind.MOSAIC_HOUSE:
			_mosaic_house(objSite)
		CityLandmarks.Kind.MARKET_HALL:
			_market_hall(objSite)
		CityLandmarks.Kind.CINEMA:
			_cinema(objSite)
		CityLandmarks.Kind.CAPSULE_TOWER:
			_capsule_tower(objSite)
		CityLandmarks.Kind.GLASSHOUSE:
			_glasshouse(objSite)
		CityLandmarks.Kind.OBSERVATION_TOWER:
			_observation_tower(objSite)
		CityLandmarks.Kind.LIGHTHOUSE:
			_lighthouse(objSite)
		CityLandmarks.Kind.LINER_HOTEL:
			_liner_hotel(objSite)
		CityLandmarks.Kind.GASHOLDERS:
			_gasholders(objSite)
		CityLandmarks.Kind.POWER_STATION:
			_power_station(objSite)
	for objB: CityMeshBuilder in [objBig, objFine, objCol]:
		objB.clear_pad()


# ---------------------------------------------------------------- parts

## A spot on the site as the cell's x, z.
static func _spot(objSite: Site, fltX: float, fltZ: float) -> Vector2:
	var vc3P: Vector3 = objSite.xfSite * Vector3(fltX, 0.0, fltZ)
	return Vector2(vc3P.x, vc3P.z)


static func _rect(objSite: Site, fltX: float, fltZ: float, fltW: float, fltD: float) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	for vc2S: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		pckOut.append(_spot(objSite, fltX + vc2S.x * fltW, fltZ + vc2S.y * fltD))
	return CityGeom.positive(pckOut)


## A round (or many-sided) outline, its corners at even steps from the site's own x.
static func _round(objSite: Site, fltX: float, fltZ: float, fltR: float, intSides: int) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	for intI: int in range(intSides):
		var fltA: float = TAU * float(intI) / float(intSides)
		pckOut.append(_spot(objSite, fltX + cos(fltA) * fltR, fltZ + sin(fltA) * fltR))
	return CityGeom.positive(pckOut)


## A solid mass with windows (CityBuildings.WindowStyle) from fltY0 up to fltY1 (metres over the
## pavement; 0 starts at the slab).
static func _mass(objSite: Site, pckPoly: PackedVector2Array, fltY0: float, fltY1: float, colWall: Color, intStyle: int, bolSolid: bool = true) -> void:
	objSite.objBig.building(pckPoly, Y_SLAB + fltY0, Y_SLAB + fltY1, colWall, colWall.lightened(0.08), intStyle, objSite.fltLit,
		objSite.roll(1), CityBuildings.ARR_COLUMNS[intStyle])
	if bolSolid:
		objSite.objCol.prism(pckPoly, Y_SLAB + fltY0, Y_SLAB + fltY1, Color.WHITE, Color.WHITE, false, 0.0)


## A box with its middle at (x, y over the pavement, z).
static func _box(objSite: Site, bolBig: bool, vc3At: Vector3, vc3Size: Vector3, colIn: Color) -> void:
	CityPlaceholders.box(objSite.objBig if bolBig else objSite.objFine, objSite.xfSite, vc3At + Vector3(0.0, Y_SLAB, 0.0), vc3Size, colIn)


static func _box_turned(objSite: Site, bolBig: bool, basIn: Basis, vc3At: Vector3, vc3Size: Vector3, colIn: Color) -> void:
	CityPlaceholders.box_turned(objSite.objBig if bolBig else objSite.objFine, objSite.xfSite, basIn, vc3At + Vector3(0.0, Y_SLAB, 0.0), vc3Size, colIn)


## A square bar from one spot to another.
static func _bar(objSite: Site, bolBig: bool, vc3A: Vector3, vc3B: Vector3, fltThick: float, colIn: Color, intPart: int = CityMeshBuilder.Part.STRUT) -> void:
	var vc3Lift: Vector3 = Vector3(0.0, Y_SLAB, 0.0)
	var objOut: CityMeshBuilder = objSite.objBig if bolBig else objSite.objFine
	var intWas: int = objOut.intPart
	# Neon is no steel.
	objOut.intPart = intPart if colIn.a < 0.5 else CityMeshBuilder.Part.PLAIN
	CityBuildings._segment(objOut, objSite.xfSite * (vc3A + vc3Lift), objSite.xfSite * (vc3B + vc3Lift), fltThick, colIn)
	objOut.intPart = intWas


## A cone or tapering cylinder (fltR1 0: a point), closed underneath when it hangs in the air.
static func _cone(objSite: Site, bolBig: bool, vc3Foot: Vector3, fltR0: float, fltR1: float, fltHeight: float, intSides: int, colIn: Color) -> void:
	_loft_into(objSite.objBig if bolBig else objSite.objFine, _round(objSite, vc3Foot.x, vc3Foot.z, fltR0, intSides),
		_round(objSite, vc3Foot.x, vc3Foot.z, fltR1, intSides), vc3Foot.y, vc3Foot.y + fltHeight, colIn, fltR1 > 0.0, vc3Foot.y > 1.0)


static func _loft(objSite: Site, pckLow: PackedVector2Array, pckHigh: PackedVector2Array, fltY0: float, fltY1: float, colIn: Color,
		bolTop: bool = true, bolFloor: bool = false) -> void:
	_loft_into(objSite.objBig, pckLow, pckHigh, fltY0, fltY1, colIn, bolTop, bolFloor)


## Walls between two outlines with the same number of points, one above the other, with the top
## and the underside if asked.
static func _loft_into(objOut: CityMeshBuilder, pckLow: PackedVector2Array, pckHigh: PackedVector2Array, fltY0: float, fltY1: float,
		colIn: Color, bolTop: bool, bolFloor: bool) -> void:
	# The middles as plain averages: a point has no area to find the centroid of.
	var vc2Mid: Vector2 = Vector2.ZERO
	var intCount: int = pckLow.size()
	for vc2P: Vector2 in pckLow:
		vc2Mid += vc2P / float(intCount)
	for intI: int in range(intCount):
		var intJ: int = (intI + 1) % intCount
		var vc3A: Vector3 = Vector3(pckLow[intI].x, Y_SLAB + fltY0, pckLow[intI].y)
		var vc3B: Vector3 = Vector3(pckLow[intJ].x, Y_SLAB + fltY0, pckLow[intJ].y)
		var vc3C: Vector3 = Vector3(pckHigh[intJ].x, Y_SLAB + fltY1, pckHigh[intJ].y)
		var vc3D: Vector3 = Vector3(pckHigh[intI].x, Y_SLAB + fltY1, pckHigh[intI].y)
		var vc3N: Vector3 = (vc3B - vc3A).cross(vc3D - vc3A)
		if vc3N.length_squared() < 0.000001:
			vc3N = (vc3C - vc3A).cross(vc3D - vc3A)
		var vc2Side: Vector2 = (pckLow[intI] + pckLow[intJ]) * 0.5 - vc2Mid
		if vc3N.dot(Vector3(vc2Side.x, 0.0, vc2Side.y)) < 0.0:
			vc3N = -vc3N
		if vc3C.distance_squared_to(vc3D) < 0.0001:
			objOut.tri_out(vc3A, vc3B, vc3C, vc3N, colIn)
		else:
			objOut.quad_out(vc3A, vc3B, vc3C, vc3D, vc3N, colIn)
		if bolTop:
			objOut.tri_out(Vector3(vc2Mid.x, Y_SLAB + fltY1, vc2Mid.y), vc3D, vc3C, Vector3.UP, colIn)
		if bolFloor:
			objOut.tri_out(Vector3(vc2Mid.x, Y_SLAB + fltY0, vc2Mid.y), vc3A, vc3B, Vector3.DOWN, colIn.darkened(0.3))


## A four-sided roof or spire over a rectangle, down to a share of its size at the top.
static func _pyramid(objSite: Site, fltX: float, fltZ: float, fltW: float, fltD: float, fltY0: float, fltY1: float, fltTop: float, colIn: Color) -> void:
	_loft(objSite, _rect(objSite, fltX, fltZ, fltW, fltD), _rect(objSite, fltX, fltZ, fltW * fltTop, fltD * fltTop), fltY0, fltY1, colIn)


## A slim square post with a pointed cap.
static func _pinnacle(objSite: Site, fltX: float, fltZ: float, fltY: float, fltThick: float, fltPost: float, fltCap: float, colIn: Color) -> void:
	_box(objSite, true, Vector3(fltX, fltY + fltPost * 0.5, fltZ), Vector3(fltThick, fltPost, fltThick), colIn)
	_pyramid(objSite, fltX, fltZ, fltThick, fltThick, fltY + fltPost, fltY + fltPost + fltCap, 0.02, colIn)


## One window on the front or anywhere else: a pane, lit or not by its own number.
static func _pane(objSite: Site, vc3At: Vector3, vc3Size: Vector3, intIndex: int) -> void:
	CityPlaceholders.box(objSite.objFine, objSite.xfSite, vc3At + Vector3(0.0, Y_SLAB, 0.0), vc3Size, Color(0.3, 0.32, 0.36, 0.0),
		CityBuildings.pane_uv(CitySettings.hash_ints([objSite.intSeed, 50, intIndex])))


## The way in: a dark doorway with a lamp over it.
static func _way_in(objSite: Site, fltX: float, fltZ: float, fltW: float, fltH: float) -> void:
	_box(objSite, false, Vector3(fltX, fltH * 0.5, fltZ + 0.05), Vector3(fltW, fltH, 0.16), COL_DARK)
	_box(objSite, false, Vector3(fltX, fltH + 0.35, fltZ + 0.25), Vector3(0.6, 0.22, 0.4), COL_LAMP)


## A pointed arch on the front, in stones of two colours in turn: fltHalf either side of fltX,
## springing at fltY, standing out from the wall at fltZ.
static func _arch(objSite: Site, fltX: float, fltY: float, fltZ: float, fltHalf: float, fltThick: float, colA: Color, colB: Color) -> void:
	const INT_STONES: int = 5
	var fltR: float = fltHalf * 2.0
	var fltStep: float = PI / 3.0 / float(INT_STONES)
	for fltSide: float in [1.0, -1.0]:
		for intI: int in range(INT_STONES):
			var fltA: float = (float(intI) + 0.5) * fltStep
			if fltSide < 0.0:
				fltA = PI - fltA
			var vc3At: Vector3 = Vector3(fltX - fltSide * fltHalf + cos(fltA) * (fltR + fltThick * 0.5), fltY + sin(fltA) * (fltR + fltThick * 0.5), fltZ + 0.12)
			_box_turned(objSite, false, Basis(Vector3.BACK, fltA), vc3At, Vector3(fltThick, (fltR + fltThick) * fltStep, 0.3), colA if intI % 2 == 0 else colB)


## A half-round roof along z (or along x), fltR in radius, from one end to the other: panels
## between ribs.
static func _vault(objSite: Site, fltX: float, fltZ: float, fltR: float, fltLength: float, fltY: float, bolAlongX: bool, intBays: int, colPanel: Color, colRib: Color) -> void:
	const INT_SIDES: int = 8
	for intB: int in range(intBays):
		var fltFrom: float = (float(intB) / float(intBays) - 0.5) * fltLength
		var fltTo: float = (float(intB + 1) / float(intBays) - 0.5) * fltLength
		for intS: int in range(INT_SIDES):
			var fltA0: float = PI * float(intS) / float(INT_SIDES)
			var fltA1: float = PI * float(intS + 1) / float(INT_SIDES)
			var arrQ: Array = []
			for arrC: Array in [[fltA0, fltFrom], [fltA1, fltFrom], [fltA1, fltTo], [fltA0, fltTo]]:
				arrQ.append(_vault_at(fltX, fltZ, fltR, fltY, bolAlongX, float(arrC[0]), float(arrC[1])))
			var vc3Out: Vector3 = _vault_at(0.0, 0.0, 1.0, 0.0, bolAlongX, (fltA0 + fltA1) * 0.5, 0.0) - Vector3(0.0, Y_SLAB, 0.0)
			CityPlaceholders.quad(objSite.objBig, objSite.xfSite, arrQ, vc3Out, colPanel)
	for intB: int in range(intBays + 1):
		var fltAt: float = (float(intB) / float(intBays) - 0.5) * fltLength
		for intS: int in range(INT_SIDES):
			var vc3Down: Vector3 = Vector3(0.0, Y_SLAB, 0.0)
			_bar(objSite, true, _vault_at(fltX, fltZ, fltR + 0.1, fltY, bolAlongX, PI * float(intS) / float(INT_SIDES), fltAt) - vc3Down,
				_vault_at(fltX, fltZ, fltR + 0.1, fltY, bolAlongX, PI * float(intS + 1) / float(INT_SIDES), fltAt) - vc3Down, 0.45, colRib)


static func _vault_at(fltX: float, fltZ: float, fltR: float, fltY: float, bolAlongX: bool, fltA: float, fltAt: float) -> Vector3:
	if bolAlongX:
		return Vector3(fltX + fltAt, Y_SLAB + fltY + sin(fltA) * fltR, fltZ + cos(fltA) * fltR)
	return Vector3(fltX + cos(fltA) * fltR, Y_SLAB + fltY + sin(fltA) * fltR, fltZ + fltAt)


## The half-round end of a vault, facing +1 or -1 along it.
static func _vault_end(objSite: Site, fltX: float, fltZ: float, fltR: float, fltY: float, bolAlongX: bool, fltWay: float, colIn: Color) -> void:
	const INT_SIDES: int = 8
	var vc3Mid: Vector3 = Vector3(fltX, Y_SLAB + fltY, fltZ)
	var vc3Out: Vector3 = Vector3(fltWay, 0.0, 0.0) if bolAlongX else Vector3(0.0, 0.0, fltWay)
	for intS: int in range(INT_SIDES):
		CityPlaceholders.tri(objSite.objBig, objSite.xfSite, vc3Mid, _vault_at(fltX, fltZ, fltR, fltY, bolAlongX, PI * float(intS) / float(INT_SIDES), 0.0),
			_vault_at(fltX, fltZ, fltR, fltY, bolAlongX, PI * float(intS + 1) / float(INT_SIDES), 0.0), vc3Out, colIn)


# ---------------------------------------------------------------- Gothic quarter

## Black brick stepping up to a gold crown (Jyve's picture 2).
static func _black_gold(objSite: Site) -> void:
	var fltH: float = objSite.fltH
	# Each tier: its width, and its foot and top as shares of the height.
	var arrTiers: Array[Vector3] = [Vector3(24.0, 0.0, 0.36), Vector3(20.0, 0.36, 0.6), Vector3(16.0, 0.6, 0.78), Vector3(11.0, 0.78, 0.9)]
	for vc3Tier: Vector3 in arrTiers:
		var fltW: float = vc3Tier.x
		var fltTop: float = vc3Tier.z * fltH
		_mass(objSite, _rect(objSite, 0.0, 0.0, fltW, fltW), vc3Tier.y * fltH, fltTop, COL_BLACK_BRICK, CityBuildings.WindowStyle.GOTHIC)
		_box(objSite, true, Vector3(0.0, fltTop - 0.6, 0.0), Vector3(fltW + 0.5, 0.9, fltW + 0.5), COL_GOLD)
		# Black buttresses running up into gold pinnacles.
		var intPosts: int = 5 if fltW > 18.0 else 4
		for intI: int in range(intPosts):
			var fltAt: float = (float(intI) / float(intPosts - 1) - 0.5) * (fltW - 0.6)
			for vc2P: Vector2 in [Vector2(fltAt, fltW * 0.5), Vector2(fltAt, -fltW * 0.5), Vector2(fltW * 0.5, fltAt), Vector2(-fltW * 0.5, fltAt)]:
				if absf(vc2P.x) > absf(vc2P.y) and (intI == 0 or intI == intPosts - 1):
					continue # The corners are on the other two sides already.
				var fltFoot: float = fltTop - (vc3Tier.z - vc3Tier.y) * fltH * 0.55
				_box(objSite, true, Vector3(vc2P.x, (fltFoot + fltTop) * 0.5, vc2P.y), Vector3(0.9, fltTop - fltFoot, 0.9), COL_BLACK_BRICK.lightened(0.04))
				_pinnacle(objSite, vc2P.x, vc2P.y, fltTop, 0.9, 1.6, 2.2, COL_GOLD)
	# The crown: a ring of gold arches round a lit lantern.
	var fltY: float = 0.9 * fltH
	_mass(objSite, _round(objSite, 0.0, 0.0, 3.6, 8), fltY, fltH - 1.0, COL_GOLD, CityBuildings.WindowStyle.GOTHIC, false)
	for intI: int in range(8):
		var fltA: float = TAU * float(intI) / 8.0
		_pinnacle(objSite, cos(fltA) * 4.4, sin(fltA) * 4.4, fltY, 0.8, fltH * 0.1 - 1.5, 2.6, COL_GOLD)
	_cone(objSite, true, Vector3(0.0, fltH - 1.0, 0.0), 3.4, 0.0, 6.0, 8, COL_GOLD)
	# The gold porch.
	_arch(objSite, 0.0, 3.2, 12.0, 1.7, 0.6, COL_GOLD, COL_GOLD.darkened(0.25))
	_way_in(objSite, 0.0, 12.0, 3.0, 3.2)


## A narrow stone front with striped pointed arches (Jyve's picture 4).
static func _arched_front(objSite: Site) -> void:
	var fltH: float = objSite.fltH
	var fltZ: float = objSite.fltD * 0.5 - 0.6
	_mass(objSite, _rect(objSite, 0.0, -0.3, objSite.fltW, objSite.fltD - 0.6), 0.0, fltH, COL_LIMESTONE, CityBuildings.WindowStyle.NONE)
	# The front's floors: a shop floor, then four floors of windows under arches.
	var fltShop: float = 4.6
	var fltStorey: float = (fltH - fltShop) / 4.0
	_box(objSite, false, Vector3(3.0, 2.0, fltZ + 0.05), Vector3(9.0, 3.2, 0.14), Color(1.0, 0.76, 0.46, 0.8))
	for fltX: float in [-1.4, 1.6, 4.6, 7.4]:
		_box(objSite, false, Vector3(fltX, 2.2, fltZ + 0.2), Vector3(0.35, 4.2, 0.3), COL_IRON)
	_way_in(objSite, -5.0, fltZ, 2.0, 3.0)
	_arch(objSite, -5.0, 3.0, fltZ, 1.2, 0.5, COL_SANDSTONE, COL_LIMESTONE.lightened(0.15))
	for intF: int in range(4):
		var fltFoot: float = fltShop + float(intF) * fltStorey
		_box(objSite, false, Vector3(0.0, fltFoot, fltZ + 0.2), Vector3(objSite.fltW + 0.2, 0.35, 0.5), COL_SANDSTONE)
		var arrBays: Array[float] = [-6.2, -3.8, 0.4, 3.4, 6.4]
		for intB: int in range(arrBays.size()):
			var fltHalf: float = 0.7 if intB < 2 else 0.95
			var fltPane: float = fltStorey * 0.42
			_pane(objSite, Vector3(arrBays[intB], fltFoot + 0.7 + fltPane * 0.5, fltZ + 0.04), Vector3(fltHalf * 2.0, fltPane, 0.12), intF * 8 + intB)
			for fltSide: float in [-1.0, 1.0]:
				_box(objSite, false, Vector3(arrBays[intB] + fltSide * (fltHalf + 0.15), fltFoot + 0.7 + fltPane * 0.5, fltZ + 0.15), Vector3(0.22, fltPane, 0.3), COL_SANDSTONE)
			_arch(objSite, arrBays[intB], fltFoot + 0.7 + fltPane, fltZ, fltHalf, 0.42, COL_SANDSTONE, COL_LIMESTONE.lightened(0.18))
	# The gable over the wide bays, with finials.
	_box(objSite, true, Vector3(0.0, fltH + 0.3, fltZ - 0.2), Vector3(objSite.fltW + 0.4, 0.7, 1.2), COL_SANDSTONE)
	_box(objSite, true, Vector3(3.4, fltH + 1.6, fltZ - 0.3), Vector3(5.6, 2.4, 0.9), COL_LIMESTONE)
	_arch(objSite, 3.4, fltH + 0.9, fltZ + 0.1, 1.5, 0.6, COL_SANDSTONE, COL_LIMESTONE.lightened(0.18))
	for fltX: float in [-8.0, -2.2, 0.4, 6.4, 8.0]:
		_pinnacle(objSite, fltX, fltZ - 0.3, fltH, 0.7, 2.0, 1.8, COL_LIMESTONE.darkened(0.1))


## A red brick corner house with an eight-sided turret and stepped gables (Jyve's picture 5).
static func _corner_turret(objSite: Site) -> void:
	var fltH: float = objSite.fltH
	var fltW: float = objSite.fltW - 2.0
	var fltD: float = objSite.fltD - 2.0
	_mass(objSite, _rect(objSite, 0.0, -1.0, fltW, fltD), 0.0, fltH, COL_RED_BRICK, CityBuildings.WindowStyle.OFFICE)
	var fltZ: float = fltD * 0.5 - 1.0
	for fltY: float in [4.4, fltH * 0.5, fltH - 0.4]:
		_box(objSite, false, Vector3(0.0, fltY, -1.0), Vector3(fltW + 0.4, 0.4, fltD + 0.4), COL_RED_BRICK.darkened(0.35))
	# Stepped gables on the front and both sides.
	for arrGable: Array in [[Vector3(2.0, fltH, fltZ), 0.0], [Vector3(fltW * 0.5, fltH, -2.0), PI * 0.5], [Vector3(-fltW * 0.5, fltH, -3.0), PI * 0.5]]:
		var vc3At: Vector3 = arrGable[0]
		var basTurn: Basis = Basis(Vector3.UP, float(arrGable[1]))
		for intS: int in range(5):
			_box_turned(objSite, true, basTurn, vc3At + Vector3(0.0, 0.75 + float(intS) * 1.5, 0.0), Vector3(9.0 - float(intS) * 1.9, 1.5, 0.8), COL_RED_BRICK)
		_pinnacle(objSite, vc3At.x, vc3At.z, fltH + 7.5, 0.6, 1.0, 1.0, COL_RED_BRICK.darkened(0.3))
	# The turret on the front corner, standing proud of both walls, wider at its head.
	var fltTx: float = -fltW * 0.5 + 2.0
	var fltTz: float = fltZ - 1.0
	_mass(objSite, _round(objSite, fltTx, fltTz, 2.9, 8), 0.0, fltH + 9.0, COL_RED_BRICK.lightened(0.03), CityBuildings.WindowStyle.GOTHIC)
	_cone(objSite, true, Vector3(fltTx, fltH + 8.0, fltTz), 2.9, 3.7, 1.4, 8, COL_RED_BRICK.darkened(0.3))
	_mass(objSite, _round(objSite, fltTx, fltTz, 3.7, 8), fltH + 9.4, fltH + 13.0, COL_RED_BRICK, CityBuildings.WindowStyle.GOTHIC, false)
	_cone(objSite, true, Vector3(fltTx, fltH + 13.0, fltTz), 4.0, 3.2, 1.6, 8, COL_IRON)
	for intI: int in range(8):
		var fltA: float = TAU * (float(intI) + 0.5) / 8.0
		_box(objSite, false, Vector3(fltTx + cos(fltA) * 3.3, fltH + 14.8, fltTz + sin(fltA) * 3.3), Vector3(0.8, 1.0, 0.8), COL_RED_BRICK.darkened(0.2))
	# Iron balconies up the front.
	for intF: int in range(1, floori(fltH / 3.5) - 1):
		var fltY: float = float(intF) * 3.5 + 0.8
		_box(objSite, false, Vector3(6.0, fltY, fltZ + 0.6), Vector3(3.0, 0.15, 1.2), COL_IRON)
		_box(objSite, false, Vector3(6.0, fltY + 0.55, fltZ + 1.15), Vector3(3.0, 0.9, 0.08), COL_VERDIGRIS.darkened(0.4))
	_arch(objSite, 0.5, 2.8, fltZ, 1.3, 0.5, COL_RED_BRICK.darkened(0.4), COL_RED_BRICK.lightened(0.2))
	_way_in(objSite, 0.5, fltZ, 2.2, 2.8)


# ---------------------------------------------------------------- Corporate core

## A tall pale stepped tower with a green copper spire (Jyve's picture 3).
static func _green_spire(objSite: Site) -> void:
	var fltH: float = objSite.fltH
	var fltBase: float = fltH * 0.44
	var fltShaft: float = fltH * 0.74
	_mass(objSite, _rect(objSite, 0.0, 0.0, 46.0, 46.0), 0.0, fltBase * 0.9, COL_PALE_STONE, CityBuildings.WindowStyle.OFFICE)
	_mass(objSite, _rect(objSite, 0.0, 0.0, 40.0, 40.0), fltBase * 0.9, fltBase, COL_PALE_STONE, CityBuildings.WindowStyle.GOTHIC)
	_mass(objSite, _rect(objSite, 0.0, 0.0, 27.0, 27.0), fltBase, fltShaft, COL_PALE_STONE.lightened(0.05), CityBuildings.WindowStyle.OFFICE)
	_mass(objSite, _rect(objSite, 0.0, 0.0, 21.0, 21.0), fltShaft, fltH * 0.84, COL_PALE_STONE.lightened(0.05), CityBuildings.WindowStyle.GOTHIC)
	for vc2S: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
		# Green-capped corner turrets at each step.
		_pinnacle(objSite, vc2S.x * 18.5, vc2S.y * 18.5, fltBase, 3.4, 6.0, 6.0, COL_VERDIGRIS)
		_pinnacle(objSite, vc2S.x * 12.0, vc2S.y * 12.0, fltShaft, 2.6, 7.0, 6.0, COL_PALE_STONE)
		_pinnacle(objSite, vc2S.x * 9.4, vc2S.y * 9.4, fltH * 0.84, 1.8, 6.0, 5.0, COL_VERDIGRIS)
	for fltY: float in [fltBase * 0.9, fltBase, fltShaft]:
		var fltW: float = 47.0 if fltY < fltBase else (41.0 if fltY < fltShaft else 28.0)
		_box(objSite, true, Vector3(0.0, fltY - 0.7, 0.0), Vector3(fltW, 1.2, fltW), COL_PALE_STONE.darkened(0.2))
	# White ribs up the shaft.
	for intI: int in range(6):
		var fltAt: float = (float(intI) / 5.0 - 0.5) * 26.0
		for vc2P: Vector2 in [Vector2(fltAt, 13.6), Vector2(fltAt, -13.6), Vector2(13.6, fltAt), Vector2(-13.6, fltAt)]:
			_box(objSite, true, Vector3(vc2P.x, (fltBase + fltShaft) * 0.5, vc2P.y), Vector3(0.8, fltShaft - fltBase, 0.8), COL_PALE_STONE.lightened(0.2))
	_pyramid(objSite, 0.0, 0.0, 19.0, 19.0, fltH * 0.84, fltH * 0.93, 0.42, COL_VERDIGRIS)
	_mass(objSite, _rect(objSite, 0.0, 0.0, 7.0, 7.0), fltH * 0.93, fltH * 0.96, COL_PALE_STONE, CityBuildings.WindowStyle.GOTHIC, false)
	_pyramid(objSite, 0.0, 0.0, 7.6, 7.6, fltH * 0.96, fltH * 1.03, 0.02, COL_VERDIGRIS)
	_box(objSite, true, Vector3(0.0, fltH * 1.03 + 0.5, 0.0), Vector3(0.9, 1.0, 0.9), COL_BEACON)
	for fltX: float in [-6.0, 0.0, 6.0]:
		_arch(objSite, fltX, 5.0, 23.0, 2.2, 0.8, COL_PALE_STONE.lightened(0.25), COL_PALE_STONE.darkened(0.15))
		_way_in(objSite, fltX, 23.0, 3.6, 5.0)


## Two glass towers joined high up by a lit bridge.
static func _twin_towers(objSite: Site) -> void:
	var fltH: float = objSite.fltH
	var colGlass: Color = Color(0.2, 0.27, 0.36, 0.03)
	for fltSide: float in [-1.0, 1.0]:
		var fltX: float = fltSide * 18.5
		var fltTop: float = fltH if fltSide < 0.0 else fltH * 0.93
		_mass(objSite, _rect(objSite, fltX, 0.0, 19.0, 30.0), 0.0, fltTop * 0.72, colGlass, CityBuildings.WindowStyle.TOWER)
		_mass(objSite, _rect(objSite, fltX, 0.0, 15.0, 24.0), fltTop * 0.72, fltTop, colGlass, CityBuildings.WindowStyle.TOWER)
		_pyramid(objSite, fltX, 0.0, 15.0, 24.0, fltTop, fltTop + 9.0, 0.3, colGlass.lightened(0.1))
		_bar(objSite, true, Vector3(fltX, fltTop + 8.0, 0.0), Vector3(fltX, fltTop + 26.0, 0.0), 0.7, COL_STEEL)
		_box(objSite, true, Vector3(fltX, fltTop + 26.4, 0.0), Vector3(0.9, 0.9, 0.9), COL_BEACON)
		# A line of light up the inner corners.
		for fltZ: float in [-15.1, 15.1]:
			_box(objSite, true, Vector3(fltSide * 9.2, fltTop * 0.36, fltZ), Vector3(0.35, fltTop * 0.7, 0.35), Color(COL_NEON_CYAN, 1.5))
		_way_in(objSite, fltX, 15.0, 5.0, 4.5)
	# The bridge: two lit floors in a frame, on struts from the towers.
	var fltY: float = fltH * 0.52
	_box(objSite, true, Vector3(0.0, fltY + 4.5, 0.0), Vector3(18.4, 7.0, 9.0), Color(0.75, 0.9, 1.0, 0.9))
	for fltLift: float in [0.6, 4.5, 8.4]:
		_box(objSite, true, Vector3(0.0, fltY + fltLift, 0.0), Vector3(18.4, 0.9, 10.0), COL_STEEL)
	for fltZ: float in [-4.6, 4.6]:
		for intI: int in range(7):
			_box(objSite, true, Vector3((float(intI) - 3.0) * 3.0, fltY + 4.5, fltZ), Vector3(0.35, 7.5, 0.35), COL_STEEL)
		for fltSide: float in [-1.0, 1.0]:
			_bar(objSite, true, Vector3(fltSide * 9.0, fltY - 16.0, fltZ), Vector3(0.0, fltY + 0.2, fltZ), 0.8, COL_STEEL)
	objSite.objCol.prism(_rect(objSite, 0.0, 0.0, 18.4, 10.0), Y_SLAB + fltY, Y_SLAB + fltY + 8.8, Color.WHITE, Color.WHITE, false, 0.0)


# ---------------------------------------------------------------- Eixample grid

## A corner house with rippling floors, broken-tile colours and odd chimneys.
static func _mosaic_house(objSite: Site) -> void:
	const INT_POINTS: int = 40
	const FLT_STOREY: float = 3.7
	var intStoreys: int = maxi(4, roundi(objSite.fltH / FLT_STOREY))
	for intF: int in range(intStoreys):
		var fltY: float = float(intF) * FLT_STOREY
		var colFloor: Color = COL_MOSAIC[(intF + CitySettings.hash_ints([objSite.intSeed, 5])) % COL_MOSAIC.size()]
		_mass(objSite, _soft(objSite, 10.6, 0.0, 0.0), fltY, fltY + FLT_STOREY, colFloor, CityBuildings.WindowStyle.OFFICE)
		# Each floor's edge is a wave, turned a little from the one below.
		var pckWave: PackedVector2Array = _soft(objSite, 11.2, 0.55, float(intF) * 1.7, INT_POINTS)
		_loft(objSite, pckWave, pckWave, fltY + FLT_STOREY - 0.45, fltY + FLT_STOREY, COL_LIMESTONE.lightened(0.2), true, true)
		if intF == 0:
			continue
		for intB: int in range(8):
			# Mask-like iron balconies.
			var fltA: float = TAU * (float(intB) + 0.5 * float(intF % 2)) / 8.0
			var vc2At: Vector2 = _soft_at(11.0, fltA)
			_cone(objSite, false, Vector3(vc2At.x, fltY + 0.1, vc2At.y), 0.5, 1.15, 1.0, 8, COL_IRON.lightened(0.12))
	# The roof: a scaly hump like a sleeping dragon's back, with a ridge of coloured tiles.
	var fltTop: float = float(intStoreys) * FLT_STOREY
	_loft(objSite, _soft(objSite, 10.6, 0.0, 0.0), _soft(objSite, 6.0, 0.0, 0.0), fltTop, fltTop + 2.6, COL_MOSAIC[0].darkened(0.2))
	for intI: int in range(12):
		var fltT: float = float(intI) / 11.0
		_cone(objSite, true, Vector3((fltT - 0.5) * 13.0, fltTop + 2.0 + sin(fltT * PI) * 1.4, sin(fltT * TAU) * 1.6), 1.1, 0.5, 1.4, 6,
			COL_MOSAIC[intI % COL_MOSAIC.size()].lightened(0.15))
	for vc2C: Vector2 in [Vector2(-7.0, -5.0), Vector2(6.6, -6.0), Vector2(7.0, 5.4)]:
		_cone(objSite, true, Vector3(vc2C.x, fltTop - 0.2, vc2C.y), 1.0, 0.7, 4.2, 8, COL_LIMESTONE)
		_cone(objSite, true, Vector3(vc2C.x, fltTop + 4.0, vc2C.y), 1.2, 0.0, 1.8, 8, COL_MOSAIC[3])
	# The little tower on the front corner.
	_cone(objSite, true, Vector3(-7.4, fltTop - 0.5, 6.6), 2.0, 1.6, 5.5, 12, COL_MOSAIC[2])
	_cone(objSite, true, Vector3(-7.4, fltTop + 5.0, 6.6), 2.2, 0.2, 4.0, 12, COL_MOSAIC[1])
	_box(objSite, true, Vector3(-7.4, fltTop + 9.4, 6.6), Vector3(0.5, 0.9, 0.5), COL_LAMP)
	for fltX: float in [-4.0, 0.0, 4.0]:
		_arch(objSite, fltX, 2.0, 10.7, 1.2, 0.55, COL_LIMESTONE, COL_LIMESTONE.lightened(0.2))
	_way_in(objSite, 0.0, 10.8, 2.2, 2.4)


## A rounded square (between a circle and a square), rippled by fltWave.
static func _soft(objSite: Site, fltR: float, fltWave: float, fltTurn: float, intPoints: int = 24) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	for intI: int in range(intPoints):
		var fltA: float = TAU * float(intI) / float(intPoints)
		var vc2P: Vector2 = _soft_at(fltR + sin(fltA * 8.0 + fltTurn) * fltWave, fltA)
		pckOut.append(_spot(objSite, vc2P.x, vc2P.y))
	return CityGeom.positive(pckOut)


static func _soft_at(fltR: float, fltA: float) -> Vector2:
	var fltC: float = cos(fltA)
	var fltS: float = sin(fltA)
	return Vector2(fltC, fltS) * (fltR / pow(pow(absf(fltC), 4.0) + pow(absf(fltS), 4.0), 0.25))


## An iron and glass market: a long glowing vault with lower aisles, on brick.
static func _market_hall(objSite: Site) -> void:
	var fltL: float = objSite.fltD - 2.0
	var fltWall: float = 6.5
	var fltR: float = objSite.fltH - fltWall
	_mass(objSite, _rect(objSite, 0.0, 0.0, 35.0, fltL), 0.0, 4.6, COL_RED_BRICK.lightened(0.1), CityBuildings.WindowStyle.SHOP)
	for fltSide: float in [-1.0, 1.0]:
		# Sloping glass over the aisles.
		var fltX: float = fltSide * 17.5
		CityPlaceholders.quad(objSite.objBig, objSite.xfSite, [Vector3(fltX, 4.8, -fltL * 0.5), Vector3(fltX, 4.8, fltL * 0.5),
			Vector3(fltSide * fltR, fltWall + 0.4, fltL * 0.5), Vector3(fltSide * fltR, fltWall + 0.4, -fltL * 0.5)], Vector3(fltSide * 0.3, 1.0, 0.0), COL_WARM_GLASS)
		# And at its ends, just inside the iron beam's.
		for fltWay: float in [-1.0, 1.0]:
			var fltEnd: float = fltWay * (fltL * 0.5 - 0.05)
			CityPlaceholders.quad(objSite.objBig, objSite.xfSite, [Vector3(fltX, 4.5, fltEnd), Vector3(fltSide * fltR, 4.5, fltEnd),
				Vector3(fltSide * fltR, fltWall + 0.4, fltEnd), Vector3(fltX, 4.8, fltEnd)], Vector3(0.0, 0.0, fltWay), COL_WARM_GLASS)
		_box(objSite, true, Vector3(fltSide * fltR, fltWall, 0.0), Vector3(0.6, 0.8, fltL), COL_IRON)
	_mass(objSite, _rect(objSite, 0.0, 0.0, fltR * 2.0, fltL), 4.6, fltWall, COL_IRON, CityBuildings.WindowStyle.NONE)
	_vault(objSite, 0.0, 0.0, fltR, fltL, fltWall, false, 8, COL_WARM_GLASS, COL_IRON)
	for fltWay: float in [-1.0, 1.0]:
		var fltZ: float = fltWay * fltL * 0.5
		_vault_end(objSite, 0.0, fltZ, fltR, fltWall, false, fltWay, COL_WARM_GLASS)
		# Iron fan over the doors.
		for intI: int in range(1, 8):
			var fltA: float = PI * float(intI) / 8.0
			_bar(objSite, true, Vector3(0.0, fltWall, fltZ + fltWay * 0.15), Vector3(cos(fltA) * fltR, fltWall + sin(fltA) * fltR, fltZ + fltWay * 0.15), 0.3, COL_IRON)
		for fltShare: float in [0.4, 0.7]:
			for intS: int in range(8):
				var fltA0: float = PI * float(intS) / 8.0
				var fltA1: float = PI * float(intS + 1) / 8.0
				_bar(objSite, false, Vector3(cos(fltA0), sin(fltA0), 0.0) * fltR * fltShare + Vector3(0.0, fltWall, fltZ + fltWay * 0.15),
					Vector3(cos(fltA1), sin(fltA1), 0.0) * fltR * fltShare + Vector3(0.0, fltWall, fltZ + fltWay * 0.15), 0.2, COL_IRON)
	objSite.objCol.prism(_rect(objSite, 0.0, 0.0, fltR * 1.4, fltL), Y_SLAB + fltWall, Y_SLAB + fltWall + fltR * 0.7, Color.WHITE, Color.WHITE, false, 0.0)
	var fltFront: float = fltL * 0.5
	_box(objSite, true, Vector3(0.0, fltWall - 0.9, fltFront + 0.3), Vector3(16.0, 1.5, 0.4), COL_NEON_AMBER)
	for fltX: float in [-6.0, 0.0, 6.0]:
		_way_in(objSite, fltX, fltFront, 3.6, 3.6)


# ---------------------------------------------------------------- Mixed fringe

## An old picture house: a plain hall behind a tall front with a neon blade and a lit canopy.
static func _cinema(objSite: Site) -> void:
	var fltH: float = objSite.fltH
	var fltZ: float = objSite.fltD * 0.5 - 3.0
	var colWall: Color = Color(0.5, 0.36, 0.3, 0.02)
	_mass(objSite, _rect(objSite, 0.0, -4.0, 26.0, 26.0), 0.0, fltH * 0.8, colWall.darkened(0.35), CityBuildings.WindowStyle.NONE)
	_mass(objSite, _rect(objSite, 0.0, fltZ - 2.5, 26.0, 5.0), 0.0, fltH, colWall, CityBuildings.WindowStyle.NONE)
	_mass(objSite, _rect(objSite, 0.0, fltZ - 2.0, 14.0, 4.6), fltH, fltH + 3.0, colWall, CityBuildings.WindowStyle.NONE)
	_mass(objSite, _rect(objSite, 0.0, fltZ - 2.0, 8.0, 4.8), fltH + 3.0, fltH + 5.0, colWall, CityBuildings.WindowStyle.NONE)
	# Neon ribs either side of the blade sign.
	for intI: int in range(4):
		for fltSide: float in [-1.0, 1.0]:
			var fltX: float = fltSide * (3.2 + float(intI) * 2.4)
			_box(objSite, true, Vector3(fltX, 5.6 + (fltH - 6.6) * 0.5, fltZ + 0.2), Vector3(0.22, fltH - 6.6 - float(intI) * 0.8, 0.2),
				COL_NEON_PINK if intI % 2 == 0 else COL_NEON_CYAN)
	_box(objSite, true, Vector3(0.0, 5.5 + fltH * 0.6, fltZ + 1.2), Vector3(0.7, fltH * 1.2, 2.4), COL_DARK)
	for intI: int in range(6):
		# The letters: lit blocks down both sides of the blade.
		var fltY: float = 7.4 + float(intI) * (fltH * 1.2 - 3.4) / 5.0
		_box(objSite, true, Vector3(0.0, fltY, fltZ + 1.2), Vector3(0.9, 1.6, 1.5), COL_NEON_AMBER)
	_box(objSite, true, Vector3(0.0, 5.5 + fltH * 1.2 + 0.2, fltZ + 1.2), Vector3(0.9, 0.3, 2.7), COL_NEON_PINK)
	_box(objSite, true, Vector3(0.0, 5.5 + fltH * 0.6, fltZ + 2.5), Vector3(0.5, fltH * 1.2, 0.2), COL_NEON_PINK)
	# The canopy, white underneath, with a lit board for the titles.
	_box(objSite, true, Vector3(0.0, 4.6, fltZ + 1.4), Vector3(18.0, 1.3, 2.8), COL_DARK)
	_box(objSite, false, Vector3(0.0, 4.65, fltZ + 2.85), Vector3(17.0, 0.95, 0.12), Color(1.0, 0.95, 0.85, 1.4))
	_box(objSite, false, Vector3(0.0, 3.9, fltZ + 1.4), Vector3(17.4, 0.1, 2.5), COL_LAMP)
	for intI: int in range(9):
		_box(objSite, false, Vector3((float(intI) - 4.0) * 1.8, 4.65, fltZ + 2.93), Vector3(0.9, 0.55, 0.06), COL_DARK)
	for fltX: float in [-9.5, 9.5]:
		_box(objSite, false, Vector3(fltX, 2.0, fltZ + 0.1), Vector3(2.0, 2.8, 0.15), Color(0.9, 0.5, 0.3, 0.8))
	_box(objSite, false, Vector3(0.0, 1.6, fltZ + 0.08), Vector3(11.0, 3.0, 0.14), COL_DARK)


## Two shafts hung with little one-room capsules, each with a round window.
static func _capsule_tower(objSite: Site) -> void:
	const FLT_LEVEL: float = 2.9
	_mass(objSite, _rect(objSite, 0.0, 0.0, 19.0, 17.0), 0.0, 5.0, COL_CONCRETE.darkened(0.3), CityBuildings.WindowStyle.SHOP)
	var intPane: int = 0
	for fltSide: float in [-1.0, 1.0]:
		var vc2C: Vector2 = Vector2(fltSide * 5.0, -fltSide * 2.4)
		var fltTop: float = objSite.fltH if fltSide < 0.0 else objSite.fltH * 0.84
		_mass(objSite, _rect(objSite, vc2C.x, vc2C.y, 4.2, 4.2), 5.0, fltTop, COL_CONCRETE.darkened(0.35), CityBuildings.WindowStyle.NONE)
		objSite.objCol.prism(_rect(objSite, vc2C.x, vc2C.y, 9.6, 9.6), Y_SLAB + 5.4, Y_SLAB + fltTop - 3.0, Color.WHITE, Color.WHITE, false, 0.0)
		for intL: int in range(floori((fltTop - 8.0) / FLT_LEVEL)):
			for intQ: int in range(4):
				var intRoll: int = CitySettings.hash_ints([objSite.intSeed, 7, int(fltSide), intL, intQ])
				if intRoll % 11 == 0:
					continue # A gap where one was taken down.
				var vc2Out: Vector2 = Vector2.RIGHT.rotated(PI * 0.5 * float(intQ))
				var vc2Side: Vector2 = Vector2(-vc2Out.y, vc2Out.x)
				var vc2At: Vector2 = vc2C + vc2Out * 3.4 + vc2Side * (0.9 if intL % 2 == 0 else -0.9)
				var fltY: float = 5.6 + float(intL) * FLT_LEVEL + (0.7 if intQ % 2 == 0 else 0.0) + 1.3
				var colCap: Color = COL_CONCRETE.lightened(0.12) if intRoll % 5 > 0 else Color(0.5, 0.42, 0.34, 0.0)
				var vc3Size: Vector3 = Vector3(2.6, 2.5, 3.0) if intQ % 2 == 0 else Vector3(3.0, 2.5, 2.6)
				_box(objSite, true, Vector3(vc2At.x, fltY, vc2At.y), vc3Size, colCap)
				var vc2Face: Vector2 = vc2At + vc2Out * 1.31
				# The round window: a dark ring and a pane.
				for arrRing: Array in [[1.5, 1.05], [1.05, 1.5]]:
					var vc3Ring: Vector3 = Vector3(0.08, float(arrRing[1]), float(arrRing[0])) if intQ % 2 == 0 else Vector3(float(arrRing[0]), float(arrRing[1]), 0.08)
					_box(objSite, false, Vector3(vc2Face.x, fltY, vc2Face.y), vc3Ring, COL_DARK)
				_pane(objSite, Vector3(vc2Face.x, fltY, vc2Face.y), Vector3(0.14, 1.1, 1.1) if intQ % 2 == 0 else Vector3(1.1, 1.1, 0.14), intPane)
				intPane += 1
		_pyramid(objSite, vc2C.x, vc2C.y, 4.2, 4.2, fltTop, fltTop + 2.5, 0.4, COL_CONCRETE.darkened(0.45))
		_bar(objSite, true, Vector3(vc2C.x, fltTop + 2.4, vc2C.y), Vector3(vc2C.x, fltTop + 9.0, vc2C.y), 0.25, COL_STEEL)
		_box(objSite, true, Vector3(vc2C.x, fltTop + 9.2, vc2C.y), Vector3(0.5, 0.5, 0.5), COL_BEACON)
	_way_in(objSite, 0.0, 8.5, 3.0, 3.0)


# ---------------------------------------------------------------- Open / plaza

## A domed botanical glasshouse with two wings, lit from inside.
static func _glasshouse(objSite: Site) -> void:
	const INT_SIDES: int = 16
	const INT_RINGS: int = 5
	var fltR: float = 12.5
	var fltDrum: float = objSite.fltH - fltR
	_mass(objSite, _round(objSite, 0.0, 0.0, fltR + 0.4, INT_SIDES), 0.0, 1.2, COL_PALE_STONE, CityBuildings.WindowStyle.NONE, false)
	_loft(objSite, _round(objSite, 0.0, 0.0, fltR, INT_SIDES), _round(objSite, 0.0, 0.0, fltR, INT_SIDES), 1.2, fltDrum, COL_GREEN_GLASS, false)
	objSite.objCol.prism(_round(objSite, 0.0, 0.0, fltR + 0.4, INT_SIDES), 0.0, Y_SLAB + fltDrum + fltR * 0.7, Color.WHITE, Color.WHITE, false, 0.0)
	for intK: int in range(INT_RINGS):
		var fltA0: float = PI * 0.5 * float(intK) / float(INT_RINGS)
		var fltA1: float = PI * 0.5 * float(intK + 1) / float(INT_RINGS)
		var fltR1: float = maxf(cos(fltA1) * fltR, 0.6)
		_loft(objSite, _round(objSite, 0.0, 0.0, cos(fltA0) * fltR, INT_SIDES), _round(objSite, 0.0, 0.0, fltR1, INT_SIDES),
			fltDrum + sin(fltA0) * fltR, fltDrum + sin(fltA1) * fltR, COL_GREEN_GLASS, intK == INT_RINGS - 1)
	# White ribs up the drum and over the dome.
	for intI: int in range(INT_SIDES):
		var fltA: float = TAU * float(intI) / float(INT_SIDES)
		var vc3Way: Vector3 = Vector3(cos(fltA), 0.0, sin(fltA))
		var vc3Prev: Vector3 = vc3Way * (fltR + 0.1) + Vector3(0.0, 1.0, 0.0)
		for intK: int in range(INT_RINGS + 1):
			var fltUp: float = PI * 0.5 * float(intK) / float(INT_RINGS)
			var vc3Next: Vector3 = vc3Way * (cos(fltUp) * (fltR + 0.1)) + Vector3(0.0, fltDrum + sin(fltUp) * (fltR + 0.1), 0.0)
			_bar(objSite, true, vc3Prev, vc3Next, 0.28, COL_WHITE)
			vc3Prev = vc3Next
	_cone(objSite, true, Vector3(0.0, objSite.fltH - 0.2, 0.0), 1.6, 1.4, 1.8, 8, COL_GREEN_GLASS)
	_cone(objSite, true, Vector3(0.0, objSite.fltH + 1.6, 0.0), 1.8, 0.0, 2.0, 8, COL_WHITE)
	# The wings.
	for fltSide: float in [-1.0, 1.0]:
		var fltX: float = fltSide * 19.5
		_mass(objSite, _rect(objSite, fltX, 0.0, 16.0, 13.0), 0.0, 3.2, COL_WHITE, CityBuildings.WindowStyle.SHOP)
		objSite.objCol.prism(_rect(objSite, fltX, 0.0, 16.0, 9.0), Y_SLAB + 3.2, Y_SLAB + 8.0, Color.WHITE, Color.WHITE, false, 0.0)
		_vault(objSite, fltX, 0.0, 6.4, 16.0, 3.2, true, 5, COL_GREEN_GLASS, COL_WHITE)
		_vault_end(objSite, fltX + fltSide * 8.0, 0.0, 6.4, 3.2, true, fltSide, COL_GREEN_GLASS)
	# The porch.
	_mass(objSite, _rect(objSite, 0.0, 12.8, 6.0, 4.0), 0.0, 4.4, COL_WHITE, CityBuildings.WindowStyle.NONE)
	_pyramid(objSite, 0.0, 12.8, 6.4, 4.4, 4.4, 6.2, 0.1, COL_VERDIGRIS)
	_way_in(objSite, 0.0, 14.8, 2.6, 3.2)


## A slim tower with a lit ring deck near the top and a red beacon.
static func _observation_tower(objSite: Site) -> void:
	var fltH: float = objSite.fltH
	var fltDeck: float = fltH * 0.82
	_mass(objSite, _round(objSite, 0.0, 0.0, 10.0, 20), 0.0, 5.0, COL_CONCRETE, CityBuildings.WindowStyle.SHOP)
	_cone(objSite, true, Vector3(0.0, 5.0, 0.0), 4.6, 2.2, fltDeck - 5.0, 14, COL_CONCRETE.lightened(0.1))
	objSite.objCol.prism(_round(objSite, 0.0, 0.0, 3.0, 10), Y_SLAB + 5.0, Y_SLAB + fltDeck, Color.WHITE, Color.WHITE, false, 0.0)
	for intI: int in range(3):
		# Fins that spread at the foot.
		var fltA: float = TAU * float(intI) / 3.0 + 0.5
		var vc3Way: Vector3 = Vector3(cos(fltA), 0.0, sin(fltA))
		_bar(objSite, true, vc3Way * 8.6 + Vector3(0.0, 4.8, 0.0), vc3Way * 2.6 + Vector3(0.0, fltDeck * 0.5, 0.0), 0.9, COL_WHITE)
	_cone(objSite, true, Vector3(0.0, fltDeck - 4.0, 0.0), 2.4, 10.0, 4.0, 20, COL_STEEL)
	_cone(objSite, true, Vector3(0.0, fltDeck, 0.0), 10.0, 10.6, 3.4, 20, Color(0.7, 0.9, 1.0, 1.1))
	_cone(objSite, true, Vector3(0.0, fltDeck + 3.4, 0.0), 11.4, 11.4, 0.7, 20, COL_WHITE)
	_cone(objSite, true, Vector3(0.0, fltDeck + 4.1, 0.0), 9.0, 2.0, 4.0, 20, COL_STEEL)
	objSite.objCol.prism(_round(objSite, 0.0, 0.0, 10.6, 14), Y_SLAB + fltDeck, Y_SLAB + fltDeck + 4.1, Color.WHITE, Color.WHITE, false, 0.0)
	_cone(objSite, true, Vector3(0.0, fltDeck - 0.4, 0.0), 10.4, 10.4, 0.35, 20, COL_NEON_CYAN)
	_cone(objSite, true, Vector3(0.0, fltDeck + 8.0, 0.0), 1.1, 0.25, fltH * 0.18 + 6.0, 8, COL_WHITE)
	_box(objSite, true, Vector3(0.0, fltDeck + 14.8 + fltH * 0.18, 0.0), Vector3(1.4, 1.4, 1.4), COL_BEACON)
	_way_in(objSite, 0.0, 9.8, 3.0, 3.0)


# ---------------------------------------------------------------- Waterfront

## A red and white lighthouse with its keeper's house.
static func _lighthouse(objSite: Site) -> void:
	const INT_BANDS: int = 6
	var fltShaft: float = objSite.fltH - 6.0
	var fltZ: float = -4.0
	for intI: int in range(INT_BANDS):
		var fltT0: float = float(intI) / float(INT_BANDS)
		var fltT1: float = float(intI + 1) / float(INT_BANDS)
		var fltR0: float = lerpf(4.2, 2.4, fltT0)
		_cone(objSite, true, Vector3(0.0, fltT0 * fltShaft, fltZ), fltR0, lerpf(4.2, 2.4, fltT1), fltShaft / float(INT_BANDS), 16,
			COL_WHITE if intI % 2 == 0 else Color(0.66, 0.08, 0.06, 0.03))
		_pane(objSite, Vector3(0.0, (fltT0 + 0.08) * fltShaft + 1.4, fltZ + fltR0 - 0.1), Vector3(0.8, 1.3, 0.5), intI)
	objSite.objCol.prism(_round(objSite, 0.0, fltZ, 3.6, 12), Y_SLAB, Y_SLAB + fltShaft, Color.WHITE, Color.WHITE, false, 0.0)
	_cone(objSite, true, Vector3(0.0, fltShaft, fltZ), 3.4, 3.4, 0.4, 16, COL_IRON)
	for intI: int in range(12):
		var fltA: float = TAU * float(intI) / 12.0
		var vc3At: Vector3 = Vector3(cos(fltA) * 3.2, fltShaft + 0.9, fltZ + sin(fltA) * 3.2)
		_box(objSite, false, vc3At, Vector3(0.1, 1.1, 0.1), COL_IRON)
	_cone(objSite, false, Vector3(0.0, fltShaft + 1.4, fltZ), 3.25, 3.25, 0.1, 16, COL_IRON)
	_cone(objSite, true, Vector3(0.0, fltShaft + 0.4, fltZ), 1.7, 1.7, 3.0, 10, Color(1.0, 0.95, 0.75, 5.0))
	_cone(objSite, true, Vector3(0.0, fltShaft + 3.4, fltZ), 2.3, 0.3, 2.2, 12, Color(0.66, 0.08, 0.06, 0.03))
	_mass(objSite, _rect(objSite, 3.0, 5.4, 8.4, 6.6), 0.0, 3.4, COL_WHITE, CityBuildings.WindowStyle.NONE)
	_pyramid(objSite, 3.0, 5.4, 9.2, 7.4, 3.4, 6.0, 0.15, Color(0.4, 0.12, 0.1, 0.0))
	for fltX: float in [0.6, 5.4]:
		_pane(objSite, Vector3(fltX, 1.8, 8.72), Vector3(1.2, 1.2, 0.12), 20 + int(fltX))
	_way_in(objSite, 3.0, 8.7, 1.2, 2.2)


## An old ocean liner hauled up on the quay and turned into a hotel: its side to the street.
static func _liner_hotel(objSite: Site) -> void:
	var fltDeck: float = 10.0
	var colHull: Color = Color(0.07, 0.08, 0.12, 0.0)
	_loft(objSite, _hull(objSite, 38.0, 5.5), _hull(objSite, 40.0, 7.4), 0.3, 3.0, Color(0.42, 0.08, 0.06, 0.0), false)
	_loft(objSite, _hull(objSite, 40.0, 7.4), _hull(objSite, 45.0, 10.2), 3.0, fltDeck, colHull)
	_loft(objSite, _hull(objSite, 45.0, 10.2), _hull(objSite, 45.4, 10.35), fltDeck, fltDeck + 1.0, COL_WHITE)
	objSite.objCol.prism(_hull(objSite, 43.0, 9.6), 0.0, Y_SLAB + fltDeck + 1.0, Color.WHITE, Color.WHITE, false, 0.0)
	# Portholes along both sides.
	for intRow: int in range(2):
		for intI: int in range(20):
			var fltX: float = (float(intI) - 9.5) * 3.0
			var fltY: float = 5.4 + float(intRow) * 2.6
			var fltOut: float = lerpf(7.4, 10.2, (fltY - 3.0) / (fltDeck - 3.0)) * _beam(fltX, lerpf(40.0, 45.0, (fltY - 3.0) / (fltDeck - 3.0)))
			for fltSide: float in [-1.0, 1.0]:
				_pane(objSite, Vector3(fltX, fltY, fltSide * fltOut), Vector3(0.8, 0.8, 0.35), intRow * 40 + intI * 2 + (1 if fltSide > 0.0 else 0))
	# White decks stepping up, with the bridge at the bow end.
	var arrDecks: Array[Vector3] = [Vector3(-1.0, 62.0, 16.0), Vector3(0.0, 54.0, 14.4), Vector3(1.5, 44.0, 12.6)]
	for intI: int in range(arrDecks.size()):
		var vc3Deck: Vector3 = arrDecks[intI]
		var fltY: float = fltDeck + 1.0 + float(intI) * 3.4
		_mass(objSite, _rect(objSite, vc3Deck.x, 0.0, vc3Deck.y, vc3Deck.z), fltY, fltY + 3.2, COL_WHITE, CityBuildings.WindowStyle.OFFICE)
		_box(objSite, true, Vector3(vc3Deck.x, fltY + 3.3, 0.0), Vector3(vc3Deck.y + 1.6, 0.25, vc3Deck.z + 1.6), COL_WHITE.darkened(0.1))
	var fltTop: float = fltDeck + 1.0 + 3.0 * 3.4
	_mass(objSite, _rect(objSite, 19.0, 0.0, 7.0, 18.0), fltTop - 0.1, fltTop + 3.0, COL_WHITE, CityBuildings.WindowStyle.TOWER)
	# Three raked funnels.
	for fltX: float in [-13.0, -2.0, 9.0]:
		for arrBand: Array in [[0.0, 6.0, Color(0.62, 0.1, 0.07, 0.04)], [6.0, 8.0, COL_DARK]]:
			var fltY0: float = float(arrBand[0])
			var fltY1: float = float(arrBand[1])
			_loft(objSite, _round(objSite, fltX - fltY0 * 0.18, 0.0, 2.6, 14), _round(objSite, fltX - fltY1 * 0.18, 0.0, 2.6, 14), fltTop + fltY0, fltTop + fltY1, arrBand[2])
	# Masts, and strings of lights from end to end.
	var vc3Prev: Vector3 = Vector3(-44.0, fltDeck + 1.5, 0.0)
	for vc3Mast: Vector3 in [Vector3(-26.0, fltTop + 11.0, 0.0), Vector3(29.0, fltTop + 13.0, 0.0), Vector3(44.0, fltDeck + 1.5, 0.0)]:
		if vc3Mast.y > fltTop:
			_bar(objSite, true, Vector3(vc3Mast.x, fltDeck, 0.0), vc3Mast, 0.4, COL_STEEL)
		for intI: int in range(1, 16):
			var fltT: float = float(intI) / 16.0
			_box(objSite, true, vc3Prev.lerp(vc3Mast, fltT) - Vector3(0.0, sin(fltT * PI) * 1.6, 0.0), Vector3(0.28, 0.28, 0.28), COL_LAMP)
		vc3Prev = vc3Mast
	_box(objSite, true, Vector3(-2.0, fltTop + 1.6, 7.0), Vector3(20.0, 2.4, 0.4), COL_NEON_CYAN)
	# The way in: a stair up the side to a door in the hull, and the cradle it rests on.
	for intI: int in range(9):
		_box(objSite, false, Vector3(-9.0 + float(intI) * 0.9, 0.2 + float(intI) * 0.4, 9.9), Vector3(0.9, 0.4, 2.0), COL_STEEL)
	_way_in(objSite, 0.0, 11.0, 2.4, 3.4)
	_mass(objSite, _rect(objSite, 0.0, 9.6, 5.0, 2.8), 0.0, 4.4, COL_WHITE, CityBuildings.WindowStyle.NONE)
	for intI: int in range(9):
		_box(objSite, true, Vector3((float(intI) - 4.0) * 8.0, 0.9, 0.0), Vector3(1.2, 1.8, 14.5), COL_CONCRETE.darkened(0.3))


## A ship's outline fltHalf long each way and fltBeam wide each way: a pointed bow (+x) and a round stern.
static func _hull(objSite: Site, fltHalf: float, fltBeam: float) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	for fltSide: float in [1.0, -1.0]:
		for intI: int in range(13):
			var fltT: float = float(intI) / 12.0 if fltSide > 0.0 else 1.0 - float(intI) / 12.0
			var fltX: float = lerpf(-fltHalf, fltHalf, fltT)
			# The very ends once each.
			if fltSide < 0.0 and (intI == 0 or intI == 12):
				continue
			pckOut.append(_spot(objSite, fltX, fltSide * fltBeam * _beam(fltX, fltHalf)))
	return CityGeom.positive(pckOut)


## How wide the hull is at fltX, as a share of its full beam.
static func _beam(fltX: float, fltHalf: float) -> float:
	var fltT: float = clampf(fltX / fltHalf, -1.0, 1.0)
	if fltT < 0.0:
		return pow(1.0 - pow(-fltT, 5.0), 0.5)
	return 1.0 - pow(fltT, 2.6)


# ---------------------------------------------------------------- Industrial area

## Two iron gasholder frames, one with its drum half up.
static func _gasholders(objSite: Site) -> void:
	const INT_POSTS: int = 14
	const INT_TIERS: int = 4
	for fltSide: float in [-1.0, 1.0]:
		var fltX: float = fltSide * 21.0
		var fltR: float = 19.0
		var fltH: float = objSite.fltH if fltSide < 0.0 else objSite.fltH * 0.8
		var fltFill: float = fltH * lerpf(0.2, 0.7, objSite.roll(10 + int(fltSide)))
		_mass(objSite, _round(objSite, fltX, 0.0, fltR - 1.6, 24), 0.0, fltFill, COL_STEEL.darkened(0.25), CityBuildings.WindowStyle.NONE)
		_cone(objSite, true, Vector3(fltX, fltFill, 0.0), fltR - 1.6, 2.0, 2.4, 24, COL_STEEL.darkened(0.15))
		_cone(objSite, true, Vector3(fltX, fltFill - 0.6, 0.0), fltR - 1.4, fltR - 1.4, 0.4, 24, Color(1.0, 0.45, 0.12, 1.2))
		for intI: int in range(INT_POSTS):
			var fltA: float = TAU * float(intI) / float(INT_POSTS)
			var fltB: float = TAU * float(intI + 1) / float(INT_POSTS)
			var vc3A: Vector3 = Vector3(fltX + cos(fltA) * fltR, 0.0, sin(fltA) * fltR)
			var vc3B: Vector3 = Vector3(fltX + cos(fltB) * fltR, 0.0, sin(fltB) * fltR)
			_bar(objSite, true, vc3A, vc3A + Vector3(0.0, fltH, 0.0), 0.7, COL_IRON.lightened(0.08))
			objSite.objCol.prism(_rect(objSite, vc3A.x, vc3A.z, 0.8, 0.8), 0.0, Y_SLAB + fltH, Color.WHITE, Color.WHITE, false, 0.0)
			if intI % 2 == 0:
				_box(objSite, true, vc3A + Vector3(0.0, fltH + 0.5, 0.0), Vector3(0.5, 0.5, 0.5), COL_BEACON)
			for intT: int in range(1, INT_TIERS + 1):
				var vc3Up: Vector3 = Vector3(0.0, fltH * float(intT) / float(INT_TIERS), 0.0)
				var vc3Down: Vector3 = Vector3(0.0, fltH * float(intT - 1) / float(INT_TIERS), 0.0)
				_bar(objSite, true, vc3A + vc3Up, vc3B + vc3Up, 0.45, COL_IRON.lightened(0.08))
				_bar(objSite, true, vc3A + vc3Down, vc3B + vc3Up, 0.16, COL_IRON.lightened(0.05))
				_bar(objSite, true, vc3B + vc3Down, vc3A + vc3Up, 0.16, COL_IRON.lightened(0.05))
	_mass(objSite, _rect(objSite, 0.0, 17.0, 9.0, 7.0), 0.0, 4.5, COL_RED_BRICK.darkened(0.2), CityBuildings.WindowStyle.WAREHOUSE)
	_way_in(objSite, 0.0, 20.5, 2.0, 2.6)


## A brick power station with a tall pale chimney at each corner.
static func _power_station(objSite: Site) -> void:
	var fltH: float = objSite.fltH
	var colBrick: Color = Color(0.36, 0.2, 0.14, 0.02)
	_mass(objSite, _rect(objSite, 0.0, 0.0, 52.0, 40.0), 0.0, fltH, colBrick, CityBuildings.WindowStyle.NONE)
	_mass(objSite, _rect(objSite, 0.0, 0.0, 80.0, 30.0), 0.0, fltH * 0.55, colBrick.darkened(0.12), CityBuildings.WindowStyle.WAREHOUSE)
	_mass(objSite, _rect(objSite, 0.0, 0.0, 44.0, 32.0), fltH, fltH + 5.0, colBrick.darkened(0.1), CityBuildings.WindowStyle.NONE)
	# Tall lit slots up the front and back.
	for intI: int in range(9):
		var fltX: float = (float(intI) - 4.0) * 5.0
		for fltZ: float in [20.0, -20.0]:
			_box(objSite, true, Vector3(fltX, fltH * 0.52, fltZ), Vector3(1.6, fltH * 0.72, 0.3), Color(1.0, 0.6, 0.25, 0.7 if (intI + objSite.intSeed) % 3 > 0 else 0.1))
			_box(objSite, true, Vector3(fltX + 2.5, fltH * 0.5, fltZ), Vector3(0.9, fltH, 0.8), colBrick.lightened(0.05))
	for vc2S: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
		var fltX: float = vc2S.x * 34.0
		var fltZ: float = vc2S.y * 17.0
		# A stepped brick tower, then the chimney.
		_mass(objSite, _rect(objSite, fltX, fltZ, 15.0, 15.0), 0.0, fltH * 0.9, colBrick, CityBuildings.WindowStyle.NONE)
		_mass(objSite, _rect(objSite, fltX, fltZ, 12.0, 12.0), fltH * 0.9, fltH * 1.05, colBrick.lightened(0.04), CityBuildings.WindowStyle.NONE)
		_mass(objSite, _rect(objSite, fltX, fltZ, 10.0, 10.0), fltH * 1.05, fltH * 1.13, COL_PALE_STONE.darkened(0.1), CityBuildings.WindowStyle.NONE)
		_cone(objSite, true, Vector3(fltX, fltH * 1.13, fltZ), 4.3, 3.3, fltH * 1.05, 16, COL_PALE_STONE)
		objSite.objCol.prism(_round(objSite, fltX, fltZ, 3.8, 8), Y_SLAB + fltH * 1.13, Y_SLAB + fltH * 2.18, Color.WHITE, Color.WHITE, false, 0.0)
		_cone(objSite, true, Vector3(fltX, fltH * 2.1, fltZ), 3.8, 3.8, 1.2, 16, COL_PALE_STONE.darkened(0.2))
		for intI: int in range(4):
			var fltA: float = TAU * float(intI) / 4.0
			_box(objSite, true, Vector3(fltX + cos(fltA) * 3.9, fltH * 2.1 + 1.6, fltZ + sin(fltA) * 3.9), Vector3(0.7, 0.7, 0.7), COL_BEACON)
	_box(objSite, true, Vector3(0.0, 3.0, 20.1), Vector3(9.0, 6.0, 0.4), COL_DARK)
	_box(objSite, false, Vector3(0.0, 6.6, 20.6), Vector3(9.6, 0.4, 1.4), COL_LAMP)
