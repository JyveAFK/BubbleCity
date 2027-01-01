class_name CityHomes
extends RefCounted
## Where the house stands in its yard, for the two home styles (CityDistrictStyle.Style.SUBURB and KEYS):
## single-storey houses with a garage and a driveway, and small wooden homes on stilts. Plain data and pure
## functions, safe on worker threads. CityHomesMesh builds them, CityFlora plants their yards and CityClutter
## parks their cars.
##
## A LotType.HOUSE lot is the whole yard. Its door and address (CityAddresses) are at the yard's edge by the
## pavement, where a delivery is made; the house stands back from there. home() works it out from the
## lot alone, so everyone who asks gets the same house.

enum Roof { HIP, GABLE, FLAT }

## A lot's height for the rest of the city (maps, sounds): the ridge of the roof, metres.
const FLT_SUBURB_HEIGHT: float = 4.6
const FLT_KEYS_HEIGHT: float = 7.4
## A house keeps this far from the sides and the back of its yard, metres.
const FLT_SIDE: float = 1.7
## How far back from the pavement a house stands and how deep it is, metres: the first pair with room is taken.
const ARR_SUBURB_TRY: Array[Vector2] = [Vector2(7.0, 11.0), Vector2(6.0, 10.0), Vector2(6.0, 8.5), Vector2(5.0, 7.5)]
const ARR_KEYS_TRY: Array[Vector2] = [Vector2(4.6, 8.6), Vector2(4.2, 7.6), Vector2(4.2, 6.6)]
## The narrowest and widest houses, metres.
const VC2_SUBURB_WIDE: Vector2 = Vector2(10.0, 18.5)
const VC2_KEYS_WIDE: Vector2 = Vector2(6.4, 9.5)
## The garage wing comes this far forward of the rest, metres.
const FLT_WING: float = 2.2
## The porch across the front of a Keys home, metres.
const FLT_PORCH: float = 2.0
const FLT_STAIRS_WIDE: float = 1.5
const FLT_POOLS: float = 0.24
const FLT_FENCES: float = 0.5


## One house, in its yard's own frame: x along the front from the door in the pavement's edge, z back from it.
class Home:
	extends RefCounted
	var bolKeys: bool = false
	var pckLot: PackedVector2Array
	var vc2Door: Vector2
	var vc2Along: Vector2
	var vc2Back: Vector2
	var intSeed: int = 0
	## The house: its sides (x), its front and its back (z). The garage wing or the porch is part of it.
	var fltX0: float = 0.0
	var fltX1: float = 0.0
	var fltFront: float = 0.0
	var fltRear: float = 0.0
	## The garage's sides (x); both 0 without one. The driveway runs from the pavement to it.
	var fltGarage0: float = 0.0
	var fltGarage1: float = 0.0
	## Where the front door, or the foot of the stairs, is (x).
	var fltEntry: float = 0.0
	var intRoof: int = Roof.HIP
	## A pool in the back yard (x, z, width, depth; no width: none).
	var rctPool: Rect2 = Rect2()
	var bolFence: bool = false

	## A roll of its own, 0 to 1.
	func roll(intSalt: int) -> float:
		return CitySettings.rand01([intSeed, intSalt])

	func has_garage() -> bool:
		return fltGarage1 > fltGarage0

	func spot(fltX: float, fltZ: float) -> Vector2:
		return vc2Door + vc2Along * fltX + vc2Back * fltZ

	func area(fltFromX: float, fltToX: float, fltFromZ: float, fltToZ: float) -> PackedVector2Array:
		return PackedVector2Array([spot(fltFromX, fltFromZ), spot(fltToX, fltFromZ), spot(fltToX, fltToZ), spot(fltFromX, fltToZ)])

	## How far back the yard goes (z).
	func depth() -> float:
		var fltFar: float = 0.0
		for vc2P: Vector2 in pckLot:
			fltFar = maxf(fltFar, (vc2P - vc2Door).dot(vc2Back))
		return fltFar

	## The ground the house covers.
	func outline() -> PackedVector2Array:
		return area(fltX0, fltX1, fltFront, fltRear)

	## Where the driveway is (x), from the pavement to the house. A Keys home's car stands beside the stairs.
	func drive() -> Vector2:
		if has_garage():
			return Vector2(fltGarage0 + 0.3, fltGarage1 - 0.3)
		if not bolKeys:
			return Vector2.ZERO
		var fltRight: float = fltX1 - fltEntry
		return Vector2(fltX1 - 3.2, fltX1 - 0.3) if fltRight > fltEntry - fltX0 else Vector2(fltX0 + 0.3, fltX0 + 3.2)

	## True if something fltR metres round has room in the yard at (x, z): off the house, driveway, path and pool.
	func is_clear(fltX: float, fltZ: float, fltR: float) -> bool:
		var vc2Drive: Vector2 = drive()
		if fltX > fltX0 - fltR and fltX < fltX1 + fltR and fltZ > fltFront - fltR and fltZ < fltRear + fltR:
			return false
		if vc2Drive != Vector2.ZERO and fltZ < fltFront and fltX > vc2Drive.x - fltR and fltX < vc2Drive.y + fltR:
			return false
		if fltZ < fltFront and fltX > minf(0.0, fltEntry) - fltR - 0.8 and fltX < maxf(0.0, fltEntry) + fltR + 0.8:
			return false
		if rctPool.size.x > 0.0 and rctPool.grow(fltR + 0.5).has_point(Vector2(fltX, fltZ)):
			return false
		return CityGeom.contains_convex(pckLot, spot(fltX, fltZ))


## True for a district laid out as homes in yards.
static func is_homes(intStyle: int) -> bool:
	return intStyle == CityDistrictStyle.Style.SUBURB or intStyle == CityDistrictStyle.Style.KEYS


static func lot_height(intStyle: int) -> float:
	return FLT_KEYS_HEIGHT if intStyle == CityDistrictStyle.Style.KEYS else FLT_SUBURB_HEIGHT


## Turns a house lot that no house fits in, or that has no street, into a garden (CityAddresses calls it once the door is known).
static func settle(objData: CityCellData, objLot: CityCellData.Lot) -> void:
	if objLot.bolOnStreet and home(objData, objLot) != null:
		return
	objLot.intType = CityCellData.LotType.PARK
	objLot.fltHeight = 0.0
	objLot.strAddress = ""
	objLot.strStreet = ""
	objLot.bolOnStreet = false


## The house on a LotType.HOUSE lot that has its door, or null if there is no room for one.
static func home(objData: CityCellData, objLot: CityCellData.Lot) -> Home:
	var pckYard: PackedVector2Array = CityGeom.positive(objLot.pckPolygon)
	var objHome: Home = Home.new()
	objHome.bolKeys = objData.intStyle == CityDistrictStyle.Style.KEYS
	objHome.pckLot = pckYard
	objHome.vc2Door = objLot.vc2Door
	objHome.intSeed = CitySettings.hash_ints([objData.intSeed, 960, roundi(objLot.vc2Door.x * 10.0), roundi(objLot.vc2Door.y * 10.0)])
	if not _face(objHome):
		return null
	var pckIn: PackedVector2Array = CityGeom.inset_convex(pckYard, FLT_SIDE)
	if pckIn.size() < 3:
		return null
	var vc2Wide: Vector2 = VC2_KEYS_WIDE if objHome.bolKeys else VC2_SUBURB_WIDE
	for vc2Try: Vector2 in ARR_KEYS_TRY if objHome.bolKeys else ARR_SUBURB_TRY:
		var vc2Near: Vector2 = _span(objHome, pckIn, vc2Try.x)
		var vc2Far: Vector2 = _span(objHome, pckIn, vc2Try.x + vc2Try.y)
		var fltFrom: float = maxf(vc2Near.x, vc2Far.x)
		var fltRoom: float = minf(vc2Near.y, vc2Far.y) - fltFrom
		if fltRoom < vc2Wide.x:
			continue
		var fltWide: float = minf(fltRoom, lerpf(vc2Wide.y * 0.8, vc2Wide.y, objHome.roll(1)))
		objHome.fltX0 = fltFrom + (fltRoom - fltWide) * lerpf(0.25, 0.75, objHome.roll(2))
		objHome.fltX1 = objHome.fltX0 + fltWide
		objHome.fltFront = vc2Try.x
		objHome.fltRear = vc2Try.x + vc2Try.y
		_arrange(objHome)
		return objHome
	return null


## The yard's edge that the door is in: which way is along it and which way is back. False on a bad outline.
static func _face(objHome: Home) -> bool:
	var fltBest: float = INF
	var intCount: int = objHome.pckLot.size()
	for intI: int in range(intCount):
		var vc2A: Vector2 = objHome.pckLot[intI]
		var vc2B: Vector2 = objHome.pckLot[(intI + 1) % intCount]
		if vc2A.distance_squared_to(vc2B) < 4.0:
			continue
		var fltD: float = CityGeom.closest_on_segment(objHome.vc2Door, vc2A, vc2B).distance_squared_to(objHome.vc2Door)
		if fltD < fltBest:
			fltBest = fltD
			objHome.vc2Along = (vc2B - vc2A).normalized()
			objHome.vc2Back = Vector2(-objHome.vc2Along.y, objHome.vc2Along.x)
	return fltBest < 0.25


## From where to where (x) a line at depth fltZ is inside pckIn; nothing if it misses.
static func _span(objHome: Home, pckIn: PackedVector2Array, fltZ: float) -> Vector2:
	var vc2On: Vector2 = objHome.spot(0.0, fltZ)
	var pckLine: PackedVector2Array = CityGeom.clip_line_convex(vc2On, objHome.vc2Along, pckIn)
	if pckLine.size() < 2:
		return Vector2(INF, -INF)
	var fltP: float = (pckLine[0] - vc2On).dot(objHome.vc2Along)
	var fltQ: float = (pckLine[1] - vc2On).dot(objHome.vc2Along)
	return Vector2(minf(fltP, fltQ), maxf(fltP, fltQ))


## The garage, the way in, the roof, the pool and the fence.
static func _arrange(objHome: Home) -> void:
	var fltWide: float = objHome.fltX1 - objHome.fltX0
	objHome.bolFence = objHome.roll(3) < FLT_FENCES
	if objHome.bolKeys:
		objHome.intRoof = Roof.GABLE
		# The stairs go up near one end of the porch, the car stands by the other.
		objHome.fltEntry = lerpf(objHome.fltX0, objHome.fltX1, 0.2 if objHome.roll(4) < 0.5 else 0.8)
		return
	var fltRoof: float = objHome.roll(5)
	objHome.intRoof = Roof.HIP if fltRoof < 0.5 else (Roof.GABLE if fltRoof < 0.8 else Roof.FLAT)
	var fltGarage: float = 6.0 if fltWide >= 15.0 else 3.8
	var bolRight: bool = objHome.roll(4) < 0.5
	if bolRight:
		objHome.fltGarage1 = objHome.fltX1
		objHome.fltGarage0 = objHome.fltX1 - fltGarage
		objHome.fltEntry = objHome.fltGarage0 - 1.6
	else:
		objHome.fltGarage0 = objHome.fltX0
		objHome.fltGarage1 = objHome.fltX0 + fltGarage
		objHome.fltEntry = objHome.fltGarage1 + 1.6
	if objHome.roll(6) < FLT_POOLS:
		var fltMid: float = (objHome.fltX0 + objHome.fltX1) * 0.5
		var rctPool: Rect2 = Rect2(fltMid - 3.6, objHome.fltRear + 1.8, 7.2, 3.6)
		var bolFits: bool = true
		for vc2Corner: Vector2 in [rctPool.position, rctPool.end, Vector2(rctPool.position.x, rctPool.end.y), Vector2(rctPool.end.x, rctPool.position.y)]:
			var pckIn: PackedVector2Array = CityGeom.inset_convex(objHome.pckLot, 1.0)
			bolFits = bolFits and pckIn.size() >= 3 and CityGeom.contains_convex(pckIn, objHome.spot(vc2Corner.x, vc2Corner.y))
		if bolFits:
			objHome.rctPool = rctPool
