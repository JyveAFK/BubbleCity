class_name CityPort
extends RefCounted
## The working waterfront (DESIGN.md 3.7, M3): piers out from the seawall, container quays
## with cranes and a ferry terminal (unused until ferries come), planned along a shore
## district's shoreline after CityShore has traced it. Runs on a worker thread from
## CityLayout.make_cell. Waterfront districts get the most (and the only cranes); the
## corporate core's shore gets the odd pier and a ferry terminal, like Seattle's Colman Dock.
## Any of them may get a water garage for the jetski (_add_garage), after the rest, so those stay where they were.
##
## Spots are measured along the district's own shoreline (CityShore's segments, in order),
## so the same district always gets the same piers. A pier is kept only if all of its deck,
## both edges and a little past its end, is over water, it keeps clear of where bridges land
## and it doesn't overlap another pier. A quay's cranes are placed here too: each needs its
## whole outline, boom included, clear of other piers' cranes and inside the district.

## Shoreline between pier spots, metres: waterfront, and other shore districts.
const FLT_SPACING_WATERFRONT: float = 85.0
const FLT_SPACING_OTHER: float = 150.0
## How far either side of a spot the shore's direction is averaged, metres.
const FLT_SMOOTH: float = 20.0
## How far a pier's deck runs on inland from the shoreline, under the shore park, so it
## meets the land with no gap however the coast curves there (Jyve, 2026-12-19), metres.
const FLT_INLAND: float = 4.0
## Piers keep this far from where a bridge lands, metres.
const FLT_BRIDGE_CLEAR: float = 45.0
## A pier stays inside its own district, this far in from the district's border, so none
## crosses a cell boundary into the next cell's water (Jyve, 2026-12-22), metres. Crane
## booms reach much further out, so _place_cranes holds their outlines inside it too.
const FLT_BORDER_MARGIN: float = 4.0
## A crane's outline seen from above, from the water's edge of its quay, metres: half its
## width along the quay, its longest boom out over the water and its back reach inland
## (CityPlaceholders.gantry_crane stays inside this).
const FLT_CRANE_HALF_WIDTH: float = 10.0
const FLT_CRANE_OUT: float = 48.5
const FLT_CRANE_BACK: float = 23.5
## Shoreline between the spots tried for a water garage, and the open water it needs beside it, metres.
const FLT_GARAGE_STEP: float = 25.0
const FLT_GARAGE_ROOM: float = 9.0
## Open air kept between the cranes of two different piers, metres.
const FLT_CRANE_CLEAR: float = 8.0


## Fills objData.arrPiers (shore districts only; call after CityShore.build).
static func plan(objData: CityCellData, objRegion: CityRegion, fltWaterGarages: float) -> void:
	if objData.pckShore.size() < 2:
		return
	var bolWaterfront: bool = objData.intStyle == CityDistrictStyle.Style.WATERFRONT
	var fltSpacing: float = FLT_SPACING_WATERFRONT if bolWaterfront else FLT_SPACING_OTHER
	var fltChance: float = 0.7 if bolWaterfront else 0.3
	# The shoreline as segments with how far along it each one's middle is.
	var arrSegs: Array[Vector4] = []
	var pckMid: PackedFloat32Array = PackedFloat32Array()
	var fltTotal: float = 0.0
	for intI: int in range(0, objData.pckShore.size() - 1, 2):
		var vc2P: Vector2 = objData.pckShore[intI]
		var vc2Q: Vector2 = objData.pckShore[intI + 1]
		var fltLen: float = vc2P.distance_to(vc2Q)
		if fltLen < 0.01:
			continue
		arrSegs.append(Vector4(vc2P.x, vc2P.y, vc2Q.x, vc2Q.y))
		pckMid.append(fltTotal + fltLen * 0.5)
		fltTotal += fltLen
	var bolFerry: bool = CitySettings.rand01([objData.intSeed, 602]) < (0.45 if bolWaterfront else 0.6)
	var intSpots: int = floori(fltTotal / fltSpacing)
	# The outlines of the cranes placed so far.
	var arrCranes: Array[PackedVector2Array] = []
	for intK: int in range(intSpots):
		var intSeed: int = CitySettings.hash_ints([objData.intSeed, 601, intK])
		if CitySettings.rand01([intSeed, 1]) > fltChance and not bolFerry:
			continue
		var fltAt: float = (float(intK) + 0.5) * fltSpacing
		var pckSpot: PackedVector2Array = _spot(arrSegs, pckMid, fltAt)
		if pckSpot.is_empty():
			continue
		var vc2At: Vector2 = pckSpot[0]
		var vc2Out: Vector2 = pckSpot[1]
		var objPier: CityCellData.Pier = CityCellData.Pier.new()
		objPier.intSeed = intSeed
		objPier.vc2Dir = vc2Out
		objPier.vc2Root = vc2At - vc2Out * FLT_INLAND
		var fltRoll: float = CitySettings.rand01([intSeed, 2])
		if bolFerry:
			objPier.intKind = CityCellData.PierKind.FERRY
			objPier.fltLength = lerpf(55.0, 75.0, fltRoll)
			objPier.fltWidth = 16.0
		elif bolWaterfront and fltRoll < 0.35:
			objPier.intKind = CityCellData.PierKind.CRANES
			objPier.fltLength = lerpf(70.0, 110.0, CitySettings.rand01([intSeed, 3]))
			objPier.fltWidth = lerpf(24.0, 32.0, CitySettings.rand01([intSeed, 4]))
		else:
			objPier.intKind = CityCellData.PierKind.PIER
			objPier.fltLength = lerpf(30.0, 60.0, CitySettings.rand01([intSeed, 3]))
			objPier.fltWidth = lerpf(8.0, 14.0, CitySettings.rand01([intSeed, 4]))
		objPier.fltLength += FLT_INLAND
		objPier.pckPolygon = _deck(objPier)
		if not _fits(objData, objRegion, objPier):
			continue
		if objPier.intKind == CityCellData.PierKind.CRANES:
			_place_cranes(objData, objPier, arrCranes)
		objData.arrPiers.append(objPier)
		if objPier.intKind == CityCellData.PierKind.FERRY:
			bolFerry = false
	if CitySettings.rand01([objData.intSeed, 603]) < fltWaterGarages:
		_add_garage(objData, objRegion, arrSegs, pckMid, fltTotal, arrCranes)


## One pier with a water garage (CityGarages): between the others, or else in place of a plain one.
static func _add_garage(objData: CityCellData, objRegion: CityRegion, arrSegs: Array[Vector4], pckMid: PackedFloat32Array, fltTotal: float,
		arrCranes: Array[PackedVector2Array]) -> void:
	var arrOld: Array[CityCellData.Pier] = objData.arrPiers
	var intTries: int = floori(fltTotal / FLT_GARAGE_STEP)
	var intFirst: int = CitySettings.hash_ints([objData.intSeed, 604])
	for bolReplace: bool in [false, true]:
		for intK: int in range(intTries):
			var pckSpot: PackedVector2Array = _spot(arrSegs, pckMid, (float((intFirst + intK) % intTries) + 0.5) * FLT_GARAGE_STEP)
			if pckSpot.is_empty():
				continue
			var objPier: CityCellData.Pier = CityCellData.Pier.new()
			objPier.intKind = CityCellData.PierKind.GARAGE
			objPier.intSeed = CitySettings.hash_ints([objData.intSeed, 604, intK])
			objPier.vc2Dir = pckSpot[1]
			objPier.vc2Root = pckSpot[0] - pckSpot[1] * FLT_INLAND
			objPier.fltLength = CityGarages.FLT_PIER + FLT_INLAND
			objPier.fltWidth = CityGarages.FLT_PIER_WIDE
			objPier.pckPolygon = _deck(objPier)
			objData.arrPiers = arrOld
			if bolReplace:
				objData.arrPiers = arrOld.filter(func(objOther: CityCellData.Pier) -> bool:
					return objOther.intKind != CityCellData.PierKind.PIER or not _is_by(objPier, objOther))
			if _fits(objData, objRegion, objPier) and _has_room(objData, objRegion, objPier, arrCranes):
				objData.arrPiers.append(objPier)
				return
	objData.arrPiers = arrOld


## The spot on the shore fltAt metres along it, and the way out over the water there (averaged, as the
## traced shoreline is made of short segments). Empty if there is none.
static func _spot(arrSegs: Array[Vector4], pckMid: PackedFloat32Array, fltAt: float) -> PackedVector2Array:
	var vc2Out: Vector2 = Vector2.ZERO
	var vc2At: Vector2 = Vector2.ZERO
	var fltBest: float = INF
	for intS: int in range(arrSegs.size()):
		var fltD: float = absf(pckMid[intS] - fltAt)
		var vc4S: Vector4 = arrSegs[intS]
		var vc2Dir: Vector2 = Vector2(vc4S.z - vc4S.x, vc4S.w - vc4S.y).normalized()
		if fltD < FLT_SMOOTH:
			# Land on the left going P -> Q, so the water is on the right.
			vc2Out += Vector2(vc2Dir.y, -vc2Dir.x)
		if fltD < fltBest:
			fltBest = fltD
			vc2At = Vector2((vc4S.x + vc4S.z) * 0.5, (vc4S.y + vc4S.w) * 0.5)
	return PackedVector2Array() if vc2Out.length_squared() < 0.01 else PackedVector2Array([vc2At, vc2Out.normalized()])


static func _deck(objPier: CityCellData.Pier) -> PackedVector2Array:
	var vc2Side: Vector2 = Vector2(-objPier.vc2Dir.y, objPier.vc2Dir.x) * (objPier.fltWidth * 0.5)
	var vc2End: Vector2 = objPier.vc2Root + objPier.vc2Dir * objPier.fltLength
	return CityGeom.positive(PackedVector2Array([objPier.vc2Root - vc2Side, vc2End - vc2Side, vc2End + vc2Side, objPier.vc2Root + vc2Side]))


## The water a jetski needs round a water garage: beside its hall and off its end.
static func _room(objPier: CityCellData.Pier) -> PackedVector2Array:
	var vc2Side: Vector2 = Vector2(-objPier.vc2Dir.y, objPier.vc2Dir.x) * (objPier.fltWidth * 0.5 + FLT_GARAGE_ROOM)
	var vc2From: Vector2 = objPier.vc2Root + objPier.vc2Dir * (objPier.fltLength - CityGarages.FLT_HALL)
	var vc2To: Vector2 = objPier.vc2Root + objPier.vc2Dir * (objPier.fltLength + FLT_GARAGE_ROOM * 1.5)
	return CityGeom.positive(PackedVector2Array([vc2From - vc2Side, vc2To - vc2Side, vc2To + vc2Side, vc2From + vc2Side]))


static func _is_by(objPier: CityCellData.Pier, objOther: CityCellData.Pier) -> bool:
	return objOther.vc2Root.distance_to(objPier.vc2Root) < (objOther.fltWidth + objPier.fltWidth) * 0.5 + 12.0 \
		or CityGeom.clip_convex(_room(objPier), objOther.pckPolygon).size() >= 3 \
		or CityGeom.clip_convex(objPier.pckPolygon, objOther.pckPolygon).size() >= 3


## True if a water garage has open water round it: no land, no other pier, no crane over it.
static func _has_room(objData: CityCellData, objRegion: CityRegion, objPier: CityCellData.Pier, arrCranes: Array[PackedVector2Array]) -> bool:
	var pckRoom: PackedVector2Array = _room(objPier)
	for objOther: CityCellData.Pier in objData.arrPiers:
		if CityGeom.clip_convex(pckRoom, objOther.pckPolygon).size() >= 3:
			return false
	if CityBeach.touches(objData, pckRoom):
		return false
	for pckCrane: PackedVector2Array in arrCranes:
		if CityGeom.clip_convex(pckRoom, pckCrane).size() >= 3:
			return false
	for intI: int in range(4):
		for fltShare: float in [0.0, 0.25, 0.5, 0.75]:
			var vc2P: Vector2 = pckRoom[intI].lerp(pckRoom[(intI + 1) % 4], fltShare)
			if not objRegion.is_water(objData.fltOriginX + vc2P.x, objData.fltOriginZ + vc2P.y):
				return false
	return true


## Picks which long side of a container quay its cranes work and where along it they stand,
## leaving out any that would reach into another pier's cranes or past the district's border.
## The side is random, but the other one is used if more cranes fit there.
static func _place_cranes(objData: CityCellData, objPier: CityCellData.Pier, arrCranes: Array[PackedVector2Array]) -> void:
	var fltFirst: float = 1.0 if CitySettings.rand01([objPier.intSeed, 10]) < 0.5 else -1.0
	var arrSpots: Array[float] = [0.5]
	if objPier.fltLength >= 85.0:
		arrSpots = [0.3, 0.75]
	var pckInside: PackedVector2Array = CityGeom.inset_convex(objData.pckPolygon, FLT_BORDER_MARGIN)
	var arrBest: Array[PackedVector2Array] = []
	for fltSide: float in [fltFirst, -fltFirst]:
		var vc2Out: Vector2 = Vector2(-objPier.vc2Dir.y, objPier.vc2Dir.x) * fltSide
		var pckAt: PackedFloat32Array = PackedFloat32Array()
		var arrFit: Array[PackedVector2Array] = []
		for fltSpot: float in arrSpots:
			var fltAt: float = objPier.fltLength * fltSpot
			var vc2C: Vector2 = objPier.vc2Root + objPier.vc2Dir * fltAt + vc2Out * (objPier.fltWidth * 0.5)
			var pckCrane: PackedVector2Array = _crane_outline(vc2C, objPier.vc2Dir, vc2Out)
			var pckClear: PackedVector2Array = _crane_outline(vc2C, objPier.vc2Dir, vc2Out, FLT_CRANE_CLEAR)
			if _crane_fits(pckCrane, pckClear, pckInside, arrCranes):
				pckAt.append(fltAt)
				arrFit.append(pckCrane)
		if pckAt.size() > objPier.pckCranes.size():
			objPier.fltCraneSide = fltSide
			objPier.pckCranes = pckAt
			arrBest = arrFit
	arrCranes.append_array(arrBest)


## The outline of a crane standing at vc2At, grown by fltGrow on every side.
static func _crane_outline(vc2At: Vector2, vc2Along: Vector2, vc2Out: Vector2, fltGrow: float = 0.0) -> PackedVector2Array:
	var vc2Side: Vector2 = vc2Along * (FLT_CRANE_HALF_WIDTH + fltGrow)
	var vc2Back: Vector2 = vc2At - vc2Out * (FLT_CRANE_BACK + fltGrow)
	var vc2Tip: Vector2 = vc2At + vc2Out * (FLT_CRANE_OUT + fltGrow)
	return CityGeom.positive(PackedVector2Array([vc2Back - vc2Side, vc2Tip - vc2Side, vc2Tip + vc2Side, vc2Back + vc2Side]))


## pckClear is the crane's outline with the clearance round it, so near misses count as hits.
static func _crane_fits(pckCrane: PackedVector2Array, pckClear: PackedVector2Array, pckInside: PackedVector2Array, arrCranes: Array[PackedVector2Array]) -> bool:
	for vc2Corner: Vector2 in pckCrane:
		if not CityGeom.contains_convex(pckInside, vc2Corner):
			return false
	for pckOther: PackedVector2Array in arrCranes:
		if CityGeom.clip_convex(pckClear, pckOther).size() >= 3:
			return false
	return true


## True if the pier is over water all the way out (both edges and a little past the end),
## clear of bridges and of the piers already placed.
static func _fits(objData: CityCellData, objRegion: CityRegion, objPier: CityCellData.Pier) -> bool:
	# The whole deck, and the line a little past its end, must lie inside the district.
	var pckInside: PackedVector2Array = CityGeom.inset_convex(objData.pckPolygon, FLT_BORDER_MARGIN)
	if pckInside.size() < 3:
		return false
	for vc2Corner: Vector2 in objPier.pckPolygon:
		if not CityGeom.contains_convex(pckInside, vc2Corner):
			return false
	var vc2Past: Vector2 = objPier.vc2Root + objPier.vc2Dir * (objPier.fltLength + 8.0)
	if not CityGeom.contains_convex(pckInside, vc2Past):
		return false
	# Nor over a beach's sand: a jetski or a ship couldn't get to it.
	if CityBeach.touches(objData, objPier.pckPolygon):
		return false
	for vc2B: Vector2 in objData.pckBridgeEnds:
		if CityGeom.closest_on_segment(vc2B, objPier.vc2Root, objPier.vc2Root + objPier.vc2Dir * objPier.fltLength).distance_to(vc2B) \
				< FLT_BRIDGE_CLEAR + objPier.fltWidth * 0.5:
			return false
	for objOther: CityCellData.Pier in objData.arrPiers:
		if CityGeom.clip_convex(objPier.pckPolygon, objOther.pckPolygon).size() >= 3:
			return false
		if objOther.vc2Root.distance_to(objPier.vc2Root) < (objOther.fltWidth + objPier.fltWidth) * 0.5 + 12.0:
			return false
	var vc2Side: Vector2 = Vector2(-objPier.vc2Dir.y, objPier.vc2Dir.x)
	var fltS: float = FLT_INLAND + 5.0
	while fltS <= objPier.fltLength + 8.0:
		for fltO: float in [-0.5, 0.0, 0.5]:
			var vc2P: Vector2 = objPier.vc2Root + objPier.vc2Dir * fltS + vc2Side * (objPier.fltWidth * fltO * 1.1)
			if not objRegion.is_water(objData.fltOriginX + vc2P.x, objData.fltOriginZ + vc2P.y):
				return false
		fltS += 6.0
	return true
