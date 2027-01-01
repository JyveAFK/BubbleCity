class_name CityLandforms
extends RefCounted
## The pits, mounds, canyons and mesas of a map, as changes to the ground (terrain editor part two; Jyve, 2027-01-01). Two sorts:
##
## - Placed ones (CityLandform): with streets over them they are worked into the hills under the map's steepest road (streets()); the others
##   are cut into or put on the finished ground (open()), and CityRegion has no city there.
## - Scattered canyons and mesas in open country, plains and desert well away from city, farms and water, from NoisyTerrain
##   (wild()). Both have cliffs in layers of rock.
##
## Made by CityRegion, which has it as objForms. Nothing in it changes after that, so any thread may ask. CityTerrainSettings keeps the ground
## dry near water (its dry_floor).

## Scattered ones: from one mesa to the next, across one bend of a canyon, how wide canyon floors are, and the layers of rock, metres.
const FLT_MESA_SCALE: float = 2600.0
const FLT_CANYON_SCALE: float = 5000.0
const FLT_CANYON_WIDE: float = 110.0
const FLT_LAYER: float = 45.0
## Higher: more of the open country has mesas.
const FLT_MESA_SHARE: float = 0.3
## How steep canyon walls are on average, before they are cut into layers.
const FLT_CANYON_WALL: float = 1.2
## How far into open country they begin, and have all the room they want, metres.
const FLT_WILD_FROM: float = 200.0
const FLT_WILD_FULL: float = 1400.0
## Not up in the mountains: gone where those lift the ground from the first to the second, metres.
const FLT_MOUNTAIN_FROM: float = 100.0
const FLT_MOUNTAIN_TO: float = 250.0
## None this near where highways run, and all the room they want from there, metres.
const FLT_LOOPS_FROM: float = 700.0
const FLT_LOOPS_FULL: float = 1400.0
const FLT_AWAY_GRID: float = 200.0
const INT_AWAY_MOST: int = 60000
## The city ends this far before the rim of an open one, metres.
const FLT_CITY_CLEAR: float = 30.0

var arrStreets: Array[CityLandform] = []
var arrOpen: Array[CityLandform] = []
## For each of arrStreets, the height of the hills at its middle: set by CityTerrainSettings before any height is asked for.
var pckLevels: PackedFloat32Array = PackedFloat32Array()
## And the lowest it may go there, metres: near water not far below it, or the way back up to the shore would be too steep for a street.
var pckLowest: PackedFloat32Array = PackedFloat32Array()
## How far a spot is from the nearest highway or giant wall (CityLayout.loops_away): the scattered ones stay away from those, or a deck would
## be lifted over a mesa for kilometres. Asked every FLT_AWAY_GRID metres and kept.
var cbLoopsAway: Callable = Callable()
var dicAway: Dictionary[Vector2i, float] = {}
var objAwayMutex: Mutex = Mutex.new()
var fltCanyonDepth: float = 0.0
var fltMesaHeight: float = 0.0
var noiEdge: FastNoiseLite
var noiWind: FastNoiseLite
var noiMesa: FastNoiseLite
var noiMesaEdge: FastNoiseLite
var noiCanyon: FastNoiseLite


func _init(resPreset: CityRegionPreset, intSeed: int) -> void:
	for resForm: CityLandform in resPreset.arrLandforms:
		if resForm == null:
			continue
		if resForm.has_streets():
			arrStreets.append(resForm)
		else:
			arrOpen.append(resForm)
	pckLevels.resize(arrStreets.size())
	pckLowest.resize(arrStreets.size())
	pckLowest.fill(-INF)
	fltCanyonDepth = resPreset.fltCanyonDepth
	fltMesaHeight = resPreset.fltMesaHeight
	noiEdge = CityRegion._noise(intSeed, 31, 3)
	noiWind = CityRegion._noise(intSeed, 32, 2)
	noiMesa = CityRegion._noise(intSeed, 33, 2)
	noiMesaEdge = CityRegion._noise(intSeed, 34, 3)
	noiCanyon = CityRegion._noise(intSeed, 35, 3)
	noiCanyon.fractal_gain = 0.4 # Fewer small loops, which would be round pits.


func is_empty() -> bool:
	return arrStreets.is_empty() and arrOpen.is_empty() and not has_wild()


func has_wild() -> bool:
	return fltCanyonDepth > 0.0 or fltMesaHeight > 0.0


# ---------------------------------------------------------------- with streets

## The hills (fltHill metres there) with the pits and mounds that streets cross. fltLimit: the map's steepest road (0: none).
## A pit is the lower of two slopes that both keep the limit, and a mound the higher, so the ground keeps it too.
func streets(fltX: float, fltZ: float, fltHill: float, fltLimit: float) -> float:
	var fltOut: float = fltHill
	for intI: int in arrStreets.size():
		var resForm: CityLandform = arrStreets[intI]
		var fltSign: float = -1.0 if resForm.goes_down() else 1.0
		var fltIn: float = resForm.inward(resForm.to_local(fltX, fltZ))
		var fltSteep: float = minf(resForm.fltSteep, fltLimit) if fltLimit > 0.0 else resForm.fltSteep
		var fltTo: float = pckLevels[intI] + fltSign * (minf(fltIn * fltSteep, resForm.fltHeight) if fltIn > 0.0 else fltIn * maxf(fltLimit, fltSteep))
		fltOut = minf(fltOut, maxf(fltTo, pckLowest[intI])) if fltSign < 0.0 else maxf(fltOut, fltTo)
	return fltOut


# ---------------------------------------------------------------- without a city

## Whether an open one keeps the city away from here.
func is_open(fltX: float, fltZ: float) -> bool:
	for resForm: CityLandform in arrOpen:
		if _inward(resForm, fltX, fltZ) > -FLT_CITY_CLEAR:
			return true
	return false


## Metres in from an open one's rim, which is uneven; a canyon winds as well.
func _inward(resForm: CityLandform, fltX: float, fltZ: float) -> float:
	if absf(fltX - resForm.fltX) > resForm.reach() or absf(fltZ - resForm.fltZ) > resForm.reach():
		return -INF
	var vc2At: Vector2 = resForm.to_local(fltX, fltZ)
	var fltThin: float = minf(resForm.fltLong, resForm.fltWide)
	if resForm.intKind == CityLandform.Kind.CANYON:
		vc2At.y += noiWind.get_noise_2d((vc2At.x + resForm.fltX) / (resForm.fltWide * 4.0 + 200.0), resForm.fltZ * 0.01) * minf(resForm.fltLong * 0.15, resForm.fltWide * 1.5)
	var fltIn: float = resForm.inward(vc2At)
	fltIn += CityRegion.noise_at(noiEdge, fltX, fltZ, maxf(fltThin * 0.5, 60.0)) * fltThin * 0.12
	return minf(fltIn, sqrt(fltX * fltX + fltZ * fltZ) - CityLandform.FLT_START_CLEAR)


## The ground (fltGround metres there) with the open ones.
func open(fltX: float, fltZ: float, fltGround: float) -> float:
	var fltOut: float = fltGround
	for resForm: CityLandform in arrOpen:
		var fltIn: float = _inward(resForm, fltX, fltZ)
		if fltIn <= 0.0:
			continue
		var fltBy: float = minf(fltIn * resForm.fltSteep, resForm.fltHeight)
		match resForm.intKind:
			CityLandform.Kind.PIT:
				fltOut -= fltBy
			CityLandform.Kind.MOUND:
				# Round on top.
				var fltT: float = fltBy / resForm.fltHeight
				fltOut += resForm.fltHeight * fltT * (2.0 - fltT) * 0.5 + fltBy * 0.5
			CityLandform.Kind.CANYON:
				fltOut -= resForm.fltHeight - layered(resForm.fltHeight - fltBy, _layer_of(resForm))
			CityLandform.Kind.MESA:
				fltOut += layered(fltBy, _layer_of(resForm))
	return fltOut


## How thick its layers of rock are: a whole number of them in its height, so its top or floor is level.
static func _layer_of(resForm: CityLandform) -> float:
	return resForm.fltHeight / maxf(roundf(resForm.fltHeight / FLT_LAYER), 1.0)


# ---------------------------------------------------------------- scattered

## How much room there is for scattered ones: 0 none, 1 plenty.
func wild_room(objRegion: CityRegion, fltX: float, fltZ: float) -> float:
	var fltRoom: float = smoothstep(FLT_WILD_FROM, FLT_WILD_FULL, objRegion.wild_into(fltX, fltZ))
	if fltRoom <= 0.0:
		return 0.0
	fltRoom *= smoothstep(FLT_LOOPS_FROM, FLT_LOOPS_FULL, _loops_away(fltX, fltZ))
	if fltRoom <= 0.0:
		return 0.0
	return fltRoom * (1.0 - smoothstep(FLT_MOUNTAIN_FROM, FLT_MOUNTAIN_TO, objRegion.mountain_height(fltX, fltZ)))


func _loops_away(fltX: float, fltZ: float) -> float:
	if not cbLoopsAway.is_valid():
		return INF
	var vc2At: Vector2 = Vector2(fltX, fltZ) / FLT_AWAY_GRID
	var vc2iAt: Vector2i = Vector2i(vc2At.floor())
	var vc2Part: Vector2 = vc2At - vc2At.floor()
	return lerpf(lerpf(_away_corner(vc2iAt), _away_corner(vc2iAt + Vector2i(1, 0)), vc2Part.x),
		lerpf(_away_corner(vc2iAt + Vector2i(0, 1)), _away_corner(vc2iAt + Vector2i(1, 1)), vc2Part.x), vc2Part.y)


func _away_corner(vc2iAt: Vector2i) -> float:
	objAwayMutex.lock()
	var fltOut: float = dicAway.get(vc2iAt, -1.0)
	objAwayMutex.unlock()
	if fltOut >= 0.0:
		return fltOut
	fltOut = minf(cbLoopsAway.call(float(vc2iAt.x) * FLT_AWAY_GRID, float(vc2iAt.y) * FLT_AWAY_GRID), 1.0e6)
	objAwayMutex.lock()
	if dicAway.size() > INT_AWAY_MOST:
		dicAway.clear()
	dicAway[vc2iAt] = fltOut
	objAwayMutex.unlock()
	return fltOut


## The ground with the scattered mesas and canyons.
func wild(objRegion: CityRegion, fltX: float, fltZ: float, fltGround: float) -> float:
	var fltRoom: float = wild_room(objRegion, fltX, fltZ)
	if fltRoom <= 0.0:
		return fltGround
	var fltOut: float = fltGround
	if fltMesaHeight > 0.0:
		var fltMesa: float = _mesa_place(fltX, fltZ, fltRoom)
		var fltIs: float = smoothstep(0.42, 0.52, fltMesa)
		if fltIs > 0.0:
			fltOut = lerpf(fltOut, layered(fltOut + smoothstep(0.42, 0.85, fltMesa) * fltMesaHeight, FLT_LAYER), fltIs)
	if fltCanyonDepth > 0.0:
		# Towards the edge of the open country the floor climbs until it meets the ground.
		var fltBottom: float = fltGround - fltCanyonDepth * fltRoom
		if fltBottom < fltOut:
			var fltWall: float = fltBottom + layered(maxf(_canyon_away(fltX, fltZ) - FLT_CANYON_WIDE * 0.5, 0.0) * FLT_CANYON_WALL, FLT_LAYER)
			fltOut = minf(fltOut, fltWall)
	return fltOut


## Whether an open or scattered one is at, or within fltMargin metres of, a spot: no place for a village.
func is_rough(objRegion: CityRegion, fltX: float, fltZ: float, fltMargin: float) -> bool:
	if arrOpen.is_empty() and not has_wild():
		return false
	for intI: int in 9:
		var fltR: float = 0.0 if intI == 8 else fltMargin
		var fltAtX: float = fltX + cos(TAU * float(intI) / 8.0) * fltR
		var fltAtZ: float = fltZ + sin(TAU * float(intI) / 8.0) * fltR
		if is_open(fltAtX, fltAtZ) or absf(wild(objRegion, fltAtX, fltAtZ, 0.0)) > 1.0:
			return true
	return false


## Over 0.42 there is a mesa, higher the further over. With less room they get smaller and rarer, not lower, so they end in cliffs too.
func _mesa_place(fltX: float, fltZ: float, fltRoom: float) -> float:
	var fltOut: float = CityRegion.noise_at(noiMesa, fltX, fltZ, FLT_MESA_SCALE) * 0.9 + FLT_MESA_SHARE - (1.0 - fltRoom) * 0.5
	if fltOut < 0.35:
		return fltOut
	return fltOut + CityRegion.noise_at(noiMesaEdge, fltX, fltZ, FLT_MESA_SCALE * 0.25) * 0.08 * smoothstep(0.35, 0.45, fltOut)


## About how far the nearest canyon's middle is, metres. They follow the line where the noise is 0: the noise here, over how fast it changes.
func _canyon_away(fltX: float, fltZ: float) -> float:
	var fltHere: float = CityRegion.noise_at(noiCanyon, fltX, fltZ, FLT_CANYON_SCALE)
	var fltMost: float = 8.0 / FLT_CANYON_SCALE
	if absf(fltHere) > fltMost * (FLT_CANYON_WIDE * 0.5 + (fltCanyonDepth + FLT_LAYER) / FLT_CANYON_WALL + fltMesaHeight):
		return INF
	var vc2Change: Vector2 = Vector2(
		CityRegion.noise_at(noiCanyon, fltX + 60.0, fltZ, FLT_CANYON_SCALE) - CityRegion.noise_at(noiCanyon, fltX - 60.0, fltZ, FLT_CANYON_SCALE),
		CityRegion.noise_at(noiCanyon, fltX, fltZ + 60.0, FLT_CANYON_SCALE) - CityRegion.noise_at(noiCanyon, fltX, fltZ - 60.0, FLT_CANYON_SCALE)) / 120.0
	# Not less than a little, or a canyon would close where the noise is level.
	return absf(fltHere) / minf(sqrt(vc2Change.length_squared() + 0.1 / (FLT_CANYON_SCALE * FLT_CANYON_SCALE)), fltMost)


## A height cut into layers of rock fltLayer thick: going up, level ground, then a slope of fallen rock, then a cliff. Never more
## than it was, and the same at every whole layer.
static func layered(fltHeight: float, fltLayer: float) -> float:
	if not is_finite(fltHeight):
		return fltHeight
	var fltAt: float = fltHeight / fltLayer
	var fltWhole: float = floorf(fltAt)
	var fltPart: float = fltAt - fltWhole
	fltPart = 0.06 * fltPart + 0.34 * smoothstep(0.40, 0.88, fltPart) + 0.60 * smoothstep(0.76, 1.0, fltPart)
	return (fltWhole + fltPart) * fltLayer
