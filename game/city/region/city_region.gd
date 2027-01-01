class_name CityRegion
extends RefCounted
## The region layer (DESIGN.md 3.7): for any spot (world metres from the start, x east and z
## south), from the seed and the region values only: land or water, which band it is in and
## how far into it, and the city's density there. Asked about any spot in any order, on worker
## threads, so the endless streaming and the floating origin are unchanged. Water is known
## before districts and roads are laid out.
##
## Directions: north is -z, south +z, east +x, west -x. Positions are plain floats (64-bit in
## GDScript), so a spot a thousand kilometres out is as exact as one at the start.
##
## While the city is flat (M1 to M3) city land is at height 0 and the water sits at the
## preset's water level, a little below; heights, hills and mountains come with M4.

enum Band { CITY, FARMLAND, PLAINS, DESERT, MOUNTAINS, WATER }

const STR_BAND_NAMES: Array[String] = ["City", "Farmland", "Plains", "Desert", "Mountains", "Water"]
## North, south, east, west as (x, z) directions.
const ARR_DIRECTIONS: Array[Vector2] = [Vector2(0.0, -1.0), Vector2(0.0, 1.0), Vector2(1.0, 0.0), Vector2(-1.0, 0.0)]
## The size of the patches where towers cluster away from the start, metres.
const FLT_DENSITY_SCALE: float = 2600.0
## The size of the patches where one style (Eixample or gothic) wins, metres.
const FLT_STYLE_SCALE: float = 1800.0
## The size of the neighbourhoods that share a grid angle, metres.
const FLT_ANGLE_SCALE: float = 1600.0
## Mountains beside the sea take this far to reach their height, metres.
const FLT_SEA_SLOPE: float = 2000.0

var resPreset: CityRegionPreset
## Per direction (north, south, east, west): [start, band] pairs, nearest first.
var arrStarts: Array[Array] = []
## Per direction: the nearest land band's start (0: none), for the city to thin out ahead of it.
var arrFirstLand: Array[float] = []
var arrWater: Array[CityWaterOverride] = []
var noiEdge: FastNoiseLite
var noiDensity: FastNoiseLite
var noiStyle: FastNoiseLite
var noiAngle: FastNoiseLite
var noiLake: FastNoiseLite
var noiIsland: FastNoiseLite
## The land drawn as a line, if the preset has one: then there are no bands each way.
var objDrawn: CityDrawnLand
## The pits, mounds, canyons and mesas.
var objForms: CityLandforms
## Whether the open ones keep the city away. Not for the terrain editor's bare land, which looks at the map once and then moves them about.
var bolFormsClear: bool = true
var fltLakeCos: float = 1.0
var fltLakeSin: float = 0.0


## resPresetIn: the preset with the settings' overrides already applied. arrExtraWater: the
## settings' own water overrides (on top of the preset's). Call on the main thread: it reads
## the water shapes' textures.
func _init(resPresetIn: CityRegionPreset, intSeed: int, arrExtraWater: Array[CityWaterOverride]) -> void:
	resPreset = resPresetIn
	if resPreset.resLandCurve != null:
		objDrawn = CityDrawnLand.new(resPreset.resLandCurve, intSeed)
	for resEdge: CityRegionEdge in resPreset.edges():
		var arrS: Array[Vector2] = resEdge.starts()
		arrStarts.append(arrS)
		var fltFirst: float = 0.0
		for vc2S: Vector2 in arrS:
			if int(vc2S.y) != Band.WATER:
				fltFirst = vc2S.x
				break
		arrFirstLand.append(fltFirst)
	noiEdge = _noise(intSeed, 11, 3)
	noiDensity = _noise(intSeed, 12, 3)
	noiStyle = _noise(intSeed, 13, 2)
	noiAngle = _noise(intSeed, 14, 1)
	noiLake = _noise(intSeed, 15, 3)
	noiIsland = _noise(intSeed, 16, 3)
	objForms = CityLandforms.new(resPreset, intSeed)
	var fltA: float = deg_to_rad(resPreset.fltLakeAngleDegrees)
	fltLakeCos = cos(fltA)
	fltLakeSin = sin(fltA)
	for resWater: CityWaterOverride in resPreset.arrWaterOverrides + arrExtraWater:
		add_water(resWater)


## Adds a placed lake or fill (main thread: reads its texture).
func add_water(resWater: CityWaterOverride) -> void:
	if resWater == null:
		return
	if resWater.texShape != null and resWater.imgShape == null:
		resWater.imgShape = resWater.texShape.get_image()
		if resWater.imgShape != null and resWater.imgShape.is_compressed():
			resWater.imgShape.decompress()
	# A new list rather than appending, so a worker reading the old one is never upset.
	var arrNew: Array[CityWaterOverride] = arrWater.duplicate()
	arrNew.append(resWater)
	arrWater = arrNew


static func _noise(intSeed: int, intSalt: int, intOctaves: int) -> FastNoiseLite:
	var noiOut: FastNoiseLite = FastNoiseLite.new()
	noiOut.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noiOut.seed = CitySettings.hash_ints([intSeed, intSalt]) & 0x7FFFFFFF
	# Positions are divided by the feature size before asking, so the noise gets small
	# numbers (exact far from the start).
	noiOut.frequency = 1.0
	noiOut.fractal_type = FastNoiseLite.FRACTAL_FBM if intOctaves > 1 else FastNoiseLite.FRACTAL_NONE
	noiOut.fractal_octaves = intOctaves
	return noiOut


## Noise at world x, z for features about fltScale metres across, from -1 to 1 (roughly).
## The position is divided by the feature size first (in 64-bit), so the noise is given small
## numbers: still exact to a few centimetres a thousand kilometres out.
static func noise_at(noiIn: FastNoiseLite, fltX: float, fltZ: float, fltScale: float) -> float:
	return noiIn.get_noise_2d(fltX / fltScale, fltZ / fltScale)


## Everything at once, packed for speed: x 1 for water (0 land), y the band (Band), z how far
## into the band (metres), w the city density (0 to 1; 0 outside the city).
func sample_packed(fltX: float, fltZ: float) -> Vector4:
	var intBand: int = Band.CITY
	var fltInto: float = 0.0
	var fltAhead: float = INF
	var fltNoise: float = resPreset.fltEdgeNoiseMetres
	var fltNoiseScale: float = maxf(resPreset.fltEdgeNoiseScale, 10.0)
	for intDir: int in range(4):
		var arrS: Array = arrStarts[intDir]
		if arrS.is_empty():
			continue
		var vc2Dir: Vector2 = ARR_DIRECTIONS[intDir]
		var fltD: float = fltX * vc2Dir.x + fltZ * vc2Dir.y
		fltD += noise_at(noiEdge, fltX + 7919.0 * float(intDir + 1), fltZ - 4271.0 * float(intDir + 1), fltNoiseScale) * fltNoise
		var intDirBand: int = Band.CITY
		var fltDirInto: float = 0.0
		for varS: Variant in arrS:
			var vc2S: Vector2 = varS
			if fltD >= vc2S.x:
				intDirBand = int(vc2S.y)
				fltDirInto = fltD - vc2S.x
		if intDirBand != Band.CITY and (intBand == Band.CITY or fltDirInto > fltInto):
			intBand = intDirBand
			fltInto = fltDirInto
		if arrFirstLand[intDir] > 0.0:
			fltAhead = minf(fltAhead, arrFirstLand[intDir] - fltD)
	var fltR: float = sqrt(fltX * fltX + fltZ * fltZ)
	if objDrawn != null:
		var vc3Drawn: Vector3 = _drawn_band(fltX, fltZ, fltR)
		intBand = int(vc3Drawn.x)
		fltInto = vc3Drawn.y
		fltAhead = vc3Drawn.z
	var bolWater: bool = intBand == Band.WATER
	if bolWater and resPreset.fltIslandChance > 0.0 and fltInto > 150.0:
		var fltIsland: float = noise_at(noiIsland, fltX, fltZ, maxf(resPreset.fltIslandSize, 50.0))
		if fltIsland > 0.62 - resPreset.fltIslandChance * 0.75:
			bolWater = false
	if not bolWater and resPreset.fltLakeChance > 0.0 and fltR > resPreset.fltStartClearRadius:
		var fltSize: float = maxf(resPreset.fltLakeSize, 50.0)
		# Stretched along the lake angle, so lakes come out long and narrow.
		var fltAlong: float = fltX * fltLakeSin + fltZ * fltLakeCos
		var fltAcross: float = fltX * fltLakeCos - fltZ * fltLakeSin
		var fltLake: float = noise_at(noiLake, fltAcross, fltAlong / maxf(resPreset.fltLakeStretch, 1.0), fltSize)
		# Not where the mountains lift the ground: this water is all at one level, so it would lie
		# at the bottom of a pit there. CityMountainLakes makes the mountains' own lakes.
		if fltLake > 0.62 - resPreset.fltLakeChance * 0.5 and mountain_height(fltX, fltZ) < 1.0:
			bolWater = true
	if not arrWater.is_empty():
		var fltWarp: float = noise_at(noiEdge, fltX - 3301.0, fltZ + 1709.0, 300.0)
		for resWater: CityWaterOverride in arrWater:
			if resWater.inside(fltX, fltZ, fltWarp * resWater.fltEdgeNoise):
				bolWater = resWater.intMode == CityWaterOverride.Mode.ADD
	if bolWater and fltR < resPreset.fltStartClearRadius and intBand != Band.WATER:
		bolWater = false
	if not bolWater and intBand == Band.WATER:
		# An island or a filled spot: land, with a thin city on it.
		intBand = Band.CITY
		fltAhead = minf(fltAhead, resPreset.fltFringeWidth * 0.4)
	if bolWater:
		return Vector4(1.0, Band.WATER, fltInto, 0.0)
	if (intBand == Band.CITY or intBand == Band.FARMLAND) and bolFormsClear and not objForms.arrOpen.is_empty() and objForms.is_open(fltX, fltZ):
		return Vector4(0.0, Band.PLAINS, 0.0, 0.0)
	if intBand != Band.CITY:
		return Vector4(0.0, intBand, fltInto, 0.0)
	return Vector4(0.0, Band.CITY, 0.0, _density(fltX, fltZ, fltR, fltAhead))


## How far into open country (plains and desert, without city, farms or sea) a spot is, metres; below 0 outside it.
func wild_into(fltX: float, fltZ: float) -> float:
	if objDrawn != null:
		return (objDrawn.up(fltX, fltZ) - CityLandCurve.FLT_OPEN) * 150.0
	var fltOut: float = -INF
	var fltFarms: float = -INF
	for intDir: int in range(4):
		var fltFrom: float = INF
		var fltTo: float = INF
		var fltFarm: float = INF
		for varS: Variant in arrStarts[intDir]:
			var vc2S: Vector2 = varS
			var bolWild: bool = int(vc2S.y) == Band.PLAINS or int(vc2S.y) == Band.DESERT or int(vc2S.y) == Band.MOUNTAINS
			if bolWild and fltFrom == INF:
				fltFrom = vc2S.x
			elif not bolWild and fltFrom < INF and fltTo == INF:
				fltTo = vc2S.x
			if int(vc2S.y) == Band.FARMLAND and fltFarm == INF:
				fltFarm = vc2S.x
		if fltFrom == INF and fltFarm == INF:
			continue
		var fltD: float = _along(intDir, fltX, fltZ)
		if fltFrom < INF:
			fltOut = maxf(fltOut, minf(fltD - fltFrom, fltTo - fltD))
		if fltFarm < INF and fltD < fltFrom:
			fltFarms = maxf(fltFarms, fltD - fltFarm)
	# In a corner the land is whatever goes on furthest: no farms there either.
	return fltOut if fltFarms <= 0.0 else minf(fltOut, fltOut - fltFarms)


## How far out a spot is one way (ARR_DIRECTIONS), with the bands' uneven edges, metres.
func _along(intDir: int, fltX: float, fltZ: float) -> float:
	var vc2Dir: Vector2 = ARR_DIRECTIONS[intDir]
	return fltX * vc2Dir.x + fltZ * vc2Dir.y + noise_at(noiEdge, fltX + 7919.0 * float(intDir + 1), fltZ - 4271.0 * float(intDir + 1),
		maxf(resPreset.fltEdgeNoiseScale, 10.0)) * resPreset.fltEdgeNoiseMetres


## Land drawn as a line: the band there, how far into it (about, metres), and how far ahead the city ends (INF: nowhere near).
func _drawn_band(fltX: float, fltZ: float, fltR: float) -> Vector3:
	var fltUp: float = objDrawn.up(fltX, fltZ)
	if fltUp < 0.0:
		return Vector3(Band.WATER, -fltUp * 300.0, INF)
	if fltUp >= CityLandCurve.FLT_ROCK:
		return Vector3(Band.MOUNTAINS, (fltUp - CityLandCurve.FLT_ROCK) * 300.0, INF)
	if fltUp >= CityLandCurve.FLT_OPEN:
		return Vector3(Band.PLAINS, (fltUp - CityLandCurve.FLT_OPEN) * 300.0, INF)
	if resPreset.fltCityRadius > 0.0:
		# Farms on the flat land past the city.
		var fltPast: float = fltR + _city_edge(fltX, fltZ) - resPreset.fltCityRadius - resPreset.fltFringeWidth
		if fltPast > 0.0:
			return Vector3(Band.FARMLAND, fltPast, INF)
	if fltUp <= CityLandCurve.FLT_CITY:
		return Vector3(Band.CITY, 0.0, INF)
	return Vector3(Band.CITY, 0.0, resPreset.fltFringeWidth * (CityLandCurve.FLT_OPEN - fltUp) / (CityLandCurve.FLT_OPEN - CityLandCurve.FLT_CITY))


## How far the city's edge is moved in or out by noise at a spot, metres.
func _city_edge(fltX: float, fltZ: float) -> float:
	return noise_at(noiEdge, fltX + 911.0, fltZ + 577.0, maxf(resPreset.fltEdgeNoiseScale, 10.0)) * resPreset.fltEdgeNoiseMetres


## The city's density at a spot on city land (0 to 1): towers cluster where it is high, the
## core round the start is full, and it thins out at the city's radius and ahead of the
## first band each way.
func _density(fltX: float, fltZ: float, fltR: float, fltAhead: float) -> float:
	var fltBase: float = clampf(0.5 + 0.6 * noise_at(noiDensity, fltX, fltZ, FLT_DENSITY_SCALE), 0.1, 1.0)
	if resPreset.fltDowntownRadius > 0.0:
		var fltCore: float = 1.0 - smoothstep(resPreset.fltDowntownRadius * 0.6, resPreset.fltDowntownRadius * 1.5, fltR)
		fltBase = lerpf(fltBase, 1.0, fltCore)
	var fltFringe: float = maxf(resPreset.fltFringeWidth, 1.0)
	if resPreset.fltCityRadius > 0.0:
		var fltRW: float = fltR + _city_edge(fltX, fltZ)
		fltBase *= 1.0 - smoothstep(resPreset.fltCityRadius, resPreset.fltCityRadius + fltFringe, fltRW)
	if fltAhead < INF:
		fltBase *= smoothstep(0.0, fltFringe, fltAhead)
	for resArea: CityAreaOverride in resPreset.arrAreaOverrides:
		if resArea.fltDensity >= 0.0 and resArea.inside(fltX, fltZ):
			fltBase = resArea.fltDensity
	return fltBase


## How much mountain there is at a spot, in metres of height before the mountains' own
## ridges (M4): per direction with a mountain band, the foothills rise over the edge's
## fltFoothillWidth ahead of the band's start and reach the edge's fltMountainHeight a
## foothill width into it (more steeply when its fltMountainSteepness is high). The largest
## of the four directions wins. Uses the same wiggled edge as sample_packed, so foothills
## follow the band's border. Where the mountains of one direction meet the sea of another they come
## down to the shore over FLT_SEA_SLOPE, instead of ending in a wall as high as they are.
func mountain_height(fltX: float, fltZ: float) -> float:
	if objDrawn != null:
		return objDrawn.rise(fltX, fltZ)
	var fltBest: float = 0.0
	var arrEdges: Array[CityRegionEdge] = resPreset.edges()
	var fltNoise: float = resPreset.fltEdgeNoiseMetres
	var fltNoiseScale: float = maxf(resPreset.fltEdgeNoiseScale, 10.0)
	var fltSeaInto: float = -INF
	var fltMountainInto: float = -INF
	for intDir: int in range(4):
		var resEdge: CityRegionEdge = arrEdges[intDir]
		if resEdge.fltWaterAt > 0.0 and resEdge.fltMountainsAt <= 0.0:
			var fltSeaD: float = fltX * ARR_DIRECTIONS[intDir].x + fltZ * ARR_DIRECTIONS[intDir].y
			fltSeaD += noise_at(noiEdge, fltX + 7919.0 * float(intDir + 1), fltZ - 4271.0 * float(intDir + 1), fltNoiseScale) * fltNoise
			fltSeaInto = maxf(fltSeaInto, fltSeaD - resEdge.fltWaterAt)
		if resEdge.fltMountainsAt <= 0.0 or resEdge.fltMountainHeight <= 0.0:
			continue
		var vc2Dir: Vector2 = ARR_DIRECTIONS[intDir]
		var fltD: float = fltX * vc2Dir.x + fltZ * vc2Dir.y
		fltD += noise_at(noiEdge, fltX + 7919.0 * float(intDir + 1), fltZ - 4271.0 * float(intDir + 1), fltNoiseScale) * fltNoise
		fltMountainInto = maxf(fltMountainInto, fltD - resEdge.fltMountainsAt)
		var fltWidth: float = maxf(resEdge.fltFoothillWidth, 200.0)
		var fltT: float = clampf((fltD - (resEdge.fltMountainsAt - fltWidth)) / (fltWidth * 2.0), 0.0, 1.0)
		var fltRamp: float = fltT * fltT * (3.0 - 2.0 * fltT)
		fltRamp = pow(fltRamp, lerpf(1.6, 0.8, resEdge.fltMountainSteepness))
		fltBest = maxf(fltBest, fltRamp * resEdge.fltMountainHeight)
	if fltBest > 0.0 and fltSeaInto > -INF:
		# The sea wins where it reaches further in than the mountains, so the shore is where the two are equal.
		var fltShore: float = maxf(-fltSeaInto, (fltMountainInto - fltSeaInto) * 0.7)
		fltBest *= smoothstep(0.0, FLT_SEA_SLOPE, fltShore)
	return fltBest


## sample_packed() as a Dictionary: water (bool), band (Band), band_name, into (metres),
## density (0 to 1), ground (the base ground height: 0 on land, the water level on water,
## until M4).
func sample(fltX: float, fltZ: float) -> Dictionary:
	var vc4S: Vector4 = sample_packed(fltX, fltZ)
	return {"water": vc4S.x > 0.5, "band": int(vc4S.y), "band_name": STR_BAND_NAMES[int(vc4S.y)],
		"into": vc4S.z, "density": vc4S.w, "ground": resPreset.fltWaterLevel if vc4S.x > 0.5 else 0.0}


func is_water(fltX: float, fltZ: float) -> bool:
	return sample_packed(fltX, fltZ).x > 0.5


## True for water that is a lake (random or placed) rather than the sea of a direction's
## water band: lakes get floating bridges (M2).
func is_lake(fltX: float, fltZ: float) -> bool:
	if not is_water(fltX, fltZ):
		return false
	if objDrawn != null:
		return objDrawn.up(fltX, fltZ) >= 0.0
	var fltNoise: float = resPreset.fltEdgeNoiseMetres
	var fltNoiseScale: float = maxf(resPreset.fltEdgeNoiseScale, 10.0)
	for intDir: int in range(4):
		var arrS: Array = arrStarts[intDir]
		if arrS.is_empty():
			continue
		var vc2Dir: Vector2 = ARR_DIRECTIONS[intDir]
		var fltD: float = fltX * vc2Dir.x + fltZ * vc2Dir.y
		fltD += noise_at(noiEdge, fltX + 7919.0 * float(intDir + 1), fltZ - 4271.0 * float(intDir + 1), fltNoiseScale) * fltNoise
		var intDirBand: int = Band.CITY
		for varS: Variant in arrS:
			var vc2S: Vector2 = varS
			if fltD >= vc2S.x:
				intDirBand = int(vc2S.y)
		if intDirBand == Band.WATER:
			return false
	return true


## Low-frequency noise (-1 to 1) that picks between the mid-density styles.
func style_noise(fltX: float, fltZ: float) -> float:
	return noise_at(noiStyle, fltX, fltZ, FLT_STYLE_SCALE)


## The neighbourhood's grid angle at a spot, radians (0 to PI / 2), so nearby districts line up.
func neighbourhood_angle(fltX: float, fltZ: float) -> float:
	var fltPlaced: float = area_angle(fltX, fltZ)
	if not is_nan(fltPlaced):
		return fltPlaced
	return (noise_at(noiAngle, fltX, fltZ, FLT_ANGLE_SCALE) * 0.5 + 0.5) * PI * 0.5


# ---------------------------------------------------------------- the preset's placed areas

## The street angle the preset's areas give a spot, radians (NAN: none does).
func area_angle(fltX: float, fltZ: float) -> float:
	var fltOut: float = NAN
	for resArea: CityAreaOverride in resPreset.arrAreaOverrides:
		if resArea.fltGridAngleDegrees >= 0.0 and resArea.inside(fltX, fltZ):
			fltOut = deg_to_rad(resArea.fltGridAngleDegrees)
	return fltOut


## The CityDistrictStyle.Style the preset's areas give a spot (-1: none does).
func area_style(fltX: float, fltZ: float) -> int:
	var intOut: int = -1
	for resArea: CityAreaOverride in resPreset.arrAreaOverrides:
		if resArea.intStyle >= 0 and resArea.inside(fltX, fltZ):
			intOut = resArea.intStyle
	return intOut


## The CityPeople.Kind the preset's areas give a spot (-1: none does).
func area_people(fltX: float, fltZ: float) -> int:
	var intOut: int = -1
	for resArea: CityAreaOverride in resPreset.arrAreaOverrides:
		if resArea.intPeople >= 0 and resArea.inside(fltX, fltZ):
			intOut = resArea.intPeople
	return intOut


## True if the big highways keep out of this spot (CityRegionPreset.pckHighwayKeepOut): how many
## of its edges lie to one side, counted here in 64-bit. Geometry2D.is_point_in_polygon is wrong
## for some spots when the outline reaches very far out.
func highways_keep_out(fltX: float, fltZ: float) -> bool:
	var pckOut: PackedVector2Array = resPreset.pckHighwayKeepOut
	var bolIn: bool = false
	for intI: int in range(pckOut.size()):
		var vc2A: Vector2 = pckOut[intI]
		var vc2B: Vector2 = pckOut[intI - 1]
		var fltAz: float = vc2A.y
		var fltBz: float = vc2B.y
		if (fltAz > fltZ) == (fltBz > fltZ):
			continue
		var fltAx: float = vc2A.x
		var fltBx: float = vc2B.x
		if fltX < fltAx + (fltBx - fltAx) * (fltZ - fltAz) / (fltBz - fltAz):
			bolIn = not bolIn
	return bolIn
