class_name CityKioskMesh
extends RefCounted
## Builds the leftover corners' small buildings (CityKiosks.Shop): plain walls into the "low" surface, all the rest into "details", so
## it goes with the doors and signs some way off. Everything is boxes, pipes and stroke lettering (SignFace's letters) in vertex
## colours, so there are no pictures and no new materials. Each people's own light is the trim's and the signs', and their walls are theirs.

const COL_STEEL: Color = Color(0.42, 0.44, 0.46, 0.0)
const COL_DARK: Color = Color(0.05, 0.05, 0.06, 0.0)
const COL_FRAME: Color = Color(0.1, 0.1, 0.11, 0.0)
const COL_PLANT: Color = Color(0.3, 0.32, 0.32, 0.0)
const COL_GLASS: Color = Color(1.0, 0.8, 0.52, 0.8)
const COL_GLASS_COLD: Color = Color(0.72, 0.86, 1.0, 0.75)
const COL_INSIDE: Color = Color(0.2, 0.12, 0.08, 0.05)
const COL_WARNING: Color = Color(0.95, 0.72, 0.08, 0.3)
const COL_WHITE: Color = Color(0.86, 0.85, 0.8, 0.1)
const COL_LAMP: Color = Color(1.0, 0.85, 0.6, 3.0)
const COL_POLICE: Color = Color(0.03, 0.1, 0.42, 0.25)
const COL_POLICE_LAMP: Color = Color(0.1, 0.3, 1.0, 3.5)
const COL_RED_LAMP: Color = Color(1.0, 0.08, 0.04, 3.5)
const COL_SLEEVE: Color = Color(0.3, 0.15, 0.07, 0.05)
const ARR_POLE: Array[Color] = [Color(0.8, 0.05, 0.05, 1.2), Color(0.9, 0.9, 0.9, 1.2), Color(0.05, 0.15, 0.7, 1.2)]
const ARR_WALLS: Array[Color] = [Color(0.34, 0.2, 0.15, 0.0), Color(0.42, 0.38, 0.32, 0.0), Color(0.2, 0.28, 0.3, 0.0), Color(0.36, 0.3, 0.2, 0.0)]
const ARR_CLOTH: Array[Color] = [Color(0.5, 0.07, 0.06, 0.05), Color(0.06, 0.28, 0.18, 0.05), Color(0.08, 0.16, 0.4, 0.05), Color(0.55, 0.32, 0.05, 0.05)]
const ARR_PRINT: Array[Color] = [Color(0.8, 0.12, 0.1, 0.4), Color(0.9, 0.75, 0.15, 0.4), Color(0.15, 0.4, 0.8, 0.4), Color(0.85, 0.85, 0.8, 0.4),
	Color(0.2, 0.6, 0.3, 0.4), Color(0.75, 0.25, 0.6, 0.4)]
## How high a news stand's rows of magazines are: under the counter, and two in the hatch.
const ARR_ROWS: Array[float] = [0.45, 1.35, 1.85]
const ARR_SHOPS: Array[String] = ["NAILS", "PHONES", "LAUNDRY", "DONUTS", "PAWN", "TACOS", "VIDEO", "KEYS", "TATTOO", "CHARMS", "BOOKS", "REPAIRS"]
const ARR_FOOD: Array[String] = ["DINER", "NOODLES", "GRILL", "CURRY", "RAMEN", "SEAFOOD"]

## The walls go down this far under the floor, for ground that falls away, metres.
const FLT_FOOT: float = 3.0
## On a map with steep streets the roof is at least this far over the highest ground round it.
const FLT_CLEAR: float = 1.5
const Y_FLOOR: float = CityBlockout.Y_SLAB


## One being built: the shop, where its parts go, and the wall they are placed on. In xfWall, x is to the right as you face the wall, y
## up from the floor and z out from it.
class Work:
	extends RefCounted
	var objShop: CityKiosks.Shop
	var objFine: CityMeshBuilder
	var xfWall: Transform3D
	var fltWide: float = 0.0
	var colLight: Color

	func face(vc2L: Vector2, vc2R: Vector2) -> void:
		var vc2D: Vector2 = (vc2R - vc2L).normalized()
		var vc2O: Vector2 = CityKiosks.out_of(vc2L, vc2R)
		var vc2M: Vector2 = (vc2L + vc2R) * 0.5
		xfWall = Transform3D(Basis(Vector3(vc2D.x, 0.0, vc2D.y), Vector3.UP, Vector3(vc2O.x, 0.0, vc2O.y)), Vector3(vc2M.x, Y_FLOOR, vc2M.y))
		fltWide = vc2L.distance_to(vc2R)

	func box(vc3At: Vector3, vc3Size: Vector3, colIn: Color) -> void:
		CityPlaceholders.box(objFine, xfWall, vc3At, vc3Size, colIn)

	func tilted(fltTilt: float, vc3At: Vector3, vc3Size: Vector3, colIn: Color) -> void:
		CityPlaceholders.box_turned(objFine, xfWall, Basis(Vector3.RIGHT, fltTilt), vc3At, vc3Size, colIn)

	func pipe(vc3From: Vector3, vc3To: Vector3, fltR: float, intSides: int, colIn: Color) -> void:
		objFine.tube(xfWall * vc3From, xfWall * vc3To, fltR, fltR, intSides, colIn)

	## Capitals up to fltHigh tall, centred on x, y, smaller where they would be wider than fltRoom.
	func text(strText: String, vc2At: Vector2, fltHigh: float, fltRoom: float, fltZ: float, colIn: Color) -> void:
		var fltTall: float = minf(fltHigh, fltRoom / (float(strText.length()) * 0.967))
		var fltUnit: float = fltTall / 6.0
		var fltX: float = vc2At.x - (fltUnit * 5.8 * float(strText.length()) - fltUnit * 1.8) * 0.5
		for strLetter: String in strText:
			for strStroke: String in SignFace.DIC_LETTERS[strLetter].split(",", false):
				var pckLine: PackedVector2Array = PackedVector2Array()
				for strPoint: String in strStroke.split(" ", false):
					pckLine.append(Vector2(fltX + float(int(strPoint[0])) * fltUnit, vc2At.y - fltTall * 0.5 + float(int(strPoint[1])) * fltUnit))
				for intI: int in range(pckLine.size() - 1):
					_stroke(pckLine[intI], pckLine[intI + 1], fltTall * 0.075, fltZ, colIn)
			fltX += fltUnit * 5.8

	func _stroke(vc2A: Vector2, vc2B: Vector2, fltHalf: float, fltZ: float, colIn: Color) -> void:
		var vc2D: Vector2 = (vc2B - vc2A).normalized() * fltHalf
		var vc2S: Vector2 = Vector2(-vc2D.y, vc2D.x)
		var arrQ: Array = []
		for vc2P: Vector2 in [vc2A - vc2D - vc2S, vc2B + vc2D - vc2S, vc2B + vc2D + vc2S, vc2A - vc2D + vc2S]:
			arrQ.append(Vector3(vc2P.x, vc2P.y, fltZ))
		CityPlaceholders.quad(objFine, xfWall, arrQ, Vector3.BACK, colIn)


static func build(objData: CityCellData, objLow: CityMeshBuilder, objDetails: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	for objShop: CityKiosks.Shop in objData.arrKiosks:
		_one(objShop, objLow, objDetails, objCol)


static func _one(objShop: CityKiosks.Shop, objLow: CityMeshBuilder, objDetails: CityMeshBuilder, objCol: CityMeshBuilder) -> void:
	var vc2Mid: Vector2 = objShop.before(0.0, 0.0)
	var resPeople: CityPeople = CityGen.people(objShop.objLot.intPeople)
	for objB: CityMeshBuilder in [objLow, objDetails]:
		objB.intStreet = CityMeshBuilder.street_turn(objShop.objLot.strStreet)
	for objB: CityMeshBuilder in [objLow, objDetails, objCol]:
		objB.set_pad_at(vc2Mid)
	objShop.fltLevel = objDetails.fltPad
	objShop.pckVents.clear()
	var fltFoot: float = FLT_FOOT
	objShop.fltHigher = 0.0
	if objLow.bolFacets:
		for vc2P: Vector2 in objShop.pckWalls:
			var fltG: float = objLow.ground_at(vc2P.x, vc2P.y) - objShop.fltLevel
			fltFoot = maxf(fltFoot, 1.0 - fltG)
			objShop.fltHigher = maxf(objShop.fltHigher, fltG + FLT_CLEAR - CityKiosks.ARR_HEIGHT[objShop.intKind])
	var bolPlant: bool = objShop.intKind == CityKiosks.Kind.PLANT
	var colWall: Color = COL_PLANT if bolPlant else ARR_WALLS[objShop.pick(ARR_WALLS.size(), 10)]
	if objShop.intKind == CityKiosks.Kind.POLICE:
		colWall = Color(0.36, 0.38, 0.42, 0.0)
	if resPeople != null and not bolPlant:
		colWall = resPeople.wall_colour(colWall, objShop.intSeed)
	var fltTop: float = Y_FLOOR + objShop.height()
	objLow.set_people(CityPeople.Kind.HUMAN)
	objLow.building(objShop.pckWalls, -fltFoot, fltTop, colWall, colWall.darkened(0.45), CityBuildings.WindowStyle.NONE, 0.0, objShop.roll(11), 0.0)
	objCol.prism(objShop.pckWalls, -fltFoot, fltTop, Color.WHITE, Color.WHITE, false, 0.0)
	objDetails.set_people(objShop.objLot.intPeople, false, objShop.roll(12))
	var objWork: Work = Work.new()
	objWork.objShop = objShop
	objWork.objFine = objDetails
	objWork.colLight = CityBuildings.COL_NEON[objShop.pick(CityBuildings.COL_NEON.size(), 13)] if resPeople == null else resPeople.light_colour(3.0)
	if objShop.intKind == CityKiosks.Kind.POLICE:
		objWork.colLight = COL_POLICE_LAMP
	for intI: int in range(objShop.pckWalls.size()):
		objDetails.wall(objShop.pckWalls[intI], objShop.pckWalls[(intI + 1) % objShop.pckWalls.size()], fltTop - 0.06, fltTop - 0.06,
			0.12 if bolPlant else 0.38, 0.24, COL_STEEL if bolPlant else colWall.darkened(0.3))
	if bolPlant:
		_plant(objWork)
	else:
		# The other walls on a street: windows, and the light along the top.
		for intI: int in range(0, objShop.pckSides.size(), 2):
			objWork.face(objShop.pckSides[intI], objShop.pckSides[intI + 1])
			_trim(objWork)
			var intBays: int = mini(floori((objWork.fltWide - 0.8) / 2.6), 8)
			for intBay: int in range(intBays):
				_window(objWork, (float(intBay) - float(intBays - 1) * 0.5) * 2.6, 1.7, 1.0, 2.4, _glass(objShop))
		objWork.face(objShop.vc2Left, objShop.vc2Right)
		_trim(objWork)
	match objShop.intKind:
		CityKiosks.Kind.NEWS:
			_news(objWork)
		CityKiosks.Kind.BARBER:
			_barber(objWork)
		CityKiosks.Kind.COFFEE:
			_coffee(objWork)
		CityKiosks.Kind.SHOPS:
			_shops(objWork)
		CityKiosks.Kind.RESTAURANT:
			_restaurant(objWork)
		CityKiosks.Kind.POLICE:
			_police(objWork)
	objDetails.set_people(CityPeople.Kind.HUMAN)
	for objB: CityMeshBuilder in [objLow, objDetails, objCol]:
		objB.clear_pad()


# ---------------------------------------------------------------- parts

static func _glass(objShop: CityKiosks.Shop) -> Color:
	return COL_GLASS_COLD if objShop.intKind == CityKiosks.Kind.POLICE or objShop.intKind == CityKiosks.Kind.BARBER else COL_GLASS


## The people's light, along the top of a wall.
static func _trim(objWork: Work) -> void:
	objWork.box(Vector3(0.0, objWork.objShop.height() - 0.2, 0.07), Vector3(objWork.fltWide - 0.2, 0.07, 0.08), objWork.colLight)


## A lit window in a dark frame, with bars about every 1.3 m.
static func _window(objWork: Work, fltX: float, fltWide: float, fltY0: float, fltY1: float, colGlass: Color) -> void:
	var fltMid: float = (fltY0 + fltY1) * 0.5
	objWork.box(Vector3(fltX, fltMid, 0.02), Vector3(fltWide + 0.16, fltY1 - fltY0 + 0.16, 0.1), COL_FRAME)
	objWork.box(Vector3(fltX, fltMid, 0.05), Vector3(fltWide, fltY1 - fltY0, 0.08), colGlass)
	var intPanes: int = maxi(1, roundi(fltWide / 1.3))
	for intI: int in range(1, intPanes):
		objWork.box(Vector3(fltX + (float(intI) / float(intPanes) - 0.5) * fltWide, fltMid, 0.07), Vector3(0.06, fltY1 - fltY0, 0.08), COL_FRAME)


## Windows along what is left of a long front on both sides of its middle part, which is fltUsed wide.
static func _fill(objWork: Work, fltUsed: float) -> void:
	var intBays: int = mini(floori((objWork.fltWide - fltUsed - 1.0) * 0.5 / 2.6), 6)
	for intI: int in range(intBays):
		for fltSide: float in [-1.0, 1.0]:
			_window(objWork, fltSide * (fltUsed * 0.5 + 0.2 + 2.6 * (float(intI) + 0.5)), 1.9, 0.9, 2.35, _glass(objWork.objShop))


## A glass door with a lamp over it.
static func _door(objWork: Work, fltX: float, fltWide: float, colGlass: Color) -> void:
	objWork.box(Vector3(fltX, 1.15, 0.03), Vector3(fltWide, 2.3, 0.12), COL_FRAME)
	objWork.box(Vector3(fltX, 1.35, 0.06), Vector3(fltWide - 0.24, 1.7, 0.1), Color(colGlass.r, colGlass.g, colGlass.b, colGlass.a * 0.7))
	objWork.box(Vector3(fltX + fltWide * 0.5 - 0.2, 1.1, 0.13), Vector3(0.05, 0.4, 0.05), COL_STEEL)
	objWork.box(Vector3(fltX, 2.42, 0.16), Vector3(0.4, 0.08, 0.22), COL_LAMP)


## Striped cloth over a front, from its middle.
static func _awning(objWork: Work, fltX: float, fltWide: float, fltY: float, colCloth: Color) -> void:
	var intStripes: int = clampi(roundi(fltWide / 0.6), 3, 13) | 1
	var fltStripe: float = fltWide / float(intStripes)
	for intI: int in range(intStripes):
		objWork.tilted(0.35, Vector3(fltX + (float(intI) + 0.5) * fltStripe - fltWide * 0.5, fltY, 0.62), Vector3(fltStripe, 0.06, 1.25),
			colCloth if intI % 2 == 0 else COL_WHITE)


## A name in lights on a dark board.
static func _sign(objWork: Work, strText: String, fltX: float, fltY: float, fltHigh: float, fltWide: float, colIn: Color) -> void:
	objWork.box(Vector3(fltX, fltY, 0.08), Vector3(fltWide, fltHigh * 1.6, 0.16), COL_DARK)
	objWork.text(strText, Vector2(fltX, fltY), fltHigh, fltWide - 0.3, 0.175, colIn)


## A pipe out of the roof that steams, at a spot on the ground plan.
static func _stack(objWork: Work, vc2At: Vector2, fltR: float, fltHigh: float) -> void:
	var fltRoof: float = Y_FLOOR + objWork.objShop.height()
	objWork.objFine.tube(Vector3(vc2At.x, fltRoof - 0.05, vc2At.y), Vector3(vc2At.x, fltRoof + fltHigh, vc2At.y), fltR, fltR, 8, COL_STEEL)
	objWork.objFine.cone(Vector3(vc2At.x, fltRoof + fltHigh, vc2At.y), fltR * 1.35, fltR * 1.35, 0.12, 8, COL_DARK, COL_DARK)
	objWork.objShop.pckVents.append(Vector3(vc2At.x, fltRoof + fltHigh + 0.12, vc2At.y))


## Up to intMost spots on the roof this far apart and from its edge, the middle first.
static func _spots(objShop: CityKiosks.Shop, fltRoom: float, fltApart: float, intMost: int) -> PackedVector2Array:
	var vc2Mid: Vector2 = CityGeom.centroid(objShop.pckWalls)
	var pckOut: PackedVector2Array = PackedVector2Array([vc2Mid])
	var pckIn: PackedVector2Array = CityGeom.inset_convex(objShop.pckWalls, fltRoom)
	if pckIn.size() < 3:
		return pckOut
	for fltShare: float in [0.9, 0.5]:
		for vc2Corner: Vector2 in pckIn:
			var vc2Try: Vector2 = vc2Mid.lerp(vc2Corner, fltShare)
			var bolClear: bool = pckOut.size() < intMost
			for vc2Other: Vector2 in pckOut:
				bolClear = bolClear and vc2Other.distance_to(vc2Try) >= fltApart
			if bolClear:
				pckOut.append(vc2Try)
	return pckOut


## An air conditioner with a fan on top.
static func _air_unit(objWork: Work, vc2At: Vector2) -> void:
	var fltRoof: float = Y_FLOOR + objWork.objShop.height()
	var vc3X: Vector3 = objWork.xfWall.basis.x
	var vc3Z: Vector3 = objWork.xfWall.basis.z
	objWork.objFine.box(Vector3(vc2At.x, fltRoof + 0.5, vc2At.y), vc3X * 0.6, Vector3(0.0, 0.42, 0.0), vc3Z * 0.5, COL_STEEL)
	objWork.objFine.box(Vector3(vc2At.x, fltRoof + 0.5, vc2At.y), vc3X * 0.45, Vector3(0.0, 0.28, 0.0), vc3Z * 0.52, COL_DARK)
	objWork.objFine.cone(Vector3(vc2At.x, fltRoof + 0.92, vc2At.y), 0.4, 0.4, 0.07, 8, COL_DARK, COL_DARK)


# ---------------------------------------------------------------- the small ones

## Ventilation plant: louvres in every wall, a steel door, and on the roof air conditioners piped to a steaming stack.
static func _plant(objWork: Work) -> void:
	var objShop: CityKiosks.Shop = objWork.objShop
	for intI: int in range(objShop.pckWalls.size()):
		var vc2R: Vector2 = objShop.pckWalls[intI]
		var vc2L: Vector2 = objShop.pckWalls[(intI + 1) % objShop.pckWalls.size()]
		if vc2L.distance_to(vc2R) < 1.8:
			continue
		objWork.face(vc2L, vc2R)
		var bolFront: bool = vc2L == objShop.vc2Left
		var fltRoom: float = objWork.fltWide - 0.7 - (1.3 if bolFront else 0.0)
		if bolFront:
			var fltDoor: float = objWork.fltWide * 0.5 - 0.35 - 0.5
			objWork.box(Vector3(fltDoor, 1.02, 0.02), Vector3(0.95, 2.05, 0.1), COL_STEEL.darkened(0.35))
			objWork.box(Vector3(fltDoor, 1.45, 0.08), Vector3(0.34, 0.34, 0.03), COL_WARNING)
			objWork.box(Vector3(fltDoor, 2.25, 0.12), Vector3(0.3, 0.1, 0.18), COL_LAMP)
		var fltLouvre: float = minf(fltRoom, 2.6)
		if fltLouvre < 0.6:
			continue
		var fltX: float = -0.65 if bolFront else 0.0
		objWork.box(Vector3(fltX, 1.3, 0.01), Vector3(fltLouvre, 1.5, 0.08), COL_DARK)
		for intSlat: int in range(5):
			objWork.tilted(0.6, Vector3(fltX, 0.72 + 0.29 * float(intSlat), 0.09), Vector3(fltLouvre, 0.03, 0.2), COL_STEEL)
	objWork.face(objShop.vc2Left, objShop.vc2Right)
	var pckSpots: PackedVector2Array = _spots(objShop, 0.95, 1.5, 4)
	_stack(objWork, pckSpots[0], 0.28, 1.3)
	var fltPipe: float = Y_FLOOR + objShop.height() + 0.45
	for intI: int in range(1, pckSpots.size()):
		objWork.objFine.tube(Vector3(pckSpots[0].x, fltPipe, pckSpots[0].y), Vector3(pckSpots[intI].x, fltPipe, pckSpots[intI].y), 0.12, 0.12, 6, COL_STEEL, false)
		_air_unit(objWork, pckSpots[intI])


# ---------------------------------------------------------------- the middling ones

## A news stand: an open hatch full of magazines over a counter.
static func _news(objWork: Work) -> void:
	var fltW: float = minf(objWork.fltWide - 1.0, 4.2)
	_window(objWork, 0.0, fltW, 0.95, 2.3, COL_GLASS)
	objWork.box(Vector3(0.0, 0.92, 0.3), Vector3(fltW + 0.2, 0.08, 0.6), CityPlaceholders.COL_WOOD)
	objWork.box(Vector3(0.0, 0.46, 0.12), Vector3(fltW, 0.84, 0.2), Color(0.08, 0.2, 0.13, 0.0))
	var intAcross: int = floori(fltW / 0.42)
	for intRow: int in range(3):
		for intI: int in range(intAcross):
			if objWork.objShop.roll(100 + intRow * 20 + intI) < 0.15:
				continue
			var fltX: float = (float(intI) - float(intAcross - 1) * 0.5) * 0.42
			objWork.box(Vector3(fltX, ARR_ROWS[intRow], 0.24 if intRow == 0 else 0.12), Vector3(0.28, 0.36, 0.04),
				ARR_PRINT[objWork.objShop.pick(ARR_PRINT.size(), 200 + intRow * 20 + intI)])
	_awning(objWork, 0.0, fltW + 0.5, 2.5, ARR_CLOTH[objWork.objShop.pick(ARR_CLOTH.size(), 20)])
	_sign(objWork, "NEWS", 0.0, 2.95, 0.3, minf(fltW, 2.6), objWork.colLight)
	_fill(objWork, fltW + 0.6)


## A door at the right-hand end and a window beside it: how wide both are together.
static func _front(objWork: Work, colGlass: Color) -> float:
	var fltW: float = minf(objWork.fltWide - 0.8, 7.5)
	_door(objWork, fltW * 0.5 - 0.55, 1.1, colGlass)
	_window(objWork, -0.75, fltW - 1.7, 0.6, 2.35, colGlass)
	_fill(objWork, fltW + 0.8)
	return fltW


## A barber: chairs in the window, and the striped pole by the door.
static func _barber(objWork: Work) -> void:
	var fltW: float = _front(objWork, COL_GLASS_COLD)
	var intChairs: int = clampi(floori((fltW - 1.7) / 1.4), 1, 3)
	for intI: int in range(intChairs):
		var fltX: float = -0.75 + (float(intI) - float(intChairs - 1) * 0.5) * 1.4
		objWork.box(Vector3(fltX, 0.95, 0.1), Vector3(0.6, 0.18, 0.02), COL_INSIDE)
		objWork.box(Vector3(fltX - 0.24, 1.3, 0.1), Vector3(0.14, 0.7, 0.02), COL_INSIDE)
		objWork.box(Vector3(fltX, 0.76, 0.1), Vector3(0.12, 0.24, 0.02), COL_INSIDE)
	var fltPole: float = fltW * 0.5 + 0.16
	for intI: int in range(9):
		objWork.pipe(Vector3(fltPole, 1.25 + 0.11 * float(intI), 0.24), Vector3(fltPole, 1.36 + 0.11 * float(intI), 0.24), 0.1, 8, ARR_POLE[intI % 3])
	for fltY: float in [1.18, 2.31]:
		objWork.pipe(Vector3(fltPole, fltY - 0.07, 0.24), Vector3(fltPole, fltY + 0.07, 0.24), 0.14, 8, COL_STEEL)
	_sign(objWork, "BARBER", 0.0, 2.88, 0.34, minf(fltW, 3.6), objWork.colLight)


## A coffee shop: an awning, and a steaming cup on the roof.
static func _coffee(objWork: Work) -> void:
	var objShop: CityKiosks.Shop = objWork.objShop
	var fltW: float = _front(objWork, COL_GLASS)
	_awning(objWork, 0.0, fltW, 2.52, ARR_CLOTH[objShop.pick(ARR_CLOTH.size(), 20)])
	_sign(objWork, "COFFEE", 0.0, 2.98, 0.3, minf(fltW, 3.4), objWork.colLight)
	var vc2Cup: Vector2 = objShop.before(0.0, -1.3)
	if not CityGeom.contains_convex(CityGeom.inset_convex(objShop.pckWalls, 0.7), vc2Cup):
		vc2Cup = CityGeom.centroid(objShop.pckWalls)
	var vc3Foot: Vector3 = Vector3(vc2Cup.x, Y_FLOOR + objShop.height(), vc2Cup.y)
	objWork.objFine.cone(vc3Foot, 0.42, 0.62, 1.3, 10, COL_WHITE, COL_WHITE)
	objWork.objFine.cone(vc3Foot + Vector3.UP * 0.4, 0.51, 0.59, 0.5, 10, COL_SLEEVE, COL_SLEEVE)
	objWork.objFine.cone(vc3Foot + Vector3.UP * 1.3, 0.68, 0.6, 0.16, 10, COL_DARK, COL_DARK)
	objShop.pckVents.append(vc3Foot + Vector3.UP * 1.46)


# ---------------------------------------------------------------- the large ones

## A little strip mall: shops side by side under one roof along the pavement, each with its own name and light.
static func _shops(objWork: Work) -> void:
	var objShop: CityKiosks.Shop = objWork.objShop
	var fltW: float = objWork.fltWide - 0.8
	var intUnits: int = clampi(floori(fltW / 4.6), 2, 6)
	var fltUnit: float = fltW / float(intUnits)
	var intName: int = objShop.pick(ARR_SHOPS.size(), 30)
	objWork.box(Vector3(0.0, 2.78, 0.75), Vector3(fltW + 0.4, 0.14, 1.5), COL_STEEL)
	for intI: int in range(intUnits):
		var fltX: float = (float(intI) - float(intUnits - 1) * 0.5) * fltUnit
		var colGlass: Color = COL_GLASS if objShop.roll(31 + intI) < 0.6 else COL_GLASS_COLD
		var fltIn: float = minf(fltUnit - 0.5, 6.0)
		_door(objWork, fltX + fltIn * 0.5 - 0.5, 1.0, colGlass)
		_window(objWork, fltX - 0.6, fltIn - 1.4, 0.6, 2.35, colGlass)
		objWork.box(Vector3(fltX, 2.69, 0.75), Vector3(0.9, 0.05, 0.3), COL_LAMP)
		# No name twice in a row of six: they go round the list.
		var colSign: Color = objWork.colLight if objShop.objLot.intPeople > 0 else CityBuildings.COL_NEON[(objShop.pick(100, 40) + intI) % CityBuildings.COL_NEON.size()]
		_sign(objWork, ARR_SHOPS[(intName + intI * 5) % ARR_SHOPS.size()], fltX, 3.38, 0.5, fltUnit - 0.5, colSign)
	for intI: int in range(intUnits + 1):
		objWork.box(Vector3((float(intI) - float(intUnits) * 0.5) * fltUnit, 1.36, 0.1), Vector3(0.28, 2.72, 0.24), COL_WHITE)
	var pckSpots: PackedVector2Array = _spots(objShop, 1.2, 3.5, 4)
	for vc2At: Vector2 in pckSpots:
		_air_unit(objWork, vc2At)


## A restaurant: glass on both sides of the door, a big sign up on the roof, and the kitchen's steam.
static func _restaurant(objWork: Work) -> void:
	var objShop: CityKiosks.Shop = objWork.objShop
	var fltW: float = minf(objWork.fltWide - 1.0, 22.0)
	var colCloth: Color = ARR_CLOTH[objShop.pick(ARR_CLOTH.size(), 20)]
	var fltGlass: float = (fltW - 2.4) * 0.5
	_door(objWork, -0.52, 1.0, COL_GLASS)
	_door(objWork, 0.52, 1.0, COL_GLASS)
	for fltSide: float in [-1.0, 1.0]:
		var fltX: float = fltSide * (1.2 + fltGlass * 0.5)
		_window(objWork, fltX, fltGlass - 0.2, 0.7, 2.6, COL_GLASS)
		_awning(objWork, fltX, fltGlass, 2.85, colCloth)
		# Tables behind the glass.
		var intTables: int = floori(fltGlass / 1.9)
		for intI: int in range(intTables):
			var fltTable: float = fltX + (float(intI) - float(intTables - 1) * 0.5) * 1.9
			objWork.box(Vector3(fltTable, 1.2, 0.1), Vector3(0.9, 0.07, 0.02), COL_INSIDE)
			objWork.box(Vector3(fltTable, 0.95, 0.1), Vector3(0.08, 0.5, 0.02), COL_INSIDE)
	_fill(objWork, fltW)
	# The sign stands on the roof's edge, on posts.
	var strName: String = ARR_FOOD[objShop.pick(ARR_FOOD.size(), 30)]
	var fltBoard: float = minf(fltW * 0.7, 9.0)
	var fltY: float = objShop.height() + 1.35
	for fltSide: float in [-1.0, 1.0]:
		objWork.box(Vector3(fltSide * fltBoard * 0.38, objShop.height() + 0.4, -0.25), Vector3(0.14, 0.9, 0.14), COL_FRAME)
		objWork.box(Vector3(fltSide * fltBoard * 0.5, fltY, -0.15), Vector3(0.1, 1.5, 0.12), objWork.colLight)
	objWork.box(Vector3(0.0, fltY, -0.25), Vector3(fltBoard, 1.5, 0.2), COL_DARK)
	for fltUp: float in [-0.7, 0.7]:
		objWork.box(Vector3(0.0, fltY + fltUp, -0.15), Vector3(fltBoard, 0.1, 0.12), objWork.colLight)
	objWork.text(strName, Vector2(0.0, fltY), 0.95, fltBoard - 0.8, -0.14, Color(1.0, 0.8, 0.4, 3.0))
	var pckSpots: PackedVector2Array = _spots(objShop, 1.4, 3.0, 4)
	for intI: int in range(pckSpots.size()):
		if intI < 2:
			_stack(objWork, pckSpots[intI], 0.34, 1.0)
		else:
			_air_unit(objWork, pckSpots[intI])


## A police station: a blue band with its name, blue lamps by the doors, barred windows, and a mast.
static func _police(objWork: Work) -> void:
	var objShop: CityKiosks.Shop = objWork.objShop
	var fltW: float = objWork.fltWide - 0.8
	objWork.box(Vector3(0.0, 3.6, 0.06), Vector3(objWork.fltWide - 0.1, 0.95, 0.14), COL_POLICE)
	objWork.text("POLICE", Vector2(0.0, 3.6), 0.66, minf(fltW, 6.0), 0.14, Color(0.9, 0.95, 1.0, 2.6))
	objWork.box(Vector3(0.0, 2.75, 0.7), Vector3(3.4, 0.16, 1.4), COL_STEEL)
	for fltSide: float in [-1.0, 1.0]:
		_door(objWork, fltSide * 0.56, 1.08, COL_GLASS_COLD)
		objWork.pipe(Vector3(fltSide * 1.5, 1.9, 0.05), Vector3(fltSide * 1.5, 1.9, 0.35), 0.03, 5, COL_FRAME)
		objWork.box(Vector3(fltSide * 1.5, 2.08, 0.35), Vector3(0.3, 0.34, 0.3), COL_POLICE_LAMP)
		var intBays: int = mini(floori((fltW * 0.5 - 2.6) / 2.4), 8)
		for intI: int in range(intBays):
			var fltX: float = fltSide * (3.3 + float(intI) * 2.4)
			_window(objWork, fltX, 1.0, 1.1, 2.4, COL_GLASS_COLD)
			for fltBar: float in [-0.33, 0.0, 0.33]:
				objWork.box(Vector3(fltX + fltBar, 1.75, 0.13), Vector3(0.04, 1.36, 0.04), COL_STEEL)
	var pckSpots: PackedVector2Array = _spots(objShop, 1.2, 3.0, 3)
	var fltRoof: float = Y_FLOOR + objShop.height()
	var vc3Mast: Vector3 = Vector3(pckSpots[0].x, fltRoof, pckSpots[0].y)
	objWork.objFine.tube(vc3Mast, vc3Mast + Vector3.UP * 5.0, 0.09, 0.05, 6, COL_STEEL)
	objWork.objFine.box(vc3Mast + Vector3.UP * 5.1, Vector3(0.13, 0.0, 0.0), Vector3(0.0, 0.13, 0.0), Vector3(0.0, 0.0, 0.13), COL_RED_LAMP)
	for intI: int in range(1, pckSpots.size()):
		_air_unit(objWork, pckSpots[intI])
