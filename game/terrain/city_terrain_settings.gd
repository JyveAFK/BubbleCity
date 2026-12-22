class_name CityTerrainSettings
extends NoiseTerrainSettings
## The city's ground (DESIGN.md 3.6, 3.7): NoisyTerrain's settings with its height function
## replaced. Heights come from the world position, the seed and the region only, so any spot
## can be asked in any order on any thread (after prepare()).
##
## - Inside the city and the land bands: the region's base ground (0) plus gentle hills
##   (fltHillHeight over fltHillSize) and a small ripple, faded in from fltHillsStartAt to
##   fltHillsFullAt and faded out towards water, so shores stay level with the water and the
##   sea walls and bridges keep working.
## - Mountain bands: the region's foothills and mountains (CityRegion.mountain_height) with
##   NoisyTerrain's own ridge noise on top.
## - Water: 0, like flat land, so meshes that sit on the shoreline (sea walls, footpaths) are
##   never pulled down. The far ground will need a real bed (not done yet).

## The ripple on top of the hills: metres tall and across.
const FLT_RIPPLE_HEIGHT: float = 6.0
const FLT_RIPPLE_SIZE: float = 600.0
## Shore fade: no hills within FLT_SHORE_NEAR of water, full hills beyond FLT_SHORE_FAR.
const FLT_SHORE_NEAR: float = 60.0
const FLT_SHORE_FAR: float = 450.0
## The shore distance is worked out on a grid this size and blended between its corners.
const FLT_SHORE_GRID: float = 100.0
const ARR_SHORE_RADII: Array[float] = [60.0, 150.0, 300.0, 450.0]
const INT_SHORE_CACHE_MAX: int = 40000

var objRegion: CityRegion
var noiHill: FastNoiseLite = FastNoiseLite.new()
var noiRipple: FastNoiseLite = FastNoiseLite.new()
var bolShoreCheck: bool = false
var dicShore: Dictionary = {}
var objShoreMutex: Mutex = Mutex.new()


## Call on the main thread, once, before asking for heights. resRegion: the city's region.
func setup(resRegion: CityRegion, intCitySeed: int) -> void:
	objRegion = resRegion
	intSeed = intCitySeed
	fltSeaLevel = resRegion.resPreset.fltWaterLevel
	prepare() # Runs straight through: there are no height-map overrides to wait for.
	for arrPair: Array in [[noiHill, 21, resRegion.resPreset.fltHillSize, 3], [noiRipple, 22, FLT_RIPPLE_SIZE, 2]]:
		var noiIn: FastNoiseLite = arrPair[0]
		noiIn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noiIn.seed = intSeed * 37 + int(arrPair[1]) * 1013
		noiIn.frequency = 1.0 / maxf(float(arrPair[2]), 10.0)
		noiIn.fractal_type = FastNoiseLite.FRACTAL_FBM
		noiIn.fractal_octaves = int(arrPair[3])
	bolShoreCheck = _may_have_water(resRegion.resPreset)


## The water changed (a lake dug or filled): forget the shore distances.
func clear_shore_cache() -> void:
	objShoreMutex.lock()
	dicShore.clear()
	objShoreMutex.unlock()


func _may_have_water(resPreset: CityRegionPreset) -> bool:
	if resPreset.fltLakeChance > 0.0 or not resPreset.arrWaterOverrides.is_empty() or not objRegion.arrWater.is_empty():
		return true
	for resEdge: CityRegionEdge in resPreset.edges():
		if resEdge.fltWaterAt > 0.0:
			return true
	return false


## The ground height at world x, z (the NoisyTerrain hook).
func _noise_height(fltX: float, fltZ: float) -> float:
	var vc4S: Vector4 = objRegion.sample_packed(fltX, fltZ)
	if vc4S.x > 0.5:
		return 0.0
	var fltOut: float = hills(fltX, fltZ) * _shore_factor(fltX, fltZ)
	var fltMountain: float = objRegion.mountain_height(fltX, fltZ)
	if fltMountain > 0.0:
		var fltRidge: float = noiRidge.get_noise_2d(fltX, fltZ) * 0.5 + 0.5
		fltOut += fltMountain * (0.6 + 0.4 * fltRidge * fltRidge * fltRidgeAmount)
	return fltOut


## The hills alone (no shore fade), metres: from 0 up to fltHillHeight plus the ripple. Never
## below 0, so hills can't dip under the water (a shore district's water lies under all of it)
## or under the far ground plane. Faded in from the preset's fltHillsStartAt to fltHillsFullAt from the start.
func hills(fltX: float, fltZ: float) -> float:
	var resPreset: CityRegionPreset = objRegion.resPreset
	var fltFade: float = 1.0
	if resPreset.fltHillsFullAt > resPreset.fltHillsStartAt:
		var fltR: float = sqrt(fltX * fltX + fltZ * fltZ)
		fltFade = smoothstep(resPreset.fltHillsStartAt, resPreset.fltHillsFullAt, fltR)
	elif resPreset.fltHillsStartAt > 0.0:
		var fltR2: float = sqrt(fltX * fltX + fltZ * fltZ)
		fltFade = 1.0 if fltR2 >= resPreset.fltHillsStartAt else 0.0
	if fltFade <= 0.0:
		return 0.0
	var fltHill: float = clampf(noiHill.get_noise_2d(fltX, fltZ) * 0.5 + 0.5, 0.0, 1.0) * resPreset.fltHillHeight
	var fltRipple: float = clampf(noiRipple.get_noise_2d(fltX, fltZ) * 0.5 + 0.5, 0.0, 1.0) * FLT_RIPPLE_HEIGHT
	return (fltHill + fltRipple) * fltFade


## 0 beside water, 1 well away from it (1 everywhere if the region has no water).
func _shore_factor(fltX: float, fltZ: float) -> float:
	if not bolShoreCheck:
		return 1.0
	var fltGx: float = fltX / FLT_SHORE_GRID
	var fltGz: float = fltZ / FLT_SHORE_GRID
	var intX0: int = floori(fltGx)
	var intZ0: int = floori(fltGz)
	var fltTx: float = fltGx - float(intX0)
	var fltTz: float = fltGz - float(intZ0)
	var fltA: float = lerpf(_shore_corner(intX0, intZ0), _shore_corner(intX0 + 1, intZ0), fltTx)
	var fltB: float = lerpf(_shore_corner(intX0, intZ0 + 1), _shore_corner(intX0 + 1, intZ0 + 1), fltTx)
	return lerpf(fltA, fltB, fltTz)


func _shore_corner(intGx: int, intGz: int) -> float:
	var vc2Key: Vector2i = Vector2i(intGx, intGz)
	objShoreMutex.lock()
	var varCached: Variant = dicShore.get(vc2Key)
	objShoreMutex.unlock()
	if varCached != null:
		return varCached
	var fltX: float = float(intGx) * FLT_SHORE_GRID
	var fltZ: float = float(intGz) * FLT_SHORE_GRID
	var fltNear: float = FLT_SHORE_FAR
	if objRegion.is_water(fltX, fltZ):
		fltNear = 0.0
	else:
		for fltRadius: float in ARR_SHORE_RADII:
			if fltRadius >= fltNear:
				break
			for intK: int in range(8):
				var fltAng: float = float(intK) * TAU / 8.0
				if objRegion.is_water(fltX + cos(fltAng) * fltRadius, fltZ + sin(fltAng) * fltRadius):
					fltNear = fltRadius
					break
	var fltOut: float = smoothstep(FLT_SHORE_NEAR, FLT_SHORE_FAR, fltNear)
	objShoreMutex.lock()
	if dicShore.size() > INT_SHORE_CACHE_MAX:
		dicShore.clear()
	dicShore[vc2Key] = fltOut
	objShoreMutex.unlock()
	return fltOut
