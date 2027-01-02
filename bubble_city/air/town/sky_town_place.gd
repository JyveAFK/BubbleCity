class_name SkyTownPlace
extends RefCounted
## Where the neighbourhood in the sky is (SkyTown): a fixed place high over the roofs, a few hundred metres from the skyport nearest to the start, and the
## shuttle's way up to it from a stand on that skyport's tarmac. Pure data, found once for each city from its seed alone.
##
## How it is found: spots round the skyport are sorted by how near they are to the start, with the highways' ways taken into account, as the
## massive blimps follow those. The first one wins that is off the runways' lines and that the shuttle can reach without touching a building.
## It lays out the districts it looks at, so the first to ask waits for a second or so: on a worker thread. Later ones have it at once.
## A city without a skyport in reach has no neighbourhood.

## Squares with a skyport (CityAirports) looked at: this many each way from the start's.
const INT_SQUARES: int = 1
## The spots tried: this far from the skyport, metres, and in this many directions.
const ARR_FAR: Array[float] = [560.0, 720.0, 900.0]
const INT_WAYS: int = 16
## Its deck is this far over the highest roof within this far of its middle, and never lower than this over the ground, metres.
const FLT_OVER: float = 62.0
const FLT_ROUND: float = 380.0
const FLT_LEAST: float = 230.0
## A highway's way nearer than this puts a spot back, by this many metres at most.
const FLT_WAY_NEAR: float = 620.0
const FLT_WAY_WORSE: float = 1500.0
## Massive blimps' ways keep this far from its middle, metres (MassivePlan).
const FLT_MASSIVE: float = 340.0
## Runways' lines reach this far (BlimpPlan.is_in_strip).
const FLT_STRIPS: float = BlimpPlan.FLT_STRIP_LONG
## The middle of the free tarmac at a skyport, and how far from there towards the town a shuttle stands, in the site's metres.
const VC2_TARMAC: Vector2 = Vector2(44.0, 28.0)
const FLT_TARMAC: float = 7.5
## The stand's deck over the tarmac, metres.
const FLT_STAND: float = 1.2
## From the town's middle to the end of the pier where the shuttle docks, metres.
const FLT_PIER: float = 66.0
## The shuttles keep this far to the right of the straight line half way, and as much room round them, metres.
const FLT_ASIDE: float = 15.0
const FLT_ROOM: float = 14.0
const FLT_ROOM_UNDER: float = 10.0
## The way up is steep first and level at the end: 1 - (1 - share)^this. The gentlest that clears the buildings.
const ARR_STEEP: Array[float] = [2.6, 3.6, 5.0]
const INT_POINTS: int = 90
const FLT_SPEED: float = 16.0
const FLT_PUSH: float = 1.6
const FLT_STAY: float = 39.0

var objLayout: CityLayout
## From a shuttle's middle to the end of its ramp, metres (SkyTown sets it before anybody asks).
var fltReach: float = 11.5
## Call the search off.
var bolStop: bool = false
## How long the search took, for the tests.
var intTook: int = 0

# ---------------- the answer, after make_ready()
var bolFound: bool = false
## Its middle, world metres (64-bit), the height of its deck, and the way its pier points, which is towards the skyport.
var fltX: float = 0.0
var fltZ: float = 0.0
var fltDeck: float = 0.0
var vc2Front: Vector2 = Vector2.UP
var objSite: CityAirports.Site = null
## The middle of a shuttle at the stand, world metres, and the height of its deck there.
var vc2Stand: Vector2 = Vector2.ZERO
var fltStand: float = 0.0
## Stop 0 is the skyport, 1 the town.
var objLine: TransitLine = null

var _objMutex: Mutex = Mutex.new()
var _bolDone: bool = false
## District -> what stands in it: [middle, how far it reaches, its top], world metres.
var _dicTall: Dictionary[Vector2i, Array] = {}


func _init(objLayoutIn: CityLayout) -> void:
	objLayout = objLayoutIn


## Finds it, the first time. Later ones have nothing to do, and one that asks meanwhile waits. On a worker thread.
func make_ready() -> void:
	_objMutex.lock()
	if not _bolDone:
		var intStart: int = Time.get_ticks_msec()
		_find()
		_dicTall.clear()
		intTook = Time.get_ticks_msec() - intStart
		_bolDone = true
	_objMutex.unlock()


## Whether a world position is nearer to its middle than this, seen from above. Only after make_ready().
func is_near(fltAtX: float, fltAtZ: float, fltFar: float) -> bool:
	return bolFound and Vector2(fltAtX - fltX, fltAtZ - fltZ).length() < fltFar


# ---------------------------------------------------------------- the search

func _find() -> void:
	for objTry: CityAirports.Site in _skyports():
		var arrSpots: Array[Array] = _spots(objTry)
		for arrSpot: Array in arrSpots:
			if bolStop:
				return
			if _take(objTry, arrSpot[1], arrSpot[2]):
				return


## The skyports round the start, the nearest first.
func _skyports() -> Array[CityAirports.Site]:
	var arrOut: Array[CityAirports.Site] = []
	var objAirports: CityAirports = objLayout.objAirports
	if objAirports.arrSquare[CityAirports.Kind.SKYPORT] <= 0:
		return arrOut
	var vc2iMid: Vector2i = objAirports.square_at(CityAirports.Kind.SKYPORT, LandSurvey.VC3_START.x, LandSurvey.VC3_START.z)
	for intZ: int in range(-INT_SQUARES, INT_SQUARES + 1):
		for intX: int in range(-INT_SQUARES, INT_SQUARES + 1):
			if bolStop:
				return arrOut
			var objOne: CityAirports.Site = objAirports.site(CityAirports.Kind.SKYPORT, vc2iMid + Vector2i(intX, intZ))
			if objOne != null:
				arrOut.append(objOne)
	arrOut.sort_custom(func(objA: CityAirports.Site, objB: CityAirports.Site) -> bool: return _from_start(objA.fltX, objA.fltZ) < _from_start(objB.fltX, objB.fltZ))
	return arrOut


static func _from_start(fltAtX: float, fltAtZ: float) -> float:
	return Vector2(fltAtX - LandSurvey.VC3_START.x, fltAtZ - LandSurvey.VC3_START.z).length()


## The spots round a skyport that are off the runways' lines, the best first: [how bad, x, z].
func _spots(objFrom: CityAirports.Site) -> Array[Array]:
	var arrRunways: Array[CityAirports.Site] = _airports(objFrom)
	var arrWays: Array[PackedVector2Array] = _ways(objFrom)
	var arrOut: Array[Array] = []
	for fltFar: float in ARR_FAR:
		for intWay: int in range(INT_WAYS):
			var vc2Off: Vector2 = Vector2.from_angle(TAU * float(intWay) / float(INT_WAYS)) * fltFar
			var fltAtX: float = objFrom.fltX + vc2Off.x
			var fltAtZ: float = objFrom.fltZ + vc2Off.y
			if BlimpPlan.is_in_strip(arrRunways, fltAtX, fltAtZ, false):
				continue
			var fltNearest: float = FLT_WAY_NEAR
			for pckWay: PackedVector2Array in arrWays:
				for vc2P: Vector2 in pckWay:
					fltNearest = minf(fltNearest, vc2P.distance_to(vc2Off))
			arrOut.append([_from_start(fltAtX, fltAtZ) + (1.0 - fltNearest / FLT_WAY_NEAR) * FLT_WAY_WORSE, fltAtX, fltAtZ])
	arrOut.sort_custom(func(arrA: Array, arrB: Array) -> bool: return arrA[0] < arrB[0])
	return arrOut


## The airports whose runway's line can come near.
func _airports(objFrom: CityAirports.Site) -> Array[CityAirports.Site]:
	var arrOut: Array[CityAirports.Site] = []
	var objAirports: CityAirports = objLayout.objAirports
	if objAirports.arrSquare[CityAirports.Kind.AIRPORT] <= 0:
		return arrOut
	var vc2iFrom: Vector2i = objAirports.square_at(CityAirports.Kind.AIRPORT, objFrom.fltX - FLT_STRIPS, objFrom.fltZ - FLT_STRIPS)
	var vc2iTo: Vector2i = objAirports.square_at(CityAirports.Kind.AIRPORT, objFrom.fltX + FLT_STRIPS, objFrom.fltZ + FLT_STRIPS)
	for intZ: int in range(vc2iFrom.y, vc2iTo.y + 1):
		for intX: int in range(vc2iFrom.x, vc2iTo.x + 1):
			if bolStop:
				return arrOut
			var objOne: CityAirports.Site = objAirports.site(CityAirports.Kind.AIRPORT, Vector2i(intX, intZ))
			if objOne != null:
				arrOut.append(objOne)
	return arrOut


## The highways' ways near a skyport, from its middle, in steps.
func _ways(objFrom: CityAirports.Site) -> Array[PackedVector2Array]:
	var arrOut: Array[PackedVector2Array] = []
	var objWays: CityHighways = objLayout.objHighways
	if not objWays.enabled():
		return arrOut
	var fltFar: float = ARR_FAR[-1] + FLT_WAY_NEAR
	for objRoute: CityHighways.Route in objWays.routes_in(objFrom.fltX - fltFar, objFrom.fltZ - fltFar, objFrom.fltX + fltFar, objFrom.fltZ + fltFar, true):
		var vc2Frame: Vector2 = Vector2(float(objRoute.vc2iFrame.x) * objWays.fltCell - objFrom.fltX, float(objRoute.vc2iFrame.y) * objWays.fltCell - objFrom.fltZ)
		var pckWay: PackedVector2Array = PackedVector2Array()
		var fltAlong: float = 0.0
		while fltAlong < objRoute.fltLength:
			pckWay.append(objRoute.point_at(fltAlong) + vc2Frame)
			fltAlong += 60.0
		arrOut.append(pckWay)
	return arrOut


## What stands in the districts round a spot, as far out as this: [middle, how far it reaches, its top].
func _tall_round(fltAtX: float, fltAtZ: float, fltFar: float) -> Array[Array]:
	var arrOut: Array[Array] = []
	var intRings: int = ceili(fltFar / objLayout.fltCell) + 1
	var vc2iMid: Vector2i = Vector2i(floori(fltAtX / objLayout.fltCell), floori(fltAtZ / objLayout.fltCell))
	for intZ: int in range(-intRings, intRings + 1):
		for intX: int in range(-intRings, intRings + 1):
			var vc2iCell: Vector2i = vc2iMid + Vector2i(intX, intZ)
			var arrMid: Array[float] = objLayout.site_world(vc2iCell)
			if Vector2(arrMid[0] - fltAtX, arrMid[1] - fltAtZ).length() > fltFar + objLayout.fltCell * 0.8 or not objLayout.cell_builds(vc2iCell):
				continue
			for arrOne: Array in _tall_in(vc2iCell):
				if (arrOne[0] as Vector2).distance_to(Vector2(fltAtX, fltAtZ)) < fltFar + float(arrOne[1]):
					arrOut.append(arrOne)
	return arrOut


func _tall_in(vc2iCell: Vector2i) -> Array:
	if not _dicTall.has(vc2iCell):
		var arrHere: Array = []
		CityGen.use_task_terrain()
		var objData: CityCellData = objLayout.make_cell(vc2iCell, false)
		var vc2Cell: Vector2 = Vector2(objData.fltOriginX, objData.fltOriginZ)
		for objBlock: CityCellData.Block in objData.arrBlocks:
			for objLot: CityCellData.Lot in objBlock.arrLots:
				if objLot.fltHeight <= 0.0 or objLot.pckPolygon.size() < 3:
					continue
				var vc2Mid: Vector2 = CityGeom.centroid(objLot.pckPolygon)
				var fltWide: float = 0.0
				for vc2P: Vector2 in objLot.pckPolygon:
					fltWide = maxf(fltWide, vc2P.distance_to(vc2Mid))
				vc2Mid += vc2Cell
				arrHere.append([vc2Mid, fltWide, CityGen.ground_height(vc2Mid.x, vc2Mid.y) + objLot.fltHeight])
		CityGen.release_task_terrain()
		_dicTall[vc2iCell] = arrHere
	return _dicTall[vc2iCell]


## The town at a spot, if the shuttle can get there from the skyport. True if so, with all of the answer filled in.
func _take(objFrom: CityAirports.Site, fltAtX: float, fltAtZ: float) -> bool:
	var fltHigh: float = maxf(CityGen.ground_height(fltAtX, fltAtZ), objFrom.fltLevel) + FLT_LEAST
	for arrOne: Array in _tall_round(fltAtX, fltAtZ, FLT_ROUND):
		fltHigh = maxf(fltHigh, float(arrOne[2]) + FLT_OVER)
	var vc2Tarmac: Vector2 = Vector2(objFrom.world_x(VC2_TARMAC), objFrom.world_z(VC2_TARMAC))
	var vc2Town: Vector2 = Vector2(fltAtX, fltAtZ)
	var vc2Way: Vector2 = (vc2Town - vc2Tarmac).normalized()
	var vc2From: Vector2 = vc2Tarmac + vc2Way * FLT_TARMAC
	var vc2To: Vector2 = vc2Town - vc2Way * (FLT_PIER + fltReach)
	var fltFrom: float = objFrom.fltLevel + FLT_STAND
	var arrNear: Array[Array] = _tall_round((vc2From.x + vc2To.x) * 0.5, (vc2From.y + vc2To.y) * 0.5, vc2From.distance_to(vc2To) * 0.5 + 40.0)
	for fltSteep: float in ARR_STEEP:
		var objTry: TransitLine = TransitLine.new()
		objTry.strName = "sky shuttle"
		objTry.arrStops = [objFrom.strName, "the sky town"]
		objTry.intCraft = 2
		objTry.fltSpeed = FLT_SPEED
		objTry.fltPush = FLT_PUSH
		objTry.fltStay = FLT_STAY
		for bolUp: bool in [true, false]:
			var pckWay: PackedVector2Array = PackedVector2Array()
			var pckHigh: PackedFloat32Array = PackedFloat32Array()
			for intI: int in range(INT_POINTS + 1):
				var fltShare: float = float(intI) / float(INT_POINTS)
				if not bolUp:
					fltShare = 1.0 - fltShare
				var vc2Right: Vector2 = Vector2(-vc2Way.y, vc2Way.x) * (1.0 if bolUp else -1.0)
				pckWay.append(vc2From.lerp(vc2To, fltShare) + vc2Right * FLT_ASIDE * sin(PI * fltShare) ** 2)
				pckHigh.append(lerpf(fltFrom, fltHigh, 1.0 - (1.0 - fltShare) ** fltSteep))
			objTry.add_leg(pckWay, pckHigh)
		if objTry.arrLegs.any(func(objLeg: TransitLine.Leg) -> bool: return _touches(objLeg, arrNear)):
			continue
		bolFound = true
		fltX = fltAtX
		fltZ = fltAtZ
		fltDeck = fltHigh
		vc2Front = -vc2Way
		objSite = objFrom
		vc2Stand = vc2From
		fltStand = fltFrom
		objLine = objTry
		return true
	return false


static func _touches(objLeg: TransitLine.Leg, arrTall: Array[Array]) -> bool:
	for intI: int in range(objLeg.pckPoints.size()):
		for arrOne: Array in arrTall:
			if objLeg.pckHigh[intI] - FLT_ROOM_UNDER < float(arrOne[2]) and objLeg.pckPoints[intI].distance_to(arrOne[0]) < float(arrOne[1]) + FLT_ROOM:
				return true
	return false
