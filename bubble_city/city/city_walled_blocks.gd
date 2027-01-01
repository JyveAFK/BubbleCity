class_name CityWalledBlocks
extends RefCounted
## Walled blocks (Jyve, 2026-12-25): now and then a people has a whole block to itself, shut off from
## the street by a ring of interlocked houses, with one building as the gatehouse (the barbican), a
## courtyard behind it and the people's own tower in the middle. This is the data: which districts
## have one (walled_here, from the ids alone) and its lots (plan, in CityLayout.make_cell, once the
## streets, landmarks and subway entrances are final). CityWalledMesh builds the ring and the gate;
## the tower is an ordinary building of the people's (CityPeopleMesh).
##
## The block's own lots are replaced: houses all round with no gaps between them, turn and turn about
## high and low; the gatehouse on one of the longer sides, across a passage wide enough to drive
## through; the tower; and the courtyard in pieces, the one from the gate to the tower paved, the
## others planted. All of them belong to the block's community (Lot.intPeople).

## WING and BASE are the sides of a building over the road (CityCrossings): a house with a bridge
## from it, and one of the two a gate tower stands on.
enum Role { HOUSE, GATE, TOWER, YARD, WING, BASE }

## Sides shorter than this are cut off the block's outline, metres.
const FLT_MIN_SIDE: float = 9.0
## The least the outline can be from its middle to its nearest side, metres.
const FLT_MIN_REACH: float = 16.5
## Corners sharper than this don't take a house (radians).
const FLT_MIN_CORNER: float = 0.95
## The ring stands this much further in than the pavement, so gate towers can stand proud.
const FLT_SET_BACK: float = 0.3
## The most the ground may fall under one house, and under the gatehouse or the tower, metres.
const FLT_HOUSE_FALL: float = 3.0
const FLT_GATE_FALL: float = 1.5
const FLT_TOWER_FALL: float = 3.0
## How far the gatehouse runs into the courtyard past the houses beside it, metres.
const FLT_GATE_DEEPER: float = 2.5
## By CityDistrictStyle.Style: about how high the houses and the tower stand, metres.
const ARR_HOUSES: Array[float] = [22.0, 17.0, 12.5, 12.5, 12.0, 12.0, 14.0]
const ARR_TOWERS: Array[float] = [130.0, 66.0, 48.0, 62.0, 52.0, 56.0, 66.0]
## The gatehouse's height, against the houses'.
const FLT_GATE_HIGH: float = 1.85


## Whether a district is meant to have a walled block (it needs a community in it, and a block that
## suits).
static func walled_here(objLayout: CityLayout, vc2iCell: Vector2i) -> bool:
	return CitySettings.rand01([objLayout.objCommunities.intSeed, 5, vc2iCell.x, vc2iCell.y]) < objLayout.resSettings.fltWalledBlocks


## The gatehouse of a laid out district's walled block, or null.
static func gate_in(objData: CityCellData) -> CityCellData.Lot:
	for objBlock: CityCellData.Block in objData.arrBlocks:
		if objBlock.intType != CityCellData.BlockType.COURTYARD_BLOCK:
			continue
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.intWalled == Role.GATE:
				return objLot
	return null


## What it is called on the map and by the finder.
static func name_of(intPeople: int) -> String:
	return "Walled block (%s)" % CityPeople.STR_NAMES[intPeople].to_lower()


## Turns one block of the district into a walled block, if it is meant to have one.
static func plan(objData: CityCellData, objLayout: CityLayout) -> void:
	if objData.intArea >= 0 or not objData.arrLowSites.is_empty() or CityHomes.is_homes(objData.intStyle) or not walled_here(objLayout, objData.vc2iCell):
		return
	var resOverride: CityCellOverride = objLayout.cell_override(objData.vc2iCell)
	# [roll, block], tried from the lowest roll.
	var arrTry: Array[Array] = []
	for objBlock: CityCellData.Block in objData.arrBlocks:
		if objBlock.intType != CityCellData.BlockType.BUILDINGS and objBlock.intType != CityCellData.BlockType.PLAZA:
			continue
		if objBlock.bolWet or objLayout.block_override(objData.vc2iCell, objBlock.vc2iBlock) != null:
			continue
		if objLayout.objCommunities.block_people(objData, objBlock, resOverride) == CityPeople.Kind.HUMAN:
			continue
		arrTry.append([CitySettings.rand01([objData.intSeed, 640, objBlock.vc2iBlock.x, objBlock.vc2iBlock.y, objBlock.intPiece]), objBlock])
	arrTry.sort_custom(func(arrA: Array, arrB: Array) -> bool: return float(arrA[0]) < float(arrB[0]))
	for arrOne: Array in arrTry:
		var objBlock: CityCellData.Block = arrOne[1]
		if _enclose(objData, objLayout, objBlock, objLayout.objCommunities.block_people(objData, objBlock, resOverride)):
			return


# ---------------------------------------------------------------- one block

static func _enclose(objData: CityCellData, objLayout: CityLayout, objBlock: CityCellData.Block, intPeople: int) -> bool:
	var pckArea: PackedVector2Array = CityGeom.inset_convex(objBlock.pckPolygon, objLayout.resSettings.fltPavementWidth + FLT_SET_BACK)
	if pckArea.size() < 3:
		return false
	var pckRing: PackedVector2Array = _outline(pckArea)
	if pckRing.size() < 3 or CityGeom.area(pckRing) < CityGeom.area(pckArea) * 0.9:
		return false
	var fltReach: float = _reach(pckRing)
	if fltReach < FLT_MIN_REACH or not _free(objData, objBlock, pckRing):
		return false
	var intSeed: int = CitySettings.hash_ints([objData.intSeed, 641, objBlock.vc2iBlock.x, objBlock.vc2iBlock.y, objBlock.intPiece])
	var intStyle: int = clampi(objData.intStyle, 0, ARR_HOUSES.size() - 1)
	var fltDeep: float = clampf(fltReach * 0.3, 6.0, 14.0)
	var pckYard: PackedVector2Array = CityGeom.inset_convex(pckRing, fltDeep)
	if pckYard.size() < 3:
		return false
	var vc2Mid: Vector2 = CityGeom.centroid(pckYard)
	var fltHouses: float = ARR_HOUSES[intStyle] * lerpf(0.9, 1.15, CitySettings.rand01([intSeed, 1]))
	var fltGateWide: float = clampf(fltDeep * 1.6, 11.5, 20.0)
	# Its half of a side, a corner's house included, on each side of the gate.
	var fltBeside: float = fltDeep * 0.5 + 6.0
	var intGate: int = _gate_side(pckRing, fltGateWide + fltBeside * 2.0, intSeed)
	if intGate < 0:
		return false

	var arrLots: Array[CityCellData.Lot] = []
	var intCount: int = 0
	var fltGateAt: float = 0.0
	var objGate: CityCellData.Lot = null
	for intSide: int in range(pckRing.size()):
		var vc2A: Vector2 = pckRing[intSide]
		var vc2B: Vector2 = pckRing[(intSide + 1) % pckRing.size()]
		var fltLong: float = vc2A.distance_to(vc2B)
		var vc2Along: Vector2 = (vc2B - vc2A) / fltLong
		var vc2Out: Vector2 = Vector2(vc2Along.y, -vc2Along.x)
		var pckStrip: PackedVector2Array = _strip(pckRing, intSide, fltDeep)
		# Runs of houses along the side as [from, to]; the gatehouse splits its side in two.
		var arrRuns: Array[Vector2] = [Vector2(0.0, fltLong)]
		if intSide == intGate:
			# In line with the middle of the courtyard, or as near as there is room for.
			fltGateAt = clampf((vc2Mid - vc2A).dot(vc2Along), fltBeside + fltGateWide * 0.5, fltLong - fltBeside - fltGateWide * 0.5)
			arrRuns = [Vector2(0.0, fltGateAt - fltGateWide * 0.5), Vector2(fltGateAt + fltGateWide * 0.5, fltLong)]
			var vc2Left: Vector2 = vc2A + vc2Along * arrRuns[0].y
			var vc2Right: Vector2 = vc2A + vc2Along * arrRuns[1].x
			var vc2In: Vector2 = -vc2Out * (fltDeep + FLT_GATE_DEEPER)
			objGate = _lot(Role.GATE, PackedVector2Array([vc2Left, vc2Right, vc2Right + vc2In, vc2Left + vc2In]), vc2Out, intPeople)
			objGate.vc2Door = vc2A + vc2Along * fltGateAt
			objGate.fltHeight = fltHouses * FLT_GATE_HIGH
			objGate.fltLit = 0.5
			if _fall(objData, objGate.pckPolygon) > FLT_GATE_FALL:
				return false
		for vc2Run: Vector2 in arrRuns:
			var arrCuts: Array[float] = _cuts(vc2Run, vc2Run.x <= 0.0, vc2Run.y >= fltLong, fltDeep)
			var objLast: CityCellData.Lot = null
			for intI: int in range(arrCuts.size() - 1):
				var pckHouse: PackedVector2Array = CityGeom.clip_half_plane(pckStrip, vc2Along, vc2Along.dot(vc2A) + arrCuts[intI + 1])
				pckHouse = CityGeom.clip_half_plane(pckHouse, -vc2Along, -vc2Along.dot(vc2A) - arrCuts[intI])
				if pckHouse.size() < 3 or CityGeom.area(pckHouse) < 14.0 or _fall(objData, pckHouse) > FLT_HOUSE_FALL:
					return false
				var objHouse: CityCellData.Lot = _lot(Role.HOUSE, pckHouse, vc2Out, intPeople)
				objHouse.vc2Door = vc2A + vc2Along * ((arrCuts[intI] + arrCuts[intI + 1]) * 0.5)
				var fltRoll: float = CitySettings.rand01([intSeed, 10 + intCount])
				objHouse.fltHeight = fltHouses * (lerpf(1.14, 1.34, fltRoll) if intCount % 2 == 1 else lerpf(0.76, 0.92, fltRoll))
				objHouse.fltLit = lerpf(0.25, 0.8, CitySettings.rand01([intSeed, 200 + intCount]))
				if CitySettings.rand01([intSeed, 400 + intCount]) < 0.25:
					objHouse.intType = CityCellData.LotType.SHOP
				# The house beside it on the same side, so the two can be locked together.
				if objLast != null:
					objHouse.vc2Beside.x = objLast.fltHeight
					objLast.vc2Beside.y = objHouse.fltHeight
				objLast = objHouse
				arrLots.append(objHouse)
				intCount += 1
	arrLots.append(objGate)

	var vc2Front: Vector2 = objGate.vc2Front
	var vc2Side: Vector2 = Vector2(-vc2Front.y, vc2Front.x)
	var fltHalf: float = _tower_half(pckYard, vc2Mid, vc2Front, vc2Side)
	if fltHalf <= 0.0:
		return false
	var pckTower: PackedVector2Array = CityGeom.positive(PackedVector2Array([vc2Mid + (vc2Front + vc2Side) * fltHalf, vc2Mid + (vc2Front - vc2Side) * fltHalf,
		vc2Mid - (vc2Front + vc2Side) * fltHalf, vc2Mid - (vc2Front - vc2Side) * fltHalf]))
	if _fall(objData, pckTower) > FLT_TOWER_FALL:
		return false
	var objTower: CityCellData.Lot = _lot(Role.TOWER, pckTower, vc2Front, intPeople)
	objTower.vc2Door = vc2Mid + vc2Front * fltHalf
	objTower.fltHeight = clampf(ARR_TOWERS[intStyle] * lerpf(0.85, 1.3, CitySettings.rand01([intSeed, 2])), fltHouses * 2.6, fltHalf * 11.0)
	objTower.fltLit = lerpf(0.35, 0.65, CitySettings.rand01([intSeed, 3]))
	arrLots.append(objTower)
	arrLots.append_array(_yard(pckYard, vc2Mid, vc2Front, fltHalf, objGate, fltGateWide, intPeople))

	for intI: int in range(arrLots.size()):
		arrLots[intI].intIndex = intI
	objBlock.arrLots = arrLots
	objBlock.intType = CityCellData.BlockType.COURTYARD_BLOCK
	return true


static func _lot(intRole: int, pckPolygon: PackedVector2Array, vc2Front: Vector2, intPeople: int) -> CityCellData.Lot:
	var objOut: CityCellData.Lot = CityCellData.Lot.new()
	objOut.intWalled = intRole
	objOut.pckPolygon = CityGeom.positive(pckPolygon)
	objOut.vc2Front = vc2Front
	objOut.intPeople = intPeople
	objOut.intType = CityCellData.LotType.MIDRISE
	return objOut


## The courtyard round the tower: the way in from the gate, paved, and the rest, planted where it is
## wide enough.
static func _yard(pckYard: PackedVector2Array, vc2Mid: Vector2, vc2Front: Vector2, fltHalf: float, objGate: CityCellData.Lot, fltGateWide: float,
		intPeople: int) -> Array[CityCellData.Lot]:
	var arrOut: Array[CityCellData.Lot] = []
	var vc2Side: Vector2 = Vector2(-vc2Front.y, vc2Front.x)
	var fltFront: float = vc2Front.dot(vc2Mid)
	var fltSide: float = vc2Side.dot(vc2Mid)
	var fltGate: float = vc2Side.dot(objGate.vc2Door)
	var pckAhead: PackedVector2Array = CityGeom.clip_half_plane(pckYard, -vc2Front, -(fltFront + fltHalf))
	var pckLevel: PackedVector2Array = CityGeom.clip_half_plane(CityGeom.clip_half_plane(pckYard, vc2Front, fltFront + fltHalf), -vc2Front, -(fltFront - fltHalf))
	var fltPath: float = fltGateWide * 0.5 + 0.5
	var arrPieces: Array[PackedVector2Array] = [
		CityGeom.clip_half_plane(CityGeom.clip_half_plane(pckAhead, vc2Side, fltGate + fltPath), -vc2Side, -(fltGate - fltPath)),
		CityGeom.clip_half_plane(pckAhead, vc2Side, fltGate - fltPath),
		CityGeom.clip_half_plane(pckAhead, -vc2Side, -(fltGate + fltPath)),
		CityGeom.clip_half_plane(pckLevel, vc2Side, fltSide - fltHalf),
		CityGeom.clip_half_plane(pckLevel, -vc2Side, -(fltSide + fltHalf)),
		CityGeom.clip_half_plane(pckYard, vc2Front, fltFront - fltHalf),
	]
	for intI: int in range(arrPieces.size()):
		if arrPieces[intI].size() < 3 or CityGeom.area(arrPieces[intI]) < 1.0:
			continue
		var objPiece: CityCellData.Lot = _lot(Role.YARD, arrPieces[intI], vc2Front, intPeople)
		objPiece.intType = CityCellData.LotType.PLAZA if intI == 0 or _reach(arrPieces[intI]) < 3.2 else CityCellData.LotType.COURTYARD
		arrOut.append(objPiece)
	return arrOut


# ---------------------------------------------------------------- shapes

## The outline with its short sides and its nearly straight corners taken out; empty if what is left
## has a corner too sharp for a house.
static func _outline(pckArea: PackedVector2Array) -> PackedVector2Array:
	var pckOut: PackedVector2Array = CityGeom.positive(pckArea)
	while pckOut.size() > 3:
		var intShort: int = -1
		var fltShort: float = FLT_MIN_SIDE
		var intDrop: int = -1
		for intI: int in range(pckOut.size()):
			var fltSide: float = pckOut[intI].distance_to(pckOut[(intI + 1) % pckOut.size()])
			if fltSide < fltShort:
				fltShort = fltSide
				intShort = intI
			if _corner_area(pckOut, intI) < 0.5:
				intDrop = intI
		if intDrop < 0 and intShort >= 0:
			# Whichever of its two ends takes less ground with it.
			var intEnd: int = (intShort + 1) % pckOut.size()
			intDrop = intShort if _corner_area(pckOut, intShort) < _corner_area(pckOut, intEnd) else intEnd
		if intDrop < 0:
			break
		pckOut.remove_at(intDrop)
	for intI: int in range(pckOut.size()):
		var vc2Back: Vector2 = pckOut[(intI + pckOut.size() - 1) % pckOut.size()] - pckOut[intI]
		var vc2On: Vector2 = pckOut[(intI + 1) % pckOut.size()] - pckOut[intI]
		if absf(vc2Back.angle_to(vc2On)) < FLT_MIN_CORNER or vc2On.length() < FLT_MIN_SIDE:
			return PackedVector2Array()
	return pckOut


## What taking a corner out of an outline takes off it, square metres.
static func _corner_area(pckPoly: PackedVector2Array, intAt: int) -> float:
	var vc2P: Vector2 = pckPoly[intAt]
	var vc2Back: Vector2 = pckPoly[(intAt + pckPoly.size() - 1) % pckPoly.size()] - vc2P
	return absf(vc2Back.cross(pckPoly[(intAt + 1) % pckPoly.size()] - vc2P)) * 0.5


## How far in from its sides an outline goes.
static func _reach(pckPoly: PackedVector2Array) -> float:
	var fltLow: float = 0.0
	var fltHigh: float = 120.0
	for intI: int in range(12):
		var fltTry: float = (fltLow + fltHigh) * 0.5
		if CityGeom.inset_convex(pckPoly, fltTry).size() >= 3:
			fltLow = fltTry
		else:
			fltHigh = fltTry
	return fltLow


## The ground of one side of the ring: what is within fltDeep of that side and nearer to it than to
## any other, so houses meet along the line that halves each corner.
static func _strip(pckRing: PackedVector2Array, intSide: int, fltDeep: float) -> PackedVector2Array:
	var arrOut: Array[Vector2] = []
	var arrFar: Array[float] = []
	for intI: int in range(pckRing.size()):
		var vc2D: Vector2 = (pckRing[(intI + 1) % pckRing.size()] - pckRing[intI]).normalized()
		var vc2Out: Vector2 = Vector2(vc2D.y, -vc2D.x)
		arrOut.append(vc2Out)
		arrFar.append(vc2Out.dot(pckRing[intI]))
	var pckOut: PackedVector2Array = CityGeom.clip_half_plane(pckRing, -arrOut[intSide], fltDeep - arrFar[intSide])
	for intI: int in range(pckRing.size()):
		if intI != intSide:
			pckOut = CityGeom.clip_half_plane(pckOut, arrOut[intI] - arrOut[intSide], arrFar[intI] - arrFar[intSide])
	return pckOut


## Where one house ends and the next starts along a run, its ends included. A house on a corner gets
## more of the street, as it narrows towards the courtyard.
static func _cuts(vc2Run: Vector2, bolCornerFrom: bool, bolCornerTo: bool, fltDeep: float) -> Array[float]:
	var fltHouse: float = clampf(fltDeep * 0.95, 7.0, 12.0)
	var fltFrom: float = fltDeep * 0.5 if bolCornerFrom else 0.0
	var fltTo: float = fltDeep * 0.5 if bolCornerTo else 0.0
	var fltLeft: float = vc2Run.y - vc2Run.x - fltFrom - fltTo
	var intHouses: int = maxi(1, roundi(fltLeft / fltHouse))
	var arrOut: Array[float] = [vc2Run.x]
	for intI: int in range(1, intHouses):
		arrOut.append(vc2Run.x + fltFrom + fltLeft * float(intI) / float(intHouses))
	arrOut.append(vc2Run.y)
	return arrOut


## A side with room for the gatehouse: one of the longer ones, by the seed. -1: none.
static func _gate_side(pckRing: PackedVector2Array, fltNeeds: float, intSeed: int) -> int:
	var fltLongest: float = 0.0
	for intI: int in range(pckRing.size()):
		fltLongest = maxf(fltLongest, pckRing[intI].distance_to(pckRing[(intI + 1) % pckRing.size()]))
	var arrFit: Array[int] = []
	for intI: int in range(pckRing.size()):
		var fltSide: float = pckRing[intI].distance_to(pckRing[(intI + 1) % pckRing.size()])
		if fltSide >= maxf(fltNeeds, fltLongest * 0.7):
			arrFit.append(intI)
	return arrFit[CitySettings.hash_ints([intSeed, 4]) % arrFit.size()] if not arrFit.is_empty() else -1


## Half the tower's width: about two fifths of the way out to the houses, with room to walk all
## round it. 0: no room.
static func _tower_half(pckYard: PackedVector2Array, vc2Mid: Vector2, vc2Front: Vector2, vc2Side: Vector2) -> float:
	var pckClear: PackedVector2Array = CityGeom.inset_convex(pckYard, FLT_GATE_DEEPER + 2.0)
	var fltHalf: float = clampf(_reach(pckYard) * 0.44, 5.0, 17.0)
	while fltHalf >= 4.8:
		var bolFits: bool = pckClear.size() >= 3
		for vc2Corner: Vector2 in [vc2Front + vc2Side, vc2Front - vc2Side, -vc2Front - vc2Side, vc2Side - vc2Front]:
			bolFits = bolFits and CityGeom.contains_convex(pckClear, vc2Mid + vc2Corner * fltHalf)
		if bolFits:
			return fltHalf
		fltHalf *= 0.93
	return 0.0


## How much the ground falls across an outline, metres.
static func _fall(objData: CityCellData, pckPoly: PackedVector2Array) -> float:
	var fltLow: float = INF
	var fltHigh: float = -INF
	for vc2P: Vector2 in pckPoly:
		var fltG: float = CityGen.ground_height(objData.fltOriginX + vc2P.x, objData.fltOriginZ + vc2P.y)
		fltLow = minf(fltLow, fltG)
		fltHigh = maxf(fltHigh, fltG)
	return fltHigh - fltLow


## True if nothing else has taken any of the block: no alley through it, no landmark, no highway, and
## no lot cleared away for a subway entrance.
static func _free(objData: CityCellData, objBlock: CityCellData.Block, pckRing: PackedVector2Array) -> bool:
	for objRoad: CityCellData.Road in objData.arrRoads:
		if objRoad.intClass == CityCellData.RoadClass.ALLEY and CityGeom.contains_convex(objBlock.pckPolygon, (objRoad.vc2A + objRoad.vc2B) * 0.5):
			return false
	for pckArea: PackedVector2Array in objData.arrCorridors:
		if not Geometry2D.intersect_polygons(pckRing, pckArea).is_empty():
			return false
	var arrGrown: Array[PackedVector2Array] = []
	for objLot: CityCellData.Lot in objBlock.arrLots:
		if objLot.intLandmark >= 0 or objLot.intPart >= 0:
			return false
		# The gaps between the lots, and a little over.
		arrGrown.append(CityGeom.positive(objLot.pckPolygon))
	var rctBox: Rect2 = CityHighwayStreets.box(pckRing)
	var intAsked: int = 0
	var intBare: int = 0
	var fltZ: float = rctBox.position.y + 2.0
	while fltZ < rctBox.end.y:
		var fltX: float = rctBox.position.x + 2.0
		while fltX < rctBox.end.x:
			var vc2P: Vector2 = Vector2(fltX, fltZ)
			fltX += 4.0
			if not CityGeom.contains_convex(pckRing, vc2P):
				continue
			intAsked += 1
			var bolTaken: bool = true
			for pckLot: PackedVector2Array in arrGrown:
				if CityGeom.contains_convex(pckLot, vc2P) or CityGeom.closest_on_boundary(pckLot, vc2P).distance_to(vc2P) < 0.9:
					bolTaken = false
					break
			if bolTaken:
				intBare += 1
		fltZ += 4.0
	return intAsked > 0 and float(intBare) / float(intAsked) < 0.03
