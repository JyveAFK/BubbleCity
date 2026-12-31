class_name CityKiosks
extends RefCounted
## What stands on the leftover corners where an avenue cuts a block at a slant (CityCellData.LotType.KIOSK), by their size: the
## small ones, and any without a street in front, are ventilation plant with steam; the middling ones a news stand, a barber or a
## coffee shop; the large ones a row of shops, a restaurant, or one police station a district at most, with its car outside.
## This only decides (plain data, on the worker, as a district is meshed: CityCellData.arrKiosks); CityKioskMesh builds them, and
## CityClutter sees to the steam, the car and room in front. The fairground's stalls are lots of this type too, but not these.

enum Kind { PLANT, NEWS, BARBER, COFFEE, SHOPS, RESTAURANT, POLICE }

## From this much ground and street front up it is a shop, and from the second pair on a large one: square metres, metres.
const VC2_SHOP: Vector2 = Vector2(45.0, 4.5)
const VC2_LARGE: Vector2 = Vector2(150.0, 11.0)
## The share of districts with a large corner that have a police station on one.
const FLT_POLICE: float = 0.65
## A second wall gets windows from this length up, metres.
const FLT_SIDE: float = 3.5
## How high they are, by Kind, metres.
const ARR_HEIGHT: Array[float] = [2.6, 3.4, 3.5, 3.5, 4.5, 4.7, 4.8]


class Shop:
	extends RefCounted
	var objLot: CityCellData.Lot
	var intKind: int = Kind.PLANT
	var intSeed: int = 0
	## Its outline, and the ends of its front, left and right as you face it.
	var pckWalls: PackedVector2Array
	var vc2Left: Vector2
	var vc2Right: Vector2
	## Its other walls on a street: left end, right end, left end...
	var pckSides: PackedVector2Array = PackedVector2Array()
	## From the front to the kerb, metres.
	var fltKerb: float = 0.0
	## Where steam comes out, and how high over its floor. Set by CityKioskMesh, with the level of the floor.
	var pckVents: PackedVector3Array = PackedVector3Array()
	var fltLevel: float = 0.0
	## Built this much higher on a steep street, so its roof is clear of the ground at the uphill end. Set by CityKioskMesh.
	var fltHigher: float = 0.0

	func front() -> float:
		return vc2Left.distance_to(vc2Right)

	func way_out() -> Vector2:
		return CityKiosks.out_of(vc2Left, vc2Right)

	## A spot in front: fltAlong metres to the right of the front's middle, fltFar out from it.
	func before(fltAlong: float, fltFar: float) -> Vector2:
		return (vc2Left + vc2Right) * 0.5 + (vc2Right - vc2Left).normalized() * fltAlong + way_out() * fltFar

	func height() -> float:
		return ARR_HEIGHT[intKind] + fltHigher

	func roll(intSalt: int) -> float:
		return CitySettings.rand01([intSeed, 850, intSalt])

	func pick(intCount: int, intSalt: int) -> int:
		return CitySettings.hash_ints([intSeed, 851, intSalt]) % intCount


## The way out of a wall whose ends are these, left and right as you face it.
static func out_of(vc2L: Vector2, vc2R: Vector2) -> Vector2:
	var vc2D: Vector2 = (vc2R - vc2L).normalized()
	return Vector2(-vc2D.y, vc2D.x)


static func plan(objData: CityCellData) -> void:
	objData.arrKiosks.clear()
	var objStation: Shop = null
	for objBlock: CityCellData.Block in objData.arrBlocks:
		var arrAlleys: Array[CityCellData.Road] = []
		for objRoad: CityCellData.Road in objData.arrRoads:
			if objRoad.intClass == CityCellData.RoadClass.ALLEY and CityGeom.contains_convex(objBlock.pckPolygon, (objRoad.vc2A + objRoad.vc2B) * 0.5):
				arrAlleys.append(objRoad)
		for intLot: int in range(objBlock.arrLots.size()):
			if not is_one(objBlock.arrLots[intLot]):
				continue
			var objShop: Shop = _make(objData, objBlock, intLot, arrAlleys)
			objData.arrKiosks.append(objShop)
			if objShop.intKind >= Kind.SHOPS and (objStation == null or objShop.front() > objStation.front()):
				objStation = objShop
	if objStation != null and CitySettings.rand01([objData.intSeed, 852]) < FLT_POLICE:
		objStation.intKind = Kind.POLICE


static func is_one(objLot: CityCellData.Lot) -> bool:
	return objLot.intType == CityCellData.LotType.KIOSK and objLot.fltHeight > 0.0 and objLot.intPart < 0 and objLot.intLandmark < 0 \
		and objLot.intWalled < 0 and not objLot.bolTrench and objLot.pckPolygon.size() >= 3


static func _make(objData: CityCellData, objBlock: CityCellData.Block, intLot: int, arrAlleys: Array[CityCellData.Road]) -> Shop:
	var objOut: Shop = Shop.new()
	objOut.objLot = objBlock.arrLots[intLot]
	objOut.intSeed = CitySettings.hash_ints([objData.intSeed, objBlock.vc2iBlock.x, objBlock.vc2iBlock.y, objBlock.intPiece, intLot, 853])
	objOut.pckWalls = CityGeom.positive(objOut.objLot.pckPolygon)
	var intCount: int = objOut.pckWalls.size()
	var fltBest: float = 0.0
	for intI: int in range(intCount):
		# As you face a wall its left end is the next corner round.
		var vc2R: Vector2 = objOut.pckWalls[intI]
		var vc2L: Vector2 = objOut.pckWalls[(intI + 1) % intCount]
		var fltLong: float = vc2L.distance_to(vc2R)
		if fltLong < 1.0:
			continue
		var arrSide: Array = CityClutter._side(objBlock, intLot, (vc2L + vc2R) * 0.5, out_of(vc2L, vc2R), arrAlleys)
		if int(arrSide[0]) != CityClutter.Side.STREET:
			continue
		objOut.pckSides.append_array(PackedVector2Array([vc2L, vc2R]))
		if fltLong > fltBest:
			fltBest = fltLong
			objOut.vc2Left = vc2L
			objOut.vc2Right = vc2R
	if fltBest <= 0.0:
		objOut.vc2Right = objOut.pckWalls[0]
		objOut.vc2Left = objOut.pckWalls[1]
		return objOut
	# The front itself is not one of the other walls.
	for intI: int in range(objOut.pckSides.size() - 2, -1, -2):
		if objOut.pckSides[intI] == objOut.vc2Left or objOut.pckSides[intI].distance_to(objOut.pckSides[intI + 1]) < FLT_SIDE:
			objOut.pckSides.remove_at(intI + 1)
			objOut.pckSides.remove_at(intI)
	var vc2Mid: Vector2 = objOut.before(0.0, 0.0)
	var pckKerb: PackedVector2Array = CityGeom.clip_segment_convex(vc2Mid, vc2Mid + objOut.way_out() * 30.0, objBlock.pckPolygon)
	if not pckKerb.is_empty():
		objOut.fltKerb = vc2Mid.distance_to(pckKerb[pckKerb.size() - 1])
	var fltArea: float = CityGeom.area(objOut.pckWalls)
	if fltArea >= VC2_LARGE.x and fltBest >= VC2_LARGE.y:
		objOut.intKind = Kind.SHOPS if objOut.roll(1) < 0.55 else Kind.RESTAURANT
	elif fltArea >= VC2_SHOP.x and fltBest >= VC2_SHOP.y:
		objOut.intKind = Kind.NEWS + objOut.pick(3, 2)
	return objOut
