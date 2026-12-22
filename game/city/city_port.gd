class_name CityPort
extends RefCounted
## The working waterfront (DESIGN.md 3.7, M3): piers out from the seawall, container quays
## with cranes and a ferry terminal (unused until ferries come), planned along a shore
## district's shoreline after CityShore has traced it. Runs on a worker thread from
## CityLayout.make_cell. Waterfront districts get the most (and the only cranes); the
## corporate core's shore gets the odd pier and a ferry terminal, like Seattle's Colman Dock.
##
## Spots are measured along the district's own shoreline (CityShore's segments, in order),
## so the same district always gets the same piers. A pier is kept only if all of its deck,
## both edges and a little past its end, is over water, it keeps clear of where bridges land
## and it doesn't overlap another pier.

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
## crosses a cell boundary into the next cell's water (Jyve, 2026-12-22), metres. Cranes
## overhang their deck a little, hence the margin.
const FLT_BORDER_MARGIN: float = 4.0


## Fills objData.arrPiers (shore districts only; call after CityShore.build).
static func plan(objData: CityCellData, objRegion: CityRegion) -> void:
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
	for intK: int in range(intSpots):
		var intSeed: int = CitySettings.hash_ints([objData.intSeed, 601, intK])
		if CitySettings.rand01([intSeed, 1]) > fltChance and not bolFerry:
			continue
		var fltAt: float = (float(intK) + 0.5) * fltSpacing
		# The spot on the shore, and the way out over the water there (averaged, as the
		# traced shoreline is made of short segments).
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
		if vc2Out.length_squared() < 0.01:
			continue
		vc2Out = vc2Out.normalized()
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
		var vc2Side: Vector2 = Vector2(-vc2Out.y, vc2Out.x) * (objPier.fltWidth * 0.5)
		var vc2End: Vector2 = objPier.vc2Root + vc2Out * objPier.fltLength
		objPier.pckPolygon = CityGeom.positive(PackedVector2Array([objPier.vc2Root - vc2Side, vc2End - vc2Side, vc2End + vc2Side, objPier.vc2Root + vc2Side]))
		if not _fits(objData, objRegion, objPier):
			continue
		objData.arrPiers.append(objPier)
		if objPier.intKind == CityCellData.PierKind.FERRY:
			bolFerry = false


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
