class_name MassivePlan
extends RefCounted
## Finds the massive blimps round a place, on a worker thread. A few of the highways' ways from one interchange to the next have one: it drifts
## along that highway, turns at the end and comes back, for ever, and stops over a container quay near its way if there is one. The same city
## always has the same ones, and where each is follows from the clock.
##
## In a city without highways they follow the ways the highways would have taken.

const FLT_STEP: float = 40.0
## Out and back lie this far apart, metres.
const FLT_ASIDE: float = 150.0
## A quay this near its way is a port it stops at; it leaves the highway this long before and after, metres.
const FLT_PORT: float = 2600.0
const FLT_LEAVE: float = 1900.0
## Straight ahead over the quay for this long to each side.
const FLT_STRAIGHT: float = 420.0
## How round its bends are, steps of FLT_STEP either way.
const INT_ROUND: int = 6
## It gets under way and slows down this gently, metres a second each second.
const FLT_PICK_UP: float = 0.05
## The least it flies over the ground, and how steeply it climbs, metres.
const FLT_LEAST: float = 170.0
const FLT_SLOPE: float = 0.06
## How many waterfront districts are searched for a quay.
const INT_PORTS: int = 5
## How far round it the skyscrapers count, metres.
const FLT_ROUND: float = 1000.0


class Massive:
	extends RefCounted
	var strKey: String = ""
	## Once round, from any moment on.
	var objFlight: AirFlight = null
	## How far round it is when the clock starts, seconds.
	var fltAhead: float = 0.0
	## When it stops over a port and for how long, seconds from the flight's start, and the quay's deck there. INF: it never stops.
	var fltPause: float = INF
	var fltPauseLong: float = 0.0
	var fltQuay: float = 0.0
	var intPaint: int = 0
	## How much of it is there, 0 to 1, when it has only just been found.
	var fltShown: float = 0.0

	## Seconds into its flight at a moment of the clock.
	func time_at(fltClock: float) -> float:
		return fposmod(fltClock + fltAhead, objFlight.seconds())


# ---------------- asked
var resSettings: BlimpSettings
var objLayout: CityLayout
var objWays: CityHighways
var arrSites: Array[CityAirports.Site] = []
var fltAtX: float = 0.0
var fltAtZ: float = 0.0
var fltReach: float = 7000.0
## What there is on each route seen before, by its key: a Massive or null. Shared from one plan to the next.
var dicKnown: Dictionary[String, Massive] = {}
# ---------------- answered
var arrFound: Array[Massive] = []
## There are routes here still to be looked at: only one new one with a chance is done each time, as looking for its port takes a while.
var bolMore: bool = false

var _dicTall: Dictionary[Vector2i, float] = {}


## The highways' ways, or, where a city has none, those it would have had. Main thread.
static func ways(objLayoutIn: CityLayout) -> CityHighways:
	if objLayoutIn.objHighways.enabled():
		return objLayoutIn.objHighways
	var resOwn: CitySettings = objLayoutIn.resSettings.duplicate() as CitySettings
	resOwn.bolHighways = true
	resOwn.bolWalls = false
	return CityHighways.new(objLayoutIn, resOwn, objLayoutIn.objRegion, objLayoutIn.intLayoutSeed, false)


func run() -> void:
	objLayout.objSkyTown.make_ready()
	CityGen.use_task_terrain()
	var arrNew: Array[CityHighways.Route] = []
	for objRoute: CityHighways.Route in objWays.routes_in(fltAtX - fltReach, fltAtZ - fltReach, fltAtX + fltReach, fltAtZ + fltReach, true):
		if not dicKnown.has(objRoute.strKey) and not _has_chance(objRoute):
			dicKnown[objRoute.strKey] = null
		if not dicKnown.has(objRoute.strKey):
			arrNew.append(objRoute)
		elif dicKnown[objRoute.strKey] != null:
			arrFound.append(dicKnown[objRoute.strKey])
	if not arrNew.is_empty():
		# The nearest first.
		arrNew.sort_custom(func(objA: CityHighways.Route, objB: CityHighways.Route) -> bool: return _far_to(objA) < _far_to(objB))
		dicKnown[arrNew[0].strKey] = _on(arrNew[0])
		if dicKnown[arrNew[0].strKey] != null:
			arrFound.append(dicKnown[arrNew[0].strKey])
		bolMore = arrNew.size() > 1
	CityGen.release_task_terrain()


func _seed_of(objRoute: CityHighways.Route) -> int:
	return CitySettings.hash_ints([objRoute.intId, objWays.intSeed, 331])


func _has_chance(objRoute: CityHighways.Route) -> bool:
	return objRoute.fltLength >= 2500.0 and CitySettings.rand01([_seed_of(objRoute), 1]) < maxf(resSettings.fltChance, resSettings.fltChancePort)


## From the place asked for to the nearest of a route's ends and its middle, metres.
func _far_to(objRoute: CityHighways.Route) -> float:
	var fltOut: float = INF
	for fltShare: float in [0.0, 0.5, 1.0]:
		var vc2At: Vector2 = objRoute.point_at(objRoute.fltLength * fltShare)
		fltOut = minf(fltOut, Vector2(float(objRoute.vc2iFrame.x) * objWays.fltCell + vc2At.x - fltAtX, float(objRoute.vc2iFrame.y) * objWays.fltCell + vc2At.y - fltAtZ).length())
	return fltOut


## The massive blimp on a route that has a chance of one, or null.
func _on(objRoute: CityHighways.Route) -> Massive:
	var intSeed: int = _seed_of(objRoute)
	var fltRoll: float = CitySettings.rand01([intSeed, 1])
	var fltFrameX: float = float(objRoute.vc2iFrame.x) * objWays.fltCell
	var fltFrameZ: float = float(objRoute.vc2iFrame.y) * objWays.fltCell
	# The way itself, in even steps.
	var pckMid: PackedVector2Array = PackedVector2Array()
	var intMany: int = ceili(objRoute.fltLength / FLT_STEP)
	for intI: int in range(intMany + 1):
		pckMid.append(objRoute.point_at(objRoute.fltLength * float(intI) / float(intMany)))
	var bolCity: bool = false
	for intI: int in range(0, pckMid.size(), 5):
		if BlimpPlan.is_in_strip(arrSites, fltFrameX + pckMid[intI].x, fltFrameZ + pckMid[intI].y, false):
			return null
		bolCity = bolCity or _tall_at(objWays.objLayout.cell_at(fltFrameX + pckMid[intI].x, fltFrameZ + pckMid[intI].y)) > 0.0
	if not bolCity:
		return null
	var arrPort: Array = _port_by(pckMid, fltFrameX, fltFrameZ, intSeed)
	if fltRoll >= (resSettings.fltChance if arrPort.is_empty() else resSettings.fltChancePort):
		return null
	# Out on one side, round, and back on the other.
	var pckOut: PackedVector2Array = PackedVector2Array()
	var pckBack: PackedVector2Array = PackedVector2Array()
	for intI: int in range(pckMid.size()):
		var vc2Along: Vector2 = (pckMid[mini(intI + 1, pckMid.size() - 1)] - pckMid[maxi(intI - 1, 0)]).normalized()
		var vc2Right: Vector2 = Vector2(-vc2Along.y, vc2Along.x)
		pckOut.append(pckMid[intI] + vc2Right * FLT_ASIDE)
		pckBack.append(pckMid[intI] - vc2Right * FLT_ASIDE)
	pckBack.reverse()
	var objOut: Massive = Massive.new()
	var vc2Stop: Vector2 = Vector2.ZERO
	if not arrPort.is_empty():
		vc2Stop = arrPort[0]
		pckOut = _by_way_of(pckOut, vc2Stop, arrPort[1])
		objOut.fltQuay = arrPort[2]
	var pckRing: PackedVector2Array = pckOut
	pckRing.append_array(_turn(pckOut[-2], pckOut[-1], pckBack[0]))
	pckRing.append_array(pckBack)
	pckRing.append_array(_turn(pckBack[-2], pckBack[-1], pckOut[0]))
	pckRing = _rounded(_even(pckRing), INT_ROUND)
	for intI: int in range(0, pckRing.size(), 4):
		if BlimpPlan.is_in_strip(arrSites, fltFrameX + pckRing[intI].x, fltFrameZ + pckRing[intI].y, false) \
				or objLayout.objSkyTown.is_near(fltFrameX + pckRing[intI].x, fltFrameZ + pckRing[intI].y, SkyTownPlace.FLT_MASSIVE):
			return null
	var intStop: int = -1
	if not arrPort.is_empty():
		var fltBest: float = 130.0
		for intI: int in range(pckRing.size()):
			if pckRing[intI].distance_to(vc2Stop) < fltBest:
				fltBest = pckRing[intI].distance_to(vc2Stop)
				intStop = intI
	objOut.strKey = objRoute.strKey
	objOut.intPaint = [0, 2, 5, 6, 13][intSeed % 5]
	objOut.fltAhead = CitySettings.rand01([intSeed, 2]) * 40000.0
	_fly(objOut, pckRing, intStop, vc2Stop, fltFrameX, fltFrameZ)
	return objOut


# ---------------------------------------------------------------- where the port is

## The container quay by a way: [its middle, which way it lies, its deck's height], or empty.
func _port_by(pckMid: PackedVector2Array, fltFrameX: float, fltFrameZ: float, intSeed: int) -> Array:
	var dicSeen: Dictionary[Vector2i, bool] = {}
	var arrNear: Array[Vector2i] = []
	var intRings: int = ceili(FLT_PORT / objWays.fltCell)
	for intI: int in range(0, pckMid.size(), 10):
		var vc2iMid: Vector2i = Vector2i(floori((fltFrameX + pckMid[intI].x) / objWays.fltCell), floori((fltFrameZ + pckMid[intI].y) / objWays.fltCell))
		for intZ: int in range(-intRings, intRings + 1):
			for intX: int in range(-intRings, intRings + 1):
				var vc2iCell: Vector2i = vc2iMid + Vector2i(intX, intZ)
				if not dicSeen.has(vc2iCell):
					dicSeen[vc2iCell] = true
					arrNear.append(vc2iCell)
	arrNear.sort_custom(func(vc2iA: Vector2i, vc2iB: Vector2i) -> bool:
		return CitySettings.hash_ints([intSeed, vc2iA.x, vc2iA.y]) < CitySettings.hash_ints([intSeed, vc2iB.x, vc2iB.y]))
	var intLooked: int = 0
	for vc2iCell: Vector2i in arrNear:
		if intLooked >= INT_PORTS:
			break
		if not objLayout.cell_builds(vc2iCell) or objLayout.pick_style(vc2iCell, objLayout.voronoi(vc2iCell)[0]) != CityDistrictStyle.Style.WATERFRONT:
			continue
		intLooked += 1
		var objData: CityCellData = objLayout.make_cell(vc2iCell)
		for objPier: CityCellData.Pier in objData.arrPiers:
			if objPier.intKind != CityCellData.PierKind.CRANES:
				continue
			# Over the stacks, which are away from the cranes' side.
			var vc2Side: Vector2 = Vector2(-objPier.vc2Dir.y, objPier.vc2Dir.x)
			var vc2At: Vector2 = objPier.vc2Root + objPier.vc2Dir * objPier.fltLength * 0.5 - vc2Side * objPier.fltCraneSide * objPier.fltWidth * 0.25
			vc2At += Vector2(objData.fltOriginX - fltFrameX, objData.fltOriginZ - fltFrameZ)
			if not BlimpPlan.is_in_strip(arrSites, fltFrameX + vc2At.x, fltFrameZ + vc2At.y, false):
				return [vc2At, objPier.vc2Dir, CityBuildings.Y_DECK]
	return []


## Leaves the way to pass straight over a spot along vc2Lie, and comes back to it.
static func _by_way_of(pckWay: PackedVector2Array, vc2Spot: Vector2, vc2Lie: Vector2) -> PackedVector2Array:
	var intNear: int = 0
	for intI: int in range(pckWay.size()):
		if pckWay[intI].distance_to(vc2Spot) < pckWay[intNear].distance_to(vc2Spot):
			intNear = intI
	var intLeave: int = roundi(FLT_LEAVE / FLT_STEP)
	var intA: int = maxi(intNear - intLeave, 0)
	var intB: int = mini(intNear + intLeave, pckWay.size() - 1)
	var vc2Dir: Vector2 = vc2Lie if vc2Lie.dot(pckWay[intB] - pckWay[intA]) >= 0.0 else -vc2Lie
	var vc2In: Vector2 = vc2Spot - vc2Dir * FLT_STRAIGHT
	var vc2Off: Vector2 = vc2Spot + vc2Dir * FLT_STRAIGHT
	var pckOut: PackedVector2Array = pckWay.slice(0, intA + 1)
	_curve(pckOut, pckWay[intA], (pckWay[mini(intA + 1, pckWay.size() - 1)] - pckWay[maxi(intA - 1, 0)]).normalized(), vc2In, vc2Dir)
	_curve(pckOut, vc2In, vc2Dir, vc2Off, vc2Dir)
	_curve(pckOut, vc2Off, vc2Dir, pckWay[intB], (pckWay[mini(intB + 1, pckWay.size() - 1)] - pckWay[maxi(intB - 1, 0)]).normalized())
	pckOut.append_array(pckWay.slice(intB + 1))
	return pckOut


## Adds the points after vc2A of a bend that begins and ends in these directions.
static func _curve(pckOut: PackedVector2Array, vc2A: Vector2, vc2Ta: Vector2, vc2B: Vector2, vc2Tb: Vector2) -> void:
	var fltHandle: float = vc2A.distance_to(vc2B) * 0.4
	var intMany: int = maxi(ceili(vc2A.distance_to(vc2B) / FLT_STEP), 2)
	for intI: int in range(1, intMany + 1):
		pckOut.append(vc2A.bezier_interpolate(vc2A + vc2Ta * fltHandle, vc2B - vc2Tb * fltHandle, vc2B, float(intI) / float(intMany)))


## Half a circle from vc2A round to vc2B beside it, going on the way it came from vc2Before.
static func _turn(vc2Before: Vector2, vc2A: Vector2, vc2B: Vector2) -> PackedVector2Array:
	var vc2Mid: Vector2 = (vc2A + vc2B) * 0.5
	var vc2Out: Vector2 = (vc2A - vc2Before).normalized() * vc2A.distance_to(vc2B) * 0.5
	var pckOut: PackedVector2Array = PackedVector2Array()
	for intI: int in range(1, 12):
		var fltTurn: float = PI * float(intI) / 12.0
		pckOut.append(vc2Mid + (vc2A - vc2Mid) * cos(fltTurn) + vc2Out * sin(fltTurn))
	return pckOut


## A ring in even steps of about FLT_STEP.
static func _even(pckRing: PackedVector2Array) -> PackedVector2Array:
	var fltLong: float = 0.0
	for intI: int in range(pckRing.size()):
		fltLong += pckRing[intI].distance_to(pckRing[(intI + 1) % pckRing.size()])
	var intMany: int = roundi(fltLong / FLT_STEP)
	var fltEach: float = fltLong / float(intMany)
	var pckOut: PackedVector2Array = PackedVector2Array()
	var fltNext: float = 0.0
	var fltDone: float = 0.0
	for intI: int in range(pckRing.size()):
		var vc2A: Vector2 = pckRing[intI]
		var vc2B: Vector2 = pckRing[(intI + 1) % pckRing.size()]
		var fltPiece: float = vc2A.distance_to(vc2B)
		while fltNext < fltDone + fltPiece and pckOut.size() < intMany:
			pckOut.append(vc2A.lerp(vc2B, (fltNext - fltDone) / fltPiece))
			fltNext += fltEach
		fltDone += fltPiece
	return pckOut


## A ring with its corners rounded off: each point the middle of those this many steps either way, twice.
static func _rounded(pckRing: PackedVector2Array, intReach: int) -> PackedVector2Array:
	var pckIn: PackedVector2Array = pckRing
	for intPass: int in range(2):
		var pckOut: PackedVector2Array = PackedVector2Array()
		for intI: int in range(pckIn.size()):
			var vc2Sum: Vector2 = Vector2.ZERO
			for intK: int in range(-intReach, intReach + 1):
				vc2Sum += pckIn[posmod(intI + intK, pckIn.size())]
			pckOut.append(vc2Sum / float(intReach * 2 + 1))
		pckIn = pckOut
	return pckIn


# ---------------------------------------------------------------- how high and how fast

## How tall a district's skyscrapers are, metres over the street; 0: no city.
func _tall_at(vc2iCell: Vector2i) -> float:
	if not _dicTall.has(vc2iCell):
		var fltTall: float = 0.0
		if objLayout.cell_builds(vc2iCell):
			var resStyle: CityDistrictStyle = objLayout.resSettings.style(objLayout.pick_style(vc2iCell, objLayout.voronoi(vc2iCell)[0]))
			fltTall = resStyle.fltSkyscraperMax if resStyle.fltSkyscraperChance > 0.0 else 60.0
		_dicTall[vc2iCell] = fltTall
	return _dicTall[vc2iCell]


func _high_at(fltX: float, fltZ: float) -> float:
	var vc2iMid: Vector2i = Vector2i(floori(fltX / objWays.fltCell), floori(fltZ / objWays.fltCell))
	var intRings: int = ceili(FLT_ROUND / objWays.fltCell)
	var fltTall: float = 0.0
	var fltGround: float = -INF
	for intZ: int in range(-intRings, intRings + 1):
		for intX: int in range(-intRings, intRings + 1):
			if Vector2(float(intX), float(intZ)).length() * objWays.fltCell <= FLT_ROUND:
				fltTall = maxf(fltTall, _tall_at(vc2iMid + Vector2i(intX, intZ)))
				fltGround = maxf(fltGround, CityGen.ground_height(fltX + float(intX) * objWays.fltCell, fltZ + float(intZ) * objWays.fltCell))
	return maxf(fltGround, 0.0) + maxf(fltTall * resSettings.fltTimesHigh, FLT_LEAST)


func _fly(objOut: Massive, pckRing: PackedVector2Array, intStop: int, vc2Stop: Vector2, fltFrameX: float, fltFrameZ: float) -> void:
	var intMany: int = pckRing.size()
	# Under its cranes there is a little of it below its own origin: none that counts.
	var pckHigh: PackedFloat32Array = PackedFloat32Array()
	pckHigh.resize(intMany)
	for intI: int in range(0, intMany, 5):
		var fltHigh: float = _high_at(fltFrameX + pckRing[intI].x, fltFrameZ + pckRing[intI].y)
		for intK: int in range(intI, mini(intI + 5, intMany)):
			pckHigh[intK] = fltHigh
	for intWay: int in [1, -1]:
		for intI: int in range(intMany * 2):
			var intAt: int = posmod(intI * intWay, intMany)
			pckHigh[intAt] = maxf(pckHigh[intAt], pckHigh[posmod(intAt - intWay, intMany)] - FLT_SLOPE * FLT_STEP)
	var pckTwo: PackedVector2Array = PackedVector2Array()
	for fltHigh: float in pckHigh:
		pckTwo.append(Vector2(fltHigh, 0.0))
	pckTwo = _rounded(pckTwo, 10)
	# From half way round from the port, so it never stops at a seam.
	@warning_ignore("integer_division")
	var intFirst: int = posmod(intStop + intMany / 2, intMany) if intStop >= 0 else 0
	var intStopAt: int = posmod(intStop - intFirst, intMany) if intStop >= 0 else -1
	var objFlight: AirFlight = AirFlight.new()
	objFlight.fltBaseX = fltFrameX + pckRing[intFirst].x
	objFlight.fltBaseZ = fltFrameZ + pckRing[intFirst].y
	var fltTime: float = 0.0
	var fltYaw: float = 0.0
	var fltWas: float = resSettings.fltMassiveSpeed
	for intI: int in range(intMany + 1):
		var intAt: int = posmod(intFirst + intI, intMany)
		var fltFast: float = resSettings.fltMassiveSpeed
		if intStopAt >= 0:
			fltFast = minf(fltFast, sqrt(2.0 * FLT_PICK_UP * absf(float(intI - intStopAt)) * FLT_STEP))
		if intI > 0:
			fltTime += pckRing[intAt].distance_to(pckRing[posmod(intAt - 1, intMany)]) * 2.0 / maxf(fltFast + fltWas, 0.5)
		fltWas = fltFast
		var fltAhead: float = BlimpPlan.yaw_of(pckRing[posmod(intAt + 4, intMany)] - pckRing[posmod(intAt - 4, intMany)])
		fltYaw = fltAhead if intI == 0 else fltYaw + angle_difference(fltYaw, fltAhead)
		var vc2At: Vector2 = pckRing[intAt] - pckRing[intFirst]
		var vc3At: Vector3 = Vector3(vc2At.x, pckTwo[intAt].x, vc2At.y)
		if intI == intStopAt:
			vc3At.x = vc2Stop.x - pckRing[intFirst].x
			vc3At.z = vc2Stop.y - pckRing[intFirst].y
			objOut.fltPause = fltTime
			objOut.fltPauseLong = resSettings.fltPause
			# (Twice at each end, or the curve through these points would sway.)
			for fltSince: float in [0.0, 1.0, resSettings.fltPause - 1.0]:
				objFlight.add(fltTime + fltSince, vc3At, Vector3(0.0, fltYaw, 0.0))
			fltTime += resSettings.fltPause
		objFlight.add(fltTime, vc3At, Vector3(0.0, fltYaw, 0.0))
	objFlight.finish()
	objOut.objFlight = objFlight
