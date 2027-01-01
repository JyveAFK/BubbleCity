class_name CityCommunities
extends RefCounted
## Who lives where (Jyve, 2026-12-25). Humans live everywhere; the other peoples (CityPeople)
## live in communities of a few neighbouring blocks, so a style is a neighbourhood and not a
## sprinkle. A district can hold parts of two communities, or half of one and the rest human,
## and a community can run across a district border.
##
## Each square of the district grid may hold one community: a middle, a reach, and a people
## picked by the kind of district there (a leaning, CityPeople.pckHome). A block belongs to
## the community its middle is deepest inside. In a community most buildings are its people's, a
## few another people's, the rest human; outside them the odd building is anyone's. The reach is
## worked out from CitySettings.fltPeopleShare, so about that share of all buildings is styled.
##
## Everything comes from ids and its own sub-seed: nothing else in the city moves when it
## changes. Plain data, safe on worker threads. Landmarks keep their own look.

## In a community: the share of buildings that are its people's, and another people's.
const FLT_OWN: float = 0.82
const FLT_GUESTS: float = 0.06
## Outside: the share that are anyone's.
const FLT_STRAYS: float = 0.03
## Chance that a square holds a community, before ARR_SPREAD.
const FLT_CHANCE: float = 0.75
## How much further a community reaches by CityDistrictStyle.Style (bigger blocks, bigger
## communities; there are fewer of them to match).
const ARR_SPREAD: Array[float] = [1.25, 1.0, 0.9, 1.1, 1.3, 1.1, 1.35]
## The least and most a community's reach varies, and how ragged its edge is, as shares.
const FLT_REACH_MIN: float = 0.75
const FLT_REACH_MAX: float = 1.25
const FLT_RAGGED: float = 0.12


## One community: its middle in metres from its square's corner.
class Community:
	extends RefCounted
	var vc2iSquare: Vector2i
	var vc2Middle: Vector2
	var fltReach: float = 0.0
	var intPeople: int = CityPeople.Kind.HUMAN


var objLayout: CityLayout
var intSeed: int = 0
var fltShare: float = 0.0
## The base reach, metres, and how many squares away a community can matter from.
var fltReach: float = 0.0
var intSquares: int = 1
## One per CityPeople.Kind, never changed once made.
var arrPeoples: Array[CityPeople] = []
var objMutex: Mutex = Mutex.new()
## Communities by square (null: none there).
var dicCommunities: Dictionary[Vector2i, Community] = {}


func _init(objLayoutIn: CityLayout, resSettings: CitySettings) -> void:
	objLayout = objLayoutIn
	intSeed = resSettings.system_seed("peoples")
	for intI: int in range(CityPeople.STR_NAMES.size()):
		arrPeoples.append(resSettings.people(intI))
	fltShare = clampf(resSettings.fltPeopleShare, 0.0, 0.8)
	# How much of the city has to be in a community, then the size of circles that cover it.
	var fltInside: float = FLT_OWN + FLT_GUESTS
	var fltCover: float = clampf((fltShare - FLT_STRAYS) / (fltInside - FLT_STRAYS), 0.0, 0.95)
	fltReach = objLayout.fltCell * sqrt(-log(1.0 - fltCover) / (FLT_CHANCE * PI))
	# A district's own land can lie a square away from its square.
	var fltFurthest: float = fltReach * FLT_REACH_MAX * (1.0 + FLT_RAGGED) * float(ARR_SPREAD.max())
	intSquares = 1 + ceili(fltFurthest / objLayout.fltCell)


# ---------------------------------------------------------------- communities

## The community in a square of the district grid, or null. Cached.
func community(vc2iSquare: Vector2i) -> Community:
	objMutex.lock()
	if dicCommunities.has(vc2iSquare):
		var objCached: Community = dicCommunities[vc2iSquare]
		objMutex.unlock()
		return objCached
	objMutex.unlock()
	var objOut: Community = _make(vc2iSquare)
	objMutex.lock()
	if dicCommunities.size() > 50000:
		dicCommunities.clear()
	dicCommunities[vc2iSquare] = objOut
	objMutex.unlock()
	return objOut


func _make(vc2iSquare: Vector2i) -> Community:
	var intHash: int = CitySettings.hash_ints([intSeed, 1, vc2iSquare.x, vc2iSquare.y])
	var fltRoll: float = CitySettings.rand01([intHash, 1])
	if fltReach <= 0.0 or fltRoll >= FLT_CHANCE / (float(ARR_SPREAD.min()) * float(ARR_SPREAD.min())) or not objLayout.cell_builds(vc2iSquare):
		return null
	var intStyle: int = objLayout.pick_style(vc2iSquare, objLayout.voronoi(vc2iSquare)[0])
	var fltSpread: float = ARR_SPREAD[clampi(intStyle, 0, ARR_SPREAD.size() - 1)]
	if fltRoll >= FLT_CHANCE / (fltSpread * fltSpread):
		return null
	var objOut: Community = Community.new()
	objOut.vc2iSquare = vc2iSquare
	objOut.vc2Middle = Vector2(CitySettings.rand01([intHash, 2]), CitySettings.rand01([intHash, 3])) * objLayout.fltCell
	objOut.fltReach = fltReach * fltSpread * lerpf(FLT_REACH_MIN, FLT_REACH_MAX, CitySettings.rand01([intHash, 4]))
	objOut.intPeople = _pick(intStyle, CitySettings.rand01([intHash, 5]), CityPeople.Kind.HUMAN)
	var intArea: int = objLayout.objRegion.area_people(float(vc2iSquare.x) * objLayout.fltCell + objOut.vc2Middle.x, float(vc2iSquare.y) * objLayout.fltCell + objOut.vc2Middle.y)
	if intArea >= 0:
		objOut.intPeople = intArea
	return objOut


## A people for this kind of district, by their leanings, never intNot (or humans).
func _pick(intStyle: int, fltRoll: float, intNot: int) -> int:
	var fltTotal: float = 0.0
	for intI: int in range(1, arrPeoples.size()):
		if intI != intNot:
			fltTotal += _leaning(intI, intStyle)
	var fltLeft: float = fltRoll * fltTotal
	for intI: int in range(1, arrPeoples.size()):
		if intI == intNot or _leaning(intI, intStyle) <= 0.0:
			continue
		fltLeft -= _leaning(intI, intStyle)
		if fltLeft < 0.0:
			return intI
	return CityPeople.Kind.HUMAN


func _leaning(intPeople: int, intStyle: int) -> float:
	var pckHome: PackedFloat32Array = arrPeoples[intPeople].pckHome
	return maxf(pckHome[intStyle], 0.0) if intStyle >= 0 and intStyle < pckHome.size() else 0.0


## Whose community a spot is in (CityPeople.Kind, HUMAN outside them all): vc2Local is in metres
## from the corner of the square vc2iCell. fltRagged moves the edge in or out there (-1 to 1).
func people_at(vc2iCell: Vector2i, vc2Local: Vector2, fltRagged: float = 0.0) -> int:
	var intBest: int = CityPeople.Kind.HUMAN
	var fltBest: float = 1.0 + FLT_RAGGED * fltRagged
	if fltReach <= 0.0:
		return intBest
	var intArea: int = objLayout.objRegion.area_people(float(vc2iCell.x) * objLayout.fltCell + vc2Local.x, float(vc2iCell.y) * objLayout.fltCell + vc2Local.y)
	if intArea >= 0:
		return mini(intArea, arrPeoples.size() - 1)
	# The square the spot is really in: a district's land runs over into the ones beside it.
	var vc2iAt: Vector2i = vc2iCell + Vector2i(floori(vc2Local.x / objLayout.fltCell), floori(vc2Local.y / objLayout.fltCell))
	for intZ: int in range(-intSquares, intSquares + 1):
		for intX: int in range(-intSquares, intSquares + 1):
			var objNear: Community = community(vc2iAt + Vector2i(intX, intZ))
			if objNear == null:
				continue
			var vc2Middle: Vector2 = objNear.vc2Middle + Vector2(objNear.vc2iSquare - vc2iCell) * objLayout.fltCell
			var fltDeep: float = vc2Middle.distance_to(vc2Local) / objNear.fltReach
			if fltDeep < fltBest:
				fltBest = fltDeep
				intBest = objNear.intPeople
	return intBest


# ---------------------------------------------------------------- buildings

## Whose community a block is in (CityPeople.Kind), a district's override first.
func block_people(objData: CityCellData, objBlock: CityCellData.Block, resOverride: CityCellOverride) -> int:
	var intForced: int = resOverride.intPeople if resOverride != null else -1
	if objData.intArea == CityLandmarkAreas.Area.GRAVEYARD:
		return CityPeople.Kind.UNDEAD
	if intForced >= 0:
		return mini(intForced, arrPeoples.size() - 1)
	return people_at(objData.vc2iCell, CityGeom.centroid(objBlock.pckPolygon), CitySettings.rand01([_block_hash(objData, objBlock), 1]) * 2.0 - 1.0)


func _block_hash(objData: CityCellData, objBlock: CityCellData.Block) -> int:
	return CitySettings.hash_ints([intSeed, 2, objData.vc2iCell.x, objData.vc2iCell.y, objBlock.vc2iBlock.x, objBlock.vc2iBlock.y, objBlock.intPiece])


## Gives every block its community and every ordinary building its people (at the end of
## CityLayout.make_cell).
func assign(objData: CityCellData, resOverride: CityCellOverride) -> void:
	var intForced: int = resOverride.intPeople if resOverride != null else -1
	if intForced < 0 and fltShare <= 0.0:
		return
	for objBlock: CityCellData.Block in objData.arrBlocks:
		var intHash: int = _block_hash(objData, objBlock)
		objBlock.intPeople = block_people(objData, objBlock, resOverride)
		for objLot: CityCellData.Lot in objBlock.arrLots:
			# A walled block's lots have theirs already.
			if objLot.fltHeight <= 0.0 or objLot.intLandmark >= 0 or objLot.intPart >= 0 or objLot.bolTrench or objLot.intWalled >= 0:
				continue
			objLot.bolNightclub = false
			objLot.bolDragonTower = false
			objLot.intPeople = _of_lot(objData, objBlock.intPeople, CitySettings.hash_ints([intHash, 2, objLot.intIndex]), intForced == CityPeople.Kind.HUMAN)
	_pick_nightclub(objData)
	if dragon_here(objData.vc2iCell, objData.intStyle):
		_pick_dragon_tower(objData)


## Whether a district of this style is one with a dragon tower (if it has a lot for it).
func dragon_here(vc2iCell: Vector2i, intStyle: int) -> bool:
	return intStyle == CityDistrictStyle.Style.CORE and CitySettings.rand01([intSeed, 4, vc2iCell.x, vc2iCell.y]) < objLayout.resSettings.fltDragonTowers


## Turns a corporate district's best skyscraper lot into the dragon tower: high, wide, on a street.
func _pick_dragon_tower(objData: CityCellData) -> void:
	var objBest: CityCellData.Lot = null
	var fltBest: float = 0.0
	for objBlock: CityCellData.Block in objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.intType != CityCellData.LotType.SKYSCRAPER or objLot.bolPizza or objLot.strAddress == "" or objLot.fltHeight < 90.0 or objLot.intLandmark >= 0 or objLot.intWalled >= 0:
				continue
			var fltFit: float = objLot.fltHeight * minf(CityGeom.area(CityGeom.positive(objLot.pckPolygon)), 1600.0)
			if fltFit > fltBest:
				fltBest = fltFit
				objBest = objLot
	if objBest != null:
		objBest.bolDragonTower = true


## Turns one building of a district's orc community into their nightclub, now and then: a low one
## on a street, with room for it, and not the pizza shop.
func _pick_nightclub(objData: CityCellData) -> void:
	if CitySettings.rand01([intSeed, 3, objData.vc2iCell.x, objData.vc2iCell.y]) >= objLayout.resSettings.fltNightclubs:
		return
	var objBest: CityCellData.Lot = null
	var fltBest: float = 0.0
	for objBlock: CityCellData.Block in objData.arrBlocks:
		if objBlock.intPeople != CityPeople.Kind.ORC:
			continue
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.intPeople != CityPeople.Kind.ORC or objLot.intWalled >= 0 or objLot.bolPizza or objLot.strAddress == "" or objLot.fltHeight < 9.0 or objLot.fltHeight > 30.0:
				continue
			var fltArea: float = CityGeom.area(CityGeom.positive(objLot.pckPolygon))
			# About 20 by 20 m is right; much bigger would look like a barn.
			var fltFit: float = 1.0 - absf(fltArea - 400.0) / 400.0
			if fltArea >= 160.0 and fltFit > fltBest:
				fltBest = fltFit
				objBest = objLot
	if objBest != null:
		objBest.bolNightclub = true
		objBest.fltHeight = clampf(objBest.fltHeight, 9.0, 17.0)


func _of_lot(objData: CityCellData, intHere: int, intHash: int, bolHumansOnly: bool) -> int:
	if bolHumansOnly:
		return CityPeople.Kind.HUMAN
	var fltRoll: float = CitySettings.rand01([intHash, 1])
	if intHere == CityPeople.Kind.HUMAN:
		# A tiny share asked for is all strays.
		return _pick(objData.intStyle, CitySettings.rand01([intHash, 2]), intHere) if fltRoll < minf(FLT_STRAYS, fltShare) else intHere
	if fltRoll < FLT_OWN:
		return intHere
	if fltRoll < FLT_OWN + FLT_GUESTS:
		return _pick(objData.intStyle, CitySettings.rand01([intHash, 2]), intHere)
	return CityPeople.Kind.HUMAN
