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
## The path is sampled about this far apart, metres, and this finely within FLT_NEAR_RANGE of a
## station (where the hall, the stairs and the trains stop need the detail).
const FLT_STEP: float = 40.0
const FLT_STEP_NEAR: float = 2.5
const FLT_NEAR_RANGE: float = 130.0
## Stairs from the concourse down to a platform: rise per metre of run (and the steepest one is made to
## still land inside the hall).
const FLT_STAIR_SLOPE: float = 0.5
const FLT_STAIR_STEEPEST: float = 0.7
## Headroom a stair tube needs above its floor, metres (the mesh builds the same).
const FLT_STAIR_CLEARANCE: float = 3.6
const FLT_PLATFORM_STAIR_WIDTH: float = 3.6
## No stair starts inside a concourse room: the nearest a head is to the hub's wall, the furthest from the
## junction a stair's foot may land, and the landing's widening to reach stairs off to the sides, metres.
const FLT_STAIR_HEAD_OUT: float = 4.0
const FLT_STAIR_LAND_MAX: float = 112.0
const FLT_STAIR_FAN_FROM: float = 28.0
const FLT_STAIR_FAN: float = 13.0
## Trains: cruising speed (the average between stops), time standing in a station, seconds between
## trains on one track, cars in a train and a car's length, metres.
const FLT_TRAIN_SPEED: float = 14.0
const FLT_TRAIN_DWELL: float = 25.0
const FLT_TRAIN_HEADWAY: float = 150.0
const INT_TRAIN_CARS: int = 4
const FLT_CAR_LENGTH: float = 18.0
## An entrance's stair hole in the street (the building covers it): length and half width, metres.
const FLT_WET_CORNER_REACH: float = 90.0
const FLT_ENTRANCE_HOLE: float = 6.0
## Depths below the lowest nearby ground (metres): platform floors of the two layers, and the
## concourse's ceiling and floor.
const FLT_DEPTH_LAYER_0: float = 34.0
const FLT_DEPTH_LAYER_1: float = 48.0
const FLT_CONCOURSE_CEILING: float = 21.0
const FLT_CONCOURSE_FLOOR: float = 26.5
## Tunnel and hall sizes (inside, metres): width, height; hall width and height.
const FLT_TUNNEL_WIDTH: float = 9.0
const FLT_TUNNEL_HEIGHT: float = 6.0
const FLT_HALL_WIDTH: float = 23.0
const FLT_HALL_HEIGHT: float = 6.5
## Kinds of platform hall (Jyve, 2026-12-22): the single-stair island (the first kind), an island with a
## stair at each end, two side platforms, and an island with two side platforms.
enum Kind { ISLAND, ISLAND_ENDS, SIDE, THREE }
## Per kind: the hall's width, the tracks' distance from the middle, and the platforms as
## [middle's sideways offset, half width] pairs (metres).
const ARR_KIND_WIDTH: Array[float] = [23.0, 23.0, 28.0, 35.5]
const ARR_KIND_TRACK: Array[float] = [8.4, 8.4, 3.0, 8.4]
const ARR_KIND_PLATFORMS: Array = [[[0.0, 6.0]], [[0.0, 6.0]], [[-9.2, 4.56], [9.2, 4.56]], [[0.0, 6.0], [-14.0, 3.5], [14.0, 3.5]]]
## Odds of each kind (cumulative, 0 to 1).
const ARR_KIND_ODDS: Array[float] = [0.3, 0.55, 0.78, 1.0]
## Platform stairs: where a stair that comes in from the hub's side begins to swing sideways, how far it
## takes to do so, and the shortest stair start for one that does (metres from the junction).
const FLT_LATERAL_FROM: float = 9.0
## Radius of the concourse hub at an ordinary station and at an interchange (two lines), metres.
## How far a dogleg stair keeps beside a shallower hall's axis (on top of the hall's own half width), metres.
## How far out from the hub's edge a dogleg stair has finished swinging out, metres.
const FLT_DOGLEG_RUN: float = 10.0
const FLT_DOGLEG_OFFSET: float = 23.0
const FLT_HUB_SMALL: float = 9.0
const FLT_HUB_BIG: float = 14.0
const FLT_LATERAL_RUN: float = 12.0
## The island platform stands this high over the track floor.
const FLT_PLATFORM_HEIGHT_PUBLIC: float = 1.0
## The platform hall reaches this far along the line either side of the station, metres.
const FLT_HALL_HALF: float = 116.0
## Entrances: how far along the road from the junction, how wide the stair is, and how far
## from the road's centreline the stair's middle is at least (past the road and kerb), metres.
const FLT_ENTRANCE_ALONG: float = 56.0
const FLT_STAIR_WIDTH: float = 3.6
const FLT_STAIR_MIN_OFFSET: float = 6.0
## The ground low-pass: lowest ground within this far along the path, then averaged over this
## far, metres.
const FLT_LOW_WINDOW: float = 500.0
const FLT_LOW_SMOOTH: float = 180.0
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
	var bolMayFlip: bool = true
	## The district the stair's top is in (which cuts the hole in the street).
	var vc2iCell: Vector2i
	## How the site was worked out, so it can be moved: from the station's junction, this far along
	## the road (direction vc2Along) and this far out to one side (vc2Side * fltOffset).
	var vc2Origin: Vector2 = Vector2.ZERO
	var fltAlongD: float = 0.0
	var fltOffset: float = 0.0
	var vc2Side: Vector2 = Vector2.ZERO
	## False until the district has been laid out and the site checked against its real roads
	## and lots (resolve_entrances), which may slide it along the road or to the other side.
	var bolResolved: bool = false


## The stair from the concourse down to the platform of one loop at one station. It follows the
## loop's path: from fltStart metres out from the junction (in direction intDir along the path) for
## fltRun metres, from the concourse floor to the platform's height.
class Access:
	extends RefCounted
	var intDir: int = 1
	var fltStart: float = 5.4
	var fltRun: float = 15.0
	var fltTopY: float = 0.0
	var fltBottomY: float = 0.0
	var fltCeilingY: float = 0.0
	var fltHubFloorY: float = 0.0
	## How far to the side of the path's middle the stair lands (a side or outer platform), and which platform.
	var fltLateral: float = 0.0
	var intPlatform: int = 0
	## Radius of the station's hub: the stair swings sideways only once it is outside it.
	var fltHubR: float = 9.0
	## A dogleg (deeper stair beside a nearly parallel shallower hall): the extra sideways offset it keeps until
	## fltDogBack metres past its start, then swings back to its platform.
	var fltDogleg: float = 0.0
	var fltDogBack: float = 0.0

	## The stair's sideways offset at fltR metres out from the junction: it swings out from the path's middle
	## between the hub's edge and FLT_LATERAL_RUN further.
	func lateral_at(fltR: float) -> float:
		if fltDogleg == 0.0:
			return fltLateral * smoothstep(0.0, 1.0, (fltR - fltHubR) / CitySubway.FLT_LATERAL_RUN)
		var fltOut: float = smoothstep(0.0, 1.0, (fltR - fltHubR) / CitySubway.FLT_DOGLEG_RUN)
		var fltBack: float = smoothstep(0.0, 1.0, (fltR - fltStart - fltDogBack) / CitySubway.FLT_LATERAL_RUN)
		return fltLateral * fltOut + fltDogleg * fltOut * (1.0 - fltBack)

	## The stair floor's height at fltR metres out from the junction.
	func floor_at(fltR: float) -> float:
		return lerpf(fltTopY, fltBottomY, clampf((fltR - fltStart) / maxf(fltRun, 0.01), 0.0, 1.0))


## A second concourse room at an interchange, round the heads of one line's stairs on one side of the junction
## (plan_rooms). It is joined to the main hub by a short level corridor, and to the next room round the
## junction by another where the two are close enough, so there is more than one way between platforms.
class Room:
	extends RefCounted
	## The room's middle, world metres, and its radius.
	var vc2Centre: Vector2 = Vector2.ZERO
	var fltRadius: float = 9.0
	## The stairs that start in it: [Loop, ring index, Access] each.
	var arrStairs: Array = []
	## The indices (in the plan's list) of the rooms it has a corridor to; the main hub is not in the list.
	var arrLinks: Array[int] = []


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
	## 1 inside a platform hall, easing to 0 over the next 150 m of tunnel: the tunnel widens and the
	## tracks spread apart by this much, so trains glide into the hall instead of jumping.
	var pckFlare: PackedFloat32Array = PackedFloat32Array()
	## The hall kind (CitySubway.Kind) of each ring station, and of the nearest station at each path point.
	var pckKindRing: PackedInt32Array = PackedInt32Array()
	var pckKindPt: PackedByteArray = PackedByteArray()
	## Distance along the path from point 0 to each point, and the whole loop's length, metres.
	var pckArc: PackedFloat32Array = PackedFloat32Array()
	var fltLength: float = 0.0
	## For each ring station: its stair down to the platform (Access, or null if none fits).
	var arrAccess: Array = [] # per ring station: an Array of Access
	var bolAccessDone: bool = false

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


## Where in its square a station would like to be, world metres [x, z] (64-bit).
func _wished(vc2iId: Vector2i) -> Array[float]:
	var fltJx: float = (CitySettings.rand01([intSeed, 1, vc2iId.x, vc2iId.y]) - 0.5) * 2.0 * FLT_STATION_JITTER
	var fltJz: float = (CitySettings.rand01([intSeed, 2, vc2iId.x, vc2iId.y]) - 0.5) * 2.0 * FLT_STATION_JITTER
	return [(float(vc2iId.x) + 0.5 + fltJx) * fltSpacing, (float(vc2iId.y) + 0.5 + fltJz) * fltSpacing]


## Every spot the station of a square may be at, world metres [x, z] each: the corners of one district. Finding which one,
## if any (station()), needs the highways there, which is slow; this is quick.
func possible_spots(vc2iId: Vector2i) -> Array[Array]:
	var arrWish: Array[float] = _wished(vc2iId)
	var vc2iCell: Vector2i = objLayout.cell_at(arrWish[0], arrWish[1])
	var arrOut: Array[Array] = []
	for vc2P: Vector2 in objLayout.voronoi(vc2iCell)[0]:
		arrOut.append([float(vc2iCell.x) * objLayout.fltCell + vc2P.x, float(vc2iCell.y) * objLayout.fltCell + vc2P.y])
	return arrOut


func _make_station(vc2iId: Vector2i) -> Station:
	var arrWish: Array[float] = _wished(vc2iId)
	var fltPx: float = arrWish[0]
	var fltPz: float = arrWish[1]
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
		if _wet_corner(fltOx + pckPoly[intI].x, fltOz + pckPoly[intI].y):
			continue
		if _near_highway(vc2iCell, vc2iPrev, vc2iNext, fltOx + pckPoly[intI].x, fltOz + pckPoly[intI].y):
			continue
		return _build_station(vc2iId, vc2iCell, pckPoly, arrLabels, intI, fltOx, fltOz)
	return null


## True if the corner, or anywhere within the reach of its entrances, is under water (no station
## in the sea: Jyve found entrances standing in open water).
func _wet_corner(fltX: float, fltZ: float) -> bool:
	for intK: int in range(9):
		var fltR: float = 0.0 if intK == 0 else FLT_WET_CORNER_REACH
		var fltA: float = float(intK) * TAU / 8.0
		var vc4S: Vector4 = objLayout.objRegion.sample_packed(fltX + cos(fltA) * fltR, fltZ + sin(fltA) * fltR)
		if vc4S.x > 0.35:
			return true
	return false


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
		var dicNear: Dictionary = objHighways.near(vc2iCell, objLayout.voronoi(vc2iCell)[0], true)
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


## The direction from a station to the foot of an entrance's stair.
func _corridor_way(vc2Dir: Vector2, vc2Perp: Vector2, fltOffset: float) -> Vector2:
	return (vc2Dir * FLT_ENTRANCE_FOOT + vc2Perp * fltOffset).normalized()


func _crowds(vc2Way: Vector2, arrWays: Array[Vector2]) -> bool:
	for vc2Other: Vector2 in arrWays:
		if absf(vc2Way.angle_to(vc2Other)) < deg_to_rad(FLT_CORRIDOR_APART):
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
	# Each entrance's level corridor runs from its stair's foot to the hub, so two that come in at
	# nearly the same angle would cut into each other. All sit on the same hand of their road, and a
	# site that would still crowd an earlier one is left out.
	var arrWays: Array[Vector2] = []
	for intK: int in range(intNumber):
		var intRoad: int = intK % 3
		var fltSide: float = 1.0 if intK < 3 else -1.0
		var vc2Dir: Vector2 = objOut.arrDirs[intRoad]
		var vc2Perp: Vector2 = Vector2(-vc2Dir.y, vc2Dir.x) * fltSide
		var fltAlong: float = FLT_ENTRANCE_ALONG + CitySettings.rand01([intSeed, 4, vc2iId.x, vc2iId.y, intK]) * 10.0
		var fltOffset: float = maxf(objOut.arrWidths[intRoad] * 0.5 + resSettings.fltPavementWidth + 1.5, FLT_STAIR_MIN_OFFSET)
		var vc2Way: Vector2 = _corridor_way(vc2Dir, vc2Perp, fltOffset)
		if _crowds(vc2Way, arrWays):
			continue
		arrWays.append(vc2Way)
		var objEntrance: Entrance = Entrance.new()
		objEntrance.fltX = objOut.fltX + vc2Dir.x * fltAlong + vc2Perp.x * fltOffset
		objEntrance.fltZ = objOut.fltZ + vc2Dir.y * fltAlong + vc2Perp.y * fltOffset
		objEntrance.vc2Along = vc2Dir
		objEntrance.vc2Face = -vc2Perp
		objEntrance.vc2Origin = Vector2(objOut.fltX, objOut.fltZ)
		objEntrance.fltAlongD = fltAlong
		objEntrance.fltOffset = fltOffset
		objEntrance.vc2Side = vc2Perp
		objEntrance.intRoad = intRoad
		objEntrance.vc2iCell = objLayout.cell_at(objEntrance.fltX, objEntrance.fltZ)
		objOut.arrEntrances.append(objEntrance)
	# A site may move to the other side of its road only if its corridor stays clear of the others there.
	for intK: int in range(objOut.arrEntrances.size()):
		var objE: Entrance = objOut.arrEntrances[intK]
		var vc2Flipped: Vector2 = _corridor_way(objE.vc2Along, -objE.vc2Side, objE.fltOffset)
		var arrOthers: Array[Vector2] = []
		for intJ: int in range(objOut.arrEntrances.size()):
			if intJ != intK:
				var objO: Entrance = objOut.arrEntrances[intJ]
				arrOthers.append(arrWays[intJ])
				arrOthers.append(_corridor_way(objO.vc2Along, -objO.vc2Side, objO.fltOffset))
		objE.bolMayFlip = not _crowds(vc2Flipped, arrOthers)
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


## Checks the entrances whose stair top is in this district (objData, just laid out) against its
## real roads, junctions and lots. A site on a road, a junction mouth or a side street slides along the
## road (or to its other side) to the nearest clear spot; lots under the house and stair are removed.
## Deterministic from the district's data, so whoever asks first gets the same answer.
## With the subway off only an airport's own station keeps its ground free (M6), for later.
func resolve_entrances(objData: CityCellData) -> void:
	if not enabled() and objData.arrLowSites.is_empty():
		return
	var vc2iCell: Vector2i = objData.vc2iCell
	var fltCx: float = (float(vc2iCell.x) + 0.5) * objLayout.fltCell
	var fltCz: float = (float(vc2iCell.y) + 0.5) * objLayout.fltCell
	var vc2iSquare: Vector2i = Vector2i(floori(fltCx / fltSpacing), floori(fltCz / fltSpacing))
	for intDy: int in range(-1, 2):
		for intDx: int in range(-1, 2):
			var objS: Station = station(vc2iSquare + Vector2i(intDx, intDy))
			if objS == null or (not enabled() and not objLayout.objAirports.keeps_station(objS)):
				continue
			for objE: Entrance in objS.arrEntrances:
				if objE.vc2iCell != vc2iCell:
					continue
				objMutex.lock()
				if not objE.bolResolved:
					_resolve_entrance(objData, objE)
					objE.bolResolved = true
				else:
					# A district laid out again starts with all its lots: clear the site's once more.
					var vc2Top: Vector2 = Vector2(objE.fltX - objData.fltOriginX, objE.fltZ - objData.fltOriginZ)
					_clear_lots(objData, vc2Top, -objE.vc2Along, objE.vc2Side)
				objMutex.unlock()


## For the mesher: the entrance's final site (lays out its district first if nobody has).
func ensure_resolved(objE: Entrance) -> void:
	if not objE.bolResolved:
		objLayout.make_cell(objE.vc2iCell)
		objMutex.lock()
		objE.bolResolved = true # A district that isn't built never resolves its sites: keep them as they are.
		objMutex.unlock()


## Where an entrance's stair ends, metres along its road from the station (the mesher's FLT_STAIR_FOOT),
## and the least angle between two corridors into one hub, degrees.
const FLT_ENTRANCE_FOOT: float = 14.0
const FLT_CORRIDOR_APART: float = 40.0
## How much further from the road's middle a site may be moved, metres.
const ARR_OFFSET_STEPS: Array[float] = [0.0, 4.0, 9.0]
## How steeply an entrance's stair falls, and how much of it from the top must be clear of streets: by then
## its ceiling is under the drains' floor.
const FLT_ENTRANCE_SLOPE: float = 0.75
const FLT_ENTRANCE_CHECK: float = 18.0
const ARR_ALONG_STEPS: Array[float] = [0.0, 6.0, -6.0, 12.0, -12.0, 18.0, -18.0, 26.0, -26.0, 36.0, 48.0, 62.0, 80.0, 100.0]


func _resolve_entrance(objData: CityCellData, objE: Entrance) -> void:
	var vc2OrigD: Vector2 = Vector2(objData.fltOriginX, objData.fltOriginZ)
	var arrSides: Array[float] = [1.0, -1.0]
	var vc2Down: Vector2 = -objE.vc2Along
	var vc2Perp0: Vector2 = objE.vc2Side
	var fltBestScore: float = INF
	var vc2BestTop: Vector2 = Vector2(objE.fltX, objE.fltZ)
	var vc2BestSide: Vector2 = vc2Perp0
	var fltBestAlong: float = objE.fltAlongD
	var fltBestOffset: float = objE.fltOffset
	# First pass: the house and the whole stair clear of every street. If no spot along the road has that
	# much room, a second pass only keeps the house and the top of the stair clear.
	for bolStair: bool in [true, false]:
		var bolFound: bool = false
		for intTry: int in range(2 * ARR_OFFSET_STEPS.size()):
			var intSide: int = intTry % 2
			var fltOffset: float = objE.fltOffset + ARR_OFFSET_STEPS[intTry >> 1]
			if intSide == 1 and not objE.bolMayFlip:
				continue
			var vc2Side: Vector2 = vc2Perp0 * arrSides[intSide]
			for fltStep: float in ARR_ALONG_STEPS:
				var fltAlong: float = objE.fltAlongD + fltStep
				if fltAlong < 36.0:
					continue
				var vc2Top: Vector2 = objE.vc2Origin + objE.vc2Along * fltAlong + vc2Side * fltOffset
				if objLayout.cell_at(vc2Top.x, vc2Top.y) != objData.vc2iCell:
					continue
				var vc2Local: Vector2 = vc2Top - vc2OrigD
				# Only the top of the stair is at the drains' depth; below that and along the corridor nothing is in the way.
				var fltRun: float = minf(maxf(fltAlong - 14.0, 6.0), FLT_ENTRANCE_CHECK) if bolStair else 0.0
				if _site_blocked(objData, vc2Local, vc2Down, fltRun):
					continue
				var fltScore: float = absf(fltStep) + float(intSide) * 4.0 + ARR_OFFSET_STEPS[intTry >> 1] * 1.5
				if fltScore < fltBestScore:
					fltBestScore = fltScore
					vc2BestTop = vc2Top
					vc2BestSide = vc2Side
					fltBestAlong = fltAlong
					fltBestOffset = fltOffset
					bolFound = true
		if bolFound:
			break
	objE.fltX = vc2BestTop.x
	objE.fltZ = vc2BestTop.y
	objE.fltAlongD = fltBestAlong
	objE.fltOffset = fltBestOffset
	objE.vc2Side = vc2BestSide
	objE.vc2Face = -vc2BestSide
	_clear_lots(objData, vc2BestTop - vc2OrigD, vc2Down, objE.vc2Side)


## The house and stair-top footprint (a rectangle, local metres) of a site: house 5.4 wide and 7.6 long
## from the landing to the front, the stair hole beyond it.
func _site_rect(vc2Top: Vector2, vc2Down: Vector2, vc2Side: Vector2, fltGrow: float) -> PackedVector2Array:
	var vc2Back: Vector2 = vc2Top - vc2Down * (1.6 + fltGrow)
	var vc2Front: Vector2 = vc2Top + vc2Down * (FLT_ENTRANCE_HOLE + fltGrow)
	var fltW: float = 2.7 + fltGrow
	return PackedVector2Array([vc2Back + vc2Side * fltW, vc2Front + vc2Side * fltW, vc2Front - vc2Side * fltW, vc2Back - vc2Side * fltW])


func _site_blocked(objData: CityCellData, vc2Top: Vector2, vc2Down: Vector2, fltRun: float) -> bool:
	var vc2Side: Vector2 = Vector2(-vc2Down.y, vc2Down.x)
	var pckRect: PackedVector2Array = _site_rect(vc2Top, vc2Down, vc2Side, 0.5)
	# The stair itself, from the top down to its foot: it must not cross a street either, or it would
	# cut through that street's drain (the drains run under road centrelines).
	var vc2End: Vector2 = vc2Top + vc2Down * fltRun
	var pckStair: PackedVector2Array = PackedVector2Array([vc2Top + vc2Side * (FLT_STAIR_WIDTH * 0.5 + 1.0), vc2End + vc2Side * (FLT_STAIR_WIDTH * 0.5 + 1.0),
		vc2End - vc2Side * (FLT_STAIR_WIDTH * 0.5 + 1.0), vc2Top - vc2Side * (FLT_STAIR_WIDTH * 0.5 + 1.0)])
	var vc2Centre: Vector2 = (pckRect[0] + pckRect[2]) * 0.5
	var arrRoads: Array = []
	arrRoads.append_array(objData.arrRoads)
	arrRoads.append_array(objData.arrVirtualRoads)
	for objRoad: CityCellData.Road in arrRoads:
		var vc2Ab: Vector2 = objRoad.vc2B - objRoad.vc2A
		if vc2Ab.length_squared() < 0.01:
			continue
		var vc2Nr: Vector2 = Vector2(-vc2Ab.y, vc2Ab.x).normalized() * (objRoad.fltWidth * 0.5 + 0.8)
		var pckRoad: PackedVector2Array = PackedVector2Array([objRoad.vc2A + vc2Nr, objRoad.vc2B + vc2Nr, objRoad.vc2B - vc2Nr, objRoad.vc2A - vc2Nr])
		if not Geometry2D.intersect_polygons(pckRect, pckRoad).is_empty() or not Geometry2D.intersect_polygons(pckStair, pckRoad).is_empty():
			return true
	var arrJunctions: Array = []
	arrJunctions.append_array(objData.arrJunctions)
	arrJunctions.append_array(objData.arrNearJunctions)
	for objJ: CityCellData.Junction in arrJunctions:
		var fltR: float = maxf(objJ.fltRadius, 12.0) + 6.0
		if objJ.vc2Position.distance_to(vc2Centre) < fltR:
			return true
	return false


## Removes the lots the house and stair would stand on.
func _clear_lots(objData: CityCellData, vc2Top: Vector2, vc2Down: Vector2, vc2SideIn: Vector2) -> void:
	var pckRect: PackedVector2Array = _site_rect(vc2Top, vc2Down, vc2SideIn, 1.5)
	for objBlock: CityCellData.Block in objData.arrBlocks:
		var intK: int = objBlock.arrLots.size() - 1
		while intK >= 0:
			if not Geometry2D.intersect_polygons(pckRect, objBlock.arrLots[intK].pckPolygon).is_empty():
				objBlock.arrLots.remove_at(intK)
			intK -= 1


## The stair shafts of a district's stations (nothing uses this yet: the drains avoid stairs because a site never lets a stair cross a street, see _site_blocked), each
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


## The smoothed closed path through the ring's stations (Catmull-Rom): about FLT_STEP apart, and
## FLT_STEP_NEAR apart near each station (every span runs from one station to the next).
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
		# A dense copy of the span with its arc length, then the vertices picked from it.
		var intDense: int = maxi(8, ceili(vc2P1.distance_to(vc2P2) / 4.0))
		var pckDense: PackedVector2Array = PackedVector2Array()
		var pckLen: PackedFloat32Array = PackedFloat32Array()
		var fltSum: float = 0.0
		for intK: int in range(intDense + 1):
			var vc2Q: Vector2 = _catmull(vc2P0, vc2P1, vc2P2, vc2P3, float(intK) / float(intDense))
			if intK > 0:
				fltSum += pckDense[intK - 1].distance_to(vc2Q)
			pckDense.append(vc2Q)
			pckLen.append(fltSum)
		pckAt.append(pckPath.size())
		var fltA: float = 0.0
		var intAt: int = 0
		while fltA < fltSum - 0.01:
			while intAt < intDense - 1 and pckLen[intAt + 1] < fltA:
				intAt += 1
			var fltF: float = (fltA - pckLen[intAt]) / maxf(pckLen[intAt + 1] - pckLen[intAt], 0.0001)
			pckPath.append(pckDense[intAt].lerp(pckDense[intAt + 1], clampf(fltF, 0.0, 1.0)))
			var fltDist: float = minf(fltA, fltSum - fltA)
			var fltStep: float = FLT_STEP_NEAR
			if fltDist >= FLT_NEAR_RANGE:
				fltStep = minf(FLT_STEP, fltDist - FLT_NEAR_RANGE + FLT_STEP_NEAR)
			fltA += fltStep
	objLoop.pckPath = pckPath
	objLoop.pckStationAt = pckAt
	# Arc lengths.
	var pckArc: PackedFloat32Array = PackedFloat32Array()
	var fltTotal: float = 0.0
	for intK: int in range(pckPath.size()):
		pckArc.append(fltTotal)
		fltTotal += pckPath[intK].distance_to(pckPath[(intK + 1) % pckPath.size()])
	objLoop.pckArc = pckArc
	objLoop.fltLength = fltTotal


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
	# Lowest ground within FLT_LOW_WINDOW of each point along the path, then averaged over
	# FLT_LOW_SMOOTH either side: never above the ground at the point itself, and gentle.
	var pckMin: PackedFloat32Array = PackedFloat32Array()
	for intI: int in range(intCount):
		var fltLow: float = pckGround[intI]
		for intDir: int in [1, -1]:
			var fltArc: float = 0.0
			var intJ: int = intI
			for intStep: int in range(intCount >> 1):
				fltArc += objLoop.pckPath[posmod(intJ, intCount)].distance_to(objLoop.pckPath[posmod(intJ + intDir, intCount)])
				intJ += intDir
				if fltArc > FLT_LOW_WINDOW:
					break
				fltLow = minf(fltLow, pckGround[posmod(intJ, intCount)])
		pckMin.append(fltLow)
	var fltDepth: float = FLT_DEPTH_LAYER_1 if objLoop.intLayer == 1 else FLT_DEPTH_LAYER_0
	var pckFloor: PackedFloat32Array = PackedFloat32Array()
	for intI: int in range(intCount):
		var fltSum: float = pckMin[intI]
		var fltWeight: float = 1.0
		for intDir: int in [1, -1]:
			var fltArc: float = 0.0
			var intJ: int = intI
			for intStep: int in range(intCount >> 1):
				fltArc += objLoop.pckPath[posmod(intJ, intCount)].distance_to(objLoop.pckPath[posmod(intJ + intDir, intCount)])
				intJ += intDir
				if fltArc > FLT_LOW_SMOOTH:
					break
				fltSum += pckMin[posmod(intJ, intCount)]
				fltWeight += 1.0
		pckFloor.append(fltSum / fltWeight - fltDepth)
	# Arc length from each station, to flatten the halls and blend out of them.
	var pckHall: PackedByteArray = PackedByteArray()
	pckHall.resize(intCount)
	var pckBlend: PackedFloat32Array = PackedFloat32Array()
	pckBlend.resize(intCount)
	for intI: int in range(intCount):
		pckBlend[intI] = 1.0
	var pckOut: PackedFloat32Array = pckFloor.duplicate()
	var pckKindPt: PackedByteArray = PackedByteArray()
	pckKindPt.resize(intCount)
	objLoop.pckKindRing = PackedInt32Array()
	for intRing: int in range(objLoop.arrStations.size()):
		var vc2iSt: Vector2i = objLoop.arrStations[intRing].vc2iId
		var fltRoll: float = CitySettings.rand01([intSeed, 31, vc2iSt.x, vc2iSt.y, objLoop.vc2iId.x, objLoop.vc2iId.y])
		var intKind: int = 0
		while intKind < ARR_KIND_ODDS.size() - 1 and fltRoll > ARR_KIND_ODDS[intKind]:
			intKind += 1
		objLoop.pckKindRing.append(intKind)
	for intRing2: int in range(objLoop.pckStationAt.size()):
		var intAt: int = objLoop.pckStationAt[intRing2]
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
					pckKindPt[intIdx] = objLoop.pckKindRing[intRing2]
					pckOut[intIdx] = lerpf(fltLevel, pckFloor[intIdx], fltW)
				intI += intDir
	objLoop.pckFloor = pckOut
	objLoop.pckInHall = pckHall
	var pckFlare: PackedFloat32Array = PackedFloat32Array()
	pckFlare.resize(intCount)
	for intI: int in range(intCount):
		pckFlare[intI] = smoothstep(0.0, 1.0, 1.0 - pckBlend[intI])
	objLoop.pckFlare = pckFlare
	objLoop.pckKindPt = pckKindPt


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


# ---------------------------------------------------------------- stairs to the platforms

## The radius of a station's concourse hub: an interchange (two lines meet) gets a big one, with
## room to run round and to put props in later.
func hub_radius(objStation: Station) -> float:
	return FLT_HUB_BIG if loops_at(objStation).size() >= 2 else FLT_HUB_SMALL


## Plans the stair down to the platform at each of the loop's stations. It starts inside the
## concourse. At a station where a loop of the other (shallower) layer also stops, the deeper
## stair would have to pass through that hall, so it starts further out, past the shallower hall
## sideways (or not at all where the two halls run side by side).
func _make_access(objLoop: Loop) -> void:
	objLoop.arrAccess = []
	objLoop.bolAccessDone = false
	for intK: int in range(objLoop.arrStations.size()):
		var objStation: Station = objLoop.arrStations[intK]
		var intAt: int = objLoop.pckStationAt[intK]
		var intKind: int = objLoop.pckKindRing[intK]
		var fltGround: float = CityGen.ground_height(objStation.fltX, objStation.fltZ)
		var fltHubFloor: float = fltGround - FLT_CONCOURSE_FLOOR
		var fltBottom: float = objLoop.floor_at(intAt) + FLT_PLATFORM_HEIGHT_PUBLIC
		var fltRun: float = maxf(fltHubFloor - fltBottom, 1.0) / FLT_STAIR_SLOPE
		# At a station where a loop of the other (shallower) layer also stops, a deeper stair that starts
		# near the junction would pass through that hall. It either starts out past the hall's side, or
		# (where the halls are nearly parallel) starts beside it and swings back in once it is below its floor.
		var fltClearStart: float = 0.0
		var fltDogSide: float = 0.0
		var fltDiveR: float = 0.0
		if objLoop.intLayer == 1:
			for arrAt: Array in loops_at(objStation):
				var objOther: Loop = arrAt[0]
				if objOther.intLayer == 1:
					continue
				var vc2T1: Vector2 = objLoop.tangent(intAt)
				var vc2T0: Vector2 = objOther.tangent(int(arrAt[1]))
				var fltCross: float = vc2T0.cross(vc2T1)
				var fltSin: float = maxf(absf(fltCross), 0.02)
				var fltOtherHalf: float = ARR_KIND_WIDTH[objOther.pckKindRing[objOther.arrStations.find(objStation)]] * 0.5
				var fltClear: float = (fltOtherHalf + FLT_PLATFORM_STAIR_WIDTH * 0.5 + 1.5) / fltSin
				if fltClear > fltClearStart:
					fltClearStart = fltClear
					# Which side to swing to so the other hall's axis moves further off as the stair runs on.
					fltDogSide = 1.0 if fltCross * vc2T0.dot(vc2T1) >= 0.0 else -1.0
					# Metres of run until the stair's headroom is under that hall's floor.
					var fltOtherFloor: float = objOther.floor_at(int(arrAt[1]))
					fltDiveR = maxf((fltHubFloor - (fltOtherFloor - 0.5 - FLT_STAIR_CLEARANCE)) / FLT_STAIR_SLOPE, 4.0)
		var arrList: Array = []
		var fltHubR: float = hub_radius(objStation)
		var fltEnd: float = FLT_HALL_HALF - fltRun - 4.0
		var fltMid: float = fltHubR + FLT_LATERAL_RUN + 3.0
		var arrSpecs: Array = []
		# Each spec: direction along the path, wanted start, platform index.
		match intKind:
			Kind.ISLAND:
				arrSpecs = [[1, 0.0, 0]]
			Kind.ISLAND_ENDS:
				arrSpecs = [[1, fltEnd, 0], [-1, fltEnd, 0]]
			Kind.SIDE:
				arrSpecs = [[1, fltMid, 0], [-1, fltEnd, 0], [-1, fltMid, 1], [1, fltEnd, 1]]
			_:
				arrSpecs = [[1, 0.0, 0], [-1, fltMid, 1], [1, fltEnd, 1], [1, fltMid, 2], [-1, fltEnd, 2]]
		var arrPlat: Array = ARR_KIND_PLATFORMS[intKind]
		var bolDogleg: bool = fltClearStart + fltRun > FLT_STAIR_LAND_MAX
		# The stairs going one way from the junction share a landing, so they all start at the same place.
		for intDir: int in [1, -1]:
			var fltWant: float = 0.0
			var bolSides: bool = bolDogleg
			for arrSpec: Array in arrSpecs:
				if int(arrSpec[0]) != intDir:
					continue
				fltWant = maxf(fltWant, float(arrSpec[1]))
				bolSides = bolSides or float(arrPlat[int(arrSpec[2])][0]) != 0.0
			# The nearest the head may be: clear of the hub, and where the landing widens, past the entrances.
			var fltNearest: float = fltHubR + FLT_STAIR_HEAD_OUT
			if bolSides:
				fltNearest = maxf(fltNearest, FLT_STAIR_FAN_FROM + FLT_STAIR_FAN)
			# At an interchange, far enough out for a second room between the hub and the head.
			if fltHubR > FLT_HUB_SMALL:
				fltWant = maxf(fltWant, fltHubR + 2.0 * FLT_ROOM_RADIUS + FLT_ROOM_GAP + 0.5 + (FLT_STAIR_FAN if bolSides else 3.0))
			var fltStart: float = maxf(fltWant, fltNearest)
			if not bolDogleg:
				fltStart = maxf(fltStart, fltClearStart)
			var fltLongest: float = FLT_STAIR_LAND_MAX - fltStart
			if fltRun > fltLongest:
				fltStart = maxf(FLT_STAIR_LAND_MAX - fltRun, maxf(fltNearest, 0.0 if bolDogleg else fltClearStart))
			var fltRunHere: float = minf(fltRun, FLT_STAIR_LAND_MAX - fltStart)
			# Too steep to be walked: no stair this way.
			if fltRunHere * FLT_STAIR_STEEPEST < fltRun * FLT_STAIR_SLOPE:
				continue
			for arrSpec: Array in arrSpecs:
				if int(arrSpec[0]) != intDir:
					continue
				var objAccess: Access = Access.new()
				objAccess.fltHubFloorY = fltHubFloor
				objAccess.fltTopY = fltHubFloor
				objAccess.fltBottomY = fltBottom
				objAccess.fltCeilingY = objLoop.floor_at(intAt) + FLT_HALL_HEIGHT
				objAccess.fltRun = fltRunHere
				objAccess.intDir = intDir
				objAccess.intPlatform = int(arrSpec[2])
				objAccess.fltLateral = float(arrPlat[objAccess.intPlatform][0])
				objAccess.fltStart = fltStart
				# The landing does the swinging out, so the stair is already at its platform's line.
				objAccess.fltHubR = fltStart - FLT_LATERAL_RUN
				if bolDogleg:
					objAccess.fltDogleg = fltDogSide * FLT_DOGLEG_OFFSET
					objAccess.fltDogBack = clampf(fltDiveR + 1.0, 0.0, fltRunHere - FLT_LATERAL_RUN * 0.5)
				arrList.append(objAccess)
		objLoop.arrAccess.append(arrList)
	objLoop.bolAccessDone = true



## The radius of an interchange's second rooms, and the
## shortest corridor between two rooms, metres.
const FLT_ROOM_RADIUS: float = 11.0
const FLT_ROOM_SMALL: float = 8.0
const FLT_ROOM_GAP: float = 2.5
## The widest bearing between two rooms that still get a corridor of their own, degrees.
const FLT_ROOM_LINK_MAX: float = 112.0
## A junction room on a corridor that goes round the main hub: its radius, and its first try for how far
## past the main hub's edge it sits, metres.
const FLT_NODE_RADIUS: float = 4.5
const FLT_NODE_OUT: float = 9.0


## The extra rooms at an interchange (an empty list at an ordinary station): one on the way from the main hub
## to each line's stair heads on one side of the junction, if it fits clear of the main hub; its landing runs
## on from the room to the stairs. arrBlockers are the entrance corridors as [from, to] world points; a room
## or a link corridor is never put across one. Each Room's arrLinks lists the neighbours it has a corridor to.
func plan_rooms(objStation: Station, arrBlockers: Array) -> Array[Room]:
	var arrRooms: Array[Room] = []
	var arrLoops: Array = loops_at(objStation)
	if arrLoops.size() < 2:
		return arrRooms
	var fltHubR: float = hub_radius(objStation)
	var vc2S: Vector2 = Vector2(objStation.fltX, objStation.fltZ)
	var dicGroups: Dictionary = {}
	for arrAt: Array in arrLoops:
		var objLoop: Loop = arrAt[0]
		var intRing: int = objLoop.arrStations.find(objStation)
		for objAccess: Access in accesses_of(objLoop, intRing):
			var strKey: String = "%s_%d" % [objLoop.vc2iId, objAccess.intDir]
			if not dicGroups.has(strKey):
				dicGroups[strKey] = []
			dicGroups[strKey].append([objLoop, intRing, objAccess])
	# The ways from the hub straight to stairs that get no room: no room link may cross them.
	var arrWays: Array = []
	for strKey: String in dicGroups.keys():
		var arrG: Array = dicGroups[strKey]
		var objLoop: Loop = arrG[0][0]
		var objFirst: Access = arrG[0][2]
		var bolSides: bool = false
		for arrE: Array in arrG:
			var objAccess: Access = arrE[2]
			bolSides = bolSides or objAccess.fltLateral != 0.0 or objAccess.fltDogleg != 0.0
		var fltArcS: float = objLoop.pckArc[objLoop.pckStationAt[int(arrG[0][1])]]
		var vc2Centre: Vector2 = Vector2(objLoop.fltCx, objLoop.fltCz)
		var bolPlaced: bool = false
		# Back along the path from the stair heads: the landing, then the room, smaller if need be.
		for fltRadius: float in [FLT_ROOM_RADIUS, FLT_ROOM_SMALL]:
			var fltAt: float = objFirst.fltStart - (FLT_STAIR_FAN if bolSides else 3.0) - fltRadius
			var arrP: Array = path_at(objLoop, fltArcS + float(objFirst.intDir) * fltAt)
			var vc2C: Vector2 = vc2Centre + (arrP[0] as Vector2)
			if vc2C.distance_to(vc2S) < fltHubR + fltRadius + FLT_ROOM_GAP:
				continue
			var bolClear: bool = true
			for arrB: Array in arrBlockers:
				if _segment_distance(vc2C, arrB[0], arrB[1]) < fltRadius + 2.4:
					bolClear = false
			for objOther: Room in arrRooms:
				if vc2C.distance_to(objOther.vc2Centre) < fltRadius + objOther.fltRadius + FLT_ROOM_GAP:
					bolClear = false
			if not bolClear:
				continue
			var objRoom: Room = Room.new()
			objRoom.vc2Centre = vc2C
			objRoom.fltRadius = fltRadius
			objRoom.arrStairs = arrG
			arrRooms.append(objRoom)
			bolPlaced = true
			break
		if not bolPlaced:
			arrWays.append([vc2S, vc2Centre + (path_at(objLoop, fltArcS + float(objFirst.intDir) * objFirst.fltStart)[0] as Vector2)])
	arrBlockers = arrBlockers + arrWays
	# Corridors between rooms side by side round the junction (the next one in bearing order). Where they are
	# close a straight corridor joins them; where they are far apart one goes round the main hub through a
	# small round junction room (so the turn has no corner to leave gaps). Never through the main hub,
	# another room, or an entrance's corridor.
	var arrOrder: Array[int] = []
	for intI: int in range(arrRooms.size()):
		arrOrder.append(intI)
	arrOrder.sort_custom(func(intA: int, intB: int) -> bool: return (arrRooms[intA].vc2Centre - vc2S).angle() < (arrRooms[intB].vc2Centre - vc2S).angle())
	var intRealRooms: int = arrRooms.size()
	if intRealRooms >= 2:
		for intK: int in range(intRealRooms):
			var intA: int = arrOrder[intK]
			var intB: int = arrOrder[(intK + 1) % intRealRooms]
			var objA: Room = arrRooms[intA]
			var objB: Room = arrRooms[intB]
			var fltAngA: float = (objA.vc2Centre - vc2S).angle()
			var fltArc: float = fposmod((objB.vc2Centre - vc2S).angle() - fltAngA, TAU)
			if fltArc <= deg_to_rad(FLT_ROOM_LINK_MAX):
				if _link_clear(vc2S, fltHubR, objA, objB, arrRooms, arrBlockers):
					objA.arrLinks.append(intB)
					objB.arrLinks.append(intA)
				continue
			var fltMid: float = fltAngA + fltArc * 0.5
			for fltOut: float in [FLT_NODE_OUT, FLT_NODE_OUT + 6.0, FLT_NODE_OUT + 12.0, FLT_NODE_OUT + 18.0]:
				var objNode: Room = Room.new()
				objNode.vc2Centre = vc2S + Vector2(cos(fltMid), sin(fltMid)) * (fltHubR + fltOut)
				objNode.fltRadius = FLT_NODE_RADIUS
				if _link_clear(vc2S, fltHubR, objA, objNode, arrRooms, arrBlockers) and _link_clear(vc2S, fltHubR, objNode, objB, arrRooms, arrBlockers) \
						and _node_clear(objNode, vc2S, fltHubR, arrRooms, arrBlockers):
					var intNode: int = arrRooms.size()
					arrRooms.append(objNode)
					objA.arrLinks.append(intNode)
					objB.arrLinks.append(intNode)
					objNode.arrLinks.append(intA)
					objNode.arrLinks.append(intB)
					break
	return arrRooms


## Whether a corridor from room A to room B stays clear of the main hub, the other rooms and the entrances.
func _link_clear(vc2S: Vector2, fltHubR: float, objA: Room, objB: Room, arrRooms: Array[Room], arrBlockers: Array) -> bool:
	if _segment_distance(vc2S, objA.vc2Centre, objB.vc2Centre) < fltHubR + 2.4:
		return false
	for arrB: Array in arrBlockers:
		if _segments_cross(arrB[0], arrB[1], objA.vc2Centre, objB.vc2Centre, 2.4):
			return false
	for objC: Room in arrRooms:
		if objC != objA and objC != objB and _segment_distance(objC.vc2Centre, objA.vc2Centre, objB.vc2Centre) < objC.fltRadius + 2.4:
			return false
	return true


## Whether a junction room is clear of the main hub, the other rooms and the entrances.
func _node_clear(objNode: Room, vc2S: Vector2, fltHubR: float, arrRooms: Array[Room], arrBlockers: Array) -> bool:
	if objNode.vc2Centre.distance_to(vc2S) < fltHubR + objNode.fltRadius + FLT_ROOM_GAP:
		return false
	for arrB: Array in arrBlockers:
		if _segment_distance(objNode.vc2Centre, arrB[0], arrB[1]) < objNode.fltRadius + 2.4:
			return false
	for objC: Room in arrRooms:
		if objNode.vc2Centre.distance_to(objC.vc2Centre) < objC.fltRadius + objNode.fltRadius + FLT_ROOM_GAP:
			return false
	return true


## The distance from the point vc2P to the segment vc2A to vc2B.
static func _segment_distance(vc2P: Vector2, vc2A: Vector2, vc2B: Vector2) -> float:
	var vc2AB: Vector2 = vc2B - vc2A
	var fltLen2: float = vc2AB.length_squared()
	if fltLen2 < 0.0001:
		return vc2P.distance_to(vc2A)
	var fltT: float = clampf((vc2P - vc2A).dot(vc2AB) / fltLen2, 0.0, 1.0)
	return vc2P.distance_to(vc2A + vc2AB * fltT)


## Whether two segments come within fltClear of each other (their ends and their crossing).
static func _segments_cross(vc2A: Vector2, vc2B: Vector2, vc2C: Vector2, vc2D: Vector2, fltClear: float) -> bool:
	if Geometry2D.segment_intersects_segment(vc2A, vc2B, vc2C, vc2D) != null:
		return true
	return minf(minf(_segment_distance(vc2A, vc2C, vc2D), _segment_distance(vc2B, vc2C, vc2D)),
		minf(_segment_distance(vc2C, vc2A, vc2B), _segment_distance(vc2D, vc2A, vc2B))) < fltClear


## The stairs down to the platforms of a loop's ring station (an Array of Access, empty if none fit),
## planned on first ask: it needs the neighbouring loops, which are themselves made on demand.
func accesses_of(objLoop: Loop, intRing: int) -> Array:
	if not objLoop.bolAccessDone:
		_make_access(objLoop)
	return objLoop.arrAccess[intRing] if intRing >= 0 and intRing < objLoop.arrAccess.size() else []


# ---------------------------------------------------------------- along the path

## The path at fltArc metres from point 0 (wrapping): [position (world x, z as Vector2 offset
## from the loop's centre), floor height, unit tangent].
func path_at(objLoop: Loop, fltArc: float) -> Array:
	var fltA: float = fposmod(fltArc, objLoop.fltLength)
	var intK: int = clampi(objLoop.pckArc.bsearch(fltA) - 1, 0, objLoop.count() - 1)
	var intN: int = (intK + 1) % objLoop.count()
	var fltEnd: float = objLoop.pckArc[intN] if intN > 0 else objLoop.fltLength
	var fltF: float = clampf((fltA - objLoop.pckArc[intK]) / maxf(fltEnd - objLoop.pckArc[intK], 0.0001), 0.0, 1.0)
	var vc2Pos: Vector2 = objLoop.pckPath[intK].lerp(objLoop.pckPath[intN], fltF)
	var fltY: float = lerpf(objLoop.pckFloor[intK], objLoop.pckFloor[intN], fltF)
	var vc2Tan: Vector2 = objLoop.tangent(intK).lerp(objLoop.tangent(intN), fltF).normalized()
	var fltFlare: float = lerpf(objLoop.pckFlare[intK], objLoop.pckFlare[intN], fltF)
	return [vc2Pos, fltY, vc2Tan, fltFlare, int(objLoop.pckKindPt[intK])]


# ---------------------------------------------------------------- trains

## The stops of a train going one way round a loop, as ring indices from station 0.
func _stop_order(objLoop: Loop, intDir: int) -> Array[int]:
	var arrOut: Array[int] = []
	var intN: int = objLoop.arrStations.size()
	for intM: int in range(intN):
		arrOut.append(posmod(intM * intDir, intN))
	return arrOut


## Distance along the path between two ring stations going in direction intDir (1: increasing arc).
func _leg_length(objLoop: Loop, intFrom: int, intTo: int, intDir: int) -> float:
	var fltFrom: float = objLoop.pckArc[objLoop.pckStationAt[intFrom]]
	var fltTo: float = objLoop.pckArc[objLoop.pckStationAt[intTo]]
	var fltD: float = (fltTo - fltFrom) * float(intDir)
	return fposmod(fltD, objLoop.fltLength)


## How long one lap takes, seconds (legs at an average FLT_TRAIN_SPEED plus the stops).
func lap_time(objLoop: Loop) -> float:
	return objLoop.fltLength / FLT_TRAIN_SPEED + float(objLoop.arrStations.size()) * FLT_TRAIN_DWELL


## How many trains run each way round a loop.
func trains_per_way(objLoop: Loop) -> int:
	return maxi(2, int(ceil(lap_time(objLoop) / FLT_TRAIN_HEADWAY)))


## Where train number intTrain going way intDir (1 or -1) is at clock time fltTime (seconds), by
## arithmetic alone, so every train is always in the right place without being simulated:
## {arc (metres from path point 0, of the middle of the train), stopped (bool), station (ring
## index it stands at, or the next one), seconds_to_next (until it stands at or leaves ...)}.
func train_at(objLoop: Loop, intDir: int, intTrain: int, fltTime: float) -> Dictionary:
	var fltLap: float = lap_time(objLoop)
	var fltPhase: float = fposmod(fltTime + fltLap * float(intTrain) / float(trains_per_way(objLoop)), fltLap)
	var arrOrder: Array[int] = _stop_order(objLoop, intDir)
	var intN: int = arrOrder.size()
	for intM: int in range(intN):
		var intFrom: int = arrOrder[intM]
		var intTo: int = arrOrder[(intM + 1) % intN]
		var fltLeg: float = _leg_length(objLoop, intFrom, intTo, intDir)
		var fltMove: float = fltLeg / FLT_TRAIN_SPEED
		var fltArcFrom: float = objLoop.pckArc[objLoop.pckStationAt[intFrom]]
		if fltPhase < FLT_TRAIN_DWELL:
			return {"arc": fltArcFrom, "stopped": true, "station": intFrom, "next": intTo, "seconds": FLT_TRAIN_DWELL - fltPhase}
		fltPhase -= FLT_TRAIN_DWELL
		if fltPhase < fltMove:
			var fltU: float = fltPhase / fltMove
			var fltEase: float = fltU * fltU * fltU * (fltU * (fltU * 6.0 - 15.0) + 10.0)
			return {"arc": fltArcFrom + float(intDir) * fltLeg * fltEase, "stopped": false, "station": intFrom, "next": intTo, "seconds": fltMove - fltPhase}
		fltPhase -= fltMove
	return {"arc": objLoop.pckArc[objLoop.pckStationAt[0]], "stopped": true, "station": 0, "next": 1 % intN, "seconds": 0.0}


# ---------------------------------------------------------------- holes in the street

## The street holes a district cuts for the stairs whose top is in it, as CitySewer.Entrance
## rectangles in the district's local metres (CitySewer.carve cuts them out of the road sheet and
## the slabs).
func holes_for(vc2iCell: Vector2i) -> Array:
	var arrOut: Array = []
	if not enabled():
		return arrOut
	var fltCx: float = (float(vc2iCell.x) + 0.5) * objLayout.fltCell
	var fltCz: float = (float(vc2iCell.y) + 0.5) * objLayout.fltCell
	var vc2iSquare: Vector2i = Vector2i(floori(fltCx / fltSpacing), floori(fltCz / fltSpacing))
	for intDy: int in range(-1, 2):
		for intDx: int in range(-1, 2):
			var objS: Station = station(vc2iSquare + Vector2i(intDx, intDy))
			if objS == null:
				continue
			for objE: Entrance in objS.arrEntrances:
				if objE.vc2iCell != vc2iCell:
					continue
				var objHole: CitySewer.Entrance = CitySewer.Entrance.new()
				var vc2Down: Vector2 = -objE.vc2Along
				objHole.vc2U = vc2Down
				objHole.vc2V = Vector2(-vc2Down.y, vc2Down.x)
				objHole.fltHalfLength = FLT_ENTRANCE_HOLE * 0.5
				objHole.fltHalfWidth = FLT_STAIR_WIDTH * 0.5 + 0.05
				objHole.vc2Centre = Vector2(objE.fltX - float(vc2iCell.x) * objLayout.fltCell, objE.fltZ - float(vc2iCell.y) * objLayout.fltCell) + vc2Down * (FLT_ENTRANCE_HOLE * 0.5)
				arrOut.append(objHole)
	return arrOut
