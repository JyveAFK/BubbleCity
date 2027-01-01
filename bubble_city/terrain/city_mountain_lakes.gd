class_name CityMountainLakes
extends RefCounted
## The occasional lakes and ponds up in the mountains (DESIGN.md 3.7). Unlike the region's
## water, which is all at one level (CityRegion.is_water), each of these has its own height, so
## CityRegion knows nothing about them: ask CityGen.mountain_lake_at() instead.
##
## The world is cut into squares of FLT_SQUARE metres. A square may hold one lake, on the most
## level spot found in it, and everything the lake changes stays inside its square, so any spot
## only ever has to look at one. A lake comes from the seed, its square and the ground there
## only: the same whichever thread asks, in whatever order.
##
## CityTerrainSettings digs the lakes into the ground (shape()), CityBlockout draws the water,
## CityFlora keeps trees out of it and CityFarGround colours the far ones.

const FLT_SQUARE: float = 3000.0
## The smallest lake (a pond), and how far a lake may be stretched along the slope.
const FLT_SIZE_MIN: float = 90.0
const FLT_STRETCH_MAX: float = 2.0
## Only where the mountains lift the ground at least this much, metres.
const FLT_MOUNTAIN_MIN: float = 80.0
## Spots tried in each square, and the most the ground may rise or fall round the lake
## (as a share of its size) for it to be dug there.
const INT_TRIES: int = 28
const FLT_RELIEF_MAX: float = 0.3
## The ground under the water is this far below its surface.
const FLT_BED: float = 1.0
## The beach: how steeply it rises out of the water, and how far from the bed's edge it goes
## before the mountainside starts to take over.
const FLT_BEACH_GRADE: float = 0.15
const FLT_BEACH: float = 24.0
## The water is drawn this far past the bed's edge, under the beach (which is higher by then).
const FLT_WATER_REACH: float = 18.0
## How far from the bed's edge the ground is reshaped, metres.
const FLT_BANK_MIN: float = 120.0
const FLT_BANK_MAX: float = 300.0
## Clear of city, farms, villages and the region's water by this much, metres.
const FLT_CLEAR: float = 600.0
const INT_CACHE_MAX: int = 4000

var intSeed: int = 0
## 0 to 1: the chance a square is tried at all, and the biggest lake's size in metres.
var fltChance: float = 0.0
var fltSizeMax: float = 420.0
var fltMinDensity: float = 0.08
## Square -> its Lake, or null for none.
var dicLakes: Dictionary = {}
var objMutex: Mutex = Mutex.new()


## One lake: a wobbly oval.
class Lake:
	extends RefCounted
	## The middle, world metres (plain floats: exact far from the start).
	var fltX: float = 0.0
	var fltZ: float = 0.0
	## The water surface's height.
	var fltLevel: float = 0.0
	## Half the length and half the width, and the direction of the length (radians from +x).
	var fltLong: float = 0.0
	var fltShort: float = 0.0
	var fltAngle: float = 0.0
	var vc3Phases: Vector3 = Vector3.ZERO
	## How far past the bed's edge the ground is reshaped.
	var fltBank: float = 0.0


	## How far the bed's edge is from the middle in a direction (radians from +x), metres.
	func radius(fltDirection: float) -> float:
		var fltA: float = fltDirection - fltAngle
		var fltC: float = cos(fltA) / fltLong
		var fltS: float = sin(fltA) / fltShort
		var fltWobble: float = 1.0 + 0.1 * sin(2.0 * fltA + vc3Phases.x) + 0.07 * sin(3.0 * fltA + vc3Phases.y) \
			+ 0.04 * sin(5.0 * fltA + vc3Phases.z)
		return fltWobble / sqrt(fltC * fltC + fltS * fltS)


	## Metres past the bed's edge, measured from the middle (below 0: over the bed).
	func past_edge(fltAtX: float, fltAtZ: float) -> float:
		var fltDx: float = fltAtX - fltX
		var fltDz: float = fltAtZ - fltZ
		return sqrt(fltDx * fltDx + fltDz * fltDz) - radius(atan2(fltDz, fltDx))


	## True over the water (its shore is where the beach comes up through the surface), or within
	## fltMargin metres of it.
	func is_wet(fltAtX: float, fltAtZ: float, fltMargin: float = 0.0) -> bool:
		return past_edge(fltAtX, fltAtZ) < FLT_BED / FLT_BEACH_GRADE + fltMargin


	## The furthest anything of the lake is from its middle.
	func reach() -> float:
		return fltLong * 1.21 + fltBank


	## The outline fltPast metres past the bed's edge, local to (fltOx, fltOz).
	func outline(fltOx: float, fltOz: float, fltPast: float) -> PackedVector2Array:
		var pckOut: PackedVector2Array = PackedVector2Array()
		var intCount: int = clampi(ceili(fltLong / 4.0), 24, 72)
		for intI: int in range(intCount):
			var fltA: float = TAU * float(intI) / float(intCount)
			var fltR: float = radius(fltA) + fltPast
			pckOut.append(Vector2(fltX - fltOx + cos(fltA) * fltR, fltZ - fltOz + sin(fltA) * fltR))
		return pckOut


func setup(objRegion: CityRegion, intCitySeed: int) -> void:
	intSeed = intCitySeed
	fltChance = 0.0
	for resEdge: CityRegionEdge in objRegion.resPreset.edges():
		if resEdge.fltMountainsAt > 0.0 and resEdge.fltMountainHeight > 0.0:
			fltChance = objRegion.resPreset.fltMountainLakeChance
	if objRegion.resPreset.resLandCurve != null and objRegion.resPreset.resLandCurve.has_mountains():
		fltChance = objRegion.resPreset.fltMountainLakeChance
	fltSizeMax = clampf(objRegion.resPreset.fltMountainLakeSize, FLT_SIZE_MIN, 800.0)
	fltMinDensity = objRegion.resPreset.fltMinCityDensity
	clear()


func clear() -> void:
	objMutex.lock()
	dicLakes.clear()
	objMutex.unlock()


## The lake whose square the spot is in (null: none). It may still be far from the spot.
func lake_near(objS: CityTerrainSettings, fltX: float, fltZ: float) -> Lake:
	if fltChance <= 0.0:
		return null
	return _lake_of(objS, Vector2i(floori(fltX / FLT_SQUARE), floori(fltZ / FLT_SQUARE)))


## Every lake that changes the ground somewhere in a rectangle (world metres).
func lakes_in(objS: CityTerrainSettings, fltX0: float, fltZ0: float, fltX1: float, fltZ1: float) -> Array[Lake]:
	var arrOut: Array[Lake] = []
	if fltChance <= 0.0:
		return arrOut
	for intZ: int in range(floori(fltZ0 / FLT_SQUARE), floori(fltZ1 / FLT_SQUARE) + 1):
		for intX: int in range(floori(fltX0 / FLT_SQUARE), floori(fltX1 / FLT_SQUARE) + 1):
			var objLake: Lake = _lake_of(objS, Vector2i(intX, intZ))
			if objLake == null:
				continue
			var fltR: float = objLake.reach()
			if objLake.fltX + fltR > fltX0 and objLake.fltX - fltR < fltX1 and objLake.fltZ + fltR > fltZ0 and objLake.fltZ - fltR < fltZ1:
				arrOut.append(objLake)
	return arrOut


## The ground at a spot whose height without lakes is fltGround: the bed, then a beach that
## blends into the mountainside. Just outside the water it never dips below the surface, so on
## the downhill side the lake keeps a bank.
func shape(objS: CityTerrainSettings, fltX: float, fltZ: float, fltGround: float) -> float:
	var objLake: Lake = lake_near(objS, fltX, fltZ)
	if objLake == null:
		return fltGround
	var fltReach: float = objLake.reach()
	if absf(fltX - objLake.fltX) > fltReach or absf(fltZ - objLake.fltZ) > fltReach:
		return fltGround
	var fltPast: float = objLake.past_edge(fltX, fltZ)
	if fltPast >= objLake.fltBank:
		return fltGround
	var fltBeach: float = objLake.fltLevel - FLT_BED + FLT_BEACH_GRADE * clampf(fltPast, 0.0, FLT_BEACH * 2.0)
	return lerpf(fltBeach, fltGround, smoothstep(FLT_BEACH, objLake.fltBank, fltPast))


func _lake_of(objS: CityTerrainSettings, vc2iSquare: Vector2i) -> Lake:
	objMutex.lock()
	var bolKnown: bool = dicLakes.has(vc2iSquare)
	var objLake: Lake = dicLakes.get(vc2iSquare)
	objMutex.unlock()
	if bolKnown:
		return objLake
	# Two threads may both work it out; they get the same lake.
	objLake = _make(objS, vc2iSquare)
	objMutex.lock()
	if dicLakes.size() > INT_CACHE_MAX:
		dicLakes.clear()
	dicLakes[vc2iSquare] = objLake
	objMutex.unlock()
	return objLake


func _roll(vc2iSquare: Vector2i, intSalt: int) -> float:
	return CitySettings.rand01([intSeed, 7300 + intSalt, vc2iSquare.x, vc2iSquare.y])


func _make(objS: CityTerrainSettings, vc2iSquare: Vector2i) -> Lake:
	if _roll(vc2iSquare, 0) >= fltChance:
		return null
	var objRegion: CityRegion = objS.objRegion
	var fltMidX: float = (float(vc2iSquare.x) + 0.5) * FLT_SQUARE
	var fltMidZ: float = (float(vc2iSquare.y) + 0.5) * FLT_SQUARE
	# Most are ponds and small lakes, a few are big.
	var fltSizeRoll: float = _roll(vc2iSquare, 1)
	var fltHalf: float = lerpf(FLT_SIZE_MIN, fltSizeMax, fltSizeRoll * fltSizeRoll) * 0.5
	var fltStretch: float = sqrt(lerpf(1.1, FLT_STRETCH_MAX, _roll(vc2iSquare, 2)))
	var objLake: Lake = Lake.new()
	objLake.fltLong = fltHalf * fltStretch
	objLake.fltShort = fltHalf / fltStretch
	objLake.vc3Phases = Vector3(_roll(vc2iSquare, 3), _roll(vc2iSquare, 4), _roll(vc2iSquare, 5)) * TAU
	objLake.fltBank = FLT_BANK_MAX
	# The whole lake, banks and all, stays in its square.
	var fltRoom: float = maxf(FLT_SQUARE * 0.5 - objLake.reach() - 1.0, 0.0)
	var fltBest: float = FLT_RELIEF_MAX * fltHalf * 2.0
	var bolFound: bool = false
	for intTry: int in range(INT_TRIES):
		var fltX: float = fltMidX + (_roll(vc2iSquare, 10 + intTry * 2) * 2.0 - 1.0) * fltRoom
		var fltZ: float = fltMidZ + (_roll(vc2iSquare, 11 + intTry * 2) * 2.0 - 1.0) * fltRoom
		if objRegion.mountain_height(fltX, fltZ) < FLT_MOUNTAIN_MIN:
			continue
		# Along the slope: at right angles to the way down.
		var fltDx: float = objS.dry_height(fltX + fltHalf, fltZ, false) - objS.dry_height(fltX - fltHalf, fltZ, false)
		var fltDz: float = objS.dry_height(fltX, fltZ + fltHalf, false) - objS.dry_height(fltX, fltZ - fltHalf, false)
		var fltAngle: float = atan2(fltDx, -fltDz)
		var vc2Range: Vector2 = _rim(objS, objLake, fltX, fltZ, fltAngle, 10, false)
		if vc2Range.y - vc2Range.x >= fltBest or not _is_wild(objRegion, fltX, fltZ, objLake.fltLong):
			continue
		fltBest = vc2Range.y - vc2Range.x
		objLake.fltX = fltX
		objLake.fltZ = fltZ
		objLake.fltAngle = fltAngle
		bolFound = true
	if not bolFound:
		return null
	# Dug in more than dammed up: near the lowest ground round the edge.
	var vc2Rim: Vector2 = _rim(objS, objLake, objLake.fltX, objLake.fltZ, objLake.fltAngle, 24, true)
	objLake.fltLevel = lerpf(vc2Rim.x, vc2Rim.y, 0.2)
	objLake.fltBank = clampf((vc2Rim.y - vc2Rim.x) * 5.0, FLT_BANK_MIN, FLT_BANK_MAX)
	return objLake


## The lowest (x) and highest (y) ground round the edge a lake of objLake's shape would have
## with its middle at fltX, fltZ.
func _rim(objS: CityTerrainSettings, objLake: Lake, fltX: float, fltZ: float, fltAngle: float, intPoints: int, bolGraded: bool) -> Vector2:
	var fltWas: float = objLake.fltAngle
	objLake.fltAngle = fltAngle
	var vc2Out: Vector2 = Vector2(INF, -INF)
	for intI: int in range(intPoints):
		var fltA: float = TAU * float(intI) / float(intPoints)
		var fltR: float = objLake.radius(fltA) + FLT_BEACH
		var fltH: float = objS.dry_height(fltX + cos(fltA) * fltR, fltZ + sin(fltA) * fltR, bolGraded)
		vc2Out = Vector2(minf(vc2Out.x, fltH), maxf(vc2Out.y, fltH))
	objLake.fltAngle = fltWas
	return vc2Out


## True if there is no city, farmland, plains (villages) or region water anywhere near.
func _is_wild(objRegion: CityRegion, fltX: float, fltZ: float, fltLong: float) -> bool:
	for intI: int in range(9):
		var fltR: float = 0.0 if intI == 8 else fltLong + FLT_CLEAR
		var fltA: float = TAU * float(intI) / 8.0
		var vc4S: Vector4 = objRegion.sample_packed(fltX + cos(fltA) * fltR, fltZ + sin(fltA) * fltR)
		if vc4S.x > 0.5 or vc4S.w >= fltMinDensity:
			return false
		var intBand: int = int(vc4S.y)
		if intBand != CityRegion.Band.CITY and intBand != CityRegion.Band.MOUNTAINS:
			return false
	return true
