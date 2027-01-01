class_name CityAddresses
extends RefCounted
## The city's addresses and pizza shops (M6, bubble_city/docs/DESIGN.md 9): which door each building has, its
## house number and street, and which one in a neighbourhood is a pizza shop. Worked out at the
## end of CityLayout.make_cell from the finished layout, so a door is always on a road that is
## really there. Plain data and pure functions, safe on worker threads.
##
## - A lot's stable id is its district, block, piece and lot number (Address.id()): it stays the
##   same for a seed whatever else is built, so an order can keep it.
## - House numbers run along a road the same way in every district it passes, odd on one side
##   and even on the other. Lots too narrow for a number each share it: 14, 14b, 14c.
## - Lots in the middle of a deep block have a door too, but no street in front of it
##   (Lot.bolOnStreet is false); pick() leaves them out.

## Metres of road per house number (each side).
const FLT_NUMBER_STEP: float = 14.0
## A door counts as on its street when the road's edge is this close past the pavement, metres.
const FLT_STREET_REACH: float = 2.5
## A golf club orders as often as this many ordinary doors.
const INT_CLUB_ORDERS: int = 12
const STR_SUFFIXES: String = "bcdefghjkmnpqrstuvwxyz"


## One door, on its own (what an order needs to know).
class Address:
	extends RefCounted
	var vc2iCell: Vector2i
	var vc2iBlock: Vector2i
	var intPiece: int = 0
	var intLot: int = 0
	## "14 Carrer Nòria", and the district's style name.
	var strAddress: String = ""
	var strDistrict: String = ""
	## The door, world metres, and the way out of it (x, z).
	var fltX: float = 0.0
	var fltZ: float = 0.0
	## How far over the ground it is, for a roof or a spot in the drains (MissionRunner).
	var fltRise: float = 0.0
	var vc2Out: Vector2 = Vector2.RIGHT
	var intLotType: int = 0
	var bolPizza: bool = false
	## A golf course's clubhouse.
	var bolClub: bool = false
	## Inside a graveyard (CityGraveyard): no way to the door for a big vehicle.
	var bolGrave: bool = false
	## What it is of a whole landmark district (CityLandmarkAreas.Part), or -1.
	var intPart: int = -1
	## It doesn't stay where it is (BlimpDeck): no way there by road, and markers follow it.
	var bolMoves: bool = false
	## Whose building it is (CityPeople.Kind).
	var intPeople: int = 0

	## The same text for the same building, always.
	func id() -> String:
		return "%d,%d/%d,%d,%d/%d" % [vc2iCell.x, vc2iCell.y, vc2iBlock.x, vc2iBlock.y, intPiece, intLot]


# ---------------------------------------------------------------- making them

## Gives every building in the district its door and address, and marks the pizza shop if the
## district has one.
static func assign(objData: CityCellData, objLayout: CityLayout) -> void:
	var arrRoads: Array[CityCellData.Road] = []
	for objRoad: CityCellData.Road in objData.arrRoads:
		if objRoad.intDeck == CityCellData.Deck.GROUND and not objRoad.bolOneWay and objRoad.strName != "":
			arrRoads.append(objRoad)
	# The border roads the neighbours draw run along this district's blocks too.
	for objRoad: CityCellData.Road in objData.arrVirtualRoads:
		if objRoad.intBorderEdge >= 0 and objRoad.strName != "":
			arrRoads.append(objRoad)
	var fltReach: float = objLayout.resSettings.fltPavementWidth + FLT_STREET_REACH
	# "road id:number" -> how many buildings have it.
	var dicUsed: Dictionary[String, int] = {}
	for objBlock: CityCellData.Block in objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if not has_building(objLot):
				continue
			_address(objData, objLayout, objLot, arrRoads, fltReach, dicUsed)
			if objLot.intType == CityCellData.LotType.HOUSE:
				CityHomes.settle(objData, objLot)
	_mark_pizza_shop(objData, objLayout)


static func has_building(objLot: CityCellData.Lot) -> bool:
	return objLot.fltHeight > 0.0 and not objLot.bolTrench and objLot.intWalled != CityWalledBlocks.Role.GATE \
		and objLot.intWalled != CityWalledBlocks.Role.BASE and (objLot.intPart < 0 or CityLandmarkAreas.ARR_HOMES.has(objLot.intPart))


static func _address(objData: CityCellData, objLayout: CityLayout, objLot: CityCellData.Lot, arrRoads: Array[CityCellData.Road],
		fltReach: float, dicUsed: Dictionary[String, int]) -> void:
	# A landmark's door is the middle of its front already, and so is one in a walled block; the
	# others get the point nearest a street.
	var bolLandmark: bool = objLot.intLandmark >= 0 or objLot.intPart >= 0 or objLot.intWalled >= 0
	var vc2C: Vector2 = objLot.vc2Door if bolLandmark else CityGeom.centroid(objLot.pckPolygon)
	var objNearest: CityCellData.Road = null
	var vc2OnRoad: Vector2 = vc2C
	var fltBest: float = INF
	for objRoad: CityCellData.Road in arrRoads:
		var vc2Q: Vector2 = CityGeom.closest_on_segment(vc2C, objRoad.vc2A, objRoad.vc2B)
		var fltD: float = vc2Q.distance_to(vc2C) - objRoad.fltWidth * 0.5
		if fltD >= fltBest:
			continue
		# A border road the neighbour draws may be cut away by the water there.
		if objData.bolShore and objRoad.intBorderEdge >= 0 \
				and objLayout.objRegion.is_water(objData.fltOriginX + vc2Q.x, objData.fltOriginZ + vc2Q.y):
			continue
		fltBest = fltD
		objNearest = objRoad
		vc2OnRoad = vc2Q
	if objNearest == null:
		return
	if not bolLandmark:
		objLot.vc2Door = CityGeom.closest_on_boundary(objLot.pckPolygon, vc2OnRoad)
	objLot.bolOnStreet = objLot.vc2Door.distance_to(vc2OnRoad) - objNearest.fltWidth * 0.5 <= fltReach \
		or objLot.intPart == CityLandmarkAreas.Part.CLUBHOUSE or CityLandmarkAreas.ARR_INSIDE.has(objLot.intPart) # Behind its forecourt, or a graveyard's wall.
	# Always read the road the same way round (west to east), so the districts on both sides of
	# it number it alike.
	var vc2Dir: Vector2 = objNearest.direction()
	if vc2Dir.x < 0.0 or (vc2Dir.x == 0.0 and vc2Dir.y < 0.0):
		vc2Dir = -vc2Dir
	# Along the road in world metres, so numbers carry on across districts.
	var fltAlong: float = (objData.fltOriginX + objLot.vc2Door.x) * vc2Dir.x + (objData.fltOriginZ + objLot.vc2Door.y) * vc2Dir.y
	var bolLeft: bool = vc2Dir.cross(objLot.vc2Door - objNearest.vc2A) > 0.0
	objLot.intNumber = posmod(floori(fltAlong / FLT_NUMBER_STEP), 500) * 2 + (1 if bolLeft else 2)
	var strKey: String = "%d:%d" % [objNearest.intRoadId, objLot.intNumber]
	var intShared: int = dicUsed.get(strKey, 0)
	dicUsed[strKey] = intShared + 1
	var strSuffix: String = ""
	if intShared > 0:
		strSuffix = STR_SUFFIXES[mini(intShared, STR_SUFFIXES.length()) - 1]
	objLot.strStreet = objNearest.strName
	if CityLandmarkAreas.ARR_INSIDE.has(objLot.intPart):
		if objLot.intPart == CityLandmarkAreas.Part.TOMB:
			dicUsed["tomb"] = int(dicUsed.get("tomb", 0)) + 1
		objLot.strAddress = CityGraveyard.address(objLot, int(dicUsed.get("tomb", 0)))
		return
	objLot.strAddress = "%d%s %s" % [objLot.intNumber, strSuffix, objNearest.strName]


# ---------------------------------------------------------------- pizza shops

## True if this district is the one in its neighbourhood (a square of intPizzaSpacing by
## intPizzaSpacing districts) with the pizza shop. From the ids alone; the district may still
## have no city, and then the neighbourhood has no shop.
static func is_pizza_cell(objLayout: CityLayout, vc2iCell: Vector2i) -> bool:
	var intEvery: int = objLayout.resSettings.intPizzaSpacing
	if intEvery <= 0:
		return false
	var vc2iSquare: Vector2i = Vector2i(floori(float(vc2iCell.x) / float(intEvery)), floori(float(vc2iCell.y) / float(intEvery)))
	var intPick: int = CitySettings.hash_ints([objLayout.intLayoutSeed, 601, vc2iSquare.x, vc2iSquare.y]) % (intEvery * intEvery)
	@warning_ignore("integer_division")
	return vc2iCell == vc2iSquare * intEvery + Vector2i(intPick % intEvery, intPick / intEvery)


## Turns one building on a street into the pizza shop: a shop if there is one, otherwise the
## ground floor of a low building; the nearest to the district's garage, so the two are close by, or
## to its middle without one.
static func _mark_pizza_shop(objData: CityCellData, objLayout: CityLayout) -> void:
	if not is_pizza_cell(objLayout, objData.vc2iCell):
		return
	var vc2By: Vector2 = objData.arrGarages[0].vc2Mid if not objData.arrGarages.is_empty() else objData.vc2Site
	var objBest: CityCellData.Lot = null
	var fltBest: float = INF
	for objBlock: CityCellData.Block in objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if not has_building(objLot) or not objLot.bolOnStreet or objLot.intType == CityCellData.LotType.KIOSK \
					or objLot.intType == CityCellData.LotType.LANDMARK:
				continue
			var fltScore: float = objLot.vc2Door.distance_to(vc2By)
			if objLot.intType != CityCellData.LotType.SHOP:
				# By a garage, being near it comes before being a shop.
				fltScore += 1000.0 + objLot.fltHeight * 10.0 if objData.arrGarages.is_empty() else 40.0 + objLot.fltHeight
			if fltScore < fltBest:
				fltBest = fltScore
				objBest = objLot
	if objBest != null:
		objBest.bolPizza = true
		if objBest.intType == CityCellData.LotType.HOUSE:
			# Among homes with no shop, one plot has a shop instead.
			objBest.intType = CityCellData.LotType.SHOP


# ---------------------------------------------------------------- asking for them

## The district's addresses with a door on a street, in a fixed order.
static func of_cell(objData: CityCellData) -> Array[Address]:
	var arrOut: Array[Address] = []
	for objBlock: CityCellData.Block in objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.bolOnStreet and objLot.strAddress != "" and has_building(objLot):
				arrOut.append(_make(objData, objBlock, objLot))
	return arrOut


## The address with this Address.id() in the district it names, or null if it isn't there.
static func find(objData: CityCellData, strId: String) -> Address:
	for objAddress: Address in of_cell(objData):
		if objAddress.id() == strId:
			return objAddress
	return null


## One of the district's addresses, chosen by intRoll (any number), not a kiosk or the pizza
## shop itself; null if it has none.
static func pick(objData: CityCellData, intRoll: int) -> Address:
	var arrFit: Array[Address] = []
	for objAddress: Address in of_cell(objData):
		if objAddress.intLotType != CityCellData.LotType.KIOSK and not objAddress.bolPizza:
			arrFit.append(objAddress)
			if objAddress.bolClub:
				# Hungry golfers: a golf club orders as much as this many others.
				for intI: int in range(INT_CLUB_ORDERS - 1):
					arrFit.append(objAddress)
	return arrFit[posmod(intRoll, arrFit.size())] if not arrFit.is_empty() else null


static func _make(objData: CityCellData, objBlock: CityCellData.Block, objLot: CityCellData.Lot) -> Address:
	var objOut: Address = Address.new()
	objOut.vc2iCell = objData.vc2iCell
	objOut.vc2iBlock = objBlock.vc2iBlock
	objOut.intPiece = objBlock.intPiece
	objOut.intLot = objLot.intIndex
	objOut.strAddress = objLot.strAddress
	objOut.strDistrict = CityDistrictStyle.STR_STYLE_NAMES[objData.intStyle]
	objOut.fltX = objData.fltOriginX + objLot.vc2Door.x
	objOut.fltZ = objData.fltOriginZ + objLot.vc2Door.y
	var vc2Out: Vector2 = objLot.vc2Door - CityGeom.centroid(objLot.pckPolygon)
	objOut.vc2Out = vc2Out.normalized() if vc2Out.length_squared() > 0.0001 else Vector2.RIGHT
	objOut.intLotType = objLot.intType
	objOut.bolPizza = objLot.bolPizza
	objOut.bolClub = objLot.intPart == CityLandmarkAreas.Part.CLUBHOUSE
	if objOut.bolClub:
		objOut.strDistrict = "Golf club"
	objOut.intPart = objLot.intPart
	objOut.bolGrave = CityLandmarkAreas.ARR_INSIDE.has(objLot.intPart)
	if objOut.bolGrave:
		objOut.strDistrict = CityLandmarkAreas.STR_NAMES[CityLandmarkAreas.Area.GRAVEYARD]
	# A landmark is nobody's in particular: whoever lives round it.
	objOut.intPeople = objBlock.intPeople if objLot.intLandmark >= 0 or objLot.intPart >= 0 else objLot.intPeople
	if objOut.bolGrave:
		objOut.intPeople = CityPeople.Kind.UNDEAD
	return objOut
