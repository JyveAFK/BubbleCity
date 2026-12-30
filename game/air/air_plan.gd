class_name AirPlan
extends RefCounted
## Plans one flight on a worker thread (run()), from a SkyMap: where to, a way there that keeps clear of the buildings, how high and how fast, and
## when to start so that it meets nobody. Fill in what it goes by, run it, and read objFlight (null: there was no way).
##
## - AirKind.Route.ROOFS: a level height among the towers, over most roofs on the way. The way round what is taller is found on a grid,
##   pulled tight and rounded off.
## - OVER: the same from edge to edge over the roofs; over open country and mountains it follows the land.
## - PORTS: as OVER, now and then up from a skyport's pad or down on one.
## - STRAIGHT: one line over the lot.
## - CORPORATE: as OVER, from pad to pad or from and to the edge. For a limo with an escort, arrEscortFlights has theirs.
## - PATROL: as OVER, to a place to hover at: over what the news has to do with police, or else where the light has open streets to sweep.

## Points along the way are this far apart, metres.
const FLT_POINT: float = 8.0
const FLT_POINT_FAST: float = 25.0
## It stays at least this far over the top of anything within 10 to 20 m to the side, metres; larger craft more.
const FLT_OVER: float = 6.0
const FLT_OVER_LARGE: float = 12.0
## Over open country, larger craft keep this far over the land.
const FLT_LAND: float = 45.0
## Couriers keep this far over everything near their line, and climb and come down this steeply from a pad.
const FLT_HIGH: float = 45.0
const FLT_STEEP: float = 0.55
const FLT_LIFT: float = 14.0
## Two craft never come closer than this, metres; up and down counts double.
const FLT_APART: float = 17.0
## Seconds it may wait for others to pass.
const ARR_WAITS: Array[float] = [0.0, 3.0, 6.0, 10.0, 15.0]
const FLT_GRAVITY: float = 9.8
## Where police and private security hover: this far over what is under them if they can, and no closer to each other, metres.
const FLT_HOVER: float = 48.0
const FLT_HOVER_APART: float = 130.0
## How often police go where the news is, if there is any that has to do with them.
const FLT_TO_NEWS: float = 0.65
## Escorts: how far over a limo, how far before and behind it, and how near to its pad they go, metres.
const FLT_ESCORT_OVER: float = 11.0
const FLT_ESCORT_AWAY: float = 30.0
const FLT_ESCORT_PAD: float = 16.0

# What it goes by.
var objMap: SkyMap
var resKind: AirKind
var intSeed: int = 0
## Where it starts: a pad and the way the craft faces there, or the end of the flight it is on. Neither: at the edge of the map.
var objFrom: RoofPads.Pad = null
var fltFacing: float = 0.0
var objBefore: AirFlight = null
## The pads it could go to that nobody has taken (SkyMap.arrLow, arrTowers for couriers, arrPorts for skimmers).
var arrFree: Array[RoofPads.Pad] = []
## Places in the air that others hover at or are on their way to.
var arrTaken: Array[RoofPads.Pad] = []
## Where the news has to do with police: x and z, world metres.
var arrWatch: Array[Vector2] = []
## How many escorts it needs a flight for, and where each is now and which way it faces: [world x, world z, height, radians]. Empty: they are new.
var intEscorts: int = 0
var arrEscortsAt: Array[Array] = []
## Where you are, world metres.
var fltYouX: float = 0.0
var fltYouZ: float = 0.0
## The others: [AirFlight, when it started], and now, all on AirTraffic's clock.
var arrOthers: Array[Array] = []
## The very big ones, each a copy of its own (AirGiant.kept).
var arrGiants: Array[AirGiant] = []
var fltNow: float = 0.0
## At the start and after a jump: it is somewhere along its way already.
var bolUnderWay: bool = false

# What comes out.
var objFlight: AirFlight = null
var fltStart: float = 0.0
var arrEscortFlights: Array[AirFlight] = []

var _objDice: RandomNumberGenerator = RandomNumberGenerator.new()
# Of the last flight _flown() worked out: its way, how far along each point is, when it is there, and how high.
var _pckWay: PackedVector2Array
var _pckAlong: PackedFloat32Array
var _pckWhen: PackedFloat32Array
var _pckHigh: PackedFloat32Array


## On a worker thread.
func run() -> void:
	_objDice.seed = intSeed
	for intTry: int in range(4):
		var objTry: AirFlight = _roofs() if resKind.intRoute == AirKind.Route.ROOFS else _straight() if resKind.intRoute == AirKind.Route.STRAIGHT else _over()
		if objTry == null:
			continue
		objTry.finish()
		var arrGroup: Array[AirFlight] = [objTry]
		if intEscorts > 0:
			var arrFound: Array[AirFlight] = _escorts(objTry)
			if arrFound.is_empty():
				continue
			arrGroup.append_array(arrFound)
		for fltWait: float in ARR_WAITS:
			var fltFrom: float = fltNow + fltWait
			if bolUnderWay:
				fltFrom = fltNow - _objDice.randf_range(0.08, 0.75) * objTry.seconds()
			if arrGroup.all(func(objOne: AirFlight) -> bool: return _meets_nobody(objOne, fltFrom)):
				objFlight = objTry
				fltStart = fltFrom
				arrEscortFlights = arrGroup.slice(1)
				return
			if objBefore != null:
				break # It is already flying.


func _meets_nobody(objTry: AirFlight, fltFrom: float) -> bool:
	for arrOther: Array in arrOthers:
		var objOther: AirFlight = arrOther[0]
		var vc3Shift: Vector3 = Vector3(objOther.fltBaseX - objTry.fltBaseX, 0.0, objOther.fltBaseZ - objTry.fltBaseZ)
		var intShift: int = roundi((fltFrom - float(arrOther[1])) / AirFlight.FLT_STEP)
		# One that hangs in the air at its end is still there afterwards.
		var intMine: int = objTry.pckTrack.size()
		var intTheirs: int = objOther.pckTrack.size()
		var intTo: int = maxi(intMine, intTheirs - intShift) if _stays(objTry) else intMine
		if not _stays(objOther):
			intTo = mini(intTo, intTheirs - intShift)
		for intI: int in range(maxi(0, -intShift), intTo):
			var vc3Between: Vector3 = objOther.pckTrack[mini(intI + intShift, intTheirs - 1)] + vc3Shift - objTry.pckTrack[mini(intI, intMine - 1)]
			vc3Between.y *= 2.0
			if vc3Between.length_squared() < FLT_APART * FLT_APART:
				return false
	for objGiant: AirGiant in arrGiants:
		if objGiant.is_hit_by(objTry, fltFrom, FLT_APART):
			return false
	for objPad: RoofPads.Pad in arrTaken:
		var vc3Pad: Vector3 = Vector3(objPad.fltX - objTry.fltBaseX, objPad.fltY, objPad.fltZ - objTry.fltBaseZ)
		for vc3P: Vector3 in objTry.pckTrack:
			if ((vc3P - vc3Pad) * Vector3(1.0, 2.0, 1.0)).length_squared() < FLT_APART * FLT_APART:
				return false
	return true


static func _stays(objOf: AirFlight) -> bool:
	return objOf.bolHolds or (objOf.objTo != null and objOf.objTo.bolAir)


# ---------------------------------------------------------------- the kinds of way

func _roofs() -> AirFlight:
	if objFrom == null:
		return null
	var vc2A: Vector2 = objMap.spot(objFrom.fltX, objFrom.fltZ)
	var objTo: RoofPads.Pad = _pick_pad(vc2A)
	if objTo == null:
		return null
	var vc2B: Vector2 = objMap.spot(objTo.fltX, objTo.fltZ)
	var pckTops: PackedFloat32Array = _tops_along(vc2A, vc2B)
	var fltGround: float = pckTops[int(float(pckTops.size()) * 0.08)]
	# Over most roofs on the way, at a height of its own for each direction.
	var fltLevel: float = pckTops[int(float(pckTops.size() - 1) * 0.65)] + 10.0
	fltLevel = clampf(fltLevel, fltGround + resKind.vc2Height.x, fltGround + resKind.vc2Height.y - 24.0)
	fltLevel = maxf(fltLevel, maxf(objFrom.fltY, objTo.fltY) + 8.0)
	fltLevel = maxf(fltLevel, maxf(objMap.near(vc2A), objMap.near(vc2B)) + FLT_OVER + 0.5)
	fltLevel += float(posmod(floori((vc2B - vc2A).angle() / TAU * 4.0), 4)) * 5.0
	for intTry: int in range(3):
		var pckWay: PackedVector2Array = _way_round(vc2A, vc2B, fltLevel, FLT_OVER, false)
		if not pckWay.is_empty() and _length(pckWay) < vc2A.distance_to(vc2B) * 1.7 + 60.0:
			pckWay = _rounded(_spaced(pckWay, FLT_POINT), fltLevel - FLT_OVER, 0)
			var pckHeights: PackedFloat32Array = PackedFloat32Array()
			pckHeights.resize(pckWay.size())
			pckHeights.fill(fltLevel)
			var objOut: AirFlight = _flown(pckWay, pckHeights, objTo)
			return objOut if _is_clear(objOut, 2.0) else null
		fltLevel += 14.0
	return null


## A free pad a trip away, sooner one near you.
func _pick_pad(vc2A: Vector2) -> RoofPads.Pad:
	var vc2You: Vector2 = objMap.spot(fltYouX, fltYouZ)
	var objBest: RoofPads.Pad = null
	var fltBest: float = INF
	for objPad: RoofPads.Pad in arrFree:
		var vc2At: Vector2 = objMap.spot(objPad.fltX, objPad.fltZ)
		var fltFar: float = vc2At.distance_to(vc2A)
		if fltFar < resKind.vc2Trip.x or fltFar > resKind.vc2Trip.y:
			continue
		var fltScore: float = _objDice.randf() * 900.0 + vc2At.distance_to(vc2You)
		if fltScore < fltBest:
			fltBest = fltScore
			objBest = objPad
	return objBest


## Whether it goes over the roofs, and over open country follows the land.
func _is_over() -> bool:
	return resKind.intRoute != AirKind.Route.ROOFS and resKind.intRoute != AirKind.Route.STRAIGHT


func _over() -> AirFlight:
	var arrEnds: PackedVector2Array = PackedVector2Array([objMap.spot(objFrom.fltX, objFrom.fltZ)]) if objFrom != null else _edge_to_edge(0.75)
	if arrEnds.is_empty():
		return null
	var vc2A: Vector2 = arrEnds[0]
	var vc2B: Vector2 = Vector2.ZERO
	var objTo: RoofPads.Pad = null
	if resKind.intRoute == AirKind.Route.PATROL:
		objTo = _pick_place(vc2A)
		if objTo == null:
			return null
	elif resKind.intRoute == AirKind.Route.CORPORATE and (objFrom == null or _objDice.randf() >= resKind.fltAway):
		objTo = _pick_pad(vc2A)
	elif resKind.intRoute == AirKind.Route.PORTS and objFrom == null:
		objTo = _port_ahead(vc2A)
	if objTo != null:
		vc2B = objMap.spot(objTo.fltX, objTo.fltZ)
	elif objFrom == null:
		if resKind.fltAway <= 0.0 and resKind.intRoute != AirKind.Route.OVER:
			return null
		vc2B = arrEnds[1]
	else:
		if resKind.fltAway <= 0.0:
			return null
		vc2B = _on_edge(vc2A, _objDice.randf() * TAU, objMap.middle(), objMap.middle().x - 30.0)
		if vc2A.distance_to(vc2B) < 300.0:
			return null
	var pckRoofs: PackedFloat32Array = _tops_along(vc2A, vc2B, true)
	var fltLevel: float = -INF
	if pckRoofs.size() > 8:
		var fltGround: float = pckRoofs[int(float(pckRoofs.size()) * 0.08)]
		fltLevel = clampf(pckRoofs[int(float(pckRoofs.size() - 1) * 0.72)] + 20.0, fltGround + resKind.vc2Height.x, fltGround + resKind.vc2Height.y)
		fltLevel += float(_objDice.randi() % 4) * 9.0
	for objPad: RoofPads.Pad in [objFrom, objTo]:
		if objPad != null and resKind.intRoute == AirKind.Route.PORTS:
			fltLevel = maxf(fltLevel, objPad.fltY + resKind.vc2Height.x)
	# On from where it is, it takes a while to climb.
	if objBefore != null:
		fltLevel = clampf(fltLevel, objBefore.pckAt[-1].y - 60.0, objBefore.pckAt[-1].y + 60.0)
	# High enough over the pads, or the place it hovers at, to go straight up from there and straight down.
	for objPad: RoofPads.Pad in [objFrom, objTo]:
		if objPad != null:
			fltLevel = maxf(fltLevel, maxf(objPad.fltY + 8.0, objMap.near(objMap.spot(objPad.fltX, objPad.fltZ)) + FLT_OVER_LARGE + 0.5))
	for intTry: int in range(3):
		if objBefore == null and objFrom == null:
			vc2A = _free_near(vc2A, fltLevel - FLT_OVER_LARGE)
		if objTo == null:
			vc2B = _free_near(vc2B, fltLevel - FLT_OVER_LARGE)
		var pckWay: PackedVector2Array = _way_round(vc2A, vc2B, fltLevel, FLT_OVER_LARGE, true)
		if not pckWay.is_empty():
			pckWay = _rounded(_led_in(_spaced(pckWay, FLT_POINT)), fltLevel - FLT_OVER_LARGE, 0 if objBefore == null else 6)
			var pckHeights: PackedFloat32Array = _over_land(pckWay, fltLevel)
			if resKind.intRoute == AirKind.Route.PORTS and (objFrom != null or objTo != null):
				# Up and down on a slant, if nothing is in the way of that; else straight up over the pad.
				for fltSteep: float in [0.35, 0.7]:
					var objSlant: AirFlight = _flown(pckWay, _slanted(pckHeights, fltSteep, objTo), objTo)
					if _is_clear(objSlant, 4.0):
						return objSlant
			var objOut: AirFlight = _flown(pckWay, pckHeights, objTo)
			return objOut if _is_clear(objOut, 4.0) else null
		fltLevel += 22.0
	return null


## A free pad of a skyport to go down on, more often than not if there is one and it isn't behind the craft. Else null.
func _port_ahead(vc2A: Vector2) -> RoofPads.Pad:
	if arrFree.is_empty() or _objDice.randf() > 0.75:
		return null
	var objPad: RoofPads.Pad = arrFree[_objDice.randi() % arrFree.size()]
	var vc2To: Vector2 = objMap.spot(objPad.fltX, objPad.fltZ) - vc2A
	if vc2To.length() < 350.0 or (objBefore != null and absf(vc2To.angle_to(_way_of(objBefore.pckTurn[-1].y))) > 1.2):
		return null
	return objPad


## The same heights, but only slowly up from the pad it starts on, this steeply, and down to the other.
func _slanted(pckHeights: PackedFloat32Array, fltSteep: float, objTo: RoofPads.Pad) -> PackedFloat32Array:
	var pckOut: PackedFloat32Array = PackedFloat32Array()
	for intI: int in range(pckHeights.size()):
		var fltY: float = pckHeights[intI]
		if objFrom != null:
			fltY = minf(fltY, objFrom.fltY + FLT_LIFT + _climbed(float(intI) * FLT_POINT) / FLT_STEEP * fltSteep)
		if objTo != null:
			fltY = minf(fltY, objTo.fltY + FLT_LIFT + _climbed(float(pckHeights.size() - 1 - intI) * FLT_POINT) / FLT_STEEP * fltSteep)
		pckOut.append(fltY)
	return _evened(pckOut, 3)


## Somewhere to hover, a trip away: where the news has to do with police, or else at the one of some places in the city where it can come down
## lowest, which is a square or a wide street. Null: nowhere.
func _pick_place(vc2A: Vector2) -> RoofPads.Pad:
	var vc2You: Vector2 = objMap.spot(fltYouX, fltYouZ)
	var arrTries: Array[Vector2] = []
	# Not all of them go there, and one from far away comes nearer each time.
	if _objDice.randf() < FLT_TO_NEWS:
		for vc2At: Vector2 in arrWatch:
			if objMap.wide(objMap.spot(vc2At.x, vc2At.y)) < INF:
				arrTries.append(objMap.spot(vc2At.x, vc2At.y))
	var intNews: int = arrTries.size()
	for intI: int in range(40):
		arrTries.append(vc2A + Vector2.from_angle(_objDice.randf() * TAU) * _objDice.randf_range(resKind.vc2Trip.x, resKind.vc2Trip.y))
	var objBest: RoofPads.Pad = null
	var fltBest: float = INF
	for intI: int in range(arrTries.size()):
		var vc2At: Vector2 = arrTries[intI]
		var bolNews: bool = intI < intNews
		var fltAround: float = objMap.wide(vc2At)
		var fltFar: float = vc2At.distance_to(vc2A)
		if fltAround == INF or fltFar < resKind.vc2Trip.x or fltFar > resKind.vc2Trip.y or not (bolNews or objMap.is_built(vc2At)):
			continue
		var objTry: RoofPads.Pad = RoofPads.Pad.new()
		objTry.bolAir = true
		objTry.fltX = objMap.base_x() + float(vc2At.x)
		objTry.fltZ = objMap.base_z() + float(vc2At.y)
		objTry.fltY = maxf(objMap.top(vc2At) + FLT_HOVER, fltAround + 10.0)
		var fltScore: float = objTry.fltY * 3.0 + _nearest(vc2At, arrTries.slice(0, intNews) if intNews > 0 else [vc2You]) * (1.0 if intNews > 0 else 0.35) + _objDice.randf() * 150.0 - (1000.0 if bolNews else 0.0)
		for objOther: RoofPads.Pad in arrTaken:
			if objMap.spot(objOther.fltX, objOther.fltZ).distance_to(vc2At) < FLT_HOVER_APART:
				fltScore = INF
		if fltScore < fltBest:
			fltBest = fltScore
			objBest = objTry
	return objBest


static func _nearest(vc2From: Vector2, arrOf: Array) -> float:
	var fltOut: float = INF
	for vc2At: Vector2 in arrOf:
		fltOut = minf(fltOut, vc2At.distance_to(vc2From))
	return fltOut


## The flights of a limo's escorts: the way it goes, higher, one before it and one behind, both well clear of the pads. Where they are now they
## go straight up or down and across to it. Empty: something is in their way.
func _escorts(objLimo: AirFlight) -> Array[AirFlight]:
	var arrAhead: Array[float] = [FLT_ESCORT_AWAY, -FLT_ESCORT_AWAY]
	var arrOut: Array[AirFlight] = []
	var arrFrom: Array[Vector3] = []
	for arrAt: Array in arrEscortsAt:
		var vc2At: Vector2 = objMap.spot(arrAt[0], arrAt[1])
		arrFrom.append(Vector3(vc2At.x, arrAt[2], vc2At.y))
	if arrFrom.size() > 1:
		# Whoever is nearer goes first.
		var vc3First: Vector3 = _escort_at(0.0, arrAhead[0])
		var vc3Second: Vector3 = _escort_at(0.0, arrAhead[1])
		if arrFrom[0].distance_to(vc3First) + arrFrom[1].distance_to(vc3Second) > arrFrom[0].distance_to(vc3Second) + arrFrom[1].distance_to(vc3First):
			arrAhead.reverse()
	for intI: int in range(intEscorts):
		var objOut: AirFlight = AirFlight.new()
		objOut.fltBaseX = objLimo.fltBaseX
		objOut.fltBaseZ = objLimo.fltBaseZ
		objOut.bolHolds = true
		var bolNew: bool = intI >= arrFrom.size()
		var fltJoin: float = 0.0 if bolNew else maxf(9.0, arrFrom[intI].distance_to(_escort_at(0.0, arrAhead[intI])) / 5.0)
		var fltLong: float = maxf(objLimo.seconds(), fltJoin)
		var intSteps: int = ceili(fltLong / 0.5)
		var fltStep: float = fltLong / float(intSteps)
		var pckAt: PackedVector3Array = PackedVector3Array()
		for intK: int in range(intSteps + 1):
			var fltTime: float = float(intK) * fltStep
			var vc3At: Vector3 = _escort_at(_gone(fltTime), arrAhead[intI])
			if fltTime < fltJoin:
				var vc3Was: Vector3 = arrFrom[intI]
				var fltPart: float = fltTime / fltJoin
				var fltTop: float = maxf(vc3Was.y, vc3At.y)
				var fltAcross: float = smoothstep(0.25, 0.85, fltPart)
				vc3At = Vector3(lerpf(vc3Was.x, vc3At.x, fltAcross), lerpf(lerpf(vc3Was.y, fltTop, smoothstep(0.0, 0.35, fltPart)), vc3At.y, smoothstep(0.7, 1.0, fltPart)),
					lerpf(vc3Was.z, vc3At.z, fltAcross))
			pckAt.append(vc3At)
		_face(objOut, pckAt, fltStep, NAN if bolNew else float(arrEscortsAt[intI][3]))
		if not _is_clear(objOut, 4.0):
			return []
		objOut.finish()
		arrOut.append(objOut)
	return arrOut


## Fills a flight from places alone: it faces the way it goes, turning no quicker than it can, its nose down as it gathers speed.
func _face(objOut: AirFlight, pckAt: PackedVector3Array, fltStep: float, fltFacingNow: float) -> void:
	var fltYaw: float = fltFacingNow
	var vc3Turn: Vector3 = Vector3.ZERO
	var fltTurned: float = 0.0
	for intI: int in range(pckAt.size()):
		var intA: int = maxi(intI - 1, 0)
		var intB: int = mini(intI + 1, pckAt.size() - 1)
		var vc2Goes: Vector2 = Vector2(pckAt[intB].x - pckAt[intA].x, pckAt[intB].z - pckAt[intA].z) / (fltStep * float(intB - intA))
		var fltFast: float = vc2Goes.length()
		var fltGain: float = 0.0
		if intI > 0 and intI < pckAt.size() - 1:
			var vc3Gain: Vector3 = (pckAt[intB] + pckAt[intA] - pckAt[intI] * 2.0) / (fltStep * fltStep)
			fltGain = Vector2(vc3Gain.x, vc3Gain.z).dot(vc2Goes) / maxf(fltFast, 1.0)
		if is_nan(fltYaw):
			fltYaw = _way_at_start()
		if fltFast > 1.5:
			var fltWant: float = clampf(angle_difference(fltYaw, _turned(vc2Goes)) * 0.8, -0.6, 0.6)
			fltTurned = move_toward(fltTurned, fltWant, 0.5 * fltStep)
		else:
			fltTurned = move_toward(fltTurned, 0.0, 0.5 * fltStep)
		fltYaw += fltTurned * fltStep
		var vc3Want: Vector3 = Vector3(clampf(-atan(fltGain / FLT_GRAVITY) * 1.6 - fltFast * 0.004, -0.35, 0.35), 0.0, clampf(atan(fltFast * fltTurned / FLT_GRAVITY), -0.4, 0.4))
		vc3Turn = vc3Turn.lerp(vc3Want, 1.0 - exp(-fltStep * 1.6))
		objOut.add(float(intI) * fltStep, pckAt[intI], Vector3(vc3Turn.x, fltYaw, vc3Turn.z))


func _way_at_start() -> float:
	return _turned(_pckWay[2] - _pckWay[0])


## How far along its way that flight is at a moment, metres.
func _gone(fltTime: float) -> float:
	if fltTime <= _pckWhen[0]:
		return 0.0
	var intI: int = clampi(_pckWhen.bsearch(fltTime, false) - 1, 0, _pckWhen.size() - 2)
	return lerpf(_pckAlong[intI], _pckAlong[intI + 1], clampf((fltTime - _pckWhen[intI]) / maxf(_pckWhen[intI + 1] - _pckWhen[intI], 0.001), 0.0, 1.0))


## Where an escort is, fltAhead before the limo, once that is fltGone along its way. Near the ends it waits, and gently sets off and stops.
func _escort_at(fltGone: float, fltAhead: float) -> Vector3:
	var fltLast: float = _pckAlong[-1] - FLT_ESCORT_PAD
	# The one behind doesn't go right to where the one before it stops.
	var fltMost: float = fltLast if fltAhead > 0.0 else fltLast - FLT_ESCORT_AWAY
	var fltLeast: float = FLT_ESCORT_PAD + FLT_ESCORT_AWAY if fltAhead > 0.0 else FLT_ESCORT_PAD
	var fltAt: float = fltLeast + _eased(fltGone + fltAhead - fltLeast)
	fltAt = fltMost - _eased(fltMost - fltAt)
	var intI: int = clampi(_pckAlong.bsearch(fltAt, false) - 1, 0, _pckAlong.size() - 2)
	var fltPart: float = clampf((fltAt - _pckAlong[intI]) / maxf(_pckAlong[intI + 1] - _pckAlong[intI], 0.001), 0.0, 1.0)
	var vc2At: Vector2 = _pckWay[intI].lerp(_pckWay[intI + 1], fltPart)
	return Vector3(vc2At.x, lerpf(_pckHigh[intI], _pckHigh[intI + 1], fltPart) + FLT_ESCORT_OVER, vc2At.y)


## Nothing below 0 and the same above, but for a smooth bend between.
static func _eased(fltIn: float) -> float:
	const FLT_BEND_LONG: float = 15.0
	if fltIn >= FLT_BEND_LONG:
		return fltIn
	return 0.0 if fltIn <= -FLT_BEND_LONG else (fltIn + FLT_BEND_LONG) ** 2 / (4.0 * FLT_BEND_LONG)


func _straight() -> AirFlight:
	var bolFromPad: bool = objBefore == null and _objDice.randf() < 0.3
	var bolToPad: bool = objBefore == null and not bolFromPad and _objDice.randf() < 0.3
	var arrEnds: PackedVector2Array = _edge_to_edge(0.85)
	if arrEnds.is_empty():
		return null
	var vc2A: Vector2 = arrEnds[0]
	var vc2B: Vector2 = arrEnds[1]
	var objTo: RoofPads.Pad = null
	objFrom = null
	if bolFromPad or bolToPad:
		var arrTowers: Array[RoofPads.Pad] = arrFree
		if not arrTowers.is_empty():
			var objTower: RoofPads.Pad = arrTowers[_objDice.randi() % arrTowers.size()]
			if bolFromPad:
				objFrom = objTower
				vc2A = objMap.spot(objTower.fltX, objTower.fltZ)
			else:
				objTo = objTower
				vc2B = objMap.spot(objTower.fltX, objTower.fltZ)
	var pckWay: PackedVector2Array = _spaced(PackedVector2Array([vc2A, vc2B]), FLT_POINT_FAST)
	if pckWay.size() < 12:
		return null
	# All but straight: a few metres of bow to one side.
	if objBefore == null:
		var vc2Side: Vector2 = (vc2B - vc2A).orthogonal() * _objDice.randf_range(-0.025, 0.025)
		for intI: int in range(pckWay.size()):
			var fltAlong: float = float(intI) / float(pckWay.size() - 1)
			pckWay[intI] += vc2Side * 4.0 * fltAlong * (1.0 - fltAlong)
	var pckTops: PackedFloat32Array = _tops_along(vc2A, vc2B)
	var fltGround: float = pckTops[int(float(pckTops.size()) * 0.08)]
	var fltHighest: float = 0.0
	for vc2P: Vector2 in pckWay:
		var fltWide: float = objMap.wide(vc2P)
		if fltWide < INF:
			fltHighest = maxf(fltHighest, fltWide)
	var fltLevel: float = maxf(fltGround + resKind.vc2Height.x, fltHighest + FLT_HIGH) + float(_objDice.randi() % 5) * 14.0
	var pckHeights: PackedFloat32Array = PackedFloat32Array()
	for intI: int in range(pckWay.size()):
		var fltOut: float = float(intI) * FLT_POINT_FAST
		var fltLeft: float = float(pckWay.size() - 1 - intI) * FLT_POINT_FAST
		var fltY: float = fltLevel
		if objFrom != null:
			fltY = minf(fltY, objFrom.fltY + FLT_LIFT + _climbed(fltOut))
		elif objBefore != null:
			var fltRoom: float = fltOut * fltOut / (fltOut + 200.0) * 0.2
			fltY = objBefore.pckAt[-1].y + clampf(fltLevel - objBefore.pckAt[-1].y, -fltRoom, fltRoom)
		if objTo != null:
			fltY = minf(fltY, objTo.fltY + FLT_LIFT + _climbed(fltLeft))
		pckHeights.append(fltY)
	pckHeights = _evened(pckHeights, 3)
	if objTo == null:
		pckHeights[-1] = pckHeights[-2] * 2.0 - pckHeights[-3]
	var objOut: AirFlight = _flown(pckWay, pckHeights, objTo)
	return objOut if _is_clear(objOut, 3.0) else null


## How high a courier is over where it left the pad's lift, this far on.
static func _climbed(fltOut: float) -> float:
	return fltOut * fltOut / (fltOut + 60.0) * FLT_STEEP


## In at one edge of the map and out at the other, or on from the last flight: [from, to]. It passes near you. Empty: nothing is known there yet.
func _edge_to_edge(fltShare: float) -> PackedVector2Array:
	var vc2Mid: Vector2 = objMap.middle()
	var fltR: float = vc2Mid.x - 30.0
	var fltWay: float = _objDice.randf() * TAU
	var vc2A: Vector2 = Vector2.ZERO
	if objBefore != null:
		vc2A = objMap.spot(objBefore.fltBaseX + objBefore.pckAt[-1].x, objBefore.fltBaseZ + objBefore.pckAt[-1].z)
		fltWay = _way_of(objBefore.pckTurn[-1].y).angle()
		if _is_over():
			# Back towards you, if it can without turning hard.
			fltWay += clampf(angle_difference(fltWay, (vc2Mid - vc2A).angle()), -0.6, 0.6) + _objDice.randf_range(-0.15, 0.15)
	else:
		var vc2Past: Vector2 = vc2Mid + Vector2.from_angle(_objDice.randf() * TAU) * _objDice.randf() * fltR * (1.0 - fltShare) * 1.6
		vc2A = _on_edge(vc2Past, fltWay + PI, vc2Mid, fltR)
	var vc2B: Vector2 = _on_edge(vc2A if objBefore != null else vc2A.lerp(vc2Mid, 0.9), fltWay, vc2Mid, fltR)
	if objMap.square(vc2A) < 0 or vc2A.distance_to(vc2B) < 300.0 or objMap.near(vc2A) == INF or objMap.near(vc2B) == INF:
		return PackedVector2Array()
	return PackedVector2Array([vc2A, vc2B])


## From a spot this way to the edge of a circle, or as far towards it as the map is known.
func _on_edge(vc2From: Vector2, fltWay: float, vc2Mid: Vector2, fltR: float) -> Vector2:
	var vc2Dir: Vector2 = Vector2.from_angle(fltWay)
	var fltAlong: float = (vc2Mid - vc2From).dot(vc2Dir)
	var fltAside: float = absf((vc2Mid - vc2From).cross(vc2Dir))
	var fltFar: float = fltAlong + sqrt(maxf(fltR * fltR - fltAside * fltAside, 0.0))
	while fltFar > 0.0 and objMap.wide(vc2From + vc2Dir * fltFar) == INF:
		fltFar -= SkyMap.FLT_SQUARE
	return vc2From + vc2Dir * maxf(fltFar, 0.0)


# ---------------------------------------------------------------- finding the way

## The heights of what is on a line, lowest first; bolBuiltOnly: only over the city.
func _tops_along(vc2A: Vector2, vc2B: Vector2, bolBuiltOnly: bool = false) -> PackedFloat32Array:
	var pckOut: PackedFloat32Array = PackedFloat32Array()
	var intSteps: int = maxi(ceili(vc2A.distance_to(vc2B) / SkyMap.FLT_SQUARE), 1)
	var vc2Side: Vector2 = (vc2B - vc2A).normalized().orthogonal() * 25.0
	for intI: int in range(intSteps + 1):
		for fltSide: float in [-1.0, 0.0, 1.0]:
			var vc2At: Vector2 = vc2A.lerp(vc2B, float(intI) / float(intSteps)) + vc2Side * fltSide
			var fltTop: float = objMap.top(vc2At)
			if fltTop < INF and (not bolBuiltOnly or objMap.is_built(vc2At)):
				pckOut.append(fltTop)
	if pckOut.is_empty() and not bolBuiltOnly:
		pckOut.append(0.0)
	pckOut.sort()
	return pckOut


## The nearest spot to one that is lower than fltLimit all round, within 80 m. Itself if there is none.
func _free_near(vc2At: Vector2, fltLimit: float) -> Vector2:
	for fltR: float in [0.0, 20.0, 40.0, 60.0, 80.0]:
		for intI: int in range(8 if fltR > 0.0 else 1):
			var vc2Try: Vector2 = vc2At + Vector2.from_angle(TAU * float(intI) / 8.0) * fltR
			if objMap.near(vc2Try) < fltLimit or (not objMap.is_built(vc2Try) and objMap.near(vc2Try) < INF):
				return vc2Try
	return vc2At


## The shortest way at a height that stays fltOver over everything near it, as few straight lines. Empty: none. bolFollowsLand: outside the
## city the land's height doesn't stop it.
func _way_round(vc2A: Vector2, vc2B: Vector2, fltLevel: float, fltOver: float, bolFollowsLand: bool) -> PackedVector2Array:
	var vc2iA: Vector2i = Vector2i((vc2A / SkyMap.FLT_SQUARE).floor())
	var vc2iB: Vector2i = Vector2i((vc2B / SkyMap.FLT_SQUARE).floor())
	var rctPart: Rect2i = Rect2i(vc2iA, Vector2i.ONE).merge(Rect2i(vc2iB, Vector2i.ONE)).grow(14).intersection(Rect2i(0, 0, objMap.intSide, objMap.intSide))
	if not rctPart.has_point(vc2iA) or not rctPart.has_point(vc2iB):
		return PackedVector2Array()
	var objGrid: AStarGrid2D = AStarGrid2D.new()
	objGrid.region = rctPart
	objGrid.cell_size = Vector2.ONE * SkyMap.FLT_SQUARE
	objGrid.offset = Vector2.ONE * SkyMap.FLT_SQUARE * 0.5
	objGrid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	objGrid.update()
	var fltLimit: float = fltLevel - fltOver
	for intZ: int in range(rctPart.position.y, rctPart.end.y):
		var intRow: int = intZ * objMap.intSide
		for intX: int in range(rctPart.position.x, rctPart.end.x):
			if objMap.pckWide[intRow + intX] < fltLimit:
				continue
			var fltNear: float = objMap.pckNear[intRow + intX]
			if fltNear == INF or (fltNear >= fltLimit and not (bolFollowsLand and objMap.pckBuilt[intRow + intX] == 0)):
				objGrid.set_point_solid(Vector2i(intX, intZ))
			else:
				objGrid.set_point_weight_scale(Vector2i(intX, intZ), 3.0)
	if objGrid.is_point_solid(vc2iA) or objGrid.is_point_solid(vc2iB):
		return PackedVector2Array()
	var pckSquares: PackedVector2Array = objGrid.get_point_path(vc2iA, vc2iB)
	if pckSquares.is_empty():
		return pckSquares
	pckSquares[0] = vc2A
	if pckSquares.size() > 1:
		pckSquares[-1] = vc2B
	# Pulled tight: on to the furthest point that can be seen from the last.
	var pckOut: PackedVector2Array = PackedVector2Array([vc2A])
	var intAt: int = 0
	while intAt < pckSquares.size() - 1:
		var intTo: int = intAt + 1
		var intStep: int = pckSquares.size() - 1 - intAt
		while intStep >= 1:
			if intAt + intStep < pckSquares.size() and intAt + intStep > intTo and _sees(objGrid, pckSquares[intAt], pckSquares[intAt + intStep]):
				intTo = intAt + intStep
				break
			@warning_ignore("integer_division")
			intStep = intStep * 3 / 4
		pckOut.append(pckSquares[intTo])
		intAt = intTo
	return pckOut


func _sees(objGrid: AStarGrid2D, vc2A: Vector2, vc2B: Vector2) -> bool:
	var intSteps: int = maxi(ceili(vc2A.distance_to(vc2B) / 5.0), 1)
	for intI: int in range(intSteps + 1):
		if objGrid.is_point_solid(Vector2i((vc2A.lerp(vc2B, float(intI) / float(intSteps)) / SkyMap.FLT_SQUARE).floor())):
			return false
	return true


static func _length(pckWay: PackedVector2Array) -> float:
	var fltOut: float = 0.0
	for intI: int in range(1, pckWay.size()):
		fltOut += pckWay[intI].distance_to(pckWay[intI - 1])
	return fltOut


## The same way with a point every so many metres.
static func _spaced(pckWay: PackedVector2Array, fltEvery: float) -> PackedVector2Array:
	var intCount: int = maxi(roundi(_length(pckWay) / fltEvery), 2)
	var fltStep: float = _length(pckWay) / float(intCount)
	var pckOut: PackedVector2Array = PackedVector2Array([pckWay[0]])
	var fltDone: float = 0.0
	var intPart: int = 1
	for intI: int in range(1, intCount):
		var fltWant: float = fltStep * float(intI)
		while intPart < pckWay.size() - 1 and fltDone + pckWay[intPart].distance_to(pckWay[intPart - 1]) < fltWant:
			fltDone += pckWay[intPart].distance_to(pckWay[intPart - 1])
			intPart += 1
		pckOut.append(pckWay[intPart - 1].move_toward(pckWay[intPart], fltWant - fltDone))
	pckOut.append(pckWay[-1])
	return pckOut


## On from the flight before: its first few points go the way it was going.
func _led_in(pckWay: PackedVector2Array) -> PackedVector2Array:
	if objBefore == null:
		return pckWay
	var vc2Dir: Vector2 = _way_of(objBefore.pckTurn[-1].y)
	for intI: int in range(1, mini(6, pckWay.size() - 1)):
		pckWay[intI] = pckWay[0] + vc2Dir * FLT_POINT * float(intI)
	return pckWay


## The bends made as wide as there is room for. The first intKeep points stay.
func _rounded(pckWay: PackedVector2Array, fltLimit: float, intKeep: int) -> PackedVector2Array:
	# Larger craft are in no hurry to turn. Made too wide, a bend can end up on the wrong side of a tower: then less wide.
	var arrTries: Array[Array] = [[60, 35, 20, 12, 7, 4, 2, 1], [14, 9, 6, 4, 2, 1, 1], [5, 3, 2, 1], [1]]
	for intTry: int in range(0 if _is_over() else 1, arrTries.size()):
		var pckOut: PackedVector2Array = pckWay.duplicate()
		for intReach: int in arrTries[intTry]:
			_ease(pckOut, fltLimit, intKeep, intReach, 7, false)
		# What sharp corners are left, by a metre or two, into the room there is short of what is really there.
		_ease(pckOut, fltLimit, intKeep, 1, 8, true)
		pckOut = _spaced(pckOut, FLT_POINT)
		var bolClear: bool = true
		for vc2P: Vector2 in pckOut:
			bolClear = bolClear and _is_free(vc2P, fltLimit, true)
		if bolClear:
			return pckOut
	return pckWay


## Moves each point towards the middle between those intReach before and after it, if it is free there.
func _ease(pckWay: PackedVector2Array, fltLimit: float, intKeep: int, intReach: int, intRounds: int, bolTight: bool) -> void:
	var intLast: int = pckWay.size() - 1
	for intRound: int in range(intRounds):
		for intI: int in range(maxi(intKeep, 1), intLast):
			var intK: int = mini(intReach, mini(intI, intLast - intI))
			var vc2To: Vector2 = pckWay[intI].lerp((pckWay[intI - intK] + pckWay[intI + intK]) * 0.5, 0.6)
			if _is_free(vc2To, fltLimit, bolTight):
				pckWay[intI] = vc2To


## Whether everything near a spot is lower than this; bolTight: within some metres instead of 10 to 20. The land itself is in no larger craft's way.
func _is_free(vc2At: Vector2, fltLimit: float, bolTight: bool) -> bool:
	var intSquare: int = objMap.square(vc2At)
	if intSquare < 0:
		return false
	if objMap.pckNear[intSquare] < fltLimit:
		return true
	if _is_over() and objMap.pckBuilt[intSquare] == 0 and objMap.pckNear[intSquare] < INF:
		return true
	return bolTight and _highest_round(vc2At) < fltLimit


## The highest thing within some metres of a spot.
func _highest_round(vc2At: Vector2) -> float:
	const FLT_ROOM: float = 7.5
	var fltOut: float = objMap.top(vc2At)
	for vc2Side: Vector2 in [Vector2(FLT_ROOM, 0.0), Vector2(-FLT_ROOM, 0.0), Vector2(0.0, FLT_ROOM), Vector2(0.0, -FLT_ROOM)]:
		fltOut = maxf(fltOut, objMap.top(vc2At + vc2Side))
	return fltOut


## Heights for a way over the roofs that follows the land where that is higher, never steeply.
func _over_land(pckWay: PackedVector2Array, fltLevel: float) -> PackedFloat32Array:
	const INT_EASE: int = 9
	var pckNeeded: PackedFloat32Array = PackedFloat32Array()
	for vc2P: Vector2 in pckWay:
		# Over the city the way already goes round what is taller.
		pckNeeded.append(fltLevel if objMap.is_built(vc2P) else maxf(fltLevel, objMap.wide(vc2P) + FLT_LAND))
	var pckHigh: PackedFloat32Array = pckNeeded.duplicate()
	for intI: int in range(pckWay.size()):
		for intK: int in range(maxi(0, intI - INT_EASE), mini(pckWay.size(), intI + INT_EASE + 1)):
			pckHigh[intI] = maxf(pckHigh[intI], pckNeeded[intK])
	for intI: int in range(1, pckHigh.size()):
		pckHigh[intI] = maxf(pckHigh[intI], pckHigh[intI - 1] - FLT_POINT * 0.22)
	for intI: int in range(pckHigh.size() - 2, -1, -1):
		pckHigh[intI] = maxf(pckHigh[intI], pckHigh[intI + 1] - FLT_POINT * 0.3)
	# As if it went on level at both ends, so those are as smooth as the rest.
	for intK: int in range(INT_EASE):
		pckHigh.insert(0, pckHigh[0])
		pckHigh.append(pckHigh[-1])
	pckHigh = _evened(pckHigh, INT_EASE).slice(INT_EASE, -INT_EASE)
	if objBefore != null:
		for intI: int in range(pckHigh.size()):
			var fltOut: float = float(intI) * FLT_POINT
			var fltRoom: float = fltOut * fltOut / (fltOut + 80.0) * 0.3
			pckHigh[intI] = clampf(pckHigh[intI], objBefore.pckAt[-1].y - fltRoom, objBefore.pckAt[-1].y + fltRoom)
		pckHigh = _evened(pckHigh, 4)
	return pckHigh


## Each the average of itself and the intSide on either side, fewer near the ends, which stay.
static func _evened(pckIn: PackedFloat32Array, intSide: int) -> PackedFloat32Array:
	var pckOut: PackedFloat32Array = pckIn.duplicate()
	for intI: int in range(pckIn.size()):
		var intK: int = mini(intSide, mini(intI, pckIn.size() - 1 - intI))
		var fltSum: float = 0.0
		for intJ: int in range(intI - intK, intI + intK + 1):
			fltSum += pckIn[intJ]
		pckOut[intI] = fltSum / float(intK * 2 + 1)
	return pckOut


## True if nothing reaches to fltOver under it, or higher, within some metres to any side, but over the pads.
func _is_clear(objOut: AirFlight, fltOver: float) -> bool:
	for vc3P: Vector3 in objOut.pckAt:
		var vc2P: Vector2 = Vector2(vc3P.x, vc3P.z)
		var bolAtPad: bool = false
		for objPad: RoofPads.Pad in [objOut.objFrom, objOut.objTo]:
			bolAtPad = bolAtPad or (objPad != null and not objPad.bolAir and objMap.spot(objPad.fltX, objPad.fltZ).distance_to(vc2P) < 3.0)
		if not bolAtPad and vc3P.y < _highest_round(vc2P) + fltOver:
			return false
	return true


# ---------------------------------------------------------------- flying it

## Which way a craft goes that has turned this far to the left from north.
static func _way_of(fltTurned: float) -> Vector2:
	return Vector2(-sin(fltTurned), -cos(fltTurned))


static func _turned(vc2Way: Vector2) -> float:
	return atan2(-vc2Way.x, -vc2Way.y)


## The flight along a way: up from its pad if it starts on one, along at the speed the bends allow, and down on objTo.
func _flown(pckWay: PackedVector2Array, pckHeights: PackedFloat32Array, objTo: RoofPads.Pad) -> AirFlight:
	var objOut: AirFlight = AirFlight.new()
	objOut.fltBaseX = objMap.base_x()
	objOut.fltBaseZ = objMap.base_z()
	objOut.objFrom = objFrom
	objOut.objTo = objTo
	var intCount: int = pckWay.size()
	var pckLong: PackedFloat32Array = PackedFloat32Array([0.0])
	var pckYaw: PackedFloat32Array = PackedFloat32Array()
	for intI: int in range(intCount):
		if intI > 0:
			pckLong.append(maxf(pckWay[intI].distance_to(pckWay[intI - 1]), 0.1))
		var fltYaw: float = _turned(pckWay[mini(intI + 1, intCount - 1)] - pckWay[maxi(intI - 1, 0)])
		pckYaw.append(fltYaw if intI == 0 else pckYaw[intI - 1] + angle_difference(pckYaw[intI - 1], fltYaw))
	if objBefore != null:
		pckYaw[0] = pckYaw[1] - angle_difference(objBefore.pckTurn[-1].y, pckYaw[1])
	# As fast as the bends allow, then no quicker than it can gather speed and slow down.
	var pckSpeed: PackedFloat32Array = PackedFloat32Array()
	for intI: int in range(intCount):
		var fltMost: float = resKind.fltSpeed if objMap.is_built(pckWay[intI]) else resKind.fltSpeedOpen
		var intA: int = maxi(intI - 1, 0)
		var intB: int = mini(intI + 1, intCount - 1)
		var fltCurve: float = absf(pckYaw[intB] - pckYaw[intA]) / (pckLong[intI] + pckLong[intB])
		pckSpeed.append(minf(fltMost, sqrt(resKind.fltBend / maxf(fltCurve, 0.0001))))
	if objFrom != null:
		pckSpeed[0] = 0.0
	elif objBefore != null:
		pckSpeed[0] = objBefore.fltEndSpeed
	if objTo != null:
		pckSpeed[-1] = 0.0
	for intI: int in range(1, intCount):
		pckSpeed[intI] = minf(pckSpeed[intI], sqrt(pckSpeed[intI - 1] ** 2 + 2.0 * resKind.fltAccel * pckLong[intI]))
	for intI: int in range(intCount - 2, -1, -1):
		pckSpeed[intI] = minf(pckSpeed[intI], sqrt(pckSpeed[intI + 1] ** 2 + 2.0 * resKind.fltAccel * pckLong[intI + 1]))
	if objBefore != null:
		# It can't be slower all at once than it was: it brakes harder then.
		var fltGone: float = 0.0
		for intI: int in range(intCount):
			fltGone += pckLong[intI]
			pckSpeed[intI] = maxf(pckSpeed[intI], sqrt(maxf(objBefore.fltEndSpeed ** 2 - 4.0 * resKind.fltAccel * fltGone, 0.0)))
	objOut.fltEndSpeed = pckSpeed[-1]
	# How it leans and tips while it does.
	var pckTimes: PackedFloat32Array = PackedFloat32Array([0.0])
	var pckLean: PackedFloat32Array = PackedFloat32Array()
	var pckTip: PackedFloat32Array = PackedFloat32Array()
	for intI: int in range(1, intCount):
		pckTimes.append(pckTimes[intI - 1] + 2.0 * pckLong[intI] / maxf(pckSpeed[intI] + pckSpeed[intI - 1], 1.0))
	for intI: int in range(intCount):
		var intA: int = maxi(intI - 1, 0)
		var intB: int = mini(intI + 1, intCount - 1)
		var fltTook: float = maxf(pckTimes[intB] - pckTimes[intA], 0.05)
		var fltRate: float = (pckYaw[intB] - pckYaw[intA]) / fltTook
		pckLean.append(clampf(atan(pckSpeed[intI] * fltRate / FLT_GRAVITY) * resKind.fltLean, -0.8, 0.8))
		var fltSlope: float = (pckHeights[intB] - pckHeights[intA]) / maxf(pckLong[intI] + pckLong[intB], 0.1)
		var fltGain: float = (pckSpeed[intB] - pckSpeed[intA]) / fltTook
		pckTip.append(clampf(atan(fltSlope) * 0.75 - atan(fltGain / FLT_GRAVITY) * resKind.fltTilt, -0.4, 0.5))
	if objFrom != null:
		pckLean[0] = 0.0
		# One that tilts before it moves off starts as it will be when it has.
		pckTip[0] = 0.0 if resKind.fltTiltFirst <= 0.0 else clampf(-atan(resKind.fltAccel / FLT_GRAVITY) * resKind.fltTilt, -0.4, 0.0)
	if objTo != null:
		pckLean[-1] = 0.0
		pckTip[-1] = 0.0
	pckLean = _evened(pckLean, 3)
	pckTip = _evened(pckTip, 3)
	if objBefore != null:
		pckLean[0] = objBefore.pckTurn[-1].z
		pckTip[0] = objBefore.pckTurn[-1].x
	var fltOff: float = 0.0
	if objFrom != null:
		fltOff = _lift(objOut, 0.0, pckWay[0], objFrom.fltY, pckHeights[0], pckYaw[0] + angle_difference(pckYaw[0], fltFacing), pckYaw[0])
		if resKind.fltTiltFirst > 0.0:
			for intK: int in range(1, 7):
				var fltPart: float = float(intK) / 6.0
				objOut.add(fltOff + resKind.fltTiltFirst * fltPart, Vector3(pckWay[0].x, pckHeights[0], pckWay[0].y), Vector3(pckTip[0] * smoothstep(0.0, 1.0, fltPart), pckYaw[0], 0.0))
			fltOff += resKind.fltTiltFirst
	_pckWay = pckWay
	_pckHigh = pckHeights
	_pckAlong = PackedFloat32Array()
	_pckWhen = PackedFloat32Array()
	for intI: int in range(intCount):
		_pckAlong.append(0.0 if intI == 0 else _pckAlong[intI - 1] + pckLong[intI])
		_pckWhen.append(fltOff + pckTimes[intI])
	for intI: int in range(intCount):
		if intI > 0 or objFrom == null:
			objOut.add(fltOff + pckTimes[intI], Vector3(pckWay[intI].x, pckHeights[intI], pckWay[intI].y), Vector3(pckTip[intI], pckYaw[intI], pckLean[intI]))
	if objTo != null:
		objOut.fltDown = objOut.seconds()
		_lift(objOut, objOut.fltDown, pckWay[-1], pckHeights[-1], objTo.fltY, pckYaw[-1], pckYaw[-1])
	return objOut


## Straight up or down from one height to another, gently at both ends, turning in the air over the pad. Returns when it is done.
func _lift(objOut: AirFlight, fltFrom: float, vc2At: Vector2, fltY0: float, fltY1: float, fltYaw0: float, fltYaw1: float) -> float:
	var fltUp: float = maxf(absf(fltY1 - fltY0) * 1.6 / resKind.fltClimb, 1.5)
	# It starts to turn before it is quite at its height, and takes as long as it needs.
	var fltTurnFrom: float = fltUp * 0.62
	var fltTurning: float = maxf(absf(fltYaw1 - fltYaw0) * 1.5 / resKind.fltTurning, 0.8)
	var fltAll: float = maxf(fltUp, fltTurnFrom + fltTurning) if fltYaw0 != fltYaw1 else fltUp
	var intSteps: int = ceili(fltAll / 0.4)
	for intI: int in range(1 if fltFrom > 0.0 else 0, intSteps + 1):
		var fltT: float = fltAll * float(intI) / float(intSteps)
		var fltHigh: float = smoothstep(0.0, 1.0, fltT / fltUp)
		var fltRound: float = smoothstep(0.0, 1.0, (fltT - fltTurnFrom) / fltTurning)
		objOut.add(fltFrom + fltT, Vector3(vc2At.x, lerpf(fltY0, fltY1, fltHigh), vc2At.y), Vector3(0.0, lerpf(fltYaw0, fltYaw1, fltRound), 0.0))
	return fltFrom + fltAll
