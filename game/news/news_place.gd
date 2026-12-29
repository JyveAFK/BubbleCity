class_name NewsPlace
extends RefCounted
## Finds where a news event happens, near your pizza place, and what the maps draw of it. For a worker
## thread: find() fills in the NewsEvent, or says there is nowhere for it. The same roll always gives the
## same place in the same city.

const INT_TRIES: int = 12
## A jam needs this much main road to be worth it, metres.
const FLT_JAM_LEAST: float = 700.0
## Bridges to close: this long at most, and no further from home, metres. This many of the nearest are tried.
const FLT_BRIDGE_LONGEST: float = 700.0
const FLT_BRIDGE_FAR: float = 1500.0
const INT_BRIDGES: int = 5
## The way round a closed road may be this long, metres.
const FLT_ROUND_MOST: float = 4500.0
## With no bridge to close, this much of a main road is, metres.
const FLT_BURST: float = 40.0
## The maps' stripes, the outline's dashes and the gaps between them, and the bars across jammed roads, metres.
const FLT_STRIPES: float = 48.0
const FLT_DASH: float = 26.0
const FLT_DASH_GAP: float = 16.0
const FLT_BARS: float = 22.0
const FLT_BAR_WIDE: float = 11.0
## Checkpoints are at least this far apart, in stretches of road at least this long with no street joining, metres.
const FLT_CHECKS_APART: float = 90.0
const FLT_CHECK_ROOM: float = 44.0
## Fewer of a district's buildings than this share are not worth a festival.
const FLT_FEW: float = 0.05
## A lockdown's barriers stand this far in from the edge of the road round the district, metres.
const FLT_ROW_IN: float = 9.0
## A race goes round this far from its middle, and is at least and at most this long, metres.
const FLT_RACE_OUT: float = 330.0
const FLT_RACE_LEAST: float = 1300.0
const FLT_RACE_MOST: float = 5000.0

## With no shore near, a flood is no further from home than this, metres, and the drains get the blame.
const FLT_FLOOD_FAR: float = 700.0
const STR_FLOOD_DRAINS: String = "The drains can't take the rain and the streets of {place} are under water. Cars crawl through it, a hoverbike glides over it, and a jetski can take the road."

var objLayout: CityLayout
## The layouts there are already; the ones made here are added.
var dicReady: Dictionary[Vector2i, CityCellData] = {}
var resKind: NewsKind
var intRoll: int = 0
var fltHomeX: float = 0.0
var fltHomeZ: float = 0.0
## NewsSettings.intChecks.
var intChecks: int = 4
## Where _way() measures from.
var _fltWayX: float = 0.0
var _fltWayZ: float = 0.0


## Whether a district has city in it and is of the kind the mission wants (Mission.intArea).
func _suits(vc2iCell: Vector2i) -> bool:
	return objLayout.cell_builds(vc2iCell) and (_area() == Mission.INT_ANY_AREA or int(objLayout.cell_summary(vc2iCell)["style"]) == _area())


func _area() -> int:
	return (resKind as Mission).intArea if resKind is Mission else Mission.INT_ANY_AREA


## How many districts to try: more where only some will do.
func _tries() -> int:
	return INT_TRIES * (5 if resKind.bolLockdown or _area() != Mission.INT_ANY_AREA else 1)


## The middle of a spot it could be at, by its roll.
func _spot(intTry: int) -> Vector2i:
	var fltAngle: float = CitySettings.rand01([intRoll, intTry, 1]) * TAU
	var fltOut: float = lerpf(resKind.vc2Far.x, resKind.vc2Far.y, CitySettings.rand01([intRoll, intTry, 2]))
	return objLayout.cell_at(fltHomeX + cos(fltAngle) * fltOut, fltHomeZ + sin(fltAngle) * fltOut)


## Fills in where objEvent is. False if there is nowhere for it.
func find(objEvent: NewsEvent) -> bool:
	resKind = objEvent.resKind
	intRoll = objEvent.intRoll
	if resKind.bolCloses:
		return _close(objEvent)
	if resKind.fltDispute > 0.0:
		objEvent.intFaction = intRoll % CityFactions.ARR_RIVALS.size()
		objEvent.intRival = CityFactions.ARR_RIVALS[objEvent.intFaction]
	if resKind.is_city_wide():
		objEvent.bolPlaced = true
		return true
	if resKind.bolRace:
		return _race(objEvent)
	if resKind.bolFlood:
		return _flood(objEvent)
	for intTry: int in range(_tries()):
		if _suits(_spot(intTry)) and _change(objEvent, _spot(intTry)):
			objEvent.bolPlaced = true
			return true
	return false


## Takes the area round a district and changes in it what the kind says, together. False if one of them can't be there.
func _change(objEvent: NewsEvent, vc2iMiddle: Vector2i) -> bool:
	if resKind.bolLockdown and int(objLayout.cell_summary(vc2iMiddle)["style"]) != CityDistrictStyle.Style.CORE:
		return false
	_take_area(objEvent, vc2iMiddle)
	objEvent.arrClosures = []
	if resKind.bolJam and not _find_jam(objEvent):
		return false
	if resKind.bolChecks and not _find_checks(objEvent):
		return false
	if resKind.bolLockdown and not _lock_down(objEvent):
		return false
	if resKind.bolFestival:
		objEvent.intFaction = _most_common(_data(vc2iMiddle))
	if resKind.bolBlackout:
		objEvent.pckEdges = _edges(objLayout.voronoi(vc2iMiddle)[0])
	return true


# ---------------------------------------------------------------- an area

func _data(vc2iCell: Vector2i) -> CityCellData:
	if not dicReady.has(vc2iCell):
		dicReady[vc2iCell] = objLayout.make_cell(vc2iCell)
	return dicReady[vc2iCell]


## The middle district and the built ones round it, with their outline.
func _take_area(objEvent: NewsEvent, vc2iMiddle: Vector2i) -> void:
	var arrCells: Array[Vector2i] = [vc2iMiddle]
	var arrEdge: Array[Vector2i] = [vc2iMiddle]
	for intStep: int in range(resKind.intReach):
		var arrNext: Array[Vector2i] = []
		for vc2iCell: Vector2i in arrEdge:
			for vc2iBeside: Vector2i in objLayout.voronoi(vc2iCell)[1]:
				if not arrCells.has(vc2iBeside) and objLayout.cell_builds(vc2iBeside):
					arrCells.append(vc2iBeside)
					arrNext.append(vc2iBeside)
		arrEdge = arrNext
	var arrSite: Array[float] = objLayout.site_world(vc2iMiddle)
	objEvent.arrCells = arrCells
	objEvent.fltX = arrSite[0]
	objEvent.fltZ = arrSite[1]
	objEvent.fltBaseX = float(vc2iMiddle.x) * objLayout.fltCell
	objEvent.fltBaseZ = float(vc2iMiddle.y) * objLayout.fltCell
	objEvent.strPlace = CityNames.district_name(CitySettings.hash_ints([objLayout.intLayoutSeed, vc2iMiddle.x, vc2iMiddle.y]))
	var arrAll: Array[PackedVector2Array] = []
	for vc2iCell: Vector2i in arrCells:
		var vc2Shift: Vector2 = Vector2(vc2iCell - vc2iMiddle) * objLayout.fltCell
		var pckOne: PackedVector2Array = objLayout.voronoi(vc2iCell)[0]
		for intI: int in range(pckOne.size()):
			pckOne[intI] += vc2Shift
		# Grown first, so that neighbours overlap.
		arrAll = _add_outline(arrAll, Geometry2D.offset_polygon(pckOne, NewsEvent.FLT_GROW)[0])
	objEvent.arrOutlines = arrAll
	_draw_outline(objEvent)


## arrAll with one more joined on. Holes are filled.
static func _add_outline(arrAll: Array[PackedVector2Array], pckMore: PackedVector2Array) -> Array[PackedVector2Array]:
	var pckGrown: PackedVector2Array = pckMore
	var arrOut: Array[PackedVector2Array] = []
	for pckOther: PackedVector2Array in arrAll:
		var arrJoined: Array[PackedVector2Array] = Geometry2D.merge_polygons(pckGrown, pckOther)
		var arrOuter: Array[PackedVector2Array] = []
		for pckOne: PackedVector2Array in arrJoined:
			if not Geometry2D.is_polygon_clockwise(pckOne):
				arrOuter.append(pckOne)
		if arrOuter.size() == 1:
			pckGrown = arrOuter[0]
		else:
			arrOut.append(pckOther)
	arrOut.append(pckGrown)
	return arrOut


## What the maps draw of it.
static func _draw_outline(objEvent: NewsEvent) -> void:
	objEvent.pckStripes = PackedVector2Array()
	objEvent.pckDashes = PackedVector2Array()
	var vc2Along: Vector2 = Vector2(1.0, -1.0).normalized()
	var vc2Across: Vector2 = Vector2(1.0, 1.0).normalized()
	for pckOutline: PackedVector2Array in objEvent.arrOutlines:
		var fltLeast: float = INF
		var fltMost: float = -INF
		var fltEnd: float = 0.0
		for vc2P: Vector2 in pckOutline:
			fltLeast = minf(fltLeast, vc2P.dot(vc2Across))
			fltMost = maxf(fltMost, vc2P.dot(vc2Across))
			fltEnd = maxf(fltEnd, absf(vc2P.dot(vc2Along)))
		var fltAt: float = ceilf(fltLeast / FLT_STRIPES) * FLT_STRIPES
		while fltAt < fltMost:
			var pckLine: PackedVector2Array = PackedVector2Array([vc2Across * fltAt - vc2Along * (fltEnd + 1.0), vc2Across * fltAt + vc2Along * (fltEnd + 1.0)])
			for pckPiece: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(pckLine, pckOutline):
				objEvent.pckStripes.append(pckPiece[0])
				objEvent.pckStripes.append(pckPiece[-1])
			fltAt += FLT_STRIPES
		# The dashes carry on round the corners.
		var fltInto: float = 0.0
		for intI: int in range(pckOutline.size()):
			var vc2A: Vector2 = pckOutline[intI]
			var vc2B: Vector2 = pckOutline[(intI + 1) % pckOutline.size()]
			var fltLong: float = vc2A.distance_to(vc2B)
			var fltS: float = -fltInto
			while fltS < fltLong:
				if fltS + FLT_DASH > 0.0:
					objEvent.pckDashes.append(vc2A.lerp(vc2B, maxf(fltS, 0.0) / maxf(fltLong, 0.01)))
					objEvent.pckDashes.append(vc2A.lerp(vc2B, minf(fltS + FLT_DASH, fltLong) / maxf(fltLong, 0.01)))
				fltS += FLT_DASH + FLT_DASH_GAP
			fltInto = FLT_DASH + FLT_DASH_GAP - (fltS - fltLong)


## Bars across the main roads in the area. False if there are too few of those.
func _find_jam(objEvent: NewsEvent) -> bool:
	objEvent.pckBars = PackedVector2Array()
	var fltFound: float = 0.0
	var dicSeen: Dictionary[Vector2i, bool] = {}
	for vc2iCell: Vector2i in objEvent.arrCells:
		var objData: CityCellData = _data(vc2iCell)
		var vc2Shift: Vector2 = Vector2(objData.fltOriginX - objEvent.fltBaseX, objData.fltOriginZ - objEvent.fltBaseZ)
		for objRoad: CityCellData.Road in objData.arrRoads:
			if not NewsRoads.is_main(objRoad.intClass) or objRoad.bolOneWay or objRoad.length() < 4.0:
				continue
			var vc2D: Vector2 = objRoad.direction()
			var vc2Side: Vector2 = Vector2(-vc2D.y, vc2D.x) * FLT_BAR_WIDE
			var fltS: float = FLT_BARS * 0.5
			while fltS < objRoad.length():
				var vc2P: Vector2 = objRoad.vc2A + vc2D * fltS + vc2Shift
				var vc2iKey: Vector2i = Vector2i((vc2P / (FLT_BARS * 0.8)).round())
				if not dicSeen.has(vc2iKey) and objEvent.holds(objEvent.fltBaseX + vc2P.x, objEvent.fltBaseZ + vc2P.y):
					dicSeen[vc2iKey] = true
					objEvent.pckBars.append(vc2P - vc2Side)
					objEvent.pckBars.append(vc2P + vc2Side)
					fltFound += FLT_BARS
				fltS += FLT_BARS
	return fltFound >= FLT_JAM_LEAST


# ---------------------------------------------------------------- a closed road

## Closes a bridge near home that has a way round, or else a piece of a main road.
func _close(objEvent: NewsEvent) -> bool:
	var arrNear: Array[NewsClosure] = _bridges()
	# From somewhere in the row on, so that it isn't the same one each night.
	var intFrom: int = intRoll % maxi(mini(arrNear.size(), INT_BRIDGES), 1)
	for intI: int in range(mini(arrNear.size(), INT_BRIDGES)):
		var objBridge: NewsClosure = arrNear[(intFrom + intI) % mini(arrNear.size(), INT_BRIDGES)]
		if _has_way_round(objBridge):
			_take_closure(objEvent, objBridge)
			return true
	for intTry: int in range(_tries()):
		var objBurst: NewsClosure = _main_road(intTry)
		if objBurst != null and _has_way_round(objBurst):
			_take_closure(objEvent, objBurst)
			objEvent.strShortNow = "Road closed"
			objEvent.strTitleNow = "Burst water main on {road}"
			objEvent.strWhatNow = "A water main has burst on {road}. Part of the road is closed to everything on wheels. The way on your map goes round it."
			return true
	return false


func _take_closure(objEvent: NewsEvent, objClosure: NewsClosure) -> void:
	objEvent.arrClosures = [objClosure]
	objEvent.fltX = objClosure.fltX
	objEvent.fltZ = objClosure.fltZ
	objEvent.fltBaseX = floorf(objClosure.fltX)
	objEvent.fltBaseZ = floorf(objClosure.fltZ)
	objEvent.bolPlaced = true


## The crossings near home, the nearest first: only in the districts that are laid out already.
func _bridges() -> Array[NewsClosure]:
	var arrOut: Array[NewsClosure] = []
	for vc2iCell: Vector2i in dicReady:
		if _area() != Mission.INT_ANY_AREA and not _suits(vc2iCell):
			continue
		var objData: CityCellData = dicReady[vc2iCell]
		for objRoad: CityCellData.Road in objData.arrRoads:
			if objRoad.intDeck == CityCellData.Deck.GROUND or objRoad.fltSpanLength < 30.0 or objRoad.fltSpanLength > FLT_BRIDGE_LONGEST:
				continue
			# Each crossing once, from the piece its middle is in.
			var fltMid: float = objRoad.fltSpanStart + objRoad.fltSpanLength * 0.5
			if fltMid < 0.0 or fltMid > objRoad.length():
				continue
			var objBridge: NewsClosure = NewsClosure.new()
			objBridge.bolBridge = true
			objBridge.vc2Way = objRoad.direction()
			objBridge.fltX = objData.fltOriginX + float(objRoad.vc2A.x) + float(objBridge.vc2Way.x) * fltMid
			objBridge.fltZ = objData.fltOriginZ + float(objRoad.vc2A.y) + float(objBridge.vc2Way.y) * fltMid
			objBridge.fltLong = objRoad.fltSpanLength - NewsClosure.FLT_IN * 2.0
			objBridge.fltWide = objRoad.fltWidth
			objBridge.fltHeightA = objRoad.height_at(objRoad.fltSpanStart + NewsClosure.FLT_IN) + CityStreets.Y_DECK
			objBridge.fltHeightB = objRoad.height_at(objRoad.fltSpanStart + objRoad.fltSpanLength - NewsClosure.FLT_IN) + CityStreets.Y_DECK
			objBridge.strRoad = objRoad.strName
			objBridge.strSign = "BRIDGE CLOSED"
			var bolKnown: bool = _from_home(objBridge) > FLT_BRIDGE_FAR
			for objOther: NewsClosure in arrOut:
				bolKnown = bolKnown or Vector2(objOther.fltX - objBridge.fltX, objOther.fltZ - objBridge.fltZ).length() < 5.0
			if not bolKnown:
				arrOut.append(objBridge)
	arrOut.sort_custom(func(objA: NewsClosure, objB: NewsClosure) -> bool: return _from_home(objA) < _from_home(objB))
	return arrOut


func _from_home(objClosure: NewsClosure) -> float:
	return Vector2(objClosure.fltX - fltHomeX, objClosure.fltZ - fltHomeZ).length()


## The middle of some main road on dry land, or null.
func _main_road(intTry: int) -> NewsClosure:
	var fltAngle: float = CitySettings.rand01([intRoll, intTry, 5]) * TAU
	var fltOut: float = lerpf(resKind.vc2Far.x, resKind.vc2Far.y, CitySettings.rand01([intRoll, intTry, 6]))
	var vc2iCell: Vector2i = objLayout.cell_at(fltHomeX + cos(fltAngle) * fltOut, fltHomeZ + sin(fltAngle) * fltOut)
	if not _suits(vc2iCell):
		return null
	var objData: CityCellData = _data(vc2iCell)
	var objBest: CityCellData.Road = null
	for objRoad: CityCellData.Road in objData.arrRoads:
		if NewsRoads.is_main(objRoad.intClass) and objRoad.intDeck == CityCellData.Deck.GROUND and not objRoad.bolOneWay \
				and objRoad.length() > FLT_BURST * 2.5 and (objBest == null or objRoad.length() > objBest.length()):
			objBest = objRoad
	if objBest == null:
		return null
	var vc2Stretch: Vector2 = _free_stretch(objData, objBest)
	if vc2Stretch.y < FLT_BURST + 30.0:
		return null
	return _on_road(objData, objBest, vc2Stretch.x, FLT_BURST)


## The middle of the longest stretch of a road that no street joins, metres along it, and how long that is. A road on the district's edge
## has streets joining from the districts across it too, which only they know of.
func _free_stretch(objData: CityCellData, objBest: CityCellData.Road) -> Vector2:
	var pckMeets: PackedFloat32Array = PackedFloat32Array([0.0, objBest.length()])
	var arrAround: Array[CityCellData] = [objData]
	if objBest.intBorderEdge >= 0:
		for vc2iNext: Vector2i in objLayout.voronoi(objData.vc2iCell)[1]:
			if objLayout.cell_builds(vc2iNext):
				arrAround.append(_data(vc2iNext))
	for objAround: CityCellData in arrAround:
		var vc2Off: Vector2 = Vector2(objAround.fltOriginX - objData.fltOriginX, objAround.fltOriginZ - objData.fltOriginZ)
		for objOther: CityCellData.Road in objAround.arrRoads:
			_note_meets(objOther, vc2Off, objBest, pckMeets)
	pckMeets.sort()
	var fltMid: float = 0.0
	var fltRoom: float = 0.0
	for intI: int in range(pckMeets.size() - 1):
		if pckMeets[intI + 1] - pckMeets[intI] > fltRoom:
			fltRoom = pckMeets[intI + 1] - pckMeets[intI]
			fltMid = (pckMeets[intI + 1] + pckMeets[intI]) * 0.5
	return Vector2(fltMid, fltRoom)


## Adds how far along objBest an end of another road meets it. vc2Off: from the other road's district to objBest's.
static func _note_meets(objOther: CityCellData.Road, vc2Off: Vector2, objBest: CityCellData.Road, pckMeets: PackedFloat32Array) -> void:
	for vc2End: Vector2 in [objOther.vc2A + vc2Off, objOther.vc2B + vc2Off]:
		var vc2On: Vector2 = CityGeom.closest_on_segment(vc2End, objBest.vc2A, objBest.vc2B)
		if objOther != objBest and vc2On.distance_to(vc2End) < objBest.fltWidth:
			pckMeets.append(objBest.vc2A.distance_to(vc2On))


## fltLong metres of a road, round a spot fltS along it.
static func _on_road(objData: CityCellData, objRoad: CityCellData.Road, fltS: float, fltLong: float) -> NewsClosure:
	var objOut: NewsClosure = NewsClosure.new()
	objOut.vc2Way = objRoad.direction()
	objOut.fltX = objData.fltOriginX + float(objRoad.vc2A.x) + float(objOut.vc2Way.x) * fltS
	objOut.fltZ = objData.fltOriginZ + float(objRoad.vc2A.y) + float(objOut.vc2Way.y) * fltS
	objOut.fltLong = fltLong
	objOut.fltWide = objRoad.fltWidth
	objOut.strRoad = objRoad.strName
	return objOut


# ---------------------------------------------------------------- checkpoints and lockdowns

## Checkpoints on the main roads in and round the district. False if there are not two good spots.
func _find_checks(objEvent: NewsEvent) -> bool:
	var arrChecks: Array[NewsClosure] = []
	var arrFound: Array[Array] = []
	var arrCells: Array[Vector2i] = [objEvent.arrCells[0]]
	# The roads along its edges may be in the neighbours' layouts.
	arrCells.append_array(objLayout.voronoi(objEvent.arrCells[0])[1])
	for vc2iCell: Vector2i in arrCells:
		if not objLayout.cell_builds(vc2iCell):
			continue
		var objData: CityCellData = _data(vc2iCell)
		for objRoad: CityCellData.Road in objData.arrRoads:
			if not NewsRoads.is_main(objRoad.intClass) or objRoad.intDeck != CityCellData.Deck.GROUND or objRoad.bolOneWay or objRoad.length() < FLT_CHECK_ROOM:
				continue
			var vc2Stretch: Vector2 = _free_stretch(objData, objRoad)
			var objCheck: NewsClosure = _on_road(objData, objRoad, vc2Stretch.x, 2.0)
			if vc2Stretch.y >= FLT_CHECK_ROOM and objEvent.distance(objCheck.fltX, objCheck.fltZ) < 15.0:
				arrFound.append([vc2Stretch.y, objCheck])
	arrFound.sort_custom(func(arrA: Array, arrB: Array) -> bool: return arrA[0] > arrB[0])
	for arrOne: Array in arrFound:
		var objCheck: NewsClosure = arrOne[1]
		var bolNear: bool = false
		for objOther: NewsClosure in arrChecks:
			bolNear = bolNear or Vector2(objOther.fltX - objCheck.fltX, objOther.fltZ - objCheck.fltZ).length() < FLT_CHECKS_APART
		if bolNear:
			continue
		objCheck.intKind = NewsClosure.Kind.CHECK
		objCheck.strSign = "POLICE CHECK"
		arrChecks.append(objCheck)
		if arrChecks.size() >= intChecks:
			break
	objEvent.arrClosures.append_array(arrChecks)
	return arrChecks.size() >= 2


## A row of barriers across every street into the district, just inside the road round it.
func _lock_down(objEvent: NewsEvent) -> bool:
	var arrRows: Array[NewsClosure] = []
	var objData: CityCellData = _data(objEvent.arrCells[0])
	var pckEdge: PackedVector2Array = objLayout.voronoi(objEvent.arrCells[0])[0]
	var arrBorders: Array[CityCellData.Road] = []
	for objRoad: CityCellData.Road in objData.arrRoads:
		if objRoad.intBorderEdge >= 0:
			arrBorders.append(objRoad)
	for objRoad: CityCellData.Road in objData.arrRoads:
		if objRoad.intBorderEdge >= 0 or objRoad.intDeck != CityCellData.Deck.GROUND or objRoad.bolCurved or objRoad.bolOneWay:
			continue
		var bolInside: bool = Geometry2D.is_point_in_polygon((objRoad.vc2A + objRoad.vc2B) * 0.5, pckEdge)
		for intEnd: int in range(2):
			var vc2End: Vector2 = objRoad.vc2A if intEnd == 0 else objRoad.vc2B
			var fltFrom: float = CityGeom.closest_on_boundary(pckEdge, vc2End).distance_to(vc2End)
			if not bolInside or fltFrom > 16.0:
				continue
			var fltHalf: float = 6.0
			for objBorder: CityCellData.Road in arrBorders:
				if CityGeom.closest_on_segment(vc2End, objBorder.vc2A, objBorder.vc2B).distance_to(vc2End) < 18.0:
					fltHalf = maxf(fltHalf, objBorder.fltWidth * 0.5)
			# Straight in from the edge, however slanted the street meets it.
			var vc2In: Vector2 = objRoad.direction() * (1.0 if intEnd == 0 else -1.0)
			var fltS: float = 0.0
			while fltS < objRoad.length() * 0.5:
				var vc2P: Vector2 = vc2End + vc2In * fltS
				if CityGeom.closest_on_boundary(pckEdge, vc2P).distance_to(vc2P) >= fltHalf + FLT_ROW_IN and _is_clear(objData, objRoad, vc2P):
					break
				fltS += 1.0
			if fltS >= objRoad.length() * 0.5 and objRoad.length() < 40.0:
				continue
			var objRow: NewsClosure = _on_road(objData, objRoad, fltS if intEnd == 0 else objRoad.length() - fltS, 2.0)
			objRow.intKind = NewsClosure.Kind.ROW
			objRow.strSign = resKind.strSign
			objRow.bolFires = resKind.bolFires
			arrRows.append(objRow)
	objEvent.arrClosures.append_array(arrRows)
	return arrRows.size() >= 3


## Whether a row across a street there stands clear of the district's other streets, or two rows would cross at a corner.
static func _is_clear(objData: CityCellData, objOwn: CityCellData.Road, vc2P: Vector2) -> bool:
	var vc2Half: Vector2 = Vector2(-objOwn.direction().y, objOwn.direction().x) * objOwn.fltWidth * 0.5
	for objRoad: CityCellData.Road in objData.arrRoads:
		if objRoad == objOwn or objRoad.intBorderEdge >= 0 or objRoad.intDeck != CityCellData.Deck.GROUND:
			continue
		for fltSide: float in [-1.0, 0.0, 1.0]:
			var vc2At: Vector2 = vc2P + vc2Half * fltSide
			if CityGeom.closest_on_segment(vc2At, objRoad.vc2A, objRoad.vc2B).distance_to(vc2At) < objRoad.fltWidth * 0.5 + 1.5:
				return false
	return true


## Whose festival it is: the faction with the most buildings in a district, the humans only if hardly anyone else lives
## there.
static func _most_common(objData: CityCellData) -> int:
	var arrCounts: Array[int] = []
	arrCounts.resize(CityFactions.STR_NAMES.size())
	arrCounts.fill(0)
	for objBlock: CityCellData.Block in objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			arrCounts[CityFactions.of_people(objLot.intPeople)] += 1
	var intAll: int = 0
	for intCount: int in arrCounts:
		intAll += intCount
	arrCounts[CityFactions.Faction.HUMAN] = ceili(float(intAll) * FLT_FEW)
	return arrCounts.find(arrCounts.max())


# ---------------------------------------------------------------- a blackout and a flood

## A district's outline as edges to test against (NewsEvent.pckEdges).
static func _edges(pckOutline: PackedVector2Array) -> PackedVector3Array:
	var pckOut: PackedVector3Array = PackedVector3Array()
	var vc2Middle: Vector2 = Vector2.ZERO
	for vc2Corner: Vector2 in pckOutline:
		vc2Middle += vc2Corner / float(pckOutline.size())
	for intI: int in range(pckOutline.size()):
		var vc2A: Vector2 = pckOutline[intI]
		var vc2B: Vector2 = pckOutline[(intI + 1) % pckOutline.size()]
		if vc2A.distance_to(vc2B) < 0.01:
			continue
		var vc2Out: Vector2 = (vc2B - vc2A).normalized().orthogonal()
		if vc2Out.dot(vc2A - vc2Middle) < 0.0:
			vc2Out = -vc2Out
		pckOut.append(Vector3(vc2Out.x, vc2Out.y, vc2Out.dot(vc2A)))
	return pckOut


## A district by the water within reach, or any if there is none.
func _flood(objEvent: NewsEvent) -> bool:
	for bolShore: bool in [true, false]:
		for intTry: int in range(maxi(INT_TRIES * (5 if bolShore else 1), _tries())):
			var fltAngle: float = CitySettings.rand01([intRoll, intTry, 1]) * TAU
			var fltOut: float = lerpf(resKind.vc2Far.x, resKind.vc2Far.y, CitySettings.rand01([intRoll, intTry, 2]))
			if not bolShore:
				fltOut = minf(fltOut, FLT_FLOOD_FAR)
			var vc2iMiddle: Vector2i = objLayout.cell_at(fltHomeX + cos(fltAngle) * fltOut, fltHomeZ + sin(fltAngle) * fltOut)
			if not _suits(vc2iMiddle) or (bolShore and not _is_by_water(vc2iMiddle)):
				continue
			if not _change(objEvent, vc2iMiddle) or not NewsFlood.make_shape(objEvent):
				continue
			if not bolShore:
				objEvent.strWhatNow = STR_FLOOD_DRAINS
			objEvent.bolPlaced = true
			return true
	return false


func _is_by_water(vc2iCell: Vector2i) -> bool:
	var pckEdge: PackedVector2Array = objLayout.voronoi(vc2iCell)[0]
	var fltX: float = float(vc2iCell.x) * objLayout.fltCell
	var fltZ: float = float(vc2iCell.y) * objLayout.fltCell
	for intI: int in range(pckEdge.size()):
		for fltAlong: float in [0.0, 0.5]:
			var vc2At: Vector2 = pckEdge[intI].lerp(pckEdge[(intI + 1) % pckEdge.size()], fltAlong)
			if objLayout.objRegion.is_water(fltX + float(vc2At.x), fltZ + float(vc2At.y)):
				return true
	return false


# ---------------------------------------------------------------- a race

## A round trip on the roads through four spots about a middle near home.
func _race(objEvent: NewsEvent) -> bool:
	for intTry: int in range(_tries()):
		var fltAngle: float = CitySettings.rand01([intRoll, intTry, 1]) * TAU
		var fltOut: float = lerpf(resKind.vc2Far.x, resKind.vc2Far.y, CitySettings.rand01([intRoll, intTry, 2]))
		var fltMidX: float = fltHomeX + cos(fltAngle) * fltOut
		var fltMidZ: float = fltHomeZ + sin(fltAngle) * fltOut
		if not _suits(objLayout.cell_at(fltMidX, fltMidZ)):
			continue
		var fltTurn: float = CitySettings.rand01([intRoll, intTry, 3]) * TAU
		var pckAll: PackedVector2Array = PackedVector2Array()
		for intLeg: int in range(4):
			var fltA: float = fltTurn + TAU * float(intLeg) / 4.0
			var fltB: float = fltTurn + TAU * float(intLeg + 1) / 4.0
			var pckLeg: PackedVector2Array = _way(NewsRoads.new(), fltMidX + cos(fltA) * FLT_RACE_OUT, fltMidZ + sin(fltA) * FLT_RACE_OUT,
				fltMidX + cos(fltB) * FLT_RACE_OUT, fltMidZ + sin(fltB) * FLT_RACE_OUT, false)
			if pckLeg.size() < 2:
				pckAll.clear()
				break
			for vc2P: Vector2 in pckLeg:
				pckAll.append(Vector2(_fltWayX + float(vc2P.x) - floorf(fltMidX), _fltWayZ + float(vc2P.y) - floorf(fltMidZ)))
		var pckRound: PackedVector2Array = _no_detours(pckAll)
		var fltLong: float = 0.0
		for intI: int in range(pckRound.size() - 1):
			fltLong += pckRound[intI].distance_to(pckRound[intI + 1])
		if fltLong < FLT_RACE_LEAST or fltLong > FLT_RACE_MOST:
			continue
		objEvent.fltBaseX = floorf(fltMidX)
		objEvent.fltBaseZ = floorf(fltMidZ)
		objEvent.pckRoute = pckRound
		_note_race(objEvent)
		var arrMiddle: Array[float] = [objEvent.fltBaseX + float(pckRound[0].x), objEvent.fltBaseZ + float(pckRound[0].y)]
		objEvent.fltX = arrMiddle[0]
		objEvent.fltZ = arrMiddle[1]
		var vc2iCell: Vector2i = objLayout.cell_at(fltMidX, fltMidZ)
		objEvent.strPlace = CityNames.district_name(CitySettings.hash_ints([objLayout.intLayoutSeed, vc2iCell.x, vc2iCell.y]))
		objEvent.bolPlaced = true
		return true
	return false


## The round without the bits that go up a street and straight back.
static func _no_detours(pckAll: PackedVector2Array) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	for vc2P: Vector2 in pckAll:
		if not pckOut.is_empty() and pckOut[-1].distance_to(vc2P) < 1.0:
			continue
		if pckOut.size() >= 2 and pckOut[-2].distance_to(vc2P) < 2.0:
			pckOut.remove_at(pckOut.size() - 1)
			continue
		pckOut.append(vc2P)
	# Round the start as well.
	while pckOut.size() > 4 and pckOut[1].distance_to(pckOut[-2]) < 2.0:
		pckOut = pckOut.slice(1, pckOut.size() - 1)
	if pckOut.size() > 2 and pckOut[0].distance_to(pckOut[-1]) > 1.0:
		pckOut.append(pckOut[0])
	return pckOut


## Fills in dicRoute, and the arrowheads along it for the maps (pckBars).
static func _note_race(objEvent: NewsEvent) -> void:
	objEvent.dicRoute = {}
	objEvent.pckBars = PackedVector2Array()
	var fltArrow: float = 60.0
	for intI: int in range(objEvent.pckRoute.size() - 1):
		var vc2A: Vector2 = objEvent.pckRoute[intI]
		var vc2Way: Vector2 = (objEvent.pckRoute[intI + 1] - vc2A).normalized()
		var fltLong: float = vc2A.distance_to(objEvent.pckRoute[intI + 1])
		var fltS: float = 0.0
		while fltS <= fltLong:
			var vc2P: Vector2 = vc2A + vc2Way * fltS
			var vc2iAt: Vector2i = Vector2i((vc2P / NewsEvent.FLT_RACE_SQUARE).floor())
			if not objEvent.dicRoute.has(vc2iAt):
				objEvent.dicRoute[vc2iAt] = []
			objEvent.dicRoute[vc2iAt].append([vc2P, vc2Way])
			fltArrow += 8.0
			if fltArrow > 110.0 and fltS > 10.0 and fltS < fltLong - 10.0:
				fltArrow = 0.0
				for fltSide: float in [-1.0, 1.0]:
					objEvent.pckBars.append(vc2P + vc2Way * 14.0)
					objEvent.pckBars.append(vc2P - vc2Way * 8.0 + Vector2(-vc2Way.y, vc2Way.x) * 16.0 * fltSide)
			fltS += 8.0


## Whether you can still get from home to both sides of it by road, and round from one to the other.
func _has_way_round(objClosure: NewsClosure) -> bool:
	var objRoads: NewsRoads = NewsRoads.new()
	objRoads.arrClosures = [objClosure]
	var fltOff: float = objClosure.fltLong * 0.5 + 30.0
	var vc2Off: Vector2 = objClosure.vc2Way * fltOff
	var fltRound: float = _road_metres(objRoads, objClosure.fltX - vc2Off.x, objClosure.fltZ - vc2Off.y, objClosure.fltX + vc2Off.x, objClosure.fltZ + vc2Off.y)
	if fltRound <= 0.0 or fltRound > FLT_ROUND_MOST:
		return false
	return _road_metres(objRoads, fltHomeX, fltHomeZ, objClosure.fltX + vc2Off.x, objClosure.fltZ + vc2Off.y) > 0.0


## The way by road with those roads closed, metres; 0 if there is none.
func _road_metres(objRoads: NewsRoads, fltFromX: float, fltFromZ: float, fltToX: float, fltToZ: float) -> float:
	var pckWay: PackedVector2Array = _way(objRoads, fltFromX, fltFromZ, fltToX, fltToZ, true)
	var fltOut: float = 0.0
	for intI: int in range(pckWay.size() - 1):
		fltOut += pckWay[intI].distance_to(pckWay[intI + 1])
	return fltOut


## The way itself, metres from (_fltWayX, _fltWayZ).
func _way(objRoads: NewsRoads, fltFromX: float, fltFromZ: float, fltToX: float, fltToZ: float, bolAlleys: bool) -> PackedVector2Array:
	var vc2iA: Vector2i = objLayout.cell_at(fltFromX, fltFromZ)
	var vc2iB: Vector2i = objLayout.cell_at(fltToX, fltToZ)
	var arrCells: Array[CityCellData] = []
	for intZ: int in range(mini(vc2iA.y, vc2iB.y) - 1, maxi(vc2iA.y, vc2iB.y) + 2):
		for intX: int in range(mini(vc2iA.x, vc2iB.x) - 1, maxi(vc2iA.x, vc2iB.x) + 2):
			arrCells.append(_data(Vector2i(intX, intZ)))
	var objRoute: CityRoute = CityRoute.new()
	objRoute.objNews = objRoads
	objRoute.bolAlleys = bolAlleys
	var pckWay: PackedVector2Array = objRoute.find(arrCells, fltFromX, fltFromZ, fltToX, fltToZ)
	_fltWayX = objRoute.fltBaseX
	_fltWayZ = objRoute.fltBaseZ
	return pckWay
