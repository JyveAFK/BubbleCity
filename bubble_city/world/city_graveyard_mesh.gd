class_name CityGraveyardMesh
extends RefCounted
## Builds what stands in a graveyard (CityGraveyard says where), on a worker thread: the wall, gates, tombs, chapel and
## mausoleum as parts of CityLandmarkAreaMesh, in its frame (x along the front, y up from the pavement, z out of the front);
## the headstones, railings, lanterns and mist as things of the streets (StreetKinds, drawn close by; furnish()); and
## the bare trees in the cell's MultiMeshes (trees()).

const COL_STONES: Array[Color] = [Color(0.36, 0.355, 0.335, 0.0), Color(0.29, 0.29, 0.295, 0.0), Color(0.42, 0.395, 0.345, 0.0)]
const COL_DARK_STONE: Color = Color(0.13, 0.13, 0.14, 0.0)
const COL_SLATE: Color = Color(0.085, 0.09, 0.105, 0.0)
const COL_GRAVEL: Color = Color(0.27, 0.255, 0.23, 0.0)
const COL_IRON: Color = Color(0.035, 0.035, 0.042, 0.0)
const COL_DOOR: Color = Color(0.035, 0.05, 0.045, 0.0)
const COL_BONE: Color = Color(0.62, 0.59, 0.5, 0.0)
## The Undead's pale light, and candles in the chapel.
const COL_GHOST: Color = Color(0.55, 0.92, 0.75, 2.6)
const COL_CANDLE: Color = Color(1.0, 0.62, 0.28, 1.3)

## The gravel lies this high over the pavement: the lawn is 5 cm up.
const FLT_GRAVEL: float = 0.09
## The stone part of the wall, its railings on top, and how high it is solid, metres.
const FLT_STONE: float = 0.9
const FLT_SOLID: float = 2.5
## Headstones: from one to the next in a row, from row to row, and how often a place has one, metres.
const FLT_GRAVE_STEP: float = 3.0
const FLT_ROW_STEP: float = 5.4
const FLT_GRAVES: float = 0.8
## Room left clear beside paths and buildings, and inside the wall, metres.
const FLT_CLEAR: float = 1.0
const FLT_EDGE: float = 3.0
## Lanterns along a path: one about every so many metres, on alternate sides.
const FLT_LANTERN_STEP: float = 17.0
## A bare tree about every so many metres each way, how often, and mist the same.
const FLT_TREE_STEP: float = 21.0
const FLT_TREES: float = 0.5
const FLT_MIST_STEP: float = 14.0
const FLT_MIST: float = 0.6


# ---------------------------------------------------------------- buildings and wall

static func _box(objSite: CityLandmarkMesh.Site, bolBig: bool, vc3At: Vector3, vc3Size: Vector3, colIn: Color) -> void:
	CityLandmarkMesh._box(objSite, bolBig, vc3At, vc3Size, colIn)


## A box you can't go through, its foot at vc3Foot.
static func _block(objSite: CityLandmarkMesh.Site, vc3Foot: Vector3, vc3Size: Vector3, colIn: Color) -> void:
	_box(objSite, true, vc3Foot + Vector3(0.0, vc3Size.y * 0.5, 0.0), vc3Size, colIn)
	CityLandmarkAreaMesh._solid(objSite, CityLandmarkMesh._rect(objSite, vc3Foot.x, vc3Foot.z, vc3Size.x, vc3Size.z), vc3Foot.y, vc3Foot.y + vc3Size.y)


## A pitched roof whose gables face front and back, over fltW along the front and from fltZ0 to fltZ1.
static func _gable(objSite: CityLandmarkMesh.Site, fltW: float, fltZ0: float, fltZ1: float, fltY: float, fltRise: float, colRoof: Color, colWall: Color) -> void:
	var fltFoot: float = CityLandmarkMesh.Y_SLAB + fltY
	var fltHw: float = fltW * 0.5
	for fltSide: float in [-1.0, 1.0]:
		CityPlaceholders.quad(objSite.objBig, objSite.xfSite, [Vector3(fltSide * fltHw, fltFoot, fltZ0), Vector3(fltSide * fltHw, fltFoot, fltZ1),
			Vector3(0.0, fltFoot + fltRise, fltZ1), Vector3(0.0, fltFoot + fltRise, fltZ0)], Vector3(fltSide * fltRise, fltHw, 0.0), colRoof)
	for arrEnd: Array in [[fltZ1, Vector3.BACK], [fltZ0, Vector3.FORWARD]]:
		CityPlaceholders.tri(objSite.objBig, objSite.xfSite, Vector3(-fltHw, fltFoot, arrEnd[0]), Vector3(fltHw, fltFoot, arrEnd[0]),
			Vector3(0.0, fltFoot + fltRise, arrEnd[0]), arrEnd[1], colWall)
	# The eaves, seen from below.
	CityPlaceholders.quad(objSite.objBig, objSite.xfSite, [Vector3(-fltHw, fltFoot, fltZ0), Vector3(fltHw, fltFoot, fltZ0),
		Vector3(fltHw, fltFoot, fltZ1), Vector3(-fltHw, fltFoot, fltZ1)], Vector3.DOWN, colWall)


## A light of the Undead's: it wavers like the ones in their houses.
static func _ghost_box(objSite: CityLandmarkMesh.Site, vc3At: Vector3, vc3Size: Vector3, fltGlow: float = 1.0) -> void:
	objSite.objFine.set_people(CityPeople.Kind.UNDEAD, false, objSite.roll(90))
	_box(objSite, false, vc3At, vc3Size, Color(COL_GHOST, COL_GHOST.a * fltGlow))
	objSite.objFine.set_people(CityPeople.Kind.HUMAN)


## Doors of dark metal, light showing between them, in a stone frame.
static func _doors(objSite: CityLandmarkMesh.Site, fltY: float, fltZ: float, fltW: float, fltH: float, colStone: Color) -> void:
	for fltSide: float in [-1.0, 1.0]:
		_box(objSite, false, Vector3(fltSide * (fltW * 0.25 + 0.03), fltY + fltH * 0.5, fltZ + 0.05), Vector3(fltW * 0.5 - 0.06, fltH, 0.12), COL_DOOR)
		_box(objSite, false, Vector3(fltSide * (fltW * 0.5 + 0.12), fltY + fltH * 0.5, fltZ + 0.1), Vector3(0.24, fltH, 0.24), colStone)
	_ghost_box(objSite, Vector3(0.0, fltY + fltH * 0.5, fltZ + 0.03), Vector3(0.12, fltH, 0.1))
	_box(objSite, false, Vector3(0.0, fltY + fltH + 0.15, fltZ + 0.12), Vector3(fltW + 0.7, 0.3, 0.3), colStone)


static func path(objLot: CityCellData.Lot, objSlabs: CityMeshBuilder) -> void:
	objSlabs.flat(objLot.pckPolygon, CityLandmarkMesh.Y_SLAB + FLT_GRAVEL, COL_GRAVEL, CityBlockout.VC2_UV_DRY)


## The low stone wall, with a pillar at one end; furnish() puts the railings on it.
static func wall(objSite: CityLandmarkMesh.Site) -> void:
	var colStone: Color = COL_STONES[1]
	_box(objSite, true, Vector3(0.0, FLT_STONE * 0.5, 0.0), Vector3(objSite.fltW, FLT_STONE, objSite.fltD), colStone)
	_box(objSite, true, Vector3(0.0, FLT_STONE + 0.04, 0.0), Vector3(objSite.fltW, 0.08, objSite.fltD + 0.14), colStone * 0.8)
	CityLandmarkAreaMesh._solid(objSite, CityLandmarkMesh._rect(objSite, 0.0, 0.0, objSite.fltW, objSite.fltD), 0.0, FLT_SOLID)
	for fltSide: float in [-1.0, 1.0]:
		var fltX: float = fltSide * (objSite.fltW * 0.5 - 0.05)
		_box(objSite, true, Vector3(fltX, 1.35, 0.0), Vector3(0.6, 2.7, 0.6), colStone.lightened(0.05))
		CityLandmarkMesh._pyramid(objSite, fltX, 0.0, 0.76, 0.76, 2.7, 3.05, 0.1, colStone * 0.8)


## Two stone piers with lanterns, an iron arch over the way in, and its leaves standing open.
static func gate(objSite: CityLandmarkMesh.Site) -> void:
	var colStone: Color = COL_STONES[0]
	var fltHalf: float = CityGraveyard.FLT_OPENING * 0.5
	for fltSide: float in [-1.0, 1.0]:
		var fltX: float = fltSide * (fltHalf + 0.6)
		_block(objSite, Vector3(fltX, 0.0, 0.0), Vector3(1.2, 3.7, 1.2), colStone)
		_box(objSite, true, Vector3(fltX, 3.78, 0.0), Vector3(1.45, 0.18, 1.45), colStone * 0.8)
		_box(objSite, true, Vector3(fltX, 0.2, 0.0), Vector3(1.4, 0.4, 1.4), colStone * 0.8)
		_ghost_box(objSite, Vector3(fltX, 4.2, 0.0), Vector3(0.42, 0.66, 0.42))
		for vc2Post: Vector2 in [Vector2(-0.26, -0.26), Vector2(0.26, -0.26), Vector2(0.26, 0.26), Vector2(-0.26, 0.26)]:
			_box(objSite, false, Vector3(fltX + vc2Post.x, 4.2, vc2Post.y), Vector3(0.06, 0.7, 0.06), COL_IRON)
		CityLandmarkMesh._pyramid(objSite, fltX, 0.0, 0.8, 0.8, 4.55, 5.2, 0.03, COL_IRON)
		# The rest of the wall up to the pier.
		var fltFrom: float = fltHalf + 1.2
		var fltWing: float = objSite.fltW * 0.5 - fltFrom
		_block(objSite, Vector3(fltSide * (fltFrom + fltWing * 0.5), 0.0, 0.0), Vector3(fltWing, 2.3, CityGraveyard.FLT_WALL), colStone)
		_box(objSite, true, Vector3(fltSide * (fltFrom + fltWing * 0.5), 2.36, 0.0), Vector3(fltWing, 0.12, 0.7), colStone * 0.8)
		# The leaf, turned in against the way through.
		var fltLeaf: float = fltSide * (fltHalf + 0.06)
		for fltY: float in [0.35, 1.5, 2.5]:
			_box(objSite, false, Vector3(fltLeaf, fltY, -1.35), Vector3(0.06, 0.07, 1.4), COL_IRON)
		for intI: int in range(6):
			_box(objSite, false, Vector3(fltLeaf, 1.45 + 0.05 * float(intI), -0.75 - 0.24 * float(intI)), Vector3(0.04, 2.6 + 0.1 * float(intI), 0.04), COL_IRON)
	# The arch, in seven pieces, with points along it.
	var arrArch: Array[Vector3] = []
	for intI: int in range(8):
		var fltA: float = PI * float(intI) / 7.0
		arrArch.append(Vector3(-cos(fltA) * fltHalf, 3.4 + sin(fltA) * 1.35, 0.0))
	for intI: int in range(7):
		CityLandmarkMesh._bar(objSite, false, arrArch[intI], arrArch[intI + 1], 0.09, COL_IRON, CityMeshBuilder.Part.PLAIN)
		CityLandmarkMesh._bar(objSite, false, arrArch[intI] - Vector3(0.0, 0.45, 0.0), arrArch[intI + 1] - Vector3(0.0, 0.45, 0.0), 0.06, COL_IRON, CityMeshBuilder.Part.PLAIN)
		if intI > 0:
			_box(objSite, false, arrArch[intI] + Vector3(0.0, 0.02, 0.0), Vector3(0.05, 0.95, 0.05), COL_IRON)


## A family's stone house: with a pitched roof, a small temple front, or a stepped top.
static func tomb(objSite: CityLandmarkMesh.Site) -> void:
	var colStone: Color = COL_STONES[CitySettings.hash_ints([objSite.intSeed, 10]) % COL_STONES.size()]
	var intLook: int = CitySettings.hash_ints([objSite.intSeed, 11]) % 3
	var fltW: float = objSite.fltW
	var fltD: float = objSite.fltD
	var fltFront: float = fltD * 0.5 - 1.3
	var fltH: float = lerpf(2.9, 3.5, objSite.roll(12))
	_block(objSite, Vector3(0.0, 0.0, 0.0), Vector3(fltW, 0.3, fltD), colStone * 0.8)
	_block(objSite, Vector3(0.0, 0.3, (fltFront - fltD * 0.5 + 0.3) * 0.5), Vector3(fltW - 0.7, fltH, fltFront + fltD * 0.5 - 0.3), colStone)
	_doors(objSite, 0.3, fltFront, 1.5, 2.2, colStone.lightened(0.08))
	var fltTop: float = 0.3 + fltH
	_box(objSite, true, Vector3(0.0, fltTop + 0.1, -0.35), Vector3(fltW - 0.35, 0.2, fltD - 1.3), colStone * 0.8)
	match intLook:
		0:
			_gable(objSite, fltW - 0.3, -fltD * 0.5 + 0.1, fltFront + 0.25, fltTop + 0.2, 1.7, COL_SLATE, colStone)
			_box(objSite, false, Vector3(0.0, fltTop + 2.4, fltFront + 0.1), Vector3(0.12, 1.1, 0.12), colStone.lightened(0.1))
			_box(objSite, false, Vector3(0.0, fltTop + 2.55, fltFront + 0.1), Vector3(0.6, 0.12, 0.119), colStone.lightened(0.1))
		1:
			for fltX: float in [-1.0, 1.0]:
				CityLandmarkMesh._cone(objSite, true, Vector3(fltX * (fltW * 0.5 - 0.45), 0.3, fltD * 0.5 - 0.35), 0.22, 0.18, fltH, 8, colStone.lightened(0.06))
			_gable(objSite, fltW, -fltD * 0.5 + 0.1, fltD * 0.5, fltTop + 0.2, 1.15, colStone * 0.7, colStone)
			_box(objSite, true, Vector3(0.0, fltTop + 0.09, fltD * 0.5 - 0.62), Vector3(fltW - 0.02, 0.22, 1.2), colStone * 0.8)
		_:
			for intI: int in range(3):
				var fltIn: float = 0.9 + 0.95 * float(intI)
				_box(objSite, true, Vector3(0.0, fltTop + 0.4 + 0.42 * float(intI), -0.4), Vector3(fltW - fltIn, 0.44, fltD - 1.3 - fltIn), colStone * (0.95 - 0.07 * float(intI)))
			CityLandmarkMesh._pyramid(objSite, 0.0, -0.4, 0.8, 0.8, fltTop + 1.4, fltTop + 2.7, 0.12, colStone * 0.8)
	_ghost_box(objSite, Vector3((0.5 if objSite.roll(13) < 0.5 else -0.5) * (fltW - 1.4), 2.0, fltFront + 0.16), Vector3(0.2, 0.3, 0.2), 0.8)


## A small stone chapel with a tower over its door and candlelight in its windows.
static func chapel(objSite: CityLandmarkMesh.Site) -> void:
	var colStone: Color = COL_STONES[1]
	var fltFront: float = objSite.fltD * 0.5 - 1.0
	var fltNave: float = fltFront - 3.6
	var fltBack: float = -objSite.fltD * 0.5 + 0.6
	_block(objSite, Vector3(0.0, 0.0, (fltNave + fltBack) * 0.5), Vector3(8.4, 5.4, fltNave - fltBack), colStone)
	_gable(objSite, 9.2, fltBack - 0.3, fltNave + 0.1, 5.4, 5.6, COL_SLATE, colStone)
	_block(objSite, Vector3(0.0, 0.0, fltFront - 2.2), Vector3(4.4, 11.5, 4.4), colStone.lightened(0.04))
	_box(objSite, true, Vector3(0.0, 11.6, fltFront - 2.2), Vector3(4.8, 0.3, 4.8), colStone * 0.8)
	CityLandmarkMesh._pyramid(objSite, 0.0, fltFront - 2.2, 4.2, 4.2, 11.75, 19.0, 0.01, COL_SLATE)
	for vc2Corner: Vector2 in [Vector2(-2.1, -4.3), Vector2(2.1, -4.3), Vector2(2.1, -0.1), Vector2(-2.1, -0.1)]:
		CityLandmarkMesh._pinnacle(objSite, vc2Corner.x, fltFront + vc2Corner.y, 11.7, 0.5, 1.0, 1.5, colStone)
	_doors(objSite, 0.0, fltFront, 1.9, 2.7, colStone.lightened(0.1))
	CityLandmarkMesh._arch(objSite, 0.0, 2.9, fltFront, 1.1, 0.35, colStone.lightened(0.1), colStone * 0.8)
	# Tall windows between buttresses, down both sides, and the bell's openings.
	for intI: int in range(3):
		var fltZ: float = lerpf(fltBack + 1.8, fltNave - 1.8, float(intI) / 2.0)
		for fltSide: float in [-1.0, 1.0]:
			_box(objSite, false, Vector3(fltSide * 4.22, 2.9, fltZ), Vector3(0.08, 2.4, 0.9), COL_CANDLE)
			_box(objSite, false, Vector3(fltSide * 4.24, 4.25, fltZ), Vector3(0.08, 0.3, 0.5), COL_CANDLE)
			_box(objSite, false, Vector3(fltSide * 4.27, 2.9, fltZ), Vector3(0.08, 2.4, 0.08), COL_IRON)
			if intI < 2:
				_box(objSite, true, Vector3(fltSide * 4.45, 2.2, fltZ + (fltNave - fltBack - 3.6) * 0.25), Vector3(0.6, 4.4, 0.6), colStone * 0.85)
	for arrOpen: Array in [[Vector3(0.0, 9.3, fltFront + 0.02), Vector3(1.1, 2.2, 0.08)], [Vector3(2.22, 9.3, fltFront - 2.2), Vector3(0.08, 2.2, 1.1)],
			[Vector3(-2.22, 9.3, fltFront - 2.2), Vector3(0.08, 2.2, 1.1)]]:
		_box(objSite, false, arrOpen[0], arrOpen[1], CityLandmarkMesh.COL_DARK)
	objSite.objFine.dial(objSite.xfSite * Vector3(0.0, CityLandmarkMesh.Y_SLAB + 6.2, fltFront + 0.06), objSite.xfSite.basis.z, 0.85, 12, COL_CANDLE)
	for intI: int in range(3):
		CityLandmarkMesh._box_turned(objSite, false, Basis(Vector3.BACK, PI * float(intI) / 3.0), Vector3(0.0, 6.2, fltFront + 0.1), Vector3(1.7, 0.08, 0.06), COL_IRON)
	CityLandmarkMesh._box(objSite, false, Vector3(0.0, 19.4, fltFront - 2.2), Vector3(0.12, 1.3, 0.12), COL_IRON)
	CityLandmarkMesh._box(objSite, false, Vector3(0.0, 19.6, fltFront - 2.2), Vector3(0.7, 0.12, 0.119), COL_IRON)


## The great mausoleum: broad steps up to a row of columns, a tall hall behind them, and a stepped tower with the Undead's
## light burning under its spire.
static func mausoleum(objSite: CityLandmarkMesh.Site) -> void:
	var colStone: Color = COL_STONES[2]
	var fltW: float = objSite.fltW
	var fltD: float = objSite.fltD
	const FLT_STEP: float = 0.3
	const FLT_IN: float = 0.55
	for intI: int in range(4):
		_block(objSite, Vector3(0.0, FLT_STEP * float(intI), 0.0), Vector3(fltW - FLT_IN * 2.0 * float(intI), FLT_STEP, fltD - FLT_IN * 2.0 * float(intI)),
			colStone * (0.72 + 0.04 * float(intI)))
	var fltY: float = FLT_STEP * 4.0
	var fltHall: float = 9.0
	var fltFront: float = fltD * 0.5 - 7.5
	var fltBack: float = -fltD * 0.5 + 3.0
	_block(objSite, Vector3(0.0, fltY, (fltFront + fltBack) * 0.5), Vector3(17.0, fltHall, fltFront - fltBack), colStone)
	_doors(objSite, fltY, fltFront, 3.4, 5.4, colStone.lightened(0.1))
	# Pilasters down the sides and the back, with dark niches between them.
	for intI: int in range(5):
		var fltZ: float = lerpf(fltBack + 0.6, fltFront - 0.6, float(intI) / 4.0)
		for fltSide: float in [-1.0, 1.0]:
			_box(objSite, true, Vector3(fltSide * 8.65, fltY + fltHall * 0.5, fltZ), Vector3(0.7, fltHall, 1.0), colStone.lightened(0.06))
			if intI < 4:
				var fltMid: float = fltZ + (fltFront - fltBack - 1.2) * 0.125
				_box(objSite, false, Vector3(fltSide * 8.52, fltY + 4.0, fltMid), Vector3(0.1, 4.6, 1.3), COL_DARK_STONE)
				_ghost_box(objSite, Vector3(fltSide * 8.62, fltY + 2.0, fltMid), Vector3(0.24, 0.4, 0.24), 0.8)
		_box(objSite, true, Vector3(lerpf(-7.9, 7.9, float(intI) / 4.0), fltY + fltHall * 0.5, fltBack - 0.15), Vector3(1.0, fltHall, 0.7), colStone.lightened(0.06))
	# The porch: six columns, a beam and a gable with a skull in it.
	var fltPorch: float = fltFront + 4.6
	for intI: int in range(6):
		var fltX: float = lerpf(-7.7, 7.7, float(intI) / 5.0)
		CityLandmarkMesh._cone(objSite, true, Vector3(fltX, fltY + 0.3, fltPorch), 0.62, 0.5, fltHall - 0.8, 10, colStone.lightened(0.08))
		_box(objSite, true, Vector3(fltX, fltY + 0.15, fltPorch), Vector3(1.5, 0.3, 1.5), colStone * 0.8)
		_box(objSite, true, Vector3(fltX, fltY + fltHall - 0.25, fltPorch), Vector3(1.4, 0.5, 1.4), colStone * 0.85)
		CityLandmarkAreaMesh._solid(objSite, CityLandmarkMesh._rect(objSite, fltX, fltPorch, 1.1, 1.1), fltY, fltY + fltHall)
	var fltTop: float = fltY + fltHall
	_box(objSite, true, Vector3(0.0, fltTop + 0.6, (fltPorch + 0.9 + fltBack - 0.6) * 0.5), Vector3(18.6, 1.2, fltPorch + 0.9 - fltBack + 0.6), colStone * 0.85)
	_gable(objSite, 18.6, fltFront - 3.0, fltPorch + 0.9, fltTop + 1.2, 3.6, COL_SLATE, colStone)
	_skull(objSite, Vector3(0.0, fltTop + 2.5, fltPorch + 0.95))
	# The tower.
	var fltMidZ: float = (fltFront + fltBack) * 0.5 - 1.5
	fltTop += 1.2
	for intI: int in range(3):
		var fltSize: float = 12.0 - 2.4 * float(intI)
		_box(objSite, true, Vector3(0.0, fltTop + 0.85, fltMidZ), Vector3(fltSize, 1.7, fltSize), colStone * (0.95 - 0.05 * float(intI)))
		for vc2Corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			CityLandmarkMesh._pinnacle(objSite, vc2Corner.x * (fltSize - 0.9), fltMidZ + vc2Corner.y * (fltSize - 0.9), fltTop + 1.7, 0.6, 1.1, 1.6, colStone * 0.85)
		fltTop += 1.7
	_ghost_box(objSite, Vector3(0.0, fltTop + 1.5, fltMidZ), Vector3(3.0, 2.6, 3.0), 0.8)
	for intI: int in range(8):
		var fltA: float = TAU * (float(intI) + 0.5) / 8.0
		_box(objSite, true, Vector3(cos(fltA) * 2.7, fltTop + 1.5, fltMidZ + sin(fltA) * 2.7), Vector3(0.55, 3.0, 0.55), colStone.lightened(0.05))
	CityLandmarkMesh._cone(objSite, true, Vector3(0.0, fltTop + 3.0, fltMidZ), 3.5, 3.3, 0.5, 8, colStone * 0.85)
	CityLandmarkMesh._cone(objSite, true, Vector3(0.0, fltTop + 3.5, fltMidZ), 3.1, 0.0, 6.0, 8, COL_SLATE)
	# Two tall lanterns at the foot of the steps.
	for fltSide: float in [-1.0, 1.0]:
		var fltX: float = fltSide * (fltW * 0.5 - 2.6)
		_block(objSite, Vector3(fltX, fltY, fltD * 0.5 - 2.6), Vector3(1.1, 1.6, 1.1), colStone * 0.85)
		_ghost_box(objSite, Vector3(fltX, fltY + 2.1, fltD * 0.5 - 2.6), Vector3(0.6, 0.9, 0.6))
		CityLandmarkMesh._pyramid(objSite, fltX, fltD * 0.5 - 2.6, 0.9, 0.9, fltY + 2.6, fltY + 3.3, 0.03, COL_IRON)


static func _skull(objSite: CityLandmarkMesh.Site, vc3At: Vector3) -> void:
	_box(objSite, false, vc3At + Vector3(0.0, 0.25, 0.0), Vector3(1.5, 1.1, 0.4), COL_BONE)
	_box(objSite, false, vc3At + Vector3(0.0, 0.85, 0.0), Vector3(1.1, 0.25, 0.36), COL_BONE)
	_box(objSite, false, vc3At + Vector3(0.0, -0.5, 0.0), Vector3(0.9, 0.5, 0.36), COL_BONE * 0.9)
	for fltSide: float in [-1.0, 1.0]:
		_ghost_box(objSite, vc3At + Vector3(fltSide * 0.36, 0.22, 0.2), Vector3(0.36, 0.36, 0.06))
		_box(objSite, false, vc3At + Vector3(fltSide * 0.15, -0.55, 0.19), Vector3(0.05, 0.4, 0.04), COL_DARK_STONE)
	_box(objSite, false, vc3At + Vector3(0.0, -0.12, 0.2), Vector3(0.16, 0.24, 0.05), COL_DARK_STONE)


# ---------------------------------------------------------------- what stands on the lawns

## One block's lawns: where graves, trees and mist may go.
class Lawn:
	extends RefCounted
	## The rows run along vc2A; vc2B is from row to row.
	var vc2A: Vector2
	var vc2B: Vector2
	var pckArea: PackedVector2Array
	## Paths, tombs and the rest, what crosses the district, and a box round each.
	var arrTaken: Array[PackedVector2Array] = []
	var arrBoxes: Array[Rect2] = []

	func take(pckShape: PackedVector2Array) -> void:
		arrTaken.append(pckShape)
		arrBoxes.append(CityHighwayStreets.box(pckShape))

	func is_free(vc2At: Vector2, fltR: float) -> bool:
		if not CityGeom.contains_convex(pckArea, vc2At):
			return false
		for intI: int in range(arrTaken.size()):
			if arrBoxes[intI].grow(fltR).has_point(vc2At) and (Geometry2D.is_point_in_polygon(vc2At, arrTaken[intI])
					or CityGeom.closest_on_boundary(arrTaken[intI], vc2At).distance_to(vc2At) < fltR):
				return false
		return true


static func _is_graveyard(objData: CityCellData) -> bool:
	return objData.intArea == CityLandmarkAreas.Area.GRAVEYARD


## The lawns of one block, or null if it has none.
static func _lawn(objData: CityCellData, objBlock: CityCellData.Block, fltIn: float) -> Lawn:
	var bolGrass: bool = false
	var objOut: Lawn = Lawn.new()
	for objLot: CityCellData.Lot in objBlock.arrLots:
		bolGrass = bolGrass or objLot.intType == CityCellData.LotType.GRAVES
		# The wall is at the edge, where nothing goes anyway.
		if objLot.bolTrench or (objLot.intPart >= 0 and objLot.intPart != CityLandmarkAreas.Part.GRAVE_WALL) or objLot.intType == CityCellData.LotType.PARKING:
			objOut.take(objLot.pckPolygon)
	objOut.pckArea = CityGeom.inset_convex(objBlock.pckPolygon, CityGen.objLayout.resSettings.fltPavementWidth + fltIn)
	if not bolGrass or objOut.pckArea.size() < 3:
		return null
	objOut.vc2A = Vector2.RIGHT.rotated(objData.fltGridAngle)
	objOut.vc2B = Vector2(-objOut.vc2A.y, objOut.vc2A.x)
	for pckArea: PackedVector2Array in objData.arrCorridors + objData.arrLowRamps:
		objOut.take(pckArea)
	var arrHoles: Array = objData.arrSubwayHoles.duplicate()
	if objData.objSewer != null:
		arrHoles.append_array(objData.objSewer.arrEntrances)
	for varHole: Variant in arrHoles:
		objOut.take((varHole as CitySewer.Entrance).outline(1.5))
	return objOut


## Spots about fltStep metres apart all over a lawn, each moved a little.
static func _spots(objLawn: Lawn, rngRoll: RandomNumberGenerator, fltStep: float, fltShare: float) -> Array[Vector2]:
	var arrOut: Array[Vector2] = []
	var rctAll: Rect2 = CityHighwayStreets.box(objLawn.pckArea)
	for intX: int in range(ceili(rctAll.size.x / fltStep)):
		for intY: int in range(ceili(rctAll.size.y / fltStep)):
			var vc2At: Vector2 = rctAll.position + Vector2(float(intX) + rngRoll.randf_range(0.1, 0.9), float(intY) + rngRoll.randf_range(0.1, 0.9)) * fltStep
			if rngRoll.randf() < fltShare:
				arrOut.append(vc2At)
	return arrOut


static func _tree_spots(objData: CityCellData, objBlock: CityCellData.Block, objLawn: Lawn) -> Array[Vector2]:
	var rngRoll: RandomNumberGenerator = RandomNumberGenerator.new()
	rngRoll.seed = CitySettings.hash_ints([objData.intSeed, 670, objBlock.vc2iBlock.x, objBlock.vc2iBlock.y, objBlock.intPiece])
	return _spots(objLawn, rngRoll, FLT_TREE_STEP, FLT_TREES).filter(func(vc2At: Vector2) -> bool: return objLawn.is_free(vc2At, 1.6))


## The bare trees (for CityFlora).
static func trees(objData: CityCellData, objOut: CityMeshBuilder) -> void:
	if not _is_graveyard(objData):
		return
	for objBlock: CityCellData.Block in objData.arrBlocks:
		var objLawn: Lawn = _lawn(objData, objBlock, FLT_EDGE)
		if objLawn == null:
			continue
		for vc2At: Vector2 in _tree_spots(objData, objBlock, objLawn):
			var fltRoll: float = CitySettings.rand01([objData.intSeed, 671, roundi(vc2At.x * 4.0), roundi(vc2At.y * 4.0)])
			var basTree: Basis = Basis(Vector3.UP, fltRoll * TAU * 7.0).scaled(Vector3.ONE * lerpf(0.8, 1.45, fltRoll))
			objOut.instance(CityInstanceKinds.BARE_TREE, Transform3D(basTree, Vector3(vc2At.x, CityBlockout.Y_SLAB + 0.05, vc2At.y)))


## The rest (for CityClutter): railings on the wall, lanterns along the paths, rows of headstones and mist.
static func furnish(objPlot: StreetPlot) -> void:
	var objData: CityCellData = objPlot.objData
	if not _is_graveyard(objData):
		return
	for objBlock: CityCellData.Block in objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.intPart == CityLandmarkAreas.Part.GRAVE_WALL:
				_railings(objPlot, objLot)
		var objLawn: Lawn = _lawn(objData, objBlock, FLT_EDGE)
		if objLawn == null:
			continue
		var fltUp: float = CityBlockout.Y_SLAB + 0.05
		if objPlot.resSettings.fltMist > 0.0:
			for vc2At: Vector2 in _spots(objLawn, objPlot.rngRoll, FLT_MIST_STEP, FLT_MIST * objPlot.resSettings.fltMist):
				if objLawn.is_free(vc2At, 0.0):
					# Red: when in time its puffs start; green: how high they rise.
					objPlot.put(StreetKinds.MIST, vc2At, fltUp + 0.45, Vector2.UP, Color(objPlot.rngRoll.randf(), 1.0, 0.0), 0.0, false)
		for vc2At: Vector2 in _tree_spots(objData, objBlock, objLawn):
			objLawn.take(CityGeom.circle(vc2At, 0.6, 5))
		_lanterns(objPlot, objBlock, objLawn)
		_graves(objPlot, objLawn, fltUp)


static func _railings(objPlot: StreetPlot, objWall: CityCellData.Lot) -> void:
	var vc2D: Vector2 = Vector2(objWall.vc2Front.y, -objWall.vc2Front.x)
	var vc2Mid: Vector2 = objWall.vc2Door - objWall.vc2Front * objWall.vc2Size.y * 0.5
	var intCount: int = maxi(roundi(objWall.vc2Size.x / CityGraveyard.FLT_RAILING), 1)
	var fltEach: float = objWall.vc2Size.x / float(intCount)
	# As level as the wall they stand on.
	objPlot.objOut.set_pad_at(objWall.vc2Door)
	for intI: int in range(intCount):
		var vc2At: Vector2 = vc2Mid + vc2D * fltEach * (float(intI) + 0.5 - float(intCount) * 0.5)
		var basAt: Basis = Basis(Vector3(vc2D.x, 0.0, vc2D.y) * fltEach / CityGraveyard.FLT_RAILING, Vector3.UP, Vector3(-vc2D.y, 0.0, vc2D.x))
		objPlot.put_at(StreetKinds.GRAVE_RAILING, Transform3D(basAt, Vector3(vc2At.x, CityBlockout.Y_SLAB + FLT_STONE + 0.06, vc2At.y)))
	objPlot.objOut.clear_pad()


static func _lanterns(objPlot: StreetPlot, objBlock: CityCellData.Block, objLawn: Lawn) -> void:
	var arrDone: Array[Vector2] = []
	for objLot: CityCellData.Lot in objBlock.arrLots:
		if objLot.intPart != CityLandmarkAreas.Part.GRAVE_PATH:
			continue
		var vc2D: Vector2 = Vector2(objLot.vc2Front.y, -objLot.vc2Front.x)
		var intCount: int = maxi(roundi(objLot.vc2Size.x / FLT_LANTERN_STEP), 1)
		for intI: int in range(intCount):
			var fltSide: float = 1.0 if intI % 2 == 0 else -1.0
			var vc2At: Vector2 = objLot.vc2Door - objLot.vc2Front * objLot.vc2Size.y * 0.5 + objLot.vc2Front * fltSide * (objLot.vc2Size.y * 0.5 + 0.45) \
				+ vc2D * objLot.vc2Size.x * ((float(intI) + 0.5) / float(intCount) - 0.5)
			if objLawn.is_free(vc2At, 0.3) and arrDone.all(func(vc2Other: Vector2) -> bool: return vc2Other.distance_to(vc2At) > FLT_LANTERN_STEP * 0.6):
				arrDone.append(vc2At)
				objPlot.put(StreetKinds.GRAVE_LANTERN, vc2At, CityBlockout.Y_SLAB + 0.05, objLot.vc2Front, Color.WHITE, 0.0, false)
	for vc2At: Vector2 in arrDone:
		objLawn.take(CityGeom.circle(vc2At, 0.3, 4))


## Rows of headstones, a slab in front of some, all facing one way. Each row is cut where something is in its way, which is
## much quicker than asking for each stone.
static func _graves(objPlot: StreetPlot, objLawn: Lawn, fltUp: float) -> void:
	var rngRoll: RandomNumberGenerator = objPlot.rngRoll
	var fltLow: float = INF
	var fltHigh: float = -INF
	for vc2P: Vector2 in objLawn.pckArea:
		fltLow = minf(fltLow, vc2P.dot(objLawn.vc2B))
		fltHigh = maxf(fltHigh, vc2P.dot(objLawn.vc2B))
	var fltRow: float = fltLow + 1.5
	while fltRow < fltHigh:
		var pckRow: PackedVector2Array = CityGeom.clip_line_convex(objLawn.vc2B * fltRow, objLawn.vc2A, objLawn.pckArea)
		if pckRow.size() == 2:
			var vc2Row: Vector2 = Vector2(pckRow[0].dot(objLawn.vc2A), pckRow[1].dot(objLawn.vc2A))
			vc2Row = Vector2(minf(vc2Row.x, vc2Row.y), maxf(vc2Row.x, vc2Row.y))
			var arrCuts: Array[Vector2] = _cuts(objLawn, fltRow)
			var fltAt: float = vc2Row.x + rngRoll.randf_range(0.5, FLT_GRAVE_STEP)
			while fltAt < vc2Row.y - 0.5:
				var bolFree: bool = rngRoll.randf() < FLT_GRAVES * objPlot.resSettings.fltGraves
				for vc2Cut: Vector2 in arrCuts:
					bolFree = bolFree and (fltAt < vc2Cut.x or fltAt > vc2Cut.y)
				if bolFree:
					_grave(objPlot, objLawn, objLawn.vc2A * (fltAt + rngRoll.randf_range(-0.15, 0.15)) + objLawn.vc2B * (fltRow + rngRoll.randf_range(-0.12, 0.12)), fltUp)
				fltAt += FLT_GRAVE_STEP
		fltRow += FLT_ROW_STEP


static func _grave(objPlot: StreetPlot, objLawn: Lawn, vc2At: Vector2, fltUp: float) -> void:
	var rngRoll: RandomNumberGenerator = objPlot.rngRoll
	var fltGrey: float = rngRoll.randf_range(0.6, 1.1)
	var colStone: Color = Color(fltGrey, fltGrey, fltGrey * rngRoll.randf_range(0.86, 1.02))
	var strKind: String = StreetKinds.HEADSTONE if rngRoll.randf() < 0.7 else StreetKinds.HEADSTONE_CROSS
	# Old ones have sunk to one side.
	var fltLean: float = rngRoll.randf_range(-0.05, 0.05) if rngRoll.randf() < 0.75 else rngRoll.randf_range(-0.2, 0.2)
	objPlot.put_leaning(strKind, vc2At, fltUp - 0.05, objLawn.vc2B, fltLean, colStone)
	if rngRoll.randf() < 0.2:
		objPlot.put(StreetKinds.GRAVE_SLAB, vc2At + objLawn.vc2B * 1.35, fltUp - 0.03, objLawn.vc2B, colStone)


## Where along a row something is in the way, of the stones or the slabs in front of them: from and to, along vc2A.
static func _cuts(objLawn: Lawn, fltRow: float) -> Array[Vector2]:
	var arrOut: Array[Vector2] = []
	for pckShape: PackedVector2Array in objLawn.arrTaken:
		var fltNear: float = INF
		var fltFar: float = -INF
		for vc2P: Vector2 in pckShape:
			var fltB: float = vc2P.dot(objLawn.vc2B)
			fltNear = minf(fltNear, fltB)
			fltFar = maxf(fltFar, fltB)
		if fltNear > fltRow + 3.0 or fltFar < fltRow - 1.0:
			continue
		# The part of the shape beside the row, a band from behind the stones to the slabs' ends.
		var pckIn: PackedVector2Array = CityGeom.clip_half_plane(CityGeom.positive(pckShape), objLawn.vc2B, fltRow + 2.4 + FLT_CLEAR * 0.5)
		if pckIn.size() >= 3:
			pckIn = CityGeom.clip_half_plane(pckIn, -objLawn.vc2B, -(fltRow - FLT_CLEAR))
		if pckIn.size() < 3:
			continue
		var vc2Cut: Vector2 = Vector2(INF, -INF)
		for vc2P: Vector2 in pckIn:
			vc2Cut = Vector2(minf(vc2Cut.x, vc2P.dot(objLawn.vc2A)), maxf(vc2Cut.y, vc2P.dot(objLawn.vc2A)))
		arrOut.append(vc2Cut + Vector2(-0.5 - FLT_CLEAR * 0.5, 0.5 + FLT_CLEAR * 0.5))
	return arrOut
