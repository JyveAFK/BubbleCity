class_name CityGraveyard
extends RefCounted
## A graveyard (CityLandmarkAreas.Area.GRAVEYARD): a whole district of it, where the Undead live. Which districts are one
## (here(), from the ids alone), and what is where in it (fill(), near the end of CityLayout.make_cell): a wall and
## gates round it, two avenues that cross at the mausoleum, a path all round and narrower ones between, the chapel
## beside the main gate, and tombs along the paths. Each is a lot of its own (Lot.intPart); CityGraveyardMesh builds
## them and puts the headstones, lanterns, railings, bare trees and mist on the lawns.
##
## Tombs, chapel and mausoleum have addresses inside the walls: the paths are wide enough for a bike, not for a van.

## How wide the avenues and the other paths are, and the gates' opening (CityGraveyardMesh), metres.
const FLT_AVENUE: float = 3.6
const FLT_PATH: float = 2.6
const FLT_OPENING: float = 2.6
## How far in from the pavement the path all round runs, and how far apart the narrower ones are, metres.
const FLT_RING: float = 9.0
const FLT_BETWEEN: float = 46.0
## A path is laid in pieces no longer than this, metres.
const FLT_PIECE: float = 36.0
const FLT_WALL: float = 0.5
## One railing on the wall, metres; a length of wall has a few and stands level.
const FLT_RAILING: float = 2.5
const FLT_LENGTH: float = 12.5
## The longest and shortest way across a block for the avenues, the chapel and the mausoleum, metres.
const FLT_GRAND: float = 90.0
## Tombs along an avenue and along a path: one about every so many metres on each side, and how often there is one.
const FLT_TOMB_STEP: float = 11.0
const FLT_TOMBS_AVENUE: float = 0.42
const FLT_TOMBS_PATH: float = 0.05
const INT_TOMBS: int = 64
## The paving round the mausoleum, metres.
const FLT_PAVED: float = 5.0


# ---------------------------------------------------------------- which districts

## True for a rare few of the gothic districts and of those whose middle is in an Undead community.
static func here(objLayout: CityLayout, vc2iCell: Vector2i, intStyle: int, resOverride: CityCellOverride) -> bool:
	if CitySettings.rand01([objLayout.intLayoutSeed, 660, vc2iCell.x, vc2iCell.y]) >= objLayout.resSettings.fltGraveyards:
		return false
	if intStyle == CityDistrictStyle.Style.GOTHIC:
		return true
	if resOverride != null and resOverride.intPeople >= 0:
		return resOverride.intPeople == CityPeople.Kind.UNDEAD
	return objLayout.objCommunities != null and objLayout.objCommunities.people_at(vc2iCell, objLayout.site_local(vc2iCell, vc2iCell)) == CityPeople.Kind.UNDEAD


## The districts with a graveyard no further than fltFar metres from a spot, nearest first, at most intMost. From the ids alone.
static func near(objLayout: CityLayout, fltX: float, fltZ: float, fltFar: float, intMost: int) -> Array[Vector2i]:
	var arrOut: Array[Vector2i] = []
	var dicFar: Dictionary[Vector2i, float] = {}
	var vc2iHere: Vector2i = objLayout.cell_at(fltX, fltZ)
	for intRing: int in range(ceili(fltFar / objLayout.fltCell) + 2):
		# Nothing in the rings from here on can be nearer than those there are.
		if arrOut.size() >= intMost and float(intRing - 2) * objLayout.fltCell > dicFar[arrOut[intMost - 1]]:
			break
		for vc2iCell: Vector2i in CityFinder._ring(vc2iHere, intRing):
			var arrMid: Array[float] = objLayout.site_world(vc2iCell)
			var fltAway: float = Vector2(arrMid[0] - fltX, arrMid[1] - fltZ).length()
			if fltAway <= fltFar and CityLandmarkAreas.find_area(objLayout, vc2iCell) == CityLandmarkAreas.Area.GRAVEYARD:
				dicFar[vc2iCell] = fltAway
				arrOut.append(vc2iCell)
		arrOut.sort_custom(func(vc2iA: Vector2i, vc2iB: Vector2i) -> bool: return dicFar[vc2iA] < dicFar[vc2iB])
	return arrOut.slice(0, intMost)


## Where you walk in: the main gate, or any other; null if it has none.
static func main_gate(objData: CityCellData) -> CityCellData.Lot:
	var objAny: CityCellData.Lot = null
	for objBlock: CityCellData.Block in objData.arrBlocks:
		var objFirst: CityCellData.Lot = null
		var bolGrand: bool = false
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.intPart == CityLandmarkAreas.Part.GRAVE_GATE and objFirst == null:
				objFirst = objLot
			bolGrand = bolGrand or objLot.intPart == CityLandmarkAreas.Part.MAUSOLEUM
		if objFirst != null and (bolGrand or objAny == null):
			objAny = objFirst
			if bolGrand:
				break
	return objAny


## True for a graveyard's wall, gates, paths and buildings.
static func is_part(objLot: CityCellData.Lot) -> bool:
	return objLot.intPart >= CityLandmarkAreas.Part.GRAVE_PATH and objLot.intPart <= CityLandmarkAreas.Part.MAUSOLEUM


## What the address of a building in here says, instead of a house number; intTomb counts the district's tombs.
static func address(objLot: CityCellData.Lot, intTomb: int) -> String:
	match objLot.intPart:
		CityLandmarkAreas.Part.MAUSOLEUM:
			return "The mausoleum, %s" % objLot.strStreet
		CityLandmarkAreas.Part.CHAPEL:
			return "The chapel, %s" % objLot.strStreet
	return "Tomb %d, %s" % [intTomb, objLot.strStreet]


# ---------------------------------------------------------------- what is where

## Fills one block; intOrder 0 is the district's biggest, which gets the mausoleum and the chapel.
static func fill(objWork: CityLandmarkAreas.Work, intOrder: int) -> void:
	var fltU: float = objWork.fltU1 - objWork.fltU0
	var fltV: float = objWork.fltV1 - objWork.fltV0
	var vc2A: Vector2 = objWork.vc2U if fltU >= fltV else objWork.vc2V
	var vc2B: Vector2 = objWork.vc2V if fltU >= fltV else objWork.vc2U
	var vc2Mid: Vector2 = CityGeom.centroid(objWork.pckArea)
	var pckRing: PackedVector2Array = CityGeom.inset_convex(objWork.pckArea, FLT_RING)
	var bolGrand: bool = intOrder == 0 and minf(fltU, fltV) >= FLT_GRAND
	_lawn(objWork)
	var arrGates: Array[CityCellData.Lot] = _walls(objWork, vc2Mid, vc2A, vc2B if minf(fltU, fltV) >= FLT_GRAND else Vector2.ZERO)
	if bolGrand:
		var vc2Way: Vector2 = vc2A
		if not arrGates.is_empty() and (arrGates[0].vc2Door - vc2Mid).dot(vc2A) < 0.0:
			vc2Way = -vc2A
		var vc2Size: Vector2 = CityLandmarkAreas.ARR_SIZE[CityLandmarkAreas.Part.MAUSOLEUM]
		if CityLandmarkAreas._put(objWork, CityLandmarkAreas.Part.MAUSOLEUM, vc2Mid, vc2Way, vc2Size, FLT_PAVED) != null:
			var vc2Paved: Vector2 = vc2Size + Vector2.ONE * FLT_PAVED * 2.0
			CityLandmarkAreas._add(objWork, CityLandmarkAreas.Part.GRAVE_PATH, CityLandmarkAreas._outline(vc2Mid, vc2Way, vc2Paved), vc2Mid, vc2Way, vc2Paved)
	if pckRing.size() < 3:
		return
	for objGate: CityCellData.Lot in arrGates:
		# Out over the pavement's edge, and in to the path all round.
		_path(objWork, objGate.vc2Door + objGate.vc2Front * 0.6, objGate.vc2Door - objGate.vc2Front * (FLT_RING + FLT_PATH * 0.5), FLT_AVENUE)
	for intI: int in range(pckRing.size()):
		var vc2P: Vector2 = pckRing[intI]
		var vc2Q: Vector2 = pckRing[(intI + 1) % pckRing.size()]
		var vc2D: Vector2 = (vc2Q - vc2P).normalized() * FLT_PATH * 0.5
		_path(objWork, vc2P - vc2D, vc2Q + vc2D, FLT_PATH)
	# Avenues first, then the tombs beside them, then the narrow paths where there is still room.
	var arrAvenues: Array[PackedVector2Array] = []
	for vc2D: Vector2 in [vc2A, vc2B]:
		var pckLine: PackedVector2Array = CityGeom.clip_line_convex(vc2Mid, vc2D, pckRing)
		if pckLine.size() == 2 and (vc2D == vc2A or minf(fltU, fltV) >= FLT_GRAND):
			_path(objWork, pckLine[0], pckLine[1], FLT_AVENUE)
			arrAvenues.append(pckLine)
	if bolGrand and not arrGates.is_empty():
		_chapel(objWork, arrGates[0])
	var intLeft: int = INT_TOMBS
	for pckLine: PackedVector2Array in arrAvenues:
		intLeft -= _tombs(objWork, vc2Mid, pckLine, FLT_AVENUE, FLT_TOMBS_AVENUE, intLeft)
	for arrWay: Array in [[vc2A, vc2B], [vc2B, vc2A]]:
		for intK: int in range(-12, 13):
			var pckLine: PackedVector2Array = CityGeom.clip_line_convex(vc2Mid + (arrWay[1] as Vector2) * FLT_BETWEEN * float(intK), arrWay[0], pckRing)
			if intK == 0 or pckLine.size() < 2 or pckLine[0].distance_to(pckLine[1]) < 12.0:
				continue
			_narrow_path(objWork, pckLine)
			intLeft -= _tombs(objWork, vc2Mid, pckLine, FLT_PATH, FLT_TOMBS_PATH, intLeft)


## The grass, over the whole block if nothing crosses it; otherwise the lots that stood there stay, as grass.
static func _lawn(objWork: CityLandmarkAreas.Work) -> void:
	var bolWhole: bool = not objWork.objBlock.bolWet
	for pckArea: PackedVector2Array in objWork.objData.arrCorridors:
		bolWhole = bolWhole and Geometry2D.intersect_polygons(objWork.pckArea, pckArea).is_empty()
	for objLot: CityCellData.Lot in objWork.objBlock.arrLots:
		bolWhole = bolWhole and not objLot.bolTrench
	var vc2Mid: Vector2 = CityGeom.centroid(objWork.pckArea)
	if bolWhole and CityLandmarkAreas._covered(objWork, objWork.pckArea, vc2Mid, 1000.0) > CityGeom.area(objWork.pckArea) * 0.85:
		# Not one of the parts others must keep off.
		var objLawn: CityCellData.Lot = CityCellData.Lot.new()
		objLawn.intIndex = CityLandmarkAreas.INT_FIRST_LOT - 1
		objLawn.pckPolygon = objWork.pckArea
		objLawn.intType = CityCellData.LotType.GRAVES
		objLawn.vc2Door = vc2Mid
		objWork.objLawn = objLawn


## The wall along every side, open at the gates, which stand where the ways vc2A and vc2B (zero: none) from the middle meet it.
## Gives the gates, the main one (on the side nearest a big road, or else the first) first.
static func _walls(objWork: CityLandmarkAreas.Work, vc2Mid: Vector2, vc2A: Vector2, vc2B: Vector2) -> Array[CityCellData.Lot]:
	var pckArea: PackedVector2Array = objWork.pckArea
	var arrGates: Array[CityCellData.Lot] = []
	var vc2Size: Vector2 = CityLandmarkAreas.ARR_SIZE[CityLandmarkAreas.Part.GRAVE_GATE]
	# Side -> how far along it its gate is.
	var dicAt: Dictionary[int, float] = {}
	for vc2Way: Vector2 in [vc2A, -vc2A, vc2B, -vc2B]:
		if vc2Way == Vector2.ZERO:
			continue
		for intI: int in range(pckArea.size()):
			var vc2P: Vector2 = pckArea[intI]
			var vc2Q: Vector2 = pckArea[(intI + 1) % pckArea.size()]
			var varHit: Variant = CityGeom.segment_cross(vc2P, vc2Q, vc2Mid, vc2Mid + vc2Way * 2000.0)
			var fltLong: float = vc2P.distance_to(vc2Q)
			if varHit == null or dicAt.has(intI) or fltLong < vc2Size.x + 4.0:
				continue
			var vc2D: Vector2 = (vc2Q - vc2P) / fltLong
			var fltAt: float = clampf(((varHit as Vector2) - vc2P).dot(vc2D), vc2Size.x * 0.5 + 2.0, fltLong - vc2Size.x * 0.5 - 2.0)
			var vc2Out: Vector2 = Vector2(vc2D.y, -vc2D.x)
			var objGate: CityCellData.Lot = CityLandmarkAreas._put(objWork, CityLandmarkAreas.Part.GRAVE_GATE, vc2P + vc2D * fltAt - vc2Out * (vc2Size.y * 0.5 + 0.05), vc2Out, vc2Size, 0.0)
			if objGate != null:
				dicAt[intI] = fltAt
				arrGates.append(objGate)
			break
	for intI: int in range(pckArea.size()):
		var vc2P: Vector2 = pckArea[intI]
		var vc2Q: Vector2 = pckArea[(intI + 1) % pckArea.size()]
		var fltLong: float = vc2P.distance_to(vc2Q)
		if fltLong < 1.0:
			continue
		var vc2D: Vector2 = (vc2Q - vc2P) / fltLong
		var arrSpans: Array[Vector2] = [Vector2(0.4, fltLong - 0.4)]
		if dicAt.has(intI):
			arrSpans = [Vector2(0.4, dicAt[intI] - vc2Size.x * 0.5), Vector2(dicAt[intI] + vc2Size.x * 0.5, fltLong - 0.4)]
		for vc2Span: Vector2 in arrSpans:
			_wall(objWork, vc2P, vc2D, vc2Span)
	return arrGates


## One run of wall, in lengths that each stand level on their own bit of slope.
static func _wall(objWork: CityLandmarkAreas.Work, vc2P: Vector2, vc2D: Vector2, vc2Span: Vector2) -> void:
	var fltLong: float = vc2Span.y - vc2Span.x
	if fltLong < 0.3:
		return
	var vc2Out: Vector2 = Vector2(vc2D.y, -vc2D.x)
	var intCount: int = maxi(ceili(fltLong / FLT_LENGTH), 1)
	var vc2Size: Vector2 = Vector2(fltLong / float(intCount), FLT_WALL)
	for intI: int in range(intCount):
		# In line with the gates' piers.
		var vc2At: Vector2 = vc2P + vc2D * (vc2Span.x + vc2Size.x * (float(intI) + 0.5)) - vc2Out * 0.85
		var pckSite: PackedVector2Array = CityLandmarkAreas._outline(vc2At, vc2Out, vc2Size)
		# Lengths meet in the corners, so this doesn't ask for room between them.
		if not CityLandmarkAreas._off_limits(objWork, pckSite):
			CityLandmarkAreas._add(objWork, CityLandmarkAreas.Part.GRAVE_WALL, pckSite, vc2At, vc2Out, vc2Size)


## In pieces, as only a short one can be told to lie on this block's ground, and so that a highway only takes out the bit under it.
static func _path(objWork: CityLandmarkAreas.Work, vc2P: Vector2, vc2Q: Vector2, fltWide: float) -> void:
	var vc2D: Vector2 = (vc2Q - vc2P).normalized()
	var intPieces: int = maxi(ceili(vc2P.distance_to(vc2Q) / FLT_PIECE), 1)
	for intI: int in range(intPieces):
		var vc2From: Vector2 = vc2P.lerp(vc2Q, float(intI) / float(intPieces))
		var vc2To: Vector2 = vc2P.lerp(vc2Q, float(intI + 1) / float(intPieces))
		var pckPath: PackedVector2Array = CityGeom.clip_convex(CityGeom.ribbon(vc2From, vc2To, fltWide), objWork.objBlock.pckPolygon)
		if pckPath.size() < 3 or vc2D == Vector2.ZERO or CityLandmarkAreas._off_limits(objWork, pckPath):
			continue
		CityLandmarkAreas._add(objWork, CityLandmarkAreas.Part.GRAVE_PATH, pckPath, (vc2From + vc2To) * 0.5, Vector2(-vc2D.y, vc2D.x), Vector2(vc2From.distance_to(vc2To), fltWide))


## A narrow path in pieces, leaving out those that would run into a tomb, the chapel or the mausoleum.
static func _narrow_path(objWork: CityLandmarkAreas.Work, pckLine: PackedVector2Array) -> void:
	var intPieces: int = maxi(roundi(pckLine[0].distance_to(pckLine[1]) / (FLT_BETWEEN * 0.5)), 1)
	for intI: int in range(intPieces):
		var vc2P: Vector2 = pckLine[0].lerp(pckLine[1], float(intI) / float(intPieces))
		var vc2Q: Vector2 = pckLine[0].lerp(pckLine[1], float(intI + 1) / float(intPieces))
		var pckPiece: PackedVector2Array = CityGeom.ribbon(vc2P, vc2Q, FLT_PATH + 1.0)
		var bolFree: bool = true
		for objPart: CityCellData.Lot in objWork.arrParts:
			if objPart.intPart != CityLandmarkAreas.Part.GRAVE_PATH and CityGeom.clip_convex(objPart.pckPolygon, pckPiece).size() >= 3:
				bolFree = false
				break
		if bolFree:
			_path(objWork, vc2P, vc2Q, FLT_PATH)


## Beside the main gate, its door to the gate's way in or to the path all round.
static func _chapel(objWork: CityLandmarkAreas.Work, objGate: CityCellData.Lot) -> void:
	var vc2Size: Vector2 = CityLandmarkAreas.ARR_SIZE[CityLandmarkAreas.Part.CHAPEL]
	var vc2Along: Vector2 = Vector2(objGate.vc2Front.y, -objGate.vc2Front.x)
	var fltIn: float = FLT_RING + FLT_PATH * 0.5 + 0.9 + vc2Size.y * 0.5
	var fltHand: float = 1.0 if objWork.roll([40]) < 0.5 else -1.0
	for fltBy: float in [11.0, -11.0, 15.0, -15.0, 20.0, -20.0, 27.0, -27.0, 36.0, -36.0]:
		if CityLandmarkAreas._put(objWork, CityLandmarkAreas.Part.CHAPEL, objGate.vc2Door - objGate.vc2Front * fltIn + vc2Along * fltBy * fltHand, objGate.vc2Front, vc2Size, 0.6) != null:
			return


## Tombs on both sides of a path, their doors to it, clear of where other paths cross it (every FLT_BETWEEN from
## vc2Mid); how many went in.
static func _tombs(objWork: CityLandmarkAreas.Work, vc2Mid: Vector2, pckLine: PackedVector2Array, fltWide: float, fltShare: float, intMost: int) -> int:
	var vc2Size: Vector2 = CityLandmarkAreas.ARR_SIZE[CityLandmarkAreas.Part.TOMB]
	var vc2D: Vector2 = (pckLine[1] - pckLine[0]).normalized()
	var intSteps: int = floori(pckLine[0].distance_to(pckLine[1]) / FLT_TOMB_STEP)
	var intDone: int = 0
	for intI: int in range(intSteps):
		var fltOff: float = (pckLine[0] - vc2Mid).dot(vc2D) + FLT_TOMB_STEP * (float(intI) + 0.5)
		if absf(fltOff - roundf(fltOff / FLT_BETWEEN) * FLT_BETWEEN) < (vc2Size.x + FLT_PATH) * 0.5 + 1.1:
			continue
		for fltSide: float in [1.0, -1.0]:
			var vc2N: Vector2 = Vector2(-vc2D.y, vc2D.x) * fltSide
			var vc2At: Vector2 = pckLine[0] + vc2D * FLT_TOMB_STEP * (float(intI) + 0.5) + vc2N * (fltWide * 0.5 + 0.8 + vc2Size.y * 0.5)
			if intDone < intMost and objWork.roll([41, roundi(vc2At.x), roundi(vc2At.y)]) < fltShare \
					and CityLandmarkAreas._put(objWork, CityLandmarkAreas.Part.TOMB, vc2At, -vc2N, vc2Size, 0.5) != null:
				intDone += 1
	return intDone
