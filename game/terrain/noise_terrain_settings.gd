class_name NoiseTerrainSettings
extends Resource
## The recipe for the endless terrain (from NoisyTerrain, converted to the project's coding
## rules): every height comes from world coordinates and the seed, so any spot can be worked
## out on its own, in any order, on any thread.
##
## Layers:
##  1. Biome noise (very large) -> curHeight gives the base land height, curRoughness says how hilly.
##  2. Detail noise (smaller, fractal) adds hills, ridged mountains and dunes on top.
##  3. Lake noise -> curLake sinks low ground below the water line to make lakes.
##  4. Cell overrides replace or add to chosen cells with a height-map texture.

@export var intSeed: int = 1
## Size in metres of the biggest terrain cell. Cell overrides use this size too.
@export var fltCellSize: float = 4096.0
## World height of the water surface.
@export var fltSeaLevel: float = 0.0

@export_group("Biome noise (large)")
## Metres across one biome feature (continent, mountain range, plain).
@export var fltBiomeScale: float = 18000.0
## Biome noise (0 to 1) -> base land height as a fraction of fltMaxHeight. Below 0 is under water.
@export var curHeight: Curve
## Biome noise (0 to 1) -> how strong the detail noise is there (0 flat, 1 full mountains).
@export var curRoughness: Curve
@export var fltMaxHeight: float = 2200.0

@export_group("Detail noise")
## Metres across one hill or mountain.
@export var fltDetailScale: float = 3200.0
## Height in metres the detail noise can add where roughness is 1.
@export var fltDetailHeight: float = 1300.0
@export_range(1, 8) var intDetailOctaves: int = 6
## 0 = rolling hills, 1 = sharp ridged mountains.
@export_range(0.0, 1.0) var fltRidgeAmount: float = 0.7
## Sand dunes in dry areas: height and length in metres.
@export var fltDuneHeight: float = 22.0
@export var fltDuneScale: float = 260.0

@export_group("Lakes")
## Metres across one lake.
@export var fltLakeScale: float = 2600.0
## Lake noise (0 to 1) -> how far the ground sinks (0 none, 1 fully below water).
@export var curLake: Curve
@export var fltLakeDepth: float = 18.0
## Lakes only form on ground lower than this (the water is one level everywhere).
@export var fltLakeMaxAltitude: float = 140.0

@export_group("Climate")
## Metres across one wet or dry region. Dry = desert and dunes, wet = grass and forest.
@export var fltMoistureScale: float = 14000.0
@export var fltTreeLine: float = 1250.0
@export var fltSnowLine: float = 1650.0

@export_group("Cell overrides")
@export var arrOverrides: Array[NoiseTerrainCellOverride] = []

const INT_LUT: int = 256

var noiBiome: FastNoiseLite = FastNoiseLite.new()
var noiDetail: FastNoiseLite = FastNoiseLite.new()
var noiRidge: FastNoiseLite = FastNoiseLite.new()
var noiDune: FastNoiseLite = FastNoiseLite.new()
var noiLake: FastNoiseLite = FastNoiseLite.new()
var noiMoist: FastNoiseLite = FastNoiseLite.new()
var pckHeightLut: PackedFloat32Array = PackedFloat32Array()
var pckRoughLut: PackedFloat32Array = PackedFloat32Array()
var pckLakeLut: PackedFloat32Array = PackedFloat32Array()
## Vector2i -> [PackedFloat32Array, width, height, NoiseTerrainCellOverride]
var dicCells: Dictionary = {}
var bolPrepared: bool = false


## Fills in any missing curves with sensible defaults.
func ensure_defaults() -> void:
	if curHeight == null:
		curHeight = _curve([[0.0, -0.3], [0.3, -0.06], [0.37, 0.008], [0.55, 0.03], [0.75, 0.22], [1.0, 0.6]], -1.0, 1.0)
	if curRoughness == null:
		curRoughness = _curve([[0.0, 0.05], [0.37, 0.04], [0.5, 0.1], [0.7, 0.55], [1.0, 1.0]], 0.0, 1.0)
	if curLake == null:
		curLake = _curve([[0.0, 0.0], [0.5, 0.0], [0.72, 1.0], [1.0, 1.0]], 0.0, 1.0)


static func _curve(arrPoints: Array, fltLow: float, fltHigh: float) -> Curve:
	var curOut: Curve = Curve.new()
	curOut.min_value = fltLow
	curOut.max_value = fltHigh
	for arrPoint: Array in arrPoints:
		curOut.add_point(Vector2(arrPoint[0], arrPoint[1]))
	return curOut


## Call once on the main thread before any height queries. Bakes the curves and height maps
## into plain arrays so worker threads can read them safely. Await it: noise textures may
## still be generating.
func prepare() -> void:
	ensure_defaults()
	_setup(noiBiome, 0, 1.0 / fltBiomeScale, 4, FastNoiseLite.FRACTAL_FBM)
	_setup(noiDetail, 1, 1.0 / fltDetailScale, intDetailOctaves, FastNoiseLite.FRACTAL_FBM)
	_setup(noiRidge, 2, 1.0 / (fltDetailScale * 1.7), maxi(intDetailOctaves - 1, 1), FastNoiseLite.FRACTAL_RIDGED)
	_setup(noiDune, 3, 1.0 / fltDuneScale, 2, FastNoiseLite.FRACTAL_RIDGED)
	_setup(noiLake, 4, 1.0 / fltLakeScale, 2, FastNoiseLite.FRACTAL_FBM)
	_setup(noiMoist, 5, 1.0 / fltMoistureScale, 3, FastNoiseLite.FRACTAL_FBM)
	pckHeightLut = _bake(curHeight)
	pckRoughLut = _bake(curRoughness)
	pckLakeLut = _bake(curLake)
	dicCells.clear()
	for resOverride: NoiseTerrainCellOverride in arrOverrides:
		if resOverride == null or resOverride.texHeightMap == null:
			continue
		var imgMap: Image = resOverride.texHeightMap.get_image()
		if imgMap == null: # A NoiseTexture2D that is still generating.
			await resOverride.texHeightMap.changed
			imgMap = resOverride.texHeightMap.get_image()
		if imgMap == null:
			push_warning("NoiseTerrain: override at %s has no readable image, skipped." % resOverride.vc2Cell)
			continue
		if imgMap.is_compressed():
			imgMap.decompress()
		var intW: int = imgMap.get_width()
		var intH: int = imgMap.get_height()
		var pckData: PackedFloat32Array = PackedFloat32Array()
		pckData.resize(intW * intH)
		for intY: int in intH:
			for intX: int in intW:
				pckData[intY * intW + intX] = imgMap.get_pixel(intX, intY).r
		dicCells[resOverride.vc2Cell] = [pckData, intW, intH, resOverride]
	bolPrepared = true


## A copy for one thread to use alone (from NoisyTerrain). Godot counts the users of an object,
## a noise or an array on every script call, and threads sharing them queue up to change those
## counts. Cheap next to building a cell. Copies every variable, a subclass's too; anything but
## noises and number arrays (a region, a mutex, a dictionary) stays shared.
func thread_copy() -> NoiseTerrainSettings:
	var objCopy: NoiseTerrainSettings = get_script().new()
	for dicProperty: Dictionary in get_property_list():
		if not (int(dicProperty.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var varValue: Variant = get(dicProperty.name)
		if varValue is FastNoiseLite:
			varValue = (varValue as FastNoiseLite).duplicate()
		elif varValue is PackedFloat32Array:
			varValue = (varValue as PackedFloat32Array).duplicate()
		objCopy.set(dicProperty.name, varValue)
	return objCopy


func _setup(noiIn: FastNoiseLite, intOffset: int, fltFrequency: float, intOctaves: int, intFractal: int) -> void:
	noiIn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noiIn.seed = intSeed * 31 + intOffset * 1013
	noiIn.frequency = fltFrequency
	noiIn.fractal_type = intFractal as FastNoiseLite.FractalType
	noiIn.fractal_octaves = intOctaves


func _bake(curIn: Curve) -> PackedFloat32Array:
	var pckOut: PackedFloat32Array = PackedFloat32Array()
	pckOut.resize(INT_LUT)
	for intI: int in INT_LUT:
		pckOut[intI] = curIn.sample(float(intI) / float(INT_LUT - 1))
	return pckOut


static func _lut(pckIn: PackedFloat32Array, fltT: float) -> float:
	var fltF: float = clampf(fltT, 0.0, 1.0) * float(INT_LUT - 1)
	var intI: int = int(fltF)
	if intI >= INT_LUT - 1:
		return pckIn[INT_LUT - 1]
	return lerpf(pckIn[intI], pckIn[intI + 1], fltF - float(intI))


## 0 = dry (desert), 1 = wet (forest). Safe on any thread after prepare().
func moisture(fltX: float, fltZ: float) -> float:
	return clampf(noiMoist.get_noise_2d(fltX, fltZ) * 0.9 + 0.5, 0.0, 1.0)


## Moisture used to place trees (forest above about 0.46). Same as moisture() unless a
## subclass wants trees somewhere the ground colour should not say forest.
func tree_moisture(fltX: float, fltZ: float) -> float:
	return moisture(fltX, fltZ)


## A spare 0 to 1 value per terrain vertex for a custom terrain shader. 0 by default.
func ground_extra(_fltX: float, _fltZ: float) -> float:
	return 0.0


## Ground height in metres at a world position. Safe on any thread after prepare().
func height(fltX: float, fltZ: float) -> float:
	var fltH: float = _noise_height(fltX, fltZ)
	if dicCells.is_empty():
		return fltH
	var intCx: int = floori(fltX / fltCellSize)
	var intCz: int = floori(fltZ / fltCellSize)
	var arrEntry: Variant = dicCells.get(Vector2i(intCx, intCz))
	if arrEntry == null:
		return fltH
	var resO: NoiseTerrainCellOverride = arrEntry[3]
	var fltU: float = fltX / fltCellSize - float(intCx)
	var fltV: float = fltZ / fltCellSize - float(intCz)
	var fltEdge: float = minf(minf(fltU, 1.0 - fltU), minf(fltV, 1.0 - fltV)) / resO.fltBlendMargin
	var fltWeight: float = smoothstep(0.0, 1.0, fltEdge)
	var fltMapped: float = resO.fltBaseHeight + resO.fltHeightScale * _bilinear(arrEntry[0], arrEntry[1], arrEntry[2], fltU, fltV)
	if resO.intMode == NoiseTerrainCellOverride.Mode.ADD:
		return fltH + fltMapped * fltWeight
	return lerpf(fltH, fltMapped, fltWeight)


func _noise_height(fltX: float, fltZ: float) -> float:
	var fltB: float = noiBiome.get_noise_2d(fltX, fltZ) * 0.9 + 0.5
	var fltBase: float = _lut(pckHeightLut, fltB) * fltMaxHeight
	var fltRough: float = _lut(pckRoughLut, fltB)
	var fltD: float = noiDetail.get_noise_2d(fltX, fltZ)
	var fltR: float = noiRidge.get_noise_2d(fltX, fltZ) * 0.5 + 0.5
	var fltH: float = fltBase + fltRough * fltDetailHeight * (fltD * 0.4 + fltRidgeAmount * fltR * fltR) + fltD * 14.0
	# Lakes: sink low ground under the water line. The strength fades in and out with the base
	# height (never a hard cut-off, which would leave a cliff along that contour).
	if fltBase > fltSeaLevel - fltLakeDepth * 3.0 and fltBase < fltLakeMaxAltitude:
		var fltSink: float = _lut(pckLakeLut, noiLake.get_noise_2d(fltX, fltZ) * 0.9 + 0.5)
		if fltSink > 0.0:
			fltSink *= smoothstep(fltLakeMaxAltitude, fltLakeMaxAltitude * 0.4, fltBase)
			fltSink *= smoothstep(fltSeaLevel - fltLakeDepth * 3.0, fltSeaLevel + 4.0, fltBase)
			fltSink = fltSink * fltSink * (3.0 - 2.0 * fltSink) # Ease in and out for gentle shores.
			fltH = lerpf(fltH, minf(fltH, fltSeaLevel - fltLakeDepth), fltSink)
	# Dunes in dry areas above the water.
	if fltDuneHeight > 0.0:
		var fltDry: float = smoothstep(0.42, 0.3, moisture(fltX, fltZ))
		if fltDry > 0.0:
			var fltDune: float = noiDune.get_noise_2d(fltX * 0.45 + fltZ * 0.2, fltZ) * 0.5 + 0.5
			fltH += fltDry * fltDuneHeight * fltDune * smoothstep(fltSeaLevel + 2.0, fltSeaLevel + 30.0, fltH) * (1.0 - fltRough * 0.7)
	return fltH


static func _bilinear(pckData: PackedFloat32Array, intW: int, intH: int, fltU: float, fltV: float) -> float:
	var fltFx: float = clampf(fltU, 0.0, 1.0) * float(intW - 1)
	var fltFy: float = clampf(fltV, 0.0, 1.0) * float(intH - 1)
	var intX0: int = int(fltFx)
	var intY0: int = int(fltFy)
	var intX1: int = mini(intX0 + 1, intW - 1)
	var intY1: int = mini(intY0 + 1, intH - 1)
	var fltTx: float = fltFx - float(intX0)
	var fltTy: float = fltFy - float(intY0)
	var fltTop: float = lerpf(pckData[intY0 * intW + intX0], pckData[intY0 * intW + intX1], fltTx)
	var fltBottom: float = lerpf(pckData[intY1 * intW + intX0], pckData[intY1 * intW + intX1], fltTx)
	return lerpf(fltTop, fltBottom, fltTy)
