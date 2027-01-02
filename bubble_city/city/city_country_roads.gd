class_name CityCountryRoads
extends RefCounted
## The roads out in the country (docs/DESIGN.md "Farmland"): two-lane roads that join the villages to each other
## and to a way off the land: a service station with ramps onto its highway, a gate where a giant wall runs through
## open land, or the city's nearest edge. And the farm tracks: from each lone farm to the nearest of those roads,
## or to a neighbour that is nearer to one. CityCountry puts them into the districts they cross.
##
## Nothing here is laid out as a whole. Which places are joined is a question about two places and what is near
## them, so every district finds the same roads whatever order districts are made in:
## - Two villages are joined if no third one is nearer to both, and no highway or wall lies between them.
## - A village is joined to the nearest station, gate or city edge it can reach without crossing a highway or wall,
##   unless a village it is joined to is nearer to one.
## - A station or gate is joined to the nearest village on each side, so the roads carry on past a highway or wall
##   only there: under the deck by the station's cross street, or through the wall.
## The way a road takes is looked for once over a grid of spots round the straight line, keeping to dry, gentle ground
## and clear of highways, and it is kept. Safe on worker threads.

enum Kind { VILLAGE, STATION, GATE, CITY }

## A road is as wide as the villages' lanes, a farm track narrower, metres.
const FLT_WIDTH: float = CityVillages.FLT_LANE_WIDTH
const FLT_TRACK_WIDTH: float = 3.6
## The roads are this wide out in the desert, widening over so many of their points to each side of where it begins.
const FLT_DESERT_WIDTH: float = 8.5
const INT_WIDEN: int = 5
## The farthest apart two villages, or a village and a station, gate or city edge, may be to be joined, metres.
const FLT_FAR_VILLAGE: float = 4600.0
const FLT_FAR_PORT: float = 5000.0
## A road stays within this much of the straight line, or this share of its length if that is more.
const FLT_STRAY: float = 700.0
const FLT_STRAY_SHARE: float = 0.3
## The grid its way is looked for on, metres, and how much more a spot costs: at most for wandering a little, and for
## each unit of steepness.
const FLT_GRID: float = 70.0
const FLT_WANDER: float = 1.6
const FLT_WANDER_SCALE: float = 420.0
const FLT_STEEP_COST: float = 24.0
const FLT_SLOPE_GRID: float = 160.0
## Kept clear of a highway's or wall's middle, of where highways meet, and round other villages past their lanes.
const FLT_ROUTE_CLEAR: float = 115.0
const FLT_CORNER_CLEAR: float = 480.0
const FLT_VILLAGE_CLEAR: float = 30.0
## The points of a road are this far apart, and its bends are smoothed over so many of them.
const FLT_STEP: float = 20.0
const FLT_SMOOTH: float = 3.5
## A track to a road, station or gate may be this long, and one to a neighbour this long, metres.
const FLT_FAR_TRACK: float = 1800.0
const FLT_FAR_FARM: float = 1300.0
## No lone farm stands this near a road, nor a road this near where one leaves the city by a highway.
const FLT_FARM_CLEAR: float = 48.0
const FLT_EDGE_CLEAR: float = 420.0
## Highways are looked up by squares of this size, metres.
const FLT_BLOCK: float = 2000.0


## A place roads lead to.
class Stop:
	extends RefCounted
	var strKey: String = ""
	var intKind: int = 0
	## World metres (64-bit).
	var fltX: float = 0.0
	var fltZ: float = 0.0
	## Where a road may leave it: [Vector2 from its middle, Vector2 direction, how far it then goes straight on].
	var arrExits: Array[Array] = []

	func to(objOther: Stop) -> Vector2:
		return Vector2(objOther.fltX - fltX, objOther.fltZ - fltZ)


## A road or track. Its points are metres from fltBaseX, fltBaseZ.
class Way:
	extends RefCounted
	var intId: int = 0
	var objA: Stop = null
	var objB: Stop = null
	var fltBaseX: float = 0.0
	var fltBaseZ: float = 0.0
	var pckLine: PackedVector2Array = PackedVector2Array()
	var rctBox: Rect2
	var bolTrack: bool = false
	## A track that ends at another farm, not at a road.
	var bolToFarm: bool = false
	## How wide each piece is (piece i from point i to i + 1), metres.
	var pckWide: PackedFloat32Array = PackedFloat32Array()

	func finish(objRegion: CityRegion) -> void:
		rctBox = CityHighwayStreets.box(pckLine)
		pckWide.resize(pckLine.size() - 1)
		pckWide.fill(FLT_TRACK_WIDTH if bolTrack else FLT_WIDTH)
		if bolTrack:
			return
		var pckDesert: PackedInt32Array = PackedInt32Array()
		for vc2P: Vector2 in pckLine:
			pckDesert.append(1 if CityDesert.is_desert(objRegion, fltBaseX + vc2P.x, fltBaseZ + vc2P.y) else 0)
		for intI: int in range(pckWide.size()):
			var intFrom: int = maxi(intI + 1 - INT_WIDEN, 0)
			var intTo: int = mini(intI + 1 + INT_WIDEN, pckLine.size())
			var intDry: int = 0
			for intK: int in range(intFrom, intTo):
				intDry += pckDesert[intK]
			pckWide[intI] = lerpf(FLT_WIDTH, FLT_DESERT_WIDTH, float(intDry) / float(intTo - intFrom))

	## How wide it is where it is nearest to a spot, metres.
	func width_near(fltX: float, fltZ: float) -> float:
		var vc2At: Vector2 = Vector2(fltX - fltBaseX, fltZ - fltBaseZ)
		var fltBest: float = INF
		var fltOut: float = FLT_WIDTH
		for intI: int in range(pckWide.size()):
			var fltFar: float = CityGeom.closest_on_segment(vc2At, pckLine[intI], pckLine[intI + 1]).distance_to(vc2At)
			if fltFar < fltBest:
				fltBest = fltFar
				fltOut = pckWide[intI]
		return fltOut

	func reaches(fltX0: float, fltZ0: float, fltX1: float, fltZ1: float, fltMargin: float) -> bool:
		return rctBox.grow(fltMargin).intersects(Rect2(fltX0 - fltBaseX, fltZ0 - fltBaseZ, fltX1 - fltX0, fltZ1 - fltZ0))

	## How far a spot is from it, metres, and the nearest point on it (world metres from its base).
	func nearest(fltX: float, fltZ: float) -> Vector3:
		var vc2At: Vector2 = Vector2(fltX - fltBaseX, fltZ - fltBaseZ)
		var vc3Out: Vector3 = Vector3(0.0, 0.0, INF)
		for intI: int in range(pckLine.size() - 1):
			var vc2On: Vector2 = CityGeom.closest_on_segment(vc2At, pckLine[intI], pckLine[intI + 1])
			var fltFar: float = vc2On.distance_to(vc2At)
			if fltFar < vc3Out.z:
				vc3Out = Vector3(vc2On.x, vc2On.y, fltFar)
		return vc3Out


var objCountry: CityCountry
var objLayout: CityLayout
var intSeed: int = 0
## Held while anything below is looked up or made (the same thread may take it again).
var objLock: Mutex = Mutex.new()
var dicVillages: Dictionary[Vector2i, Stop] = {}
var dicBlocks: Dictionary[Vector2i, Array] = {}
var dicPorts: Dictionary[String, Array] = {}
var dicPortOf: Dictionary[String, Stop] = {}
var dicCityOf: Dictionary[String, Stop] = {}
var dicJoined: Dictionary[String, bool] = {}
var dicWays: Dictionary[String, Way] = {}
var dicTracks: Dictionary[Vector2i, Way] = {}
var dicFarms: Dictionary[Vector2i, Array] = {}
var dicHeights: Dictionary[Vector2i, float] = {}


func _init(objCountryIn: CityCountry) -> void:
	objCountry = objCountryIn
	objLayout = objCountry.objLayout
	intSeed = CitySettings.hash_ints([objCountry.intSeed, 95])


## The water changed: look for everything again.
func clear() -> void:
	objLock.lock()
	for dicOne: Dictionary in [dicVillages, dicBlocks, dicPorts, dicPortOf, dicCityOf, dicJoined, dicWays, dicTracks, dicFarms, dicHeights]:
		dicOne.clear()
	objLock.unlock()


func enabled() -> bool:
	return objCountry.resSettings.bolCountryRoads and _spacing() > 0.0


func _spacing() -> float:
	return objLayout.objRegion.resPreset.fltVillageSpacing


func _village_size() -> float:
	return maxf(objLayout.objRegion.resPreset.fltVillageSize, 60.0)


# ---------------------------------------------------------------- what comes into a box

## The roads between villages, stations, gates and the city that come within fltMargin of a box, world metres.
func ways_in(fltX0: float, fltZ0: float, fltX1: float, fltZ1: float, fltMargin: float) -> Array[Way]:
	var arrOut: Array[Way] = []
	if not enabled():
		return arrOut
	objLock.lock()
	var fltFar: float = FLT_FAR_PORT + fltMargin
	var dicSeen: Dictionary[String, bool] = {}
	var rctNear: Rect2 = Rect2(-fltMargin, -fltMargin, fltX1 - fltX0 + fltMargin * 2.0, fltZ1 - fltZ0 + fltMargin * 2.0)
	for objVillage: Stop in villages_in(fltX0 - fltFar, fltZ0 - fltFar, fltX1 + fltFar, fltZ1 + fltFar):
		for objOther: Stop in _joined_to(objVillage, fltX0, fltZ0, rctNear):
			var bolFirst: bool = objVillage.strKey < objOther.strKey
			var objA: Stop = objVillage if bolFirst else objOther
			var objB: Stop = objOther if bolFirst else objVillage
			var strKey: String = objA.strKey + " " + objB.strKey
			if dicSeen.has(strKey) or not _may_reach(objA, objB, fltX0, fltZ0, rctNear):
				continue
			dicSeen[strKey] = true
			if not dicWays.has(strKey):
				dicWays[strKey] = _make_way(objA, objB, strKey)
			var objWay: Way = dicWays[strKey]
			if objWay != null and objWay.reaches(fltX0, fltZ0, fltX1, fltZ1, fltMargin):
				arrOut.append(objWay)
	objLock.unlock()
	return arrOut


## True if a road between two places may come into a box (metres from world fltX, fltZ), going by the straight line.
static func _may_reach(objA: Stop, objB: Stop, fltX: float, fltZ: float, rctNear: Rect2) -> bool:
	var fltStray: float = maxf(FLT_STRAY, objA.to(objB).length() * FLT_STRAY_SHARE) + 260.0
	var vc2A: Vector2 = Vector2(objA.fltX - fltX, objA.fltZ - fltZ)
	var vc2B: Vector2 = Vector2(objB.fltX - fltX, objB.fltZ - fltZ)
	if not rctNear.grow(fltStray).intersects(Rect2(vc2A.min(vc2B), (vc2B - vc2A).abs()).grow(1.0)):
		return false
	var vc2Mid: Vector2 = rctNear.get_center()
	return CityGeom.closest_on_segment(vc2Mid, vc2A, vc2B).distance_to(vc2Mid) < fltStray + rctNear.size.length() * 0.5


## The farm tracks that come within fltMargin of a box, world metres.
func tracks_in(fltX0: float, fltZ0: float, fltX1: float, fltZ1: float, fltMargin: float) -> Array[Way]:
	var arrOut: Array[Way] = []
	if not enabled():
		return arrOut
	objLock.lock()
	var fltFar: float = FLT_FAR_TRACK + fltMargin
	for vc2iSquare: Vector2i in _farm_squares(fltX0 - fltFar, fltZ0 - fltFar, fltX1 + fltFar, fltZ1 + fltFar):
		var varFarm: Variant = farm_at(vc2iSquare)
		if varFarm == null:
			continue
		# Only so far as it can go towards the box.
		var vc3Farm: Vector3 = varFarm
		var fltReach: float = _off_box(vc3Farm, fltX0, fltZ0, fltX1, fltZ1) - 60.0 - fltMargin
		if fltReach > FLT_FAR_TRACK * 1.1 or fltReach > maxf(_farm_reach(vc2iSquare), 60.0) * 1.1:
			continue
		var objWay: Way = track_of(vc2iSquare)
		if objWay != null and objWay.reaches(fltX0, fltZ0, fltX1, fltZ1, fltMargin):
			arrOut.append(objWay)
	objLock.unlock()
	return arrOut


# ---------------------------------------------------------------- the places

## The villages in a box, world metres.
func villages_in(fltX0: float, fltZ0: float, fltX1: float, fltZ1: float) -> Array[Stop]:
	var arrOut: Array[Stop] = []
	var fltEach: float = _spacing()
	for intGz: int in range(floori(fltZ0 / fltEach), floori(fltZ1 / fltEach) + 1):
		for intGx: int in range(floori(fltX0 / fltEach), floori(fltX1 / fltEach) + 1):
			var objStop: Stop = _village(Vector2i(intGx, intGz))
			if objStop != null and objStop.fltX >= fltX0 and objStop.fltX <= fltX1 and objStop.fltZ >= fltZ0 and objStop.fltZ <= fltZ1:
				arrOut.append(objStop)
	return arrOut


## The same, for other threads' use.
func villages_near(fltX0: float, fltZ0: float, fltX1: float, fltZ1: float) -> Array[Stop]:
	objLock.lock()
	var arrOut: Array[Stop] = villages_in(fltX0, fltZ0, fltX1, fltZ1)
	objLock.unlock()
	return arrOut


func _village(vc2iSquare: Vector2i) -> Stop:
	if dicVillages.has(vc2iSquare):
		return dicVillages[vc2iSquare]
	var objOut: Stop = null
	var varVillage: Variant = objCountry._village(vc2iSquare.x, vc2iSquare.y)
	if varVillage != null:
		var vc3V: Vector3 = varVillage
		objOut = Stop.new()
		objOut.strKey = "v%d,%d" % [vc2iSquare.x, vc2iSquare.y]
		objOut.intKind = Kind.VILLAGE
		objOut.fltX = vc3V.x
		objOut.fltZ = vc3V.y
		var intV: int = CitySettings.hash_ints([objCountry.intVillageSeed, 501, vc2iSquare.x, vc2iSquare.y])
		var fltMain: float = CityVillages.main_lane_reach(intV, _village_size())
		for vc3Arm: Vector3 in CityVillages.arms(intV, vc3V.z, _village_size()):
			var vc2Way: Vector2 = Vector2(vc3Arm.x, vc3Arm.y)
			# From the end of the lane, and straight on until it is clear of the houses along the others.
			objOut.arrExits.append([vc2Way * (vc3Arm.z - 1.0), vc2Way, fltMain - vc3Arm.z + 90.0])
	dicVillages[vc2iSquare] = objOut
	return objOut


## The highways and walls that may come into a box, world metres.
func _routes(fltX0: float, fltZ0: float, fltX1: float, fltZ1: float) -> Array[CityHighways.Route]:
	var arrOut: Array[CityHighways.Route] = []
	for intZ: int in range(floori(fltZ0 / FLT_BLOCK), floori(fltZ1 / FLT_BLOCK) + 1):
		for intX: int in range(floori(fltX0 / FLT_BLOCK), floori(fltX1 / FLT_BLOCK) + 1):
			var vc2iBlock: Vector2i = Vector2i(intX, intZ)
			if not dicBlocks.has(vc2iBlock):
				dicBlocks[vc2iBlock] = objLayout.routes_in(float(intX) * FLT_BLOCK, float(intZ) * FLT_BLOCK,
					float(intX + 1) * FLT_BLOCK, float(intZ + 1) * FLT_BLOCK)
			for objRoute: CityHighways.Route in dicBlocks[vc2iBlock]:
				if not arrOut.has(objRoute):
					arrOut.append(objRoute)
	return arrOut


## The two sides of a route's service station, or of each of a wall's gates out in open land.
func _ports_of(objRoute: CityHighways.Route) -> Array:
	if dicPorts.has(objRoute.strKey):
		return dicPorts[objRoute.strKey]
	var arrOut: Array = []
	var fltOx: float = float(objRoute.vc2iFrame.x) * objLayout.fltCell
	var fltOz: float = float(objRoute.vc2iFrame.y) * objLayout.fltCell
	var objStation: CityCountry.Station = null if objRoute.bolWall else objCountry.station_of(objRoute)
	if objStation != null:
		# Out of the back of the forecourt, and on from the far ramps' feet.
		var objNear: Stop = Stop.new()
		objNear.strKey = "s%s near" % objRoute.strKey
		objNear.intKind = Kind.STATION
		objNear.fltX = objStation.fltX
		objNear.fltZ = objStation.fltZ
		objNear.arrExits.append([-objStation.vc2Front * (CityCountry.VC2_FORECOURT.y * 0.5 - 1.0), -objStation.vc2Front, 70.0])
		var objFar: Stop = Stop.new()
		objFar.strKey = "s%s far" % objRoute.strKey
		objFar.intKind = Kind.STATION
		var vc2C: Vector2 = objRoute.point_at(objRoute.fltStation)
		objFar.fltX = fltOx + vc2C.x
		objFar.fltZ = fltOz + vc2C.y
		objFar.arrExits.append([objStation.vc2Front * (objRoute.ramp_side(CityHighways.FLT_RAMP_FOOT) + CityHighways.FLT_RAMP_WIDTH * 0.5 - 1.0),
			objStation.vc2Front, 130.0])
		arrOut = [objNear, objFar]
	for fltGate: float in objRoute.pckOpenGates:
		var vc2C: Vector2 = objRoute.point_at(fltGate)
		for fltSide: float in [1.0, -1.0]:
			var vc2N: Vector2 = objRoute.right_at(fltGate) * fltSide
			var objGate: Stop = Stop.new()
			objGate.strKey = "g%s %d %d" % [objRoute.strKey, roundi(fltGate), int(fltSide)]
			objGate.intKind = Kind.GATE
			objGate.fltX = fltOx + vc2C.x
			objGate.fltZ = fltOz + vc2C.y
			objGate.arrExits.append([vc2N * (objRoute.fltHalf + 5.0), vc2N, 100.0])
			arrOut.append(objGate)
	dicPorts[objRoute.strKey] = arrOut
	return arrOut


func _ports_in(fltX0: float, fltZ0: float, fltX1: float, fltZ1: float) -> Array[Stop]:
	var arrOut: Array[Stop] = []
	for objRoute: CityHighways.Route in _routes(fltX0, fltZ0, fltX1, fltZ1):
		for objStop: Stop in _ports_of(objRoute):
			if objStop.fltX >= fltX0 and objStop.fltX <= fltX1 and objStop.fltZ >= fltZ0 and objStop.fltZ <= fltZ1:
				arrOut.append(objStop)
	return arrOut


# ---------------------------------------------------------------- which are joined

## True if a highway or a standing wall lies between two places. From where a road leaves them, so a station is not
## behind its own highway.
func _is_cut(objA: Stop, objB: Stop) -> bool:
	var vc2Ab: Vector2 = objA.to(objB)
	var vc2From: Vector2 = _port_exit(objA)
	var vc2To: Vector2 = vc2Ab + _port_exit(objB)
	var vc2Low: Vector2 = vc2From.min(vc2To)
	var vc2High: Vector2 = vc2From.max(vc2To)
	for objRoute: CityHighways.Route in _routes(objA.fltX + vc2Low.x, objA.fltZ + vc2Low.y, objA.fltX + vc2High.x, objA.fltZ + vc2High.y):
		var vc2Shift: Vector2 = Vector2(float(objRoute.vc2iFrame.x) * objLayout.fltCell - objA.fltX, float(objRoute.vc2iFrame.y) * objLayout.fltCell - objA.fltZ)
		if not Rect2(vc2Low - vc2Shift, vc2High - vc2Low).grow(1.0).intersects(objRoute.rctBox):
			continue
		var intLast: int = objRoute.pckFine.size() - 1
		for intI: int in range(0, intLast, 5):
			var vc2P: Vector2 = objRoute.pckFine[intI] + vc2Shift
			var vc2Q: Vector2 = objRoute.pckFine[mini(intI + 5, intLast)] + vc2Shift
			if CityGeom.segment_cross(vc2From, vc2To, vc2P, vc2Q) != null:
				return true
	return false


## How far out a road from a station or gate has got before it may turn.
func _port_exit(objStop: Stop) -> Vector2:
	if objStop.intKind == Kind.VILLAGE:
		return Vector2.ZERO
	var arrExit: Array = objStop.arrExits[0]
	return (arrExit[0] as Vector2) + (arrExit[1] as Vector2) * 60.0


func _is_joined(objA: Stop, objB: Stop) -> bool:
	var strKey: String = objA.strKey + " " + objB.strKey if objA.strKey < objB.strKey else objB.strKey + " " + objA.strKey
	if dicJoined.has(strKey):
		return dicJoined[strKey]
	var fltFar: float = objA.to(objB).length()
	var bolJoined: bool = fltFar <= FLT_FAR_VILLAGE
	if bolJoined:
		for objThird: Stop in villages_in(objA.fltX - fltFar, objA.fltZ - fltFar, objA.fltX + fltFar, objA.fltZ + fltFar):
			if objThird != objA and objThird != objB and maxf(objThird.to(objA).length(), objThird.to(objB).length()) < fltFar \
					and not _is_cut(objThird, objA) and not _is_cut(objThird, objB):
				bolJoined = false
				break
	bolJoined = bolJoined and not _is_cut(objA, objB)
	dicJoined[strKey] = bolJoined
	return bolJoined


## The nearest station or gate a village can reach, or null.
func port_of(objVillage: Stop) -> Stop:
	if not dicPortOf.has(objVillage.strKey):
		dicPortOf[objVillage.strKey] = _nearest_open(objVillage, _ports_in(objVillage.fltX - FLT_FAR_PORT, objVillage.fltZ - FLT_FAR_PORT,
			objVillage.fltX + FLT_FAR_PORT, objVillage.fltZ + FLT_FAR_PORT), FLT_FAR_PORT)
	return dicPortOf[objVillage.strKey]


func _nearest_open(objFrom: Stop, arrStops: Array[Stop], fltFar: float) -> Stop:
	var arrNear: Array[Stop] = arrStops.filter(func(objStop: Stop) -> bool: return objStop != objFrom and objFrom.to(objStop).length() <= fltFar)
	arrNear.sort_custom(func(objA: Stop, objB: Stop) -> bool: return objFrom.to(objA).length_squared() < objFrom.to(objB).length_squared())
	for objStop: Stop in arrNear:
		if not _is_cut(objFrom, objStop):
			return objStop
	return null


## The nearest street at the city's edge a village can reach, or null.
func city_of(objVillage: Stop) -> Stop:
	if not dicCityOf.has(objVillage.strKey):
		dicCityOf[objVillage.strKey] = _city_edge(objVillage)
	return dicCityOf[objVillage.strKey]


func _city_edge(objVillage: Stop) -> Stop:
	var fltCell: float = objLayout.fltCell
	var vc2iHere: Vector2i = objLayout.cell_at(objVillage.fltX, objVillage.fltZ)
	var arrStops: Array[Stop] = []
	var fltBest: float = FLT_FAR_PORT
	for intRing: int in range(1, ceili(FLT_FAR_PORT / fltCell) + 1):
		if float(intRing - 2) * fltCell > fltBest:
			break
		for vc2iCell: Vector2i in CityFinder._ring(vc2iHere, intRing):
			if not objLayout.cell_builds(vc2iCell):
				continue
			var arrVor: Array = objLayout.voronoi(vc2iCell)
			var pckPoly: PackedVector2Array = arrVor[0]
			var arrNeighbours: Array[Vector2i] = arrVor[1]
			var fltOx: float = float(vc2iCell.x) * fltCell
			var fltOz: float = float(vc2iCell.y) * fltCell
			for intI: int in range(pckPoly.size()):
				var vc2P: Vector2 = pckPoly[intI]
				var vc2Q: Vector2 = pckPoly[(intI + 1) % pckPoly.size()]
				if vc2P.distance_to(vc2Q) < 110.0 or objLayout.cell_builds(arrNeighbours[intI]):
					continue
				var vc2Mid: Vector2 = (vc2P + vc2Q) * 0.5
				var objStop: Stop = Stop.new()
				objStop.strKey = "c%d,%d %d,%d" % [vc2iCell.x, vc2iCell.y, arrNeighbours[intI].x, arrNeighbours[intI].y]
				objStop.intKind = Kind.CITY
				objStop.fltX = fltOx + vc2Mid.x
				objStop.fltZ = fltOz + vc2Mid.y
				var fltFar: float = objVillage.to(objStop).length()
				if fltFar > FLT_FAR_PORT:
					continue
				var vc2Out: Vector2 = Vector2(vc2Q.y - vc2P.y, vc2P.x - vc2Q.x).normalized()
				if not CityGeom.contains_convex(pckPoly, vc2Mid - vc2Out * 2.0):
					vc2Out = -vc2Out
				if objStop.to(objVillage).dot(vc2Out) < 0.0 or not _is_dry_edge(objStop, vc2P - vc2Mid, vc2Q - vc2Mid, vc2Out):
					continue
				objStop.arrExits.append([Vector2.ZERO, vc2Out, 80.0])
				arrStops.append(objStop)
				fltBest = minf(fltBest, fltFar)
	return _nearest_open(objVillage, arrStops, FLT_FAR_PORT)


## True if a street really runs along that edge of the city: dry from end to end, and no highway or wall beside it.
func _is_dry_edge(objStop: Stop, vc2P: Vector2, vc2Q: Vector2, vc2Out: Vector2) -> bool:
	for fltT: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
		var vc2At: Vector2 = vc2P.lerp(vc2Q, fltT)
		for fltOff: float in [-40.0, 0.0, 40.0]:
			if objLayout.objRegion.is_water(objStop.fltX + vc2At.x + vc2Out.x * fltOff, objStop.fltZ + vc2At.y + vc2Out.y * fltOff):
				return false
	return _route_gap(objStop.fltX, objStop.fltZ) >= FLT_EDGE_CLEAR


## How far a spot is from the nearest highway or wall, metres, if one is near.
func _route_gap(fltX: float, fltZ: float) -> float:
	var fltBest: float = INF
	for objRoute: CityHighways.Route in _routes(fltX - 600.0, fltZ - 600.0, fltX + 600.0, fltZ + 600.0):
		var vc2At: Vector2 = Vector2(fltX - float(objRoute.vc2iFrame.x) * objLayout.fltCell, fltZ - float(objRoute.vc2iFrame.y) * objLayout.fltCell)
		if not objRoute.rctBox.grow(600.0).has_point(vc2At):
			continue
		for intI: int in range(0, objRoute.pckFine.size(), 2):
			fltBest = minf(fltBest, objRoute.pckFine[intI].distance_to(vc2At))
	return fltBest


## Everything a village's own roads go to, but for those that can't come into a box (as _may_reach; the quick test first).
func _joined_to(objVillage: Stop, fltX: float, fltZ: float, rctNear: Rect2) -> Array[Stop]:
	var arrOut: Array[Stop] = []
	for objOther: Stop in villages_in(objVillage.fltX - FLT_FAR_VILLAGE, objVillage.fltZ - FLT_FAR_VILLAGE, objVillage.fltX + FLT_FAR_VILLAGE,
			objVillage.fltZ + FLT_FAR_VILLAGE):
		if objOther != objVillage and _may_reach(objVillage, objOther, fltX, fltZ, rctNear) and _is_joined(objVillage, objOther):
			arrOut.append(objOther)
	# The furthest a road to a station, gate or city edge can come from the village.
	var vc2At: Vector2 = Vector2(objVillage.fltX - fltX, objVillage.fltZ - fltZ)
	if vc2At.clamp(rctNear.position, rctNear.end).distance_to(vc2At) > FLT_FAR_PORT + FLT_STRAY:
		return arrOut
	for objPort: Stop in _ports_in(objVillage.fltX - FLT_FAR_PORT, objVillage.fltZ - FLT_FAR_PORT, objVillage.fltX + FLT_FAR_PORT, objVillage.fltZ + FLT_FAR_PORT):
		# Its own way off the land, or the way on past a highway or wall.
		if _may_reach(objVillage, objPort, fltX, fltZ, rctNear) and ((port_of(objVillage) == objPort and _needs(objVillage, objPort, port_of))
				or _nearest_village(objPort) == objVillage):
			arrOut.append(objPort)
	var objCity: Stop = city_of(objVillage)
	if objCity != null and _may_reach(objVillage, objCity, fltX, fltZ, rctNear) and _needs(objVillage, objCity, city_of):
		arrOut.append(objCity)
	return arrOut


## False if a village it is joined to is nearer to a way off the land of that sort (port_of or city_of).
func _needs(objVillage: Stop, objPort: Stop, cbOf: Callable) -> bool:
	var fltFar: float = objVillage.to(objPort).length()
	for objOther: Stop in villages_in(objVillage.fltX - FLT_FAR_VILLAGE, objVillage.fltZ - FLT_FAR_VILLAGE, objVillage.fltX + FLT_FAR_VILLAGE,
			objVillage.fltZ + FLT_FAR_VILLAGE):
		if objOther == objVillage or objVillage.to(objOther).length() >= fltFar * 1.3 or not _is_joined(objVillage, objOther):
			continue
		var objTheirs: Stop = cbOf.call(objOther)
		if objTheirs != null and objOther.to(objTheirs).length() < fltFar:
			return false
	return true


func _nearest_village(objPort: Stop) -> Stop:
	if not dicPortOf.has(objPort.strKey):
		dicPortOf[objPort.strKey] = _nearest_open(objPort, villages_in(objPort.fltX - FLT_FAR_PORT, objPort.fltZ - FLT_FAR_PORT,
			objPort.fltX + FLT_FAR_PORT, objPort.fltZ + FLT_FAR_PORT), FLT_FAR_PORT)
	return dicPortOf[objPort.strKey]


# ---------------------------------------------------------------- the way a road takes

## The land's height at a spot of a wide grid (FLT_SLOPE_GRID), kept.
func _coarse_height(intX: int, intZ: int) -> float:
	var vc2iAt: Vector2i = Vector2i(intX, intZ)
	if not dicHeights.has(vc2iAt):
		dicHeights[vc2iAt] = CityGen.natural_height(float(intX) * FLT_SLOPE_GRID, float(intZ) * FLT_SLOPE_GRID)
	return dicHeights[vc2iAt]


## How steep the land is round a spot, going by that grid.
func _steepness(fltX: float, fltZ: float) -> float:
	var intX: int = floori(fltX / FLT_SLOPE_GRID)
	var intZ: int = floori(fltZ / FLT_SLOPE_GRID)
	var flt00: float = _coarse_height(intX, intZ)
	var flt10: float = _coarse_height(intX + 1, intZ)
	var flt01: float = _coarse_height(intX, intZ + 1)
	var flt11: float = _coarse_height(intX + 1, intZ + 1)
	return maxf(maxf(flt00, flt10), maxf(flt01, flt11)) / FLT_SLOPE_GRID - minf(minf(flt00, flt10), minf(flt01, flt11)) / FLT_SLOPE_GRID


## The exit of a place that points best towards vc2To and leads over open land, or [].
func _best_exit(objStop: Stop, vc2To: Vector2) -> Array:
	var arrOrder: Array[Array] = objStop.arrExits.duplicate()
	arrOrder.sort_custom(func(arrA: Array, arrB: Array) -> bool:
		return (vc2To - (arrA[0] as Vector2)).normalized().dot(arrA[1]) > (vc2To - (arrB[0] as Vector2)).normalized().dot(arrB[1]))
	for arrExit: Array in arrOrder:
		var bolGood: bool = true
		var fltAlong: float = 20.0
		while fltAlong <= float(arrExit[2]) + 30.0 and bolGood:
			var vc2P: Vector2 = (arrExit[0] as Vector2) + (arrExit[1] as Vector2) * fltAlong
			bolGood = objCountry.is_open(objStop.fltX + vc2P.x, objStop.fltZ + vc2P.y)
			fltAlong += 20.0
		if bolGood:
			return arrExit
	return []


func _make_way(objA: Stop, objB: Stop, strKey: String) -> Way:
	var vc2Ab: Vector2 = objA.to(objB)
	var arrFrom: Array = _best_exit(objA, vc2Ab)
	var arrTo: Array = _best_exit(objB, -vc2Ab)
	if arrFrom.is_empty() or arrTo.is_empty():
		return null
	# All in metres from A.
	var vc2Foot0: Vector2 = arrFrom[0]
	var vc2Foot1: Vector2 = vc2Ab + (arrTo[0] as Vector2)
	var vc2S: Vector2 = vc2Foot0 + (arrFrom[1] as Vector2) * float(arrFrom[2])
	var vc2E: Vector2 = vc2Foot1 + (arrTo[1] as Vector2) * float(arrTo[2])
	# On a finer grid where the first finds none.
	for fltGrid: float in [FLT_GRID, FLT_GRID * 0.5]:
		var pckMiddle: PackedVector2Array = _search(objA, objB, vc2S, vc2E, fltGrid)
		if pckMiddle.is_empty():
			continue
		var objWay: Way = _smooth_way(objA, objB, strKey, vc2Foot0, pckMiddle, vc2Foot1)
		if objWay != null:
			return objWay
	return null


func _smooth_way(objA: Stop, objB: Stop, strKey: String, vc2Foot0: Vector2, pckMiddle: PackedVector2Array, vc2Foot1: Vector2) -> Way:
	var pckLine: PackedVector2Array = PackedVector2Array([vc2Foot0])
	pckLine.append_array(pckMiddle)
	pckLine.append(vc2Foot1)
	pckLine = CityHighways._even(pckLine, FLT_STEP)
	for fltSmooth: float in [FLT_SMOOTH, 1.5]:
		var pckTry: PackedVector2Array = CityHighways._even(CityHighways._blur(pckLine, fltSmooth), FLT_STEP)
		if _is_clear(objA.fltX, objA.fltZ, pckTry, 2):
			var objWay: Way = Way.new()
			objWay.intId = CitySettings.hash_ints([intSeed, strKey.hash()])
			objWay.objA = objA
			objWay.objB = objB
			objWay.fltBaseX = objA.fltX
			objWay.fltBaseZ = objA.fltZ
			objWay.pckLine = pckTry
			objWay.finish(objLayout.objRegion)
			return objWay
	return null


## True if a line's points lie on open land, but for intEnds at each end (which touch the city or a forecourt).
func _is_clear(fltX: float, fltZ: float, pckLine: PackedVector2Array, intEnds: int) -> bool:
	for intI: int in range(intEnds, pckLine.size() - intEnds):
		if not objCountry.is_open(fltX + pckLine[intI].x, fltZ + pckLine[intI].y):
			return false
	return true


## The cheapest way from vc2S to vc2E (metres from A) over the grid, both ends included. Empty if there is none.
func _search(objA: Stop, objB: Stop, vc2S: Vector2, vc2E: Vector2, fltGrid: float) -> PackedVector2Array:
	if vc2S.distance_to(vc2E) < fltGrid * 2.5:
		return PackedVector2Array([vc2S, vc2E])
	var fltStray: float = maxf(FLT_STRAY, vc2S.distance_to(vc2E) * FLT_STRAY_SHARE)
	var vc2Low: Vector2 = vc2S.min(vc2E) - Vector2.ONE * fltStray
	var vc2High: Vector2 = vc2S.max(vc2E) + Vector2.ONE * fltStray
	# The grid's spots are the same whichever road asks, so roads that run together do so exactly.
	var intX0: int = floori((objA.fltX + vc2Low.x) / fltGrid)
	var intZ0: int = floori((objA.fltZ + vc2Low.y) / fltGrid)
	var intW: int = ceili((vc2High.x - vc2Low.x) / fltGrid) + 2
	var intH: int = ceili((vc2High.y - vc2Low.y) / fltGrid) + 2
	var vc2Zero: Vector2 = Vector2(float(intX0) * fltGrid - objA.fltX, float(intZ0) * fltGrid - objA.fltZ)
	var pckShut: PackedByteArray = PackedByteArray()
	pckShut.resize(intW * intH)
	_shut_near(objA, objB, pckShut, intW, intH, objA.fltX + vc2Zero.x, objA.fltZ + vc2Zero.y, fltGrid)
	var objGrid: AStarGrid2D = AStarGrid2D.new()
	objGrid.region = Rect2i(0, 0, intW, intH)
	objGrid.cell_size = Vector2.ONE * fltGrid
	objGrid.offset = vc2Zero
	objGrid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	objGrid.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	objGrid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	objGrid.update()
	var vc2iFrom: Vector2i = Vector2i(((vc2S - vc2Zero) / fltGrid).round())
	var vc2iTo: Vector2i = Vector2i(((vc2E - vc2Zero) / fltGrid).round())
	for intZ: int in range(intH):
		for intX: int in range(intW):
			var vc2iAt: Vector2i = Vector2i(intX, intZ)
			if vc2iAt == vc2iFrom or vc2iAt == vc2iTo:
				continue
			var vc2P: Vector2 = vc2Zero + Vector2(vc2iAt) * fltGrid
			var fltPx: float = objA.fltX + vc2P.x
			var fltPz: float = objA.fltZ + vc2P.y
			if pckShut[intZ * intW + intX] == 1 or CityGeom.closest_on_segment(vc2P, vc2S, vc2E).distance_to(vc2P) > fltStray:
				objGrid.set_point_solid(vc2iAt)
				continue
			if not objCountry.is_open(fltPx, fltPz):
				# And the spots round it, so the road's bends keep clear of a shore.
				for intNz: int in range(maxi(intZ - 1, 0), mini(intZ + 2, intH)):
					for intNx: int in range(maxi(intX - 1, 0), mini(intX + 2, intW)):
						if Vector2i(intNx, intNz) != vc2iFrom and Vector2i(intNx, intNz) != vc2iTo:
							objGrid.set_point_solid(Vector2i(intNx, intNz))
				continue
			var fltWander: float = CityHighways._lattice(fltPx, fltPz, FLT_WANDER_SCALE, func(intLx: int, intLz: int) -> float:
				return CitySettings.rand01([intSeed, 3, intLx, intLz]))
			objGrid.set_point_weight_scale(vc2iAt, 1.0 + FLT_WANDER * fltWander + FLT_STEEP_COST * maxf(_steepness(fltPx, fltPz) - 0.03, 0.0))
	var pckPath: PackedVector2Array = objGrid.get_point_path(vc2iFrom, vc2iTo)
	if pckPath.size() < 2:
		return PackedVector2Array()
	pckPath[0] = vc2S
	pckPath[pckPath.size() - 1] = vc2E
	return pckPath


## Marks the grid spots too near highways, walls, where they meet, and villages (the grid starts at world fltX, fltZ).
func _shut_near(objA: Stop, objB: Stop, pckShut: PackedByteArray, intW: int, intH: int, fltX: float, fltZ: float,
		fltGrid: float) -> void:
	var fltX1: float = fltX + float(intW) * fltGrid
	var fltZ1: float = fltZ + float(intH) * fltGrid
	for objRoute: CityHighways.Route in _routes(fltX - 500.0, fltZ - 500.0, fltX1 + 500.0, fltZ1 + 500.0):
		var vc2Shift: Vector2 = Vector2(float(objRoute.vc2iFrame.x) * objLayout.fltCell - fltX, float(objRoute.vc2iFrame.y) * objLayout.fltCell - fltZ)
		var intLast: int = objRoute.pckFine.size() - 1
		for intI: int in range(intLast + 1):
			_shut_disc(pckShut, intW, intH, objRoute.pckFine[intI] + vc2Shift, FLT_CORNER_CLEAR if (intI == 0 or intI == intLast) else FLT_ROUTE_CLEAR, fltGrid)
	for objVillage: Stop in villages_in(fltX - 500.0, fltZ - 500.0, fltX1 + 500.0, fltZ1 + 500.0):
		var fltOut: float = float((objVillage.arrExits[0][0] as Vector2).length()) + (FLT_VILLAGE_CLEAR if objVillage == objA or objVillage == objB else FLT_VILLAGE_CLEAR * 3.0)
		_shut_disc(pckShut, intW, intH, Vector2(objVillage.fltX - fltX, objVillage.fltZ - fltZ), fltOut, fltGrid)


static func _shut_disc(pckShut: PackedByteArray, intW: int, intH: int, vc2At: Vector2, fltR: float, fltGrid: float) -> void:
	for intZ: int in range(maxi(ceili((vc2At.y - fltR) / fltGrid), 0), mini(floori((vc2At.y + fltR) / fltGrid), intH - 1) + 1):
		for intX: int in range(maxi(ceili((vc2At.x - fltR) / fltGrid), 0), mini(floori((vc2At.x + fltR) / fltGrid), intW - 1) + 1):
			if (Vector2(float(intX), float(intZ)) * fltGrid).distance_to(vc2At) <= fltR:
				pckShut[intZ * intW + intX] = 1


# ---------------------------------------------------------------- farms and their tracks

static func _farm_squares(fltX0: float, fltZ0: float, fltX1: float, fltZ1: float) -> Array[Vector2i]:
	var arrOut: Array[Vector2i] = []
	for intGz: int in range(floori(fltZ0 / CityVillages.FLT_FARM_SPACING), floori(fltZ1 / CityVillages.FLT_FARM_SPACING) + 1):
		for intGx: int in range(floori(fltX0 / CityVillages.FLT_FARM_SPACING), floori(fltX1 / CityVillages.FLT_FARM_SPACING) + 1):
			arrOut.append(Vector2i(intGx, intGz))
	return arrOut


## The lone farm of a grid square as (world x, world z, which way it faces), or null: none there, or a road, highway or
## service station has its place.
func farm_at(vc2iSquare: Vector2i) -> Variant:
	objLock.lock()
	if not dicFarms.has(vc2iSquare):
		dicFarms[vc2iSquare] = _look_for_farm(vc2iSquare)
	var arrFarm: Array = dicFarms[vc2iSquare]
	objLock.unlock()
	return arrFarm[0]


## How far a farm is from a box, metres.
static func _off_box(vc3Farm: Vector3, fltX0: float, fltZ0: float, fltX1: float, fltZ1: float) -> float:
	return Vector2(maxf(maxf(fltX0 - vc3Farm.x, vc3Farm.x - fltX1), 0.0), maxf(maxf(fltZ0 - vc3Farm.y, vc3Farm.y - fltZ1), 0.0)).length()


## The track of the farm in a square, or null.
func track_of(vc2iSquare: Vector2i) -> Way:
	objLock.lock()
	if not dicTracks.has(vc2iSquare):
		var varFarm: Variant = farm_at(vc2iSquare)
		dicTracks[vc2iSquare] = null if varFarm == null else _make_track(vc2iSquare, varFarm)
	var objWay: Way = dicTracks[vc2iSquare]
	objLock.unlock()
	return objWay


## How far the farm of a square is from the nearest road, station or gate, metres (INF: none near).
func _farm_reach(vc2iSquare: Vector2i) -> float:
	farm_at(vc2iSquare)
	return dicFarms[vc2iSquare][1]


func _look_for_farm(vc2iSquare: Vector2i) -> Array:
	var varFarm: Variant = CityVillages.farm_at(objLayout.objRegion, objCountry.intVillageSeed, vc2iSquare.x, vc2iSquare.y)
	if varFarm == null:
		return [null, INF]
	var vc3Farm: Vector3 = varFarm
	var fltBest: float = INF
	# Near by first: laying out every road far round takes long.
	for fltLook: float in [450.0, 900.0, FLT_FAR_TRACK]:
		for objWay: Way in ways_in(vc3Farm.x, vc3Farm.y, vc3Farm.x, vc3Farm.y, fltLook):
			fltBest = minf(fltBest, objWay.nearest(vc3Farm.x, vc3Farm.y).z)
		if fltBest <= fltLook:
			break
	for objPort: Stop in _ports_in(vc3Farm.x - FLT_FAR_TRACK, vc3Farm.y - FLT_FAR_TRACK, vc3Farm.x + FLT_FAR_TRACK, vc3Farm.y + FLT_FAR_TRACK):
		fltBest = minf(fltBest, maxf(Vector2(objPort.fltX - vc3Farm.x, objPort.fltZ - vc3Farm.y).length(), FLT_FARM_CLEAR))
	if fltBest < FLT_FARM_CLEAR or _route_gap(vc3Farm.x, vc3Farm.y) < 90.0:
		return [null, INF]
	# Out in the desert nobody lives far from a service station, nor right beside one.
	if CityDesert.is_desert(objLayout.objRegion, vc3Farm.x, vc3Farm.y) and (fltBest > FLT_FAR_TRACK or fltBest < CityDesert.FLT_STATION_CLEAR):
		return [null, INF]
	return [vc3Farm, fltBest]


func _make_track(vc2iSquare: Vector2i, vc3Farm: Vector3) -> Way:
	var fltMine: float = _farm_reach(vc2iSquare)
	# Where it could go, nearest first: [how far, world x, world z, and the neighbour's square if it is one].
	var arrTo: Array[Array] = []
	for vc2iOther: Vector2i in _farm_squares(vc3Farm.x - FLT_FAR_FARM, vc3Farm.y - FLT_FAR_FARM, vc3Farm.x + FLT_FAR_FARM, vc3Farm.y + FLT_FAR_FARM):
		var varOther: Variant = farm_at(vc2iOther) if vc2iOther != vc2iSquare else null
		if varOther == null:
			continue
		var vc3Other: Vector3 = varOther
		var fltFar: float = Vector2(vc3Other.x - vc3Farm.x, vc3Other.y - vc3Farm.y).length()
		if fltFar <= FLT_FAR_FARM and _farm_reach(vc2iOther) < fltMine - 40.0 and (fltFar < fltMine * 0.8 or fltMine > FLT_FAR_TRACK):
			var vc2Yard: Vector2 = Vector2(sin(vc3Other.z), cos(vc3Other.z)) * 24.0
			arrTo.append([fltFar, vc3Other.x + vc2Yard.x, vc3Other.y + vc2Yard.y, vc2iOther])
	for objWay: Way in ways_in(vc3Farm.x, vc3Farm.y, vc3Farm.x, vc3Farm.y, minf(maxf(fltMine * 1.5, 450.0), FLT_FAR_TRACK)):
		var vc3On: Vector3 = objWay.nearest(vc3Farm.x, vc3Farm.y)
		if vc3On.z <= FLT_FAR_TRACK:
			# Up to the road's side, under its edge.
			var vc2Back: Vector2 = Vector2(vc3Farm.x - objWay.fltBaseX - vc3On.x, vc3Farm.y - objWay.fltBaseZ - vc3On.y).normalized() * (objWay.width_near(vc3Farm.x, vc3Farm.y) * 0.5 - 0.6)
			arrTo.append([vc3On.z, objWay.fltBaseX + vc3On.x + vc2Back.x, objWay.fltBaseZ + vc3On.y + vc2Back.y])
	for objPort: Stop in _ports_in(vc3Farm.x - FLT_FAR_TRACK, vc3Farm.y - FLT_FAR_TRACK, vc3Farm.x + FLT_FAR_TRACK, vc3Farm.y + FLT_FAR_TRACK):
		var arrExit: Array = objPort.arrExits[0]
		var vc2Foot: Vector2 = (arrExit[0] as Vector2) + (arrExit[1] as Vector2) * 1.0
		arrTo.append([Vector2(objPort.fltX - vc3Farm.x, objPort.fltZ - vc3Farm.y).length(), objPort.fltX + vc2Foot.x, objPort.fltZ + vc2Foot.y, arrExit[1]])
	arrTo.sort_custom(func(arrA: Array, arrB: Array) -> bool: return float(arrA[0]) < float(arrB[0]))
	var intMine: int = CitySettings.hash_ints([intSeed, 7, vc2iSquare.x, vc2iSquare.y])
	var vc2Out: Vector2 = Vector2(sin(vc3Farm.z), cos(vc3Farm.z)) * 26.0
	var arrHouses: Array[Vector2] = _houses(vc2iSquare, vc3Farm.x, vc3Farm.y)
	for arrGoal: Array in arrTo:
		var vc2Goal: Vector2 = Vector2(float(arrGoal[1]) - vc3Farm.x, float(arrGoal[2]) - vc3Farm.y)
		# On to a neighbour only if there is a way on from there.
		if arrGoal.size() > 3 and arrGoal[3] is Vector2i and track_of(arrGoal[3]) == null:
			continue
		# Up to a station or gate the way its road leaves it.
		var bolPort: bool = arrGoal.size() > 3 and arrGoal[3] is Vector2
		var vc2Last: Vector2 = vc2Goal
		if bolPort:
			vc2Goal += (arrGoal[3] as Vector2) * 110.0
		var fltLong: float = vc2Out.distance_to(vc2Goal)
		var vc2Side: Vector2 = (vc2Goal - vc2Out).orthogonal() * 0.12 * (1.0 if CitySettings.rand01([intMine, 1]) < 0.5 else -1.0)
		var arrAlong: Array[Vector2] = arrHouses.duplicate()
		if arrGoal.size() > 3 and arrGoal[3] is Vector2i:
			arrAlong.append_array(_houses(arrGoal[3], vc3Farm.x, vc3Farm.y))
		for fltBend: float in [1.0, -1.0, 0.0, 2.5, -2.5]:
			var pckLine: PackedVector2Array = PackedVector2Array([Vector2.ZERO, vc2Out])
			if vc2Goal.dot(vc2Out) < 0.0:
				# Round the side of the yard, not back through the house.
				var vc2Beside: Vector2 = vc2Out.orthogonal() / 26.0 * (40.0 if (vc2Goal.dot(vc2Out.orthogonal()) > 0.0) == (fltBend >= 0.0) else -40.0)
				pckLine.append(vc2Beside + vc2Out)
				pckLine.append(vc2Beside - vc2Out)
			if fltLong > 60.0:
				pckLine.append(pckLine[pckLine.size() - 1].lerp(vc2Goal, 0.45) + vc2Side * fltBend)
			pckLine.append(vc2Goal)
			if bolPort:
				pckLine.append(vc2Last)
			pckLine = CityHighways._even(CityHighways._blur(CityHighways._even(pckLine, 6.0), 1.6), 10.0)
			if not _is_clear(vc3Farm.x, vc3Farm.y, pckLine, 0) or _track_cut(vc3Farm.x, vc3Farm.y, pckLine, 12 if bolPort else 0) or _hits_houses(pckLine, arrAlong):
				continue
			var objWay: Way = Way.new()
			objWay.intId = intMine
			objWay.bolTrack = true
			objWay.bolToFarm = arrGoal.size() > 3 and arrGoal[3] is Vector2i
			objWay.fltBaseX = vc3Farm.x
			objWay.fltBaseZ = vc3Farm.y
			objWay.pckLine = pckLine
			objWay.finish(objLayout.objRegion)
			return objWay
	return null


## The buildings of the farm in a square, in metres from world fltX, fltZ (as CityVillages._farmstead puts them).
func _houses(vc2iSquare: Vector2i, fltX: float, fltZ: float) -> Array[Vector2]:
	var vc3Farm: Vector3 = farm_at(vc2iSquare)
	return CityVillages.farm_spots(CitySettings.hash_ints([objCountry.intVillageSeed, 502, vc2iSquare.x, vc2iSquare.y]), Vector2(vc3Farm.x - fltX, vc3Farm.y - fltZ), vc3Farm.z)


static func _hits_houses(pckLine: PackedVector2Array, arrHouses: Array[Vector2]) -> bool:
	for intI: int in range(pckLine.size() - 1):
		for vc2House: Vector2 in arrHouses:
			if CityGeom.closest_on_segment(vc2House, pckLine[intI], pckLine[intI + 1]).distance_to(vc2House) < 11.0:
				return true
	return false


## True if a track comes too near a highway or wall (but for its last intEnd points, which lead to one's station or gate).
func _track_cut(fltX: float, fltZ: float, pckLine: PackedVector2Array, intEnd: int) -> bool:
	for intI: int in range(pckLine.size() - intEnd):
		if _route_gap(fltX + pckLine[intI].x, fltZ + pckLine[intI].y) < 60.0:
			return true
	return false
