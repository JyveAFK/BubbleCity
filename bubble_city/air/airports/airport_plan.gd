class_name AirportPlan
extends RefCounted
## Plans one move of a plane or a cargo ship on a worker thread (run()): in from far off to its place at the airport, or out from there, or
## for a ship on to another airport or just past high overhead. Fill in what it goes by, run it, and read objMove (null: no way or no
## time for it). Like the everyday craft's flights it is worked out whole, with a start at which it meets nobody and has the runway to itself.
##
## Ways are made in the airport's own places: x along the runway, y (z in 3D) out of its front. A plane at the terminal or in a hangar has its
## nose to the building; it is pushed back out, turns, and rolls round the end of the runway.

enum Kind { PLANE, CARGO_PLANE, SHIP }

## Where their middles are when they stand, across the runway: noses to the terminal, inside the hangar, and a ship on the apron before them.
const FLT_STAND_T: float = 47.0
const FLT_HANGAR_T: float = 107.0
const FLT_SHIP_T: float = 53.0
const FLT_STAND_STEP: float = 34.0
## The line along the front of the apron, and how tight planes turn there and onto the runway.
const FLT_LANE_T: float = 8.0
const FLT_TURN: float = 14.0
const FLT_TURN_RUNWAY: float = 18.0
## The links between runway and taxiway, and the aprons' links to the taxiway from their middle (CityAirportMesh._taxiways).
const ARR_LINKS: Array[float] = [392.5, 785.0]
const ARR_CONNECTORS: Array[Vector2] = [Vector2(-57.0, 57.0), Vector2(-60.1, 60.1)]
const FLT_ON_GROUND: float = 0.07
## They are followed this far out from the middle of the runway, metres.
const FLT_PLANE_FAR: float = 11500.0
const FLT_SHIP_FAR: float = 13000.0
## A ship keeps to the runway's line this far, then may turn to another airport.
const FLT_SHIP_LINE: float = 8500.0
const FLT_PUSH: float = 2.4
const FLT_BRAKE: float = 2.6
const FLT_THRUST: float = 3.2
## Never nearer to each other than this between noses and tails, metres: on the ground, and high up.
const FLT_APART: float = 32.0
const FLT_APART_HIGH: float = 120.0
## Their middles stay this far from the sides of other very big craft (blimps), metres: planes, and ships.
const FLT_GIANTS: float = 25.0
const FLT_GIANTS_SHIP: float = 60.0
## The runway is one's own for this long before and after, seconds. And the longest one waits for it.
const FLT_RUNWAY_FREE: float = 5.0
const FLT_LONGEST: float = 240.0
const FLT_GRAVITY: float = 9.8


## One move, ready to be flown.
class Move:
	extends RefCounted
	var objFlight: AirFlight = AirFlight.new()
	## It has the runway from and to, leaves the ground and touches it, in its own seconds. INF: never.
	var fltRunwayFrom: float = INF
	var fltRunwayTo: float = -INF
	var fltOff: float = INF
	var fltOn: float = INF
	## It is this long to its nose and tail, less a bit, metres; and those each second.
	var fltHalf: float = 11.0
	var pckNose: PackedVector3Array = PackedVector3Array()
	var pckTail: PackedVector3Array = PackedVector3Array()
	var pckLow: PackedByteArray = PackedByteArray()
	## The airports whose runway it uses.
	var arrRunways: Array[CityAirports.Site] = []

	## Off the ground at one of its own seconds.
	func is_up(fltTime: float) -> bool:
		return fltTime > fltOff and fltTime < fltOn if fltOff < INF else fltTime < fltOn

	func finish() -> void:
		objFlight.finish()
		var intCount: int = ceili(objFlight.seconds()) + 1
		for intI: int in range(intCount):
			var trnAt: Transform3D = objFlight.placed(minf(float(intI), objFlight.seconds()))
			pckNose.append(trnAt * Vector3(0.0, 0.0, -fltHalf))
			pckTail.append(trnAt * Vector3(0.0, 0.0, fltHalf))
			pckLow.append(0 if is_up(float(intI)) else 1)


# What it goes by.
var resSettings: AirportSettings
var intKind: Kind = Kind.PLANE
var intSeed: int = 0
## The airport it comes from and goes to, with its place there (AirportPlan.stand_x) or null.
var objFrom: AirportLines = null
var objTo: AirportLines = null
var fltFromX: float = 0.0
var fltToX: float = 0.0
## Neither: past the camera, here in world metres.
var fltPastX: float = 0.0
var fltPastZ: float = 0.0
## The others: [Move, when it started].
var arrOthers: Array[Array] = []
## Copies of the other very big craft in the air, which aren't an airport's.
var arrGiants: Array[AirGiant] = []
var fltNow: float = 0.0
## At the start: it is somewhere on its way already.
var bolUnderWay: bool = false

# What comes out.
var objMove: Move = null
var fltStart: float = 0.0

var _objDice: RandomNumberGenerator = RandomNumberGenerator.new()
## The way so far: places from the flight's base (y: height), the fastest it may be there, and how hard it may brake and push up to there.
var _pckWay: PackedVector3Array = PackedVector3Array()
var _pckMost: PackedFloat32Array = PackedFloat32Array()
var _pckGain: PackedFloat32Array = PackedFloat32Array()
var _fltYaw: float = 0.0
var _bolYaw: bool = false


## Where a place is along the runway: which of the five stands, or which of the two outer hangars, or the ship's.
static func stand_x(objSite: CityAirports.Site, intOf: Kind, intPlace: int) -> float:
	match intOf:
		Kind.PLANE:
			return objSite.fltTerminal + (float(intPlace) - 2.0) * FLT_STAND_STEP
		Kind.CARGO_PLANE:
			return objSite.pckHangars[0 if intPlace == 0 else 2]
	return objSite.pckHangars[1]


static func stand_t(intOf: Kind) -> float:
	return FLT_STAND_T if intOf == Kind.PLANE else FLT_HANGAR_T if intOf == Kind.CARGO_PLANE else FLT_SHIP_T


## How a craft stands at its place, from the airport's middle at height 0.
static func standing(objLines: AirportLines, intOf: Kind, fltX: float) -> Transform3D:
	var objSite: CityAirports.Site = objLines.objSite
	var vc2Way: Vector2 = objSite.vc2Along * objLines.fltWay if intOf == Kind.SHIP else objSite.vc2Front
	return Transform3D(Basis(Vector3.UP, _turned(vc2Way)), _out(objSite, Vector2(fltX, stand_t(intOf)), FLT_ON_GROUND))


static func _turned(vc2Way: Vector2) -> float:
	return atan2(-vc2Way.x, -vc2Way.y)


## An airport's own place as metres from its middle, at a height over its ground.
static func _out(objSite: CityAirports.Site, vc2At: Vector2, fltOver: float) -> Vector3:
	return Vector3(objSite.vc2Along.x * vc2At.x + objSite.vc2Front.x * vc2At.y, objSite.fltLevel + fltOver, objSite.vc2Along.y * vc2At.x + objSite.vc2Front.y * vc2At.y)


## On a worker thread.
func run() -> void:
	_objDice.seed = intSeed
	var objTry: Move = Move.new()
	objTry.fltHalf = 30.0 if intKind == Kind.SHIP else 11.0
	var bolDone: bool = false
	if intKind == Kind.SHIP:
		bolDone = _ship(objTry) if objFrom != null or objTo != null else _past(objTry)
	else:
		bolDone = _plane_in(objTry) if objTo != null else _plane_out(objTry)
	if not bolDone:
		return
	objTry.finish()
	var fltWait: float = 0.0
	while fltWait <= FLT_LONGEST:
		var fltFrom: float = fltNow + fltWait
		if bolUnderWay:
			fltFrom = fltNow - _objDice.randf_range(0.1, 0.85) * minf(objTry.objFlight.seconds(), objTry.fltOn)
		if _meets_nobody(objTry, fltFrom):
			objMove = objTry
			fltStart = fltFrom
			return
		fltWait += 5.0


func _meets_nobody(objTry: Move, fltFrom: float) -> bool:
	for arrOther: Array in arrOthers:
		var objOther: Move = arrOther[0]
		var fltShift: float = fltFrom - float(arrOther[1]) # From our seconds to theirs.
		for objSite: CityAirports.Site in objTry.arrRunways:
			if objOther.arrRunways.has(objSite) and objTry.fltRunwayFrom + fltShift < objOther.fltRunwayTo + FLT_RUNWAY_FREE \
					and objTry.fltRunwayTo + fltShift > objOther.fltRunwayFrom - FLT_RUNWAY_FREE:
				return false
		var vc3Base: Vector3 = Vector3(objOther.objFlight.fltBaseX - objTry.objFlight.fltBaseX, 0.0, objOther.objFlight.fltBaseZ - objTry.objFlight.fltBaseZ)
		var intShift: int = roundi(fltShift)
		var intI: int = maxi(0, -intShift)
		var intEnd: int = mini(objTry.pckNose.size(), objOther.pckNose.size() - intShift)
		while intI < intEnd:
			var intTheirs: int = intI + intShift
			var fltNeed: float = FLT_APART if objTry.pckLow[intI] == 1 or objOther.pckLow[intTheirs] == 1 else FLT_APART_HIGH
			var vc3Nose: Vector3 = objOther.pckNose[intTheirs] + vc3Base
			var vc3Tail: Vector3 = objOther.pckTail[intTheirs] + vc3Base
			var fltFar: float = minf(minf(vc3Nose.distance_to(objTry.pckNose[intI]), vc3Nose.distance_to(objTry.pckTail[intI])),
				minf(vc3Tail.distance_to(objTry.pckNose[intI]), vc3Tail.distance_to(objTry.pckTail[intI])))
			if fltFar < fltNeed:
				return false
			# Far apart, no need to look every second: together they do under 230 m a second.
			intI += maxi(1, floori((fltFar - FLT_APART_HIGH) / 230.0))
	for objGiant: AirGiant in arrGiants:
		if objGiant.is_hit_by(objTry.objFlight, fltFrom, FLT_GIANTS_SHIP if intKind == Kind.SHIP else FLT_GIANTS):
			return false
	return true


# ---------------------------------------------------------------- planes

func _plane_in(objTry: Move) -> bool:
	var objSite: CityAirports.Site = objTo.objSite
	var fltT: float = CityAirports.FLT_RUNWAY_T
	var fltWay: float = objTo.fltWay
	var pckGround: PackedVector2Array = _best_ground(objTo, fltToX, false)
	if pckGround.is_empty():
		return false
	_base(objTry, objSite)
	objTry.arrRunways.append(objSite)
	var fltTouch: float = -AirportLines.FLT_TOUCH * fltWay
	var pckHigh: PackedFloat32Array = PackedFloat32Array()
	var pckOn: PackedFloat32Array = _steps(FLT_PLANE_FAR - AirportLines.FLT_TOUCH)
	for fltOn: float in pckOn:
		pckHigh.append(AirportLines.climbed(fltOn, objTo.fltPlaneIn, AirportLines.FLT_EASE_IN))
	pckHigh = _levelled(pckHigh, resSettings.fltPlaneHigh)
	for intI: int in range(pckOn.size() - 1, 0, -1):
		_point(_out(objSite, Vector2(fltTouch - fltWay * pckOn[intI], fltT), FLT_ON_GROUND + pckHigh[intI]),
			minf(resSettings.fltPlaneSpeed, sqrt(resSettings.fltLandSpeed ** 2 + 1.2 * pckOn[intI])), 0.7)
	var intTouch: int = _pckWay.size()
	var fltRolled: float = 0.0
	while fltRolled < absf(pckGround[0].x - fltTouch) - 6.0:
		_point(_out(objSite, Vector2(fltTouch + fltWay * fltRolled, fltT), FLT_ON_GROUND), resSettings.fltLandSpeed, FLT_BRAKE)
		fltRolled += 12.0
	var intOff: int = _roll(objSite, pckGround, fltT)
	var pckTimes: PackedFloat32Array = _fly(objTry, 0.0, resSettings.fltPlaneSpeed, 0.0, false, intTouch)
	objTry.fltOff = INF
	objTry.fltOn = pckTimes[intTouch]
	objTry.fltRunwayFrom = objTry.fltOn - 12.0
	objTry.fltRunwayTo = pckTimes[mini(intOff, pckTimes.size() - 1)]
	return true


func _plane_out(objTry: Move) -> bool:
	var objSite: CityAirports.Site = objFrom.objSite
	var fltT: float = CityAirports.FLT_RUNWAY_T
	var fltWay: float = objFrom.fltWay
	var pckGround: PackedVector2Array = _best_ground(objFrom, fltFromX, true)
	if pckGround.is_empty():
		return false
	_base(objTry, objSite)
	objTry.arrRunways.append(objSite)
	# Backwards out of its place and round, until it faces the way it will go.
	var pckPush: PackedVector2Array = _cornered(PackedVector2Array([Vector2(fltFromX, stand_t(intKind)), Vector2(fltFromX, FLT_LANE_T), pckGround[0]]), [FLT_TURN], 2.0)
	for vc2P: Vector2 in pckPush:
		_point(_out(objSite, vc2P, FLT_ON_GROUND), FLT_PUSH, 0.35)
	_pckMost[0] = 0.0
	var pckTimes: PackedFloat32Array = _fly(objTry, 0.0, 0.0, 0.0, true, 0)
	var fltThen: float = pckTimes[-1] + 5.0
	objTry.objFlight.fltDown = pckTimes[-1] # Until then it goes backwards.
	objTry.objFlight.add(fltThen - 2.5, objTry.objFlight.pckAt[-1], objTry.objFlight.pckTurn[-1])
	# To the runway, along it and up.
	_pckWay.clear()
	_pckMost.clear()
	_pckGain.clear()
	var intOn: int = _roll(objSite, pckGround, fltT)
	var fltLine: float = pckGround[-1].x
	var fltRun: float = resSettings.fltLandSpeed ** 2 / (2.0 * FLT_THRUST) + 40.0
	var fltRolled: float = 12.0
	while fltRolled < fltRun:
		_point(_out(objSite, Vector2(fltLine + fltWay * fltRolled, fltT), FLT_ON_GROUND), INF, FLT_THRUST)
		fltRolled += 12.0
	var intUp: int = _pckWay.size()
	var fltLift: float = fltLine + fltWay * fltRun
	var pckOn: PackedFloat32Array = _steps(FLT_PLANE_FAR - fltWay * fltLift)
	var pckHigh: PackedFloat32Array = PackedFloat32Array()
	for fltOn: float in pckOn:
		pckHigh.append(AirportLines.climbed(fltOn, objFrom.fltPlaneOut, AirportLines.FLT_EASE_OUT))
	pckHigh = _levelled(pckHigh, resSettings.fltPlaneHigh)
	# High over the towers it turns to where it is going.
	var fltBend: float = _objDice.randf_range(0.25, 1.1) * (1.0 if _objDice.randf() < 0.5 else -1.0)
	var fltTurned: float = 0.0
	var vc2At: Vector2 = Vector2(fltLift, fltT)
	for intI: int in range(pckOn.size()):
		if intI > 0:
			var fltStep: float = pckOn[intI] - pckOn[intI - 1]
			if pckHigh[intI] > 620.0 and pckOn[intI] > 3500.0 and absf(fltTurned) < absf(fltBend):
				# Into and out of the bend gently.
				var fltIn: float = clampf(minf(absf(fltTurned), absf(fltBend) - absf(fltTurned)) / 0.12, 0.15, 1.0)
				fltTurned += signf(fltBend) * fltIn * fltStep / 2600.0
			vc2At += Vector2(fltWay, 0.0).rotated(fltTurned) * fltStep
		_point(_out(objSite, vc2At, FLT_ON_GROUND + pckHigh[intI]), resSettings.fltPlaneSpeed * 1.1, 1.3 if intI > 0 else FLT_THRUST)
	pckTimes = _fly(objTry, fltThen, 0.0, INF, false, intUp, false)
	objTry.fltOff = pckTimes[intUp]
	objTry.fltRunwayFrom = pckTimes[intOn]
	objTry.fltRunwayTo = objTry.fltOff + 14.0
	return true


## The corners of the way on the ground between a place and the runway, the shortest there is: over which of the apron's two links, and which of
## the runway's. In the order it is driven. bolOut: from beside its place, else from the runway.
func _best_ground(objLines: AirportLines, fltX: float, bolOut: bool) -> PackedVector2Array:
	var objSite: CityAirports.Site = objLines.objSite
	var fltT: float = CityAirports.FLT_RUNWAY_T
	var fltTaxi: float = CityAirportMesh.FLT_TAXI_T
	var pckBest: PackedVector2Array = PackedVector2Array()
	var fltBest: float = INF
	var fltMid: float = objSite.fltTerminal if intKind == Kind.PLANE else objSite.pckHangars[1]
	for fltConnector: float in [fltMid + ARR_CONNECTORS[intKind].x, fltMid + ARR_CONNECTORS[intKind].y]:
		if absf(fltConnector - fltX) < FLT_TURN * 2.0 + 6.0 + (FLT_TURN if bolOut else 0.0):
			continue
		for fltFar: float in ARR_LINKS:
			var fltLink: float = fltFar * objLines.fltWay * (-1.0 if bolOut else 1.0)
			if absf(fltLink - fltConnector) < FLT_TURN * 2.0 + 6.0:
				continue
			var fltLong: float = absf(fltLink - fltConnector) + absf(fltConnector - fltX) + (absf(fltFar) if not bolOut else -absf(fltFar))
			if fltLong < fltBest:
				fltBest = fltLong
				pckBest = PackedVector2Array([Vector2(fltLink, fltT), Vector2(fltLink, fltTaxi), Vector2(fltConnector, fltTaxi), Vector2(fltConnector, FLT_LANE_T)])
				if bolOut:
					pckBest.reverse()
					# Pushed back past its place, so it can roll forward to the link.
					pckBest.insert(0, Vector2(fltX - signf(fltConnector - fltX) * (FLT_TURN + 5.0), FLT_LANE_T))
					pckBest[-1] = Vector2(fltLink, fltT)
					pckBest.append(Vector2(fltLink + objLines.fltWay * (FLT_TURN_RUNWAY + 10.0), fltT))
				else:
					pckBest.insert(0, Vector2(fltLink - objLines.fltWay * (FLT_TURN_RUNWAY + 10.0), fltT))
					pckBest.append(Vector2(fltX, FLT_LANE_T))
					pckBest.append(Vector2(fltX, stand_t(intKind)))
	return pckBest


## Along the ground round those corners. Returns the point at which it comes onto the runway, or is off it.
func _roll(objSite: CityAirports.Site, pckGround: PackedVector2Array, fltRunway: float) -> int:
	var arrTurns: Array[float] = []
	for intI: int in range(1, pckGround.size() - 1):
		arrTurns.append(FLT_TURN_RUNWAY if pckGround[intI].y == fltRunway else FLT_TURN)
	var intEdge: int = -1
	var bolWasOn: bool = pckGround[0].y == fltRunway
	for vc2P: Vector2 in _cornered(pckGround, arrTurns, 3.0):
		var bolOn: bool = vc2P.y < fltRunway + CityAirportMesh.FLT_RUNWAY_WIDTH * 0.5 + 14.0
		if bolOn != bolWasOn and intEdge < 0:
			intEdge = _pckWay.size()
		_point(_out(objSite, vc2P, FLT_ON_GROUND), resSettings.fltTaxiSpeed if vc2P.y < CityAirportMesh.FLT_TAXI_T + 8.0 else resSettings.fltTaxiSpeed * 0.55,
			FLT_BRAKE if bolOn else 0.8)
	return maxi(intEdge, 0)


# ---------------------------------------------------------------- cargo ships

func _ship(objTry: Move) -> bool:
	var objBase: AirportLines = objFrom if objFrom != null else objTo
	_base(objTry, objBase.objSite)
	objTry.arrRunways = []
	var fltHigh: float = _objDice.randf_range(resSettings.vc2ShipHigh.x, resSettings.vc2ShipHigh.y)
	var intDown: int = -1
	var intLeft: int = -1
	var intNear: int = -1
	var fltUp: float = 0.0
	if objFrom != null:
		var pckOut: PackedVector3Array = _ship_line(objFrom, fltFromX, 1.0, fltHigh, FLT_SHIP_FAR if objTo == null else FLT_SHIP_LINE)
		fltUp = _lift(objTry, pckOut[0] - Vector3(0.0, AirportLines.FLT_HOVER, 0.0), pckOut[0], _turned(objFrom.objSite.vc2Along * objFrom.fltWay), 0.0)
		for vc3P: Vector3 in pckOut:
			_point(vc3P, resSettings.fltShipSpeed, resSettings.fltShipGain)
			if intLeft < 0 and vc3P.distance_to(pckOut[0]) > 1500.0:
				intLeft = _pckWay.size() - 1
	if objTo != null:
		var pckIn: PackedVector3Array = _ship_line(objTo, fltToX, -1.0, fltHigh, FLT_SHIP_FAR if objFrom == null else FLT_SHIP_LINE)
		var vc3Base: Vector3 = Vector3(objTo.objSite.fltX - objTry.objFlight.fltBaseX, 0.0, objTo.objSite.fltZ - objTry.objFlight.fltBaseZ)
		pckIn.reverse()
		if objFrom != null and not _join(pckIn[0] + vc3Base, (pckIn[1] - pckIn[0]).normalized()):
			return false
		for vc3P: Vector3 in pckIn:
			_point(vc3P + vc3Base, resSettings.fltShipSpeed, resSettings.fltShipGain)
			if intNear < 0 and vc3P.distance_to(pckIn[-1]) < 1500.0:
				intNear = _pckWay.size() - 1
		intDown = _pckWay.size() - 1
	var pckTimes: PackedFloat32Array = _fly(objTry, fltUp, 0.0 if objFrom != null else resSettings.fltShipSpeed, 0.0 if objTo != null else INF, false, 0, objFrom == null)
	objTry.fltOff = 0.0 if objFrom != null else INF
	if objTo != null:
		objTry.objFlight.fltDown = pckTimes[intDown]
		var vc3End: Vector3 = objTry.objFlight.pckAt[-1]
		objTry.fltOn = _lift(objTry, vc3End, vc3End - Vector3(0.0, AirportLines.FLT_HOVER, 0.0), objTry.objFlight.pckTurn[-1].y, pckTimes[intDown])
	# Low over the runway's end it keeps the planes away. Between two airports that is only looked at where it comes down.
	if objTo != null:
		objTry.arrRunways.append(objTo.objSite)
		objTry.fltRunwayFrom = pckTimes[intNear]
		objTry.fltRunwayTo = objTry.fltOn
	elif objFrom != null:
		objTry.arrRunways.append(objFrom.objSite)
		objTry.fltRunwayFrom = 0.0
		objTry.fltRunwayTo = pckTimes[intLeft]
	return true


## A ship's line from over its place at the airport out past one end of the runway (fltSide 1: the way planes take off, -1: the way they come).
func _ship_line(objLines: AirportLines, fltX: float, fltSide: float, fltHigh: float, fltTo: float) -> PackedVector3Array:
	var fltWay: float = objLines.fltWay * fltSide
	var pckOn: PackedFloat32Array = _steps(fltTo - fltX * fltWay, 25.0)
	var pckHigh: PackedFloat32Array = PackedFloat32Array()
	for fltOn: float in pckOn:
		pckHigh.append(AirportLines.climbed(fltOn, objLines.fltShipOut if fltSide > 0.0 else objLines.fltShipIn, AirportLines.FLT_EASE_SHIP))
	pckHigh = _levelled(pckHigh, fltHigh - AirportLines.FLT_HOVER)
	var pckOut: PackedVector3Array = PackedVector3Array()
	for intI: int in range(pckOn.size()):
		var fltPast: float = fltX * fltWay + pckOn[intI] - objLines.objSite.vc2Half.x
		var fltT: float = lerpf(FLT_SHIP_T, CityAirports.FLT_RUNWAY_T, smoothstep(100.0, AirportLines.FLT_SHIPS_TO - 100.0, fltPast))
		pckOut.append(_out(objLines.objSite, Vector2(fltX + fltWay * pckOn[intI], fltT), FLT_ON_GROUND + AirportLines.FLT_HOVER + pckHigh[intI]))
	return pckOut


## From where the way has got to over to a spot and direction, in one wide curve. False if that would be too tight for a ship.
func _join(vc3To: Vector3, vc3Way: Vector3) -> bool:
	var vc3A: Vector3 = _pckWay[-1]
	var vc3From: Vector3 = (vc3A - _pckWay[-2]).normalized()
	var fltReach: float = maxf(vc3A.distance_to(vc3To) * 0.45, 2500.0)
	var pckCurve: PackedVector3Array = PackedVector3Array()
	for intI: int in range(0, 121):
		pckCurve.append(vc3A.bezier_interpolate(vc3A + vc3From * fltReach, vc3To - vc3Way * fltReach, vc3To, float(intI) / 120.0))
	for intI: int in range(1, 120):
		var vc3In: Vector3 = pckCurve[intI] - pckCurve[intI - 1]
		var vc3Out: Vector3 = pckCurve[intI + 1] - pckCurve[intI]
		if vc3In.angle_to(vc3Out) / maxf(vc3In.length(), 1.0) > 1.0 / 900.0:
			return false
	for intI: int in range(1, 120):
		_point(pckCurve[intI], resSettings.fltShipSpeed, resSettings.fltShipGain)
	return true


## Straight up or down, slowly. Returns when it is done.
func _lift(objTry: Move, vc3From: Vector3, vc3To: Vector3, fltTurned: float, fltFrom: float) -> float:
	const FLT_TAKES: float = 32.0
	for intI: int in range(0 if fltFrom <= 0.0 else 1, 33):
		var fltShare: float = float(intI) / 32.0
		if fltShare < 1.0 or fltFrom > 0.0:
			objTry.objFlight.add(fltFrom + fltShare * FLT_TAKES, vc3From.lerp(vc3To, smoothstep(0.0, 1.0, fltShare)), Vector3(0.0, fltTurned, 0.0))
	_fltYaw = fltTurned
	_bolYaw = true
	return fltFrom + FLT_TAKES


## High past the camera, from out of sight to out of sight.
func _past(objTry: Move) -> bool:
	var vc2Way: Vector2 = Vector2.from_angle(_objDice.randf() * TAU)
	var fltAside: float = _objDice.randf_range(-2600.0, 2600.0)
	objTry.objFlight.fltBaseX = fltPastX
	objTry.objFlight.fltBaseZ = fltPastZ
	var fltHigh: float = _objDice.randf_range(resSettings.vc2ShipHigh.x, resSettings.vc2ShipHigh.y) + 60.0
	var pckHigh: PackedFloat32Array = PackedFloat32Array()
	var pckAt: PackedVector2Array = PackedVector2Array()
	var intSteps: int = 60
	CityGen.use_task_terrain()
	for intI: int in range(intSteps + 1):
		var fltOn: float = (float(intI) / float(intSteps) * 2.0 - 1.0) * FLT_SHIP_FAR
		var vc2At: Vector2 = vc2Way * fltOn + vc2Way.orthogonal() * fltAside
		pckAt.append(vc2At)
		pckHigh.append(fltHigh + maxf(CityGen.natural_height(fltPastX + vc2At.x, fltPastZ + vc2At.y) - 30.0, 0.0))
	CityGen.release_task_terrain()
	# Well over the mountains before it gets to them.
	var pckNeed: PackedFloat32Array = pckHigh.duplicate()
	for intI: int in range(pckHigh.size()):
		for intK: int in range(maxi(intI - 5, 0), mini(intI + 6, pckHigh.size())):
			pckHigh[intI] = maxf(pckHigh[intI], pckNeed[intK])
	pckHigh = AirPlan._evened(pckHigh, 5)
	for intI: int in range(pckAt.size()):
		_point(Vector3(pckAt[intI].x, pckHigh[intI], pckAt[intI].y), resSettings.fltShipSpeed, resSettings.fltShipGain)
	_fly(objTry, 0.0, resSettings.fltShipSpeed, INF, false, 0)
	return true


# ---------------------------------------------------------------- putting it together

func _base(objTry: Move, objSite: CityAirports.Site) -> void:
	objTry.objFlight.fltBaseX = objSite.fltX
	objTry.objFlight.fltBaseZ = objSite.fltZ


func _point(vc3At: Vector3, fltMost: float, fltGain: float) -> void:
	_pckWay.append(vc3At)
	_pckMost.append(fltMost)
	_pckGain.append(fltGain)


## Metres on along a line in the air: close together at first, then further apart.
static func _steps(fltTo: float, fltFirst: float = 10.0) -> PackedFloat32Array:
	var pckOut: PackedFloat32Array = PackedFloat32Array([0.0])
	var fltStep: float = fltFirst
	while pckOut[-1] < fltTo:
		pckOut.append(pckOut[-1] + fltStep)
		if pckOut[-1] > 150.0:
			fltStep = minf(fltStep * 1.1, 80.0)
	return pckOut


## No higher than fltMost, and gently up to there.
static func _levelled(pckHigh: PackedFloat32Array, fltMost: float) -> PackedFloat32Array:
	const FLT_ROUND: float = 60.0
	var pckOut: PackedFloat32Array = PackedFloat32Array()
	for fltHigh: float in pckHigh:
		var fltNear: float = clampf((fltHigh - fltMost + FLT_ROUND) / (2.0 * FLT_ROUND), 0.0, 1.0)
		pckOut.append(minf(fltHigh, fltMost) if fltNear <= 0.0 or fltNear >= 1.0 else fltHigh - fltNear * fltNear * FLT_ROUND)
	return pckOut


## A line round corners, each with an arc of its own radius, and a point about every fltStep metres.
static func _cornered(pckCorners: PackedVector2Array, arrTurns: Array[float], fltStep: float) -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array([pckCorners[0]])
	for intI: int in range(1, pckCorners.size()):
		var vc2To: Vector2 = pckCorners[intI]
		var pckArc: PackedVector2Array = PackedVector2Array()
		if intI < pckCorners.size() - 1:
			# Square corners only, so an arc starts its radius before the corner.
			var vc2In: Vector2 = (vc2To - pckCorners[intI - 1]).normalized()
			var vc2Out: Vector2 = (pckCorners[intI + 1] - vc2To).normalized()
			var fltR: float = arrTurns[intI - 1]
			if absf(vc2In.dot(vc2Out)) < 0.5:
				var intParts: int = maxi(ceili(fltR * PI * 0.5 / fltStep), 4)
				for intK: int in range(intParts + 1):
					var fltA: float = PI * 0.5 * float(intK) / float(intParts)
					pckArc.append(vc2To - vc2In * fltR * (1.0 - sin(fltA)) + vc2Out * fltR * (1.0 - cos(fltA)))
				vc2To = pckArc[0]
		var vc2From: Vector2 = pckOut[-1]
		var intSteps: int = maxi(ceili(vc2From.distance_to(vc2To) / fltStep), 1)
		for intK: int in range(1, intSteps + 1):
			pckOut.append(vc2From.lerp(vc2To, float(intK) / float(intSteps)))
		for intK: int in range(1, pckArc.size()):
			pckOut.append(pckArc[intK])
	return pckOut


## Flies the way made so far, from a moment on: as fast as it may be everywhere, no quicker than it gathers speed and brakes, leaning in bends and
## nose up or down in the air. fltSpeedTo: its speed at the end (INF: whatever). bolBack: backwards. Up to or from intGround a plane rolls, and stays
## level: before it if it takes off (bolIn false), after it if it lands. Returns the moment of each point.
func _fly(objTry: Move, fltFrom: float, fltSpeedFrom: float, fltSpeedTo: float, bolBack: bool, intGround: int, bolIn: bool = true) -> PackedFloat32Array:
	var intCount: int = _pckWay.size()
	var bolShip: bool = intKind == Kind.SHIP
	var pckLong: PackedFloat32Array = PackedFloat32Array([0.0])
	var pckYaw: PackedFloat32Array = PackedFloat32Array()
	for intI: int in range(intCount):
		if intI > 0:
			pckLong.append(maxf(_pckWay[intI].distance_to(_pckWay[intI - 1]), 0.05))
		var vc3Way: Vector3 = _pckWay[mini(intI + 1, intCount - 1)] - _pckWay[maxi(intI - 1, 0)]
		var fltYaw: float = _turned(Vector2(vc3Way.x, vc3Way.z) * (-1.0 if bolBack else 1.0))
		if _bolYaw:
			fltYaw = _fltYaw + angle_difference(_fltYaw, fltYaw)
		_fltYaw = fltYaw
		_bolYaw = true
		pckYaw.append(fltYaw)
	var pckSpeed: PackedFloat32Array = PackedFloat32Array()
	for intI: int in range(intCount):
		var intA: int = maxi(intI - 1, 0)
		var intB: int = mini(intI + 1, intCount - 1)
		var fltCurve: float = absf(pckYaw[intB] - pckYaw[intA]) / (pckLong[intI] + pckLong[intB] + 0.001)
		pckSpeed.append(minf(_pckMost[intI], sqrt((1.6 if not bolShip else 5.0) / maxf(fltCurve, 0.0001)) if not bolBack else FLT_PUSH))
	pckSpeed[0] = minf(pckSpeed[0], fltSpeedFrom)
	pckSpeed[-1] = minf(pckSpeed[-1], fltSpeedTo)
	for intI: int in range(1, intCount):
		pckSpeed[intI] = minf(pckSpeed[intI], sqrt(pckSpeed[intI - 1] ** 2 + 2.0 * _pckGain[intI] * pckLong[intI]))
	for intI: int in range(intCount - 2, -1, -1):
		pckSpeed[intI] = minf(pckSpeed[intI], sqrt(pckSpeed[intI + 1] ** 2 + 2.0 * _pckGain[intI + 1] * pckLong[intI + 1]))
	var pckTimes: PackedFloat32Array = PackedFloat32Array([fltFrom])
	for intI: int in range(1, intCount):
		pckTimes.append(pckTimes[intI - 1] + 2.0 * pckLong[intI] / maxf(pckSpeed[intI] + pckSpeed[intI - 1], 0.6))
	var pckLean: PackedFloat32Array = PackedFloat32Array()
	var pckTip: PackedFloat32Array = PackedFloat32Array()
	for intI: int in range(intCount):
		var intA: int = maxi(intI - 1, 0)
		var intB: int = mini(intI + 1, intCount - 1)
		var bolRolls: bool = bolBack or (not bolShip and (intI >= intGround if bolIn else intI < intGround - 3))
		if bolRolls:
			pckLean.append(0.0)
			pckTip.append(0.0)
			continue
		var fltRate: float = (pckYaw[intB] - pckYaw[intA]) / maxf(pckTimes[intB] - pckTimes[intA], 0.05)
		pckLean.append(clampf(atan(pckSpeed[intI] * fltRate / FLT_GRAVITY) * (1.0 if not bolShip else 0.5), -0.6, 0.6))
		var fltSlope: float = (_pckWay[intB].y - _pckWay[intA].y) / maxf(pckLong[intI] + pckLong[intB], 0.1)
		# A plane comes in with its nose a little up, and lifts it to leave the ground.
		pckTip.append(atan(fltSlope) * (0.35 if bolShip else 0.6) + (0.0 if bolShip else 0.075))
	pckLean = AirPlan._evened(pckLean, 4)
	pckTip = AirPlan._evened(pckTip, 4)
	for intI: int in range(intCount):
		if intI == 0 and not objTry.objFlight.pckTimes.is_empty() and objTry.objFlight.pckTimes[-1] >= pckTimes[0] - 0.01:
			continue
		objTry.objFlight.add(pckTimes[intI], _pckWay[intI], Vector3(pckTip[intI], pckYaw[intI], pckLean[intI]))
	return pckTimes
