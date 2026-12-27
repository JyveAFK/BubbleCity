class_name CityLandmarks
extends RefCounted
## Landmark buildings (M6): one or two in some districts, of kinds that belong to the district's
## style, chosen by Jyve (docs/DESIGN.md, "M6 points of interest"). This is the data: which
## landmarks a district is meant to have (kinds_of, from the ids alone, nothing laid out) and
## where they stand (plan, near the end of CityLayout.make_cell). CityLandmarkMesh builds them.
##
## A landmark takes a rectangle on the edge of one block, facing its street, square to the
## block's own lots. The lots under it are cleared and the ones it only clips are trimmed. It
## only goes where buildings (or, in open districts, a plaza or park) really stand, so it never
## lands on a cleared highway strip, a subway entrance or an alley.

enum Kind { BLACK_GOLD, ARCHED_FRONT, CORNER_TURRET, GREEN_SPIRE, TWIN_TOWERS, MOSAIC_HOUSE, MARKET_HALL, CINEMA, CAPSULE_TOWER,
	GLASSHOUSE, OBSERVATION_TOWER, LIGHTHOUSE, LINER_HOTEL, GASHOLDERS, POWER_STATION }

const STR_NAMES: Array[String] = ["Black and gold tower", "Striped arches", "Corner turret house", "Green spire tower",
	"Skybridge towers", "Mosaic house", "Market hall", "Neon cinema", "Capsule tower", "Glasshouse", "Observation tower",
	"Lighthouse", "Liner hotel", "Gasholders", "Power station"]
## By CityDistrictStyle.Style.
const ARR_BY_STYLE: Array[Array] = [
	[Kind.GREEN_SPIRE, Kind.TWIN_TOWERS],
	[Kind.MOSAIC_HOUSE, Kind.MARKET_HALL],
	[Kind.BLACK_GOLD, Kind.ARCHED_FRONT, Kind.CORNER_TURRET],
	[Kind.CINEMA, Kind.CAPSULE_TOWER],
	[Kind.GLASSHOUSE, Kind.OBSERVATION_TOWER],
	[Kind.LIGHTHOUSE, Kind.LINER_HOTEL],
	[Kind.GASHOLDERS, Kind.POWER_STATION],
]
## The ground each takes by Kind, metres: along its street, and back from it.
const ARR_SIZE: Array[Vector2] = [Vector2(24.0, 24.0), Vector2(17.0, 18.0), Vector2(22.0, 20.0), Vector2(46.0, 46.0),
	Vector2(56.0, 30.0), Vector2(24.0, 24.0), Vector2(36.0, 54.0), Vector2(26.0, 34.0), Vector2(20.0, 22.0),
	Vector2(56.0, 30.0), Vector2(22.0, 22.0), Vector2(16.0, 20.0), Vector2(92.0, 24.0), Vector2(84.0, 42.0), Vector2(84.0, 50.0)]
## About how tall each stands, metres (its lot's height).
const ARR_HEIGHT: Array[float] = [88.0, 24.0, 23.0, 205.0, 190.0, 24.0, 18.0, 15.0, 56.0, 20.0, 120.0, 36.0, 30.0, 40.0, 46.0]
## These stand on a block's corner (at their own left, seen from the street: -x in the mesh).
const ARR_CORNER: Array[int] = [Kind.CORNER_TURRET, Kind.MOSAIC_HOUSE]
## Lots' indices for landmarks start here, clear of the block's own lots.
const INT_FIRST_LOT: int = 900
## The gap to the lots beside it, and the least a trimmed lot may be left with (square metres,
## and share of what it was).
const FLT_GAP: float = 0.6
const FLT_TRIM_AREA: float = 40.0
const FLT_TRIM_SHARE: float = 0.4
## How much of the ground must have been lots.
const FLT_COVER: float = 0.75


# ---------------------------------------------------------------- which ones

## The kinds of landmark a district of this style is meant to have, in the order they are
## placed: none for most, one or two for about fltLandmarkCells of them. From the ids alone.
static func wanted(objLayout: CityLayout, vc2iCell: Vector2i, intStyle: int) -> Array[int]:
	var arrOut: Array[int] = []
	var intSeed: int = CitySettings.hash_ints([objLayout.intLayoutSeed, 610, vc2iCell.x, vc2iCell.y])
	if CitySettings.rand01([intSeed, 1]) >= objLayout.resSettings.fltLandmarkCells or intStyle < 0 or intStyle >= ARR_BY_STYLE.size():
		return arrOut
	var arrKinds: Array = ARR_BY_STYLE[intStyle]
	var intFirst: int = CitySettings.hash_ints([intSeed, 2]) % arrKinds.size()
	var intCount: int = 2 if CitySettings.rand01([intSeed, 3]) < objLayout.resSettings.fltSecondLandmark else 1
	for intI: int in range(mini(intCount, arrKinds.size())):
		arrOut.append(int(arrKinds[(intFirst + intI) % arrKinds.size()]))
	return arrOut


## The landmarks a district is meant to have, without laying it out (for searching the map). Now
## and then one doesn't fit and is swapped for another kind or left out: landmarks_in() of the
## laid out district is what really stands there.
static func kinds_of(objLayout: CityLayout, vc2iCell: Vector2i) -> Array[int]:
	var arrNone: Array[int] = []
	if not objLayout.cell_builds(vc2iCell):
		return arrNone
	var intStyle: int = objLayout.pick_style(vc2iCell, objLayout.voronoi(vc2iCell)[0])
	var resOverride: CityCellOverride = objLayout.cell_override(vc2iCell)
	if resOverride != null and resOverride.intStyle >= 0:
		intStyle = resOverride.intStyle
	var arrOut: Array[int] = wanted(objLayout, vc2iCell, intStyle)
	if not arrOut.is_empty() and CityLandmarkAreas.area_of(objLayout, vc2iCell, intStyle, resOverride) >= 0:
		return arrNone
	return arrOut if arrOut.is_empty() or objLayout.objAirports.near_cell(vc2iCell).is_empty() else arrNone


## The landmark lots of a laid out district.
static func landmarks_in(objData: CityCellData) -> Array[CityCellData.Lot]:
	var arrOut: Array[CityCellData.Lot] = []
	for objBlock: CityCellData.Block in objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.intLandmark >= 0:
				arrOut.append(objLot)
	return arrOut


# ---------------------------------------------------------------- where they stand

## Puts the district's landmarks in (call once its streets are final, before the drains).
static func plan(objData: CityCellData, objLayout: CityLayout) -> void:
	var arrWanted: Array[int] = wanted(objLayout, objData.vc2iCell, objData.intStyle)
	# None by an airport (buildings there are kept low) or in a whole landmark district.
	if arrWanted.is_empty() or not objData.arrLowSites.is_empty() or objData.intArea >= 0:
		return
	var arrLeft: Array = (ARR_BY_STYLE[objData.intStyle] as Array).duplicate()
	for intKind: int in arrWanted:
		arrLeft.erase(intKind)
	for intKind: int in arrWanted:
		if _place(objData, objLayout, intKind):
			continue
		# No room for that one: another of the district's kinds instead.
		while not arrLeft.is_empty():
			if _place(objData, objLayout, int(arrLeft.pop_front())):
				break


static func _place(objData: CityCellData, objLayout: CityLayout, intKind: int) -> bool:
	var bolOpen: bool = objData.intStyle == CityDistrictStyle.Style.OPEN
	var objBest: CityCellData.Block = null
	var pckBest: PackedVector2Array = PackedVector2Array()
	var vc2BestFront: Vector2 = Vector2.ZERO
	var fltBest: float = INF
	for objBlock: CityCellData.Block in objData.arrBlocks:
		var bolFits: bool = objBlock.intType == CityCellData.BlockType.BUILDINGS
		if bolOpen:
			bolFits = objBlock.intType == CityCellData.BlockType.PLAZA or objBlock.intType == CityCellData.BlockType.PARK
		if not bolFits or objBlock.bolWet:
			continue
		var pckArea: PackedVector2Array = CityGeom.inset_convex(objBlock.pckPolygon, objLayout.resSettings.fltPavementWidth)
		if pckArea.size() < 3 or CityGeom.area(pckArea) < ARR_SIZE[intKind].x * ARR_SIZE[intKind].y:
			continue
		# Any block at random; a lighthouse as near the water as it can.
		var fltScore: float = CitySettings.rand01([objData.intSeed, 612, intKind, objBlock.vc2iBlock.x, objBlock.vc2iBlock.y, objBlock.intPiece])
		if intKind == Kind.LIGHTHOUSE:
			fltScore += _shore_distance(objData, CityGeom.centroid(pckArea))
		if fltScore >= fltBest:
			continue
		var arrSite: Array = _site(objData, objBlock, pckArea, intKind)
		if arrSite.is_empty():
			continue
		fltBest = fltScore
		objBest = objBlock
		pckBest = arrSite[0]
		vc2BestFront = arrSite[1]
	if objBest == null:
		return false
	_take(objData, objBest, pckBest, vc2BestFront, intKind)
	return true


static func _shore_distance(objData: CityCellData, vc2At: Vector2) -> float:
	var fltBest: float = 10000.0
	for vc2P: Vector2 in objData.pckShore:
		fltBest = minf(fltBest, vc2P.distance_to(vc2At))
	return fltBest


## A place for it on one block, as [outline, the way its front faces]; empty if there is none.
## Tried on each side of the block, at the middle and both ends (one end only for a corner
## building, so its turret is on the corner), starting from a side picked by the seed.
static func _site(objData: CityCellData, objBlock: CityCellData.Block, pckArea: PackedVector2Array, intKind: int) -> Array:
	var vc2Size: Vector2 = ARR_SIZE[intKind]
	var arrShares: Array[float] = [0.5, 0.0, 1.0]
	if ARR_CORNER.has(intKind):
		arrShares = [0.0]
	var intSide: int = CitySettings.hash_ints([objData.intSeed, 613, intKind, objBlock.vc2iBlock.x, objBlock.vc2iBlock.y])
	for intI: int in range(4):
		var vc2Front: Vector2 = Vector2.RIGHT.rotated(objData.fltGridAngle + PI * 0.5 * float((intSide + intI) % 4))
		var vc2Along: Vector2 = Vector2(vc2Front.y, -vc2Front.x)
		var fltFront: float = -INF
		for vc2P: Vector2 in pckArea:
			fltFront = maxf(fltFront, vc2P.dot(vc2Front))
		# How far the block runs along the street, at the front and at the back of the site.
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
		for fltShare: float in arrShares:
			var vc2Mid: Vector2 = vc2Along * lerpf(fltFrom + vc2Size.x * 0.5 + 0.05, fltTo - vc2Size.x * 0.5 - 0.05, fltShare) \
				+ vc2Front * (fltFront - vc2Size.y * 0.5 - 0.05)
			var pckSite: PackedVector2Array = CityGeom.positive(PackedVector2Array([
				vc2Mid + vc2Along * vc2Size.x * 0.5 + vc2Front * vc2Size.y * 0.5, vc2Mid - vc2Along * vc2Size.x * 0.5 + vc2Front * vc2Size.y * 0.5,
				vc2Mid - vc2Along * vc2Size.x * 0.5 - vc2Front * vc2Size.y * 0.5, vc2Mid + vc2Along * vc2Size.x * 0.5 - vc2Front * vc2Size.y * 0.5]))
			if _free(objData, objBlock, pckSite):
				return [pckSite, vc2Front]
	return []


## True if lots stand all over the site (so nothing else has taken it), and no alley or other
## landmark is on it.
static func _free(objData: CityCellData, objBlock: CityCellData.Block, pckSite: PackedVector2Array) -> bool:
	var fltCovered: float = 0.0
	for objLot: CityCellData.Lot in objBlock.arrLots:
		var pckPart: PackedVector2Array = CityGeom.clip_convex(objLot.pckPolygon, pckSite)
		if pckPart.size() < 3:
			continue
		if objLot.intLandmark >= 0:
			return false
		fltCovered += CityGeom.area(pckPart)
	if fltCovered < CityGeom.area(pckSite) * FLT_COVER:
		return false
	for objRoad: CityCellData.Road in objData.arrRoads:
		if CityGeom.clip_convex(CityGeom.ribbon(objRoad.vc2A, objRoad.vc2B, objRoad.fltWidth), pckSite).size() >= 3:
			return false
	for pckArea: PackedVector2Array in objData.arrCorridors:
		if not Geometry2D.intersect_polygons(pckSite, pckArea).is_empty():
			return false
	return true


static func _take(objData: CityCellData, objBlock: CityCellData.Block, pckSite: PackedVector2Array, vc2Front: Vector2, intKind: int) -> void:
	var intIndex: int = INT_FIRST_LOT
	if objBlock.intType == CityCellData.BlockType.BUILDINGS:
		var arrLots: Array[CityCellData.Lot] = []
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if CityGeom.clip_convex(objLot.pckPolygon, pckSite).size() < 3:
				arrLots.append(objLot)
			elif _trim(objLot, pckSite):
				arrLots.append(objLot)
		objBlock.arrLots = arrLots
	else:
		# In the open it stands on the plaza (a park becomes one, so no tree grows through it).
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.intType == CityCellData.LotType.PARK:
				objLot.intType = CityCellData.LotType.PLAZA
		objBlock.intType = CityCellData.BlockType.PLAZA
	for objLot: CityCellData.Lot in objBlock.arrLots:
		if objLot.intLandmark >= 0:
			intIndex += 1
	var objNew: CityCellData.Lot = CityCellData.Lot.new()
	objNew.intIndex = intIndex
	objNew.pckPolygon = pckSite
	objNew.intType = CityCellData.LotType.LANDMARK
	objNew.intLandmark = intKind
	objNew.vc2Front = vc2Front
	var intSeed: int = CitySettings.hash_ints([objData.intSeed, 614, intKind])
	objNew.fltHeight = ARR_HEIGHT[intKind] * lerpf(0.94, 1.06, CitySettings.rand01([intSeed, 1]))
	objNew.fltLit = lerpf(0.3, 0.6, CitySettings.rand01([intSeed, 2]))
	objNew.vc2Door = CityGeom.centroid(pckSite) + vc2Front * (ARR_SIZE[intKind].y * 0.5)
	objBlock.arrLots.append(objNew)


## Cuts a lot back to the biggest part of it beside the site, fltClear metres from it; false if too
## little is left.
static func _trim(objLot: CityCellData.Lot, pckSite: PackedVector2Array, fltClear: float = FLT_GAP) -> bool:
	var fltWas: float = CityGeom.area(objLot.pckPolygon)
	var pckBest: PackedVector2Array = PackedVector2Array()
	var fltBest: float = 0.0
	for intI: int in range(pckSite.size()):
		var vc2A: Vector2 = pckSite[intI]
		var vc2D: Vector2 = (pckSite[(intI + 1) % pckSite.size()] - vc2A).normalized()
		var vc2Out: Vector2 = Vector2(vc2D.y, -vc2D.x)
		var pckPart: PackedVector2Array = CityGeom.clip_half_plane(objLot.pckPolygon, -vc2Out, -(vc2Out.dot(vc2A) + fltClear))
		var fltArea: float = CityGeom.area(pckPart) if pckPart.size() >= 3 else 0.0
		if fltArea > fltBest:
			fltBest = fltArea
			pckBest = pckPart
	if fltBest < FLT_TRIM_AREA or fltBest < fltWas * FLT_TRIM_SHARE:
		return false
	objLot.pckPolygon = pckBest
	return true
