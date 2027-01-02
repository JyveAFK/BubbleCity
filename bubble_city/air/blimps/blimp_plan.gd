class_name BlimpPlan
extends RefCounted
## Works out a cargo blimp's next flight on a worker thread, as an AirFlight: over the roofs in a wide bow from where it is to a docking spire,
## an airport's mast or the edge of the map. At a mast it first stops behind it, sinks to its height, and then creeps forward until its nose
## is held; it leaves the same way, backwards. Fill in the fields, call run(), and read objFlight, fltStart and objTo.

## How far behind its docked place it goes up and down, metres.
const FLT_STAND_OFF: float = 46.0
## A docked blimp's nose is held a little under the top of the mast.
const FLT_LOW: float = BlimpModels.FLT_NOSE_HIGH
## How steeply it climbs under way, and how fast it creeps in and out and turns on the spot, metres and radians a second.
const FLT_SLOPE: float = 0.2
const FLT_CREEP: float = 1.6
const FLT_TURN: float = 0.055
const FLT_STEP: float = 20.0
const INT_HEADINGS: int = 24
const INT_TRIES: int = 14
## The shortest way it takes, and how far from the edge of the map it comes in and leaves, metres.
const FLT_SHORT: float = 500.0
const FLT_EDGE: float = 70.0
## The strip along each runway's line that belongs to the ships and planes: half its width, and how far past the airport's middle it goes.
const FLT_STRIP: float = 200.0
const FLT_STRIP_LONG: float = 8800.0
## Beside the runway, where the masts are, a blimp comes in from the side away from it.
const FLT_BESIDE: float = -125.0

## Where there is a free mast at the neighbourhood in the sky, this share of those that could go to any go there.
const FLT_HIGH_SHARE: float = 0.5

# ---------------- asked
var resSettings: BlimpSettings
var objMap: SkyMap
var arrDocks: Array[DockingSpires.Dock] = []
var arrSites: Array[CityAirports.Site] = []
var arrGiants: Array[AirGiant] = []
var intSeed: int = 0
## When it starts (AirTraffic.fltClock). bolUnderWay: some time before that, to fill the sky at once.
var fltNow: float = 0.0
var bolUnderWay: bool = false
## Where it is now: docked here, facing fltFacing, or else at the end of objBefore; or neither, for a new one.
var objFrom: DockingSpires.Dock = null
var fltFacing: float = 0.0
var objBefore: AirFlight = null
## For a new one: begins docked.
var bolDocked: bool = false
# ---------------- answered
var objFlight: AirFlight = null
var fltStart: float = 0.0
var objTo: DockingSpires.Dock = null

var _objDice: RandomNumberGenerator = RandomNumberGenerator.new()
## The flight being made, and where it goes to; null: the edge.
var _objMaking: AirFlight = null
var _objAim: DockingSpires.Dock = null
var _fltTime: float = 0.0
var _vc3At: Vector3 = Vector3.ZERO
var _fltYaw: float = 0.0


func run() -> void:
	_objDice.seed = intSeed
	if bolDocked:
		_begin_docked()
		return
	var fltBest: float = INF
	var intFound: int = 0
	for intTry: int in range(INT_TRIES):
		var objTry: AirFlight = _try(intTry)
		if objTry == null:
			continue
		var fltFrom: float = fltNow - (_objDice.randf_range(0.1, 0.75) * objTry.seconds() if bolUnderWay else 0.0)
		if _meets(objTry, fltFrom):
			continue
		# The lower it can stay, the better it is seen.
		var fltHigh: float = 0.0
		if _objAim == null or not _objAim.bolHigh:
			for vc3P: Vector3 in objTry.pckAt:
				fltHigh = maxf(fltHigh, vc3P.y)
		if fltHigh < fltBest:
			fltBest = fltHigh
			objFlight = objTry
			fltStart = fltFrom
			objTo = _objAim
		intFound += 1
		if intFound >= 3:
			return


## Stands at a free mast that has room.
func _begin_docked() -> void:
	var arrOrder: Array[DockingSpires.Dock] = []
	for intI: int in range(arrDocks.size()):
		arrOrder.append(arrDocks[(intI + intSeed) % arrDocks.size()])
	if _objDice.randf() < FLT_HIGH_SHARE:
		arrOrder = _high(arrOrder) + arrOrder
	for objDock: DockingSpires.Dock in arrOrder:
		var fltYaw: float = heading_at(objDock)
		if is_nan(fltYaw):
			continue
		var objStill: AirFlight = still(objDock, fltYaw, _objDice.randf_range(resSettings.vc2Docked.x * 0.2, resSettings.vc2Docked.y))
		if not _meets(objStill, fltNow):
			objFlight = objStill
			fltStart = fltNow
			objTo = objDock
			return


## Standing at a mast for a time.
static func still(objDock: DockingSpires.Dock, fltYaw: float, fltLong: float) -> AirFlight:
	var objOut: AirFlight = AirFlight.new()
	objOut.fltBaseX = objDock.fltX
	objOut.fltBaseZ = objDock.fltZ
	for fltTime: float in [0.0, fltLong]:
		objOut.add(fltTime, _docked(Vector2.ZERO, objDock, fltYaw), Vector3(0.0, fltYaw, 0.0))
	objOut.finish()
	return objOut


## At the end of a flight with nowhere to go on to yet: it slows down and waits there.
static func waiting(objEnded: AirFlight, fltLong: float) -> AirFlight:
	var objOut: AirFlight = AirFlight.new()
	objOut.fltBaseX = objEnded.fltBaseX
	objOut.fltBaseZ = objEnded.fltBaseZ
	var vc3Turn: Vector3 = objEnded.pckTurn[-1]
	var vc2Fast: Vector2 = way(vc3Turn.y) * objEnded.fltEndSpeed
	const FLT_STOPS: float = 9.0
	for intI: int in range(7):
		var fltTime: float = FLT_STOPS * float(intI) / 6.0
		var vc2On: Vector2 = vc2Fast * (fltTime - fltTime * fltTime / FLT_STOPS * 0.5)
		objOut.add(fltTime, objEnded.pckAt[-1] + Vector3(vc2On.x, 0.0, vc2On.y), vc3Turn * Vector3(0.0, 1.0, 0.0))
	for fltTime: float in [FLT_STOPS + 1.0, FLT_STOPS + maxf(fltLong, 2.0)]:
		objOut.add(fltTime, objOut.pckAt[-1], objOut.pckTurn[-1])
	objOut.finish()
	return objOut


## The way a craft that faces fltYaw goes, seen from above.
static func way(fltYaw: float) -> Vector2:
	return Vector2(-sin(fltYaw), -cos(fltYaw))


static func yaw_of(vc2Way: Vector2) -> float:
	return atan2(-vc2Way.x, -vc2Way.y)


static func _high(arrOf: Array[DockingSpires.Dock]) -> Array[DockingSpires.Dock]:
	return arrOf.filter(func(objDock: DockingSpires.Dock) -> bool: return objDock.bolHigh)


static func _docked(vc2Mast: Vector2, objDock: DockingSpires.Dock, fltYaw: float) -> Vector3:
	var vc2At: Vector2 = vc2Mast - way(fltYaw) * (BlimpModels.FLT_NOSE + DockingSpires.FLT_COUPLING)
	return Vector3(vc2At.x, objDock.fltY - FLT_LOW, vc2At.y)


func _spot_of(objDock: DockingSpires.Dock) -> Vector2:
	return objMap.spot(objDock.fltX, objDock.fltZ)


## A way to face at a mast with room for all of it, and for it to come in; NAN if there is none.
func heading_at(objDock: DockingSpires.Dock) -> float:
	var intFirst: int = _objDice.randi() % INT_HEADINGS
	if objDock.bolHigh:
		return yaw_of(objDock.vc2Along)
	if objDock.bolAirport:
		for intI: int in range(2):
			var fltAlong: float = yaw_of(objDock.vc2Along * (1.0 if (intFirst + intI) % 2 == 0 else -1.0))
			if _has_room(objDock, fltAlong):
				return fltAlong
		return NAN
	for intI: int in range(INT_HEADINGS):
		var fltYaw: float = TAU * float((intFirst + intI) % INT_HEADINGS) / float(INT_HEADINGS)
		if _has_room(objDock, fltYaw):
			return fltYaw
	return NAN


func _has_room(objDock: DockingSpires.Dock, fltYaw: float) -> bool:
	var vc2Mast: Vector2 = _spot_of(objDock)
	var vc2Back: Vector2 = -way(fltYaw)
	var vc2Side: Vector2 = Vector2(-vc2Back.y, vc2Back.x)
	var fltFar: float = 20.0
	while fltFar <= BlimpModels.FLT_NOSE * 2.0 + FLT_STAND_OFF + 8.0:
		for fltAside: float in [-12.0, 0.0, 12.0]:
			if objMap.top(vc2Mast + vc2Back * fltFar + vc2Side * fltAside) > objDock.fltY - FLT_LOW + 0.9:
				return false
		fltFar += 7.0
	return true


# ---------------------------------------------------------------- one try

func _try(intTry: int) -> AirFlight:
	_objAim = null
	_objMaking = AirFlight.new()
	_objMaking.fltBaseX = objMap.base_x()
	_objMaking.fltBaseZ = objMap.base_z()
	_fltTime = 0.0
	# Where the way over the roofs begins.
	var vc2From: Vector2
	var vc2Tangent: Vector2 = Vector2.ZERO
	var fltHave: float = NAN
	if objFrom != null:
		_vc3At = _docked(_spot_of(objFrom), objFrom, fltFacing)
		_fltYaw = fltFacing
		vc2From = Vector2(_vc3At.x, _vc3At.z) - way(fltFacing) * FLT_STAND_OFF
		fltHave = _vc3At.y
	elif objBefore != null:
		_vc3At = objBefore.pckAt[-1] + Vector3(objBefore.fltBaseX - objMap.base_x(), 0.0, objBefore.fltBaseZ - objMap.base_z())
		_fltYaw = objBefore.pckTurn[-1].y
		vc2From = Vector2(_vc3At.x, _vc3At.z)
		if objBefore.fltEndSpeed > 0.0:
			vc2Tangent = way(_fltYaw)
		fltHave = _vc3At.y
	else:
		vc2From = _edge(objMap.middle(), _objDice.randf() * TAU)
	if not _is_known(vc2From):
		return null
	# And where it ends.
	var vc2To: Vector2
	var fltDockYaw: float = NAN
	var arrFree: Array[DockingSpires.Dock] = arrDocks.filter(func(objDock: DockingSpires.Dock) -> bool:
		return objDock != objFrom and _spot_of(objDock).distance_to(vc2From) > FLT_SHORT)
	if not arrFree.is_empty() and intTry < INT_TRIES - 5 and _objDice.randf() < resSettings.fltDocks:
		var arrHigh: Array[DockingSpires.Dock] = _high(arrFree)
		if not arrHigh.is_empty() and _objDice.randf() < FLT_HIGH_SHARE:
			arrFree = arrHigh
		_objAim = arrFree[_objDice.randi() % arrFree.size()]
		fltDockYaw = heading_at(_objAim)
		if is_nan(fltDockYaw):
			return null
		var vc3In: Vector3 = _docked(_spot_of(_objAim), _objAim, fltDockYaw)
		vc2To = Vector2(vc3In.x, vc3In.z) - way(fltDockYaw) * FLT_STAND_OFF
	else:
		var fltWay: float = _objDice.randf() * TAU
		if vc2Tangent != Vector2.ZERO:
			fltWay = vc2Tangent.angle() + _objDice.randf_range(-0.9, 0.9)
		elif objFrom == null and objBefore == null:
			fltWay = (objMap.middle() - vc2From).angle() + _objDice.randf_range(-0.55, 0.55)
		vc2To = _edge(vc2From, fltWay)
	var fltFar: float = vc2From.distance_to(vc2To)
	if fltFar < FLT_SHORT or not _is_known(vc2To):
		return null
	if vc2Tangent != Vector2.ZERO and vc2Tangent.dot((vc2To - vc2From) / fltFar) < 0.15:
		return null
	var pckWay: PackedVector2Array = _bow(vc2From, vc2To, vc2Tangent)
	for vc2P: Vector2 in pckWay:
		if is_in_strip(arrSites, objMap.base_x() + vc2P.x, objMap.base_z() + vc2P.y, true):
			return null
	var pckHigh: PackedFloat32Array = _heights(pckWay, fltHave if objBefore != null or (objFrom != null and objFrom.bolHigh) else NAN,
		_objAim.fltY - FLT_LOW if _objAim != null and _objAim.bolHigh else NAN)
	if pckHigh.is_empty():
		return null
	# Now fly it.
	var fltAhead: float = yaw_of(pckWay[1] - pckWay[0])
	var fltFast: float = 0.0
	if objFrom != null:
		_objMaking.add(0.0, _vc3At, Vector3(0.0, _fltYaw, 0.0))
		_leg(Vector3(vc2From.x, _vc3At.y, vc2From.y), _fltYaw, FLT_CREEP)
		_leg(Vector3(vc2From.x, maxf(pckHigh[0], _vc3At.y), vc2From.y), _fltYaw, resSettings.fltCargoClimb)
		_leg(_vc3At, fltAhead, resSettings.fltCargoClimb)
	elif objBefore != null:
		_objMaking.add(0.0, _vc3At, Vector3(0.0, _fltYaw, 0.0))
		fltFast = objBefore.fltEndSpeed
		if fltFast <= 0.0:
			_leg(_vc3At, fltAhead, 1.0)
		if pckHigh[0] > _vc3At.y + 2.0:
			# Something new stands in the way: up first.
			_leg(Vector3(vc2From.x, pckHigh[0], vc2From.y), fltAhead, resSettings.fltCargoClimb)
			fltFast = 0.0
	else:
		_vc3At = Vector3(vc2From.x, pckHigh[0], vc2From.y)
		_fltYaw = fltAhead
		_objMaking.add(0.0, _vc3At, Vector3(0.0, _fltYaw, 0.0))
		fltFast = resSettings.fltCargoSpeed
	_cruise(pckWay, pckHigh, fltFast, 0.0 if _objAim != null else resSettings.fltCargoSpeed)
	if _objAim != null:
		var vc3Dock: Vector3 = _docked(_spot_of(_objAim), _objAim, fltDockYaw)
		_leg(_vc3At, fltDockYaw, 1.0)
		_leg(Vector3(_vc3At.x, vc3Dock.y, _vc3At.z), fltDockYaw, resSettings.fltCargoClimb)
		_leg(vc3Dock, fltDockYaw, FLT_CREEP)
	_objMaking.fltEndSpeed = 0.0 if _objAim != null else resSettings.fltCargoSpeed
	_objMaking.finish()
	return _objMaking


func _is_known(vc2At: Vector2) -> bool:
	return objMap.wide(vc2At) < INF


## The furthest that is known of the map from a spot in a direction, a little way in.
func _edge(vc2From: Vector2, fltWay: float) -> Vector2:
	var vc2Way: Vector2 = Vector2.from_angle(fltWay)
	var fltFar: float = 0.0
	while _is_known(vc2From + vc2Way * (fltFar + 40.0)):
		fltFar += 40.0
	return vc2From + vc2Way * maxf(fltFar - FLT_EDGE, 0.0)


## A wide bow between two spots, in even steps. vc2Tangent: the way it is going already.
func _bow(vc2From: Vector2, vc2To: Vector2, vc2Tangent: Vector2) -> PackedVector2Array:
	var vc2Along: Vector2 = vc2To - vc2From
	var vc2Aside: Vector2 = Vector2(-vc2Along.y, vc2Along.x) * _objDice.randf_range(-0.22, 0.22)
	var vc2C1: Vector2 = vc2From + vc2Along * 0.33 + vc2Aside if vc2Tangent == Vector2.ZERO else vc2From + vc2Tangent * vc2Along.length() * 0.36
	var vc2C2: Vector2 = vc2From + vc2Along * 0.67 + vc2Aside
	var pckOut: PackedVector2Array = PackedVector2Array([vc2From])
	var fltLeft: float = FLT_STEP
	var vc2Was: Vector2 = vc2From
	for intI: int in range(1, 401):
		var vc2P: Vector2 = vc2From.bezier_interpolate(vc2C1, vc2C2, vc2To, float(intI) / 400.0)
		fltLeft -= vc2P.distance_to(vc2Was)
		vc2Was = vc2P
		if fltLeft <= 0.0:
			pckOut.append(vc2P)
			fltLeft += FLT_STEP
	if pckOut[-1].distance_to(vc2To) < FLT_STEP * 0.6:
		pckOut[-1] = vc2To
	else:
		pckOut.append(vc2To)
	return pckOut


## How high it has to be at each step, climbing and sinking gently. fltHave: how high it is at the first, fltNeed: how high it has to be at the last
## (NAN: as the roofs have it). Empty: over somewhere unknown.
func _heights(pckWay: PackedVector2Array, fltHave: float, fltNeed: float) -> PackedFloat32Array:
	var pckOut: PackedFloat32Array = PackedFloat32Array()
	for vc2P: Vector2 in pckWay:
		var fltTop: float = objMap.wide(vc2P)
		if fltTop == INF:
			return PackedFloat32Array()
		pckOut.append(fltTop + resSettings.fltCargoOver)
	# It is long, and turns on the spot at both ends.
	for intEnd: int in [0, pckWay.size() - 1]:
		for intI: int in range(8):
			var fltTop: float = objMap.wide(pckWay[intEnd] + Vector2.from_angle(TAU * float(intI) / 8.0) * 26.0)
			if fltTop < INF:
				pckOut[intEnd] = maxf(pckOut[intEnd], fltTop + resSettings.fltCargoOver * 0.5)
	if not is_nan(fltHave):
		pckOut[0] = maxf(pckOut[0], fltHave)
	if not is_nan(fltNeed):
		pckOut[-1] = maxf(pckOut[-1], fltNeed)
	for intI: int in range(1, pckOut.size()):
		pckOut[intI] = maxf(pckOut[intI], pckOut[intI - 1] - FLT_SLOPE * FLT_STEP)
	for intI: int in range(pckOut.size() - 2, -1, -1):
		pckOut[intI] = maxf(pckOut[intI], pckOut[intI + 1] - FLT_SLOPE * FLT_STEP)
	# Rounded off, but for the ends.
	var pckRound: PackedFloat32Array = pckOut.duplicate()
	for intI: int in range(1, pckOut.size() - 1):
		var intReach: int = mini(5, mini(intI, pckOut.size() - 1 - intI))
		var fltSum: float = 0.0
		for intK: int in range(intI - intReach, intI + intReach + 1):
			fltSum += pckOut[intK]
		pckRound[intI] = fltSum / float(intReach * 2 + 1)
	return pckRound


## From standing still to standing still in a straight line, turning meanwhile.
func _leg(vc3To: Vector3, fltYawTo: float, fltFast: float) -> void:
	var fltTurn: float = angle_difference(_fltYaw, fltYawTo)
	var fltLong: float = maxf(_vc3At.distance_to(vc3To) * 1.5 / fltFast, absf(fltTurn) * 1.5 / FLT_TURN)
	if fltLong < 0.5:
		return
	fltLong += 2.0
	var vc3Was: Vector3 = _vc3At
	var intMany: int = maxi(ceili(fltLong / 3.0), 4)
	for intI: int in range(1, intMany + 1):
		var fltDone: float = smoothstep(0.0, 1.0, float(intI) / float(intMany))
		_vc3At = vc3Was.lerp(vc3To, fltDone)
		_objMaking.add(_fltTime + fltLong * float(intI) / float(intMany), _vc3At, Vector3(0.0, _fltYaw + fltTurn * fltDone, 0.0))
	_fltYaw += fltTurn
	_fltTime += fltLong


## Along the bow, getting under way slowly and slowing down long before the end.
func _cruise(pckWay: PackedVector2Array, pckHigh: PackedFloat32Array, fltFastFrom: float, fltFastTo: float) -> void:
	const FLT_PICK_UP: float = 0.35
	var fltFar: float = float(pckWay.size() - 1) * FLT_STEP
	var fltWas: float = fltFastFrom
	for intI: int in range(1, pckWay.size()):
		var fltAt: float = float(intI) * FLT_STEP
		var fltFast: float = minf(resSettings.fltCargoSpeed, minf(sqrt(fltFastFrom ** 2 + 2.0 * FLT_PICK_UP * fltAt), sqrt(fltFastTo ** 2 + 2.0 * FLT_PICK_UP * maxf(fltFar - fltAt, 0.0))))
		var vc3To: Vector3 = Vector3(pckWay[intI].x, pckHigh[intI], pckWay[intI].y)
		_fltTime += pckWay[intI].distance_to(pckWay[intI - 1]) * 2.0 / maxf(fltFast + fltWas, 0.5)
		fltWas = fltFast
		var fltAhead: float = yaw_of(pckWay[mini(intI + 1, pckWay.size() - 1)] - pckWay[intI - 1])
		_fltYaw += angle_difference(_fltYaw, fltAhead)
		_vc3At = vc3To
		# Its nose up or down a little, and a slow roll in the wind.
		var fltClimb: float = (pckHigh[mini(intI + 1, pckHigh.size() - 1)] - pckHigh[intI - 1]) / (FLT_STEP * 2.0)
		var fltEase: float = clampf(float(mini(intI, pckWay.size() - 1 - intI)) / 4.0, 0.0, 1.0)
		_objMaking.add(_fltTime, vc3To, Vector3(clampf(fltClimb, -0.2, 0.2) * 0.5, _fltYaw, sin(fltAt * 0.013 + float(intSeed % 7)) * 0.03) * Vector3(fltEase, 1.0, fltEase))


func _meets(objTry: AirFlight, fltFrom: float) -> bool:
	for objGiant: AirGiant in arrGiants:
		if objGiant.is_hit_by(objTry, fltFrom, 45.0):
			return true
	return false


## Whether a place is on the line of a runway, where only ships and planes fly. bolMasts: not where the mooring masts are.
static func is_in_strip(arrSitesIn: Array[CityAirports.Site], fltX: float, fltZ: float, bolMasts: bool) -> bool:
	for objSite: CityAirports.Site in arrSitesIn:
		var vc2At: Vector2 = objSite.to_local(fltX, fltZ)
		if absf(vc2At.x) < FLT_STRIP_LONG and absf(vc2At.y - CityAirports.FLT_RUNWAY_T) < FLT_STRIP \
				and not (bolMasts and absf(vc2At.x) < CityAirports.FLT_RUNWAY_HALF and vc2At.y < FLT_BESIDE):
			return true
	return false
