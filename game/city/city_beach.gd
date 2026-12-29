class_name CityBeach
extends RefCounted
## Long beaches on the open coast (Jyve, 2026-12-29), for region presets with fltBeachChance over 0.
## One of these belongs to the CityLayout; plan() fills a district's sand on a worker thread.
##
## Where: a stretch of shore can be beach if the sea in front of it runs on for fltBeachSea metres in
## most directions out from it. A bay, river or lake never is, so it keeps its seawall. The chance is
## rolled from slow noise along the coast, so one beach runs on through several districts.
##
## The sand is added out over the water, so no land or building is lost: level with the ground at the
## shoreline, fltBeachWidth metres of dry sand down to the water, and on down under it. Its height at a spot
## depends only on the spot, the seed and the preset, never on the district asking, so the sand of
## neighbouring districts meets exactly. Where a beach ends, or a bridge lands, all of the sand sinks away
## under the water, and the seawall behind it comes into sight again.

## How far under the water's surface the sand goes, and how steeply once it is under, metres and metres
## down for each metre out.
const FLT_DEEP: float = 2.2
const FLT_SLOPE_UNDER: float = 0.09
## How high the sand starts: the ground's height, a kerb's step under the footpath.
const FLT_TOP: float = 0.0
## How much the dry sand narrows and widens along the shore, as a share, and over what length, metres.
const FLT_WOBBLE: float = 0.3
const FLT_WOBBLE_SCALE: float = 160.0
## Humps in the dry sand: how high and how far across, metres.
const FLT_HUMP: float = 0.12
const FLT_HUMP_SCALE: float = 22.0
## How open the sea is, and the chance, are asked on a grid this size and blended between, metres.
const FLT_NODE: float = 48.0
## How long the stretches of beach and of seawall come out, roughly, metres.
const FLT_CHANCE_SCALE: float = 1500.0
## The ways looked out to sea from a spot, degrees from straight out.
const ARR_LOOK: Array[float] = [-50.0, -25.0, 0.0, 25.0, 50.0]
## No sand this close to the edge of a bridge, and all of it from this far away, metres.
const FLT_BRIDGE_NONE: float = 10.0
const FLT_BRIDGE_ALL: float = 75.0
## The parapet is left out where the sand comes within this of FLT_TOP, metres.
const FLT_OPEN: float = 0.1
## Answers kept before starting again.
const INT_CACHE_MAX: int = 20000

var objLayout: CityLayout
var objRegion: CityRegion
var noiChance: FastNoiseLite
## Grid point -> 0 (no beach) to 1, or NAN (nothing but water or land round it). Shared by the workers.
var dicNodes: Dictionary[Vector2i, float] = {}
var objMutex: Mutex = Mutex.new()


func _init(objLayoutIn: CityLayout, intSeed: int) -> void:
	objLayout = objLayoutIn
	objRegion = objLayoutIn.objRegion
	noiChance = CityRegion._noise(intSeed, 17, 1)


## False on maps with no beaches. The giant sea wall takes their place.
func enabled() -> bool:
	return objRegion.resPreset.fltBeachChance > 0.0 and not objLayout.objHighways.objSeaWall.enabled()


## Forgets what it worked out (the water has changed).
func clear() -> void:
	objMutex.lock()
	dicNodes.clear()
	objMutex.unlock()


## Fills objData.pckSand, pckSandNormals and pckBeachShore. objTracer: what traced the district's coast
## (null: nothing did).
func plan(objData: CityCellData, objTracer: CityShore.Tracer) -> void:
	if not enabled() or not _shore_about(objData):
		return
	var resSettings: CitySettings = objLayout.resSettings
	var objWork: Work = Work.new()
	objWork.objBeach = self
	objWork.objData = objData
	objWork.fltLow = objData.fltWaterLevel - FLT_DEEP
	objWork.fltWidth = maxf(objRegion.resPreset.fltBeachWidth, 10.0)
	objWork.objTracer = objTracer
	if objTracer == null:
		objWork.objTracer = CityShore.tracer(objData, objRegion, resSettings.fltShoreStep)
	objWork.trace()
	if objWork.arrShore.is_empty() or not objWork.any_beach():
		return
	for objDeck: CityCellData.Road in objLayout.bridges_near(objData, objWork.reach() + FLT_BRIDGE_ALL + 20.0):
		objWork.arrDecks.append(Vector4(objDeck.vc2A.x, objDeck.vc2A.y, objDeck.vc2B.x, objDeck.vc2B.y))
		objWork.pckDeckHalf.append(objDeck.fltWidth * 0.5)
	objWork.lay()
	for intI: int in range(0, objData.pckShore.size() - 1, 2):
		var bolOpen: bool = objWork.drop(objData.pckShore[intI]) < FLT_OPEN and objWork.drop(objData.pckShore[intI + 1]) < FLT_OPEN
		objData.pckBeachShore.append(1 if bolOpen else 0)


## True if there is both land and water in the district or as far round it as sand can reach.
func _shore_about(objData: CityCellData) -> bool:
	var bolWater: bool = false
	var bolLand: bool = false
	for intBand: int in objData.pckGroundBands:
		if intBand == CityRegion.Band.WATER:
			bolWater = true
		else:
			bolLand = true
		if bolWater and bolLand:
			return true
	if not bolWater:
		return false
	var fltReach: float = _reach(maxf(objRegion.resPreset.fltBeachWidth, 10.0))
	for fltOut: float in [fltReach * 0.5, fltReach]:
		var pckRing: PackedVector2Array = Geometry2D.offset_polygon(objData.pckPolygon, fltOut)[0]
		for intI: int in range(pckRing.size()):
			var vc2A: Vector2 = pckRing[intI]
			var vc2B: Vector2 = pckRing[(intI + 1) % pckRing.size()]
			var intParts: int = ceili(vc2A.distance_to(vc2B) / 30.0)
			for intK: int in range(intParts):
				var vc2P: Vector2 = vc2A.lerp(vc2B, float(intK) / float(intParts))
				if not objRegion.is_water(objData.fltOriginX + vc2P.x, objData.fltOriginZ + vc2P.y):
					return true
	return false


static func _reach(fltWidth: float) -> float:
	return fltWidth * (1.0 + FLT_WOBBLE) + FLT_DEEP / FLT_SLOPE_UNDER


## True if the sand comes up near the surface, or out of it, anywhere in a convex outline (the cell's
## metres). For piers and ways out, which want open water.
static func touches(objData: CityCellData, pckArea: PackedVector2Array) -> bool:
	if objData.pckSand.is_empty():
		return false
	var rctArea: Rect2 = CityHighwayStreets.box(pckArea)
	for vc3P: Vector3 in objData.pckSand:
		if vc3P.y > objData.fltWaterLevel - 1.6 and rctArea.has_point(Vector2(vc3P.x, vc3P.z)) and CityGeom.contains_convex(pckArea, Vector2(vc3P.x, vc3P.z)):
			return true
	return false


## The triangles of sand that are mostly out of the water, seen from above, for the maps.
static func dry_sand(objData: CityCellData) -> Array[PackedVector2Array]:
	var arrOut: Array[PackedVector2Array] = []
	for intI: int in range(0, objData.pckSand.size(), 3):
		var vc3A: Vector3 = objData.pckSand[intI]
		var vc3B: Vector3 = objData.pckSand[intI + 1]
		var vc3C: Vector3 = objData.pckSand[intI + 2]
		if (vc3A.y + vc3B.y + vc3C.y) / 3.0 > objData.fltWaterLevel:
			arrOut.append(PackedVector2Array([Vector2(vc3A.x, vc3A.z), Vector2(vc3B.x, vc3B.z), Vector2(vc3C.x, vc3C.z)]))
	return arrOut


# ---------------------------------------------------------------- where

## How much of a beach there is on the shore at world x, z: 0 none, 1 all of it. dicOwn: the asker's
## own copy of the grid points it has asked for.
func amount(fltX: float, fltZ: float, dicOwn: Dictionary[Vector2i, float]) -> float:
	var fltGx: float = fltX / FLT_NODE
	var fltGz: float = fltZ / FLT_NODE
	var vc2iAt: Vector2i = Vector2i(floori(fltGx), floori(fltGz))
	var fltTx: float = fltGx - float(vc2iAt.x)
	var fltTz: float = fltGz - float(vc2iAt.y)
	var fltSum: float = 0.0
	var fltWeights: float = 0.0
	for intK: int in range(4):
		var vc2iNode: Vector2i = vc2iAt + Vector2i(intK & 1, intK >> 1)
		if not dicOwn.has(vc2iNode):
			dicOwn[vc2iNode] = _node(vc2iNode)
		var fltNode: float = dicOwn[vc2iNode]
		if is_nan(fltNode):
			continue
		var fltWeight: float = (fltTx if intK & 1 == 1 else 1.0 - fltTx) * (fltTz if intK >> 1 == 1 else 1.0 - fltTz)
		fltSum += fltNode * fltWeight
		fltWeights += fltWeight
	return 0.0 if fltWeights < 0.001 else smoothstep(0.4, 0.8, fltSum / fltWeights)


func _node(vc2iNode: Vector2i) -> float:
	objMutex.lock()
	var varKnown: Variant = dicNodes.get(vc2iNode)
	objMutex.unlock()
	if varKnown != null:
		return varKnown
	var fltX: float = float(vc2iNode.x) * FLT_NODE
	var fltZ: float = float(vc2iNode.y) * FLT_NODE
	var fltOut: float = _chance(fltX, fltZ)
	if fltOut > 0.0:
		fltOut *= _openness(fltX, fltZ)
	objMutex.lock()
	if dicNodes.size() > INT_CACHE_MAX:
		dicNodes.clear()
	dicNodes[vc2iNode] = fltOut
	objMutex.unlock()
	return fltOut


## 1 where the coast was rolled to be beach, 0 where not, with a soft edge between.
func _chance(fltX: float, fltZ: float) -> float:
	var fltChance: float = objRegion.resPreset.fltBeachChance
	if fltChance >= 1.0:
		return 1.0
	# The noise bunches up round 0: evened out, so that a chance of 0.3 is about 30% of the coast.
	var fltRoll: float = 1.0 / (1.0 + exp(-3.6 * CityRegion.noise_at(noiChance, fltX, fltZ, FLT_CHANCE_SCALE)))
	return smoothstep(-0.03, 0.03, fltChance - fltRoll)


## The share of the ways out to sea that run on over water for fltBeachSea metres. NAN if there is no
## shore round here to look out from.
func _openness(fltX: float, fltZ: float) -> float:
	var vc2Out: Vector2 = Vector2.ZERO
	var intWet: int = 0
	for fltRadius: float in [60.0, 120.0]:
		for intK: int in range(12):
			var vc2Way: Vector2 = Vector2.from_angle(TAU * float(intK) / 12.0)
			if objRegion.is_water(fltX + vc2Way.x * fltRadius, fltZ + vc2Way.y * fltRadius):
				vc2Out += vc2Way
				intWet += 1
	if intWet == 0 or intWet == 24:
		return NAN
	if vc2Out.length() < 1.0:
		return 0.0
	var fltSea: float = maxf(objRegion.resPreset.fltBeachSea, 300.0)
	var fltSum: float = 0.0
	for fltDegrees: float in ARR_LOOK:
		var vc2Look: Vector2 = vc2Out.normalized().rotated(deg_to_rad(fltDegrees))
		var bolWet: bool = objRegion.is_water(fltX, fltZ)
		var fltRun: float = 0.0
		var fltFar: float = 0.0
		while fltRun < fltSea:
			var fltStep: float = 30.0 if fltFar < 210.0 else 110.0
			fltFar += fltStep
			var bolWater: bool = objRegion.is_water(fltX + vc2Look.x * fltFar, fltZ + vc2Look.y * fltFar)
			if bolWater:
				bolWet = true
				fltRun += fltStep
			elif bolWet or fltFar >= 210.0:
				break
		fltSum += smoothstep(0.8, 1.0, fltRun / fltSea)
	return fltSum / float(ARR_LOOK.size())


# ---------------------------------------------------------------- one district's sand

class Work:
	extends RefCounted
	var objBeach: CityBeach
	var objData: CityCellData
	var objTracer: CityShore.Tracer
	## The bottom of the sand, and the width of its dry part.
	var fltLow: float = -3.7
	var fltWidth: float = 50.0
	## The shoreline in and round the district (x, y to z, w).
	var arrShore: Array[Vector4] = []
	## Each coarse square's stretches of shoreline that can be the nearest to a spot in it.
	var dicNear: Dictionary[Vector2i, PackedInt32Array] = {}
	## Bridge decks near, and half their widths.
	var arrDecks: Array[Vector4] = []
	var pckDeckHalf: PackedFloat32Array = PackedFloat32Array()
	var dicNodesOwn: Dictionary[Vector2i, float] = {}
	## Fine grid point -> the sand's height there.
	var dicHeights: Dictionary[Vector2i, float] = {}
	## Corners of the triangles, as numbers into these.
	var dicCorner: Dictionary[Vector4i, int] = {}
	var pckAt: PackedVector3Array = PackedVector3Array()
	var pckNormal: PackedVector3Array = PackedVector3Array()
	var pckTris: PackedInt32Array = PackedInt32Array()

	func reach() -> float:
		return CityBeach._reach(fltWidth)

	func coarse() -> float:
		return objTracer.fltFine * float(objTracer.intSub)

	## The coarse squares the district's outline covers.
	func squares() -> Rect2i:
		var rctBox: Rect2 = CityHighwayStreets.box(objData.pckPolygon)
		var vc2iFrom: Vector2i = Vector2i(floori((objData.fltOriginX + rctBox.position.x) / coarse()), floori((objData.fltOriginZ + rctBox.position.y) / coarse()))
		var vc2iTo: Vector2i = Vector2i(floori((objData.fltOriginX + rctBox.end.x) / coarse()), floori((objData.fltOriginZ + rctBox.end.y) / coarse()))
		return Rect2i(vc2iFrom, vc2iTo - vc2iFrom + Vector2i.ONE)

	## Finds the shoreline as far out as sand from it can reach the district. The same grid as the
	## seawall's (CityShore), so the sand meets that exactly.
	func trace() -> void:
		var intSub: int = objTracer.intSub
		var rctSquares: Rect2i = squares().grow(ceili(reach() / coarse()) + 1)
		objTracer.pckAllShore = PackedVector2Array()
		for intCz: int in range(rctSquares.position.y, rctSquares.end.y):
			for intCx: int in range(rctSquares.position.x, rctSquares.end.x):
				if not (objTracer.mixed(intCx, intCz) or objTracer.mixed(intCx - 1, intCz) or objTracer.mixed(intCx + 1, intCz)
						or objTracer.mixed(intCx, intCz - 1) or objTracer.mixed(intCx, intCz + 1)):
					continue
				for intB: int in range(intSub):
					for intA: int in range(intSub):
						objTracer.fine_square(intCx * intSub + intA, intCz * intSub + intB, false)
		for intI: int in range(0, objTracer.pckAllShore.size() - 1, 2):
			var vc2P: Vector2 = objTracer.pckAllShore[intI]
			var vc2Q: Vector2 = objTracer.pckAllShore[intI + 1]
			arrShore.append(Vector4(vc2P.x, vc2P.y, vc2Q.x, vc2Q.y))

	func any_beach() -> bool:
		for vc4S: Vector4 in arrShore:
			if objBeach.amount(objData.fltOriginX + vc4S.x, objData.fltOriginZ + vc4S.y, dicNodesOwn) > 0.0:
				return true
		return false

	## The stretches of shoreline worth measuring to from anywhere in a coarse square.
	func near(vc2iSquare: Vector2i) -> PackedInt32Array:
		if dicNear.has(vc2iSquare):
			return dicNear[vc2iSquare]
		var fltSize: float = coarse()
		var vc2Mid: Vector2 = Vector2((float(vc2iSquare.x) + 0.5) * fltSize - objData.fltOriginX, (float(vc2iSquare.y) + 0.5) * fltSize - objData.fltOriginZ)
		var pckFar: PackedFloat32Array = PackedFloat32Array()
		var fltBest: float = INF
		for vc4S: Vector4 in arrShore:
			var fltD: float = CityBeach.closest(vc2Mid, vc4S).distance_to(vc2Mid)
			pckFar.append(fltD)
			fltBest = minf(fltBest, fltD)
		var pckOut: PackedInt32Array = PackedInt32Array()
		if fltBest < reach() + fltSize * 0.75:
			for intI: int in range(pckFar.size()):
				if pckFar[intI] <= fltBest + fltSize * 1.45:
					pckOut.append(intI)
		dicNear[vc2iSquare] = pckOut
		return pckOut

	## How far the sand has sunk at a spot on the shoreline, metres (0: a whole beach).
	func drop(vc2Shore: Vector2) -> float:
		var fltShare: float = objBeach.amount(objData.fltOriginX + vc2Shore.x, objData.fltOriginZ + vc2Shore.y, dicNodesOwn)
		if fltShare > 0.0:
			for intI: int in range(arrDecks.size()):
				var fltD: float = CityBeach.closest(vc2Shore, arrDecks[intI]).distance_to(vc2Shore) - pckDeckHalf[intI]
				fltShare = minf(fltShare, smoothstep(CityBeach.FLT_BRIDGE_NONE, CityBeach.FLT_BRIDGE_ALL, fltD))
		return (1.0 - fltShare) * (CityBeach.FLT_TOP - fltLow)

	## The sand's height fltFar metres out from vc2Shore, the nearest spot on the shoreline to vc2At.
	func height(vc2At: Vector2, vc2Shore: Vector2, fltFar: float) -> float:
		var fltSunk: float = drop(vc2Shore)
		if fltSunk >= CityBeach.FLT_TOP - fltLow - 0.001:
			return fltLow
		var fltDry: float = fltWidth * (1.0 + CityBeach.FLT_WOBBLE * clampf(CityRegion.noise_at(objBeach.noiChance,
			objData.fltOriginX + vc2Shore.x + 5101.0, objData.fltOriginZ + vc2Shore.y, CityBeach.FLT_WOBBLE_SCALE), -1.0, 1.0))
		var fltY: float = 0.0
		if fltFar < fltDry:
			var fltT: float = fltFar / fltDry
			# Nearly level by the footpath, a little steeper down by the water.
			fltY = lerpf(CityBeach.FLT_TOP, objData.fltWaterLevel, pow(fltT, 1.4))
			fltY += CityBeach.FLT_HUMP * 4.0 * fltT * (1.0 - fltT) * CityRegion.noise_at(objBeach.noiChance,
				objData.fltOriginX + vc2At.x, objData.fltOriginZ + vc2At.y, CityBeach.FLT_HUMP_SCALE)
		else:
			fltY = objData.fltWaterLevel - (fltFar - fltDry) * CityBeach.FLT_SLOPE_UNDER
		return maxf(fltY - fltSunk, fltLow)

	func point_height(vc2iAt: Vector2i) -> float:
		if dicHeights.has(vc2iAt):
			return dicHeights[vc2iAt]
		var vc2P: Vector2 = objTracer.point(vc2iAt.x, vc2iAt.y)
		var fltBest: float = INF
		var vc2Best: Vector2 = Vector2.ZERO
		for intI: int in near(Vector2i(floori(float(vc2iAt.x) / float(objTracer.intSub)), floori(float(vc2iAt.y) / float(objTracer.intSub)))):
			var vc2C: Vector2 = CityBeach.closest(vc2P, arrShore[intI])
			var fltD: float = vc2C.distance_squared_to(vc2P)
			if fltD < fltBest:
				fltBest = fltD
				vc2Best = vc2C
		var fltY: float = height(vc2P, vc2Best, sqrt(fltBest)) if fltBest < INF else fltLow
		dicHeights[vc2iAt] = fltY
		return fltY

	## The number of a triangle's corner: a grid point (vc2iA is vc2iB), or where the shore crosses the
	## grid line between two.
	func corner(vc2iA: Vector2i, vc2iB: Vector2i) -> int:
		var bolSwap: bool = vc2iB.y < vc2iA.y or (vc2iB.y == vc2iA.y and vc2iB.x < vc2iA.x)
		var vc4iKey: Vector4i = Vector4i(vc2iB.x, vc2iB.y, vc2iA.x, vc2iA.y) if bolSwap else Vector4i(vc2iA.x, vc2iA.y, vc2iB.x, vc2iB.y)
		if dicCorner.has(vc4iKey):
			return dicCorner[vc4iKey]
		var vc2P: Vector2 = objTracer.point(vc2iA.x, vc2iA.y) if vc2iA == vc2iB else objTracer.crossing(vc2iA, vc2iB)
		var fltY: float = point_height(vc2iA) if vc2iA == vc2iB else height(vc2P, vc2P, 0.0)
		dicCorner[vc4iKey] = pckAt.size()
		pckAt.append(Vector3(vc2P.x, fltY, vc2P.y))
		pckNormal.append(Vector3.ZERO)
		return pckAt.size() - 1

	func triangle(intA: int, intB: int, intC: int) -> void:
		var vc3A: Vector3 = pckAt[intA]
		var vc3B: Vector3 = pckAt[intB]
		var vc3C: Vector3 = pckAt[intC]
		if maxf(vc3A.y, maxf(vc3B.y, vc3C.y)) <= fltLow + 0.001:
			return
		# The fine squares wind the CityGeom way: clockwise from above, Godot's front.
		var vc3N: Vector3 = (vc3C - vc3A).cross(vc3B - vc3A)
		if vc3N.y <= 0.0001:
			return
		pckNormal[intA] += vc3N
		pckNormal[intB] += vc3N
		pckNormal[intC] += vc3N
		pckTris.append(intA)
		pckTris.append(intB)
		pckTris.append(intC)

	## The wet part of one small square, cut along the shore.
	func small_square(intI: int, intJ: int) -> void:
		var arrC: Array[Vector2i] = [Vector2i(intI, intJ), Vector2i(intI + 1, intJ), Vector2i(intI + 1, intJ + 1), Vector2i(intI, intJ + 1)]
		var arrWet: Array[bool] = []
		var intWet: int = 0
		for vc2iC: Vector2i in arrC:
			arrWet.append(objTracer.wet(vc2iC.x, vc2iC.y))
			intWet += int(arrWet[arrWet.size() - 1])
		if intWet == 0:
			return
		if intWet == 2 and arrWet[0] == arrWet[2]:
			# The land goes across from corner to corner: a bit of water at each of the other two.
			for intK: int in range(4):
				if arrWet[intK]:
					triangle(corner(arrC[(intK + 3) % 4], arrC[intK]), corner(arrC[intK], arrC[intK]), corner(arrC[intK], arrC[(intK + 1) % 4]))
			return
		var pckRound: PackedInt32Array = PackedInt32Array()
		for intK: int in range(4):
			var intN: int = (intK + 1) % 4
			if arrWet[intK]:
				pckRound.append(corner(arrC[intK], arrC[intK]))
			if arrWet[intK] != arrWet[intN]:
				pckRound.append(corner(arrC[intK], arrC[intN]))
		for intK: int in range(1, pckRound.size() - 1):
			triangle(pckRound[0], pckRound[intK], pckRound[intK + 1])

	## All the sand, into the district's data.
	func lay() -> void:
		var intSub: int = objTracer.intSub
		# A square further out too, so the light on the sand is the same both sides of the border.
		var rctSquares: Rect2i = squares().grow(1)
		for intCz: int in range(rctSquares.position.y, rctSquares.end.y):
			for intCx: int in range(rctSquares.position.x, rctSquares.end.x):
				if near(Vector2i(intCx, intCz)).is_empty():
					continue
				for intB: int in range(intSub):
					for intA: int in range(intSub):
						small_square(intCx * intSub + intA, intCz * intSub + intB)
		var pckInside: PackedByteArray = PackedByteArray()
		for intI: int in range(pckAt.size()):
			pckInside.append(1 if CityGeom.contains_convex(objData.pckPolygon, Vector2(pckAt[intI].x, pckAt[intI].z)) else 0)
			pckNormal[intI] = pckNormal[intI].normalized()
		var rctCell: Rect2 = CityHighwayStreets.box(objData.pckPolygon)
		for intT: int in range(0, pckTris.size(), 3):
			var intA: int = pckTris[intT]
			var intB: int = pckTris[intT + 1]
			var intC: int = pckTris[intT + 2]
			if pckInside[intA] + pckInside[intB] + pckInside[intC] == 3:
				for intI: int in [intA, intB, intC]:
					objData.pckSand.append(pckAt[intI])
					objData.pckSandNormals.append(pckNormal[intI])
				continue
			var pckFlat: PackedVector2Array = PackedVector2Array([Vector2(pckAt[intA].x, pckAt[intA].z), Vector2(pckAt[intB].x, pckAt[intB].z),
				Vector2(pckAt[intC].x, pckAt[intC].z)])
			if rctCell.intersects(CityHighwayStreets.box(pckFlat)):
				cut(pckFlat, intA, intB, intC)

	## A triangle across the district's border: the part inside it.
	func cut(pckFlat: PackedVector2Array, intA: int, intB: int, intC: int) -> void:
		var pckPart: PackedVector2Array = CityGeom.clip_convex(pckFlat, objData.pckPolygon)
		if pckPart.size() < 3 or absf(CityGeom.area(pckPart)) < 0.001:
			return
		pckPart = CityGeom.positive(pckPart)
		var vc2U: Vector2 = pckFlat[1] - pckFlat[0]
		var vc2V: Vector2 = pckFlat[2] - pckFlat[0]
		var fltAll: float = vc2U.cross(vc2V)
		var pckP: PackedVector3Array = PackedVector3Array()
		var pckN: PackedVector3Array = PackedVector3Array()
		for vc2P: Vector2 in pckPart:
			var fltB: float = (vc2P - pckFlat[0]).cross(vc2V) / fltAll
			var fltC: float = vc2U.cross(vc2P - pckFlat[0]) / fltAll
			pckP.append(Vector3(vc2P.x, pckAt[intA].y * (1.0 - fltB - fltC) + pckAt[intB].y * fltB + pckAt[intC].y * fltC, vc2P.y))
			pckN.append((pckNormal[intA] * (1.0 - fltB - fltC) + pckNormal[intB] * fltB + pckNormal[intC] * fltC).normalized())
		for intI: int in range(1, pckP.size() - 1):
			for intK: int in [0, intI, intI + 1]:
				objData.pckSand.append(pckP[intK])
				objData.pckSandNormals.append(pckN[intK])


## The nearest spot to vc2P on a segment (x, y to z, w).
static func closest(vc2P: Vector2, vc4S: Vector4) -> Vector2:
	return CityGeom.closest_on_segment(vc2P, Vector2(vc4S.x, vc4S.y), Vector2(vc4S.z, vc4S.w))
