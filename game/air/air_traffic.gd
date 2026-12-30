class_name AirTraffic
extends Node3D
## The traffic in the air: personal craft and taxis from roof to roof between the towers, larger craft over the roofs, rocket couriers high above
## them, police and private security that hover with their searchlights (AirSearch), ambulances, skimmers from and to the skyports, and limos, some with an escort. How many and how they fly: game/air/air_settings.tres (AirSettings).
##
## Craft only exist round the camera. Each flight is worked out in full on a worker thread (AirPlan) from a map of how high things stand
## (SkyMap, made on another from the districts' SkyTops), so a craft in the air costs next to nothing. AirDraw draws them.
##
## The options card's "Traffic", the hour of the night and the live quality thin them out like the cars.
##
## Drop it in: call setup() once the streamer, player and CityTraffic are.

## The map is made again when the camera is this far from its middle, metres, or districts have come and gone, but not sooner than this, seconds.
const FLT_MOVED: float = 160.0
const FLT_MAP_EVERY: float = 3.0
## Seconds to look round for a craft to add or take away.
const FLT_ROUND: float = 0.1
const FLT_FADE: float = 0.7
## A craft that leaves the map's edge asks for the way on this long before, seconds.
const FLT_AHEAD: float = 14.0
## Further away than the map reaches and this, a craft is dropped, metres.
const FLT_BEYOND: float = 350.0
## Nobody lands on a pad with you this near its middle, metres, or takes off from it.
const FLT_YOU: float = 12.0
## Coming down, it stops if it is still this far over the pad when you get there, metres.
const FLT_WAITS: float = 6.0
## The camera has jumped if it moves this far in a frame, metres.
const FLT_JUMP: float = 500.0

var resSettings: AirSettings
var nodOrigin: CityOrigin
var nodCamera: Camera3D
var nodStreamer: CityStreamer
var nodPlayer: CityPlayer
var nodTraffic: CityTraffic
var nodDraw: AirDraw
var nodSearch: AirSearch
var intSeed: int = 0

var arrCraft: Array[AirCraft] = []
## The very big ones, flown by others (blimps, ships): the everyday craft go round them. Take yours off again when it is gone.
var arrGiants: Array[AirGiant] = []
var objMap: SkyMap = null
## Seconds since the start.
var fltClock: float = 0.0

var _objDice: RandomNumberGenerator = RandomNumberGenerator.new()
var _intMapTask: int = -1
var _objNewMap: SkyMap = null
## Flights that something on the new map is in the way of: a district that wasn't there when they were planned.
var _arrBlocked: Array[AirFlight] = []
var _fltMapWait: float = 0.0
## The middle of the map there is or is being made, and the districts on it.
var _fltMidX: float = INF
var _fltMidZ: float = INF
var _intCells: int = 0
var _intPlanTask: int = -1
var _objPlan: AirPlan = null
## Who _objPlan is for; null: a new craft of _intPlanKind.
var _objPlanFor: AirCraft = null
var _intPlanKind: int = 0
var _fltRound: float = 0.0
## Fill the sky at once: until this moment on fltClock.
var _fltFirstUntil: float = INF
var _fltWasX: float = NAN
var _fltWasZ: float = NAN


func setup(resSettingsIn: AirSettings, nodOriginIn: CityOrigin, nodCameraIn: Camera3D, nodStreamerIn: CityStreamer, nodPlayerIn: CityPlayer, nodTrafficIn: CityTraffic, intSeedIn: int) -> void:
	resSettings = resSettingsIn
	nodOrigin = nodOriginIn
	nodCamera = nodCameraIn
	nodStreamer = nodStreamerIn
	nodPlayer = nodPlayerIn
	nodTraffic = nodTrafficIn
	intSeed = intSeedIn
	_objDice.seed = intSeed
	process_priority = -5 # As the cars: after the origin has shifted, before the camera follows the player.
	nodDraw = AirDraw.new()
	nodDraw.name = "Draw"
	add_child(nodDraw)
	nodDraw.setup(self, nodTraffic.nodDraw.matCar)
	nodSearch = AirSearch.new()
	nodSearch.name = "Search"
	add_child(nodSearch)
	nodSearch.setup(self)


func _process(fltDelta: float) -> void:
	if resSettings == null:
		return
	fltClock += fltDelta
	_watch_jumps()
	_take_plan()
	if share() > 0.0 and nodStreamer.first_ring_ready():
		nodDraw.make_next()
		_update_map(fltDelta)
	_fltRound -= fltDelta
	if objMap != null and _intPlanTask < 0 and (_fltRound <= 0.0 or _is_first()):
		_fltRound = FLT_ROUND
		_look_round()
	for intI: int in range(arrCraft.size() - 1, -1, -1):
		var objCraft: AirCraft = arrCraft[intI]
		_move(objCraft, fltDelta)
		if objCraft.bolGone:
			arrCraft.remove_at(intI)
	nodDraw.finish(fltDelta)
	nodSearch.finish()


func _exit_tree() -> void:
	for intTask: int in [_intMapTask, _intPlanTask]:
		if intTask >= 0:
			WorkerThreadPool.wait_for_task_completion(intTask)
	_intMapTask = -1
	_intPlanTask = -1


func _is_first() -> bool:
	return fltClock < _fltFirstUntil


## How much of the traffic in the air there is now, 0 to 1.
func share() -> float:
	return CityTraffic.ARR_AMOUNTS[GameSettings.intTraffic] * nodTraffic.fltLightShare * maxf(nodTraffic.resSettings.volume(nodTraffic.hour()), resSettings.fltLeast)


## How far round you there are craft, metres.
func reach() -> float:
	return clampf(nodStreamer.fltRing - 150.0, 300.0, resSettings.fltReach)


func camera_x() -> float:
	return nodOrigin.world_x(nodCamera.global_position.x)


func camera_z() -> float:
	return nodOrigin.world_z(nodCamera.global_position.z)


## After a jump (a train, a save, the map) everything starts afresh there.
func _watch_jumps() -> void:
	var fltX: float = camera_x()
	var fltZ: float = camera_z()
	if not is_nan(_fltWasX) and absf(fltX - _fltWasX) + absf(fltZ - _fltWasZ) > FLT_JUMP:
		arrCraft.clear()
		objMap = null
		_fltMidX = INF
		_fltFirstUntil = INF
		_objPlanFor = null
		_intPlanKind = -1
	_fltWasX = fltX
	_fltWasZ = fltZ


# ---------------------------------------------------------------- the map

func _update_map(fltDelta: float) -> void:
	_fltMapWait -= fltDelta
	if _intMapTask >= 0:
		if not WorkerThreadPool.is_task_completed(_intMapTask):
			return
		WorkerThreadPool.wait_for_task_completion(_intMapTask)
		_intMapTask = -1
		if _fltMidX < INF: # Else you have jumped meanwhile.
			if objMap == null:
				_fltFirstUntil = fltClock + 12.0
			objMap = _objNewMap
			for objCraft: AirCraft in arrCraft:
				if objCraft.objNext in _arrBlocked:
					objCraft.objNext = null
				if objCraft.objFlight in _arrBlocked:
					objCraft.bolLeaving = true
		_objNewMap = null
	var bolMoved: bool = Vector2(camera_x() - _fltMidX, camera_z() - _fltMidZ).length() > FLT_MOVED
	if _fltMapWait > 0.0 or not (bolMoved or nodStreamer.dicChunks.size() != _intCells):
		return
	_fltMapWait = FLT_MAP_EVERY
	_fltMidX = camera_x()
	_fltMidZ = camera_z()
	_intCells = nodStreamer.dicChunks.size()
	var intReach: int = ceili(reach() / SkyMap.FLT_SQUARE)
	var intMidX: int = floori(_fltMidX / SkyMap.FLT_SQUARE)
	var intMidZ: int = floori(_fltMidZ / SkyMap.FLT_SQUARE)
	var arrTops: Array[SkyTops] = []
	var arrPads: Array[RoofPads.Pad] = []
	for vc2iCell: Vector2i in nodStreamer.dicChunks:
		var objData: CityCellData = nodStreamer.dicChunks[vc2iCell].objData
		if objData.objTops == null:
			continue
		var objTops: SkyTops = objData.objTops
		if objTops.intX0 <= intMidX + intReach and objTops.intX0 + objTops.intWide >= intMidX - intReach \
				and objTops.intZ0 <= intMidZ + intReach and objTops.intZ0 + objTops.intDeep >= intMidZ - intReach:
			arrTops.append(objTops)
			arrPads.append_array(objData.arrRoofPads)
	var dicFlights: Dictionary[AirFlight, float] = {} # Each with how far along it is.
	for objCraft: AirCraft in arrCraft:
		if objCraft.objFlight != null:
			dicFlights[objCraft.objFlight] = fltClock - objCraft.fltStart
			if objCraft.objNext != null:
				dicFlights[objCraft.objNext] = 0.0
	_intMapTask = WorkerThreadPool.add_task(_make_map.bind(arrTops, arrPads, Vector3i(intMidX, intMidZ, intReach), dicFlights), false, "Sky map")


## On a worker thread.
func _make_map(arrTops: Array[SkyTops], arrPads: Array[RoofPads.Pad], vc3iMiddle: Vector3i, dicFlights: Dictionary[AirFlight, float]) -> void:
	_objNewMap = SkyMap.make(arrTops, arrPads, vc3iMiddle.x, vc3iMiddle.y, vc3iMiddle.z)
	_arrBlocked.clear()
	for objFlight: AirFlight in dicFlights:
		if _objNewMap.is_blocked(objFlight, dicFlights[objFlight]):
			_arrBlocked.append(objFlight)


# ---------------------------------------------------------------- who flies where

func _wanted(intKind: int) -> int:
	var resKind: AirKind = resSettings.arrKinds[intKind]
	var fltMany: float = float(resKind.intCount) * share()
	if resKind.starts_on_roof():
		# Never more than the roofs here have room for.
		return mini(roundi(fltMany), floori(float(pads_for(resKind).size()) * 0.3))
	# Over open country there are fewer, but not none.
	fltMany *= lerpf(0.3, 1.0, clampf(objMap.fltBuilt * 1.5, 0.0, 1.0))
	return ceili(fltMany - 0.3)


## The pads a kind can land on.
func pads_for(resKind: AirKind) -> Array[RoofPads.Pad]:
	match resKind.intRoute:
		AirKind.Route.ROOFS:
			return objMap.arrLow
		AirKind.Route.CORPORATE:
			return objMap.arrCorporate
		AirKind.Route.PORTS:
			return objMap.arrPorts
	return objMap.arrTowers


## Finds one thing to do: the way on for a craft that nears the map's edge, a new flight for one on a roof, a craft more or less.
func _look_round() -> void:
	var pckCount: PackedInt32Array = PackedInt32Array()
	pckCount.resize(resSettings.arrKinds.size())
	var objReady: AirCraft = null
	for objCraft: AirCraft in arrCraft:
		if objCraft.bolLeaving or objCraft.objLead != null:
			continue
		pckCount[objCraft.intKind] += 1
		if objCraft.objFlight == null:
			if objCraft.fltUntil <= fltClock and (objReady == null or objCraft.fltUntil < objReady.fltUntil) and not _is_you_at(objCraft.objPad):
				objReady = objCraft
		elif objCraft.objFlight.objTo == null and objCraft.objNext == null and objCraft.intStuck < 3 \
				and objCraft.fltStart + objCraft.objFlight.seconds() - fltClock < FLT_AHEAD and _is_inside(objCraft):
			_plan(objCraft.intKind, objCraft)
			return
	for intKind: int in range(resSettings.arrKinds.size()):
		var intMore: int = _wanted(intKind) - pckCount[intKind]
		if intMore < 0:
			_send_away(intKind)
		elif intMore > 0 and not nodDraw.designs_of(intKind).is_empty() and (objReady == null or _objDice.randf() < 0.4):
			if not resSettings.arrKinds[intKind].starts_on_roof():
				_plan(intKind, null)
				return
			_put_on_roof(intKind)
	if objReady != null:
		_plan(objReady.intKind, objReady)


## One too many of a kind: the furthest away goes, best one on a roof.
func _send_away(intKind: int) -> void:
	var objFurthest: AirCraft = null
	var fltFurthest: float = -1.0
	for objCraft: AirCraft in arrCraft:
		if objCraft.intKind == intKind and not objCraft.bolLeaving and objCraft.objLead == null:
			var fltFar: float = _distance(objCraft) + (300.0 if objCraft.objFlight == null else 0.0)
			if fltFar > fltFurthest:
				fltFurthest = fltFar
				objFurthest = objCraft
	if objFurthest != null and (fltFurthest > 500.0 or share() <= 0.0):
		objFurthest.bolLeaving = true


func _new_craft(intKind: int) -> AirCraft:
	var objNew: AirCraft = AirCraft.new()
	objNew.intKind = intKind
	var arrFrom: Array[int] = nodDraw.designs_of(intKind)
	objNew.intDesign = arrFrom[_objDice.randi() % arrFrom.size()]
	arrCraft.append(objNew)
	return objNew


## A new craft on a free roof, not too near you. It leaves soon.
func _put_on_roof(intKind: int) -> void:
	var arrFree: Array[RoofPads.Pad] = _free_pads(pads_for(resSettings.arrKinds[intKind]))
	var fltBest: float = INF
	var objBest: RoofPads.Pad = null
	for intTry: int in range(mini(arrFree.size(), 8)):
		var objTry: RoofPads.Pad = arrFree[_objDice.randi() % arrFree.size()]
		var fltFar: float = Vector2(objTry.fltX - camera_x(), objTry.fltZ - camera_z()).length()
		if fltFar < fltBest and (_is_first() or fltFar > resSettings.fltNew):
			fltBest = fltFar
			objBest = objTry
	if objBest == null:
		return
	var objNew: AirCraft = _new_craft(intKind)
	objNew.stand_on(objBest, _objDice.randf() * TAU)
	objNew.bolEscorted = _objDice.randf() < resSettings.arrKinds[intKind].fltEscorted
	objNew.fltUntil = fltClock + (0.0 if _is_first() and _objDice.randf() < 0.8 else _objDice.randf_range(1.0, resSettings.arrKinds[intKind].vc2Wait.y))


func _free_pads(arrOf: Array[RoofPads.Pad]) -> Array[RoofPads.Pad]:
	var dicTaken: Dictionary[Vector2i, bool] = {}
	for objCraft: AirCraft in arrCraft:
		for objPad: RoofPads.Pad in objCraft.pads():
			dicTaken[objPad.key()] = true
	var arrOut: Array[RoofPads.Pad] = []
	for objPad: RoofPads.Pad in arrOf:
		if not dicTaken.has(objPad.key()) and not _is_you_at(objPad):
			arrOut.append(objPad)
	return arrOut


## Has a flight worked out, for a craft or for a new one.
func _plan(intKind: int, objCraft: AirCraft) -> void:
	_objPlan = AirPlan.new()
	_objPlan.objMap = objMap
	_objPlan.resKind = resSettings.arrKinds[intKind]
	_objPlan.intSeed = _objDice.randi()
	_objPlan.arrFree = _free_pads(pads_for(_objPlan.resKind))
	_objPlan.fltYouX = camera_x()
	_objPlan.fltYouZ = camera_z()
	_objPlan.fltNow = fltClock + 0.3
	_objPlan.bolUnderWay = _is_first()
	if objCraft != null:
		if objCraft.objFlight != null:
			_objPlan.objBefore = objCraft.objFlight
			_objPlan.fltNow = objCraft.fltStart + objCraft.objFlight.seconds()
			_objPlan.bolUnderWay = false
		else:
			_objPlan.objFrom = objCraft.objPad
			_objPlan.fltFacing = objCraft.fltFacing
			_plan_escorts(objCraft)
	if _objPlan.resKind.intRole == FlyerRoles.Role.POLICE:
		for objClosure: NewsClosure in NewsRoads.current().arrClosures:
			_objPlan.arrWatch.append(Vector2(objClosure.fltX, objClosure.fltZ))
	for objOther: AirCraft in arrCraft:
		if objOther != objCraft and not objOther.bolLeaving:
			for objPad: RoofPads.Pad in objOther.pads():
				if objPad.bolAir:
					_objPlan.arrTaken.append(objPad)
		if objOther != objCraft and objOther.objFlight != null and not objOther.bolLeaving and (objCraft == null or objOther.objLead != objCraft):
			_objPlan.arrOthers.append([objOther.objFlight, objOther.fltStart])
			if objOther.objNext != null:
				_objPlan.arrOthers.append([objOther.objNext, objOther.fltStart + objOther.objFlight.seconds()])
	for objGiant: AirGiant in arrGiants:
		_objPlan.arrGiants.append(objGiant.kept())
	_objPlanFor = objCraft
	_intPlanKind = intKind
	_intPlanTask = WorkerThreadPool.add_task(_objPlan.run, false, "Plan a flight")


## A limo that is to have an escort gets one with its first flight. The two go along on each from then on.
func _plan_escorts(objCraft: AirCraft) -> void:
	objCraft.arrEscorts = objCraft.arrEscorts.filter(func(objOne: AirCraft) -> bool: return not objOne.bolLeaving)
	for objEscort: AirCraft in objCraft.arrEscorts:
		_objPlan.arrEscortsAt.append([objEscort.fltBaseX + objEscort.trnAt.origin.x, objEscort.fltBaseZ + objEscort.trnAt.origin.z, objEscort.trnAt.origin.y,
			objEscort.trnAt.basis.get_euler().y])
	_objPlan.intEscorts = objCraft.arrEscorts.size()
	if objCraft.bolEscorted and objCraft.arrEscorts.is_empty() and _escort_kind() >= 0:
		_objPlan.intEscorts = 2


## Private security's number among the kinds, or -1 if there is none yet.
func _escort_kind() -> int:
	for intKind: int in range(resSettings.arrKinds.size()):
		if resSettings.arrKinds[intKind].intRole == FlyerRoles.Role.SECURITY and not nodDraw.designs_of(intKind).is_empty():
			return intKind
	return -1


func _take_plan() -> void:
	if _intPlanTask < 0 or not WorkerThreadPool.is_task_completed(_intPlanTask):
		return
	WorkerThreadPool.wait_for_task_completion(_intPlanTask)
	_intPlanTask = -1
	var objPlan: AirPlan = _objPlan
	var objCraft: AirCraft = _objPlanFor
	_objPlan = null
	_objPlanFor = null
	if _intPlanKind < 0:
		return # You have jumped away from it.
	if objPlan.objFlight == null:
		if objCraft != null:
			objCraft.intStuck += 1
			objCraft.fltUntil = fltClock + _objDice.randf_range(4.0, 12.0)
			if objCraft.objFlight == null and objCraft.intStuck > 4:
				objCraft.bolLeaving = true # No way from this roof.
		return
	if objCraft == null:
		_new_craft(_intPlanKind).fly(objPlan.objFlight, objPlan.fltStart)
	elif not objCraft.bolLeaving:
		objCraft.intStuck = 0
		if objPlan.objBefore != null:
			objCraft.objNext = objPlan.objFlight
		else:
			objCraft.fly(objPlan.objFlight, objPlan.fltStart)
			_fly_escorts(objCraft, objPlan)


func _fly_escorts(objCraft: AirCraft, objPlan: AirPlan) -> void:
	for intI: int in range(objPlan.arrEscortFlights.size()):
		if intI >= objCraft.arrEscorts.size():
			var objNew: AirCraft = _new_craft(_escort_kind())
			if intI > 0:
				objNew.intDesign = objCraft.arrEscorts[0].intDesign # A pair.
			objNew.objLead = objCraft
			objNew.fltSpin = 1.0
			objCraft.arrEscorts.append(objNew)
		objCraft.arrEscorts[intI].fly(objPlan.arrEscortFlights[intI], objPlan.fltStart)


# ---------------------------------------------------------------- each frame

func _move(objCraft: AirCraft, fltDelta: float) -> void:
	var fltTrail: float = 0.0
	var bolBlades: bool = objCraft.is_hovering(fltClock)
	objCraft.fltSway = move_toward(objCraft.fltSway, 1.0 if bolBlades else 0.0, fltDelta / 4.0)
	if objCraft.objLead != null and objCraft.objLead.bolLeaving:
		objCraft.bolLeaving = true
	if objCraft.objFlight != null:
		var fltTime: float = fltClock - objCraft.fltStart
		# Over a pad with you on it, it waits in the air.
		if fltTime >= objCraft.objFlight.fltDown and objCraft.trnAt.origin.y > objCraft.objFlight.objTo.fltY + FLT_WAITS and _is_you_at(objCraft.objFlight.objTo):
			objCraft.fltStart += fltDelta
			fltTime -= fltDelta
		var fltLong: float = objCraft.objFlight.seconds()
		if fltTime >= fltLong and objCraft.objNext != null:
			objCraft.fly(objCraft.objNext, objCraft.fltStart + fltLong)
			fltTime -= fltLong
			fltLong = objCraft.objFlight.seconds()
		objCraft.trnAt = objCraft.objFlight.placed(clampf(fltTime, 0.0, fltLong))
		bolBlades = bolBlades or fltTime > -2.5 or (objCraft.objPad != null and objCraft.objPad.bolAir) or objCraft.objLead != null
		if resSettings.arrKinds[objCraft.intKind].intRoute == AirKind.Route.STRAIGHT and fltTime > 0.0 and fltTime < fltLong:
			var fltFast: float = objCraft.objFlight.at(fltTime + 0.1).distance_to(objCraft.trnAt.origin) * 10.0
			fltTrail = clampf(fltFast / resSettings.arrKinds[objCraft.intKind].fltSpeed, 0.0, 1.0)
		if objCraft.objPad != null and fltTime > 6.0:
			objCraft.objPad = null # Out of the way for the next one.
		if fltTime >= fltLong and objCraft.objLead == null:
			if objCraft.objFlight.objTo != null:
				var resKind: AirKind = resSettings.arrKinds[objCraft.intKind]
				objCraft.stand_on(objCraft.objFlight.objTo, objCraft.objFlight.pckTurn[-1].y)
				objCraft.fltUntil = fltClock + _objDice.randf_range(resKind.vc2Wait.x, resKind.vc2Wait.y)
				# A courier delivers and is gone.
				objCraft.bolLeaving = resKind.intRoute == AirKind.Route.STRAIGHT and _distance(objCraft) > 250.0
				if resKind.intRoute == AirKind.Route.STRAIGHT:
					objCraft.fltUntil = INF
			else:
				objCraft.bolLeaving = true
	if not objCraft.bolLeaving and (_distance(objCraft) > reach() + FLT_BEYOND or (objCraft.fltUntil == INF and _distance(objCraft) > 250.0)):
		objCraft.bolLeaving = true
	# An ambulance has its hatch open for as long as it stands there.
	var bolOpen: bool = objCraft.objFlight == null and objCraft.objPad != null and not objCraft.objPad.bolAir and objCraft.fltUntil - fltClock > 4.0
	objCraft.fltHatch = move_toward(objCraft.fltHatch, 1.0 if bolOpen else 0.0, fltDelta / 2.5)
	objCraft.fltShown = move_toward(objCraft.fltShown, 0.0 if objCraft.bolLeaving else 1.0, fltDelta / FLT_FADE)
	objCraft.bolGone = objCraft.bolLeaving and objCraft.fltShown <= 0.0
	objCraft.fltSpin = move_toward(objCraft.fltSpin, 1.0 if bolBlades else 0.0, fltDelta * 0.4)
	objCraft.fltBlades = fposmod(objCraft.fltBlades + objCraft.fltSpin * resSettings.fltBladeTurns * fltDelta, 1.0)
	nodDraw.show_craft(objCraft, fltTrail)
	nodSearch.show_craft(objCraft)


func _distance(objCraft: AirCraft) -> float:
	return Vector2(objCraft.fltBaseX + objCraft.trnAt.origin.x - camera_x(), objCraft.fltBaseZ + objCraft.trnAt.origin.z - camera_z()).length()


## Whether a flight ends well within the map there is now, so the craft has somewhere to go on to.
func _is_inside(objCraft: AirCraft) -> bool:
	var vc3End: Vector3 = objCraft.objFlight.pckAt[-1]
	return Vector2(objCraft.fltBaseX + vc3End.x - camera_x(), objCraft.fltBaseZ + vc3End.z - camera_z()).length() < reach() - 120.0


## You are standing on this pad, or in the air right over it.
func _is_you_at(objPad: RoofPads.Pad) -> bool:
	if not nodPlayer.bolPlaying:
		return false
	var vc3You: Vector3 = nodPlayer.body().global_position
	return Vector2(nodOrigin.world_x(vc3You.x) - objPad.fltX, nodOrigin.world_z(vc3You.z) - objPad.fltZ).length() < FLT_YOU and absf(vc3You.y - objPad.fltY) < 25.0
