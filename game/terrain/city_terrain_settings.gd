class_name CityTerrainSettings
extends NoiseTerrainSettings
## The city's ground (DESIGN.md 3.6, 3.7): NoisyTerrain's settings with its height function
## replaced. Heights come from the world position, the seed and the region only, so any spot
## can be asked in any order on any thread (after prepare()).
##
## - Inside the city and the land bands: the region's base ground (0) plus gentle hills
##   (fltHillHeight over fltHillSize) and small bumps (fltBumpHeight over fltBumpSize), faded in from fltHillsStartAt to
##   fltHillsFullAt and faded out towards water, so shores stay level with the water and the
##   sea walls and bridges keep working.
## - Mountain bands: the region's foothills and mountains (CityRegion.mountain_height) with
##   NoisyTerrain's own ridge noise on top.
## - Mountain lakes (CityMountainLakes): dug into all of that, each at its own height.
## - Pits, mounds, canyons and mesas (CityLandforms): the ones streets cross are part of the hills, the others lie on top of all that.
## - Road grades (M4): the hills are cut back wherever they are steeper than the preset's
##   fltRoadGradeMax, so roads, which lie on the ground, never need their own cuttings.
## - Water: 0, like flat land, so meshes that sit on the shoreline (sea walls, footpaths) are
##   never pulled down. The far ground will need a real bed (not done yet).

## Shore fade: no hills within FLT_SHORE_NEAR of water, full hills beyond FLT_SHORE_FAR.
const FLT_SHORE_NEAR: float = 60.0
const FLT_SHORE_FAR: float = 450.0
## The shore distance is worked out on a grid this size and blended between its corners.
const FLT_SHORE_GRID: float = 100.0
const ARR_SHORE_RADII: Array[float] = [60.0, 150.0, 300.0, 450.0]
const INT_SHORE_CACHE_MAX: int = 40000
## The grade limit is worked out on a grid this size (metres) and blended between.
const FLT_GRADE_GRID: float = 50.0
const INT_GRADE_CACHE_MAX: int = 60000
## The grade limit looks at most this many grid steps round a point: enough for 150 m hills at about 5%.
const INT_GRADE_STEPS_MOST: int = 64
## The ground goes no lower than this, just over the water, where there is water within FLT_DRY_NEAR: a district by the shore has
## water under all of it. From FLT_DRY_FAR it may be as deep as it likes.
const FLT_DRY_FLOOR: float = -1.0
const FLT_DRY_NEAR: float = 650.0
const FLT_DRY_FAR: float = 1050.0

var objRegion: CityRegion
var noiHill: FastNoiseLite = FastNoiseLite.new()
var noiRipple: FastNoiseLite = FastNoiseLite.new()
var bolShoreCheck: bool = false
var dicShore: Dictionary = {}
## The same for how deep the ground may go.
var dicDry: Dictionary = {}
var objShoreMutex: Mutex = Mutex.new()
## Grid point -> the hills there before and after the grade limit.
var dicHillRaw: Dictionary = {}
var dicHillGraded: Dictionary = {}
var objGradeMutex: Mutex = Mutex.new()
## Grid steps round a point, nearest first: x, y the step, z its length in metres. Far
## enough for the tallest hill at the gentlest grade.
var arrGradeSteps: Array[Vector3] = []
## The lakes up in the mountains (shared by the per-thread copies).
var objLakes: CityMountainLakes = CityMountainLakes.new()


## Call on the main thread, once, before asking for heights. resRegion: the city's region.
func setup(resRegion: CityRegion, intCitySeed: int) -> void:
	objRegion = resRegion
	intSeed = intCitySeed
	fltSeaLevel = resRegion.resPreset.fltWaterLevel
	prepare() # Runs straight through: there are no height-map overrides to wait for.
	for arrPair: Array in [[noiHill, 21, resRegion.resPreset.fltHillSize, 3], [noiRipple, 22, resRegion.resPreset.fltBumpSize, 2]]:
		var noiIn: FastNoiseLite = arrPair[0]
		noiIn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noiIn.seed = intSeed * 37 + int(arrPair[1]) * 1013
		noiIn.frequency = 1.0 / maxf(float(arrPair[2]), 10.0)
		noiIn.fractal_type = FastNoiseLite.FRACTAL_FBM
		noiIn.fractal_octaves = int(arrPair[3])
	bolShoreCheck = _may_have_water(resRegion.resPreset)
	_make_grade_steps()
	set_levels(resRegion.resPreset.fltRoadGradeMax)
	objLakes.setup(resRegion, intCitySeed)


## The water changed (a lake dug or filled): forget the shore distances and mountain lakes.
func clear_shore_cache() -> void:
	objShoreMutex.lock()
	dicShore.clear()
	dicDry.clear()
	objShoreMutex.unlock()
	objGradeMutex.lock()
	dicHillRaw.clear()
	dicHillGraded.clear()
	objGradeMutex.unlock()
	objLakes.clear()


func _may_have_water(resPreset: CityRegionPreset) -> bool:
	if resPreset.resLandCurve != null or resPreset.fltLakeChance > 0.0 or not resPreset.arrWaterOverrides.is_empty() or not objRegion.arrWater.is_empty():
		return true
	for resEdge: CityRegionEdge in resPreset.edges():
		if resEdge.fltWaterAt > 0.0:
			return true
	return false


## The ground height at world x, z (the NoisyTerrain hook).
func _noise_height(fltX: float, fltZ: float) -> float:
	return _height_of(fltX, fltZ, true)


## The ground for the far horizon (CityFarGround): the same without the road grade limit,
## which is too costly to work out over kilometres and can't be told apart from there.
func far_height(fltX: float, fltZ: float) -> float:
	return _height_of(fltX, fltZ, false)


func _height_of(fltX: float, fltZ: float, bolGraded: bool) -> float:
	return objLakes.shape(self, fltX, fltZ, dry_height(fltX, fltZ, bolGraded))


## The ground before the mountain lakes are dug (which CityMountainLakes places by it).
func dry_height(fltX: float, fltZ: float, bolGraded: bool) -> float:
	var vc4S: Vector4 = objRegion.sample_packed(fltX, fltZ)
	if vc4S.x > 0.5:
		return 0.0
	var fltOut: float = graded_hills(fltX, fltZ) if bolGraded else hills(fltX, fltZ) * _shore_factor(fltX, fltZ)
	var objForms: CityLandforms = objRegion.objForms
	if not objForms.arrStreets.is_empty():
		fltOut = lerpf(fltOut, objForms.streets(fltX, fltZ, fltOut, objRegion.resPreset.fltRoadGradeMax), _shore_factor(fltX, fltZ))
	var fltMountain: float = objRegion.mountain_height(fltX, fltZ)
	if fltMountain > 0.0:
		var fltRidge: float = noiRidge.get_noise_2d(fltX, fltZ) * 0.5 + 0.5
		fltOut += fltMountain * (0.6 + 0.4 * fltRidge * fltRidge * fltRidgeAmount)
	if objForms.is_empty():
		return fltOut
	return with_open(fltX, fltZ, fltOut, _shore_factor(fltX, fltZ))


## The ground with the landforms that no street crosses, and dry wherever there is water about. fltShore: as _shore_factor has it.
func with_open(fltX: float, fltZ: float, fltGround: float, fltShore: float) -> float:
	var objForms: CityLandforms = objRegion.objForms
	var fltOut: float = fltGround
	if not objForms.arrOpen.is_empty():
		fltOut = objForms.open(fltX, fltZ, fltOut)
	if objForms.has_wild():
		fltOut = objForms.wild(objRegion, fltX, fltZ, fltOut)
	fltOut = lerpf(fltGround, fltOut, fltShore)
	if fltOut < FLT_DRY_FLOOR and bolShoreCheck:
		fltOut = lerpf(FLT_DRY_FLOOR, fltOut, _dry_factor(fltX, fltZ))
	return fltOut


## Works out how high the hills are at the middle of each landform with streets, which its depth counts from. fltGrade: the steepest road.
func set_levels(fltGrade: float) -> void:
	var objForms: CityLandforms = objRegion.objForms
	for intI: int in objForms.arrStreets.size():
		var resForm: CityLandform = objForms.arrStreets[intI]
		var fltBest: float = hills(resForm.fltX, resForm.fltZ) * _shore_factor(resForm.fltX, resForm.fltZ)
		if fltGrade > 0.0:
			var fltReach: float = fltBest / fltGrade
			var intReach: int = mini(ceili(fltReach / FLT_SHORE_GRID), INT_GRADE_STEPS_MOST)
			for intZ: int in range(-intReach, intReach + 1):
				for intX: int in range(-intReach, intReach + 1):
					var vc2Off: Vector2 = Vector2(intX, intZ) * FLT_SHORE_GRID
					var fltRise: float = vc2Off.length() * fltGrade
					if fltRise < fltBest:
						fltBest = minf(fltBest, hills(resForm.fltX + vc2Off.x, resForm.fltZ + vc2Off.y) * _shore_factor(resForm.fltX + vc2Off.x, resForm.fltZ + vc2Off.y) + fltRise)
		objForms.pckLevels[intI] = fltBest
		objForms.pckLowest[intI] = -INF
		if bolShoreCheck and resForm.goes_down():
			for intZ: int in range(-5, 6):
				for intX: int in range(-5, 6):
					var vc2In: Vector2 = Vector2(float(intX) * resForm.fltLong, float(intZ) * resForm.fltWide) * 0.1
					var vc2At: Vector2 = vc2In.rotated(deg_to_rad(resForm.fltTurn)) + Vector2(resForm.fltX, resForm.fltZ)
					if _dry_factor(vc2At.x, vc2At.y) < 0.99:
						objForms.pckLowest[intI] = FLT_DRY_FLOOR - (FLT_DRY_FAR - FLT_DRY_NEAR) * 0.4 * maxf(fltGrade, 0.04)


## The hills with the shore fade and the road grade limit, metres.
func graded_hills(fltX: float, fltZ: float) -> float:
	if objRegion.resPreset.fltRoadGradeMax <= 0.0:
		return hills(fltX, fltZ) * _shore_factor(fltX, fltZ)
	var fltGx: float = fltX / FLT_GRADE_GRID
	var fltGz: float = fltZ / FLT_GRADE_GRID
	var intX0: int = floori(fltGx)
	var intZ0: int = floori(fltGz)
	var fltTx: float = fltGx - float(intX0)
	var fltA: float = lerpf(_graded_corner(intX0, intZ0), _graded_corner(intX0 + 1, intZ0), fltTx)
	var fltB: float = lerpf(_graded_corner(intX0, intZ0 + 1), _graded_corner(intX0 + 1, intZ0 + 1), fltTx)
	return lerpf(fltA, fltB, fltGz - float(intZ0))


## The highest a grid point may stand: no more than the grade above any other point's hill
## plus the way there. Only ever lowers, never below 0, and depends on nothing but the spot,
## so any cell asked in any order gets the same ground.
func _graded_corner(intGx: int, intGz: int) -> float:
	var vc2Key: Vector2i = Vector2i(intGx, intGz)
	objGradeMutex.lock()
	var varCached: Variant = dicHillGraded.get(vc2Key)
	objGradeMutex.unlock()
	if varCached != null:
		return varCached
	var fltGrade: float = objRegion.resPreset.fltRoadGradeMax
	var fltBest: float = _raw_corner(intGx, intGz)
	for vc3Step: Vector3 in arrGradeSteps:
		# Hills are never below 0, so from here out no point can pull this one lower.
		var fltRise: float = vc3Step.z * fltGrade
		if fltRise >= fltBest:
			break
		fltBest = minf(fltBest, _raw_corner(intGx + int(vc3Step.x), intGz + int(vc3Step.y)) + fltRise)
	objGradeMutex.lock()
	if dicHillGraded.size() > INT_GRADE_CACHE_MAX:
		dicHillGraded.clear()
	dicHillGraded[vc2Key] = fltBest
	objGradeMutex.unlock()
	return fltBest


func _raw_corner(intGx: int, intGz: int) -> float:
	var vc2Key: Vector2i = Vector2i(intGx, intGz)
	objGradeMutex.lock()
	var varCached: Variant = dicHillRaw.get(vc2Key)
	objGradeMutex.unlock()
	if varCached != null:
		return varCached
	var fltX: float = float(intGx) * FLT_GRADE_GRID
	var fltZ: float = float(intGz) * FLT_GRADE_GRID
	var fltOut: float = 0.0
	if not objRegion.is_water(fltX, fltZ):
		fltOut = hills(fltX, fltZ) * _shore_factor(fltX, fltZ)
	objGradeMutex.lock()
	if dicHillRaw.size() > INT_GRADE_CACHE_MAX:
		dicHillRaw.clear()
	dicHillRaw[vc2Key] = fltOut
	objGradeMutex.unlock()
	return fltOut


func _make_grade_steps() -> void:
	arrGradeSteps.clear()
	var resPreset: CityRegionPreset = objRegion.resPreset
	if resPreset.fltRoadGradeMax <= 0.0:
		return
	var fltReach: float = (resPreset.fltHillHeight + resPreset.fltBumpHeight) / resPreset.fltRoadGradeMax
	var intReach: int = mini(ceili(fltReach / FLT_GRADE_GRID), INT_GRADE_STEPS_MOST)
	for intZ: int in range(-intReach, intReach + 1):
		for intX: int in range(-intReach, intReach + 1):
			var fltD: float = Vector2(intX, intZ).length() * FLT_GRADE_GRID
			if fltD > 0.0 and fltD <= fltReach + FLT_GRADE_GRID:
				arrGradeSteps.append(Vector3(intX, intZ, fltD))
	arrGradeSteps.sort_custom(func(vc3A: Vector3, vc3B: Vector3) -> bool: return vc3A.z < vc3B.z)


## The hills alone (no shore fade), metres: from 0 up to fltHillHeight plus the small bumps. Never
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
	var fltRipple: float = clampf(noiRipple.get_noise_2d(fltX, fltZ) * 0.5 + 0.5, 0.0, 1.0) * resPreset.fltBumpHeight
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


## 0 with water near, 1 well away from it: how much of its depth below the water the ground may have.
func _dry_factor(fltX: float, fltZ: float) -> float:
	var fltGx: float = fltX / FLT_SHORE_GRID
	var fltGz: float = fltZ / FLT_SHORE_GRID
	var intX0: int = floori(fltGx)
	var intZ0: int = floori(fltGz)
	var fltTx: float = fltGx - float(intX0)
	var fltA: float = lerpf(_dry_corner(intX0, intZ0), _dry_corner(intX0 + 1, intZ0), fltTx)
	var fltB: float = lerpf(_dry_corner(intX0, intZ0 + 1), _dry_corner(intX0 + 1, intZ0 + 1), fltTx)
	return lerpf(fltA, fltB, fltGz - float(intZ0))


func _dry_corner(intGx: int, intGz: int) -> float:
	var vc2Key: Vector2i = Vector2i(intGx, intGz)
	objShoreMutex.lock()
	var varCached: Variant = dicDry.get(vc2Key)
	objShoreMutex.unlock()
	if varCached != null:
		return varCached
	var fltX: float = float(intGx) * FLT_SHORE_GRID
	var fltZ: float = float(intGz) * FLT_SHORE_GRID
	var fltNear: float = 0.0 if objRegion.is_water(fltX, fltZ) else FLT_DRY_FAR
	var fltRadius: float = 130.0
	while fltRadius < fltNear:
		var intCount: int = ceili(TAU * fltRadius / 200.0)
		for intK: int in range(intCount):
			var fltAng: float = float(intK) * TAU / float(intCount)
			if objRegion.is_water(fltX + cos(fltAng) * fltRadius, fltZ + sin(fltAng) * fltRadius):
				fltNear = fltRadius
				break
		fltRadius += 130.0
	var fltOut: float = smoothstep(FLT_DRY_NEAR, FLT_DRY_FAR, fltNear)
	objShoreMutex.lock()
	if dicDry.size() > INT_SHORE_CACHE_MAX:
		dicDry.clear()
	dicDry[vc2Key] = fltOut
	objShoreMutex.unlock()
	return fltOut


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
