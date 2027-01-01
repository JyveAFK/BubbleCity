class_name CityCrossings
extends RefCounted
## Buildings over the road (Jyve, 2026-12-25), both rare and both one people's:
##
## - Bridges: two or three neighbouring blocks of a community joined by a building of a couple of
##   floors across the street between each two, from a tall house on one side to one on the other.
## - Gate towers, rarer still: a gatehouse the street runs through, where it comes into the
##   community. The buildings at its sides are the bases, and a tower stands on the floors between
##   them, over the road.
##
## This is the data: which districts are meant to have them (bridged_here, gate_here, from the ids
## alone) and where they stand (plan, in CityLayout.make_cell, once the streets, landmarks and
## walled blocks are final). CityCrossingMesh builds them.
##
## Each stands on a lot of its own on either side of a street of the district's own grid (never a
## border road, which another district half draws), cut out of the lots there as a landmark's is.
## Its underside is at least FLT_CLEAR over the road, so traffic and the hoverbike pass below.

enum Kind { BRIDGE, GATE_TOWER }

const STR_NAMES: Array[String] = ["Bridged blocks", "Gate tower"]
## Lots' indices for these start here, clear of the block's own and of landmarks'.
const INT_FIRST_LOT: int = 950
## The least room over the highest bit of the road, metres.
const FLT_CLEAR: float = 8.5
## The lots start this much further in than the pavement.
const FLT_SET_BACK: float = 0.35
## The most the ground may fall over the whole of one, metres.
const FLT_BRIDGE_FALL: float = 2.0
const FLT_GATE_FALL: float = 1.5
## Along the road: the houses a bridge runs between, and the bridge; and back from the road.
const VC2_HOUSE: Vector2 = Vector2(14.0, 11.0)
const ARR_BRIDGE_WIDE: Array[float] = [6.0, 8.5]
## The bases of a gate tower: along the road, and back from it. The biggest that fits.
const ARR_BASES: Array[Vector2] = [Vector2(19.0, 14.0), Vector2(16.0, 12.0), Vector2(14.0, 10.5)]
## A bridge's own walls, metres (its roof comes on top).
const FLT_BRIDGE_WALLS: float = 7.4
## By CityDistrictStyle.Style: the least and most room under a bridge, and about how high the tower
## on a gate stands over its gatehouse, metres.
const ARR_UNDER: Array[Vector2] = [Vector2(12.0, 26.0), Vector2(9.5, 13.0), Vector2(FLT_CLEAR, 11.0), Vector2(9.0, 13.0), Vector2(9.0, 12.0),
	Vector2(9.0, 12.0), Vector2(9.0, 13.0)]
const ARR_TOWERS: Array[float] = [92.0, 52.0, 40.0, 48.0, 42.0, 44.0, 50.0]
## How far down a street from the district's edge a gate tower may stand, metres.
const FLT_GATE_IN: float = 70.0
## Chance that a third block is joined on.
const FLT_THIRD: float = 0.5


# ---------------------------------------------------------------- which districts

## Whether a district is meant to have joined blocks, or a gate tower (it needs a community on both
## sides of one of its streets, and room). From the ids alone.
static func bridged_here(objLayout: CityLayout, vc2iCell: Vector2i) -> bool:
	return CitySettings.rand01([objLayout.objCommunities.intSeed, 6, vc2iCell.x, vc2iCell.y]) < objLayout.resSettings.fltBridgedBlocks


static func gate_here(objLayout: CityLayout, vc2iCell: Vector2i) -> bool:
	return CitySettings.rand01([objLayout.objCommunities.intSeed, 7, vc2iCell.x, vc2iCell.y]) < objLayout.resSettings.fltGateTowers


## The first of a kind in a laid out district, or null.
static func first_in(objData: CityCellData, intKind: int) -> CityCellData.Crossing:
	for objCrossing: CityCellData.Crossing in objData.arrCrossings:
		if objCrossing.intKind == intKind:
			return objCrossing
	return null


## What it is called on the map and by the finder.
static func name_of(objCrossing: CityCellData.Crossing) -> String:
	return "%s (%s)" % [STR_NAMES[objCrossing.intKind], CityPeople.STR_NAMES[objCrossing.intPeople].to_lower()]


## True if a spot is within fltMargin metres of one, along its road or across it.
static func near(objData: CityCellData, vc2At: Vector2, fltMargin: float) -> bool:
	for objCrossing: CityCellData.Crossing in objData.arrCrossings:
		var vc2Off: Vector2 = vc2At - objCrossing.vc2Mid
		if absf(vc2Off.dot(objCrossing.vc2Front)) < objCrossing.fltWide * 0.5 + fltMargin \
				and absf(vc2Off.dot(objCrossing.across())) < objCrossing.fltHalf + objCrossing.fltBase + fltMargin:
			return true
	return false


# ---------------------------------------------------------------- where they stand

static func plan(objData: CityCellData, objLayout: CityLayout) -> void:
	if objData.intArea >= 0 or not objData.arrLowSites.is_empty() or CityHomes.is_homes(objData.intStyle):
		return
	var bolGate: bool = gate_here(objLayout, objData.vc2iCell)
	var bolBridges: bool = bridged_here(objLayout, objData.vc2iCell)
	if not bolGate and not bolBridges:
		return
	var dicPeople: Dictionary[CityCellData.Block, int] = _peoples_blocks(objData, objLayout)
	if dicPeople.size() < 2:
		return
	if bolGate:
		_plan_gate(objData, objLayout, dicPeople)
	if bolBridges:
		_plan_bridges(objData, objLayout, dicPeople)


## The blocks that could hold a side of one, and whose community each is in.
static func _peoples_blocks(objData: CityCellData, objLayout: CityLayout) -> Dictionary[CityCellData.Block, int]:
	var dicOut: Dictionary[CityCellData.Block, int] = {}
	var resOverride: CityCellOverride = objLayout.cell_override(objData.vc2iCell)
	for objBlock: CityCellData.Block in objData.arrBlocks:
		if objBlock.intType != CityCellData.BlockType.BUILDINGS and objBlock.intType != CityCellData.BlockType.PLAZA:
			continue
		if objBlock.bolWet or objLayout.block_override(objData.vc2iCell, objBlock.vc2iBlock) != null:
			continue
		var intPeople: int = objLayout.objCommunities.block_people(objData, objBlock, resOverride)
		if intPeople != CityPeople.Kind.HUMAN:
			dicOut[objBlock] = intPeople
	return dicOut


## The streets one can stand over: the district's own, on the ground.
static func _streets(objData: CityCellData) -> Array[CityCellData.Road]:
	var arrOut: Array[CityCellData.Road] = []
	for objRoad: CityCellData.Road in objData.arrRoads:
		if objRoad.intClass == CityCellData.RoadClass.STREET and objRoad.intDeck == CityCellData.Deck.GROUND and objRoad.intBorderEdge < 0 \
				and not objRoad.bolCurved and not objRoad.bolOneWay:
			arrOut.append(objRoad)
	return arrOut


static func _plan_gate(objData: CityCellData, objLayout: CityLayout, dicPeople: Dictionary[CityCellData.Block, int]) -> void:
	# [roll, road, from its B end]: every street's two ways in, tried from the lowest roll.
	var arrTry: Array[Array] = []
	for objRoad: CityCellData.Road in _streets(objData):
		for bolFromB: bool in [false, true]:
			var vc2End: Vector2 = objRoad.vc2B if bolFromB else objRoad.vc2A
			if (objRoad.bolDeadB if bolFromB else objRoad.bolDeadA) or CityGeom.closest_on_boundary(objData.pckPolygon, vc2End).distance_to(vc2End) > 4.0:
				continue
			arrTry.append([CitySettings.rand01([objData.intSeed, 650, objRoad.intRoadId, int(bolFromB)]), objRoad, bolFromB])
	arrTry.sort_custom(func(arrA: Array, arrB: Array) -> bool: return float(arrA[0]) < float(arrB[0]))
	for vc2Base: Vector2 in ARR_BASES:
		for arrOne: Array in arrTry:
			var objRoad: CityCellData.Road = arrOne[1]
			var bolFromB: bool = arrOne[2]
			var fltIn: float = 8.0 + vc2Base.x * 0.5
			while fltIn < minf(FLT_GATE_IN, objRoad.length() * 0.6):
				var fltS: float = objRoad.length() - fltIn if bolFromB else fltIn
				fltIn += 3.0
				# It faces out, to whoever is coming in.
				var vc2Front: Vector2 = objRoad.direction() * (1.0 if bolFromB else -1.0)
				var objNew: CityCellData.Crossing = _fit(objData, objLayout, objRoad, fltS, vc2Front, vc2Base, dicPeople, FLT_GATE_FALL)
				if objNew == null:
					continue
				var intSeed: int = CitySettings.hash_ints([objData.intSeed, 651, objRoad.intRoadId])
				objNew.intKind = Kind.GATE_TOWER
				objNew.intSeed = intSeed
				objNew.fltWide = vc2Base.x
				objNew.fltUnder = clampf(objNew.fltHalf * 1.45, 12.0, 15.5)
				# The gatehouse, then the tower on it.
				objNew.fltHeight = (objNew.fltUnder + lerpf(8.0, 10.5, CitySettings.rand01([intSeed, 1]))) / 0.72
				var intStyle: int = clampi(objData.intStyle, 0, ARR_TOWERS.size() - 1)
				objNew.fltTower = minf(ARR_TOWERS[intStyle] * lerpf(0.85, 1.3, CitySettings.rand01([intSeed, 2])), (vc2Base.x - 2.0) * 5.5)
				objNew.fltLit = lerpf(0.4, 0.65, CitySettings.rand01([intSeed, 3]))
				_take(objData, objNew, CityWalledBlocks.Role.BASE)
				return


static func _plan_bridges(objData: CityCellData, objLayout: CityLayout, dicPeople: Dictionary[CityCellData.Block, int]) -> void:
	# [roll, road, metres along it]: every few metres of every street, in a random order.
	var arrTry: Array[Array] = []
	for objRoad: CityCellData.Road in _streets(objData):
		var intSpots: int = floori(objRoad.length() / 9.0)
		for intI: int in range(1, intSpots):
			arrTry.append([CitySettings.rand01([objData.intSeed, 660, objRoad.intRoadId, intI]), objRoad, float(intI) * 9.0])
	arrTry.sort_custom(func(arrA: Array, arrB: Array) -> bool: return float(arrA[0]) < float(arrB[0]))
	var bolThird: bool = CitySettings.rand01([objData.intSeed, 661]) < FLT_THIRD
	var arrJoined: Array[CityCellData.Block] = []
	for intPass: int in range(2 if bolThird else 1):
		for arrOne: Array in arrTry:
			var objRoad: CityCellData.Road = arrOne[1]
			var fltSign: float = 1.0 if CitySettings.rand01([objData.intSeed, 662, objRoad.intRoadId]) < 0.5 else -1.0
			var objNew: CityCellData.Crossing = _fit(objData, objLayout, objRoad, float(arrOne[2]), objRoad.direction() * fltSign, VC2_HOUSE, dicPeople,
				FLT_BRIDGE_FALL, arrJoined)
			if objNew == null:
				continue
			var intSeed: int = CitySettings.hash_ints([objData.intSeed, 663, objRoad.intRoadId, int(float(arrOne[2]))])
			var vc2Under: Vector2 = ARR_UNDER[clampi(objData.intStyle, 0, ARR_UNDER.size() - 1)]
			objNew.intKind = Kind.BRIDGE
			objNew.intSeed = intSeed
			objNew.fltWide = lerpf(ARR_BRIDGE_WIDE[0], ARR_BRIDGE_WIDE[1], CitySettings.rand01([intSeed, 1]))
			objNew.fltUnder = lerpf(vc2Under.x, vc2Under.y, CitySettings.rand01([intSeed, 2]))
			objNew.fltLit = lerpf(0.5, 0.85, CitySettings.rand01([intSeed, 3]))
			# Its houses' walls go up past its own, wherever on the slope they stand; then their roofs.
			var fltWalls: float = objNew.fltUnder + FLT_BRIDGE_WALLS + FLT_BRIDGE_FALL
			objNew.fltHeight = (fltWalls + 1.0) / CityWalledMesh.ARR_WALL_SHARE[objNew.intPeople]
			_take(objData, objNew, CityWalledBlocks.Role.WING)
			arrJoined = [objNew.objBlockA, objNew.objBlockB]
			break
		if arrJoined.is_empty():
			return


## A place for one over a street, fltS metres along it: a lot vc2Base.x along the road and vc2Base.y
## back from it on either side, in two blocks of one people's. Null if it doesn't fit. arrJoined:
## blocks joined already, one (and only one) of which it must stand on.
static func _fit(objData: CityCellData, objLayout: CityLayout, objRoad: CityCellData.Road, fltS: float, vc2Front: Vector2, vc2Base: Vector2,
		dicPeople: Dictionary[CityCellData.Block, int], fltFall: float, arrJoined: Array[CityCellData.Block] = []) -> CityCellData.Crossing:
	var objOut: CityCellData.Crossing = CityCellData.Crossing.new()
	objOut.vc2Mid = objRoad.vc2A + objRoad.direction() * fltS
	objOut.vc2Front = vc2Front
	objOut.fltHalf = objRoad.fltWidth * 0.5 + objLayout.resSettings.fltPavementWidth + FLT_SET_BACK
	objOut.fltBase = vc2Base.y
	objOut.fltWide = vc2Base.x
	var vc2Across: Vector2 = objOut.across()
	for intSide: int in range(2):
		var vc2Mid: Vector2 = objOut.vc2Mid + vc2Across * (objOut.fltHalf + vc2Base.y * 0.5) * (-1.0 if intSide == 0 else 1.0)
		for objBlock: CityCellData.Block in dicPeople:
			if CityGeom.contains_convex(objBlock.pckPolygon, vc2Mid):
				if intSide == 0:
					objOut.objBlockA = objBlock
				else:
					objOut.objBlockB = objBlock
				break
	if objOut.objBlockA == null or objOut.objBlockB == null or objOut.objBlockA == objOut.objBlockB:
		return null
	objOut.intPeople = dicPeople[objOut.objBlockA]
	if dicPeople[objOut.objBlockB] != objOut.intPeople:
		return null
	if not arrJoined.is_empty() and arrJoined.has(objOut.objBlockA) == arrJoined.has(objOut.objBlockB):
		return null
	var pckWhole: PackedVector2Array = objOut.outline(objOut.fltHalf + objOut.fltBase, objOut.fltWide)
	if _fall(objData, pckWhole) > fltFall:
		return null
	for intSide: int in range(2):
		var objBlock: CityCellData.Block = objOut.objBlockA if intSide == 0 else objOut.objBlockB
		var pckArea: PackedVector2Array = CityGeom.inset_convex(objBlock.pckPolygon, objLayout.resSettings.fltPavementWidth)
		var pckBase: PackedVector2Array = objOut.base(intSide)
		for vc2P: Vector2 in pckBase:
			if not CityGeom.contains_convex(pckArea, vc2P):
				return null
		if not CityLandmarks._free(objData, objBlock, pckBase):
			return null
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if (objLot.intWalled >= 0 or objLot.intPart >= 0) and CityGeom.clip_convex(objLot.pckPolygon, pckBase).size() >= 3:
				return null
	# Nothing else over or across the street there: a diagonal, a highway, another of these.
	var pckOver: PackedVector2Array = objOut.outline(objOut.fltHalf, objOut.fltWide + 3.0)
	for objOther: CityCellData.Road in objData.arrRoads + objData.arrVirtualRoads:
		if objOther != objRoad and objOther.length() > 0.1 and CityGeom.clip_convex(CityGeom.ribbon(objOther.vc2A, objOther.vc2B, objOther.fltWidth), pckOver).size() >= 3:
			return null
	for pckArea: PackedVector2Array in objData.arrCorridors:
		if not Geometry2D.intersect_polygons(pckOver, pckArea).is_empty():
			return null
	for objOther: CityCellData.Crossing in objData.arrCrossings:
		if objOther.vc2Mid.distance_to(objOut.vc2Mid) < 45.0:
			return null
	for varShaft: Variant in objLayout.objSubway.entrance_shafts(objData.vc2iCell):
		var arrShaft: Array = varShaft
		var vc2Shaft: Vector2 = Vector2(float(arrShaft[0]) - objData.fltOriginX, float(arrShaft[1]) - objData.fltOriginZ)
		if CityGeom.closest_on_boundary(pckWhole, vc2Shaft).distance_to(vc2Shaft) < float(arrShaft[2]) + 6.0:
			return null
	return objOut


## Puts it in: its two lots, in place of what stood there.
static func _take(objData: CityCellData, objNew: CityCellData.Crossing, intRole: int) -> void:
	for intSide: int in range(2):
		var objBlock: CityCellData.Block = objNew.objBlockA if intSide == 0 else objNew.objBlockB
		var pckWing: PackedVector2Array = objNew.base(intSide)
		var arrLots: Array[CityCellData.Lot] = []
		var intIndex: int = INT_FIRST_LOT
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.intWalled >= 0:
				intIndex += 1
			if CityGeom.clip_convex(objLot.pckPolygon, pckWing).size() < 3 or objBlock.intType == CityCellData.BlockType.PLAZA or CityLandmarks._trim(objLot, pckWing):
				arrLots.append(objLot)
		var objWing: CityCellData.Lot = CityWalledBlocks._lot(intRole, pckWing, objNew.across() * (1.0 if intSide == 0 else -1.0), objNew.intPeople)
		objWing.intIndex = intIndex
		objWing.vc2Door = CityGeom.centroid(pckWing) + objWing.vc2Front * (objNew.fltBase * 0.5)
		objWing.fltHeight = objNew.fltHeight
		if intRole == CityWalledBlocks.Role.WING:
			objWing.fltHeight *= lerpf(1.0, 1.12, CitySettings.rand01([objNew.intSeed, 10 + intSide]))
		objWing.fltLit = objNew.fltLit
		arrLots.append(objWing)
		objBlock.arrLots = arrLots
		if intSide == 0:
			objNew.objLotA = objWing
		else:
			objNew.objLotB = objWing
	objData.arrCrossings.append(objNew)


## How much the ground falls over an outline, metres, its middle and its sides' middles included.
static func _fall(objData: CityCellData, pckPoly: PackedVector2Array) -> float:
	var pckAsk: PackedVector2Array = pckPoly.duplicate()
	pckAsk.append(CityGeom.centroid(pckPoly))
	for intI: int in range(pckPoly.size()):
		pckAsk.append((pckPoly[intI] + pckPoly[(intI + 1) % pckPoly.size()]) * 0.5)
	return CityWalledBlocks._fall(objData, pckAsk)
