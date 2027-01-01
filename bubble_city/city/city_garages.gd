class_name CityGarages
extends RefCounted
## Garages in the city: a forecourt with fuel pumps under a canopy on the street, and behind it a shop
## and a bay for repairs. This is the data: which districts have one and where it stands (plan, near
## the end of CityLayout.make_cell). CityGarageMesh builds them; GarageService serves you there.
##
## Every district with a pizza shop has one, as near its middle as it fits, and the shop is the one
## nearest to it: so there is nearly always one by your pizza place. Others have one here and there
## (CitySettings.fltGarages).
##
## It takes a rectangle on the edge of one block, facing its street, like a landmark, and only where
## the ground is nearly level, so you can drive on. Its lot is flat with nothing standing on it, so
## the addresses, trees and drains leave it alone.

## Its ground along the street and back from it, metres: the first that fits.
const ARR_SIZES: Array[Vector2] = [Vector2(32.0, 26.0), Vector2(27.0, 23.0)]
## In its own frame (x along the street, y out of the front), by its size: how deep the building at
## the back is, where the pumps' row is, and how wide the repair bay is, at the +x end.
const FLT_BUILDING: float = 8.5
const FLT_PUMPS: float = 6.5
const FLT_BAY: float = 12.5
## The most the ground may fall across it, metres.
const FLT_FALL: float = 0.9
## A water garage (CityPort finds its spot): its pier out from the shore, the hall at the pier's end, and in that the
## dock a jetski rides into, metres. In its own frame y points out to the open water, 0, 0 is the hall's middle.
const FLT_PIER: float = 52.0
const FLT_PIER_WIDE: float = 18.0
const FLT_HALL: float = 28.0
const FLT_HALL_WIDE: float = 12.0
const FLT_DOCK: float = 12.0
const FLT_DOCK_WIDE: float = 7.0
const FLT_COVER: float = 0.75
const INT_LOT: int = 950


# ---------------------------------------------------------------- where they stand

static func wanted(objLayout: CityLayout, vc2iCell: Vector2i) -> bool:
	return CityAddresses.is_pizza_cell(objLayout, vc2iCell) \
		or CitySettings.rand01([objLayout.intLayoutSeed, 650, vc2iCell.x, vc2iCell.y]) < objLayout.resSettings.fltGarages


static func plan(objData: CityCellData, objLayout: CityLayout) -> void:
	if objData.intArea >= 0 or not objData.arrLowSites.is_empty() or not wanted(objLayout, objData.vc2iCell):
		return
	var bolByShop: bool = CityAddresses.is_pizza_cell(objLayout, objData.vc2iCell)
	# [score, block], tried from the lowest.
	var arrTry: Array[Array] = []
	for objBlock: CityCellData.Block in objData.arrBlocks:
		if objBlock.intType != CityCellData.BlockType.BUILDINGS or objBlock.bolWet or objLayout.block_override(objData.vc2iCell, objBlock.vc2iBlock) != null:
			continue
		if objBlock.arrLots.any(func(objLot: CityCellData.Lot) -> bool: return objLot.intWalled >= 0 or objLot.bolPizza):
			continue
		var fltScore: float = CityGeom.centroid(objBlock.pckPolygon).distance_to(objData.vc2Site) if bolByShop \
			else CitySettings.rand01([objData.intSeed, 651, objBlock.vc2iBlock.x, objBlock.vc2iBlock.y, objBlock.intPiece])
		arrTry.append([fltScore, objBlock])
	arrTry.sort_custom(func(arrA: Array, arrB: Array) -> bool: return float(arrA[0]) < float(arrB[0]))
	for vc2Size: Vector2 in ARR_SIZES:
		for arrOne: Array in arrTry:
			if _place(objData, objLayout, arrOne[1], vc2Size):
				return


## On one side of the block, at its middle or an end. False if there is no room.
static func _place(objData: CityCellData, objLayout: CityLayout, objBlock: CityCellData.Block, vc2Size: Vector2) -> bool:
	var pckArea: PackedVector2Array = CityGeom.inset_convex(objBlock.pckPolygon, objLayout.resSettings.fltPavementWidth)
	if pckArea.size() < 3 or CityGeom.area(pckArea) < vc2Size.x * vc2Size.y:
		return false
	var intSide: int = CitySettings.hash_ints([objData.intSeed, 652, objBlock.vc2iBlock.x, objBlock.vc2iBlock.y])
	for intI: int in range(4):
		var vc2Front: Vector2 = Vector2.RIGHT.rotated(objData.fltGridAngle + PI * 0.5 * float((intSide + intI) % 4))
		var vc2Along: Vector2 = Vector2(vc2Front.y, -vc2Front.x)
		var fltFront: float = -INF
		for vc2P: Vector2 in pckArea:
			fltFront = maxf(fltFront, vc2P.dot(vc2Front))
		# How far the block runs along the street, at the front and at the back of the garage.
		var fltFrom: float = -INF
		var fltTo: float = INF
		for fltBack: float in [0.05, vc2Size.y]:
			var pckLine: PackedVector2Array = CityGeom.clip_line_convex(vc2Front * (fltFront - fltBack), vc2Along, pckArea)
			if pckLine.size() < 2:
				fltTo = -INF
				break
			var fltP: float = pckLine[0].dot(vc2Along)
			var fltQ: float = pckLine[1].dot(vc2Along)
			fltFrom = maxf(fltFrom, minf(fltP, fltQ))
			fltTo = minf(fltTo, maxf(fltP, fltQ))
		if fltTo - fltFrom < vc2Size.x + 0.1:
			continue
		for fltShare: float in [0.0, 1.0, 0.5]:
			var objGarage: CityCellData.Garage = CityCellData.Garage.new()
			objGarage.vc2Mid = vc2Along * lerpf(fltFrom + vc2Size.x * 0.5 + 0.05, fltTo - vc2Size.x * 0.5 - 0.05, fltShare) \
				+ vc2Front * (fltFront - vc2Size.y * 0.5 - 0.05)
			objGarage.vc2Front = vc2Front
			objGarage.vc2Size = vc2Size
			objGarage.objBlock = objBlock
			var pckGround: PackedVector2Array = outline(objGarage)
			if _is_level(objData, pckGround) and _is_free(objData, objBlock, pckGround):
				_take(objData, objBlock, objGarage, pckGround)
				return true
	return false


static func _is_level(objData: CityCellData, pckGround: PackedVector2Array) -> bool:
	var fltLow: float = INF
	var fltHigh: float = -INF
	for vc2P: Vector2 in pckGround:
		var fltHeight: float = CityGen.ground_height(objData.fltOriginX + vc2P.x, objData.fltOriginZ + vc2P.y)
		fltLow = minf(fltLow, fltHeight)
		fltHigh = maxf(fltHigh, fltHeight)
	return fltHigh - fltLow <= FLT_FALL


## True if lots stand nearly all over it (so nothing else has taken it: no subway entrance, no
## highway) and no landmark or alley is on it.
static func _is_free(objData: CityCellData, objBlock: CityCellData.Block, pckGround: PackedVector2Array) -> bool:
	var fltCovered: float = 0.0
	for objLot: CityCellData.Lot in objBlock.arrLots:
		var pckPart: PackedVector2Array = CityGeom.clip_convex(objLot.pckPolygon, pckGround)
		if pckPart.size() < 3:
			continue
		if objLot.intLandmark >= 0 or objLot.intPart >= 0:
			return false
		fltCovered += CityGeom.area(pckPart)
	if fltCovered < CityGeom.area(pckGround) * FLT_COVER:
		return false
	for objRoad: CityCellData.Road in objData.arrRoads:
		if CityGeom.clip_convex(CityGeom.ribbon(objRoad.vc2A, objRoad.vc2B, objRoad.fltWidth), pckGround).size() >= 3:
			return false
	for pckCorridor: PackedVector2Array in objData.arrCorridors:
		if not Geometry2D.intersect_polygons(pckGround, pckCorridor).is_empty():
			return false
	return true


static func _take(objData: CityCellData, objBlock: CityCellData.Block, objGarage: CityCellData.Garage, pckGround: PackedVector2Array) -> void:
	var arrLots: Array[CityCellData.Lot] = []
	for objLot: CityCellData.Lot in objBlock.arrLots:
		if CityGeom.clip_convex(objLot.pckPolygon, pckGround).size() < 3 or CityLandmarks._trim(objLot, pckGround):
			arrLots.append(objLot)
	var objNew: CityCellData.Lot = CityCellData.Lot.new()
	objNew.intIndex = INT_LOT
	objNew.intType = CityCellData.LotType.PARKING
	objNew.pckPolygon = pckGround
	arrLots.append(objNew)
	objBlock.arrLots = arrLots
	objData.arrGarages.append(objGarage)


## The garages on the piers that are left once the highways, airports and sea wall have had their say (call last, when
## the communities are known).
static func add_water_garages(objData: CityCellData) -> void:
	for objPier: CityCellData.Pier in objData.arrPiers:
		if objPier.intKind != CityCellData.PierKind.GARAGE:
			continue
		var objGarage: CityCellData.Garage = CityCellData.Garage.new()
		objGarage.bolWater = true
		objGarage.vc2Mid = objPier.vc2Root + objPier.vc2Dir * (objPier.fltLength - FLT_HALL * 0.5)
		objGarage.vc2Front = objPier.vc2Dir
		objGarage.vc2Size = Vector2(FLT_PIER_WIDE, FLT_HALL)
		objGarage.objBlock = CityCellData.Block.new()
		var fltNearest: float = INF
		for objBlock: CityCellData.Block in objData.arrBlocks:
			var fltFar: float = CityGeom.centroid(objBlock.pckPolygon).distance_to(objPier.vc2Root)
			if objBlock.intType == CityCellData.BlockType.BUILDINGS and fltFar < fltNearest:
				fltNearest = fltFar
				objGarage.objBlock = objBlock
		objData.arrGarages.append(objGarage)


# ---------------------------------------------------------------- what is where on one

static func outline(objGarage: CityCellData.Garage) -> PackedVector2Array:
	var vc2H: Vector2 = objGarage.vc2Size * 0.5
	return CityGeom.positive(PackedVector2Array([objGarage.spot(Vector2(-vc2H.x, -vc2H.y)), objGarage.spot(Vector2(vc2H.x, -vc2H.y)),
		objGarage.spot(vc2H), objGarage.spot(Vector2(-vc2H.x, vc2H.y))]))


## Whether a spot in its own frame is where you stop for fuel, on a water garage: beside the hall, on the deck or
## the water, on either side.
static func at_water_pumps(vc2Local: Vector2) -> bool:
	return absf(vc2Local.x) > FLT_HALL_WIDE * 0.5 and absf(vc2Local.x) < FLT_PIER_WIDE * 0.5 + 6.0 and absf(vc2Local.y) < FLT_HALL * 0.5


## Where you stop for fuel, in its own frame: round the pumps, out to the pavement.
static func pumps(objGarage: CityCellData.Garage) -> Rect2:
	var vc2H: Vector2 = objGarage.vc2Size * 0.5
	return Rect2(-vc2H.x, vc2H.y - FLT_PUMPS - 6.5, vc2H.x * 2.0, FLT_PUMPS + 9.0)


## Where you stop for repairs: in the bay or just outside it.
static func bay(objGarage: CityCellData.Garage) -> Rect2:
	var vc2H: Vector2 = objGarage.vc2Size * 0.5
	if objGarage.bolWater:
		return Rect2(-FLT_HALL_WIDE * 0.5, vc2H.y - FLT_DOCK, FLT_HALL_WIDE, FLT_DOCK + 3.0)
	return Rect2(vc2H.x - FLT_BAY, -vc2H.y, FLT_BAY, vc2H.y * 2.0 - FLT_PUMPS - 6.5)
