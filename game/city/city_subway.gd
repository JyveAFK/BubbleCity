class_name CitySubway
extends RefCounted
## The subway (docs/DESIGN.md section 8): stations on a jittered grid, big loop lines through
## them, interchanges where neighbouring loops share a station. Pure data, no nodes, safe on
## worker threads; every answer is a function of the seed and ids, so each district can ask
## for what it needs in any order.
##
## - Stations: one per square of fltSubwaySpacing (2 km), at the district corner (a junction of
##   three border roads) nearest a jittered point; none where that district, or one of the two
##   next to the corner, has no city or the corner is on a highway route. Id = the square.
## - Loops: one per square of three station squares (6 km), its centre jittered. The ring takes
##   one station per angular bin round the centre about 3 to 4.5 km out (6 to 10 bins), plus an
##   interchange station towards each of the four neighbouring loops (the station nearest the
##   middle of the two centres, forced onto both rings). Smoothed through a closed spline.
## - Depth: two layers by the loop square's parity, so crossing loops never touch. A loop's
##   track follows the lowest ground near it, a fixed depth below (a low-pass of the lowest
##   ground within about 500 m, so it is never shallower than the depth and never steep).
## - Entrances: 2 to 4 per station on the pavement of the roads meeting at the station. The
##   stair runs parallel to the road, never across it, so it keeps clear of the drains that
##   run under the road centrelines (the sewers' agreement).

## Loop squares are this many station squares wide.
const INT_LOOP_SQUARES: int = 3
## Station and loop centre jitter, as a share of the square.
const FLT_STATION_JITTER: float = 0.3
const FLT_LOOP_JITTER: float = 0.2
## The ring is taken this far out from the loop centre (the middle of the range) and a station
## must lie in this range of distances, metres.
const FLT_RING_MIN: float = 2300.0
const FLT_RING_MAX: float = 4900.0
## Base stations this close to a forced interchange station are dropped, metres.
const FLT_STATION_CLASH: float = 1400.0
## The path is sampled about this far apart, metres.
const FLT_STEP: float = 40.0
## Depths below the lowest nearby ground (metres): platform floors of the two layers, and the
## concourse's ceiling and floor.
const FLT_DEPTH_LAYER_0: float = 29.0
const FLT_DEPTH_LAYER_1: float = 43.0
const FLT_CONCOURSE_CEILING: float = 17.0
const FLT_CONCOURSE_FLOOR: float = 21.5
## Tunnel and hall sizes (inside, metres): width, height; hall width and height.
const FLT_TUNNEL_WIDTH: float = 9.0
const FLT_TUNNEL_HEIGHT: float = 6.0
const FLT_HALL_WIDTH: float = 17.0
const FLT_HALL_HEIGHT: float = 6.5
## The platform hall reaches this far along the line either side of the station, metres.
const FLT_HALL_HALF: float = 70.0
## Entrances: how far along the road from the junction, how wide the stair is, and how far
## from the road's centreline the stair's middle is at least (past the road and kerb), metres.
const FLT_ENTRANCE_ALONG: float = 48.0
const FLT_STAIR_WIDTH: float = 3.6
const FLT_STAIR_MIN_OFFSET: float = 6.0
## The ground low-pass: lowest ground within this many path samples, then averaged over this many.
const INT_LOW_WINDOW: int = 15
const INT_LOW_SMOOTH: int = 5
const INT_CACHE_MAX: int = 20000
## Water is looked for this often along a span between stations, metres.
const FLT_WET_STEP: float = 100.0
## The most a line turns at a station, radians (a tunnel can't hairpin).
const FLT_MAX_TURN: float = 2.0
## Stations (and their entrances, up to about 60 m out) keep this far from a highway's middle
## and from an interchange's outline, metres.
const FLT_HIGHWAY_CLEAR: float = 110.0

const STR_COLOUR_NAMES: Array[String] = ["Magenta", "Cyan", "Amber", "Violet", "Lime", "Coral", "Azure", "Jade"]
const COL_LINES: Array[Color] = [Color(1.0, 0.2, 0.75), Color(0.1, 0.9, 1.0), Color(1.0, 0.7, 0.1), Color(0.6, 0.35, 1.0),
	Color(0.6, 1.0, 0.2), Color(1.0, 0.4, 0.3), Color(0.25, 0.55, 1.0), Color(0.2, 1.0, 0.6)]
const STR_STATION_WORDS: Array[String] = ["Nòria", "Rambla", "Lluna", "Born", "Cúpula", "Fanal", "Mercat", "Gòtic", "Pont", "Farola",
	"Raval", "Drassana", "Torre", "Claustre", "Escorxador", "Ciutadella", "Gràcia", "Llum", "Vidre", "Neó"]


## A stair down from the street at an entrance.
class Entrance:
	extends RefCounted
	## The stair's top, world metres (64-bit).
	var fltX: float = 0.0
	var fltZ: float = 0.0
	## Unit vector along the road, away from the junction, and unit vector from the stair
	## towards the road (the way the canopy faces).
	var vc2Along: Vector2 = Vector2.RIGHT
	var vc2Face: Vector2 = Vector2.DOWN
	## Which of the station's three roads (index in Station.arrDirs).
	var intRoad: int = 0


class Station:
	extends RefCounted
	var vc2iId: Vector2i
	## The junction, world metres (64-bit).
	var fltX: float = 0.0
	var fltZ: float = 0.0
	## The district that draws the station.
	var vc2iOwner: Vector2i
	## The three roads' unit directions away from the junction and their widths (kerb to kerb).
	var arrDirs: Array[Vector2] = []
	var arrWidths: Array[float] = []
	var arrEntrances: Array[Entrance] = []
	var strName: String = ""


class Loop:
	extends RefCounted
	var vc2iId: Vector2i
	var fltCx: float = 0.0
	var fltCz: float = 0.0
	## 0 or 1: which depth.
	var intLayer: int = 0
	var strName: String = ""
	var intColour: int = 0
	## Ring order.
	var arrStations: Array[Station] = []
	## The smoothed path, closed (the last point joins the first), metres from the centre.
	var pckPath: PackedVector2Array = PackedVector2Array()
	## The track's floor height at each path point (absolute).
	var pckFloor: PackedFloat32Array = PackedFloat32Array()
	## The path index of each station, and for each path point whether it is inside a
	## platform hall (1) or not (0).
	var pckStationAt: PackedInt32Array = PackedInt32Array()
	var pckInHall: PackedByteArray = PackedByteArray()

	func count() -> int:
		return pckPath.size()

	## The path point i (wrapping) in world metres.
	func point_x(intI: int) -> float:
		return fltCx + pckPath[posmod(intI, pckPath.size())].x

	func point_z(intI: int) -> float:
		return fltCz + pckPath[posmod(intI, pckPath.size())].y

	## The unit direction of the path at point i.
	func tangent(intI: int) -> Vector2:
		var vc2D: Vector2 = pckPath[posmod(intI + 1, pckPath.size())] - pckPath[posmod(intI - 1, pckPath.size())]
		return vc2D.normalized() if vc2D.length_squared() > 0.000001 else Vector2.RIGHT

	func floor_at(intI: int) -> float:
		return pckFloor[posmod(intI, pckFloor.size())]

	func colour() -> Color:
		return CitySubway.COL_LINES[intColour]


var objLayout: CityLayout
var resSettings: CitySettings
var intSeed: int = 0
var fltSpacing: float = 2000.0
var objMutex: Mutex = Mutex.new()
## Station square -> station (null if the square has none).
var dicStations: Dictionary[Vector2i, Station] = {}
## Loop square -> loop (null if it has too few stations).
var dicLoops: Dictionary[Vector2i, Loop] = {}


func _init(objLayoutIn: CityLayout, resSettingsIn: CitySettings, intSeedIn: int) -> void:
	objLayout = objLayoutIn
	resSettings = resSettingsIn
	intSeed = hash([intSeedIn, 9090])
	fltSpacing = maxf(resSettings.fltSubwaySpacing, 600.0)


func enabled() -> bool:
	return resSettings.bolSubway


func _loop_size() -> float:
	return fltSpacing * float(INT_LOOP_SQUARES)


# ---------------------------------------------------------------- stations

## The station of a square, or null.
func station(vc2iId: Vector2i) -> Station:
	objMutex.lock()
	if dicStations.has(vc2iId):
		var objKnown: Station = dicStations[vc2iId]
		objMutex.unlock()
		return objKnown
	objMutex.unlock()
	var objNew: Station = _make_station(vc2iId)
	objMutex.lock()
	if dicStations.size() > INT_CACHE_MAX:
		dicStations.clear()
	dicStations[vc2iId] = objNew
	objMutex.unlock()
	return objNew


func _make_station(vc2iId: Vector2i) -> Station:
	var fltJx: float = (CitySettings.rand01([intSeed, 1, vc2iId.x, vc2iId.y]) - 0.5) * 2.0 * FLT_STATION_JITTER
	var fltJz: float = (CitySettings.rand01([intSeed, 2, vc2iId.x, vc2iId.y]) - 0.5) * 2.0 * FLT_STATION_JITTER
	var fltPx: float = (float(vc2iId.x) + 0.5 + fltJx) * fltSpacing
	var fltPz: float = (float(vc2iId.y) + 0.5 + fltJz) * fltSpacing
	var vc2iCell: Vector2i = objLayout.cell_at(fltPx, fltPz)
	var arrVor: Array = objLayout.voronoi(vc2iCell)
	var pckPoly: PackedVector2Array = arrVor[0]
	var arrLabels: Array = arrVor[1]
	var fltOx: float = float(vc2iCell.x) * objLayout.fltCell
	var fltOz: float = float(vc2iCell.y) * objLayout.fltCell
	var intCount: int = pckPoly.size()
	# The corners, nearest the jittered point first.
	var arrOrder: Array = []
	for intI: int in range(intCount):
		var fltDx: float = fltOx + pckPoly[intI].x - fltPx
		var fltDz: float = fltOz + pckPoly[intI].y - fltPz
		arrOrder.append([fltDx * fltDx + fltDz * fltDz, intI])
	arrOrder.sort_custom(func(arrA: Array, arrB: Array) -> bool: return float(arrA[0]) < float(arrB[0]))
	for arrItem: Array in arrOrder:
		var intI: int = int(arrItem[1])
		var vc2iPrev: Vector2i = arrLabels[(intI + intCount - 1) % intCount]
		var vc2iNext: Vector2i = arrLabels[intI]
		if vc2iPrev == CityLayout.VC2I_NONE or vc2iNext == CityLayout.VC2I_NONE:
			continue
		if not objLayout.cell_builds(vc2iCell) or not objLayout.cell_builds(vc2iPrev) or not objLayout.cell_builds(vc2iNext):
			continue
		if _on_route(vc2iCell, vc2iPrev, vc2iNext):
			continue
		if _near_highway(vc2iCell, vc2iPrev, vc2iNext, fltOx + pckPoly[intI].x, fltOz + pckPoly[intI].y):
			continue
		return _build_station(vc2iId, vc2iCell, pckPoly, arrLabels, intI, fltOx, fltOz)
	return null


## True if a border of the corner is on a highway route (a station can't sit under one).
func _on_route(vc2iA: Vector2i, vc2iB: Vector2i, vc2iC: Vector2i) -> bool:
	var objHighways: CityHighways = objLayout.objHighways
	if objHighways == null or not objHighways.enabled():
		return false
	return objHighways.edge_level(vc2iA, vc2iB) != CityHighways.Level.NONE \
		or objHighways.edge_level(vc2iA, vc2iC) != CityHighways.Level.NONE \
		or objHighways.edge_level(vc2iB, vc2iC) != CityHighways.Level.NONE


## True if a highway route or interchange comes within FLT_HIGHWAY_CLEAR of a world point (the
## routes are smoothed and wander off the district borders, so the border test is not enough).
## The three districts at the corner are asked, each looks 90 m beyond its own outline.
func _near_highway(vc2iA: Vector2i, vc2iB: Vector2i, vc2iC: Vector2i, fltX: float, fltZ: float) -> bool:
	var objHighways: CityHighways = objLayout.objHighways
	if objHighways == null or not objHighways.enabled():
		return false
	for vc2iCell: Vector2i in [vc2iA, vc2iB, vc2iC]:
		var vc2At: Vector2 = Vector2(fltX - float(vc2iCell.x) * objLayout.fltCell, fltZ - float(vc2iCell.y) * objLayout.fltCell)
		var dicNear: Dictionary = objHighways.near(vc2iCell, objLayout.voronoi(vc2iCell)[0])
		for arrRoute: Array in dicNear["routes"]:
			var objRoute: CityHighways.Route = arrRoute[0]
			var vc2Shift: Vector2 = arrRoute[1]
			for vc2P: Vector2 in objRoute.pckC:
				if (vc2P + vc2Shift).distance_to(vc2At) < FLT_HIGHWAY_CLEAR:
					return true
		for arrX: Array in dicNear["interchanges"]:
			var objX: CityHighways.Interchange = arrX[0]
			var vc2ShiftX: Vector2 = arrX[1]
			if Rect2(objX.rctBox.position + vc2ShiftX, objX.rctBox.size).grow(FLT_HIGHWAY_CLEAR).has_point(vc2At):
				return true
	return false


func _build_station(vc2iId: Vector2i, vc2iCell: Vector2i, pckPoly: PackedVector2Array, arrLabels: Array, intI: int, fltOx: float, fltOz: float) -> Station:
	var intCount: int = pckPoly.size()
	var objOut: Station = Station.new()
	objOut.vc2iId = vc2iId
	objOut.fltX = fltOx + pckPoly[intI].x
	objOut.fltZ = fltOz + pckPoly[intI].y
	objOut.vc2iOwner = vc2iCell
	var vc2iPrev: Vector2i = arrLabels[(intI + intCount - 1) % intCount]
	var vc2iNext: Vector2i = arrLabels[intI]
	var vc2ToPrev: Vector2 = (pckPoly[(intI + intCount - 1) % intCount] - pckPoly[intI]).normalized()
	var vc2ToNext: Vector2 = (pckPoly[(intI + 1) % intCount] - pckPoly[intI]).normalized()
	var vc2Third: Vector2 = -(vc2ToPrev + vc2ToNext)
	vc2Third = vc2Third.normalized() if vc2Third.length_squared() > 0.0001 else vc2ToPrev.rotated(2.094)
	objOut.arrDirs = [vc2ToPrev, vc2ToNext, vc2Third]
	var fltStreet: float = resSettings.fltBorderStreetWidth
	var fltArterial: float = resSettings.fltArterialWidth
	objOut.arrWidths = [
		fltArterial if objLayout.edge_is_arterial(vc2iCell, vc2iPrev) else fltStreet,
		fltArterial if objLayout.edge_is_arterial(vc2iCell, vc2iNext) else fltStreet,
		fltArterial if objLayout.edge_is_arterial(vc2iPrev, vc2iNext) else fltStreet]
	var intNumber: int = 2 + int(CitySettings.rand01([intSeed, 3, vc2iId.x, vc2iId.y]) * 3.0)
	intNumber = clampi(intNumber, 2, 4)
	for intK: int in range(intNumber):
		var intRoad: int = intK % 3
		var fltSide: float = 1.0 if intK % 2 == 0 else -1.0
		var vc2Dir: Vector2 = objOut.arrDirs[intRoad]
		var vc2Perp: Vector2 = Vector2(-vc2Dir.y, vc2Dir.x) * fltSide
		var fltAlong: float = FLT_ENTRANCE_ALONG + CitySettings.rand01([intSeed, 4, vc2iId.x, vc2iId.y, intK]) * 10.0
		var fltOffset: float = maxf(objOut.arrWidths[intRoad] * 0.5 + 3.0 + 1.5, FLT_STAIR_MIN_OFFSET)
		var objEntrance: Entrance = Entrance.new()
		objEntrance.fltX = objOut.fltX + vc2Dir.x * fltAlong + vc2Perp.x * fltOffset
		objEntrance.fltZ = objOut.fltZ + vc2Dir.y * fltAlong + vc2Perp.y * fltOffset
		objEntrance.vc2Along = vc2Dir
		objEntrance.vc2Face = -vc2Perp
		objEntrance.intRoad = intRoad
		objOut.arrEntrances.append(objEntrance)
	var intWordA: int = int(CitySettings.rand01([intSeed, 5, vc2iId.x, vc2iId.y]) * float(STR_STATION_WORDS.size()))
	objOut.strName = STR_STATION_WORDS[clampi(intWordA, 0, STR_STATION_WORDS.size() - 1)]
	return objOut


## The nearest station to a world point among the squares round it, or null.
func nearest_station(fltX: float, fltZ: float, intReach: int = 1) -> Station:
	var vc2iSquare: Vector2i = Vector2i(floori(fltX / fltSpacing), floori(fltZ / fltSpacing))
	var objBest: Station = null
	var fltBest: float = INF
	for intDy: int in range(-intReach, intReach + 1):
		for intDx: int in range(-intReach, intReach + 1):
			var objS: Station = station(vc2iSquare + Vector2i(intDx, intDy))
			if objS == null:
				continue
			var fltD: float = (objS.fltX - fltX) * (objS.fltX - fltX) + (objS.fltZ - fltZ) * (objS.fltZ - fltZ)
			if fltD < fltBest:
				fltBest = fltD
				objBest = objS
	return objBest


## The stations a district draws (owner = this district).
func stations_of(vc2iCell: Vector2i) -> Array[Station]:
	var arrOut: Array[Station] = []
	if not enabled():
		return arrOut
	var fltCx: float = (float(vc2iCell.x) + 0.5) * objLayout.fltCell
	var fltCz: float = (float(vc2iCell.y) + 0.5) * objLayout.fltCell
	var vc2iSquare: Vector2i = Vector2i(floori(fltCx / fltSpacing), floori(fltCz / fltSpacing))
	for intDy: int in range(-1, 2):
		for intDx: int in range(-1, 2):
			var objS: Station = station(vc2iSquare + Vector2i(intDx, intDy))
			if objS != null and objS.vc2iOwner == vc2iCell:
				arrOut.append(objS)
	return arrOut


## The stair shafts of a district's stations (for the drains to keep clear of), each
## [centre x, centre z (world), half length along the stair, half width, yaw (radians, along
## the stair)].
func entrance_shafts(vc2iCell: Vector2i) -> Array:
	var arrOut: Array = []
	for objS: Station in stations_of(vc2iCell):
		for objE: Entrance in objS.arrEntrances:
			var fltHalfLen: float = FLT_ENTRANCE_ALONG * 0.5 - 6.0
			arrOut.append([objE.fltX - objE.vc2Along.x * fltHalfLen, objE.fltZ - objE.vc2Along.y * fltHalfLen,
				fltHalfLen, FLT_STAIR_WIDTH * 0.5, (-objE.vc2Along).angle()])
	return arrOut


# ---------------------------------------------------------------- loops

## The loop of a square, or null.
func loop(vc2iId: Vector2i) -> Loop:
	objMutex.lock()
	if dicLoops.has(vc2iId):
		var objKnown: Loop = dicLoops[vc2iId]
		objMutex.unlock()
		return objKnown
	objMutex.unlock()
	var objNew: Loop = _make_loop(vc2iId)
	objMutex.lock()
	if dicLoops.size() > INT_CACHE_MAX:
		dicLoops.clear()
	dicLoops[vc2iId] = objNew
	objMutex.unlock()
	return objNew


## The loop centre of a square, world metres [x, z].
func loop_centre(vc2iId: Vector2i) -> Array[float]:
	var fltS: float = _loop_size()
	var fltJx: float = (CitySettings.rand01([intSeed, 11, vc2iId.x, vc2iId.y]) - 0.5) * 2.0 * FLT_LOOP_JITTER
	var fltJz: float = (CitySettings.rand01([intSeed, 12, vc2iId.x, vc2iId.y]) - 0.5) * 2.0 * FLT_LOOP_JITTER
	var arrOut: Array[float] = [(float(vc2iId.x) + 0.5 + fltJx) * fltS, (float(vc2iId.y) + 0.5 + fltJz) * fltS]
	return arrOut


func _make_loop(vc2iId: Vector2i) -> Loop:
	var arrC: Array[float] = loop_centre(vc2iId)
	var fltCx: float = arrC[0]
	var fltCz: float = arrC[1]
	var arrBase: Array[Station] = _base_ring(vc2iId, fltCx, fltCz)
	# The four interchange stations, forced onto this ring (the neighbour forces the same one).
	var arrForced: Array[Station] = []
	for vc2iStep: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var objX: Station = interchange_station(vc2iId, vc2iId + vc2iStep)
		if objX != null and not arrForced.has(objX):
			arrForced.append(objX)
	var arrRing: Array[Station] = []
	for objB: Station in arrBase:
		var bolClash: bool = false
		for objF: Station in arrForced:
			if objF != objB and Vector2(objB.fltX - objF.fltX, objB.fltZ - objF.fltZ).length() < FLT_STATION_CLASH:
				bolClash = true
		if not bolClash:
			arrRing.append(objB)
	for objF: Station in arrForced:
		if not arrRing.has(objF):
			arrRing.append(objF)
	arrRing.sort_custom(func(objA: Station, objB: Station) -> bool:
		return atan2(objA.fltZ - fltCz, objA.fltX - fltCx) < atan2(objB.fltZ - fltCz, objB.fltX - fltCx))
	# A tunnel can only run so far under water: drop stations until every span is within reach.
	while arrRing.size() >= 3:
		var intWorst: int = -1
		var fltWorst: float = resSettings.fltSubwayMaxUnderwater
		for intI: int in range(arrRing.size()):
			var fltWet: float = _wet_length(arrRing[intI], arrRing[(intI + 1) % arrRing.size()])
			if fltWet > fltWorst:
				fltWorst = fltWet
				intWorst = intI
		if intWorst >= 0:
			# The span's far end goes (the near end keeps the span before it).
			arrRing.remove_at((intWorst + 1) % arrRing.size())
			continue
		# A tunnel can't turn back on itself either: a station where the line would turn
		# more than FLT_MAX_TURN goes.
		var intSharp: int = -1
		var fltSharp: float = FLT_MAX_TURN
		for intI: int in range(arrRing.size()):
			var objP: Station = arrRing[(intI + arrRing.size() - 1) % arrRing.size()]
			var objC: Station = arrRing[intI]
			var objN: Station = arrRing[(intI + 1) % arrRing.size()]
			var fltTurn: float = Vector2(objC.fltX - objP.fltX, objC.fltZ - objP.fltZ).angle_to(Vector2(objN.fltX - objC.fltX, objN.fltZ - objC.fltZ))
			if absf(fltTurn) > fltSharp:
				fltSharp = absf(fltTurn)
				intSharp = intI
		if intSharp < 0:
			break
		arrRing.remove_at(intSharp)
	if arrRing.size() < 3:
		return null
	var objOut: Loop = Loop.new()
	objOut.vc2iId = vc2iId
	objOut.fltCx = fltCx
	objOut.fltCz = fltCz
	objOut.intLayer = posmod(vc2iId.x + vc2iId.y, 2)
	# Neighbouring loop squares always differ in colour (one step east is +1, one south is +3).
	var intShift: int = int(CitySettings.rand01([intSeed, 13]) * float(COL_LINES.size()))
	objOut.intColour = posmod(vc2iId.x + vc2iId.y * 3 + intShift, COL_LINES.size())
	objOut.strName = "%s loop" % STR_COLOUR_NAMES[objOut.intColour]
	objOut.arrStations = arrRing
	_make_path(objOut)
	_make_levels(objOut)
	return objOut


## How much of the straight line between two stations is under water, metres (sampled).
func _wet_length(objA: Station, objB: Station) -> float:
	var fltLen: float = Vector2(objB.fltX - objA.fltX, objB.fltZ - objA.fltZ).length()
	var intSteps: int = maxi(1, ceili(fltLen / FLT_WET_STEP))
	var fltWet: float = 0.0
	for intK: int in range(intSteps):
		var fltT: float = (float(intK) + 0.5) / float(intSteps)
		var vc4S: Vector4 = objLayout.objRegion.sample_packed(lerpf(objA.fltX, objB.fltX, fltT), lerpf(objA.fltZ, objB.fltZ, fltT))
		if vc4S.x > 0.5:
			fltWet += fltLen / float(intSteps)
	return fltWet


## One station per angular bin round the centre, near the ring's radius.
func _base_ring(vc2iId: Vector2i, fltCx: float, fltCz: float) -> Array[Station]:
	var intBins: int = 6 + int(CitySettings.rand01([intSeed, 14, vc2iId.x, vc2iId.y]) * 5.0)
	intBins = clampi(intBins, 6, 10)
	var fltRadius: float = 3300.0 + CitySettings.rand01([intSeed, 15, vc2iId.x, vc2iId.y]) * 600.0
	var arrBest: Array[Station] = []
	var arrBestScore: Array[float] = []
	for intI: int in range(intBins):
		arrBest.append(null)
		arrBestScore.append(INF)
	var intReach: int = ceili(FLT_RING_MAX / fltSpacing)
	var vc2iSquare: Vector2i = Vector2i(floori(fltCx / fltSpacing), floori(fltCz / fltSpacing))
	for intDy: int in range(-intReach, intReach + 1):
		for intDx: int in range(-intReach, intReach + 1):
			var objS: Station = station(vc2iSquare + Vector2i(intDx, intDy))
			if objS == null:
				continue
			var fltDx: float = objS.fltX - fltCx
			var fltDz: float = objS.fltZ - fltCz
			var fltDist: float = sqrt(fltDx * fltDx + fltDz * fltDz)
			if fltDist < FLT_RING_MIN or fltDist > FLT_RING_MAX:
				continue
			var fltAngle: float = atan2(fltDz, fltDx) + PI
			var intBin: int = clampi(int(fltAngle / TAU * float(intBins)), 0, intBins - 1)
			var fltScore: float = absf(fltDist - fltRadius)
			if fltScore < arrBestScore[intBin]:
				arrBestScore[intBin] = fltScore
				arrBest[intBin] = objS
	var arrOut: Array[Station] = []
	for objS: Station in arrBest:
		if objS != null:
			arrOut.append(objS)
	return arrOut


## The station that two neighbouring loop squares share: the one nearest the middle between
## their centres (null if none is near). The same whichever of the two asks.
func interchange_station(vc2iA: Vector2i, vc2iB: Vector2i) -> Station:
	var arrA: Array[float] = loop_centre(vc2iA)
	var arrB: Array[float] = loop_centre(vc2iB)
	return nearest_station((arrA[0] + arrB[0]) * 0.5, (arrA[1] + arrB[1]) * 0.5, 1)


## The smoothed closed path through the ring's stations (Catmull-Rom), about FLT_STEP apart.
func _make_path(objLoop: Loop) -> void:
	var intN: int = objLoop.arrStations.size()
	var arrPts: Array[Vector2] = []
	for objS: Station in objLoop.arrStations:
		arrPts.append(Vector2(objS.fltX - objLoop.fltCx, objS.fltZ - objLoop.fltCz))
	var pckPath: PackedVector2Array = PackedVector2Array()
	var pckAt: PackedInt32Array = PackedInt32Array()
	for intI: int in range(intN):
		var vc2P0: Vector2 = arrPts[(intI + intN - 1) % intN]
		var vc2P1: Vector2 = arrPts[intI]
		var vc2P2: Vector2 = arrPts[(intI + 1) % intN]
		var vc2P3: Vector2 = arrPts[(intI + 2) % intN]
		var intSteps: int = maxi(2, ceili(vc2P1.distance_to(vc2P2) / FLT_STEP))
		pckAt.append(pckPath.size())
		for intK: int in range(intSteps):
			pckPath.append(_catmull(vc2P0, vc2P1, vc2P2, vc2P3, float(intK) / float(intSteps)))
	objLoop.pckPath = pckPath
	objLoop.pckStationAt = pckAt


static func _catmull(vc2P0: Vector2, vc2P1: Vector2, vc2P2: Vector2, vc2P3: Vector2, fltT: float) -> Vector2:
	var fltT2: float = fltT * fltT
	var fltT3: float = fltT2 * fltT
	return 0.5 * ((2.0 * vc2P1) + (vc2P2 - vc2P0) * fltT + (2.0 * vc2P0 - 5.0 * vc2P1 + 4.0 * vc2P2 - vc2P3) * fltT2
		+ (3.0 * vc2P1 - vc2P0 - 3.0 * vc2P2 + vc2P3) * fltT3)


## The track's floor along the path: a low-pass of the lowest ground nearby, a fixed depth
## down, level through each platform hall.
func _make_levels(objLoop: Loop) -> void:
	var intCount: int = objLoop.count()
	var pckGround: PackedFloat32Array = PackedFloat32Array()
	for intI: int in range(intCount):
		pckGround.append(CityGen.ground_height(objLoop.point_x(intI), objLoop.point_z(intI)))
	var pckMin: PackedFloat32Array = PackedFloat32Array()
	for intI: int in range(intCount):
		var fltLow: float = INF
		for intJ: int in range(-INT_LOW_WINDOW, INT_LOW_WINDOW + 1):
			fltLow = minf(fltLow, pckGround[posmod(intI + intJ, intCount)])
		pckMin.append(fltLow)
	var fltDepth: float = FLT_DEPTH_LAYER_1 if objLoop.intLayer == 1 else FLT_DEPTH_LAYER_0
	var pckFloor: PackedFloat32Array = PackedFloat32Array()
	for intI: int in range(intCount):
		var fltSum: float = 0.0
		for intJ: int in range(-INT_LOW_SMOOTH, INT_LOW_SMOOTH + 1):
			fltSum += pckMin[posmod(intI + intJ, intCount)]
		pckFloor.append(fltSum / float(2 * INT_LOW_SMOOTH + 1) - fltDepth)
	# Arc length from each station, to flatten the halls and blend out of them.
	var pckHall: PackedByteArray = PackedByteArray()
	pckHall.resize(intCount)
	var pckBlend: PackedFloat32Array = PackedFloat32Array()
	pckBlend.resize(intCount)
	for intI: int in range(intCount):
		pckBlend[intI] = 1.0
	var pckOut: PackedFloat32Array = pckFloor.duplicate()
	for intAt: int in objLoop.pckStationAt:
		var fltLevel: float = pckFloor[intAt]
		for intDir: int in [1, -1]:
			var fltArc: float = 0.0
			var intI: int = intAt
			for intStep: int in range(intCount >> 1):
				if intStep > 0:
					fltArc += objLoop.pckPath[posmod(intI, intCount)].distance_to(objLoop.pckPath[posmod(intI - intDir, intCount)])
				if fltArc > FLT_HALL_HALF + 150.0:
					break
				var intIdx: int = posmod(intI, intCount)
				if fltArc <= FLT_HALL_HALF:
					pckHall[intIdx] = 1
				var fltW: float = clampf((fltArc - FLT_HALL_HALF) / 150.0, 0.0, 1.0)
				if fltW < pckBlend[intIdx]:
					pckBlend[intIdx] = fltW
					pckOut[intIdx] = lerpf(fltLevel, pckFloor[intIdx], fltW)
				intI += intDir
	objLoop.pckFloor = pckOut
	objLoop.pckInHall = pckHall


## The loops that matter to a district: the loop squares round it (rings reach about 5 km, a
## loop square is 6 km wide, so one square either way is enough).
func loops_near(vc2iCell: Vector2i) -> Array[Loop]:
	var arrOut: Array[Loop] = []
	if not enabled():
		return arrOut
	var fltS: float = _loop_size()
	var vc2iSquare: Vector2i = Vector2i(floori((float(vc2iCell.x) + 0.5) * objLayout.fltCell / fltS), floori((float(vc2iCell.y) + 0.5) * objLayout.fltCell / fltS))
	for intDy: int in range(-1, 2):
		for intDx: int in range(-1, 2):
			var objL: Loop = loop(vc2iSquare + Vector2i(intDx, intDy))
			if objL != null:
				arrOut.append(objL)
	return arrOut


## The loops a station is on, as [Loop, path index] pairs.
func loops_at(objStation: Station) -> Array:
	var arrOut: Array = []
	var fltS: float = _loop_size()
	var vc2iSquare: Vector2i = Vector2i(floori(objStation.fltX / fltS), floori(objStation.fltZ / fltS))
	for intDy: int in range(-1, 2):
		for intDx: int in range(-1, 2):
			var objL: Loop = loop(vc2iSquare + Vector2i(intDx, intDy))
			if objL == null:
				continue
			var intIdx: int = objL.arrStations.find(objStation)
			if intIdx >= 0:
				arrOut.append([objL, objL.pckStationAt[intIdx]])
	return arrOut
