class_name CityAirports
extends RefCounted
## Airports and skyports (M6, bubble_city/docs/DESIGN.md "M6 points of interest"): where they are, from the
## seed alone, and how the districts they lie in make room for them. CityAirportMesh builds them.
##
## - The map is cut into big squares of districts, each with at most one airport (and, on a
##   finer set of squares, one skyport), so any spot knows its own by looking at one square, and
##   the map can be searched for them without laying districts out (site, near_cell).
## - An airport is a walled rectangle over at least four districts. It is placed by a subway
##   station (which has a place whether or not the subway is on), so that the station is across
##   the road from the terminal. It keeps clear of highways, giant walls and water, so a
##   highway always goes round it, and out of the corporate core. A region preset may say where
##   (pckAirports): then it is by the nearest station to that spot where it fits.
## - The districts just past the runway's ends are open, waterfront or industrial (styles), and
##   no building pokes up into the way in or out (ceiling).
## - Neither is ever on a road placed by the region preset, which would run on across it.
## - The ground is levelled for it (level_ground, asked by CityGen.ground_height). The search
##   itself, the highways and the stations use CityGen.natural_height, or they would ask for
##   each other for ever.
## - A public road runs all round the wall, and every street that met the ground it takes ends
##   there (apply, with CityHighwayStreets' own way of ending streets).
## - A golf course (CityGolf, Jyve, 2026-12-28) is placed the same way: a rectangle over two or three districts in a
##   row, with a public road round it. It has no low buildings round it and may be anywhere in the
##   city. The airports and skyports are found first and never move for one.
## Safe on worker threads.

enum Kind { AIRPORT, SKYPORT, GOLF }

const VC2I_NONE: Vector2i = Vector2i(-2147483647, -2147483647)
## Half the walled ground, metres: along the runway, and across it.
const VC2_AIRPORT: Vector2 = Vector2(880.0, 170.0)
const VC2_SKYPORT: Vector2 = Vector2(80.0, 60.0)
## A golf course over two districts, and over three.
const VC2_GOLF: Vector2 = Vector2(340.0, 170.0)
const VC2_GOLF_LONG: Vector2 = Vector2(480.0, 170.0)
const FLT_GOLF_LONG_SHARE: float = 0.4
## The road round the wall: its middle this far out from it, its width, and its corners' radius.
const FLT_ROAD_OUT: float = 14.0
const FLT_ROAD_WIDTH: float = 11.0
const FLT_ROAD_CORNER: float = 20.0
## Lots start this far past that road's middle.
const FLT_LOTS_OUT: float = 9.1
## The ground is level this far past the wall, then eases to its own height over the next
## stretch (by Kind).
const ARR_FLAT: Array[float] = [44.0, 36.0, 44.0]
const ARR_EASE: Array[float] = [100.0, 50.0, 100.0]
## The most the natural ground may differ over the site, metres.
const FLT_RELIEF: float = 12.0
## Highways and walls stay this much further out than the eased ground.
const FLT_ROUTE_CLEAR: float = 30.0
## The way in and out over each end of the runway: how far it reaches past the wall, how wide it
## starts (half) and spreads, and how high buildings may be under it.
const FLT_APPROACH: float = 1000.0
const FLT_APPROACH_HALF: float = 110.0
const FLT_APPROACH_SPREAD: float = 0.15
const FLT_APPROACH_LOW: float = 8.0
const FLT_APPROACH_RISE: float = 0.035
## Beside the site buildings are kept low too, over this distance (by Kind).
const ARR_SIDE_REACH: Array[float] = [250.0, 120.0]
const FLT_SIDE_LOW: float = 12.0
const FLT_SIDE_RISE: float = 0.14
## A giant wall may not cross the way in this close to the end.
const FLT_WALL_CLEAR: float = 700.0
## Other stations are at least this far from the wall, metres.
const FLT_STATION_CLEAR: float = 80.0
## The station's distance from the airport's wall, metres.
const FLT_STATION_OUT: float = 95.0
## Fewest districts along an airport's square: room for the way in and out inside it.
const INT_SQUARE_LEAST: int = 15
const INT_SKYPORT_LEAST: int = 5
const INT_GOLF_LEAST: int = 8
## Places tried for a golf course in its square, how far it stays from where the game starts, and
## from a skyport's wall, metres.
const INT_GOLF_TRIED: int = 40
const FLT_GOLF_FROM_START: float = 450.0
const FLT_GOLF_FROM_SKYPORT: float = 250.0
## A square gives up on an airport after this many stations.
const INT_STATIONS_TRIED: int = 16
## Places tried beside each: every way round, three times along.
const INT_PLACES_TRIED: int = 48

## The airport's insides, metres across the runway from the middle (+: the terminal's side).
const FLT_RUNWAY_T: float = -95.0
const FLT_RUNWAY_HALF: float = 800.0
const FLT_BUILDING_T: float = 105.0
const FLT_TERMINAL_HALF: float = 75.0
const FLT_FORECOURT_HALF: float = 85.0
## Hangars: how far apart, and how much room three of them take (half).
const FLT_HANGAR_STEP: float = 66.0
const FLT_HANGARS_HALF: float = 100.0

## A skyport's three landing pads: across it from its middle, how far apart, and their radius, metres. And an airport's two, on the grass before its
## control tower, for what the player flies.
const FLT_PORT_T: float = -28.0
const FLT_PORT_STEP: float = 50.0
const FLT_PORT_RADIUS: float = 19.0
const ARR_TOWER_PADS: Array[float] = [50.0, 18.0]
const FLT_TOWER_PAD: float = 13.0


## A landing pad to fill up and get repairs on, in its site's own metres.
class Pad:
	extends RefCounted
	var vc2At: Vector2 = Vector2.ZERO
	var fltRadius: float = 0.0
	## The post with the hose, beside it.
	var vc2Post: Vector2 = Vector2.ZERO


## One airport or skyport.
class Site:
	extends RefCounted
	var intKind: int = 0
	var vc2iSquare: Vector2i
	var intSeed: int = 0
	var strName: String = ""
	## Its middle, world metres (64-bit), the way its front (terminal, gate) faces, and the
	## runway's direction: local x is along, z out of the front, like a building's (CityLandmarkMesh).
	var fltX: float = 0.0
	var fltZ: float = 0.0
	var vc2Front: Vector2 = Vector2.DOWN
	var vc2Along: Vector2 = Vector2.RIGHT
	var vc2Half: Vector2 = Vector2.ZERO
	## The height its ground is levelled to.
	var fltLevel: float = 0.0
	## The station across the road (airports), and the districts it touches.
	var vc2iStation: Vector2i = CityAirports.VC2I_NONE
	var dicCells: Dictionary[Vector2i, bool] = {}
	## The style given to the districts along the runway and just past its ends.
	var dicStyles: Dictionary[Vector2i, int] = {}
	## Along the runway from the middle: the terminal, the hangars and the control tower.
	var fltTerminal: float = 0.0
	var pckHangars: PackedFloat32Array = PackedFloat32Array()
	var fltTower: float = 0.0
	## Gates in the wall: along, and on which side (1 the front, -1 the back).
	var arrGates: Array[Vector2] = []
	## What is where on a golf course: made when first asked for (CityGolf.of), never saved.
	var objCourse: CityGolf = null

	func to_local(fltAtX: float, fltAtZ: float) -> Vector2:
		var fltDx: float = fltAtX - fltX
		var fltDz: float = fltAtZ - fltZ
		return Vector2(fltDx * vc2Along.x + fltDz * vc2Along.y, fltDx * vc2Front.x + fltDz * vc2Front.y)

	func world_x(vc2At: Vector2) -> float:
		return fltX + vc2Along.x * vc2At.x + vc2Front.x * vc2At.y

	func world_z(vc2At: Vector2) -> float:
		return fltZ + vc2Along.y * vc2At.x + vc2Front.y * vc2At.y

	## A local spot in a district's own metres.
	func in_cell(objData: CityCellData, vc2At: Vector2) -> Vector2:
		return Vector2(world_x(vc2At) - objData.fltOriginX, world_z(vc2At) - objData.fltOriginZ)

	## How far a local spot is outside the wall (0 inside).
	func outside(vc2At: Vector2) -> float:
		return Vector2(maxf(absf(vc2At.x) - vc2Half.x, 0.0), maxf(absf(vc2At.y) - vc2Half.y, 0.0)).length()

	## The outline fltGrow past the wall with corners of radius fltR, in metres from a world
	## spot (a district's origin), with a point at least every fltStep.
	func outline(fltOriginX: float, fltOriginZ: float, fltGrow: float, fltR: float, fltStep: float) -> PackedVector2Array:
		var vc2H: Vector2 = vc2Half + Vector2(fltGrow, fltGrow)
		var pckOut: PackedVector2Array = PackedVector2Array()
		for intC: int in range(4):
			var fltFrom: float = PI * 0.5 * float(intC)
			var vc2C: Vector2 = Vector2(vc2H.x - fltR, vc2H.y - fltR) * CityAirports.ARR_QUARTERS[intC]
			var pckArc: PackedVector2Array = PackedVector2Array()
			for intK: int in range(5):
				pckArc.append(vc2C + Vector2.RIGHT.rotated(fltFrom + PI * 0.5 * float(intK) / 4.0) * fltR)
			if not pckOut.is_empty():
				CityAirports._fill_line(pckOut, pckArc[0], fltStep)
			pckOut.append_array(pckArc)
		CityAirports._fill_line(pckOut, pckOut[0], fltStep)
		for intI: int in range(pckOut.size()):
			pckOut[intI] = Vector2(world_x(pckOut[intI]) - fltOriginX, world_z(pckOut[intI]) - fltOriginZ)
		return CityGeom.positive(pckOut)


const ARR_QUARTERS: Array[Vector2] = [Vector2(1.0, 1.0), Vector2(-1.0, 1.0), Vector2(-1.0, -1.0), Vector2(1.0, -1.0)]

var objLayout: CityLayout
var resSettings: CitySettings
var intSeed: int = 0
## Districts along a square's side, by Kind (0: none of that kind).
var arrSquare: Array[int] = [0, 0, 0]
var objMutex: Mutex = Mutex.new()
## Held while a square is searched, so the threads that need it wait instead of all searching it.
var objSearchMutex: Mutex = Mutex.new()
## Set by the world: the main thread never waits for a search (site()). Off for tools.
var bolNeverWait: bool = false
## The searches it has started instead: which -> WorkerThreadPool task id. Main thread only.
var dicSearches: Dictionary[String, int] = {}
## How far the search going on has got, 0 to 1 (for the loading cover).
var fltSearch: float = 0.0
## Square -> Site (null: it has none), by Kind.
var arrSites: Array[Dictionary] = [{}, {}, {}]
## Call off the search going on: what it was after stays unknown.
var bolStop: bool = false
## The city's file (LandSurvey; empty: none), and whether something has been found that is not in it yet.
var strSaveKey: String = ""
var bolUnsaved: bool = false
## Districts' centres (in their own squares) met in the search going on (under objSearchMutex).
var dicCentres: Dictionary[Vector2i, Vector2] = {}


func _init(objLayoutIn: CityLayout, resSettingsIn: CitySettings, intSeedIn: int) -> void:
	objLayout = objLayoutIn
	resSettings = resSettingsIn
	intSeed = intSeedIn
	if resSettings.intAirportCells > 0:
		arrSquare[Kind.AIRPORT] = maxi(roundi(sqrt(float(resSettings.intAirportCells))), INT_SQUARE_LEAST)
	if resSettings.intSkyportCells > 0:
		arrSquare[Kind.SKYPORT] = maxi(roundi(sqrt(float(resSettings.intSkyportCells))), INT_SKYPORT_LEAST)
	if resSettings.intGolfCells > 0:
		arrSquare[Kind.GOLF] = maxi(roundi(sqrt(float(resSettings.intGolfCells))), INT_GOLF_LEAST)


## The water changed: forget every site.
func clear() -> void:
	objMutex.lock()
	arrSites = [{}, {}, {}]
	# No longer the city its file is for.
	strSaveKey = ""
	objMutex.unlock()


## All that is known, as plain values for a file: [kind, square, the site's values (empty: it has none)].
func to_keep() -> Array:
	var arrOut: Array = []
	objMutex.lock()
	bolUnsaved = false
	for intKind: int in range(arrSites.size()):
		for vc2iSquare: Vector2i in arrSites[intKind]:
			var objSite: Site = arrSites[intKind][vc2iSquare]
			var dicValues: Dictionary = {}
			if objSite != null:
				for strName: String in _site_values(objSite):
					dicValues[strName] = objSite.get(strName)
			arrOut.append([intKind, vc2iSquare, dicValues])
	objMutex.unlock()
	return arrOut


## to_keep() back again.
func put_back(arrKept: Array) -> void:
	objMutex.lock()
	for arrOne: Array in arrKept:
		var objSite: Site = null
		if not (arrOne[2] as Dictionary).is_empty():
			objSite = Site.new()
			for strName: String in arrOne[2]:
				objSite.set(strName, arrOne[2][strName])
		arrSites[arrOne[0]][arrOne[1]] = objSite
	objMutex.unlock()


static func _site_values(objSite: Site) -> Array[String]:
	var arrOut: Array[String] = []
	for dicProperty: Dictionary in objSite.get_property_list():
		if int(dicProperty["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and dicProperty["name"] != "objCourse":
			arrOut.append(dicProperty["name"])
	return arrOut


# ---------------------------------------------------------------- asking for them

func square_size(intKind: int) -> float:
	return float(arrSquare[intKind]) * objLayout.fltCell


func square_at(intKind: int, fltX: float, fltZ: float) -> Vector2i:
	return Vector2i(floori(fltX / square_size(intKind)), floori(fltZ / square_size(intKind)))


## On the main thread with bolNeverWait on: starts the search for a square's site on a worker, unless it
## is going already. Its district can't be built before it is found, so nothing is there yet to be wrong.
func _search_apart(intKind: int, vc2iSquare: Vector2i) -> void:
	for strDone: String in dicSearches.keys():
		if WorkerThreadPool.is_task_completed(dicSearches[strDone]):
			WorkerThreadPool.wait_for_task_completion(dicSearches[strDone])
			dicSearches.erase(strDone)
	var strKey: String = "%d %d,%d" % [intKind, vc2iSquare.x, vc2iSquare.y]
	if not dicSearches.has(strKey):
		dicSearches[strKey] = WorkerThreadPool.add_task(site.bind(intKind, vc2iSquare), true, "Find an airport")


## Waits for those searches. Call before letting go of the city.
func finish() -> void:
	for strKey: String in dicSearches:
		WorkerThreadPool.wait_for_task_completion(dicSearches[strKey])
	dicSearches.clear()


## A square's airport or skyport, or null. The first to ask has it searched for, which takes seconds;
## with bolNeverWait the main thread is told null until it has been found.
func site(intKind: int, vc2iSquare: Vector2i) -> Site:
	if arrSquare[intKind] <= 0:
		return null
	objMutex.lock()
	var bolKnown: bool = arrSites[intKind].has(vc2iSquare)
	var objKnown: Site = arrSites[intKind].get(vc2iSquare)
	objMutex.unlock()
	if bolKnown:
		return objKnown
	if bolNeverWait and OS.get_thread_caller_id() == OS.get_main_thread_id():
		_search_apart(intKind, vc2iSquare)
		return null
	objSearchMutex.lock()
	objMutex.lock()
	bolKnown = arrSites[intKind].has(vc2iSquare)
	objKnown = arrSites[intKind].get(vc2iSquare)
	objMutex.unlock()
	if not bolKnown:
		fltSearch = 0.0
		match intKind:
			Kind.AIRPORT:
				objKnown = _find_airport(vc2iSquare)
			Kind.SKYPORT:
				objKnown = _find_skyport(vc2iSquare)
			_:
				objKnown = _find_golf(vc2iSquare)
		dicCentres.clear()
		if bolStop:
			objSearchMutex.unlock()
			return null
		objMutex.lock()
		arrSites[intKind][vc2iSquare] = objKnown
		bolUnsaved = true
		objMutex.unlock()
	objSearchMutex.unlock()
	return objKnown


## A square's airport, skyport or golf course if it has been found already, else null. Never searches.
func known_at(intKind: int, vc2iSquare: Vector2i) -> Site:
	objMutex.lock()
	var objOut: Site = arrSites[intKind].get(vc2iSquare)
	objMutex.unlock()
	return objOut


## The airport or skyport of the square a spot is in, or null.
func site_at(intKind: int, fltX: float, fltZ: float) -> Site:
	return site(intKind, square_at(intKind, fltX, fltZ)) if arrSquare[intKind] > 0 else null


## All of a kind that have been found so far. Never searches, so it never waits.
func known(intKind: int) -> Array[Site]:
	var arrOut: Array[Site] = []
	objMutex.lock()
	for objSite: Site in arrSites[intKind].values():
		if objSite != null:
			arrOut.append(objSite)
	objMutex.unlock()
	return arrOut


## The sites whose ground, or the low buildings round it, reach a district.
func near_cell(vc2iCell: Vector2i) -> Array[Site]:
	var arrOut: Array[Site] = []
	var fltMx: float = (float(vc2iCell.x) + 0.5) * objLayout.fltCell
	var fltMz: float = (float(vc2iCell.y) + 0.5) * objLayout.fltCell
	for intKind: int in [Kind.AIRPORT, Kind.SKYPORT]:
		var objSite: Site = site_at(intKind, fltMx, fltMz)
		if objSite == null:
			continue
		var vc2At: Vector2 = objSite.to_local(fltMx, fltMz).abs() - objSite.vc2Half
		var fltPast: float = FLT_APPROACH if intKind == Kind.AIRPORT else ARR_SIDE_REACH[intKind]
		var fltRoom: float = objLayout.fltCell
		if vc2At.x < fltPast + fltRoom and vc2At.y < ARR_SIDE_REACH[intKind] + fltRoom:
			arrOut.append(objSite)
	# A golf course only matters to the districts it is in: nothing round it has to keep low.
	var objGolf: Site = site_at(Kind.GOLF, fltMx, fltMz)
	if objGolf != null and objGolf.dicCells.has(vc2iCell):
		arrOut.append(objGolf)
	return arrOut


## The water's height at a spot on a golf course's pond, or NAN if it isn't on one.
func pond_at(fltX: float, fltZ: float) -> float:
	var objSite: Site = site_at(Kind.GOLF, fltX, fltZ)
	if objSite == null:
		return NAN
	var vc2At: Vector2 = objSite.to_local(fltX, fltZ)
	return CityGolf.of(objSite).water_at(vc2At) + objSite.fltLevel if objSite.outside(vc2At) <= 0.0 else NAN


## The ground's height at a spot, levelled where an airport or skyport is; fltNatural is its own.
func level_ground(fltX: float, fltZ: float, fltNatural: float) -> float:
	var fltOut: float = fltNatural
	for intKind: int in [Kind.AIRPORT, Kind.SKYPORT, Kind.GOLF]:
		var objSite: Site = site_at(intKind, fltX, fltZ)
		if objSite == null:
			continue
		var vc2At: Vector2 = objSite.to_local(fltX, fltZ)
		var fltD: float = objSite.outside(vc2At)
		if intKind == Kind.GOLF and fltD <= 0.0:
			return objSite.fltLevel + CityGolf.of(objSite).height(vc2At)
		if fltD < ARR_FLAT[intKind] + ARR_EASE[intKind]:
			fltOut = lerpf(objSite.fltLevel, fltOut, smoothstep(ARR_FLAT[intKind], ARR_FLAT[intKind] + ARR_EASE[intKind], fltD))
	return fltOut


## The style an airport gives a district (along its runway and just past its ends), or -1.
func style_of(vc2iCell: Vector2i) -> int:
	var objSite: Site = site_at(Kind.AIRPORT, (float(vc2iCell.x) + 0.5) * objLayout.fltCell, (float(vc2iCell.y) + 0.5) * objLayout.fltCell)
	return int(objSite.dicStyles.get(vc2iCell, -1)) if objSite != null else -1


## True for the station across the road from an airport's terminal: its entrances' ground is kept
## free even when the subway is off.
func keeps_station(objStation: CitySubway.Station) -> bool:
	var objSite: Site = site_at(Kind.AIRPORT, objStation.fltX, objStation.fltZ)
	return objSite != null and objSite.vc2iStation == objStation.vc2iId


## How high a building may be at a spot, metres (INF: as high as it likes).
static func ceiling(objSite: Site, fltX: float, fltZ: float) -> float:
	var vc2At: Vector2 = objSite.to_local(fltX, fltZ)
	var fltOut: float = INF
	var fltSide: float = objSite.outside(vc2At)
	if fltSide < ARR_SIDE_REACH[objSite.intKind]:
		fltOut = FLT_SIDE_LOW + fltSide * FLT_SIDE_RISE
	var fltPast: float = absf(vc2At.x) - objSite.vc2Half.x
	if objSite.intKind == Kind.AIRPORT and fltPast > 0.0 and fltPast < FLT_APPROACH \
			and absf(vc2At.y - FLT_RUNWAY_T) < FLT_APPROACH_HALF + fltPast * FLT_APPROACH_SPREAD:
		fltOut = minf(fltOut, FLT_APPROACH_LOW + fltPast * FLT_APPROACH_RISE)
	return fltOut


# ---------------------------------------------------------------- finding a place

## CityLayout.cell_at, remembering the districts' centres: a search asks for thousands of spots.
func _cell_at(fltX: float, fltZ: float) -> Vector2i:
	var fltCell: float = objLayout.fltCell
	var vc2iSquare: Vector2i = Vector2i(floori(fltX / fltCell), floori(fltZ / fltCell))
	var vc2iBest: Vector2i = vc2iSquare
	var fltBest: float = INF
	for intDy: int in range(-2, 3):
		for intDx: int in range(-2, 3):
			var vc2iOther: Vector2i = vc2iSquare + Vector2i(intDx, intDy)
			if not dicCentres.has(vc2iOther):
				dicCentres[vc2iOther] = objLayout.site_local(vc2iOther, vc2iOther)
			var vc2C: Vector2 = dicCentres[vc2iOther]
			var fltDx: float = float(vc2iOther.x) * fltCell + vc2C.x - fltX
			var fltDz: float = float(vc2iOther.y) * fltCell + vc2C.y - fltZ
			var fltD: float = fltDx * fltDx + fltDz * fltDz
			if fltD < fltBest:
				fltBest = fltD
				vc2iBest = vc2iOther
	return vc2iBest


func _find_airport(vc2iSquare: Vector2i) -> Site:
	if objLayout.objSubway == null:
		return null
	var fltSize: float = square_size(Kind.AIRPORT)
	var fltX0: float = float(vc2iSquare.x) * fltSize
	var fltZ0: float = float(vc2iSquare.y) * fltSize
	var fltSpacing: float = objLayout.objSubway.fltSpacing
	var intMine: int = CitySettings.hash_ints([intSeed, 630, vc2iSquare.x, vc2iSquare.y])
	var vc2Wanted: Vector2 = wanted_at(vc2iSquare)
	if vc2Wanted == Vector2.INF and _beside_wanted(vc2iSquare):
		return null
	# The station squares, the thinnest city first, so airports lean towards its edge; or the nearest
	# to the spot the preset gives.
	var arrOrder: Array = []
	for intZ: int in range(floori(fltZ0 / fltSpacing), floori((fltZ0 + fltSize) / fltSpacing) + 1):
		for intX: int in range(floori(fltX0 / fltSpacing), floori((fltX0 + fltSize) / fltSpacing) + 1):
			var vc4S: Vector4 = objLayout.objRegion.sample_packed((float(intX) + 0.5) * fltSpacing, (float(intZ) + 0.5) * fltSpacing)
			if vc4S.x < 0.5 and int(vc4S.y) == CityRegion.Band.CITY:
				var fltOrder: float = vc4S.w + 0.4 * CitySettings.rand01([intMine, 1, intX, intZ])
				if vc2Wanted != Vector2.INF:
					fltOrder = Vector2((float(intX) + 0.5) * fltSpacing - vc2Wanted.x, (float(intZ) + 0.5) * fltSpacing - vc2Wanted.y).length()
				arrOrder.append([fltOrder, Vector2i(intX, intZ)])
	arrOrder.sort_custom(func(arrA: Array, arrB: Array) -> bool: return float(arrA[0]) < float(arrB[0]))
	arrOrder.resize(mini(arrOrder.size(), INT_STATIONS_TRIED))
	for arrItem: Array in arrOrder:
		if bolStop:
			return null
		fltSearch += 1.0 / float(arrOrder.size())
		# A station takes long to find: only if an airport beside any of the spots it may be at would fit.
		var bolFits: bool = false
		for arrSpot: Array in objLayout.objSubway.possible_spots(arrItem[1]):
			for intTry: int in range(INT_PLACES_TRIED):
				bolFits = bolFits or _in_square(_airport_at(vc2iSquare, intMine, arrItem[1], arrSpot[0], arrSpot[1], intTry))
		if not bolFits:
			continue
		var objStation: CitySubway.Station = objLayout.objSubway.station(arrItem[1])
		if objStation == null:
			continue
		var arrPlaces: Array[Site] = []
		for intTry: int in range(INT_PLACES_TRIED):
			arrPlaces.append(_airport_at(vc2iSquare, intMine, objStation.vc2iId, objStation.fltX, objStation.fltZ, intTry))
		if vc2Wanted != Vector2.INF:
			_best_first(arrPlaces, vc2Wanted)
		for objSite: Site in arrPlaces:
			if bolStop:
				return null
			if not _in_square(objSite):
				continue
			if _dry_and_level(objSite) and _clear_of_placed(objSite) and _districts(objSite) and _clear_of_stations(objSite) and _clear_of_routes(objSite) \
					and _on_mainland(objSite) and _lay_out(objSite):
				objSite.strName = "%s Airport" % CityNames.ARR_FIRST[intMine % CityNames.ARR_FIRST.size()]
				return objSite
	return null


## Where the preset wants a square's airport (Vector2.INF: it doesn't say).
func wanted_at(vc2iSquare: Vector2i) -> Vector2:
	for vc2At: Vector2 in objLayout.objRegion.resPreset.pckAirports:
		if square_at(Kind.AIRPORT, vc2At.x, vc2At.y) == vc2iSquare:
			return vc2At
	return Vector2.INF


## True if a square touches one the preset wants an airport in: that one is to be the only one for miles.
func _beside_wanted(vc2iSquare: Vector2i) -> bool:
	for vc2At: Vector2 in objLayout.objRegion.resPreset.pckAirports:
		var vc2iOff: Vector2i = (square_at(Kind.AIRPORT, vc2At.x, vc2At.y) - vc2iSquare).abs()
		if maxi(vc2iOff.x, vc2iOff.y) == 1:
			return true
	return false


## Sorts places for an airport: runways along the streets there first, then the nearest to the spot wanted.
func _best_first(arrPlaces: Array[Site], vc2Wanted: Vector2) -> void:
	var fltStreets: float = objLayout.objRegion.neighbourhood_angle(vc2Wanted.x, vc2Wanted.y)
	var arrScored: Array = []
	for objSite: Site in arrPlaces:
		# 0 along or square to the streets, 1 halfway between.
		var fltTurn: float = absf(sin((objSite.vc2Along.angle() - fltStreets) * 2.0))
		arrScored.append([fltTurn * 2000.0 + Vector2(objSite.fltX - vc2Wanted.x, objSite.fltZ - vc2Wanted.y).length(), objSite])
	arrScored.sort_custom(func(arrA: Array, arrB: Array) -> bool: return float(arrA[0]) < float(arrB[0]))
	for intI: int in range(arrPlaces.size()):
		arrPlaces[intI] = arrScored[intI][1]


## The intTry'th place for an airport beside a station (its square and its spot).
func _airport_at(vc2iSquare: Vector2i, intMine: int, vc2iStation: Vector2i, fltStationX: float, fltStationZ: float, intTry: int) -> Site:
	var intFirst: int = CitySettings.hash_ints([intMine, 2, vc2iStation.x, vc2iStation.y])
	var objSite: Site = Site.new()
	objSite.intKind = Kind.AIRPORT
	objSite.vc2iSquare = vc2iSquare
	objSite.intSeed = intMine
	objSite.vc2Half = VC2_AIRPORT
	objSite.vc2Front = Vector2.RIGHT.rotated(TAU * float((intFirst + intTry * 5) % 16) / 16.0)
	objSite.vc2Along = Vector2(objSite.vc2Front.y, -objSite.vc2Front.x)
	# 0, 350 or -350 m along the runway from its middle.
	@warning_ignore("integer_division")
	objSite.fltTerminal = [0.0, 350.0, -350.0][(intFirst / 16 + intTry / 16) % 3]
	objSite.vc2iStation = vc2iStation
	var vc2Station: Vector2 = Vector2(objSite.fltTerminal, objSite.vc2Half.y + FLT_STATION_OUT)
	objSite.fltX = fltStationX - objSite.vc2Along.x * vc2Station.x - objSite.vc2Front.x * vc2Station.y
	objSite.fltZ = fltStationZ - objSite.vc2Along.y * vc2Station.x - objSite.vc2Front.y * vc2Station.y
	return objSite


## True if the airport and the ways in and out over its ends stay in its square.
func _in_square(objSite: Site) -> bool:
	var fltSize: float = square_size(Kind.AIRPORT)
	var fltX0: float = float(objSite.vc2iSquare.x) * fltSize
	var fltZ0: float = float(objSite.vc2iSquare.y) * fltSize
	var fltRoom: float = objSite.vc2Half.x + FLT_APPROACH + objLayout.fltCell
	return not (objSite.fltX < fltX0 + fltRoom or objSite.fltX > fltX0 + fltSize - fltRoom \
			or objSite.fltZ < fltZ0 + fltRoom or objSite.fltZ > fltZ0 + fltSize - fltRoom)


func _find_skyport(vc2iSquare: Vector2i) -> Site:
	var intN: int = arrSquare[Kind.SKYPORT]
	var intMine: int = CitySettings.hash_ints([intSeed, 640, vc2iSquare.x, vc2iSquare.y])
	for intTry: int in range(24):
		if bolStop:
			return null
		fltSearch = float(intTry) / 24.0
		# A district at least one in from the square's edge.
		var vc2iCell: Vector2i = vc2iSquare * intN + Vector2i(1 + CitySettings.hash_ints([intMine, 1, intTry]) % (intN - 2),
			1 + CitySettings.hash_ints([intMine, 2, intTry]) % (intN - 2))
		if not objLayout.cell_builds(vc2iCell):
			continue
		var arrMid: Array[float] = objLayout.site_world(vc2iCell)
		var pckCell: PackedVector2Array = objLayout.voronoi(vc2iCell)[0]
		var vc2Mid: Vector2 = CityGeom.centroid(pckCell)
		var fltAngle: float = objLayout.objRegion.neighbourhood_angle(arrMid[0], arrMid[1])
		for intTurn: int in range(4):
			var objSite: Site = Site.new()
			objSite.intKind = Kind.SKYPORT
			objSite.vc2iSquare = vc2iSquare
			objSite.intSeed = intMine
			objSite.vc2Half = VC2_SKYPORT
			objSite.vc2Front = Vector2.RIGHT.rotated(fltAngle + PI * 0.5 * float(intTurn))
			objSite.vc2Along = Vector2(objSite.vc2Front.y, -objSite.vc2Front.x)
			objSite.fltX = float(vc2iCell.x) * objLayout.fltCell + vc2Mid.x
			objSite.fltZ = float(vc2iCell.y) * objLayout.fltCell + vc2Mid.y
			if not _inside_cell(objSite, vc2iCell, pckCell):
				continue
			if not _dry_and_level(objSite) or not _clear_of_placed(objSite) or not _clear_of_airport(objSite) or not _clear_of_stations(objSite) or not _clear_of_routes(objSite):
				break
			objSite.dicCells[vc2iCell] = true
			objSite.arrGates = [Vector2(52.0, 1.0)]
			objSite.strName = "%s Skyport" % CityNames.ARR_FIRST[intMine % CityNames.ARR_FIRST.size()]
			return objSite
	return null


## Two or three districts in a row with a golf course along the middle of them, or null.
func _find_golf(vc2iSquare: Vector2i) -> Site:
	var intN: int = arrSquare[Kind.GOLF]
	var intMine: int = CitySettings.hash_ints([intSeed, 645, vc2iSquare.x, vc2iSquare.y])
	var bolLong: bool = CitySettings.rand01([intMine, 1]) < FLT_GOLF_LONG_SHARE
	for intTry: int in range(INT_GOLF_TRIED):
		if bolStop:
			return null
		fltSearch = float(intTry) / float(INT_GOLF_TRIED)
		# Half of the tries for a long one, then the shorter one will do.
		@warning_ignore("integer_division")
		var intRow: int = 3 if bolLong and intTry < INT_GOLF_TRIED / 2 else 2
		var vc2iFirst: Vector2i = vc2iSquare * intN + Vector2i(CitySettings.hash_ints([intMine, 2, intTry]) % intN, CitySettings.hash_ints([intMine, 3, intTry]) % intN)
		var objSite: Site = _golf_along(vc2iFirst, intRow, CitySettings.hash_ints([intMine, 4, intTry]))
		if objSite == null:
			continue
		objSite.vc2iSquare = vc2iSquare
		objSite.intSeed = intMine
		if not _golf_in_square(objSite) or not _dry_and_level(objSite) or not _clear_of_placed(objSite) or not _clear_of_airport(objSite):
			continue
		if not _claim(objSite) or not _clear_of_skyports(objSite) or not _clear_of_stations(objSite) or not _clear_of_routes(objSite):
			continue
		objSite.strName = "%s Golf Club" % CityNames.ARR_FIRST[intMine % CityNames.ARR_FIRST.size()]
		return objSite
	return null


## A golf course laid along intRow districts in a row from vc2iFirst, or null if they have no city in them.
func _golf_along(vc2iFirst: Vector2i, intRow: int, intRoll: int) -> Site:
	var arrRow: Array[Vector2i] = [vc2iFirst]
	var arrNext: Array[Vector2i] = []
	for vc2iNext: Vector2i in objLayout.voronoi(vc2iFirst)[1]:
		if vc2iNext != CityLayout.VC2I_NONE:
			arrNext.append(vc2iNext)
	if arrNext.is_empty() or not objLayout.cell_builds(vc2iFirst):
		return null
	arrRow.append(arrNext[intRoll % arrNext.size()])
	var arrFrom: Array[float] = objLayout.site_world(vc2iFirst)
	if intRow > 2:
		# The third is the second's neighbour that carries on straightest.
		var arrMid: Array[float] = objLayout.site_world(arrRow[1])
		var vc2Way: Vector2 = Vector2(arrMid[0] - arrFrom[0], arrMid[1] - arrFrom[1]).normalized()
		var fltBest: float = 0.8
		var vc2iThird: Vector2i = VC2I_NONE
		for vc2iNext: Vector2i in objLayout.voronoi(arrRow[1])[1]:
			if vc2iNext == CityLayout.VC2I_NONE:
				continue
			var arrThird: Array[float] = objLayout.site_world(vc2iNext)
			var fltStraight: float = Vector2(arrThird[0] - arrMid[0], arrThird[1] - arrMid[1]).normalized().dot(vc2Way)
			if fltStraight > fltBest:
				fltBest = fltStraight
				vc2iThird = vc2iNext
		if vc2iThird == VC2I_NONE:
			return null
		arrRow.append(vc2iThird)
	var arrTo: Array[float] = objLayout.site_world(arrRow[arrRow.size() - 1])
	var objSite: Site = Site.new()
	objSite.intKind = Kind.GOLF
	objSite.vc2Half = VC2_GOLF_LONG if intRow > 2 else VC2_GOLF
	objSite.fltX = (arrFrom[0] + arrTo[0]) * 0.5
	objSite.fltZ = (arrFrom[1] + arrTo[1]) * 0.5
	objSite.vc2Along = Vector2(arrTo[0] - arrFrom[0], arrTo[1] - arrFrom[1]).normalized()
	objSite.vc2Front = Vector2(-objSite.vc2Along.y, objSite.vc2Along.x)
	return objSite


## True if the golf course and the ground eased round it stay in its square, and clear of the start.
func _golf_in_square(objSite: Site) -> bool:
	var fltSize: float = square_size(Kind.GOLF)
	# A district may reach this far out of its own square.
	var fltRoom: float = maxf(ARR_FLAT[Kind.GOLF] + ARR_EASE[Kind.GOLF], objLayout.fltCell)
	var vc2Reach: Vector2 = (objSite.vc2Along * objSite.vc2Half.x).abs() + (objSite.vc2Front * objSite.vc2Half.y).abs() + Vector2.ONE * fltRoom
	var vc2At: Vector2 = Vector2(objSite.fltX - float(objSite.vc2iSquare.x) * fltSize, objSite.fltZ - float(objSite.vc2iSquare.y) * fltSize)
	if vc2At.x < vc2Reach.x or vc2At.x > fltSize - vc2Reach.x or vc2At.y < vc2Reach.y or vc2At.y > fltSize - vc2Reach.y:
		return false
	return objSite.outside(objSite.to_local(LandSurvey.VC3_START.x, LandSurvey.VC3_START.z)) > FLT_GOLF_FROM_START


## A golf course keeps off the skyports near it.
func _clear_of_skyports(objSite: Site) -> bool:
	if arrSquare[Kind.SKYPORT] <= 0:
		return true
	var vc2Reach: Vector2 = objSite.vc2Half + Vector2.ONE * FLT_GOLF_FROM_SKYPORT
	for vc2Q: Vector2 in ARR_QUARTERS:
		var vc2At: Vector2 = vc2Reach * vc2Q
		var objPort: Site = site_at(Kind.SKYPORT, objSite.world_x(vc2At), objSite.world_z(vc2At))
		if objPort != null and objSite.outside(objSite.to_local(objPort.fltX, objPort.fltZ)) < FLT_GOLF_FROM_SKYPORT + VC2_SKYPORT.length():
			return false
	return true


## True if the ground is dry out to where it is eased, and near enough level. Sets the level.
func _dry_and_level(objSite: Site) -> bool:
	var vc2Reach: Vector2 = objSite.vc2Half + Vector2.ONE * (ARR_FLAT[objSite.intKind] + ARR_EASE[objSite.intKind])
	var intNs: int = maxi(ceili(vc2Reach.x * 2.0 / 70.0), 2)
	var intNt: int = maxi(ceili(vc2Reach.y * 2.0 / 70.0), 2)
	for intI: int in range(intNs + 1):
		for intJ: int in range(intNt + 1):
			var vc2At: Vector2 = Vector2(float(intI) / float(intNs) * 2.0 - 1.0, float(intJ) / float(intNt) * 2.0 - 1.0) * vc2Reach
			var vc4S: Vector4 = objLayout.objRegion.sample_packed(objSite.world_x(vc2At), objSite.world_z(vc2At))
			if vc4S.x > 0.5:
				return false
			# City all over it (a quick look: the districts themselves are asked later).
			if int(vc4S.y) != CityRegion.Band.CITY and objSite.outside(vc2At) <= 0.0:
				return false
	var fltLow: float = INF
	var fltHigh: float = -INF
	for intI: int in range(13):
		for intJ: int in range(4):
			var vc2At: Vector2 = Vector2(float(intI) / 6.0 - 1.0, float(intJ) / 1.5 - 1.0) * objSite.vc2Half
			var fltY: float = CityGen.natural_height(objSite.world_x(vc2At), objSite.world_z(vc2At))
			fltLow = minf(fltLow, fltY)
			fltHigh = maxf(fltHigh, fltY)
			if fltHigh - fltLow > FLT_RELIEF:
				return false
	objSite.fltLevel = (fltLow + fltHigh) * 0.5
	return true


## No placed road (CityRoadOverride) over it or the road round it: those never end at a site, so one
## would run straight across.
func _clear_of_placed(objSite: Site) -> bool:
	const FLT_STEP: float = 10.0
	var fltClear: float = FLT_ROAD_OUT + (FLT_ROAD_WIDTH + objLayout.resSettings.fltDiagonalWidth) * 0.5 + FLT_STEP
	for arrLeg: Array in objLayout.arrPlacedLegs:
		var vc2A: Vector2 = objSite.to_local(arrLeg[0], arrLeg[1])
		var vc2B: Vector2 = objSite.to_local(arrLeg[2], arrLeg[3])
		if CityGeom.closest_on_segment(Vector2.ZERO, vc2A, vc2B).length() > objSite.vc2Half.length() + fltClear:
			continue
		var intParts: int = maxi(ceili(vc2A.distance_to(vc2B) / FLT_STEP), 1)
		for intK: int in range(intParts + 1):
			if objSite.outside(vc2A.lerp(vc2B, float(intK) / float(intParts))) < fltClear:
				return false
	return true


## Every district the airport touches has city in it and none is corporate core, the runway runs
## over at least four, and the ones just past its ends may be made open, waterfront or industrial.
func _districts(objSite: Site) -> bool:
	if not _claim(objSite):
		return false
	for vc2iCell: Vector2i in objSite.dicCells:
		if objLayout.natural_style(vc2iCell, objLayout.voronoi(vc2iCell)[0]) == CityDistrictStyle.Style.CORE:
			return false
	var dicRunway: Dictionary[Vector2i, bool] = {}
	for intI: int in range(81):
		var vc2At: Vector2 = Vector2((float(intI) / 40.0 - 1.0) * FLT_RUNWAY_HALF, FLT_RUNWAY_T)
		dicRunway[_cell_at(objSite.world_x(vc2At), objSite.world_z(vc2At))] = true
	if dicRunway.size() < 4:
		return false
	for vc2iCell: Vector2i in dicRunway:
		var intWas: int = objLayout.natural_style(vc2iCell, objLayout.voronoi(vc2iCell)[0])
		objSite.dicStyles[vc2iCell] = intWas if intWas == CityDistrictStyle.Style.WATERFRONT else CityDistrictStyle.Style.INDUSTRIAL
	for fltEnd: float in [-1.0, 1.0]:
		# The first district past the end that the airport isn't in.
		var vc2iPast: Vector2i = VC2I_NONE
		var fltPast: float = 30.0
		while fltPast < 700.0:
			var vc2At: Vector2 = Vector2(fltEnd * (objSite.vc2Half.x + fltPast), FLT_RUNWAY_T)
			vc2iPast = _cell_at(objSite.world_x(vc2At), objSite.world_z(vc2At))
			if not objSite.dicCells.has(vc2iPast):
				break
			fltPast += 40.0
		if objSite.dicCells.has(vc2iPast):
			return false
		if not objLayout.cell_builds(vc2iPast):
			# Open water is fine; open country isn't one of the three.
			if objLayout.cell_terrain(vc2iPast) != CityTerrainType.Type.WATER:
				return false
			continue
		match objLayout.natural_style(vc2iPast, objLayout.voronoi(vc2iPast)[0]):
			CityDistrictStyle.Style.CORE:
				return false
			CityDistrictStyle.Style.WATERFRONT, CityDistrictStyle.Style.OPEN, CityDistrictStyle.Style.INDUSTRIAL:
				pass # Already one of them.
			_:
				var bolOpen: bool = CitySettings.rand01([objSite.intSeed, 3, int(fltEnd)]) < 0.4
				objSite.dicStyles[vc2iPast] = CityDistrictStyle.Style.OPEN if bolOpen else CityDistrictStyle.Style.INDUSTRIAL
	return true


## Lists the districts a site and the road round it touch. False if one of them has no city in it.
func _claim(objSite: Site) -> bool:
	var vc2Reach: Vector2 = objSite.vc2Half + Vector2.ONE * (FLT_ROAD_OUT + FLT_ROAD_WIDTH)
	for intI: int in range(19):
		for intJ: int in range(4):
			var vc2At: Vector2 = Vector2(float(intI) / 9.0 - 1.0, float(intJ) / 1.5 - 1.0) * vc2Reach
			objSite.dicCells[_cell_at(objSite.world_x(vc2At), objSite.world_z(vc2At))] = true
	for vc2iCell: Vector2i in objSite.dicCells:
		if not objLayout.cell_builds(vc2iCell):
			return false
	# And the ones it only clips between those spots.
	for vc2iCell: Vector2i in objSite.dicCells.keys():
		for vc2iNext: Vector2i in objLayout.voronoi(vc2iCell)[1]:
			if vc2iNext != CityLayout.VC2I_NONE and not objSite.dicCells.has(vc2iNext) and _touches(objSite, vc2iNext):
				objSite.dicCells[vc2iNext] = true
	for vc2iCell: Vector2i in objSite.dicCells:
		if not objLayout.cell_builds(vc2iCell):
			return false
	return true


## True if the ground it takes, out past the road round it, reaches into a district.
func _touches(objSite: Site, vc2iCell: Vector2i) -> bool:
	var pckOut: PackedVector2Array = objSite.outline(float(vc2iCell.x) * objLayout.fltCell, float(vc2iCell.y) * objLayout.fltCell,
		FLT_ROAD_OUT + FLT_ROAD_WIDTH, FLT_ROAD_CORNER, 10000.0)
	return CityGeom.clip_convex(pckOut, objLayout.voronoi(vc2iCell)[0]).size() >= 3


## No other station under it: their entrances would have no street.
func _clear_of_stations(objSite: Site) -> bool:
	var objSubway: CitySubway = objLayout.objSubway
	var fltReach: float = objSite.vc2Half.length() + 100.0
	var intSpan: int = ceili(fltReach / objSubway.fltSpacing) + 1
	var vc2iMid: Vector2i = Vector2i(floori(objSite.fltX / objSubway.fltSpacing), floori(objSite.fltZ / objSubway.fltSpacing))
	for intDz: int in range(-intSpan, intSpan + 1):
		for intDx: int in range(-intSpan, intSpan + 1):
			# Quick first: finding out where a station is takes long, and most of these can only be far off.
			var bolNear: bool = false
			for arrSpot: Array in objSubway.possible_spots(vc2iMid + Vector2i(intDx, intDz)):
				bolNear = bolNear or objSite.outside(objSite.to_local(arrSpot[0], arrSpot[1])) < FLT_STATION_CLEAR
			if not bolNear:
				continue
			var objStation: CitySubway.Station = objSubway.station(vc2iMid + Vector2i(intDx, intDz))
			if objStation == null or objStation.vc2iId == objSite.vc2iStation:
				continue
			if objSite.outside(objSite.to_local(objStation.fltX, objStation.fltZ)) < FLT_STATION_CLEAR:
				return false
	return true


## No highway, interchange or giant wall over it or on the ground eased round it, and no giant
## wall across the way in.
func _clear_of_routes(objSite: Site) -> bool:
	if not objLayout.has_routes():
		return true
	var fltClear: float = ARR_FLAT[objSite.intKind] + ARR_EASE[objSite.intKind] + FLT_ROUTE_CLEAR
	var bolAirport: bool = objSite.intKind == Kind.AIRPORT
	var fltPast: float = FLT_WALL_CLEAR if bolAirport and objLayout.objWalls.enabled() else fltClear
	var vc2Reach: Vector2 = objSite.vc2Half + Vector2(fltPast, fltClear)
	# Every district out there is asked for the routes that reach it.
	var dicAsk: Dictionary[Vector2i, bool] = {}
	var intNs: int = maxi(ceili(vc2Reach.x * 2.0 / 130.0), 1)
	var intNt: int = maxi(ceili(vc2Reach.y * 2.0 / 130.0), 1)
	for intI: int in range(intNs + 1):
		for intJ: int in range(intNt + 1):
			var vc2At: Vector2 = Vector2(float(intI) / float(intNs) * 2.0 - 1.0, float(intJ) / float(intNt) * 2.0 - 1.0) * vc2Reach
			dicAsk[_cell_at(objSite.world_x(vc2At), objSite.world_z(vc2At))] = true
	for vc2iCell: Vector2i in dicAsk:
		var fltOx: float = float(vc2iCell.x) * objLayout.fltCell
		var fltOz: float = float(vc2iCell.y) * objLayout.fltCell
		var dicNear: Dictionary = objLayout.routes_near(vc2iCell, objLayout.voronoi(vc2iCell)[0], true)
		for arrNear: Array in dicNear["routes"]:
			var objRoute: CityHighways.Route = arrNear[0]
			var vc2Shift: Vector2 = arrNear[1]
			for vc2P: Vector2 in objRoute.pckC:
				var vc2At: Vector2 = objSite.to_local(fltOx + vc2P.x + vc2Shift.x, fltOz + vc2P.y + vc2Shift.y)
				if objSite.outside(vc2At) < fltClear:
					return false
				if bolAirport and objRoute.bolWall and absf(vc2At.x) < objSite.vc2Half.x + FLT_WALL_CLEAR and absf(vc2At.y - FLT_RUNWAY_T) < FLT_APPROACH_HALF * 2.0:
					return false
		for arrNear: Array in dicNear["interchanges"]:
			var objX: CityHighways.Interchange = arrNear[0]
			var vc2Shift: Vector2 = arrNear[1]
			var vc2C: Vector2 = objX.rctBox.get_center() + vc2Shift
			if objSite.outside(objSite.to_local(fltOx + vc2C.x, fltOz + vc2C.y)) < fltClear + objX.rctBox.size.length() * 0.5:
				return false
	return true


## True if dry land goes on from the airport for a good way (so there are roads to it): small
## islands are left out, as nothing here can tell whether a bridge reaches one.
func _on_mainland(objSite: Site) -> bool:
	const FLT_STEP: float = 150.0
	const INT_ENOUGH: int = 1400
	var dicSeen: Dictionary[Vector2i, bool] = {Vector2i.ZERO: true}
	var arrOpen: Array[Vector2i] = [Vector2i.ZERO]
	var intNext: int = 0
	while intNext < arrOpen.size() and arrOpen.size() < INT_ENOUGH:
		var vc2iAt: Vector2i = arrOpen[intNext]
		intNext += 1
		for vc2iStep: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var vc2iTo: Vector2i = vc2iAt + vc2iStep
			if dicSeen.has(vc2iTo):
				continue
			dicSeen[vc2iTo] = true
			if not objLayout.objRegion.is_water(objSite.fltX + float(vc2iTo.x) * FLT_STEP, objSite.fltZ + float(vc2iTo.y) * FLT_STEP):
				arrOpen.append(vc2iTo)
	return arrOpen.size() >= INT_ENOUGH


## A skyport keeps out of an airport's way.
func _clear_of_airport(objSite: Site) -> bool:
	var objAirport: Site = site_at(Kind.AIRPORT, objSite.fltX, objSite.fltZ)
	if objAirport == null:
		return true
	var vc2At: Vector2 = objAirport.to_local(objSite.fltX, objSite.fltZ).abs() - objAirport.vc2Half
	return vc2At.x > FLT_APPROACH + 300.0 or vc2At.y > 600.0


## True if a skyport and the road round it are wholly inside its district.
func _inside_cell(objSite: Site, vc2iCell: Vector2i, pckCell: PackedVector2Array) -> bool:
	var vc2H: Vector2 = objSite.vc2Half + Vector2.ONE * (FLT_ROAD_OUT + FLT_ROAD_WIDTH)
	for vc2Q: Vector2 in ARR_QUARTERS:
		var vc2At: Vector2 = vc2H * vc2Q
		if not CityGeom.contains_convex(pckCell, Vector2(objSite.world_x(vc2At) - float(vc2iCell.x) * objLayout.fltCell,
				objSite.world_z(vc2At) - float(vc2iCell.y) * objLayout.fltCell)):
			return false
	return true


## Puts the airport's buildings and gates along it: the hangars in another district than the
## terminal, the tower and the gates where there is room. False if the hangars don't fit.
func _lay_out(objSite: Site) -> bool:
	var vc2iTerminal: Vector2i = _cell_of(objSite, objSite.fltTerminal)
	var fltHangars: float = INF
	for intI: int in range(46):
		# Nearest the terminal first, one side then the other.
		@warning_ignore("integer_division")
		var fltAway: float = FLT_FORECOURT_HALF + FLT_HANGARS_HALF + 20.0 + float(intI / 2) * 30.0
		var fltAt: float = objSite.fltTerminal + (fltAway if (intI + objSite.intSeed) % 2 == 0 else -fltAway)
		if absf(fltAt) + FLT_HANGARS_HALF > objSite.vc2Half.x - 60.0:
			continue
		var bolOther: bool = true
		for fltOff: float in [-FLT_HANGAR_STEP, 0.0, FLT_HANGAR_STEP]:
			if _cell_of(objSite, fltAt + fltOff) == vc2iTerminal:
				bolOther = false
		if bolOther:
			fltHangars = fltAt
			break
	if fltHangars == INF:
		return false
	for fltOff: float in [-FLT_HANGAR_STEP, 0.0, FLT_HANGAR_STEP]:
		objSite.pckHangars.append(fltHangars + fltOff)
	# The tower anywhere along the front that is free.
	var arrFree: Array[float] = []
	for intI: int in range(-19, 20):
		var fltAt: float = float(intI) * 40.0
		if absf(fltAt - objSite.fltTerminal) > FLT_FORECOURT_HALF + 25.0 and absf(fltAt - fltHangars) > FLT_HANGARS_HALF + 20.0:
			arrFree.append(fltAt)
	if arrFree.is_empty():
		return false
	objSite.fltTower = arrFree[CitySettings.hash_ints([objSite.intSeed, 5]) % arrFree.size()]
	# Gates: behind the hangars, one in the back wall, and one more in the front, far from both.
	objSite.arrGates.append(Vector2(fltHangars, 1.0))
	objSite.arrGates.append(Vector2(lerpf(-500.0, 500.0, CitySettings.rand01([objSite.intSeed, 6])), -1.0))
	var fltThird: float = 0.0
	var fltBest: float = -1.0
	for fltAt: float in arrFree:
		var fltGap: float = minf(absf(fltAt - fltHangars), absf(fltAt - objSite.fltTerminal))
		if fltGap > fltBest and absf(fltAt - objSite.fltTower) > 30.0:
			fltBest = fltGap
			fltThird = fltAt
	if fltBest > 0.0:
		objSite.arrGates.append(Vector2(fltThird, 1.0))
	return true


func _cell_of(objSite: Site, fltAlong: float) -> Vector2i:
	var vc2At: Vector2 = Vector2(fltAlong, FLT_BUILDING_T)
	return _cell_at(objSite.world_x(vc2At), objSite.world_z(vc2At))


## The landing pads of a site: none on a golf course.
static func pads(objSite: Site) -> Array[Pad]:
	var arrOut: Array[Pad] = []
	if objSite.intKind == Kind.SKYPORT:
		for intI: int in range(3):
			arrOut.append(_pad(Vector2((float(intI) - 1.0) * FLT_PORT_STEP, FLT_PORT_T), FLT_PORT_RADIUS, Vector2(0.0, FLT_PORT_RADIUS + 2.5)))
	elif objSite.intKind == Kind.AIRPORT:
		for fltT: float in ARR_TOWER_PADS:
			arrOut.append(_pad(Vector2(objSite.fltTower, fltT), FLT_TOWER_PAD, Vector2(FLT_TOWER_PAD * 0.72, FLT_TOWER_PAD * 0.72 + 2.0)))
	return arrOut


static func _pad(vc2At: Vector2, fltRadius: float, vc2Post: Vector2) -> Pad:
	var objOut: Pad = Pad.new()
	objOut.vc2At = vc2At
	objOut.fltRadius = fltRadius
	objOut.vc2Post = vc2At + vc2Post
	return objOut


# ---------------------------------------------------------------- making room in a district

## Ends the district's streets at the road round each site in it, clears the lots, and keeps the
## buildings round it low. Call after CityHighwayStreets.apply.
func apply(objData: CityCellData) -> void:
	for objSite: Site in near_cell(objData.vc2iCell):
		if objSite.dicCells.has(objData.vc2iCell):
			_fit(objData, objSite)
		if objSite.intKind == Kind.GOLF:
			CityGolf.of(objSite).fit(objData, objSite)
		else:
			_keep_low(objData, objSite)
		objData.arrLowSites.append(objSite)


func _fit(objData: CityCellData, objSite: Site) -> void:
	var objFit: CityHighwayStreets.Fit = CityHighwayStreets.Fit.new()
	objFit.objData = objData
	objFit.objHighways = objLayout.objHighways
	objFit.rctCell = CityHighwayStreets.box(objData.pckPolygon)
	var pckMiddle: PackedVector2Array = objSite.outline(objData.fltOriginX, objData.fltOriginZ, FLT_ROAD_OUT, FLT_ROAD_CORNER, 14.0)
	objFit.arrMiddles.append(pckMiddle)
	objFit.arrSkirts.append(objSite.outline(objData.fltOriginX, objData.fltOriginZ, FLT_ROAD_OUT + CityHighwayStreets.FLT_SKIRT, FLT_ROAD_CORNER, 1000.0))
	objFit.arrClear.append(objSite.outline(objData.fltOriginX, objData.fltOriginZ, FLT_ROAD_OUT + FLT_LOTS_OUT, FLT_ROAD_CORNER, 1000.0))
	var pckLine: PackedVector2Array = pckMiddle.duplicate()
	pckLine.append(pckMiddle[0])
	CityHighwayStreets._frontage(objFit, pckLine, CitySettings.hash_ints([objSite.intSeed, 7]))
	# Only this site's ground while it is fitted: junctions on it go, the highways' own stay.
	var arrOthers: Array[PackedVector2Array] = objData.arrCorridors
	objData.arrCorridors = [objSite.outline(objData.fltOriginX, objData.fltOriginZ, FLT_ROAD_OUT + FLT_ROAD_WIDTH * 0.5, FLT_ROAD_CORNER, 1000.0)]
	CityHighwayStreets._clear_lots(objFit)
	CityHighwayStreets._cut_streets(objFit)
	CityHighwayStreets._junctions(objFit)
	var arrIslands: Array[PackedVector2Array] = []
	for pckIsland: PackedVector2Array in objData.arrIslands:
		if not CityHighwayStreets._hits(pckIsland, objData.arrCorridors):
			arrIslands.append(pckIsland)
	objData.arrIslands = arrIslands
	arrOthers.append_array(objData.arrCorridors)
	objData.arrCorridors = arrOthers


func _keep_low(objData: CityCellData, objSite: Site) -> void:
	for objBlock: CityCellData.Block in objData.arrBlocks:
		for objLot: CityCellData.Lot in objBlock.arrLots:
			if objLot.fltHeight <= 0.0:
				continue
			# The lowest the ceiling is over the lot.
			var fltTop: float = INF
			for vc2P: Vector2 in objLot.pckPolygon:
				fltTop = minf(fltTop, ceiling(objSite, objData.fltOriginX + vc2P.x, objData.fltOriginZ + vc2P.y))
			if objLot.fltHeight <= fltTop:
				continue
			objLot.fltHeight = fltTop
			if objLot.intType == CityCellData.LotType.SKYSCRAPER:
				objLot.intType = CityCellData.LotType.MIDRISE


## Takes away the piers whose cranes would stand up into the way in (call after CityPort.plan).
static func clear_piers(objData: CityCellData) -> void:
	for objSite: Site in objData.arrLowSites:
		if objSite.intKind == Kind.GOLF:
			continue
		var arrKept: Array[CityCellData.Pier] = []
		for objPier: CityCellData.Pier in objData.arrPiers:
			var bolFree: bool = true
			if not objPier.pckCranes.is_empty():
				for vc2P: Vector2 in objPier.pckPolygon:
					if ceiling(objSite, objData.fltOriginX + vc2P.x, objData.fltOriginZ + vc2P.y) < 60.0:
						bolFree = false
			if bolFree:
				arrKept.append(objPier)
		objData.arrPiers = arrKept


## Adds points up to (not including) vc2To so none is further than fltStep from the last.
static func _fill_line(pckOut: PackedVector2Array, vc2To: Vector2, fltStep: float) -> void:
	var vc2From: Vector2 = pckOut[pckOut.size() - 1]
	var intParts: int = ceili(vc2From.distance_to(vc2To) / fltStep)
	for intK: int in range(1, intParts):
		pckOut.append(vc2From.lerp(vc2To, float(intK) / float(intParts)))
