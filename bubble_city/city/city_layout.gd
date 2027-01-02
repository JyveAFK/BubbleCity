class_name CityLayout
extends RefCounted
## The city's layout generator (DESIGN.md 3.1 to 3.5, 5): makes one district cell's layout
## (CityCellData) on demand, from the seed, the settings and its neighbourhood only, so any
## cell can be made in any order, on any thread, and always comes out the same. Walking away
## and back, or jumping to the same coordinates twice, gives the same city.
##
## - Districts: a Voronoi diagram over a jittered grid. Cell ids are the grid squares
##   (Vector2i), so they never change whatever else does.
## - Roads: every district border is a road (an arterial for fltArterialChance of them, an
##   ordinary street otherwise), drawn by one of the two cells that share it; diagonal
##   avenues come from a coarse grid of avenue regions and run straight across many
##   districts; each district lays its own street grid at its own angle, ending at its
##   border roads in T junctions. Junctions get give way, all-way stops, lights or
##   roundabouts by what meets there.
## - Blocks are the grid's squares inside the district's border roads, cut by any diagonal;
##   lots are cut on the district grid, so a block cut at an angle still has square lots,
##   and the leftover corners become kiosks and plazas. Long blocks may get an alley.
## - Water (CityRegion) is known first: cells all in water aren't built, blocks keep back
##   from the shore to leave room for the waterfront road and seawall (M2), lots in water are
##   dropped, roads stop at the water, and arterials and diagonal avenues cross it on bridges
##   (floating bridges over long lake crossings) where the crossing is short enough. Shore
##   districts trace their coast (CityShore) for the road sheet and the seawall.
## - M2: junctions are known across borders (corners, avenue crossings and the neighbour's
##   street ends are decided from ids alone), so roundabout rings are kept clear of every
##   block that they reach and each border road's markings break where any street meets it.
##
## Everything a cell makes is in the cell's local metres (CityCellData), so it is exact
## however far out it is.

## Emitted (on the main thread) when overrides change some cells; an empty list means all.
signal cells_changed(arrCells: Array[Vector2i])

const VC2I_NONE: Vector2i = Vector2i(-2147483647, -2147483647)
## Roads are tested for water this often along their whole line, metres.
const FLT_WATER_STEP: float = 10.0
## A road cut off by water at both ends and shorter than this (on a small island) is left out.
const FLT_ISLAND_ROAD: float = 60.0
## Roads' edges are tested for water this often along their whole line, metres.
const FLT_EDGE_STEP: float = 5.0
## Near where a bridge lands the road's edges may be close to the water (it goes on).
const FLT_BRIDGE_APPROACH: float = 60.0
## A bridge's deck starts this far back on the land (so it climbs over the grass and the
## seawall instead of meeting them at the water's edge), metres.
const FLT_BRIDGE_LEAD: float = 24.0
## The climb at each end of a bridge, from where its deck starts, and the steepest it is
## (rise per metre), so a long bridge stays level across the water.
const FLT_BRIDGE_RAMP: float = 60.0
const FLT_BRIDGE_GRADE: float = 0.08
## How far the ends of a floating bridge climb above the middle, metres.
const FLT_FLOATING_RISE: float = 2.5
## Every lot keeps this far in from its share of the block, metres, and every building's walls another
## FLT_WALL_LEAST to FLT_WALL_LEAST + FLT_WALL_SPREAD (_separate_walls).
const FLT_LOT_INSET: float = 0.6
const FLT_WALL_LEAST: float = 0.04
const FLT_WALL_SPREAD: float = 0.3
## The gap those leave between two buildings at the least: a style asking for no more is left at it.
const FLT_GAP_THIN: float = 1.3
## Junctions closer than this are one, metres.
const FLT_MERGE: float = 8.0
## Two roundabouts closer than this share of their radii together can't both stand: the lines
## between their lanes would cross (CityStreets.FLT_RING_LINE).
const FLT_RING_APART: float = 0.71
## The longest bridge on a placed road (CityRoadOverride), metres.
const FLT_PLACED_SPAN: float = 5000.0
## A seeded avenue nearer than this to a placed road, and running much the same way, is left out, metres.
const FLT_PLACED_CLEAR: float = 90.0
## A district that a placed road crosses on dry land is built: the road is looked at this often, metres.
const FLT_PLACED_STEP: float = 10.0
## A district's own street runs along a bigger road if the angle between them is less than this (its cosine: about 14
## degrees), and is left out from one cross street to the next where more than this much of it lies on that road, metres.
const FLT_ALONG: float = 0.97
const FLT_ALONG_LEAST: float = 5.0
## At a wider angle, up to this one (about 26 degrees), only where more than this share of it does.
const FLT_SLANTS: float = 0.9
const FLT_SLANTS_SHARE: float = 0.4
## The shortest street there is, metres.
const FLT_STREET_LEAST: float = 20.0

## A roundabout the roads ask for (rings_near).
class Ring extends RefCounted:
	var vc2iOwner: Vector2i = Vector2i.ZERO
	## Local metres of the district asked about.
	var vc2At: Vector2 = Vector2.ZERO
	var fltRadius: float = 0.0
	var intArms: int = 0
	## At the corner of three districts.
	var bolCorner: bool = false
	## Settles which of two just as good stands: the lower one.
	var intRank: int = 0


var resSettings: CitySettings
var objRegion: CityRegion
var intLayoutSeed: int = 0
var fltCell: float = 400.0
var fltMinDensity: float = 0.08
var objMutex: Mutex = Mutex.new()
## The preset's placed roads (CityRoadOverride), leg by leg: [start x, start z, end x, end z, avenue id], world metres.
var arrPlacedLegs: Array[Array] = []
var dicPlacedIds: Dictionary[int, bool] = {}
## Avenue id -> whether it is dropped for crossing another at a shallow angle (see _avenue_dropped).
var dicAvenueDropped: Dictionary[int, bool] = {}
## Cell -> the roundabouts its roads ask for (see _rings_wanted).
var dicRings: Dictionary[Vector2i, Array] = {}
## Cache of which cells are built (cheap to remake, but asked often by neighbours).
var dicBuilt: Dictionary[Vector2i, bool] = {}
## Cache of the cells' terrain types (cell_terrain).
var dicTerrain: Dictionary[Vector2i, int] = {}
var dicCellOverrides: Dictionary[Vector2i, CityCellOverride] = {}
## Block overrides by Vector4i(cell x, cell y, block x, block y).
var dicBlockOverrides: Dictionary[Vector4i, CityBlockOverride] = {}
var imgHeightMap: Image
## The big highway loops and the giant walls' loops (CityHighways). Either may be off (enabled()).
var objHighways: CityHighways
var objWalls: CityHighways
## The subway's stations and loop lines (CitySubway).
var objSubway: CitySubway
## Beaches on the open coast.
var objBeach: CityBeach
## Airports and skyports (M6).
var objAirports: CityAirports
## Service stations and mountain roads outside the city (M6).
var objCountry: CityCountry
## Who lives where: the peoples and their communities.
var objCommunities: CityCommunities
## The car ferry: its port, its dock on an island, and the way between them.
var objFerries: CityFerries
## Where the neighbourhood in the sky is, and the way up to it.
var objSkyTown: SkyTownPlace


## Call on the main thread (it reads textures). resSettingsIn is used as it is (the world
## passes its own copy).
func _init(resSettingsIn: CitySettings) -> void:
	resSettings = resSettingsIn
	fltCell = maxf(resSettings.fltCellSize, 50.0)
	intLayoutSeed = resSettings.system_seed("layout")
	var resPreset: CityRegionPreset = resSettings.region_preset()
	fltMinDensity = resPreset.fltMinCityDensity
	objRegion = CityRegion.new(resPreset, intLayoutSeed, resSettings.arrWaterOverrides)
	_place_roads(resPreset.arrRoadOverrides)
	objHighways = CityHighways.new(self, resSettings, objRegion, intLayoutSeed, false)
	objWalls = CityHighways.new(self, resSettings, objRegion, intLayoutSeed, true)
	objRegion.objForms.cbLoopsAway = loops_away
	objSubway = CitySubway.new(self, resSettings, intLayoutSeed)
	objBeach = CityBeach.new(self, intLayoutSeed)
	objAirports = CityAirports.new(self, resSettings, intLayoutSeed)
	objCountry = CityCountry.new(self, resSettings, intLayoutSeed)
	objCommunities = CityCommunities.new(self, resSettings)
	objFerries = CityFerries.new(self, resSettings)
	objSkyTown = SkyTownPlace.new(self)
	for resOverride: CityCellOverride in resSettings.arrCellOverrides:
		if resOverride != null:
			dicCellOverrides[resOverride.vc2iCell] = resOverride
	for resOverride: CityBlockOverride in resSettings.arrBlockOverrides:
		if resOverride != null:
			dicBlockOverrides[_block_key(resOverride.vc2iCell, resOverride.vc2iBlock)] = resOverride
	if resSettings.texHeightMap != null:
		imgHeightMap = resSettings.texHeightMap.get_image()
		if imgHeightMap == null:
			push_warning("[CityLayout] The height map texture has no image yet (a NoiseTexture2D still generating?): heights are left as they are.")
		elif imgHeightMap.is_compressed():
			imgHeightMap.decompress()


# ---------------------------------------------------------------- overrides from scripts

## Adds (or replaces) a district override; the cell is remade if it is built.
func add_cell_override(resOverride: CityCellOverride) -> void:
	objMutex.lock()
	dicCellOverrides[resOverride.vc2iCell] = resOverride
	objMutex.unlock()
	var arrIds: Array[Vector2i] = [resOverride.vc2iCell]
	cells_changed.emit(arrIds)


func add_block_override(resOverride: CityBlockOverride) -> void:
	objMutex.lock()
	dicBlockOverrides[_block_key(resOverride.vc2iCell, resOverride.vc2iBlock)] = resOverride
	objMutex.unlock()
	var arrIds: Array[Vector2i] = [resOverride.vc2iCell]
	cells_changed.emit(arrIds)


## Adds a placed lake or fill. Water can change any cell, so every built cell is remade.
func add_water_override(resOverride: CityWaterOverride) -> void:
	objMutex.lock()
	objRegion.add_water(resOverride)
	dicBuilt.clear()
	dicTerrain.clear()
	dicRings.clear()
	objMutex.unlock()
	objAirports.clear()
	objCountry.clear()
	objBeach.clear()
	var arrIds: Array[Vector2i] = []
	cells_changed.emit(arrIds)


func cell_override(vc2iCell: Vector2i) -> CityCellOverride:
	objMutex.lock()
	var resOut: CityCellOverride = dicCellOverrides.get(vc2iCell, null)
	objMutex.unlock()
	if resOut == null and resSettings.resOverrideProvider != null:
		resOut = resSettings.resOverrideProvider.get_cell_override(vc2iCell)
	return resOut


func block_override(vc2iCell: Vector2i, vc2iBlock: Vector2i) -> CityBlockOverride:
	objMutex.lock()
	var resOut: CityBlockOverride = dicBlockOverrides.get(_block_key(vc2iCell, vc2iBlock), null)
	objMutex.unlock()
	if resOut == null and resSettings.resOverrideProvider != null:
		resOut = resSettings.resOverrideProvider.get_block_override(vc2iCell, vc2iBlock)
	return resOut


static func _block_key(vc2iCell: Vector2i, vc2iBlock: Vector2i) -> Vector4i:
	return Vector4i(vc2iCell.x, vc2iCell.y, vc2iBlock.x, vc2iBlock.y)


# ---------------------------------------------------------------- districts (Voronoi)

## A cell's site (its jittered centre), relative to the square corner of vc2iFrom.
func site_local(vc2iCell: Vector2i, vc2iFrom: Vector2i) -> Vector2:
	var fltJ: float = resSettings.fltCellJitter * 2.0
	var fltJx: float = (CitySettings.rand01([intLayoutSeed, 1, vc2iCell.x, vc2iCell.y]) - 0.5) * fltJ
	var fltJz: float = (CitySettings.rand01([intLayoutSeed, 2, vc2iCell.x, vc2iCell.y]) - 0.5) * fltJ
	return Vector2((float(vc2iCell.x - vc2iFrom.x) + 0.5 + fltJx) * fltCell, (float(vc2iCell.y - vc2iFrom.y) + 0.5 + fltJz) * fltCell)


## A cell's site in world metres [x, z] (64-bit).
func site_world(vc2iCell: Vector2i) -> Array[float]:
	var vc2Local: Vector2 = site_local(vc2iCell, vc2iCell)
	var arrOut: Array[float] = [float(vc2iCell.x) * fltCell + vc2Local.x, float(vc2iCell.y) * fltCell + vc2Local.y]
	return arrOut


## The district containing world x, z: the nearest site.
func cell_at(fltX: float, fltZ: float) -> Vector2i:
	var vc2iSquare: Vector2i = Vector2i(floori(fltX / fltCell), floori(fltZ / fltCell))
	var vc2Local: Vector2 = Vector2(fltX - float(vc2iSquare.x) * fltCell, fltZ - float(vc2iSquare.y) * fltCell)
	var vc2iBest: Vector2i = vc2iSquare
	var fltBest: float = INF
	for intDy: int in range(-2, 3):
		for intDx: int in range(-2, 3):
			var vc2iOther: Vector2i = vc2iSquare + Vector2i(intDx, intDy)
			var fltD: float = site_local(vc2iOther, vc2iSquare).distance_squared_to(vc2Local)
			if fltD < fltBest:
				fltBest = fltD
				vc2iBest = vc2iOther
	return vc2iBest


## A district's outline in its own local metres, and the neighbour across each edge:
## [PackedVector2Array, Array[Vector2i]] (edge i from point i to point i + 1).
func voronoi(vc2iCell: Vector2i) -> Array:
	var vc2Site: Vector2 = site_local(vc2iCell, vc2iCell)
	var fltR: float = fltCell * 2.5
	var pckPoly: PackedVector2Array = PackedVector2Array([vc2Site + Vector2(-fltR, -fltR), vc2Site + Vector2(fltR, -fltR),
		vc2Site + Vector2(fltR, fltR), vc2Site + Vector2(-fltR, fltR)])
	var arrLabels: Array[Vector2i] = [VC2I_NONE, VC2I_NONE, VC2I_NONE, VC2I_NONE]
	for intDy: int in range(-2, 3):
		for intDx: int in range(-2, 3):
			if intDx == 0 and intDy == 0:
				continue
			var vc2iOther: Vector2i = vc2iCell + Vector2i(intDx, intDy)
			var vc2Other: Vector2 = site_local(vc2iOther, vc2iCell)
			var vc2N: Vector2 = vc2Other - vc2Site
			var fltC: float = vc2N.dot((vc2Site + vc2Other) * 0.5)
			var arrClipped: Array = _clip_labelled(pckPoly, arrLabels, vc2N, fltC, vc2iOther)
			pckPoly = arrClipped[0]
			arrLabels = arrClipped[1]
	return [pckPoly, arrLabels]


## Sutherland-Hodgman against n . p <= c, keeping each edge's label (the new edge along the
## cut gets vc2iLabel).
static func _clip_labelled(pckPoly: PackedVector2Array, arrLabels: Array[Vector2i], vc2N: Vector2, fltC: float, vc2iLabel: Vector2i) -> Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	var arrOut: Array[Vector2i] = []
	var intCount: int = pckPoly.size()
	for intI: int in range(intCount):
		var vc2Cur: Vector2 = pckPoly[intI]
		var vc2Next: Vector2 = pckPoly[(intI + 1) % intCount]
		var fltCur: float = vc2N.dot(vc2Cur) - fltC
		var fltNext: float = vc2N.dot(vc2Next) - fltC
		if fltCur <= 0.0:
			pckOut.append(vc2Cur)
			arrOut.append(arrLabels[intI])
			if fltNext > 0.0:
				pckOut.append(vc2Cur.lerp(vc2Next, fltCur / (fltCur - fltNext)))
				arrOut.append(vc2iLabel)
		elif fltNext <= 0.0:
			pckOut.append(vc2Cur.lerp(vc2Next, fltCur / (fltCur - fltNext)))
			arrOut.append(arrLabels[intI])
	return [pckOut, arrOut]


## About how far a world point is from the nearest highway or giant wall, metres (CityHighways.loops_away).
func loops_away(fltX: float, fltZ: float) -> float:
	return minf(objHighways.loops_away(fltX, fltZ), objWalls.loops_away(fltX, fltZ))


## True if a district has city in it: some of its centre or outline is city land dense
## enough, and no open pit, canyon or mesa reaches into it. Cached.
func cell_builds(vc2iCell: Vector2i) -> bool:
	objMutex.lock()
	if dicBuilt.has(vc2iCell):
		var bolCached: bool = dicBuilt[vc2iCell]
		objMutex.unlock()
		return bolCached
	objMutex.unlock()
	var bolBuilds: bool = _best_density(vc2iCell, voronoi(vc2iCell)[0]) >= fltMinDensity and not _has_open_form(vc2iCell)
	objMutex.lock()
	if dicBuilt.size() > 50000:
		dicBuilt.clear()
	dicBuilt[vc2iCell] = bolBuilds
	objMutex.unlock()
	return bolBuilds


## True if a pit, mound, canyon or mesa that no street crosses (CityLandforms) is anywhere in a district.
func _has_open_form(vc2iCell: Vector2i) -> bool:
	const FLT_LOOK: float = 40.0
	if objRegion.objForms.arrOpen.is_empty():
		return false
	var pckPoly: PackedVector2Array = voronoi(vc2iCell)[0]
	var arrMid: Array[float] = [float(vc2iCell.x) * fltCell, float(vc2iCell.y) * fltCell]
	var rctBox: Rect2 = Rect2(pckPoly[0], Vector2.ZERO)
	for vc2P: Vector2 in pckPoly:
		if objRegion.objForms.is_open(arrMid[0] + vc2P.x, arrMid[1] + vc2P.y):
			return true
		rctBox = rctBox.expand(vc2P)
	for intZ: int in ceili(rctBox.size.y / FLT_LOOK):
		for intX: int in ceili(rctBox.size.x / FLT_LOOK):
			var vc2At: Vector2 = rctBox.position + Vector2(float(intX) + 0.5, float(intZ) + 0.5) * FLT_LOOK
			if CityGeom.contains_convex(pckPoly, vc2At) and objRegion.objForms.is_open(arrMid[0] + vc2At.x, arrMid[1] + vc2At.y):
				return true
	return false


## A district's CityTerrainType.Type: CITY where it is built, otherwise the kind of land most
## of its dry sample points are (so a mountain district with a lake in it is still MOUNTAINS),
## WATER only if none of them is dry. Cached; safe on worker threads.
func cell_terrain(vc2iCell: Vector2i) -> int:
	if cell_builds(vc2iCell):
		return CityTerrainType.Type.CITY
	objMutex.lock()
	if dicTerrain.has(vc2iCell):
		var intCached: int = dicTerrain[vc2iCell]
		objMutex.unlock()
		return intCached
	objMutex.unlock()
	var intTerrain: int = CityTerrainType.Type.WATER
	var intMost: int = 0
	var dicCounts: Dictionary[int, int] = {}
	for vc2P: Vector2 in _sample_points(vc2iCell, voronoi(vc2iCell)[0]):
		var intAt: int = CityTerrainType.at(objRegion, float(vc2iCell.x) * fltCell + vc2P.x, float(vc2iCell.y) * fltCell + vc2P.y, fltMinDensity)
		if intAt == CityTerrainType.Type.WATER:
			continue
		if intAt == CityTerrainType.Type.CITY:
			intAt = CityTerrainType.Type.PLAINS # Kept empty by an open pit or the like.
		var intCount: int = int(dicCounts.get(intAt, 0)) + 1
		dicCounts[intAt] = intCount
		if intCount > intMost:
			intMost = intCount
			intTerrain = intAt
	objMutex.lock()
	if dicTerrain.size() > 50000:
		dicTerrain.clear()
	dicTerrain[vc2iCell] = intTerrain
	objMutex.unlock()
	return intTerrain


## Where a district is sampled (local metres): its centre, its outline's corners (a little
## inside), the points halfway to them, and any placed road through it.
func _sample_points(vc2iCell: Vector2i, pckPoly: PackedVector2Array) -> Array[Vector2]:
	var vc2Site: Vector2 = site_local(vc2iCell, vc2iCell)
	var arrPoints: Array[Vector2] = [vc2Site]
	for vc2P: Vector2 in pckPoly:
		arrPoints.append(vc2P.lerp(vc2Site, 0.1))
		arrPoints.append(vc2P.lerp(vc2Site, 0.5))
	# Along the placed roads, so an island too small for the points above still gets its road.
	for arrLeg: Array in placed_near(vc2iCell):
		var pckIn: PackedVector2Array = CityGeom.clip_segment_convex(arrLeg[0], arrLeg[1], pckPoly)
		if pckIn.size() < 2:
			continue
		var intSteps: int = ceili(pckIn[0].distance_to(pckIn[1]) / FLT_PLACED_STEP)
		for intK: int in range(intSteps):
			arrPoints.append(pckIn[0].lerp(pckIn[1], (float(intK) + 0.5) / float(intSteps)))
	return arrPoints


## The highest city density among a cell's sample points (0 if none of them is city land).
func _best_density(vc2iCell: Vector2i, pckPoly: PackedVector2Array) -> float:
	var fltOx: float = float(vc2iCell.x) * fltCell
	var fltOz: float = float(vc2iCell.y) * fltCell
	var fltBest: float = 0.0
	for vc2P: Vector2 in _sample_points(vc2iCell, pckPoly):
		var vc4S: Vector4 = objRegion.sample_packed(fltOx + vc2P.x, fltOz + vc2P.y)
		if vc4S.x < 0.5 and int(vc4S.y) == CityRegion.Band.CITY:
			fltBest = maxf(fltBest, vc4S.w)
	return fltBest


## The style a district gets (before overrides): the one an airport there needs, or natural_style.
func pick_style(vc2iCell: Vector2i, pckPoly: PackedVector2Array) -> int:
	var intStyle: int = objAirports.style_of(vc2iCell)
	return intStyle if intStyle >= 0 else natural_style(vc2iCell, pckPoly)


## The style a district gets from the region: towers where the city is
## densest, Eixample and gothic patches in the middle, fringe and parks where it thins, and
## the waterfront on the shore. The region preset's areas (CityAreaOverride) come first.
func natural_style(vc2iCell: Vector2i, pckPoly: PackedVector2Array) -> int:
	var arrSite: Array[float] = site_world(vc2iCell)
	var intPlaced: int = objRegion.area_style(arrSite[0], arrSite[1])
	if intPlaced >= 0:
		return intPlaced
	var fltDensity: float = _best_density(vc2iCell, pckPoly)
	var fltStyle: float = objRegion.style_noise(arrSite[0], arrSite[1])
	var fltRoll: float = CitySettings.rand01([intLayoutSeed, 3, vc2iCell.x, vc2iCell.y])
	var bolShore: bool = false
	var fltOx: float = float(vc2iCell.x) * fltCell
	var fltOz: float = float(vc2iCell.y) * fltCell
	for vc2P: Vector2 in pckPoly:
		if objRegion.is_water(fltOx + vc2P.x, fltOz + vc2P.y):
			bolShore = true
			break
	if fltDensity >= 0.8:
		return CityDistrictStyle.Style.CORE
	if bolShore:
		return CityDistrictStyle.Style.WATERFRONT
	if _is_industrial(vc2iCell, fltDensity):
		return CityDistrictStyle.Style.INDUSTRIAL
	if fltRoll < 0.06:
		return CityDistrictStyle.Style.OPEN
	if fltDensity >= 0.55:
		return CityDistrictStyle.Style.EIXAMPLE if fltStyle > -0.1 else CityDistrictStyle.Style.GOTHIC
	if fltDensity >= 0.3:
		if fltStyle > 0.3:
			return CityDistrictStyle.Style.EIXAMPLE
		if fltStyle < -0.3:
			return CityDistrictStyle.Style.GOTHIC
		return CityDistrictStyle.Style.FRINGE
	return CityDistrictStyle.Style.OPEN if fltRoll < 0.2 else CityDistrictStyle.Style.FRINGE


## True if a district is an industrial area: land near the water (within about a kilometre,
## so next to the waterfront districts) in a patch chosen by a coarse 3x3-district hash so
## industry clusters, or inland in rarer patches where the city is thin, never in the dense
## middle where commercial and residential districts sit.
func _is_industrial(vc2iCell: Vector2i, fltDensity: float) -> bool:
	if fltDensity >= 0.65 or fltDensity <= 0.05:
		return false
	var arrSite: Array[float] = site_world(vc2iCell)
	var fltReach: float = 900.0
	var bolNearWater: bool = false
	for intK: int in range(8):
		var fltA: float = float(intK) * TAU / 8.0
		for fltR: float in [450.0, fltReach]:
			if objRegion.is_water(arrSite[0] + cos(fltA) * fltR, arrSite[1] + sin(fltA) * fltR):
				bolNearWater = true
				break
		if bolNearWater:
			break
	# Patch roll shared by a 3x3 block of districts, plus a small own roll to ragged the edge.
	var intPx: int = floori(float(vc2iCell.x) / 3.0)
	var intPy: int = floori(float(vc2iCell.y) / 3.0)
	var fltPatch: float = CitySettings.rand01([intLayoutSeed, 91, intPx, intPy])
	var fltOwn: float = CitySettings.rand01([intLayoutSeed, 92, vc2iCell.x, vc2iCell.y])
	if bolNearWater:
		return fltPatch < 0.55 and fltOwn < 0.8
	return fltDensity < 0.45 and fltPatch < 0.12 and fltOwn < 0.7


## A quick look at a district for the HUD: {built, style, style_name (the terrain type where no
## city is built), density, terrain (CityTerrainType.Type)}.
func cell_summary(vc2iCell: Vector2i) -> Dictionary:
	var pckPoly: PackedVector2Array = voronoi(vc2iCell)[0]
	var bolBuilt: bool = cell_builds(vc2iCell)
	var intStyle: int = pick_style(vc2iCell, pckPoly)
	var resOverride: CityCellOverride = cell_override(vc2iCell)
	if resOverride != null and resOverride.intStyle >= 0:
		intStyle = resOverride.intStyle
	var intTerrain: int = cell_terrain(vc2iCell)
	return {"built": bolBuilt, "style": intStyle, "terrain": intTerrain, "density": _best_density(vc2iCell, pckPoly),
		"style_name": CityDistrictStyle.STR_STYLE_NAMES[intStyle] if bolBuilt else CityTerrainType.label(intTerrain)}


# ---------------------------------------------------------------- roads between districts

static func _less(vc2iA: Vector2i, vc2iB: Vector2i) -> bool:
	return vc2iA.y < vc2iB.y or (vc2iA.y == vc2iB.y and vc2iA.x < vc2iB.x)


## True if the border between two districts is an arterial (the same answer from both).
func edge_is_arterial(vc2iA: Vector2i, vc2iB: Vector2i) -> bool:
	var vc2iLo: Vector2i = vc2iA if _less(vc2iA, vc2iB) else vc2iB
	var vc2iHi: Vector2i = vc2iB if _less(vc2iA, vc2iB) else vc2iA
	return CitySettings.rand01([intLayoutSeed, 21, vc2iLo.x, vc2iLo.y, vc2iHi.x, vc2iHi.y]) < resSettings.fltArterialChance


## A stable id for the border between two districts.
func _edge_id(vc2iA: Vector2i, vc2iB: Vector2i) -> int:
	var vc2iLo: Vector2i = vc2iA if _less(vc2iA, vc2iB) else vc2iB
	var vc2iHi: Vector2i = vc2iB if _less(vc2iA, vc2iB) else vc2iA
	return CitySettings.hash_ints([intLayoutSeed, 22, vc2iLo.x, vc2iLo.y, vc2iHi.x, vc2iHi.y])


## What meets at the corner of three districts: Vector2(JunctionType, roundabout radius).
## Decided from the three ids alone, so all three cells agree whichever of them asks.
func corner_junction(vc2iA: Vector2i, vc2iB: Vector2i, vc2iC: Vector2i) -> Vector2:
	var arrIds: Array[Vector2i] = [vc2iA, vc2iB, vc2iC]
	arrIds.sort_custom(func(vc2iX: Vector2i, vc2iY: Vector2i) -> bool: return _less(vc2iX, vc2iY))
	var intArterials: int = 0
	for arrPair: Array in [[0, 1], [1, 2], [0, 2]]:
		var vc2iX: Vector2i = arrIds[int(arrPair[0])]
		var vc2iY: Vector2i = arrIds[int(arrPair[1])]
		if (cell_builds(vc2iX) or cell_builds(vc2iY)) and edge_is_arterial(vc2iX, vc2iY):
			intArterials += 1
	var fltRoll: float = CitySettings.rand01([intLayoutSeed, 53, arrIds[0].x, arrIds[0].y, arrIds[1].x, arrIds[1].y, arrIds[2].x, arrIds[2].y])
	if intArterials >= 3 and fltRoll < resSettings.fltRoundaboutChance:
		return Vector2(CityCellData.JunctionType.ROUNDABOUT, resSettings.fltArterialWidth * 1.1)
	if intArterials >= 2:
		return Vector2(CityCellData.JunctionType.LIGHTS, 0.0)
	return Vector2(CityCellData.JunctionType.GIVE_WAY, 0.0)


## What a diagonal avenue crossing a district border is: Vector2(JunctionType, radius). The
## same answer from both sides of the border.
func avenue_crossing(intAvenueId: int, vc2iA: Vector2i, vc2iB: Vector2i) -> Vector2:
	if not edge_is_arterial(vc2iA, vc2iB):
		return Vector2(CityCellData.JunctionType.GIVE_WAY, 0.0)
	if CitySettings.rand01([intLayoutSeed, 54, intAvenueId, _edge_id(vc2iA, vc2iB)]) < resSettings.fltRoundaboutChance:
		return Vector2(CityCellData.JunctionType.ROUNDABOUT, resSettings.fltDiagonalWidth * 1.15)
	return Vector2(CityCellData.JunctionType.LIGHTS, 0.0)


## The roundabouts a district would record from its own roads alone: corners where it is the
## lowest built one of the three, avenues crossing the borders it draws, and avenues ending or
## crossing inside it. Some are too close to another one to stand (see rings_near). Cached.
func _rings_wanted(vc2iCell: Vector2i) -> Array[Ring]:
	var arrOut: Array[Ring] = []
	objMutex.lock()
	var bolKnown: bool = dicRings.has(vc2iCell)
	if bolKnown:
		arrOut.assign(dicRings[vc2iCell])
	objMutex.unlock()
	if bolKnown:
		return arrOut
	if cell_builds(vc2iCell):
		var arrVor: Array = voronoi(vc2iCell)
		var pckPoly: PackedVector2Array = arrVor[0]
		var arrOthers: Array[Vector2i] = arrVor[1]
		var intCount: int = pckPoly.size()
		for intI: int in range(intCount):
			var vc2iP: Vector2i = arrOthers[(intI + intCount - 1) % intCount]
			var vc2iQ: Vector2i = arrOthers[intI]
			if _corner_owner(vc2iCell, vc2iP, vc2iQ) == vc2iCell:
				_want_ring(arrOut, vc2iCell, pckPoly[intI], corner_junction(vc2iCell, vc2iP, vc2iQ), 3, true)
		var arrFull: Array = avenues_near(vc2iCell)
		for intI: int in range(arrFull.size()):
			var arrP: Array = arrFull[intI]
			for vc2End: Vector2 in [arrP[0], arrP[1]]:
				if CityGeom.contains_convex(pckPoly, vc2End):
					_want_ring(arrOut, vc2iCell, vc2End, _avenue_end(), 3)
			for intEdge: int in range(intCount):
				var vc2iOther: Vector2i = arrOthers[intEdge]
				if cell_builds(vc2iOther) and _less(vc2iOther, vc2iCell):
					continue # The other cell draws this border.
				var varBorder: Variant = CityGeom.segment_cross(arrP[0], arrP[1], pckPoly[intEdge], pckPoly[(intEdge + 1) % intCount])
				if varBorder != null:
					_want_ring(arrOut, vc2iCell, varBorder, avenue_crossing(int(arrP[2]), vc2iCell, vc2iOther), 4)
			for intJ: int in range(intI + 1, arrFull.size()):
				var arrQ: Array = arrFull[intJ]
				var varCross: Variant = CityGeom.segment_cross(arrP[0], arrP[1], arrQ[0], arrQ[1])
				if varCross != null and CityGeom.contains_convex(pckPoly, varCross):
					_want_ring(arrOut, vc2iCell, varCross, _avenues_meet(arrP, arrQ), 4)
	objMutex.lock()
	if dicRings.size() > 50000:
		dicRings.clear()
	dicRings[vc2iCell] = arrOut
	objMutex.unlock()
	return arrOut


## Adds a ring to the list if that is what vc2Type (JunctionType, radius) is, and it is on land.
func _want_ring(arrOut: Array[Ring], vc2iCell: Vector2i, vc2At: Vector2, vc2Type: Vector2, intArms: int, bolCorner: bool = false) -> void:
	if int(vc2Type.x) != CityCellData.JunctionType.ROUNDABOUT:
		return
	if objRegion.is_water(float(vc2iCell.x) * fltCell + vc2At.x, float(vc2iCell.y) * fltCell + vc2At.y):
		return
	var objRing: Ring = Ring.new()
	objRing.vc2iOwner = vc2iCell
	objRing.vc2At = vc2At
	objRing.fltRadius = vc2Type.y
	objRing.intArms = intArms
	objRing.bolCorner = bolCorner
	objRing.intRank = CitySettings.hash_ints([intLayoutSeed, 55, vc2iCell.x, vc2iCell.y, arrOut.size()])
	arrOut.append(objRing)


## The roundabouts that reach a district, in its local metres. Where several would lie over each
## other (the corners of four districts can be a few metres apart, or an avenue can cross close
## to one) only one stands (_ring_before). Every district round it works this out from the same ones, so
## they all agree on which.
func rings_near(vc2iCell: Vector2i, pckPoly: PackedVector2Array) -> Array[Ring]:
	var arrAll: Array[Ring] = []
	for intDy: int in range(-2, 3):
		for intDx: int in range(-2, 3):
			for objWanted: Ring in _rings_wanted(vc2iCell + Vector2i(intDx, intDy)):
				var objRing: Ring = Ring.new()
				objRing.vc2iOwner = objWanted.vc2iOwner
				objRing.vc2At = objWanted.vc2At + Vector2(intDx, intDy) * fltCell
				objRing.fltRadius = objWanted.fltRadius
				objRing.intArms = objWanted.intArms
				objRing.bolCorner = objWanted.bolCorner
				objRing.intRank = objWanted.intRank
				arrAll.append(objRing)
	arrAll.sort_custom(_ring_before)
	var arrStand: Array[Ring] = []
	for objRing: Ring in arrAll:
		var bolFree: bool = true
		for objOther: Ring in arrStand:
			if _rings_cross(objRing, objOther):
				bolFree = false
				break
		if bolFree:
			arrStand.append(objRing)
	var fltReach: float = _ring_reach()
	var arrOut: Array[Ring] = []
	for objRing: Ring in arrStand:
		if objRing.vc2iOwner == vc2iCell or CityGeom.contains_convex(pckPoly, objRing.vc2At) \
				or CityGeom.closest_on_boundary(pckPoly, objRing.vc2At).distance_to(objRing.vc2At) < fltReach:
			arrOut.append(objRing)
	return arrOut


## True if two roundabouts are too close to both stand.
static func _rings_cross(objX: Ring, objY: Ring) -> bool:
	return objX.vc2At.distance_to(objY.vc2At) < (objX.fltRadius + objY.fltRadius) * FLT_RING_APART


## Which of two roundabouts gets the spot: one at a district corner, where the
## most roads meet, then the bigger one.
static func _ring_before(objX: Ring, objY: Ring) -> bool:
	if objX.bolCorner != objY.bolCorner:
		return objX.bolCorner
	if objX.fltRadius != objY.fltRadius:
		return objX.fltRadius > objY.fltRadius
	return objX.intRank < objY.intRank


## How far from a district a roundabout can be and still matter to it.
func _ring_reach() -> float:
	return resSettings.fltDiagonalWidth * 1.3 + resSettings.fltPavementWidth + 30.0


## Which of the three districts at a corner records it: the lowest built one (vc2iCell, which is
## built, if neither of the others is lower).
func _corner_owner(vc2iCell: Vector2i, vc2iP: Vector2i, vc2iQ: Vector2i) -> Vector2i:
	var vc2iOwner: Vector2i = vc2iCell
	for vc2iC: Vector2i in [vc2iP, vc2iQ]:
		if _less(vc2iC, vc2iOwner) and cell_builds(vc2iC):
			vc2iOwner = vc2iC
	return vc2iOwner


## What an avenue ends in: Vector2(JunctionType, radius).
func _avenue_end() -> Vector2:
	return Vector2(CityCellData.JunctionType.ROUNDABOUT, resSettings.fltDiagonalWidth * 1.1)


## What two avenues ([start, end, id]) crossing each other make: Vector2(JunctionType, radius).
func _avenues_meet(arrP: Array, arrQ: Array) -> Vector2:
	var vc2DirP: Vector2 = (arrP[1] - arrP[0]).normalized()
	var vc2DirQ: Vector2 = (arrQ[1] - arrQ[0]).normalized()
	if absf(vc2DirP.dot(vc2DirQ)) < 0.9:
		return Vector2(CityCellData.JunctionType.ROUNDABOUT, resSettings.fltDiagonalWidth * 1.3)
	return Vector2(CityCellData.JunctionType.LIGHTS, 0.0)


## The diagonal avenues that pass near a district, in its local metres: a list of
## [Vector2 start, Vector2 end, int avenue id]. Each avenue region (a coarse jittered grid)
## seeds 0 to intAvenuesMax long straight avenues; only nearby regions are checked.
func avenues_near(vc2iCell: Vector2i) -> Array:
	var fltOx: float = float(vc2iCell.x) * fltCell
	var fltOz: float = float(vc2iCell.y) * fltCell
	var fltCx: float = fltOx + fltCell * 0.5
	var fltCz: float = fltOz + fltCell * 0.5
	var fltA: float = maxf(resSettings.fltAvenueRegionSize, 500.0)
	var fltReach: float = resSettings.fltAvenueLengthMax * 0.5 + fltA + fltCell
	var arrOut: Array = []
	var vc2Centre: Vector2 = Vector2(fltCell * 0.5, fltCell * 0.5)
	for varAv: Variant in _avenue_list(fltCx, fltCz, fltReach, fltOx, fltOz):
		var arrAv: Array = varAv
		var vc2A: Vector2 = arrAv[0]
		var vc2B: Vector2 = arrAv[1]
		if CityGeom.closest_on_segment(vc2Centre, vc2A, vc2B).distance_to(vc2Centre) > fltCell * 1.6:
			continue
		if _avenue_dropped(arrAv, fltOx, fltOz):
			continue
		arrOut.append(arrAv)
	arrOut.append_array(placed_near(vc2iCell))
	return arrOut


## The placed roads' legs that pass near a district, as avenues_near has them.
func placed_near(vc2iCell: Vector2i) -> Array:
	var arrOut: Array = []
	var fltOx: float = float(vc2iCell.x) * fltCell
	var fltOz: float = float(vc2iCell.y) * fltCell
	var vc2Centre: Vector2 = Vector2(fltCell * 0.5, fltCell * 0.5)
	for arrLeg: Array in arrPlacedLegs:
		var vc2A: Vector2 = Vector2(float(arrLeg[0]) - fltOx, float(arrLeg[1]) - fltOz)
		var vc2B: Vector2 = Vector2(float(arrLeg[2]) - fltOx, float(arrLeg[3]) - fltOz)
		if CityGeom.closest_on_segment(vc2Centre, vc2A, vc2B).distance_to(vc2Centre) <= fltCell * 1.6:
			arrOut.append([vc2A, vc2B, int(arrLeg[4])])
	return arrOut


## True if a spot (world metres) is within fltReach of the middle of a placed road or its bridge.
func by_placed_road(fltX: float, fltZ: float, fltReach: float) -> bool:
	for arrLeg: Array in arrPlacedLegs:
		var vc2A: Vector2 = Vector2(float(arrLeg[0]) - fltX, float(arrLeg[1]) - fltZ)
		var vc2B: Vector2 = Vector2(float(arrLeg[2]) - fltX, float(arrLeg[3]) - fltZ)
		if CityGeom.closest_on_segment(Vector2.ZERO, vc2A, vc2B).length() < fltReach:
			return true
	return false


## Reads the preset's placed roads into arrPlacedLegs.
func _place_roads(arrRoads: Array[CityRoadOverride]) -> void:
	for intI: int in range(arrRoads.size()):
		if arrRoads[intI] == null:
			continue
		var pckPoints: PackedVector2Array = arrRoads[intI].pckPoints
		for intK: int in range(pckPoints.size() - 1):
			var intId: int = CitySettings.hash_ints([intLayoutSeed, 37, intI, intK])
			arrPlacedLegs.append([pckPoints[intK].x, pckPoints[intK].y, pckPoints[intK + 1].x, pckPoints[intK + 1].y, intId])
			dicPlacedIds[intId] = true


## True if a seeded avenue ([start, end, id], metres from (fltOx, fltOz)) would get in a placed road's way:
## running along it, or crossing it out over the water, where there is no junction.
func _in_way_of_placed(arrAv: Array, fltOx: float, fltOz: float) -> bool:
	var vc2A: Vector2 = arrAv[0]
	var vc2B: Vector2 = arrAv[1]
	var vc2DirX: Vector2 = (vc2B - vc2A).normalized()
	for arrLeg: Array in arrPlacedLegs:
		var vc2P: Vector2 = Vector2(float(arrLeg[0]) - fltOx, float(arrLeg[1]) - fltOz)
		var vc2Q: Vector2 = Vector2(float(arrLeg[2]) - fltOx, float(arrLeg[3]) - fltOz)
		if absf(vc2DirX.dot((vc2Q - vc2P).normalized())) > 0.9:
			var pckGap: PackedVector2Array = Geometry2D.get_closest_points_between_segments(vc2A, vc2B, vc2P, vc2Q)
			if pckGap[0].distance_to(pckGap[1]) < FLT_PLACED_CLEAR:
				return true
			continue
		var varCross: Variant = CityGeom.segment_cross(vc2A, vc2B, vc2P, vc2Q)
		if varCross != null and objRegion.is_water(fltOx + (varCross as Vector2).x, fltOz + (varCross as Vector2).y):
			return true
	return false


## Every avenue seeded by the regions within fltReach of (fltCx, fltCz), as [start, end, id]
## in metres from (fltOx, fltOz).
func _avenue_list(fltCx: float, fltCz: float, fltReach: float, fltOx: float, fltOz: float) -> Array:
	var arrOut: Array = []
	var fltA: float = maxf(resSettings.fltAvenueRegionSize, 500.0)
	var intX0: int = floori((fltCx - fltReach) / fltA)
	var intX1: int = floori((fltCx + fltReach) / fltA)
	var intZ0: int = floori((fltCz - fltReach) / fltA)
	var intZ1: int = floori((fltCz + fltReach) / fltA)
	for intRz: int in range(intZ0, intZ1 + 1):
		for intRx: int in range(intX0, intX1 + 1):
			var intCount: int = int(CitySettings.rand01([intLayoutSeed, 31, intRx, intRz]) * float(resSettings.intAvenuesMax + 1))
			for intK: int in range(intCount):
				var fltPx: float = (float(intRx) + 0.5 + (CitySettings.rand01([intLayoutSeed, 32, intRx, intRz, intK]) - 0.5) * 0.8) * fltA
				var fltPz: float = (float(intRz) + 0.5 + (CitySettings.rand01([intLayoutSeed, 33, intRx, intRz, intK]) - 0.5) * 0.8) * fltA
				var fltAngle: float = CitySettings.rand01([intLayoutSeed, 34, intRx, intRz, intK]) * PI
				var fltLength: float = lerpf(resSettings.fltAvenueLengthMin, resSettings.fltAvenueLengthMax,
					CitySettings.rand01([intLayoutSeed, 35, intRx, intRz, intK]))
				var fltHx: float = cos(fltAngle) * fltLength * 0.5
				var fltHz: float = sin(fltAngle) * fltLength * 0.5
				arrOut.append([Vector2(fltPx - fltHx - fltOx, fltPz - fltHz - fltOz), Vector2(fltPx + fltHx - fltOx, fltPz + fltHz - fltOz),
					CitySettings.hash_ints([intLayoutSeed, 36, intRx, intRz, intK])])
	return arrOut


## True if the avenue crosses another at a shallow angle (under about 26 degrees, Jyve
## 2026-12-22: two avenues lying over each other made a tangle at a bridge). The one with the
## bigger id is dropped; the answer depends only on the avenue, so every district agrees.
## arrAv is in metres from (fltOx, fltOz).
func _avenue_dropped(arrAv: Array, fltOx: float, fltOz: float) -> bool:
	var intId: int = int(arrAv[2])
	objMutex.lock()
	if dicAvenueDropped.has(intId):
		var bolKnown: bool = dicAvenueDropped[intId]
		objMutex.unlock()
		return bolKnown
	objMutex.unlock()
	var vc2A: Vector2 = arrAv[0]
	var vc2B: Vector2 = arrAv[1]
	var vc2Mid: Vector2 = (vc2A + vc2B) * 0.5
	var fltReach: float = resSettings.fltAvenueLengthMax + maxf(resSettings.fltAvenueRegionSize, 500.0)
	var vc2DirX: Vector2 = (vc2B - vc2A).normalized()
	var bolDrop: bool = _in_way_of_placed(arrAv, fltOx, fltOz)
	for varOther: Variant in _avenue_list(fltOx + vc2Mid.x, fltOz + vc2Mid.y, fltReach, fltOx, fltOz):
		var arrOther: Array = varOther
		if int(arrOther[2]) >= intId:
			continue
		var vc2DirY: Vector2 = ((arrOther[1] as Vector2) - (arrOther[0] as Vector2)).normalized()
		if absf(vc2DirX.dot(vc2DirY)) <= 0.9:
			continue
		if CityGeom.segment_cross(vc2A, vc2B, arrOther[0], arrOther[1]) != null:
			bolDrop = true
			break
	objMutex.lock()
	dicAvenueDropped[intId] = bolDrop
	objMutex.unlock()
	return bolDrop


# ---------------------------------------------------------------- highways and walls

## True if there are highways, giant walls or both.
func has_routes() -> bool:
	return objHighways.enabled() or objWalls.enabled()


## The highways and walls that reach a district (CityHighways.near), the walls first.
func routes_near(vc2iCell: Vector2i, pckPoly: PackedVector2Array, bolPlan: bool = false) -> Dictionary:
	var dicOut: Dictionary = objWalls.near(vc2iCell, pckPoly, bolPlan)
	var dicMore: Dictionary = objHighways.near(vc2iCell, pckPoly, bolPlan)
	(dicOut["routes"] as Array).append_array(dicMore["routes"])
	(dicOut["interchanges"] as Array).append_array(dicMore["interchanges"])
	return dicOut


## The plans of the highways and walls that may come into a box (CityHighways.routes_in).
func routes_in(fltX0: float, fltZ0: float, fltX1: float, fltZ1: float) -> Array[CityHighways.Route]:
	var arrOut: Array[CityHighways.Route] = objWalls.routes_in(fltX0, fltZ0, fltX1, fltZ1)
	arrOut.append_array(objHighways.routes_in(fltX0, fltZ0, fltX1, fltZ1))
	return arrOut


## True if a highway or wall follows the border between two districts.
func on_route(vc2iA: Vector2i, vc2iB: Vector2i) -> bool:
	return (objHighways.enabled() and objHighways.edge_level(vc2iA, vc2iB) != CityHighways.Level.NONE) \
		or (objWalls.enabled() and objWalls.edge_level(vc2iA, vc2iB) != CityHighways.Level.NONE)


# ---------------------------------------------------------------- one cell

## Makes one district's layout. Safe on worker threads. bolFerries: with the ferry's port or dock, if it is there (off for
## CityFerries itself, which looks for the place).
func make_cell(vc2iCell: Vector2i, bolFerries: bool = true) -> CityCellData:
	var objData: CityCellData = CityCellData.new()
	objData.vc2iCell = vc2iCell
	objData.fltOriginX = float(vc2iCell.x) * fltCell
	objData.fltOriginZ = float(vc2iCell.y) * fltCell
	objData.vc2Site = site_local(vc2iCell, vc2iCell)
	var arrVor: Array = voronoi(vc2iCell)
	objData.pckPolygon = arrVor[0]
	objData.arrNeighbours = arrVor[1]
	objData.fltGroundStep = maxf(resSettings.fltGroundStep, 5.0)
	objData.fltWaterLevel = objRegion.resPreset.fltWaterLevel
	objData.fltWaterfrontWidth = resSettings.fltWaterfrontWidth
	objData.fltShoreParkWidth = resSettings.fltShoreParkWidth
	objData.bolDriveOnLeft = resSettings.bolDriveOnLeft
	objData.fltDensity = _best_density(vc2iCell, objData.pckPolygon)
	_make_ground(objData)
	var dicNear: Dictionary = routes_near(vc2iCell, objData.pckPolygon)
	objData.arrRoutes = dicNear["routes"]
	objData.arrInterchanges = dicNear["interchanges"]
	CityWallGates.plan(objData, objWalls)
	objData.bolBuilt = cell_builds(vc2iCell)
	objData.intTerrain = cell_terrain(vc2iCell)
	if not objData.bolBuilt:
		# Nothing built, but a bridge may still cross the water here (M2), and out past the
		# city there may be villages and farms (M3).
		_make_water_bridges(objData)
		_trace_coast(objData)
		CityVillages.plan(objData, objRegion, resSettings.system_seed("villages"), objCountry.objRoads)
		objCountry.plan(objData)
		CityHighwayStreets.clear_rural(objData, objHighways)
		return objData

	var dicPlan: Dictionary = cell_plan(vc2iCell, objData.pckPolygon)
	objData.intSeed = dicPlan["seed"]
	objData.intStyle = dicPlan["style"]
	var resStyle: CityDistrictStyle = dicPlan["res_style"]
	objData.strPoi = dicPlan["poi"]
	objData.intArea = dicPlan["area"]
	objData.colTint = resStyle.colTint
	objData.fltFantasy = resStyle.fltFantasyAmount
	objData.fltGridAngle = dicPlan["angle"]
	objData.bolShore = _near_water(objData)

	var pckInsets: PackedFloat32Array = _make_border_roads(objData)
	for fltInset: float in pckInsets:
		objData.pckBorderWidths.append(fltInset * 2.0)
	var dicAvenues: Dictionary = {}
	var arrDiagonals: Array = _make_diagonals(objData, dicAvenues)
	var dicGrid: Dictionary = dicPlan["grid"]
	dicGrid["lost"] = _lost_streets(vc2iCell, objData.pckPolygon, objData.arrNeighbours, dicGrid)
	_make_streets(objData, resStyle, dicGrid)
	_make_virtual_roads(objData, dicAvenues)
	_finish_near_junctions(objData)
	_make_blocks(objData, resStyle, dicGrid, pckInsets, arrDiagonals)
	_separate_walls(objData)
	_mark_sewer_candidates(objData)
	_cut_roads_at_water(objData, dicAvenues)
	CityHighwayStreets.apply(objData, objHighways)
	objAirports.apply(objData)
	if objData.bolShore:
		objBeach.plan(objData, CityShore.build(objData, objRegion, resSettings.fltShoreStep, maxf(resSettings.fltShoreParkWidth, 0.0)))
		if bolFerries:
			objFerries.apply(objData)
		CityPort.plan(objData, objRegion, resSettings.fltWaterGarages)
		CityAirports.clear_piers(objData)
		CityHighwayStreets.clear_piers(objData, objHighways)
		if objWalls.objSeaWall.enabled():
			objWalls.objSeaWall.clear_piers(objData)
	objSubway.resolve_entrances(objData)
	CityLandmarks.plan(objData, self)
	CityLandmarkAreas.plan(objData, self)
	CityWalledBlocks.plan(objData, self)
	CityCrossings.plan(objData, self)
	CityGarages.plan(objData, self)
	if resSettings.bolSewers:
		CitySewer.plan(objData)
	_widen_gaps(objData, resStyle)
	objData.arrSubwayHoles = objSubway.holes_for(vc2iCell)
	CityShoreWays.plan(objData, self)
	if objData.bolShore and bolFerries:
		objFerries.keep_lanes(objData)
	CityAddresses.assign(objData, self)
	objCommunities.assign(objData, cell_override(vc2iCell))
	CityGarages.add_water_garages(objData)
	CityBusStops.plan(objData, self)
	return objData


## What a district is before anything is laid out in it, from its id, the seed, the region
## and its override only: {seed, style, res_style (the style's values with the override on
## top), poi, area (CityLandmarkAreas.Area or -1), angle (radians), grid}. Neighbours ask it too, to find where this district's
## streets meet their shared border, so it must stay exactly what make_cell uses.
func cell_plan(vc2iCell: Vector2i, pckPoly: PackedVector2Array) -> Dictionary:
	var resOverride: CityCellOverride = cell_override(vc2iCell)
	var intSeed: int = resSettings.cell_seed(vc2iCell)
	if resOverride != null and resOverride.intSeed >= 0:
		intSeed = CitySettings.hash_ints([intLayoutSeed, resOverride.intSeed, vc2iCell.x, vc2iCell.y])
	var intStyle: int = pick_style(vc2iCell, pckPoly)
	var resStyle: CityDistrictStyle = resSettings.style(intStyle)
	var strPoi: String = ""
	if resOverride != null and resOverride.intStyle >= 0:
		intStyle = resOverride.intStyle
		resStyle = resSettings.style(intStyle)
	var intArea: int = CityLandmarkAreas.area_of(self, vc2iCell, intStyle, resOverride)
	if intArea >= 0:
		# An override can ask for one in a district of another style.
		intStyle = CityLandmarkAreas.ARR_STYLE[intArea]
		resStyle = CityLandmarkAreas.adjust(resSettings.style(intStyle), intArea)
	if resOverride != null:
		resStyle = _style_with_override(resStyle, resOverride)
		strPoi = resOverride.strPoi
	var arrSite: Array[float] = site_world(vc2iCell)
	var fltAngle: float = objRegion.neighbourhood_angle(arrSite[0], arrSite[1]) \
		+ deg_to_rad((CitySettings.rand01([intSeed, 4]) - 0.5) * 2.0 * resStyle.fltAngleJitterDegrees)
	if not is_nan(objRegion.area_angle(arrSite[0], arrSite[1])):
		fltAngle = objRegion.area_angle(arrSite[0], arrSite[1]) # Lined up, with no wobble.
	if resOverride != null and resOverride.fltGridAngleDegrees >= 0.0:
		fltAngle = deg_to_rad(resOverride.fltGridAngleDegrees)
	var dicGrid: Dictionary = _grid_for(pckPoly, site_local(vc2iCell, vc2iCell), fltAngle, intSeed, resStyle)
	return {"seed": intSeed, "style": intStyle, "res_style": resStyle, "poi": strPoi, "area": intArea, "angle": fltAngle, "grid": dicGrid}


## True if water is inside the district or within the waterfront width of its outline.
func _near_water(objData: CityCellData) -> bool:
	for intBand: int in objData.pckGroundBands:
		if intBand == CityRegion.Band.WATER:
			return true
	var fltReach: float = resSettings.fltWaterfrontWidth + 10.0
	var intCount: int = objData.pckPolygon.size()
	for intI: int in range(intCount):
		var vc2A: Vector2 = objData.pckPolygon[intI]
		var vc2B: Vector2 = objData.pckPolygon[(intI + 1) % intCount]
		for vc2P: Vector2 in [vc2A, (vc2A + vc2B) * 0.5]:
			var vc2Out: Vector2 = (vc2P - objData.vc2Site).normalized() * fltReach
			if objRegion.is_water(objData.fltOriginX + vc2P.x + vc2Out.x, objData.fltOriginZ + vc2P.y + vc2Out.y):
				return true
	return false


## A district with no city that the coast crosses (some of its ground squares are water and
## some land, or its outline reaches the other kind): its land is traced like a shore
## district's, so a small island or land running on from a built shore district ends at a
## seawall instead of standing over the water as a flat slab of 20 m squares
## (Jyve, 2026-12-19). No park band: there is no city here to keep back from the water.
func _trace_coast(objData: CityCellData) -> void:
	var bolWater: bool = false
	var bolLand: bool = false
	for intBand: int in objData.pckGroundBands:
		if intBand == CityRegion.Band.WATER:
			bolWater = true
		else:
			bolLand = true
	if not bolWater and not bolLand:
		return
	if not (bolWater and bolLand) and not _outline_has(objData, not bolWater):
		objBeach.plan(objData, null) # The land may be next door.
		return
	objBeach.plan(objData, CityShore.build(objData, objRegion, resSettings.fltShoreStep, 0.0))
	objData.bolCoast = true
	for pckPiece: PackedVector2Array in objData.arrLandPieces:
		var vc2C: Vector2 = CityGeom.centroid(pckPiece)
		var vc4S: Vector4 = objRegion.sample_packed(objData.fltOriginX + vc2C.x, objData.fltOriginZ + vc2C.y)
		var intBand: int = int(vc4S.y)
		if vc4S.x > 0.5 or intBand == CityRegion.Band.CITY:
			# No city is built here, so city land is drawn as plains rather than the dark city
			# colour (which read as a stray slab of road). A sliver piece whose middle samples
			# as water is still land: plains too.
			intBand = CityRegion.Band.PLAINS
		objData.pckLandBands.append(intBand)


## True if water (bolWantWater) or land is found anywhere along the district's outline
## (just inside it, every 8 m).
func _outline_has(objData: CityCellData, bolWantWater: bool) -> bool:
	var intCount: int = objData.pckPolygon.size()
	for intI: int in range(intCount):
		var vc2A: Vector2 = objData.pckPolygon[intI]
		var vc2B: Vector2 = objData.pckPolygon[(intI + 1) % intCount]
		var fltLen: float = vc2A.distance_to(vc2B)
		var intSteps: int = maxi(1, ceili(fltLen / 8.0))
		for intK: int in range(intSteps):
			var vc2P: Vector2 = vc2A.lerp(vc2B, float(intK) / float(intSteps))
			vc2P += (objData.vc2Site - vc2P).normalized() * 0.5
			if _wet_local(objData, vc2P) == bolWantWater:
				return true
	return false


## Every building's footprint pulled in by its own small amount (4 to 34 cm, from its lot's
## seed), so no two buildings' walls ever lie in the same plane. Where two walls met or
## overlapped exactly, their window bands fought (z-fighting) and flickered
## (Jyve, 2026-12-19); now one is always a little behind the other.
func _separate_walls(objData: CityCellData) -> void:
	for objBlock: CityCellData.Block in objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			# A house stands back in its yard (CityHomes), so yards meet.
			if objLot.fltHeight <= 0.0 or objLot.intType == CityCellData.LotType.HOUSE:
				continue
			var fltRoll: float = CitySettings.rand01([objData.intSeed, objBlock.vc2iBlock.x, objBlock.vc2iBlock.y, objBlock.intPiece, objLot.intIndex, 91])
			var pckIn: PackedVector2Array = CityGeom.inset_convex(objLot.pckPolygon, FLT_WALL_LEAST + FLT_WALL_SPREAD * fltRoll)
			if pckIn.size() >= 3:
				objLot.pckPolygon = pckIn
			if objLot.pckRoom.size() >= 3:
				objLot.pckRoom = CityGeom.inset_convex(objLot.pckRoom, FLT_WALL_LEAST + FLT_WALL_SPREAD * fltRoll)


## Cuts the buildings back to leave their style's gap between them (CityDistrictStyle.fltBuildingGap).
## Called once the landmarks, garages, crossings and drains have their places, so a wider gap never
## moves any of those. A corner that would nearly vanish stays as it is.
func _widen_gaps(objData: CityCellData, resStyle: CityDistrictStyle) -> void:
	if resStyle.fltBuildingGap <= FLT_GAP_THIN:
		return
	for objBlock: CityCellData.Block in objData.arrBlocks:
		var arrPlaced: Array[PackedVector2Array] = []
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.fltHeight > 0.0 and (objLot.intLandmark >= 0 or objLot.intWalled >= 0):
				arrPlaced.append(objLot.pckPolygon)
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.pckRoom.size() < 3 or (objLot.fltHeight <= 0.0 and objLot.intType != CityCellData.LotType.CONTAINERS):
				continue
			var pckCut: PackedVector2Array = CityGeom.clip_convex(objLot.pckPolygon, objLot.pckRoom)
			if pckCut.size() >= 3 and CityGeom.area(pckCut) > CityGeom.area(objLot.pckPolygon) * 0.4:
				objLot.pckPolygon = pckCut
			for pckSite: PackedVector2Array in arrPlaced:
				CityLandmarks._trim(objLot, pckSite, resStyle.fltBuildingGap)


## A copy of the style with a cell override's values on top.
static func _style_with_override(resStyle: CityDistrictStyle, resOverride: CityCellOverride) -> CityDistrictStyle:
	var resOut: CityDistrictStyle = resStyle.duplicate() as CityDistrictStyle
	if resOverride.fltBlockSize > 0.0:
		var fltRatio: float = resOut.block_size_v() / maxf(resOut.fltBlockSize, 1.0)
		resOut.fltBlockSize = resOverride.fltBlockSize
		resOut.fltBlockSizeV = resOverride.fltBlockSize * fltRatio
	if resOverride.fltHeightMin >= 0.0:
		resOut.fltHeightMin = resOverride.fltHeightMin
	if resOverride.fltHeightMax >= 0.0:
		resOut.fltHeightMax = resOverride.fltHeightMax
	if resOverride.fltSkyscraperChance >= 0.0:
		resOut.fltSkyscraperChance = resOverride.fltSkyscraperChance
	if resOverride.fltAlleyChance >= 0.0:
		resOut.fltAlleyChance = resOverride.fltAlleyChance
	return resOut


## The ground's squares: a world-aligned grid, every square the district's outline touches
## (each is clipped to the outline when drawn, so neighbouring cells tile exactly whether
## they draw squares or, built, their own outline), marked land band or water by its centre.
func _make_ground(objData: CityCellData) -> void:
	var fltStep: float = objData.fltGroundStep
	var bolCity: bool = cell_builds(objData.vc2iCell)
	var rctBox: Rect2 = Rect2(objData.pckPolygon[0], Vector2.ZERO)
	for vc2P: Vector2 in objData.pckPolygon:
		rctBox = rctBox.expand(vc2P)
	var intX0: int = floori((objData.fltOriginX + rctBox.position.x) / fltStep)
	var intX1: int = floori((objData.fltOriginX + rctBox.end.x) / fltStep)
	var intZ0: int = floori((objData.fltOriginZ + rctBox.position.y) / fltStep)
	var intZ1: int = floori((objData.fltOriginZ + rctBox.end.y) / fltStep)
	for intZ: int in range(intZ0, intZ1 + 1):
		for intX: int in range(intX0, intX1 + 1):
			var fltWx: float = (float(intX) + 0.5) * fltStep
			var fltWz: float = (float(intZ) + 0.5) * fltStep
			var vc2Local: Vector2 = Vector2(fltWx - objData.fltOriginX, fltWz - objData.fltOriginZ)
			# Every square the outline touches (the mesher clips it to the outline), so this
			# cell's ground meets a built neighbour's exactly, with no sawtooth gaps.
			if not CityGeom.contains_convex(objData.pckPolygon, vc2Local):
				var fltH: float = fltStep * 0.5
				var pckSquare: PackedVector2Array = PackedVector2Array([vc2Local + Vector2(-fltH, -fltH), vc2Local + Vector2(fltH, -fltH),
					vc2Local + Vector2(fltH, fltH), vc2Local + Vector2(-fltH, fltH)])
				if CityGeom.clip_convex(pckSquare, objData.pckPolygon).size() < 3:
					continue
			var vc4S: Vector4 = objRegion.sample_packed(fltWx, fltWz)
			var intBand: int = int(vc4S.y)
			if vc4S.x > 0.5:
				intBand = CityRegion.Band.WATER
			elif intBand == CityRegion.Band.CITY and (vc4S.w < fltMinDensity or not bolCity):
				intBand = CityRegion.Band.PLAINS
			objData.pckGroundCentres.append(vc2Local)
			objData.pckGroundBands.append(intBand)


## The district's border roads (the ones this cell draws), border junctions, and how far
## each outline edge is inset for the blocks (half the road there).
func _make_border_roads(objData: CityCellData) -> PackedFloat32Array:
	# Roundabouts first, so whatever is very close to one becomes part of it.
	for objRing: Ring in rings_near(objData.vc2iCell, objData.pckPolygon):
		_add_junction_to(objData.arrJunctions if objRing.vc2iOwner == objData.vc2iCell else objData.arrNearJunctions,
			objRing.vc2At, CityCellData.JunctionType.ROUNDABOUT, objRing.fltRadius, objRing.intArms)
	var pckInsets: PackedFloat32Array = PackedFloat32Array()
	var intCount: int = objData.pckPolygon.size()
	var vc2iCell: Vector2i = objData.vc2iCell
	for intI: int in range(intCount):
		var vc2iOther: Vector2i = objData.arrNeighbours[intI]
		var bolArterial: bool = edge_is_arterial(vc2iCell, vc2iOther)
		var fltWidth: float = resSettings.fltArterialWidth if bolArterial else resSettings.fltBorderStreetWidth
		pckInsets.append(fltWidth * 0.5)
		var bolOtherBuilt: bool = cell_builds(vc2iOther)
		if bolOtherBuilt and _less(vc2iOther, vc2iCell):
			continue # The other cell draws it.
		var objRoad: CityCellData.Road = CityCellData.Road.new()
		objRoad.vc2A = objData.pckPolygon[intI]
		objRoad.vc2B = objData.pckPolygon[(intI + 1) % intCount]
		objRoad.intClass = CityCellData.RoadClass.ARTERIAL if bolArterial else CityCellData.RoadClass.STREET
		objRoad.fltWidth = fltWidth
		objRoad.intLanes = 2 if bolArterial else 1
		objRoad.intRoadId = _edge_id(vc2iCell, vc2iOther)
		objRoad.strName = CityNames.road_name(objRoad.intRoadId, objRoad.intClass)
		objRoad.intBorderEdge = intI
		objRoad.bolOuterHalf = not bolOtherBuilt
		objData.arrRoads.append(objRoad)
	# Corners: where three districts meet. The lowest built cell of the three records it;
	# the others still know what it is (it decides from the three ids alone).
	for intI: int in range(intCount):
		var vc2iP: Vector2i = objData.arrNeighbours[(intI + intCount - 1) % intCount]
		var vc2iQ: Vector2i = objData.arrNeighbours[intI]
		var bolOwn: bool = _corner_owner(vc2iCell, vc2iP, vc2iQ) == vc2iCell
		_add_meeting(objData, bolOwn, objData.pckPolygon[intI], corner_junction(vc2iCell, vc2iP, vc2iQ), 3)
	return pckInsets


## The diagonal avenues' pieces inside this district, plus their junctions: lights where they
## cross an arterial, roundabouts where two cross or one ends. Returns the pieces as
## [start, end, width] for cutting the blocks; dicAvenues is filled with every nearby
## avenue's whole line (id -> [start, end]) for the bridges. Junctions this cell doesn't
## record but that reach it (on borders the neighbour draws, or roundabouts just outside)
## go in its near junctions.
func _make_diagonals(objData: CityCellData, dicAvenues: Dictionary) -> Array:
	var arrPieces: Array = []
	var arrFull: Array = avenues_near(objData.vc2iCell)
	var pckPoly: PackedVector2Array = objData.pckPolygon
	var intCount: int = pckPoly.size()
	var fltWidth: float = resSettings.fltDiagonalWidth
	var fltReach: float = _ring_reach()
	for intAv: int in range(arrFull.size()):
		var arrAvenue: Array = arrFull[intAv]
		var vc2A: Vector2 = arrAvenue[0]
		var vc2B: Vector2 = arrAvenue[1]
		var intAvenueId: int = int(arrAvenue[2])
		dicAvenues[intAvenueId] = [vc2A, vc2B]
		# Ends inside this district, or close to it.
		for vc2End: Vector2 in [vc2A, vc2B]:
			var bolEndInside: bool = CityGeom.contains_convex(pckPoly, vc2End)
			if bolEndInside or CityGeom.closest_on_boundary(pckPoly, vc2End).distance_to(vc2End) < fltReach:
				_add_meeting(objData, bolEndInside, vc2End, _avenue_end(), 3)
		var pckPiece: PackedVector2Array = CityGeom.clip_segment_convex(vc2A, vc2B, pckPoly)
		if pckPiece.size() < 2 or pckPiece[0].distance_to(pckPiece[1]) < 1.0:
			continue
		var objRoad: CityCellData.Road = CityCellData.Road.new()
		objRoad.vc2A = pckPiece[0]
		objRoad.vc2B = pckPiece[1]
		objRoad.intClass = CityCellData.RoadClass.DIAGONAL
		objRoad.fltWidth = fltWidth
		objRoad.intLanes = 2
		objRoad.intRoadId = intAvenueId
		objRoad.strName = CityNames.road_name(objRoad.intRoadId, objRoad.intClass)
		objData.arrRoads.append(objRoad)
		arrPieces.append([pckPiece[0], pckPiece[1], fltWidth])
		# Crossing the border roads: recorded where this cell draws the border road.
		for intI: int in range(intCount):
			var vc2iOther: Vector2i = objData.arrNeighbours[intI]
			var varCross: Variant = CityGeom.segment_cross(vc2A, vc2B, pckPoly[intI], pckPoly[(intI + 1) % intCount])
			if varCross == null:
				continue
			var vc2Type: Vector2 = avenue_crossing(intAvenueId, objData.vc2iCell, vc2iOther)
			_add_meeting(objData, not (cell_builds(vc2iOther) and _less(vc2iOther, objData.vc2iCell)), varCross, vc2Type, 4)
	# Two diagonals crossing inside this district (or close enough for the ring to reach).
	for intI: int in range(arrFull.size()):
		for intJ: int in range(intI + 1, arrFull.size()):
			var arrP: Array = arrFull[intI]
			var arrQ: Array = arrFull[intJ]
			var varCross: Variant = CityGeom.segment_cross(arrP[0], arrP[1], arrQ[0], arrQ[1])
			if varCross == null:
				continue
			var bolInside: bool = CityGeom.contains_convex(pckPoly, varCross)
			if not bolInside and CityGeom.closest_on_boundary(pckPoly, varCross).distance_to(varCross) > fltReach:
				continue
			_add_meeting(objData, bolInside, varCross, _avenues_meet(arrP, arrQ), 4)
	return arrPieces


## Adds what big roads make where they meet (vc2Type: JunctionType, radius), to this district's own
## junctions or its near ones. The roundabouts are in already (rings_near): whatever meets on one is
## part of it, and one that gave way to another further off becomes lights.
func _add_meeting(objData: CityCellData, bolOwn: bool, vc2At: Vector2, vc2Type: Vector2, intArms: int) -> void:
	if _on_ring(objData.arrJunctions, vc2At) or _on_ring(objData.arrNearJunctions, vc2At):
		return
	var intType: int = int(vc2Type.x)
	if intType == CityCellData.JunctionType.ROUNDABOUT:
		intType = CityCellData.JunctionType.LIGHTS
	_add_junction_to(objData.arrJunctions if bolOwn else objData.arrNearJunctions, vc2At, intType, 0.0, intArms)


func _add_junction(objData: CityCellData, vc2At: Vector2, intType: int, fltRadius: float, intArms: int) -> void:
	_add_junction_to(objData.arrJunctions, vc2At, intType, fltRadius, intArms)


## Adds a junction to a list, merged with one already very close (junction merge): the
## bigger kind wins.
static func _add_junction_to(arrList: Array[CityCellData.Junction], vc2At: Vector2, intType: int, fltRadius: float, intArms: int) -> void:
	for objOld: CityCellData.Junction in arrList:
		if objOld.vc2Position.distance_to(vc2At) < FLT_MERGE:
			if intType > objOld.intType:
				objOld.intType = intType
				objOld.fltRadius = maxf(objOld.fltRadius, fltRadius)
			objOld.intArms = maxi(objOld.intArms, intArms)
			return
	var objJunction: CityCellData.Junction = CityCellData.Junction.new()
	objJunction.vc2Position = vc2At
	objJunction.intType = intType
	objJunction.fltRadius = fltRadius
	objJunction.intArms = intArms
	arrList.append(objJunction)


## The district's street grid: its axes and the street positions along each (index -> metres
## from the site). Gothic grids vary each street's spacing.
func _grid_for(pckPoly: PackedVector2Array, vc2Site: Vector2, fltAngle: float, intSeed: int, resStyle: CityDistrictStyle) -> Dictionary:
	var vc2U: Vector2 = Vector2(cos(fltAngle), sin(fltAngle))
	var vc2V: Vector2 = Vector2(-vc2U.y, vc2U.x)
	var fltUMin: float = INF
	var fltUMax: float = -INF
	var fltVMin: float = INF
	var fltVMax: float = -INF
	for vc2P: Vector2 in pckPoly:
		var vc2D: Vector2 = vc2P - vc2Site
		fltUMin = minf(fltUMin, vc2D.dot(vc2U))
		fltUMax = maxf(fltUMax, vc2D.dot(vc2U))
		fltVMin = minf(fltVMin, vc2D.dot(vc2V))
		fltVMax = maxf(fltVMax, vc2D.dot(vc2V))
	return {"u": vc2U, "v": vc2V, "origin": vc2Site, "street": resStyle.fltStreetWidth,
		"u_lines": _grid_lines(intSeed, 61, fltUMin, fltUMax, resStyle.fltBlockSize, resStyle.fltBlockJitter),
		"v_lines": _grid_lines(intSeed, 62, fltVMin, fltVMax, resStyle.block_size_v(), resStyle.fltBlockJitter)}


## Street positions covering fltMin to fltMax: index -> metres. Each street sits at
## (index + offset) * size, moved by up to jitter * size / 2.
static func _grid_lines(intSeed: int, intSalt: int, fltMin: float, fltMax: float, fltSize: float, fltJitter: float) -> Dictionary:
	var dicOut: Dictionary = {}
	var fltS: float = maxf(fltSize, 15.0)
	var fltOffset: float = CitySettings.rand01([intSeed, intSalt])
	var intK0: int = floori(fltMin / fltS - fltOffset) - 1
	var intK1: int = ceili(fltMax / fltS - fltOffset) + 1
	for intK: int in range(intK0, intK1 + 1):
		var fltJ: float = (CitySettings.rand01([intSeed, intSalt, intK]) - 0.5) * fltJitter * fltS
		dicOut[intK] = (float(intK) + fltOffset) * fltS + fltJ
	return dicOut


static func _grid_point(dicGrid: Dictionary, fltU: float, fltV: float) -> Vector2:
	var vc2O: Vector2 = dicGrid["origin"]
	var vc2U: Vector2 = dicGrid["u"]
	var vc2V: Vector2 = dicGrid["v"]
	return vc2O + vc2U * fltU + vc2V * fltV


## The district's own streets: each grid line inside the district, ending at the border roads
## (T junctions: give way, or lights onto an arterial), and the crossings between them.
func _make_streets(objData: CityCellData, resStyle: CityDistrictStyle, dicGrid: Dictionary) -> void:
	var pckPoly: PackedVector2Array = objData.pckPolygon
	var dicU: Dictionary = dicGrid["u_lines"]
	var dicV: Dictionary = dicGrid["v_lines"]
	for dicLine: Dictionary in _street_lines(objData.vc2iCell, objData.intSeed, pckPoly, objData.arrNeighbours, dicGrid):
		var objRoad: CityCellData.Road = CityCellData.Road.new()
		objRoad.vc2A = dicLine["a"]
		objRoad.vc2B = dicLine["b"]
		objRoad.intClass = CityCellData.RoadClass.STREET
		objRoad.fltWidth = resStyle.fltStreetWidth
		objRoad.intLanes = 1
		objRoad.intRoadId = CitySettings.hash_ints([objData.intSeed, 63, int(dicLine["axis"]), int(dicLine["k"])])
		objRoad.strName = CityNames.road_name(objRoad.intRoadId, objRoad.intClass)
		objData.arrRoads.append(objRoad)
		var arrTypes: Array = dicLine["types"]
		if int(arrTypes[0]) >= 0:
			_add_junction(objData, objRoad.vc2A, int(arrTypes[0]), 0.0, 3)
		if int(arrTypes[1]) >= 0:
			_add_junction(objData, objRoad.vc2B, int(arrTypes[1]), 0.0, 3)
	# Street crossings inside the district.
	var pckInner: PackedVector2Array = CityGeom.inset_convex(pckPoly, 8.0)
	var intCross: int = CityCellData.JunctionType.ALL_WAY_STOP if objData.intStyle == CityDistrictStyle.Style.EIXAMPLE else CityCellData.JunctionType.GIVE_WAY
	var dicLost: Dictionary = dicGrid["lost"]
	for varKu: Variant in dicU:
		for varKv: Variant in dicV:
			var intArms: int = _arms_left(dicLost, int(varKu), int(varKv))
			if intArms < 3:
				continue # A bend, a road straight on, or nothing.
			var vc2At: Vector2 = _grid_point(dicGrid, dicU[varKu], dicV[varKv])
			if CityGeom.contains_convex(pckInner, vc2At):
				var objJunction: CityCellData.Junction = CityCellData.Junction.new()
				objJunction.vc2Position = vc2At
				objJunction.intType = intCross
				objJunction.intArms = intArms
				objData.arrJunctions.append(objJunction)


## A district's grid streets clipped to its outline: a list of {a, b, axis, k, types (the
## junction at each end), edges (the outline edge each end is on)}. A street with stretches left out
## (dicGrid's "lost", _lost_streets) comes in pieces; where one ends at a cross street its type and edge are -1.
## From the district's own values only, so a neighbour can ask it about this district too.
func _street_lines(vc2iCell: Vector2i, intSeed: int, pckPoly: PackedVector2Array, arrNeighbours: Array[Vector2i], dicGrid: Dictionary) -> Array[Dictionary]:
	var arrOut: Array[Dictionary] = []
	var dicU: Dictionary = dicGrid["u_lines"]
	var dicV: Dictionary = dicGrid["v_lines"]
	for intAxis: int in range(2):
		var dicLines: Dictionary = dicU if intAxis == 0 else dicV
		var vc2Dir: Vector2 = dicGrid["v"] if intAxis == 0 else dicGrid["u"]
		for varK: Variant in dicLines:
			var fltPos: float = dicLines[varK]
			var vc2P0: Vector2 = _grid_point(dicGrid, fltPos, 0.0) if intAxis == 0 else _grid_point(dicGrid, 0.0, fltPos)
			var pckSeg: PackedVector2Array = CityGeom.clip_line_convex(vc2P0, vc2Dir, pckPoly)
			if pckSeg.size() < 2 or pckSeg[0].distance_to(pckSeg[1]) < FLT_STREET_LEAST:
				continue
			var fltFrom: float = (pckSeg[0] - vc2P0).dot(vc2Dir)
			var fltTo: float = (pckSeg[1] - vc2P0).dot(vc2Dir)
			for vc2Piece: Vector2 in _pieces_left(dicGrid, intAxis, int(varK), fltFrom, fltTo):
				var arrEnds: Array[Vector2] = [pckSeg[0] if vc2Piece.x <= fltFrom else vc2P0 + vc2Dir * vc2Piece.x,
					pckSeg[1] if vc2Piece.y >= fltTo else vc2P0 + vc2Dir * vc2Piece.y]
				var arrTypes: Array[int] = [-1, -1]
				var arrEdges: Array[int] = [-1, -1]
				for intEnd: int in range(2):
					if (vc2Piece.x > fltFrom) if intEnd == 0 else (vc2Piece.y < fltTo):
						continue
					var intEdge: int = _nearest_edge(pckPoly, arrEnds[intEnd])
					var intType: int = CityCellData.JunctionType.GIVE_WAY
					if edge_is_arterial(vc2iCell, arrNeighbours[intEdge]) \
							and CitySettings.rand01([intSeed, 64, intAxis, int(varK), intEnd]) < resSettings.fltStreetLightsChance:
						intType = CityCellData.JunctionType.LIGHTS
					arrTypes[intEnd] = intType
					arrEdges[intEnd] = intEdge
				arrOut.append({"a": arrEnds[0], "b": arrEnds[1], "axis": intAxis, "k": int(varK), "types": arrTypes, "edges": arrEdges})
	return arrOut


## What is left of one grid street between fltFrom and fltTo (metres along it from the grid's axis):
## Vector2(from, to) for each piece.
static func _pieces_left(dicGrid: Dictionary, intAxis: int, intLine: int, fltFrom: float, fltTo: float) -> Array[Vector2]:
	var dicLost: Dictionary = dicGrid["lost"]
	var dicAcross: Dictionary = dicGrid["v_lines"] if intAxis == 0 else dicGrid["u_lines"]
	var arrOut: Array[Vector2] = []
	var fltStart: float = fltFrom
	var bolOpen: bool = true
	for varK: Variant in dicAcross: # In order along the street.
		var fltAt: float = dicAcross[varK]
		if fltAt >= fltTo:
			break
		var bolLost: bool = dicLost.has(Vector3i(intAxis, intLine, int(varK)))
		if bolLost and bolOpen and fltAt > fltFrom:
			arrOut.append(Vector2(fltStart, fltAt))
		elif not bolLost and not bolOpen:
			fltStart = fltAt
		bolOpen = not bolLost
	if bolOpen:
		arrOut.append(Vector2(fltStart, fltTo))
	return arrOut


## The stretches of a district's grid streets, each from one cross street to the next, that would lie along on a
## bigger road (an avenue, or the road round the district), and so are left out: their cars would drive against
## that road's (Jyve, 2026-12-29). Vector3i(axis, line, the cross line the stretch starts from) -> which side of it
## that road is on, 1 or -1: the block on the other side takes over the street's strip (_make_blocks).
## Also what that leaves of a street that is too short, or leads nowhere. From the district's own values only.
func _lost_streets(vc2iCell: Vector2i, pckPoly: PackedVector2Array, arrNeighbours: Array[Vector2i], dicGrid: Dictionary) -> Dictionary:
	var dicLost: Dictionary = {}
	# The bigger roads: [start, end, half the width].
	var arrBig: Array[Array] = []
	for arrAvenue: Array in avenues_near(vc2iCell):
		arrBig.append([arrAvenue[0], arrAvenue[1], resSettings.fltDiagonalWidth * 0.5])
	for intI: int in range(pckPoly.size()):
		arrBig.append([pckPoly[intI], pckPoly[(intI + 1) % pckPoly.size()],
			(resSettings.fltArterialWidth if edge_is_arterial(vc2iCell, arrNeighbours[intI]) else resSettings.fltBorderStreetWidth) * 0.5])
	# Every stretch there is: its key -> its length inside the district.
	var dicThere: Dictionary = {}
	for intAxis: int in range(2):
		var dicLines: Dictionary = dicGrid["u_lines"] if intAxis == 0 else dicGrid["v_lines"]
		var dicAcross: Dictionary = dicGrid["v_lines"] if intAxis == 0 else dicGrid["u_lines"]
		var vc2Dir: Vector2 = dicGrid["v"] if intAxis == 0 else dicGrid["u"]
		var vc2Side: Vector2 = dicGrid["u"] if intAxis == 0 else dicGrid["v"]
		for varLine: Variant in dicLines:
			var vc2P0: Vector2 = _grid_point(dicGrid, dicLines[varLine], 0.0) if intAxis == 0 else _grid_point(dicGrid, 0.0, dicLines[varLine])
			var pckSeg: PackedVector2Array = CityGeom.clip_line_convex(vc2P0, vc2Dir, pckPoly)
			if pckSeg.size() < 2 or pckSeg[0].distance_to(pckSeg[1]) < FLT_STREET_LEAST:
				continue
			var fltFrom: float = (pckSeg[0] - vc2P0).dot(vc2Dir)
			var fltTo: float = (pckSeg[1] - vc2P0).dot(vc2Dir)
			for varK: Variant in dicAcross:
				if not dicAcross.has(int(varK) + 1):
					continue
				var fltA: float = maxf(dicAcross[varK], fltFrom)
				var fltB: float = minf(dicAcross[int(varK) + 1], fltTo)
				if fltB <= fltA:
					continue
				var vc3iKey: Vector3i = Vector3i(intAxis, int(varLine), int(varK))
				dicThere[vc3iKey] = fltB - fltA
				for arrRoad: Array in arrBig:
					var vc2On: Vector2 = _lies_along(vc2P0, vc2Dir, fltA, fltB, arrRoad, float(dicGrid["street"]) * 0.5)
					var bolAlong: bool = absf(vc2Dir.dot(((arrRoad[1] as Vector2) - (arrRoad[0] as Vector2)).normalized())) >= FLT_ALONG
					if vc2On.y - vc2On.x > (FLT_ALONG_LEAST if bolAlong else maxf((fltB - fltA) * FLT_SLANTS_SHARE, FLT_ALONG_LEAST)):
						var vc2Mid: Vector2 = vc2P0 + vc2Dir * (vc2On.x + vc2On.y) * 0.5
						var vc2Big: Vector2 = CityGeom.closest_on_segment(vc2Mid, arrRoad[0], arrRoad[1])
						dicLost[vc3iKey] = 1 if (vc2Big - vc2Mid).dot(vc2Side) > 0.0 else -1
						break
	if dicLost.is_empty():
		return dicLost
	# Then whatever that leaves too short, or ending where no other street is, until all is well.
	var bolMore: bool = true
	while bolMore:
		bolMore = false
		for vc3iKey: Vector3i in dicThere:
			if not dicLost.has(vc3iKey) and _leads_nowhere(dicThere, dicLost, vc3iKey):
				dicLost[vc3iKey] = 1
				bolMore = true
	return dicLost


## The part of a line from vc2P0 along vc2Dir, between fltA and fltB metres, where a street with this half width
## lies on a road ([start, end, half width]) that runs much the same way: Vector2(from, to), or no length.
static func _lies_along(vc2P0: Vector2, vc2Dir: Vector2, fltA: float, fltB: float, arrRoad: Array, fltHalf: float) -> Vector2:
	var vc2C: Vector2 = arrRoad[0]
	var fltLong: float = vc2C.distance_to(arrRoad[1])
	if fltLong < 1.0:
		return Vector2.ZERO
	var vc2Road: Vector2 = ((arrRoad[1] as Vector2) - vc2C) / fltLong
	var fltAlike: float = vc2Dir.dot(vc2Road)
	if absf(fltAlike) < FLT_SLANTS:
		return Vector2.ZERO
	# Where it is beside the road's length, then where it is near enough to its middle.
	var fltAt: float = (vc2P0 - vc2C).dot(vc2Road)
	var fltS: float = (0.0 - fltAt) / fltAlike
	var fltE: float = (fltLong - fltAt) / fltAlike
	var fltFrom: float = maxf(fltA, minf(fltS, fltE))
	var fltTo: float = minf(fltB, maxf(fltS, fltE))
	var fltReach: float = float(arrRoad[2]) + fltHalf
	var fltOff: float = vc2Road.cross(vc2P0 - vc2C)
	var fltRate: float = vc2Road.cross(vc2Dir)
	if absf(fltRate) < 0.0001:
		return Vector2(fltFrom, fltTo) if absf(fltOff) < fltReach and fltTo > fltFrom else Vector2.ZERO
	fltS = (-fltReach - fltOff) / fltRate
	fltE = (fltReach - fltOff) / fltRate
	fltFrom = maxf(fltFrom, minf(fltS, fltE))
	fltTo = minf(fltTo, maxf(fltS, fltE))
	return Vector2(fltFrom, fltTo) if fltTo > fltFrom else Vector2.ZERO


## Whether a stretch of street, next to one that is left out, ends at a crossing with nothing else at it, or is too
## short to be a street of its own.
static func _leads_nowhere(dicThere: Dictionary, dicLost: Dictionary, vc3iKey: Vector3i) -> bool:
	var bolCut: bool = false
	var fltLeft: float = dicThere[vc3iKey]
	for intWay: int in [-1, 1]:
		var vc3iNext: Vector3i = vc3iKey + Vector3i(0, 0, intWay)
		if not dicThere.has(vc3iNext):
			continue
		if dicLost.has(vc3iNext):
			bolCut = true
			# The two stretches of the cross street at that end.
			var intCross: int = vc3iKey.z + (1 if intWay > 0 else 0)
			var vc3iOver: Vector3i = Vector3i(1 - vc3iKey.x, intCross, vc3iKey.y)
			var vc3iUnder: Vector3i = vc3iOver - Vector3i(0, 0, 1)
			if not (dicThere.has(vc3iOver) and not dicLost.has(vc3iOver)) and not (dicThere.has(vc3iUnder) and not dicLost.has(vc3iUnder)):
				return true
		else:
			fltLeft += float(dicThere[vc3iNext])
	return bolCut and fltLeft < FLT_STREET_LEAST


## How many streets are left at the crossing of two grid lines, 0 to 4.
static func _arms_left(dicLost: Dictionary, intKu: int, intKv: int) -> int:
	return 4 - int(dicLost.has(Vector3i(0, intKu, intKv))) - int(dicLost.has(Vector3i(0, intKu, intKv - 1))) \
		- int(dicLost.has(Vector3i(1, intKv, intKu))) - int(dicLost.has(Vector3i(1, intKv, intKu - 1)))


## The roads this cell doesn't draw that meet the ones it does (for markings and stop lines):
## each border road the neighbour draws, and on each border this cell draws, the stubs of the
## neighbour's streets that end on it (with their T junctions added to the near junctions).
func _make_virtual_roads(objData: CityCellData, dicAvenues: Dictionary) -> void:
	# Every nearby diagonal avenue's whole line, so a border road drawn here knows of an avenue
	# running alongside it in the next district.
	for varId: Variant in dicAvenues:
		var arrLine: Array = dicAvenues[varId]
		var objAvenue: CityCellData.Road = CityCellData.Road.new()
		objAvenue.vc2A = arrLine[0]
		objAvenue.vc2B = arrLine[1]
		objAvenue.intClass = CityCellData.RoadClass.DIAGONAL
		objAvenue.fltWidth = resSettings.fltDiagonalWidth
		objAvenue.intLanes = 2
		objAvenue.intRoadId = int(varId)
		objData.arrVirtualRoads.append(objAvenue)
	var pckPoly: PackedVector2Array = objData.pckPolygon
	var intCount: int = pckPoly.size()
	for intI: int in range(intCount):
		var vc2iOther: Vector2i = objData.arrNeighbours[intI]
		if not cell_builds(vc2iOther):
			continue
		var bolArterial: bool = edge_is_arterial(objData.vc2iCell, vc2iOther)
		if _less(vc2iOther, objData.vc2iCell):
			var objBorder: CityCellData.Road = CityCellData.Road.new()
			objBorder.vc2A = pckPoly[intI]
			objBorder.vc2B = pckPoly[(intI + 1) % intCount]
			objBorder.intClass = CityCellData.RoadClass.ARTERIAL if bolArterial else CityCellData.RoadClass.STREET
			objBorder.fltWidth = objData.pckBorderWidths[intI]
			objBorder.intLanes = 2 if bolArterial else 1
			objBorder.intBorderEdge = intI
			objBorder.intRoadId = _edge_id(objData.vc2iCell, vc2iOther)
			objBorder.strName = CityNames.road_name(objBorder.intRoadId, objBorder.intClass)
			objData.arrVirtualRoads.append(objBorder)
			continue
		# This cell draws this border: where do the neighbour's streets meet it?
		for objStub: CityCellData.Road in border_stubs(objData, vc2iOther, objData.arrNearJunctions):
			objData.arrVirtualRoads.append(objStub)


## The ends of a neighbour's streets on the border with it, as short roads. Their junctions go into arrJunctions.
func border_stubs(objData: CityCellData, vc2iOther: Vector2i, arrJunctions: Array[CityCellData.Junction]) -> Array[CityCellData.Road]:
	var arrOut: Array[CityCellData.Road] = []
	var arrVor: Array = voronoi(vc2iOther)
	var pckOther: PackedVector2Array = arrVor[0]
	var arrOtherNeighbours: Array[Vector2i] = []
	arrOtherNeighbours.assign(arrVor[1])
	var dicPlan: Dictionary = cell_plan(vc2iOther, pckOther)
	var resStyle: CityDistrictStyle = dicPlan["res_style"]
	var vc2Shift: Vector2 = Vector2(vc2iOther - objData.vc2iCell) * fltCell
	dicPlan["grid"]["lost"] = _lost_streets(vc2iOther, pckOther, arrOtherNeighbours, dicPlan["grid"])
	for dicLine: Dictionary in _street_lines(vc2iOther, int(dicPlan["seed"]), pckOther, arrOtherNeighbours, dicPlan["grid"]):
		var arrEdges: Array = dicLine["edges"]
		var arrTypes: Array = dicLine["types"]
		for intEnd: int in range(2):
			if int(arrEdges[intEnd]) < 0 or arrOtherNeighbours[int(arrEdges[intEnd])] != objData.vc2iCell:
				continue
			var vc2End: Vector2 = (dicLine["a"] if intEnd == 0 else dicLine["b"]) + vc2Shift
			var vc2Far: Vector2 = (dicLine["b"] if intEnd == 0 else dicLine["a"]) + vc2Shift
			var vc2In: Vector2 = (vc2Far - vc2End).normalized()
			var objStub: CityCellData.Road = CityCellData.Road.new()
			objStub.vc2A = vc2End + vc2In * 8.0
			objStub.vc2B = vc2End - vc2In * 1.0
			objStub.intClass = CityCellData.RoadClass.STREET
			objStub.fltWidth = resStyle.fltStreetWidth
			objStub.intRoadId = CitySettings.hash_ints([int(dicPlan["seed"]), 63, int(dicLine["axis"]), int(dicLine["k"])])
			arrOut.append(objStub)
			_add_junction_to(arrJunctions, vc2End, int(arrTypes[intEnd]), 0.0, 3)
	return arrOut


## The near junctions: everything this cell records, plus what its neighbours record that
## reaches it (already gathered).
func _finish_near_junctions(objData: CityCellData) -> void:
	var arrExtra: Array[CityCellData.Junction] = objData.arrNearJunctions
	objData.arrNearJunctions = []
	# Roundabouts first: whatever else is on one is part of it, and gets no lights of its own.
	for arrList: Array[CityCellData.Junction] in [objData.arrJunctions, arrExtra]:
		for objJunction: CityCellData.Junction in arrList:
			if objJunction.fltRadius > 0.0:
				objData.arrNearJunctions.append(objJunction)
	var arrRings: Array[CityCellData.Junction] = objData.arrNearJunctions.duplicate()
	for objJunction: CityCellData.Junction in objData.arrJunctions:
		if objJunction.fltRadius <= 0.0 and not _on_ring(arrRings, objJunction.vc2Position):
			objData.arrNearJunctions.append(objJunction)
	for objJunction: CityCellData.Junction in arrExtra:
		if objJunction.fltRadius <= 0.0 and not _on_ring(arrRings, objJunction.vc2Position):
			_add_junction_to(objData.arrNearJunctions, objJunction.vc2Position, objJunction.intType, 0.0, objJunction.intArms)


## True if a spot is on one of the roundabouts in a list of junctions, or right by its edge.
static func _on_ring(arrList: Array[CityCellData.Junction], vc2At: Vector2) -> bool:
	for objJunction: CityCellData.Junction in arrList:
		if objJunction.fltRadius > 0.0 and objJunction.vc2Position.distance_to(vc2At) < objJunction.fltRadius + FLT_MERGE:
			return true
	return false


static func _nearest_edge(pckPoly: PackedVector2Array, vc2P: Vector2) -> int:
	var intBest: int = 0
	var fltBest: float = INF
	var intCount: int = pckPoly.size()
	for intI: int in range(intCount):
		var fltD: float = CityGeom.closest_on_segment(vc2P, pckPoly[intI], pckPoly[(intI + 1) % intCount]).distance_squared_to(vc2P)
		if fltD < fltBest:
			fltBest = fltD
			intBest = intI
	return intBest


# ---------------------------------------------------------------- blocks and lots

## Blocks: each grid square inside the district's border roads, cut by diagonals, with alleys
## and lots. Blocks in the water are dropped.
func _make_blocks(objData: CityCellData, resStyle: CityDistrictStyle, dicGrid: Dictionary, pckInsets: PackedFloat32Array, arrDiagonals: Array) -> void:
	var pckInner: PackedVector2Array = CityGeom.inset_edges(objData.pckPolygon, pckInsets)
	if pckInner.size() < 3:
		return
	var dicU: Dictionary = dicGrid["u_lines"]
	var dicV: Dictionary = dicGrid["v_lines"]
	var fltHalfStreet: float = resStyle.fltStreetWidth * 0.5
	var arrUKeys: Array = dicU.keys()
	var arrVKeys: Array = dicV.keys()
	var dicLost: Dictionary = dicGrid["lost"]
	# Roundabouts' rings (and their pavement) are kept clear of blocks.
	var arrCircles: Array[Vector3] = []
	for objJunction: CityCellData.Junction in objData.arrNearJunctions:
		if objJunction.intType == CityCellData.JunctionType.ROUNDABOUT and objJunction.fltRadius > 0.0:
			arrCircles.append(Vector3(objJunction.vc2Position.x, objJunction.vc2Position.y, objJunction.fltRadius))
	arrUKeys.sort()
	arrVKeys.sort()
	for intIu: int in range(arrUKeys.size() - 1):
		for intIv: int in range(arrVKeys.size() - 1):
			var intKu: int = arrUKeys[intIu]
			var intKv: int = arrVKeys[intIv]
			var fltU0: float = float(dicU[intKu]) + fltHalfStreet
			var fltU1: float = float(dicU[arrUKeys[intIu + 1]]) - fltHalfStreet
			var fltV0: float = float(dicV[intKv]) + fltHalfStreet
			var fltV1: float = float(dicV[arrVKeys[intIv + 1]]) - fltHalfStreet
			if fltU1 - fltU0 < 8.0 or fltV1 - fltV0 < 8.0:
				continue
			# Over the strip of a street that is left out, up to the bigger road there.
			var fltU0Was: float = fltU0
			var fltU1Was: float = fltU1
			if dicLost.get(Vector3i(0, intKu, intKv), 0) == -1:
				fltU0 -= fltHalfStreet * 2.0
			if dicLost.get(Vector3i(0, intKu + 1, intKv), 0) == 1:
				fltU1 += fltHalfStreet * 2.0
			# Both ways only if no street is left at the corner.
			if dicLost.get(Vector3i(1, intKv, intKu), 0) == -1 and _corner_free(dicLost, fltU0 < fltU0Was, fltU1 > fltU1Was, intKu, intKv, true):
				fltV0 -= fltHalfStreet * 2.0
			if dicLost.get(Vector3i(1, intKv + 1, intKu), 0) == 1 and _corner_free(dicLost, fltU0 < fltU0Was, fltU1 > fltU1Was, intKu, intKv + 1, false):
				fltV1 += fltHalfStreet * 2.0
			var pckRect: PackedVector2Array = _grid_rect(dicGrid, fltU0, fltU1, fltV0, fltV1, resStyle.fltChamfer)
			var pckClipped: PackedVector2Array = CityGeom.clip_convex(pckRect, pckInner)
			if pckClipped.size() < 3:
				continue
			if CityGeom.area(pckClipped) < 60.0:
				for pckSliver: PackedVector2Array in _cut_by_diagonals(pckClipped, arrDiagonals):
					pckSliver = _clear_roundabouts(pckSliver, arrCircles)
					_add_island(objData, pckSliver)
				continue
			var arrPieces: Array[PackedVector2Array] = _cut_by_diagonals(pckClipped, arrDiagonals)
			for intPiece: int in range(arrPieces.size()):
				var pckPiece: PackedVector2Array = _clear_roundabouts(arrPieces[intPiece], arrCircles)
				if objData.bolShore and pckPiece.size() >= 3:
					var pckWhole: PackedVector2Array = pckPiece
					var arrLine: Array[Vector3] = []
					pckPiece = _shore_clip(objData, pckPiece, arrLine)
					if not arrLine.is_empty():
						# What the cut takes off the block becomes a car park (on the land part).
						var objPark: CityCellData.Parking = CityCellData.Parking.new()
						objPark.pckPolygon = pckWhole
						objPark.vc2Normal = Vector2(arrLine[0].x, arrLine[0].y)
						objPark.fltLine = arrLine[0].z
						objData.arrParking.append(objPark)
				if pckPiece.size() < 3:
					continue
				if CityGeom.area(pckPiece) < 40.0:
					# Too small for a block: a traffic island, so it isn't left as open road.
					_add_island(objData, pckPiece)
					continue
				_make_block(objData, resStyle, dicGrid, Vector2i(intKu, intKv), intPiece, pckPiece,
					Rect2(fltU0, fltV0, fltU1 - fltU0, fltV1 - fltV0))


## Whether a block that has grown over its street at u line intKu (bolLow) or the next one (bolHigh) can grow over the
## one at v line intKv too (bolBelow: that is its lower one): no street is left at the corners it would take in, nor
## does the block across the corner take that in.
static func _corner_free(dicLost: Dictionary, bolLow: bool, bolHigh: bool, intKu: int, intKv: int, bolBelow: bool) -> bool:
	if bolLow and _arms_left(dicLost, intKu, intKv) > 0:
		return false
	if not bolHigh:
		return true
	var bolTaken: bool = dicLost.get(Vector3i(0, intKu + 1, intKv - 1 if bolBelow else intKv), 0) == -1 \
		and dicLost.get(Vector3i(1, intKv, intKu + 1), 0) == (1 if bolBelow else -1)
	return not bolTaken and _arms_left(dicLost, intKu + 1, intKv) == 0


## A rectangle in grid metres (u, v) as a polygon in local metres, its corners cut by
## fltChamfer.
static func _grid_rect(dicGrid: Dictionary, fltU0: float, fltU1: float, fltV0: float, fltV1: float, fltChamfer: float) -> PackedVector2Array:
	var arrUV: Array[Vector2] = []
	var fltC: float = minf(fltChamfer, minf(fltU1 - fltU0, fltV1 - fltV0) * 0.3)
	if fltC > 0.5:
		arrUV = [Vector2(fltU0 + fltC, fltV0), Vector2(fltU1 - fltC, fltV0), Vector2(fltU1, fltV0 + fltC), Vector2(fltU1, fltV1 - fltC),
			Vector2(fltU1 - fltC, fltV1), Vector2(fltU0 + fltC, fltV1), Vector2(fltU0, fltV1 - fltC), Vector2(fltU0, fltV0 + fltC)]
	else:
		arrUV = [Vector2(fltU0, fltV0), Vector2(fltU1, fltV0), Vector2(fltU1, fltV1), Vector2(fltU0, fltV1)]
	var pckOut: PackedVector2Array = PackedVector2Array()
	for vc2UV: Vector2 in arrUV:
		pckOut.append(_grid_point(dicGrid, vc2UV.x, vc2UV.y))
	return CityGeom.positive(pckOut)


## A sliver between roads too small for a block becomes a traffic island (not in the water,
## and kept back from the shore like the blocks).
func _add_island(objData: CityCellData, pckPiece: PackedVector2Array) -> void:
	var pckIsland: PackedVector2Array = pckPiece
	if objData.bolShore and pckIsland.size() >= 3:
		var vc2C: Vector2 = CityGeom.centroid(pckIsland)
		if objRegion.is_water(objData.fltOriginX + vc2C.x, objData.fltOriginZ + vc2C.y):
			return
		pckIsland = _shore_clip(objData, pckIsland)
	if pckIsland.size() >= 3 and CityGeom.area(pckIsland) >= 4.0:
		objData.arrIslands.append(pckIsland)


## A block kept clear of every roundabout ring that reaches it: cut along the line square to
## the ring's centre, at the ring's edge (blocks stay convex). arrCircles: (x, z, radius).
static func _clear_roundabouts(pckBlock: PackedVector2Array, arrCircles: Array[Vector3]) -> PackedVector2Array:
	var pckOut: PackedVector2Array = pckBlock
	for vc3Circle: Vector3 in arrCircles:
		if pckOut.size() < 3:
			return PackedVector2Array()
		var vc2C: Vector2 = Vector2(vc3Circle.x, vc3Circle.y)
		var fltR: float = vc3Circle.z
		var bolInside: bool = CityGeom.contains_convex(pckOut, vc2C)
		if not bolInside and CityGeom.closest_on_boundary(pckOut, vc2C).distance_to(vc2C) >= fltR:
			continue
		var vc2Away: Vector2 = CityGeom.centroid(pckOut) - vc2C
		if bolInside or vc2Away.length_squared() < 0.01:
			return PackedVector2Array()
		vc2Away = vc2Away.normalized()
		# Keep vc2Away . (p - c) >= r, i.e. (-vc2Away) . p <= -(vc2Away . c + r).
		pckOut = CityGeom.clip_half_plane(pckOut, -vc2Away, -(vc2Away.dot(vc2C) + fltR))
	return pckOut if pckOut.size() >= 3 else PackedVector2Array()


## A shore block cut back so it keeps fltWaterfrontWidth from the water, leaving room for the
## park and footpath along the seawall. The shore is taken as a straight line across
## the block (the coast bends over hundreds of metres, a block is about a hundred): its
## direction from where water is found round the block's points, its position from the
## nearest water straight out that way. Empty if water is all round it. When it cuts, the cut
## line is appended to arrLine as Vector3(normal x, normal z, line) (normal towards the water).
func _shore_clip(objData: CityCellData, pckBlock: PackedVector2Array, arrLine: Array[Vector3] = []) -> PackedVector2Array:
	var fltSetback: float = resSettings.fltWaterfrontWidth
	var arrPoints: Array[Vector2] = [CityGeom.centroid(pckBlock)]
	var intCount: int = pckBlock.size()
	for intI: int in range(intCount):
		arrPoints.append(pckBlock[intI])
		arrPoints.append((pckBlock[intI] + pckBlock[(intI + 1) % intCount]) * 0.5)
	var vc2Toward: Vector2 = Vector2.ZERO
	var bolNear: bool = false
	for vc2P: Vector2 in arrPoints:
		for intK: int in range(8):
			var fltA: float = TAU * float(intK) / 8.0
			var vc2Dir: Vector2 = Vector2(cos(fltA), sin(fltA))
			var vc2Q: Vector2 = vc2P + vc2Dir * fltSetback
			if objRegion.is_water(objData.fltOriginX + vc2Q.x, objData.fltOriginZ + vc2Q.y):
				vc2Toward += vc2Dir
				bolNear = true
	if not bolNear:
		return pckBlock
	if vc2Toward.length() < 0.5:
		return PackedVector2Array()
	var vc2N: Vector2 = vc2Toward.normalized()
	# The shore along vc2N: the most landward water found from any of the block's points.
	# A point already in the water marches back towards the land; a dry one marches out.
	# (Taking the most landward one matters: a block reaching well out into the water would
	# otherwise be cut at its far end and left standing in the sea.)
	var fltShore: float = INF
	var fltStep: float = 3.0
	var fltBack: float = 400.0
	for vc2P: Vector2 in arrPoints:
		var fltAt: float = vc2N.dot(vc2P)
		if _wet_local(objData, vc2P):
			var fltT: float = fltStep
			while fltT <= fltBack and _wet_local(objData, vc2P - vc2N * fltT):
				fltT += fltStep
			fltShore = minf(fltShore, fltAt - fltT + fltStep * 0.5)
			continue
		var fltOut: float = fltStep
		while fltOut <= fltSetback + fltStep:
			if _wet_local(objData, vc2P + vc2N * fltOut):
				fltShore = minf(fltShore, fltAt + fltOut - fltStep * 0.5)
				break
			fltOut += fltStep
	if fltShore == INF:
		return pckBlock
	var pckOut: PackedVector2Array = CityGeom.clip_half_plane(pckBlock, vc2N, fltShore - fltSetback)
	arrLine.append(Vector3(vc2N.x, vc2N.y, fltShore - fltSetback))
	return pckOut if pckOut.size() >= 3 and CityGeom.area(pckOut) >= 60.0 else PackedVector2Array()


## True if a road (not an alley) passes within a pavement's width of the lot, so cars can
## get to it.
func _road_reaches(objData: CityCellData, pckLot: PackedVector2Array) -> bool:
	var fltReach: float = resSettings.fltPavementWidth + 2.0
	for objRoad: CityCellData.Road in objData.arrRoads:
		if objRoad.intClass == CityCellData.RoadClass.ALLEY:
			continue
		for vc2P: Vector2 in pckLot:
			if CityGeom.closest_on_segment(vc2P, objRoad.vc2A, objRoad.vc2B).distance_to(vc2P) < objRoad.fltWidth * 0.5 + fltReach:
				return true
	return false


func _wet_local(objData: CityCellData, vc2P: Vector2) -> bool:
	return objRegion.is_water(objData.fltOriginX + vc2P.x, objData.fltOriginZ + vc2P.y)


## A block outline cut by every diagonal that crosses it (the road's width taken out), as
## one or more pieces.
static func _cut_by_diagonals(pckBlock: PackedVector2Array, arrDiagonals: Array) -> Array[PackedVector2Array]:
	var arrPieces: Array[PackedVector2Array] = [pckBlock]
	for varDiag: Variant in arrDiagonals:
		var arrDiag: Array = varDiag
		var vc2A: Vector2 = arrDiag[0]
		var vc2B: Vector2 = arrDiag[1]
		var fltHalf: float = float(arrDiag[2]) * 0.5
		var vc2D: Vector2 = vc2B - vc2A
		var fltLen: float = vc2D.length()
		if fltLen < 1.0:
			continue
		var vc2Dir: Vector2 = vc2D / fltLen
		var vc2N: Vector2 = Vector2(vc2Dir.y, -vc2Dir.x)
		var fltC: float = vc2N.dot(vc2A)
		var arrNext: Array[PackedVector2Array] = []
		for pckPiece: PackedVector2Array in arrPieces:
			# Only near the avenue's own length (it may end inside the district).
			var fltT: float = (CityGeom.centroid(pckPiece) - vc2A).dot(vc2Dir)
			if fltT < -fltHalf - 30.0 or fltT > fltLen + fltHalf + 30.0:
				arrNext.append(pckPiece)
				continue
			var pckLeft: PackedVector2Array = CityGeom.clip_half_plane(pckPiece, vc2N, fltC - fltHalf)
			var pckRight: PackedVector2Array = CityGeom.clip_half_plane(pckPiece, -vc2N, -(fltC + fltHalf))
			if pckLeft.size() >= 3:
				arrNext.append(pckLeft)
			if pckRight.size() >= 3:
				arrNext.append(pckRight)
		arrPieces = arrNext
	return arrPieces


## One block: its type (from its override or the style's chances), an alley if it is long,
## and its lots.
func _make_block(objData: CityCellData, resStyle: CityDistrictStyle, dicGrid: Dictionary, vc2iBlock: Vector2i, intPiece: int,
		pckPiece: PackedVector2Array, rctGrid: Rect2) -> void:
	# Water: drop blocks all in water; for blocks on the shore, check each lot.
	var intWet: int = 0
	var arrTest: Array[Vector2] = [CityGeom.centroid(pckPiece)]
	for vc2P: Vector2 in pckPiece:
		arrTest.append(vc2P)
	for vc2P: Vector2 in arrTest:
		if objRegion.is_water(objData.fltOriginX + vc2P.x, objData.fltOriginZ + vc2P.y):
			intWet += 1
	if intWet == arrTest.size():
		return
	var bolShore: bool = intWet > 0
	var intBlockSeed: int = CitySettings.hash_ints([objData.intSeed, vc2iBlock.x, vc2iBlock.y, intPiece])
	var resOverride: CityBlockOverride = block_override(objData.vc2iCell, vc2iBlock)
	var objBlock: CityCellData.Block = CityCellData.Block.new()
	objBlock.vc2iBlock = vc2iBlock
	objBlock.intPiece = intPiece
	objBlock.pckPolygon = pckPiece
	objBlock.bolWet = bolShore
	var fltRoll: float = CitySettings.rand01([intBlockSeed, 71])
	if fltRoll < resStyle.fltParkChance:
		objBlock.intType = CityCellData.BlockType.PARK
	elif fltRoll < resStyle.fltParkChance + resStyle.fltLandmarkChance:
		objBlock.intType = CityCellData.BlockType.LANDMARK
	if objData.intStyle == CityDistrictStyle.Style.OPEN and objBlock.intType == CityCellData.BlockType.BUILDINGS:
		objBlock.intType = CityCellData.BlockType.PLAZA
	if resOverride != null and resOverride.intBlockType >= 0:
		match int(resOverride.intBlockType):
			CityBlockOverride.BlockType.BUILDINGS:
				objBlock.intType = CityCellData.BlockType.BUILDINGS
			CityBlockOverride.BlockType.PLAZA:
				objBlock.intType = CityCellData.BlockType.PLAZA
			CityBlockOverride.BlockType.PARK:
				objBlock.intType = CityCellData.BlockType.PARK
			CityBlockOverride.BlockType.LANDMARK:
				objBlock.intType = CityCellData.BlockType.LANDMARK
			CityBlockOverride.BlockType.EMPTY:
				objBlock.intType = CityCellData.BlockType.PLAZA
	objData.arrBlocks.append(objBlock)
	var pckLotArea: PackedVector2Array = CityGeom.inset_convex(pckPiece, resSettings.fltPavementWidth)
	if pckLotArea.size() < 3:
		return
	if objBlock.intType != CityCellData.BlockType.BUILDINGS:
		var objWhole: CityCellData.Lot = CityCellData.Lot.new()
		objWhole.pckPolygon = pckLotArea
		match objBlock.intType:
			CityCellData.BlockType.PARK:
				objWhole.intType = CityCellData.LotType.PARK
			CityCellData.BlockType.PLAZA:
				objWhole.intType = CityCellData.LotType.PLAZA
			CityCellData.BlockType.LANDMARK:
				objWhole.intType = CityCellData.LotType.LANDMARK
				objWhole.fltHeight = resStyle.fltLandmarkHeight * lerpf(0.8, 1.3, CitySettings.rand01([intBlockSeed, 72]))
				objWhole.fltLit = 0.3
		objBlock.arrLots.append(objWhole)
		return
	# An alley across a long block, square to the grid.
	var arrParts: Array = [[pckLotArea, rctGrid]]
	var fltAlleyChance: float = resStyle.fltAlleyChance
	var fltLong: float = maxf(rctGrid.size.x, rctGrid.size.y)
	if fltLong >= resStyle.fltAlleyMinLength and CitySettings.rand01([intBlockSeed, 73]) < fltAlleyChance:
		arrParts = _split_by_alley(objData, dicGrid, pckPiece, pckLotArea, rctGrid, intBlockSeed)
	var intLot: int = 0
	for varPart: Variant in arrParts:
		var arrPart: Array = varPart
		intLot = _make_lots(objData, resStyle, dicGrid, objBlock, arrPart[0], arrPart[1], intBlockSeed, resOverride, bolShore, intLot)


## Splits a block across its long side with an alley (a road of its own); returns the two
## halves as [lot area polygon, grid rect] pairs.
func _split_by_alley(objData: CityCellData, dicGrid: Dictionary, pckPiece: PackedVector2Array, pckLotArea: PackedVector2Array,
		rctGrid: Rect2, intBlockSeed: int) -> Array:
	var bolAlongU: bool = rctGrid.size.x >= rctGrid.size.y
	var fltHalf: float = resSettings.fltAlleyWidth * 0.5
	var fltF: float = 0.5 + (CitySettings.rand01([intBlockSeed, 74]) - 0.5) * 0.3
	var vc2Axis: Vector2 = dicGrid["u"] if bolAlongU else dicGrid["v"]
	var fltAt: float = rctGrid.position.x + rctGrid.size.x * fltF if bolAlongU else rctGrid.position.y + rctGrid.size.y * fltF
	var vc2P: Vector2 = _grid_point(dicGrid, fltAt, rctGrid.position.y) if bolAlongU else _grid_point(dicGrid, rctGrid.position.x, fltAt)
	var vc2Along: Vector2 = dicGrid["v"] if bolAlongU else dicGrid["u"]
	var pckSeg: PackedVector2Array = CityGeom.clip_line_convex(vc2P, vc2Along, pckPiece)
	if pckSeg.size() < 2:
		return [[pckLotArea, rctGrid]]
	var objAlley: CityCellData.Road = CityCellData.Road.new()
	objAlley.vc2A = pckSeg[0]
	objAlley.vc2B = pckSeg[1]
	objAlley.intClass = CityCellData.RoadClass.ALLEY
	objAlley.fltWidth = resSettings.fltAlleyWidth
	objAlley.intLanes = 1
	objAlley.intRoadId = CitySettings.hash_ints([intBlockSeed, 75])
	objAlley.strName = CityNames.road_name(objAlley.intRoadId, objAlley.intClass)
	objData.arrRoads.append(objAlley)
	var fltC: float = vc2Axis.dot(vc2P)
	var pckA: PackedVector2Array = CityGeom.clip_half_plane(pckLotArea, vc2Axis, fltC - fltHalf)
	var pckB: PackedVector2Array = CityGeom.clip_half_plane(pckLotArea, -vc2Axis, -(fltC + fltHalf))
	var arrOut: Array = []
	var rctA: Rect2 = rctGrid
	var rctB: Rect2 = rctGrid
	if bolAlongU:
		rctA.size.x = fltAt - fltHalf - rctGrid.position.x
		rctB.position.x = fltAt + fltHalf
		rctB.size.x = rctGrid.end.x - rctB.position.x
	else:
		rctA.size.y = fltAt - fltHalf - rctGrid.position.y
		rctB.position.y = fltAt + fltHalf
		rctB.size.y = rctGrid.end.y - rctB.position.y
	if pckA.size() >= 3:
		arrOut.append([pckA, rctA])
	if pckB.size() >= 3:
		arrOut.append([pckB, rctB])
	return arrOut


## Lots on the district grid inside one block (or half block): square lots even where the
## block is cut at an angle; leftover corners become kiosks or plazas; perimeter styles
## leave a courtyard. Returns the next lot index.
func _make_lots(objData: CityCellData, resStyle: CityDistrictStyle, dicGrid: Dictionary, objBlock: CityCellData.Block,
		pckArea: PackedVector2Array, rctGrid: Rect2, intBlockSeed: int, resOverride: CityBlockOverride, bolShore: bool, intFirst: int) -> int:
	var fltPave: float = resSettings.fltPavementWidth
	var rctInner: Rect2 = rctGrid.grow(-fltPave)
	if rctInner.size.x < 3.0 or rctInner.size.y < 3.0:
		return intFirst
	var fltLotSize: float = resStyle.fltLotSize
	if resOverride != null and resOverride.fltLotSize > 0.0:
		fltLotSize = resOverride.fltLotSize
	fltLotSize = maxf(fltLotSize, 4.0)
	var intNu: int = maxi(1, roundi(rctInner.size.x / fltLotSize))
	var intNv: int = maxi(1, roundi(rctInner.size.y / fltLotSize))
	var fltDepth: float = resStyle.fltLotDepth
	var intIndex: int = intFirst
	# Yards meet at the fence.
	var fltGap: float = 0.0 if CityHomes.is_homes(objData.intStyle) else FLT_LOT_INSET
	# Cut back this much further on the sides with a neighbour, for the style's gap.
	var fltBack: float = (resStyle.fltBuildingGap - FLT_WALL_LEAST * 2.0) * 0.5 - fltGap
	for intA: int in range(intNu):
		for intB: int in range(intNv):
			var fltU0: float = rctInner.position.x + rctInner.size.x * float(intA) / float(intNu)
			var fltU1: float = rctInner.position.x + rctInner.size.x * float(intA + 1) / float(intNu)
			var fltV0: float = rctInner.position.y + rctInner.size.y * float(intB) / float(intNv)
			var fltV1: float = rctInner.position.y + rctInner.size.y * float(intB + 1) / float(intNv)
			var bolCourtyard: bool = fltDepth > 0.0 and fltU0 > rctInner.position.x + fltDepth - 0.1 and fltU1 < rctInner.end.x - fltDepth + 0.1 \
				and fltV0 > rctInner.position.y + fltDepth - 0.1 and fltV1 < rctInner.end.y - fltDepth + 0.1
			var pckRect: PackedVector2Array = _grid_rect(dicGrid, fltU0 + fltGap, fltU1 - fltGap, fltV0 + fltGap, fltV1 - fltGap, 0.0)
			var pckLot: PackedVector2Array = CityGeom.clip_convex(pckRect, pckArea)
			if pckLot.size() < 3:
				continue
			var fltArea: float = CityGeom.area(pckLot)
			if fltArea < 6.0:
				continue
			# On the shore: a lot mostly in the water goes; one partly in it has no building,
			# but is parking if a road reaches it, or a small park if not.
			var bolPartWet: bool = false
			if bolShore:
				if _wet_local(objData, CityGeom.centroid(pckLot)):
					continue
				for vc2Corner: Vector2 in pckLot:
					if _wet_local(objData, vc2Corner):
						bolPartWet = true
						break
			var objLot: CityCellData.Lot = CityCellData.Lot.new()
			objLot.intIndex = intIndex
			objLot.pckPolygon = pckLot
			if resStyle.fltBuildingGap > FLT_GAP_THIN:
				objLot.pckRoom = _grid_rect(dicGrid, fltU0 + fltGap + (fltBack if intA > 0 else 0.0), fltU1 - fltGap - (fltBack if intA < intNu - 1 else 0.0),
					fltV0 + fltGap + (fltBack if intB > 0 else 0.0), fltV1 - fltGap - (fltBack if intB < intNv - 1 else 0.0), 0.0)
			objLot.fltLit = CitySettings.rand01([intBlockSeed, intIndex, 81])
			var fltFull: float = (fltU1 - fltU0 - fltGap * 2.0) * (fltV1 - fltV0 - fltGap * 2.0)
			if CityHomes.is_homes(objData.intStyle) and (bolPartWet or fltArea < fltFull * 0.35):
				# Among homes, what is left over is garden.
				objLot.intType = CityCellData.LotType.PARK
				objBlock.bolWet = objBlock.bolWet or bolPartWet
			elif bolPartWet:
				objLot.intType = CityCellData.LotType.PARKING if _road_reaches(objData, pckLot) else CityCellData.LotType.PARK
				objBlock.bolWet = true
			elif bolCourtyard:
				objLot.intType = CityCellData.LotType.COURTYARD
			elif fltArea < fltFull * 0.35:
				# The leftover corner where a diagonal cut the block.
				if fltArea > 12.0:
					objLot.intType = CityCellData.LotType.KIOSK
					objLot.fltHeight = 3.5
				else:
					objLot.intType = CityCellData.LotType.PLAZA
			else:
				_pick_building(objData, resStyle, objLot, intBlockSeed, resOverride)
			objBlock.arrLots.append(objLot)
			intIndex += 1
	return intIndex


## A lot's building type and height from the district's height profile, the density, the
## height texture and the block's override.
func _pick_building(objData: CityCellData, resStyle: CityDistrictStyle, objLot: CityCellData.Lot, intBlockSeed: int, resOverride: CityBlockOverride) -> void:
	var fltRollType: float = CitySettings.rand01([intBlockSeed, objLot.intIndex, 82])
	var fltRollHeight: float = CitySettings.rand01([intBlockSeed, objLot.intIndex, 83])
	var fltDensity: float = objData.fltDensity
	var fltHeightMin: float = resStyle.fltHeightMin
	var fltHeightMax: float = resStyle.fltHeightMax
	var bolNoTall: bool = false
	if resOverride != null:
		if resOverride.fltHeightMin >= 0.0:
			fltHeightMin = resOverride.fltHeightMin
		if resOverride.fltHeightMax >= 0.0:
			fltHeightMax = resOverride.fltHeightMax
		bolNoTall = resOverride.bolNoTallBuildings
	var fltTowerChance: float = 0.0 if bolNoTall else resStyle.fltSkyscraperChance * lerpf(0.4, 1.4, fltDensity)
	if fltRollType < resStyle.fltPlazaChance:
		objLot.intType = CityCellData.LotType.PLAZA
		return
	fltRollType = (fltRollType - resStyle.fltPlazaChance) / maxf(1.0 - resStyle.fltPlazaChance, 0.001)
	if fltRollType < fltTowerChance:
		objLot.intType = CityCellData.LotType.SKYSCRAPER
		objLot.fltHeight = lerpf(resStyle.fltSkyscraperMin, resStyle.fltSkyscraperMax, fltRollHeight * fltRollHeight)
	else:
		var fltR: float = CitySettings.rand01([intBlockSeed, objLot.intIndex, 84])
		match objData.intStyle:
			CityDistrictStyle.Style.GOTHIC:
				objLot.intType = CityCellData.LotType.SHOP if fltR < 0.2 else CityCellData.LotType.GOTHIC
			CityDistrictStyle.Style.FRINGE:
				objLot.intType = CityCellData.LotType.MIDRISE if fltR < 0.4 else (CityCellData.LotType.WAREHOUSE if fltR < 0.7 else CityCellData.LotType.SHOP)
			CityDistrictStyle.Style.OPEN:
				objLot.intType = CityCellData.LotType.SHOP
			CityDistrictStyle.Style.INDUSTRIAL:
				objLot.intType = CityCellData.LotType.CONTAINERS if fltR < 0.12 else CityCellData.LotType.WAREHOUSE
			CityDistrictStyle.Style.WATERFRONT:
				# M3: a share of the warehouse lots are open container yards.
				if fltR < 0.25:
					objLot.intType = CityCellData.LotType.CONTAINERS
				else:
					objLot.intType = CityCellData.LotType.WAREHOUSE if fltR < 0.85 else CityCellData.LotType.SHOP
			CityDistrictStyle.Style.SUBURB, CityDistrictStyle.Style.KEYS:
				objLot.intType = CityCellData.LotType.SHOP if fltR < 0.04 else CityCellData.LotType.HOUSE
			_:
				objLot.intType = CityCellData.LotType.MIDRISE
		objLot.fltHeight = lerpf(fltHeightMin, fltHeightMax, fltRollHeight)
		if objLot.intType == CityCellData.LotType.CONTAINERS:
			# Flat: the stacks of containers are drawn on the yard (CityBuildings).
			objLot.fltHeight = 0.0
		elif objLot.intType == CityCellData.LotType.SHOP:
			objLot.fltHeight = clampf(objLot.fltHeight * 0.35, 3.5, 10.0)
		elif objLot.intType == CityCellData.LotType.WAREHOUSE:
			if objData.intStyle == CityDistrictStyle.Style.INDUSTRIAL:
				# Sheds, with the odd tall factory block.
				var fltFactory: float = CitySettings.rand01([intBlockSeed, objLot.intIndex, 86])
				objLot.fltHeight = clampf(objLot.fltHeight * 0.5, 8.0, 14.0) if fltFactory > 0.3 else clampf(objLot.fltHeight, 18.0, 34.0)
			else:
				objLot.fltHeight = clampf(objLot.fltHeight * 0.6, 7.0, 16.0)
		if objData.intStyle != CityDistrictStyle.Style.GOTHIC:
			objLot.fltHeight *= lerpf(0.75, 1.15, fltDensity)
	if resOverride != null and not resOverride.arrLotTypes.is_empty():
		objLot.intType = resOverride.arrLotTypes[CitySettings.hash_ints([intBlockSeed, objLot.intIndex, 85]) % resOverride.arrLotTypes.size()]
	objLot.fltHeight *= _height_map_factor(objData, CityGeom.centroid(objLot.pckPolygon))
	if objLot.intType == CityCellData.LotType.HOUSE:
		objLot.fltHeight = CityHomes.lot_height(objData.intStyle)


## 1 + boost * brightness of the height texture under a spot (1 with no texture).
func _height_map_factor(objData: CityCellData, vc2Local: Vector2) -> float:
	if imgHeightMap == null or resSettings.fltHeightMapMetres <= 0.0:
		return 1.0
	var fltM: float = resSettings.fltHeightMapMetres
	var fltU: float = fposmod(objData.fltOriginX + vc2Local.x, fltM) / fltM
	var fltV: float = fposmod(objData.fltOriginZ + vc2Local.y, fltM) / fltM
	var intX: int = clampi(int(fltU * imgHeightMap.get_width()), 0, imgHeightMap.get_width() - 1)
	var intY: int = clampi(int(fltV * imgHeightMap.get_height()), 0, imgHeightMap.get_height() - 1)
	return 1.0 + resSettings.fltHeightMapBoost * imgHeightMap.get_pixel(intX, intY).get_luminance()


# ---------------------------------------------------------------- drain entrances and water

## Marks the lots a drain's trench entrance could go in (CitySewer): low buildings near an
## alley, back from the main roads.
func _mark_sewer_candidates(objData: CityCellData) -> void:
	var arrAlleys: Array[CityCellData.Road] = []
	for objRoad: CityCellData.Road in objData.arrRoads:
		if objRoad.intClass == CityCellData.RoadClass.ALLEY:
			arrAlleys.append(objRoad)
	for objBlock: CityCellData.Block in objData.arrBlocks:
		var resOverride: CityBlockOverride = block_override(objData.vc2iCell, objBlock.vc2iBlock)
		var bolSewerDone: bool = false
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.fltHeight <= 0.0:
				continue
			var vc2C: Vector2 = CityGeom.centroid(objLot.pckPolygon)
			var objNearest: CityCellData.Road = null
			var fltBest: float = INF
			for objRoad: CityCellData.Road in objData.arrRoads:
				var fltD: float = CityGeom.closest_on_segment(vc2C, objRoad.vc2A, objRoad.vc2B).distance_to(vc2C) - objRoad.fltWidth * 0.5
				if fltD < fltBest:
					fltBest = fltD
					objNearest = objRoad
			if objNearest == null:
				continue
			if objLot.fltHeight < 30.0 and objNearest.intClass != CityCellData.RoadClass.ARTERIAL \
					and objNearest.intClass != CityCellData.RoadClass.DIAGONAL:
				for objAlley: CityCellData.Road in arrAlleys:
					if CityGeom.closest_on_segment(vc2C, objAlley.vc2A, objAlley.vc2B).distance_to(vc2C) < 25.0:
						objLot.bolSewerCandidate = true
						break
			if resOverride != null and resOverride.intSewerAccess == 0:
				objLot.bolSewerCandidate = false
			elif resOverride != null and resOverride.intSewerAccess == 1 and not bolSewerDone:
				objLot.bolSewerCandidate = true
				bolSewerDone = true


## Roads at the water (M2): each road is checked along its whole line on a fixed 10 m
## spacing (the same spots from every cell), and each stretch over water is either cut out
## (the road stops at the seawall) or, for arterials and diagonal avenues, bridged when the
## crossing is no longer than the region's fltBridgeMaxSpan and lands in the city at both
## ends. Long lake crossings are floating bridges. Junctions in the water go.
## dicAvenues: avenue id -> [start, end] of each diagonal's whole line.
func _cut_roads_at_water(objData: CityCellData, dicAvenues: Dictionary) -> void:
	if not objData.bolShore:
		return # No water in or near the district: nothing to test.
	var arrKept: Array[CityCellData.Road] = []
	for objRoad: CityCellData.Road in objData.arrRoads:
		_split_at_water(objData, objRoad, dicAvenues, arrKept, false)
	objData.arrRoads = arrKept
	var arrJunctions: Array[CityCellData.Junction] = []
	for objJunction: CityCellData.Junction in objData.arrJunctions:
		if objRegion.is_water(objData.fltOriginX + objJunction.vc2Position.x, objData.fltOriginZ + objJunction.vc2Position.y):
			continue
		# A junction left with fewer than two arms (its other roads cut away by the water, or
		# left out along the coast) goes too.
		var intArms: int = 0
		var vc2J: Vector2 = objJunction.vc2Position
		for objRoad: CityCellData.Road in arrKept:
			if CityGeom.closest_on_segment(vc2J, objRoad.vc2A, objRoad.vc2B).distance_to(vc2J) > objRoad.fltWidth * 0.5 + 1.0:
				continue
			var fltReach: float = objRoad.fltWidth * 0.5 + 1.0
			intArms += 1 if (objRoad.vc2A.distance_to(vc2J) <= fltReach or objRoad.vc2B.distance_to(vc2J) <= fltReach) else 2
		if intArms >= 2:
			arrJunctions.append(objJunction)
	objData.arrJunctions = arrJunctions
	var arrNear: Array[CityCellData.Junction] = []
	for objJunction: CityCellData.Junction in objData.arrNearJunctions:
		if not objRegion.is_water(objData.fltOriginX + objJunction.vc2Position.x, objData.fltOriginZ + objJunction.vc2Position.y):
			arrNear.append(objJunction)
	objData.arrNearJunctions = arrNear


## A cell with no city: only the bridge pieces of diagonal avenues crossing its water.
func _make_water_bridges(objData: CityCellData) -> void:
	var dicAvenues: Dictionary = {}
	var arrKept: Array[CityCellData.Road] = []
	for arrAvenue: Array in avenues_near(objData.vc2iCell):
		var vc2A: Vector2 = arrAvenue[0]
		var vc2B: Vector2 = arrAvenue[1]
		dicAvenues[int(arrAvenue[2])] = [vc2A, vc2B]
		var pckPiece: PackedVector2Array = CityGeom.clip_segment_convex(vc2A, vc2B, objData.pckPolygon)
		if pckPiece.size() < 2 or pckPiece[0].distance_to(pckPiece[1]) < 1.0:
			continue
		var objRoad: CityCellData.Road = CityCellData.Road.new()
		objRoad.vc2A = pckPiece[0]
		objRoad.vc2B = pckPiece[1]
		objRoad.intClass = CityCellData.RoadClass.DIAGONAL
		objRoad.fltWidth = resSettings.fltDiagonalWidth
		objRoad.intLanes = 2
		objRoad.intRoadId = int(arrAvenue[2])
		objRoad.strName = CityNames.road_name(objRoad.intRoadId, objRoad.intClass)
		_split_at_water(objData, objRoad, dicAvenues, arrKept, true)
	objData.arrRoads = arrKept


## Every street bridge's deck in a district or on its borders, whichever district draws it, and
## fltReach past them (for the sea wall's openings). In the district's local metres. bolPlan: the ground at their ends is
## not levelled for airports. For what airports are placed by, or the airport search would ask for itself without end.
func bridges_near(objData: CityCellData, fltReach: float, bolPlan: bool = false) -> Array[CityCellData.Road]:
	var objScratch: CityCellData = CityCellData.new()
	objScratch.vc2iCell = objData.vc2iCell
	objScratch.fltOriginX = objData.fltOriginX
	objScratch.fltOriginZ = objData.fltOriginZ
	objScratch.pckPolygon = objData.pckPolygon
	objScratch.arrNeighbours = objData.arrNeighbours
	objScratch.bolShore = true
	var arrOut: Array[CityCellData.Road] = []
	var intCount: int = objData.pckPolygon.size()
	for intI: int in range(intCount):
		var vc2iOther: Vector2i = objData.arrNeighbours[intI]
		if not edge_is_arterial(objData.vc2iCell, vc2iOther) or not (objData.bolBuilt or cell_builds(vc2iOther)):
			continue
		var objRoad: CityCellData.Road = CityCellData.Road.new()
		objRoad.vc2A = objData.pckPolygon[intI]
		objRoad.vc2B = objData.pckPolygon[(intI + 1) % intCount]
		objRoad.intClass = CityCellData.RoadClass.ARTERIAL
		objRoad.fltWidth = resSettings.fltArterialWidth
		_split_at_water(objScratch, objRoad, {}, arrOut, true, bolPlan)
	var arrGrown: Array[PackedVector2Array] = Geometry2D.offset_polygon(objData.pckPolygon, fltReach)
	var dicAvenues: Dictionary = {}
	for arrAvenue: Array in avenues_near(objData.vc2iCell):
		dicAvenues[int(arrAvenue[2])] = [arrAvenue[0], arrAvenue[1]]
		var pckPiece: PackedVector2Array = CityGeom.clip_segment_convex(arrAvenue[0], arrAvenue[1], CityGeom.positive(arrGrown[0]))
		if pckPiece.size() < 2 or pckPiece[0].distance_to(pckPiece[1]) < 1.0:
			continue
		var objRoad: CityCellData.Road = CityCellData.Road.new()
		objRoad.vc2A = pckPiece[0]
		objRoad.vc2B = pckPiece[1]
		objRoad.intClass = CityCellData.RoadClass.DIAGONAL
		objRoad.fltWidth = resSettings.fltDiagonalWidth
		objRoad.intRoadId = int(arrAvenue[2])
		_split_at_water(objScratch, objRoad, dicAvenues, arrOut, true, bolPlan)
	return arrOut


## Splits one road into its dry pieces and bridge pieces, added to arrOut (bolBridgesOnly:
## the dry pieces are left out; bolPlan: see bridges_near).
func _split_at_water(objData: CityCellData, objRoad: CityCellData.Road, dicAvenues: Dictionary, arrOut: Array[CityCellData.Road], bolBridgesOnly: bool,
		bolPlan: bool = false) -> void:
	# The road's whole line: a diagonal's whole avenue, otherwise the road itself.
	var vc2FullA: Vector2 = objRoad.vc2A
	var vc2FullB: Vector2 = objRoad.vc2B
	var bolBridgeable: bool = objRoad.intClass == CityCellData.RoadClass.ARTERIAL
	var bolAvenue: bool = false
	if objRoad.intClass == CityCellData.RoadClass.DIAGONAL and dicAvenues.has(objRoad.intRoadId):
		var arrLine: Array = dicAvenues[objRoad.intRoadId]
		vc2FullA = arrLine[0]
		vc2FullB = arrLine[1]
		bolBridgeable = true
		bolAvenue = true
	var fltMaxSpan: float = FLT_PLACED_SPAN if bolAvenue and dicPlacedIds.has(objRoad.intRoadId) else objRegion.resPreset.fltBridgeMaxSpan
	var fltFullLen: float = vc2FullA.distance_to(vc2FullB)
	if fltFullLen < 1.0:
		if not bolBridgesOnly:
			arrOut.append(objRoad)
		return
	var vc2Dir: Vector2 = (vc2FullB - vc2FullA) / fltFullLen
	var fltU0: float = (objRoad.vc2A - vc2FullA).dot(vc2Dir)
	var fltU1: float = (objRoad.vc2B - vc2FullA).dot(vc2Dir)
	var bolFlip: bool = fltU1 < fltU0
	if bolFlip:
		var fltSwap: float = fltU0
		fltU0 = fltU1
		fltU1 = fltSwap
	# Bridges run on FLT_BRIDGE_LEAD past each shore, so the runs are looked up that much wider.
	var arrRaw: Array[Vector3] = _wet_runs(objData, vc2FullA, vc2Dir, fltFullLen, maxf(fltU0 - FLT_BRIDGE_LEAD, 0.0),
		minf(fltU1 + FLT_BRIDGE_LEAD, fltFullLen), bolBridgeable, bolAvenue, fltMaxSpan)
	var arrRuns: Array[Vector3] = []
	var arrShores: Array[Vector2] = [] # each run's true shores (from, to), aligned with arrRuns
	for intR: int in range(arrRaw.size()):
		var vc3Raw: Vector3 = arrRaw[intR]
		var fltRunA: float = vc3Raw.x
		var fltRunB: float = vc3Raw.y
		if int(vc3Raw.z) > 0:
			var fltPrevEnd: float = arrRaw[intR - 1].y if intR > 0 else 0.0
			var fltNextStart: float = arrRaw[intR + 1].x if intR + 1 < arrRaw.size() else fltFullLen
			fltRunA = maxf(vc3Raw.x - FLT_BRIDGE_LEAD, fltPrevEnd)
			fltRunB = minf(vc3Raw.y + FLT_BRIDGE_LEAD, fltNextStart)
		if fltRunB > fltU0 and fltRunA < fltU1:
			arrRuns.append(Vector3(fltRunA, fltRunB, vc3Raw.z))
			arrShores.append(Vector2(vc3Raw.x, vc3Raw.y))
	# Where bridges on this line land, including bridges in the neighbouring districts, so
	# every district keeps the same approach road at a landing (no gaps at cell borders).
	var pckLandings: PackedFloat32Array = PackedFloat32Array()
	if bolBridgeable:
		for vc3Near: Vector3 in _wet_runs(objData, vc2FullA, vc2Dir, fltFullLen, maxf(fltU0 - FLT_BRIDGE_APPROACH - 12.0, 0.0),
				minf(fltU1 + FLT_BRIDGE_APPROACH + 12.0, fltFullLen), true, bolAvenue, fltMaxSpan):
			if int(vc3Near.z) > 0:
				pckLandings.append(vc3Near.x)
				pckLandings.append(vc3Near.y)
	if arrRuns.is_empty():
		if bolBridgesOnly:
			return
		# No water across it, but it may still run along the coast.
		var arrDry: Array[Vector4] = _dry_stretches(objData, vc2FullA, vc2Dir, objRoad.fltWidth, fltU0, fltU1, fltU0, fltU1, false, false, pckLandings)
		if arrDry.size() == 1 and arrDry[0].x <= fltU0 + 0.01 and arrDry[0].y >= fltU1 - 0.01:
			arrOut.append(objRoad)
			return
		for vc4S: Vector4 in arrDry:
			var objDry: CityCellData.Road = _road_piece(objRoad, vc2FullA + vc2Dir * vc4S.x, vc2FullA + vc2Dir * vc4S.y)
			objDry.bolDeadA = vc4S.z > 0.5
			objDry.bolDeadB = vc4S.w > 0.5
			arrOut.append(objDry)
		return
	# Each landing's carriageway strip, for the shore park to keep clear of.
	for vc3Land: Vector3 in arrRaw:
		if int(vc3Land.z) <= 0:
			continue
		var fltHalfRoad: float = objRoad.fltWidth * 0.5
		objData.pckBridgeCorridors.append(vc2FullA + vc2Dir * (vc3Land.x + 12.0))
		objData.pckBridgeCorridors.append(vc2FullA + vc2Dir * (vc3Land.x - 45.0))
		objData.pckBridgeCorridorHalf.append(fltHalfRoad)
		objData.pckBridgeCorridors.append(vc2FullA + vc2Dir * (vc3Land.y - 12.0))
		objData.pckBridgeCorridors.append(vc2FullA + vc2Dir * (vc3Land.y + 45.0))
		objData.pckBridgeCorridorHalf.append(fltHalfRoad)
	var fltCursor: float = fltU0
	var arrPieces: Array[Vector3] = [] # (from, to, deck kind; -1 for dry), along the whole line
	for intRun: int in range(arrRuns.size()):
		var vc3Run: Vector3 = arrRuns[intRun]
		var fltA: float = maxf(vc3Run.x, fltU0)
		var fltB: float = minf(vc3Run.y, fltU1)
		if fltA > fltCursor:
			arrPieces.append(Vector3(fltCursor, fltA, -1.0))
		if int(vc3Run.z) > 0 and fltB > fltA:
			arrPieces.append(Vector3(fltA, fltB, vc3Run.z))
			var vc2LandA: Vector2 = vc2FullA + vc2Dir * arrShores[intRun].x
			var vc2LandB: Vector2 = vc2FullA + vc2Dir * arrShores[intRun].y
			objData.pckBridgeEnds.append(vc2LandA)
			objData.pckBridgeEnds.append(vc2LandB)
		fltCursor = maxf(fltCursor, fltB)
	if fltCursor < fltU1:
		arrPieces.append(Vector3(fltCursor, fltU1, -1.0))
	for intI: int in range(arrPieces.size()):
		var vc3Piece: Vector3 = arrPieces[intI]
		var bolDeck: bool = vc3Piece.z > 0.0
		if not bolDeck:
			if bolBridgesOnly:
				continue
			# Short dry bits are dropped unless they join a bridge to the land.
			var bolTouchesDeck: bool = (intI > 0 and arrPieces[intI - 1].z > 0.0) or (intI + 1 < arrPieces.size() and arrPieces[intI + 1].z > 0.0)
			if vc3Piece.y - vc3Piece.x < (1.0 if bolTouchesDeck else 8.0):
				continue
		# Each stretch of this piece to pave: Vector4(from, to, dead end at from, dead end at to).
		var arrStretches: Array[Vector4] = [Vector4(vc3Piece.x, vc3Piece.y, 0.0, 0.0)]
		if not bolDeck:
			arrStretches = _dry_stretches(objData, vc2FullA, vc2Dir, objRoad.fltWidth, vc3Piece.x, vc3Piece.y,
				fltU0, fltU1, intI > 0 and arrPieces[intI - 1].z > 0.0, intI + 1 < arrPieces.size() and arrPieces[intI + 1].z > 0.0, pckLandings)
		for vc4S: Vector4 in arrStretches:
			var objPiece: CityCellData.Road = _road_piece(objRoad, vc2FullA + vc2Dir * vc4S.x, vc2FullA + vc2Dir * vc4S.y)
			objPiece.bolDeadA = vc4S.z > 0.5
			objPiece.bolDeadB = vc4S.w > 0.5
			if not bolDeck:
				arrOut.append(objPiece)
				continue
			objPiece.intDeck = int(vc3Piece.z)
			# The whole crossing this piece is part of.
			for vc3Run: Vector3 in arrRuns:
				if vc3Run.x <= vc3Piece.x + 0.01 and vc3Run.y >= vc3Piece.y - 0.01:
					objPiece.fltSpanStart = vc3Run.x - vc3Piece.x
					objPiece.fltSpanLength = vc3Run.y - vc3Run.x
					var vc2Start: Vector2 = vc2FullA + vc2Dir * vc3Run.x
					var vc2End: Vector2 = vc2FullA + vc2Dir * vc3Run.y
					var clbGround: Callable = CityGen.natural_height if bolPlan else CityGen.ground_height
					objPiece.fltBaseStart = clbGround.call(objData.fltOriginX + vc2Start.x, objData.fltOriginZ + vc2Start.y)
					objPiece.fltBaseEnd = clbGround.call(objData.fltOriginX + vc2End.x, objData.fltOriginZ + vc2End.y)
					break
			objPiece.fltRamp = minf(FLT_BRIDGE_RAMP, objPiece.fltSpanLength * 0.5)
			if objPiece.intDeck == CityCellData.Deck.BRIDGE:
				objPiece.fltRise = minf(resSettings.fltBridgeRise, objPiece.fltRamp * FLT_BRIDGE_GRADE)
			else:
				# Floating bridges climb only a little, off the water's edge and over the seawall.
				objPiece.fltRise = minf(FLT_FLOATING_RISE, objPiece.fltRamp * FLT_BRIDGE_GRADE)
			arrOut.append(objPiece)


## A copy of a road's details (class, width, name...) for a piece of it from A to B.
static func _road_piece(objRoad: CityCellData.Road, vc2A: Vector2, vc2B: Vector2) -> CityCellData.Road:
	var objPiece: CityCellData.Road = CityCellData.Road.new()
	objPiece.vc2A = vc2A
	objPiece.vc2B = vc2B
	objPiece.intClass = objRoad.intClass
	objPiece.fltWidth = objRoad.fltWidth
	objPiece.intLanes = objRoad.intLanes
	objPiece.strName = objRoad.strName
	objPiece.intRoadId = objRoad.intRoadId
	objPiece.intBorderEdge = objRoad.intBorderEdge
	objPiece.bolOuterHalf = objRoad.bolOuterHalf
	return objPiece


## The stretches of a dry piece [fltFrom, fltTo] (metres along the whole line) to pave, as
## Vector4(from, to, dead end at from, dead end at to). Roads don't follow the coast: an end
## cut by the water stops short of it (both edges, and the shore park's width on past the end,
## on dry land), and wherever an edge comes within a metre of the water (tested every
## FLT_EDGE_STEP along the whole line, so neighbouring districts agree) the road is left
## out, its ends there pulled back by the park's width. Ends meeting a bridge (bolBridgeA/B)
## go on as they are. Stretches under 8 m, and short ones with dead ends both sides (a small
## island), are dropped.
func _dry_stretches(objData: CityCellData, vc2FullA: Vector2, vc2Dir: Vector2, fltWidth: float, fltFrom: float, fltTo: float,
		fltU0: float, fltU1: float, bolBridgeA: bool, bolBridgeB: bool, pckLandings: PackedFloat32Array = PackedFloat32Array()) -> Array[Vector4]:
	var fltHalf: float = fltWidth * 0.5 + 1.0
	var fltPark: float = maxf(resSettings.fltShoreParkWidth, 0.0)
	var fltA: float = fltFrom
	var fltB: float = fltTo
	var bolCutA: bool = fltFrom > fltU0 + 0.01 and not bolBridgeA
	var bolCutB: bool = fltTo < fltU1 - 0.01 and not bolBridgeB
	if bolCutA:
		fltA += _dead_end_pullback(objData, vc2FullA + vc2Dir * fltA, -vc2Dir, fltHalf, fltB - fltA)
	if bolCutB:
		fltB -= _dead_end_pullback(objData, vc2FullA + vc2Dir * fltB, vc2Dir, fltHalf, fltB - fltA)
	var arrOut: Array[Vector4] = []
	if (bolBridgeA or bolBridgeB) and fltTo - fltFrom < 8.0:
		# A short bit joining a bridge to the land: kept as it is.
		arrOut.append(Vector4(fltFrom, fltTo, 0.0, 0.0))
		return arrOut
	if fltB - fltA < 8.0:
		return arrOut
	# Edge samples: the ends, and every FLT_EDGE_STEP on the whole line between them.
	var pckU: PackedFloat32Array = PackedFloat32Array([fltA])
	var fltU: float = ceilf(fltA / FLT_EDGE_STEP) * FLT_EDGE_STEP
	while fltU < fltB:
		if fltU > fltA:
			pckU.append(fltU)
		fltU += FLT_EDGE_STEP
	pckU.append(fltB)
	var vc2Side: Vector2 = Vector2(-vc2Dir.y, vc2Dir.x) * fltHalf
	var fltStart: float = -1.0
	var fltLastDry: float = fltA
	for intK: int in range(pckU.size()):
		var fltS: float = pckU[intK]
		var vc2P: Vector2 = vc2FullA + vc2Dir * fltS
		var bolNearBridge: bool = (bolBridgeA and fltS - fltFrom < FLT_BRIDGE_APPROACH) or (bolBridgeB and fltTo - fltS < FLT_BRIDGE_APPROACH)
		for fltLanding: float in pckLandings:
			if absf(fltS - fltLanding) < FLT_BRIDGE_APPROACH:
				bolNearBridge = true
		var bolWet: bool = not bolNearBridge and (_wet_local(objData, vc2P + vc2Side) or _wet_local(objData, vc2P - vc2Side))
		if not bolWet:
			if fltStart < 0.0:
				# After a stretch along the coast, start the park's width further on.
				fltStart = fltS if intK == 0 else minf(fltS + fltPark, fltB)
			fltLastDry = fltS
			continue
		if fltStart >= 0.0:
			_add_stretch(arrOut, fltStart, fltLastDry - fltPark, bolCutA or fltStart > fltA, true)
		fltStart = -1.0
	if fltStart >= 0.0:
		_add_stretch(arrOut, fltStart, fltB, bolCutA or fltStart > fltA, bolCutB)
	return arrOut


## Adds a stretch to pave if it is long enough (see _dry_stretches).
static func _add_stretch(arrOut: Array[Vector4], fltA: float, fltB: float, bolDeadA: bool, bolDeadB: bool) -> void:
	if fltB - fltA < 8.0:
		return
	if bolDeadA and bolDeadB and fltB - fltA < FLT_ISLAND_ROAD:
		return
	arrOut.append(Vector4(fltA, fltB, 1.0 if bolDeadA else 0.0, 1.0 if bolDeadB else 0.0))


## The stretches of a line over water that touch [fltU0, fltU1] (metres along the line from
## vc2FullA), as Vector3(from, to, kind): kind 0 cut, Deck.BRIDGE or Deck.FLOATING. The line
## is tested every FLT_WATER_STEP metres from its start, so every cell sees the same
## stretches; a bridgeable stretch is followed past [fltU0, fltU1] to its true ends, and each
## end is found to about half a metre.
func _wet_runs(objData: CityCellData, vc2FullA: Vector2, vc2Dir: Vector2, fltFullLen: float, fltU0: float, fltU1: float, bolBridgeable: bool, bolAvenue: bool, fltMaxSpan: float) -> Array[Vector3]:
	var fltStep: float = FLT_WATER_STEP
	var arrOut: Array[Vector3] = []
	var intK0: int = floori(fltU0 / fltStep)
	var intK1: int = ceili(fltU1 / fltStep)
	var intK: int = intK0
	while intK <= intK1:
		if not _line_wet(objData, vc2FullA, vc2Dir, float(intK) * fltStep):
			intK += 1
			continue
		# A wet run starts here: find its first and last wet spots (past the piece if bridging).
		var intFirst: int = intK
		var intLast: int = intK
		var intLimit: int = ceili(fltMaxSpan / fltStep) + 2
		var bolOpen: bool = false
		while intLast + 1 <= intK1 and _line_wet(objData, vc2FullA, vc2Dir, float(intLast + 1) * fltStep):
			intLast += 1
		if bolBridgeable:
			var intBack: int = intFirst
			while intBack - 1 >= 0 and intLast - intBack < intLimit and _line_wet(objData, vc2FullA, vc2Dir, float(intBack - 1) * fltStep):
				intBack -= 1
			intFirst = intBack
			while float(intLast + 1) * fltStep <= fltFullLen and intLast - intFirst < intLimit \
					and _line_wet(objData, vc2FullA, vc2Dir, float(intLast + 1) * fltStep):
				intLast += 1
			bolOpen = intFirst - 1 < 0 or float(intLast + 1) * fltStep > fltFullLen or intLast - intFirst >= intLimit
		var fltFrom: float = _shore_on_line(objData, vc2FullA, vc2Dir, float(intFirst - 1) * fltStep, float(intFirst) * fltStep)
		var fltTo: float = _shore_on_line(objData, vc2FullA, vc2Dir, float(intLast + 1) * fltStep, float(intLast) * fltStep)
		var intKind: int = 0
		if bolBridgeable and not bolOpen and fltTo - fltFrom <= fltMaxSpan:
			var vc2LandA: Vector2 = vc2FullA + vc2Dir * (fltFrom - 2.0)
			var vc2LandB: Vector2 = vc2FullA + vc2Dir * (fltTo + 2.0)
			if cell_builds(cell_at(objData.fltOriginX + vc2LandA.x, objData.fltOriginZ + vc2LandA.y)) \
					and cell_builds(cell_at(objData.fltOriginX + vc2LandB.x, objData.fltOriginZ + vc2LandB.y)) \
					and _dry_beyond(objData, vc2FullA, vc2Dir, fltFullLen, fltFrom, -1.0, bolAvenue) \
					and _dry_beyond(objData, vc2FullA, vc2Dir, fltFullLen, fltTo, 1.0, bolAvenue):
				intKind = CityCellData.Deck.BRIDGE
				var vc2Mid: Vector2 = vc2FullA + vc2Dir * ((fltFrom + fltTo) * 0.5)
				if fltTo - fltFrom >= resSettings.fltFloatingBridgeMin and objRegion.is_lake(objData.fltOriginX + vc2Mid.x, objData.fltOriginZ + vc2Mid.y):
					intKind = CityCellData.Deck.FLOATING
		if fltTo > fltU0 and fltFrom < fltU1:
			arrOut.append(Vector3(fltFrom, fltTo, float(intKind)))
		intK = maxi(intLast, intK) + 1
	return arrOut


## True if the line stays dry for FLT_ISLAND_ROAD past a bridge's landing at fltAt (going
## fltSign along it), or until the line ends there (it carries on as another road). A bridge
## that would land on a spit or islet too small to have a road on it (Jyve, 2026-12-19: a
## stub of bridge standing out from the shore) isn't built. Asks only the line, so every
## cell decides the same.
func _dry_beyond(objData: CityCellData, vc2FullA: Vector2, vc2Dir: Vector2, fltFullLen: float, fltAt: float, fltSign: float, bolAvenue: bool) -> bool:
	var fltD: float = 5.0
	while fltD <= FLT_ISLAND_ROAD:
		var fltU: float = fltAt + fltSign * fltD
		if fltU < 0.0 or fltU > fltFullLen:
			# A diagonal avenue goes on past the line's end as another district's road. An
			# arterial's line stops at a border junction, so a bridge landing less than the
			# island length from it would land on a spit with no road on (Jyve, 2026-12-22).
			return bolAvenue
		if _line_wet(objData, vc2FullA, vc2Dir, fltU):
			return false
		fltD += FLT_WATER_STEP
	return true


## How far to pull a road's end back from the water (vc2Out points from the road towards it)
## so both its edges, and the shore park's width on past its end, are dry: in 2 m steps, up
## to fltMax (more than fltMax: nothing of it is far enough from the water).
func _dead_end_pullback(objData: CityCellData, vc2End: Vector2, vc2Out: Vector2, fltHalf: float, fltMax: float) -> float:
	var vc2Side: Vector2 = Vector2(-vc2Out.y, vc2Out.x) * fltHalf
	var vc2Ahead: Vector2 = vc2Out * maxf(resSettings.fltShoreParkWidth, 0.0)
	var fltT: float = 0.0
	while fltT <= fltMax:
		var vc2P: Vector2 = vc2End - vc2Out * fltT
		if not _wet_local(objData, vc2P + vc2Side) and not _wet_local(objData, vc2P - vc2Side) \
				and not _wet_local(objData, vc2P + vc2Side + vc2Ahead) and not _wet_local(objData, vc2P - vc2Side + vc2Ahead):
			return fltT
		fltT += 2.0
	return fltMax + 1.0


func _line_wet(objData: CityCellData, vc2FullA: Vector2, vc2Dir: Vector2, fltU: float) -> bool:
	var vc2P: Vector2 = vc2FullA + vc2Dir * fltU
	return objRegion.is_water(objData.fltOriginX + vc2P.x, objData.fltOriginZ + vc2P.y)


## Where the shore is between a dry spot and a wet spot on a line (metres along it), to about
## half a metre.
func _shore_on_line(objData: CityCellData, vc2FullA: Vector2, vc2Dir: Vector2, fltDry: float, fltWet: float) -> float:
	var fltA: float = fltDry
	var fltB: float = fltWet
	for intI: int in range(5):
		var fltMid: float = (fltA + fltB) * 0.5
		if _line_wet(objData, vc2FullA, vc2Dir, fltMid):
			fltB = fltMid
		else:
			fltA = fltMid
	return (fltA + fltB) * 0.5
