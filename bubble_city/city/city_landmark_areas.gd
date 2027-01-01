class_name CityLandmarkAreas
extends RefCounted
## Whole landmark districts (M6): now and then a district of the right style is one big place of
## its own, chosen by Jyve (docs/DESIGN.md, "M6 points of interest"): crooked timber lanes in the
## gothic quarter, a walled slum in the fringe, a night fairground in the open, a shanty town on
## the waterfront, a refinery among the industry. And graveyards, for the Undead (CityGraveyard).
##
## It is still an ordinary district underneath: area_of() says which one it is from the ids
## alone, adjust() gives it its own block sizes (CityLayout.cell_plan, which its neighbours ask
## too, so streets still meet), and plan() fills the finished blocks with parts near the end of
## CityLayout.make_cell. Each part is a lot of its own (Lot.intPart), only where the block's own
## lots stood, so it keeps off highways, subway entrances and water. CityLandmarkAreaMesh builds
## them.

enum Area { TIMBER_LANES, WALLED_SLUM, FAIRGROUND, SHANTY_TOWN, REFINERY, GRAVEYARD }

const STR_NAMES: Array[String] = ["Crooked timber lanes", "Walled slum", "Night fairground", "Shanty town", "Refinery", "Graveyard"]
## The CityDistrictStyle.Style each belongs to. (A graveyard can also be among the Undead elsewhere, which makes that gothic.)
const ARR_STYLE: Array[int] = [CityDistrictStyle.Style.GOTHIC, CityDistrictStyle.Style.FRINGE, CityDistrictStyle.Style.OPEN,
	CityDistrictStyle.Style.WATERFRONT, CityDistrictStyle.Style.INDUSTRIAL, CityDistrictStyle.Style.GOTHIC]
## Their blocks (street to street both ways), metres. A graveyard is nearly always one, with no street through it.
const ARR_BLOCK: Array[Vector2] = [Vector2(92.0, 66.0), Vector2(118.0, 98.0), Vector2(135.0, 125.0), Vector2(100.0, 84.0), Vector2(170.0, 130.0),
	Vector2(4000.0, 4000.0)]

enum Part { LANE, TIMBER_HOUSE, SLUM_TOWER, SLUM_WALL, BIG_WHEEL, COASTER, BIG_TOP, CAROUSEL, SWING_TOWER, HELTER_SKELTER, DODGEMS, STALL,
	FAIR_GATE, BOAT_HOME, STACK_HOME, SHACK, FLARE_STACK, COLUMNS, FURNACE, SPHERES, TANK, PIPE_RACK,
	CLUBHOUSE, GRAVE_PATH, GRAVE_WALL, GRAVE_GATE, TOMB, CHAPEL, MAUSOLEUM }

## CLUBHOUSE is a golf course's (CityGolf puts it down, CityGolfMesh builds it), in any district. The ones after it are a
## graveyard's (CityGraveyard, CityGraveyardMesh).

## The ground each takes (along its front, back from it) and its height, metres, by Part. Zero
## sizes are worked out as they are placed.
const ARR_SIZE: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2(46.0, 16.0), Vector2(68.0, 36.0), Vector2(34.0, 34.0),
	Vector2(19.0, 19.0), Vector2(20.0, 20.0), Vector2(12.0, 12.0), Vector2(26.0, 17.0), Vector2(4.6, 3.4),
	Vector2(14.0, 2.4), Vector2(21.0, 7.0), Vector2(13.0, 5.4), Vector2(5.4, 4.4), Vector2(12.0, 12.0), Vector2(36.0, 14.0), Vector2(26.0, 16.0),
	Vector2(34.0, 17.0), Vector2(29.0, 29.0), Vector2.ZERO, CityGolf.VC2_CLUB,
	Vector2.ZERO, Vector2.ZERO, Vector2(10.0, 1.6), Vector2(4.6, 6.2), Vector2(11.0, 20.0), Vector2(24.0, 30.0)]
const ARR_HEIGHT: Array[float] = [0.0, 10.0, 36.0, 4.5, 46.0, 15.0, 15.0, 8.0, 27.0, 14.0, 5.5, 3.2, 9.0, 8.0, 5.4, 3.0, 66.0, 44.0, 38.0, 17.0, 13.0, 9.0, 8.0,
	0.0, 2.6, 5.6, 5.0, 20.0, 27.0]
## Parts someone lives or works in: these get addresses.
const ARR_HOMES: Array[int] = [Part.TIMBER_HOUSE, Part.SLUM_TOWER, Part.BOAT_HOME, Part.STACK_HOME, Part.SHACK, Part.CLUBHOUSE,
	Part.TOMB, Part.CHAPEL, Part.MAUSOLEUM]
## These have their door inside the graveyard's walls, on a path and not a street.
const ARR_INSIDE: Array[int] = [Part.TOMB, Part.CHAPEL, Part.MAUSOLEUM]
## Lots' indices for parts start here, clear of the block's own lots and the landmarks'.
const INT_FIRST_LOT: int = 2000

## Timber lanes: the lane's width, and the gap to the houses.
const FLT_LANE_WIDTH: float = 4.4
const FLT_LANE_GAP: float = 0.3
## Least share of a part's ground that must have been lots (they have small gaps between them).
const FLT_COVER: float = 0.55


## One block being filled.
class Work:
	extends RefCounted
	var objData: CityCellData
	var objLayout: CityLayout
	var objBlock: CityCellData.Block
	## Inside the pavement.
	var pckArea: PackedVector2Array
	## The lots that stood there: parts only go on these.
	var arrGround: Array[PackedVector2Array] = []
	## Each one's middle and reach, and each part's (x, z, radius), to rule out most overlaps quickly.
	var arrGroundReach: Array[Vector3] = []
	var arrParts: Array[CityCellData.Lot] = []
	var arrReach: Array[Vector3] = []
	var intSeed: int = 0
	## The district's street grid, and how far the block runs along each way of it (x, y: along
	## the first; z, w: along the second).
	var vc2U: Vector2
	var vc2V: Vector2
	var fltU0: float = INF
	var fltU1: float = -INF
	var fltV0: float = INF
	var fltV1: float = -INF
	## A graveyard's grass, in one piece (CityGraveyard): takes the place of all the lots that stood there.
	var objLawn: CityCellData.Lot = null

	func at(fltU: float, fltV: float) -> Vector2:
		return vc2U * fltU + vc2V * fltV

	func roll(arrSalt: Array) -> float:
		return CitySettings.rand01([intSeed] + arrSalt)


# ---------------------------------------------------------------- which districts

## The Area a district is, or -1 for nearly all of them. From the ids alone, nothing laid out.
## intStyle: the district's style. resOverride can ask for one anywhere, or for none.
static func area_of(objLayout: CityLayout, vc2iCell: Vector2i, intStyle: int, resOverride: CityCellOverride) -> int:
	if resOverride != null and resOverride.intLandmarkArea != -1:
		return resOverride.intLandmarkArea if resOverride.intLandmarkArea >= 0 and resOverride.intLandmarkArea < ARR_STYLE.size() else -1
	var intArea: int = ARR_STYLE.find(intStyle)
	if CitySettings.rand01([objLayout.intLayoutSeed, 650, vc2iCell.x, vc2iCell.y]) >= objLayout.resSettings.fltLandmarkAreas:
		intArea = -1
	if intArea < 0 and CityGraveyard.here(objLayout, vc2iCell, intStyle, resOverride):
		intArea = Area.GRAVEYARD
	if intArea < 0:
		return -1
	# Not the neighbourhood's pizza shop's district, nor where an airport keeps buildings low.
	if CityAddresses.is_pizza_cell(objLayout, vc2iCell) or not objLayout.objAirports.near_cell(vc2iCell).is_empty():
		return -1
	return intArea


## The same, for searching the map: -1 also where there is no city.
static func find_area(objLayout: CityLayout, vc2iCell: Vector2i) -> int:
	if not objLayout.cell_builds(vc2iCell):
		return -1
	var resOverride: CityCellOverride = objLayout.cell_override(vc2iCell)
	var intStyle: int = objLayout.pick_style(vc2iCell, objLayout.voronoi(vc2iCell)[0])
	if resOverride != null and resOverride.intStyle >= 0:
		intStyle = resOverride.intStyle
	return area_of(objLayout, vc2iCell, intStyle, resOverride)


## The style's values with the area's own streets and blocks.
static func adjust(resStyle: CityDistrictStyle, intArea: int) -> CityDistrictStyle:
	var resOut: CityDistrictStyle = resStyle.duplicate() as CityDistrictStyle
	resOut.fltBlockSize = ARR_BLOCK[intArea].x
	resOut.fltBlockSizeV = ARR_BLOCK[intArea].y
	resOut.fltBlockJitter = 0.3 if intArea == Area.TIMBER_LANES or intArea == Area.SHANTY_TOWN else 0.1
	resOut.fltStreetWidth = 7.0 if intArea == Area.TIMBER_LANES else 10.0
	resOut.fltChamfer = 0.0
	resOut.fltLotDepth = 0.0
	resOut.fltLotSize = 11.0 if intArea == Area.TIMBER_LANES else 24.0
	if intArea == Area.GRAVEYARD:
		resOut.fltLotSize = 30.0
	resOut.fltBuildingGap = CityLayout.FLT_GAP_THIN
	resOut.fltAlleyChance = 0.0
	resOut.fltPlazaChance = 0.0
	resOut.fltParkChance = 0.0
	resOut.fltLandmarkChance = 0.0
	resOut.fltSkyscraperChance = 0.0
	if intArea == Area.TIMBER_LANES:
		# Low enough round the lanes that their roofs show.
		resOut.fltHeightMin = 7.5
		resOut.fltHeightMax = 13.0
	return resOut


# ---------------------------------------------------------------- filling the blocks

## Fills the district's blocks (call once its streets are final, before the drains).
static func plan(objData: CityCellData, objLayout: CityLayout) -> void:
	if objData.intArea < 0:
		return
	var arrWork: Array[Work] = []
	for objBlock: CityCellData.Block in objData.arrBlocks:
		if objBlock.intType != CityCellData.BlockType.BUILDINGS and objBlock.intType != CityCellData.BlockType.PLAZA:
			continue
		var objWork: Work = _start(objData, objLayout, objBlock)
		if objWork != null:
			arrWork.append(objWork)
	# The biggest blocks first: they get the biggest things.
	arrWork.sort_custom(func(objA: Work, objB: Work) -> bool: return CityGeom.area(objA.pckArea) > CityGeom.area(objB.pckArea))
	for intI: int in range(arrWork.size()):
		match objData.intArea:
			Area.TIMBER_LANES:
				_timber(arrWork[intI])
			Area.WALLED_SLUM:
				_slum(arrWork[intI])
			Area.FAIRGROUND:
				_fair(arrWork[intI], intI)
			Area.SHANTY_TOWN:
				_shanty(arrWork[intI])
			Area.REFINERY:
				_refinery(arrWork[intI], intI)
			Area.GRAVEYARD:
				CityGraveyard.fill(arrWork[intI], intI)
		_finish(arrWork[intI])


static func _start(objData: CityCellData, objLayout: CityLayout, objBlock: CityCellData.Block) -> Work:
	var objWork: Work = Work.new()
	objWork.objData = objData
	objWork.objLayout = objLayout
	objWork.objBlock = objBlock
	objWork.pckArea = CityGeom.inset_convex(objBlock.pckPolygon, objLayout.resSettings.fltPavementWidth)
	if objWork.pckArea.size() < 3:
		return null
	for objLot: CityCellData.Lot in objBlock.arrLots:
		if objLot.intType != CityCellData.LotType.PARKING and objLot.intType != CityCellData.LotType.PARK:
			objWork.arrGround.append(objLot.pckPolygon)
			var vc2C: Vector2 = CityGeom.centroid(objLot.pckPolygon)
			var fltReach: float = 0.0
			for vc2P: Vector2 in objLot.pckPolygon:
				fltReach = maxf(fltReach, vc2C.distance_to(vc2P))
			objWork.arrGroundReach.append(Vector3(vc2C.x, vc2C.y, fltReach))
	objWork.intSeed = CitySettings.hash_ints([objData.intSeed, 651, objBlock.vc2iBlock.x, objBlock.vc2iBlock.y, objBlock.intPiece])
	objWork.vc2U = Vector2.RIGHT.rotated(objData.fltGridAngle)
	objWork.vc2V = Vector2(-objWork.vc2U.y, objWork.vc2U.x)
	for vc2P: Vector2 in objWork.pckArea:
		objWork.fltU0 = minf(objWork.fltU0, vc2P.dot(objWork.vc2U))
		objWork.fltU1 = maxf(objWork.fltU1, vc2P.dot(objWork.vc2U))
		objWork.fltV0 = minf(objWork.fltV0, vc2P.dot(objWork.vc2V))
		objWork.fltV1 = maxf(objWork.fltV1, vc2P.dot(objWork.vc2V))
	return objWork


## The block's own lots make way (cut back beside the timber houses, open ground everywhere
## else) and the parts go in.
static func _finish(objWork: Work) -> void:
	if objWork.objLawn != null:
		objWork.objBlock.arrLots = [objWork.objLawn] as Array[CityCellData.Lot]
		objWork.objBlock.arrLots.append_array(objWork.arrParts)
		return
	var bolTimber: bool = objWork.objData.intArea == Area.TIMBER_LANES
	for objLot: CityCellData.Lot in objWork.objBlock.arrLots:
		var bolGoes: bool = not bolTimber
		if bolTimber and objLot.fltHeight > 0.0:
			for intI: int in range(objWork.arrParts.size()):
				var vc3Reach: Vector3 = objWork.arrReach[intI]
				if CityGeom.centroid(objLot.pckPolygon).distance_to(Vector2(vc3Reach.x, vc3Reach.y)) > vc3Reach.z + 12.0:
					continue
				var pckPart: PackedVector2Array = objWork.arrParts[intI].pckPolygon
				if CityGeom.clip_convex(objLot.pckPolygon, pckPart).size() >= 3 and not CityLandmarks._trim(objLot, pckPart):
					bolGoes = true
					break
		if bolGoes and objLot.intType != CityCellData.LotType.PARKING and objLot.intType != CityCellData.LotType.PARK:
			objLot.fltHeight = 0.0
			objLot.intType = CityCellData.LotType.PLAZA if objWork.objData.intArea == Area.FAIRGROUND or bolTimber else CityCellData.LotType.EMPTY
			if objWork.objData.intArea == Area.GRAVEYARD:
				objLot.intType = CityCellData.LotType.GRAVES
			objLot.bolSewerCandidate = false
	objWork.objBlock.arrLots.append_array(objWork.arrParts)


## Puts a part down if there is room for it (fltGap metres clear of the others): vc2Size along
## its front and back from it, facing vc2Front.
static func _put(objWork: Work, intPart: int, vc2Mid: Vector2, vc2Front: Vector2, vc2Size: Vector2, fltGap: float) -> CityCellData.Lot:
	var pckSite: PackedVector2Array = _outline(vc2Mid, vc2Front, vc2Size)
	if not _fits(objWork, pckSite, _outline(vc2Mid, vc2Front, vc2Size + Vector2.ONE * fltGap * 2.0), vc2Mid, vc2Size.length() * 0.5 + fltGap):
		return null
	return _add(objWork, intPart, pckSite, vc2Mid, vc2Front, vc2Size)


static func _outline(vc2Mid: Vector2, vc2Front: Vector2, vc2Size: Vector2) -> PackedVector2Array:
	var vc2A: Vector2 = Vector2(vc2Front.y, -vc2Front.x) * vc2Size.x * 0.5
	var vc2B: Vector2 = vc2Front * vc2Size.y * 0.5
	return CityGeom.positive(PackedVector2Array([vc2Mid + vc2A + vc2B, vc2Mid - vc2A + vc2B, vc2Mid - vc2A - vc2B, vc2Mid + vc2A - vc2B]))


static func _add(objWork: Work, intPart: int, pckSite: PackedVector2Array, vc2Mid: Vector2, vc2Front: Vector2, vc2Size: Vector2) -> CityCellData.Lot:
	var objNew: CityCellData.Lot = CityCellData.Lot.new()
	objNew.intIndex = INT_FIRST_LOT + objWork.arrParts.size()
	objNew.pckPolygon = pckSite
	objNew.intPart = intPart
	objNew.vc2Size = vc2Size
	objNew.vc2Front = vc2Front
	objNew.vc2Door = vc2Mid + vc2Front * vc2Size.y * 0.5
	objNew.fltHeight = ARR_HEIGHT[intPart]
	objNew.fltLit = lerpf(0.45, 0.75, objWork.roll([1, objNew.intIndex]))
	# The type is only for the map's colours.
	match intPart:
		Part.LANE, Part.GRAVE_PATH:
			objNew.intType = CityCellData.LotType.PLAZA
		Part.TIMBER_HOUSE, Part.TOMB, Part.CHAPEL, Part.MAUSOLEUM, Part.GRAVE_GATE, Part.GRAVE_WALL:
			objNew.intType = CityCellData.LotType.GOTHIC
		Part.SLUM_TOWER, Part.SLUM_WALL:
			objNew.intType = CityCellData.LotType.MIDRISE
		_:
			objNew.intType = CityCellData.LotType.KIOSK if objWork.objData.intArea == Area.FAIRGROUND else CityCellData.LotType.WAREHOUSE
	objWork.arrParts.append(objNew)
	objWork.arrReach.append(Vector3(vc2Mid.x, vc2Mid.y, vc2Size.length() * 0.5))
	return objNew


## True if pckSite is inside the block, on dry ground where lots stood, and pckRoom (the same
## with its gap) is clear of the parts already there.
static func _fits(objWork: Work, pckSite: PackedVector2Array, pckRoom: PackedVector2Array, vc2Mid: Vector2, fltReach: float) -> bool:
	for vc2P: Vector2 in pckSite:
		if not CityGeom.contains_convex(objWork.pckArea, vc2P):
			return false
	for intI: int in range(objWork.arrParts.size()):
		var vc3Other: Vector3 = objWork.arrReach[intI]
		if vc2Mid.distance_to(Vector2(vc3Other.x, vc3Other.y)) < fltReach + vc3Other.z \
				and CityGeom.clip_convex(objWork.arrParts[intI].pckPolygon, pckRoom).size() >= 3:
			return false
	if _covered(objWork, pckSite, vc2Mid, fltReach) < CityGeom.area(pckSite) * FLT_COVER:
		return false
	var objData: CityCellData = objWork.objData
	if objData.bolShore:
		for vc2P: Vector2 in pckSite:
			if objWork.objLayout.objRegion.is_water(objData.fltOriginX + vc2P.x, objData.fltOriginZ + vc2P.y):
				return false
	for pckArea: PackedVector2Array in objData.arrCorridors:
		if not Geometry2D.intersect_polygons(pckSite, pckArea).is_empty():
			return false
	for objRoad: CityCellData.Road in objData.arrRoads:
		if objRoad.intClass == CityCellData.RoadClass.ALLEY and CityGeom.clip_convex(CityGeom.ribbon(objRoad.vc2A, objRoad.vc2B, objRoad.fltWidth), pckSite).size() >= 3:
			return false
	return true


## How much of an outline lies on ground the block's lots stood on, square metres.
static func _covered(objWork: Work, pckSite: PackedVector2Array, vc2Mid: Vector2, fltReach: float) -> float:
	var fltOut: float = 0.0
	for intI: int in range(objWork.arrGround.size()):
		var vc3Lot: Vector3 = objWork.arrGroundReach[intI]
		if vc2Mid.distance_to(Vector2(vc3Lot.x, vc3Lot.y)) > fltReach + vc3Lot.z:
			continue
		var pckPart: PackedVector2Array = CityGeom.clip_convex(objWork.arrGround[intI], pckSite)
		if pckPart.size() >= 3:
			fltOut += CityGeom.area(pckPart)
	return fltOut


## The way out to the nearest street, square to the grid.
static func _to_street(objWork: Work, vc2At: Vector2) -> Vector2:
	var vc2Best: Vector2 = objWork.vc2U
	var fltBest: float = INF
	for vc2Way: Vector2 in [objWork.vc2U, -objWork.vc2U, objWork.vc2V, -objWork.vc2V]:
		var fltEdge: float = -INF
		for vc2P: Vector2 in objWork.pckArea:
			fltEdge = maxf(fltEdge, vc2P.dot(vc2Way))
		if fltEdge - vc2At.dot(vc2Way) < fltBest:
			fltBest = fltEdge - vc2At.dot(vc2Way)
			vc2Best = vc2Way
	return vc2Best


## Spots all over the block on a grid of fltStep, in an order picked by the seed; the ones
## nearest the middle first if bolMiddle.
static func _spots(objWork: Work, fltStep: float, intSalt: int, bolMiddle: bool) -> Array[Vector2]:
	var arrFound: Array = []
	var vc2Mid: Vector2 = CityGeom.centroid(objWork.pckArea)
	var intU: int = maxi(floori((objWork.fltU1 - objWork.fltU0) / fltStep), 1)
	var intV: int = maxi(floori((objWork.fltV1 - objWork.fltV0) / fltStep), 1)
	for intA: int in range(intU):
		for intB: int in range(intV):
			var vc2At: Vector2 = objWork.at(lerpf(objWork.fltU0, objWork.fltU1, (float(intA) + 0.5) / float(intU)),
				lerpf(objWork.fltV0, objWork.fltV1, (float(intB) + 0.5) / float(intV)))
			if CityGeom.contains_convex(objWork.pckArea, vc2At):
				arrFound.append([vc2At.distance_to(vc2Mid) if bolMiddle else objWork.roll([2, intSalt, intA, intB]), vc2At])
	arrFound.sort_custom(func(arrA: Array, arrB: Array) -> bool: return float(arrA[0]) < float(arrB[0]))
	var arrOut: Array[Vector2] = []
	for arrSpot: Array in arrFound:
		arrOut.append(arrSpot[1])
	return arrOut


## Puts up to intCount of a part anywhere it fits, square to the grid; returns how many went in.
static func _scatter(objWork: Work, intPart: int, intCount: int, fltGap: float, fltStep: float, bolMiddle: bool) -> int:
	var intDone: int = 0
	for vc2At: Vector2 in _spots(objWork, fltStep, intPart, bolMiddle):
		if intDone >= intCount:
			break
		var vc2Front: Vector2 = _to_street(objWork, vc2At)
		if _put(objWork, intPart, vc2At, vc2Front, ARR_SIZE[intPart], fltGap) != null \
				or _put(objWork, intPart, vc2At, Vector2(-vc2Front.y, vc2Front.x), ARR_SIZE[intPart], fltGap) != null:
			intDone += 1
	return intDone


# ---------------------------------------------------------------- crooked timber lanes

## A narrow crooked lane right through the block the long way, timber houses shoulder to shoulder
## along both sides of it. The block's own gothic houses stay on the streets round it.
static func _timber(objWork: Work) -> void:
	var bolAlongU: bool = objWork.fltU1 - objWork.fltU0 >= objWork.fltV1 - objWork.fltV0
	var vc2A: Vector2 = objWork.vc2U if bolAlongU else objWork.vc2V
	var vc2B: Vector2 = objWork.vc2V if bolAlongU else objWork.vc2U
	var fltA0: float = objWork.fltU0 if bolAlongU else objWork.fltV0
	var fltA1: float = objWork.fltU1 if bolAlongU else objWork.fltV1
	var fltLong: float = fltA1 - fltA0
	var fltDeep: float = (objWork.fltV1 - objWork.fltV0) if bolAlongU else (objWork.fltU1 - objWork.fltU0)
	if fltLong < 30.0 or fltDeep < 28.0:
		return
	var fltMid: float = CityGeom.centroid(objWork.pckArea).dot(vc2B)
	var fltSway: float = clampf((fltDeep - 28.0) * 0.5, 0.0, 4.5)
	# From street to street, a bend every 15 m or so.
	var intBends: int = maxi(roundi(fltLong / 15.0), 2)
	var arrLine: Array[Vector2] = []
	for intI: int in range(intBends + 1):
		var fltAt: float = fltA0 + fltLong * float(intI) / float(intBends)
		if intI == 0:
			fltAt -= 6.0
		elif intI == intBends:
			fltAt += 6.0
		else:
			fltAt += (objWork.roll([10, intI]) - 0.5) * 6.0
		arrLine.append(vc2A * fltAt + vc2B * (fltMid + (objWork.roll([11, intI]) * 2.0 - 1.0) * fltSway))
	for intI: int in range(intBends):
		var vc2D: Vector2 = (arrLine[intI + 1] - arrLine[intI]).normalized()
		var vc2P: Vector2 = arrLine[intI] - vc2D * 0.7
		var vc2Q: Vector2 = arrLine[intI + 1] + vc2D * 0.7
		var pckLane: PackedVector2Array = CityGeom.clip_convex(CityGeom.ribbon(vc2P, vc2Q, FLT_LANE_WIDTH), objWork.objBlock.pckPolygon)
		if pckLane.size() < 3 or _off_limits(objWork, pckLane):
			continue
		_add(objWork, Part.LANE, pckLane, (vc2P + vc2Q) * 0.5, Vector2(-vc2D.y, vc2D.x), Vector2(vc2P.distance_to(vc2Q), FLT_LANE_WIDTH))
	if objWork.arrParts.is_empty():
		return
	for intI: int in range(intBends):
		var vc2D: Vector2 = (arrLine[intI + 1] - arrLine[intI]).normalized()
		var fltEnd: float = arrLine[intI].distance_to(arrLine[intI + 1])
		for fltSide: float in [1.0, -1.0]:
			var vc2N: Vector2 = Vector2(-vc2D.y, vc2D.x) * fltSide
			var fltS: float = 0.0
			var intTry: int = 0
			while fltS < fltEnd and intTry < 40:
				intTry += 1
				var vc2Size: Vector2 = Vector2(lerpf(5.0, 8.2, objWork.roll([12, intI, int(fltSide), intTry])), lerpf(8.5, 11.0, objWork.roll([13, intI, int(fltSide), intTry])))
				if vc2Size.x > fltEnd - fltS:
					vc2Size.x = maxf(fltEnd - fltS, 4.4)
				var vc2Mid: Vector2 = arrLine[intI] + vc2D * (fltS + vc2Size.x * 0.5) + vc2N * (FLT_LANE_WIDTH * 0.5 + FLT_LANE_GAP + vc2Size.y * 0.5)
				var objHouse: CityCellData.Lot = _put(objWork, Part.TIMBER_HOUSE, vc2Mid, -vc2N, vc2Size, 0.0)
				if objHouse == null:
					fltS += 1.0
					continue
				objHouse.fltHeight = 7.6 if objWork.roll([14, objHouse.intIndex]) < 0.45 else 10.2
				fltS += vc2Size.x + 0.05


## True if a piece of lane would run onto a highway, an entrance or water.
static func _off_limits(objWork: Work, pckLane: PackedVector2Array) -> bool:
	var objData: CityCellData = objWork.objData
	for pckArea: PackedVector2Array in objData.arrCorridors:
		if not Geometry2D.intersect_polygons(pckLane, pckArea).is_empty():
			return true
	if _covered(objWork, pckLane, CityGeom.centroid(pckLane), 25.0) < CityGeom.area(pckLane) * 0.3:
		return true
	if objData.bolShore:
		for vc2P: Vector2 in pckLane:
			if objWork.objLayout.objRegion.is_water(objData.fltOriginX + vc2P.x, objData.fltOriginZ + vc2P.y):
				return true
	return false


# ---------------------------------------------------------------- walled slum

## Towers nearly touching, tallest in the middle, inside a wall with a gate on every side.
static func _slum(objWork: Work) -> void:
	const FLT_WALL: float = 0.8
	var intCount: int = objWork.pckArea.size()
	for intI: int in range(intCount):
		var vc2A: Vector2 = objWork.pckArea[intI]
		var vc2B: Vector2 = objWork.pckArea[(intI + 1) % intCount]
		var fltLong: float = vc2A.distance_to(vc2B)
		if fltLong < 9.0:
			continue
		var vc2D: Vector2 = (vc2B - vc2A) / fltLong
		# Positive winding: this way is out.
		var vc2Out: Vector2 = Vector2(vc2D.y, -vc2D.x)
		var fltHalf: float = (fltLong - 2.4 - 5.0) * 0.5
		if fltHalf < 1.0:
			continue
		for fltSide: float in [-1.0, 1.0]:
			# In lengths, so each stands level on its own bit of slope.
			var intParts: int = maxi(ceili(fltHalf / 14.0), 1)
			for intP: int in range(intParts):
				var fltAt: float = fltSide * (2.5 + fltHalf * (float(intP) + 0.5) / float(intParts))
				_put(objWork, Part.SLUM_WALL, (vc2A + vc2B) * 0.5 + vc2D * fltAt - vc2Out * (FLT_WALL * 0.5 + 0.65), vc2Out,
					Vector2(fltHalf / float(intParts) - 0.02, FLT_WALL), 0.0)
	var vc2Mid: Vector2 = CityGeom.centroid(objWork.pckArea)
	var fltFar: float = maxf(objWork.fltU1 - objWork.fltU0, objWork.fltV1 - objWork.fltV0) * 0.5
	var intU: int = maxi(roundi((objWork.fltU1 - objWork.fltU0 - 3.0) / 14.2), 1)
	var intV: int = maxi(roundi((objWork.fltV1 - objWork.fltV0 - 3.0) / 14.2), 1)
	var fltStepU: float = (objWork.fltU1 - objWork.fltU0 - 3.0) / float(intU)
	var fltStepV: float = (objWork.fltV1 - objWork.fltV0 - 3.0) / float(intV)
	var dicPlaced: Dictionary[Vector2i, CityCellData.Lot] = {}
	for intA: int in range(intU):
		for intB: int in range(intV):
			var vc2At: Vector2 = objWork.at(objWork.fltU0 + 1.5 + (float(intA) + 0.5) * fltStepU, objWork.fltV0 + 1.5 + (float(intB) + 0.5) * fltStepV)
			var vc2Front: Vector2 = objWork.vc2V if objWork.roll([20, intA, intB]) < 0.5 else -objWork.vc2V
			var vc2Size: Vector2 = Vector2(fltStepU, fltStepV) - Vector2.ONE * lerpf(1.6, 2.6, objWork.roll([21, intA, intB]))
			var objTower: CityCellData.Lot = _put(objWork, Part.SLUM_TOWER, vc2At, vc2Front, vc2Size, 0.4)
			if objTower != null:
				dicPlaced[Vector2i(intA, intB)] = objTower
				_slum_height(objWork, objTower, vc2At, vc2Mid, fltFar)
				continue
			# At a slanting edge: smaller ones where they fit.
			for vc2Off: Vector2 in [Vector2(-0.25, -0.25), Vector2(0.25, -0.25), Vector2(-0.25, 0.25), Vector2(0.25, 0.25)]:
				var vc2Small: Vector2 = vc2At + objWork.vc2U * vc2Off.x * fltStepU + objWork.vc2V * vc2Off.y * fltStepV
				var objSmall: CityCellData.Lot = _put(objWork, Part.SLUM_TOWER, vc2Small, vc2Front, Vector2(fltStepU, fltStepV) * 0.5 - Vector2.ONE * 1.0, 0.4)
				if objSmall != null:
					_slum_height(objWork, objSmall, vc2Small, vc2Mid, fltFar)
	# Footbridges to the next tower along its front (x in the tower's own frame).
	for vc2iAt: Vector2i in dicPlaced:
		var objTower: CityCellData.Lot = dicPlaced[vc2iAt]
		var intWay: int = 1 if Vector2(objTower.vc2Front.y, -objTower.vc2Front.x).dot(objWork.vc2U) > 0.0 else -1
		var objNext: CityCellData.Lot = dicPlaced.get(vc2iAt + Vector2i(intWay, 0))
		if objNext != null and objWork.roll([22, vc2iAt.x, vc2iAt.y]) < 0.6:
			objTower.fltJoin = minf(objTower.fltHeight, objNext.fltHeight)


static func _slum_height(objWork: Work, objTower: CityCellData.Lot, vc2At: Vector2, vc2Mid: Vector2, fltFar: float) -> void:
	var fltOut: float = clampf(vc2At.distance_to(vc2Mid) / maxf(fltFar, 1.0), 0.0, 1.0)
	objTower.fltHeight = roundf((lerpf(46.0, 31.0, fltOut) + (objWork.roll([23, objTower.intIndex]) - 0.5) * 12.0) / 2.8) * 2.8


# ---------------------------------------------------------------- night fairground

## One big ride, a few smaller ones, a lit gate on the street and stalls in the space left.
static func _fair(objWork: Work, intOrder: int) -> void:
	var arrBig: Array[int] = [Part.BIG_WHEEL, Part.COASTER, Part.BIG_TOP]
	for intI: int in range(arrBig.size()):
		if _scatter(objWork, arrBig[(intOrder + intI) % arrBig.size()], 1, 3.0, 7.0, true) > 0:
			break
	_gates(objWork)
	var arrRides: Array[int] = [Part.CAROUSEL, Part.SWING_TOWER, Part.HELTER_SKELTER, Part.DODGEMS]
	for intI: int in range(arrRides.size()):
		_scatter(objWork, arrRides[(intOrder + intI) % arrRides.size()], 1, 3.0, 9.0, false)
	_scatter(objWork, Part.STALL, 34, 1.5, 6.0, false)


## A lit gate in the middle of the two longest sides.
static func _gates(objWork: Work) -> void:
	var arrEdges: Array = []
	var intCount: int = objWork.pckArea.size()
	for intI: int in range(intCount):
		arrEdges.append([-objWork.pckArea[intI].distance_to(objWork.pckArea[(intI + 1) % intCount]), intI])
	arrEdges.sort_custom(func(arrA: Array, arrB: Array) -> bool: return float(arrA[0]) < float(arrB[0]))
	for intI: int in range(mini(2, intCount)):
		var vc2A: Vector2 = objWork.pckArea[int(arrEdges[intI][1])]
		var vc2B: Vector2 = objWork.pckArea[(int(arrEdges[intI][1]) + 1) % intCount]
		var vc2D: Vector2 = (vc2B - vc2A).normalized()
		var vc2Out: Vector2 = Vector2(vc2D.y, -vc2D.x)
		_put(objWork, Part.FAIR_GATE, (vc2A + vc2B) * 0.5 - vc2Out * 1.4, vc2Out, ARR_SIZE[Part.FAIR_GATE], 0.5)


# ---------------------------------------------------------------- shanty town

## Beached boats, stacks of containers at all angles, and shacks in between.
static func _shanty(objWork: Work) -> void:
	_leaning(objWork, Part.BOAT_HOME, 3, 1.6, 13.0, 1.2)
	_leaning(objWork, Part.STACK_HOME, 26, 0.9, 7.5, 0.22)
	_leaning(objWork, Part.SHACK, 26, 0.7, 4.5, 0.3)
	for objPart: CityCellData.Lot in objWork.arrParts:
		if objPart.intPart == Part.STACK_HOME:
			# One to four containers high.
			objPart.fltHeight = 2.6 * float(1 + floori(objWork.roll([30, objPart.intIndex]) * objWork.roll([31, objPart.intIndex]) * 2.0 + objWork.roll([32, objPart.intIndex]) * 2.0))


## Like _scatter, but each is turned off the grid by up to fltTurn radians.
static func _leaning(objWork: Work, intPart: int, intCount: int, fltGap: float, fltStep: float, fltTurn: float) -> void:
	var intDone: int = 0
	var intTry: int = 0
	for vc2At: Vector2 in _spots(objWork, fltStep, intPart, false):
		if intDone >= intCount:
			break
		intTry += 1
		var vc2Front: Vector2 = _to_street(objWork, vc2At).rotated((objWork.roll([33, intPart, intTry]) - 0.5) * 2.0 * fltTurn)
		if _put(objWork, intPart, vc2At, vc2Front, ARR_SIZE[intPart], fltGap) != null \
				or _put(objWork, intPart, vc2At, Vector2(-vc2Front.y, vc2Front.x), ARR_SIZE[intPart], fltGap) != null:
			intDone += 1


# ---------------------------------------------------------------- refinery

## A pipe rack down the middle, columns, furnaces and gas spheres beside it, tanks in the rest;
## a flare stack in every other block.
static func _refinery(objWork: Work, intOrder: int) -> void:
	var bolAlongU: bool = objWork.fltU1 - objWork.fltU0 >= objWork.fltV1 - objWork.fltV0
	var vc2Side: Vector2 = objWork.vc2V if bolAlongU else objWork.vc2U
	var fltLong: float = maxf(objWork.fltU1 - objWork.fltU0, objWork.fltV1 - objWork.fltV0)
	var vc2Mid: Vector2 = CityGeom.centroid(objWork.pckArea)
	for fltShare: float in [0.85, 0.65, 0.45, 0.3]:
		# Whole bays of 7.5 m.
		var fltRack: float = floorf(fltLong * fltShare / 7.5) * 7.5
		if fltRack >= 15.0 and _put(objWork, Part.PIPE_RACK, vc2Mid, vc2Side, Vector2(fltRack, 6.0), 0.0) != null:
			break
	if intOrder % 2 == 0:
		_scatter(objWork, Part.FLARE_STACK, 1, 4.0, 8.0, false)
	_scatter(objWork, Part.COLUMNS, 2, 2.5, 6.0, true)
	_scatter(objWork, Part.FURNACE, 1, 2.5, 6.0, true)
	_scatter(objWork, Part.SPHERES, 1, 3.0, 7.0, false)
	_scatter(objWork, Part.TANK, 6, 2.0, 6.0, false)
