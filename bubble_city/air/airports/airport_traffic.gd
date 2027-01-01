class_name AirportTraffic
extends Node3D
## The planes and the giant cargo ships: passenger planes land, roll to the terminal, stand there and leave again, cargo planes do the same at
## the hangars, and container ships come straight down on the apron before them, are unloaded and go on, to another airport if there is one
## near enough. Now and then a ship passes high overhead, wherever you are. How many and how they fly:
## bubble_city/air/airports/airport_settings.tres (AirportSettings).
##
## An airport is busy while you are within fltNear of it. How steep the ways in and out are is worked out once for each (AirportLines), and
## each move whole on a worker thread (AirportPlan). AirportDraw draws them, visible from kilometres away (FarLook).
##
## Drop it in: call setup() after AirTraffic's, whose clock and share of the traffic it goes by.

const FLT_ROUND: float = 0.5
const FLT_FADE: float = 1.2
## On the ground they are only there as far out as the city is built, less this, metres.
const FLT_EDGE: float = 150.0
## In the air they show from this high over the airport also further out.
const FLT_LOW: float = 90.0
## A rolling plane stops for you this far ahead of its middle and to the side, metres, for this long at most, seconds.
const FLT_AHEAD: float = 34.0
const FLT_BESIDE: float = 9.0
const FLT_PATIENCE: float = 25.0
## A ship stays this far up while you are under it.
const FLT_SHIP_WAITS: float = 14.0
const INT_SEARCH: int = 1


## One airport that is busy.
class Port:
	extends RefCounted
	var objSite: CityAirports.Site
	var objLines: AirportLines
	var bolFilled: bool = false
	## When each kind's places are free for the next one: kind -> place -> moment.
	var arrFree: Array[PackedFloat32Array] = []
	## How long a plane has waited for you lately.
	var fltWaited: float = 0.0


var resSettings: AirportSettings
var nodAir: AirTraffic
var objLayout: CityLayout
var nodDraw: AirportDraw
var arrCraft: Array[AirportCraft] = []
var arrPorts: Array[Port] = []

var _objDice: RandomNumberGenerator = RandomNumberGenerator.new()
var _fltRound: float = 0.0
var _intLinesTask: int = -1
var _objLinesNow: AirportLines = null
## The ways in and out found so far, by the airport's square.
var _dicLines: Dictionary[Vector2i, AirportLines] = {}
var _intPlanTask: int = -1
var _objPlan: AirportPlan = null
var _objPlanFor: AirportCraft = null
var _fltNextPast: float = 0.0
## Those overhead when it starts are on their way already.
var _bolFirstPast: bool = true


func setup(resSettingsIn: AirportSettings, nodAirIn: AirTraffic, objLayoutIn: CityLayout) -> void:
	resSettings = resSettingsIn
	nodAir = nodAirIn
	objLayout = objLayoutIn
	_objDice.seed = nodAir.intSeed + 71
	process_priority = -4 # After AirTraffic, for its clock.
	nodDraw = AirportDraw.new()
	nodDraw.name = "Draw"
	add_child(nodDraw)
	nodDraw.setup(self)


func _process(fltDelta: float) -> void:
	if resSettings == null:
		return
	_take_lines()
	_take_plan()
	_fltRound -= fltDelta
	if _fltRound <= 0.0 and nodAir.nodStreamer.first_ring_ready():
		_fltRound = FLT_ROUND
		if nodAir.share() > 0.0:
			nodDraw.make_next(not arrPorts.is_empty())
		_look_round()
	for objPort: Port in arrPorts:
		_wait_for_you(objPort, fltDelta)
	for intI: int in range(arrCraft.size() - 1, -1, -1):
		_move(arrCraft[intI], fltDelta)
		if arrCraft[intI].bolGone:
			_forget(arrCraft[intI])
			arrCraft.remove_at(intI)
	nodDraw.finish(fltDelta)


func _exit_tree() -> void:
	if _objLinesNow != null:
		_objLinesNow.bolStop = true
	for intTask: int in [_intLinesTask, _intPlanTask]:
		if intTask >= 0:
			WorkerThreadPool.wait_for_task_completion(intTask)
	_intLinesTask = -1
	_intPlanTask = -1


func clock() -> float:
	return nodAir.fltClock


func far_from_you(fltX: float, fltZ: float) -> float:
	return Vector2(fltX - nodAir.camera_x(), fltZ - nodAir.camera_z()).length()


# ---------------------------------------------------------------- which airports

## The airports near you that have been found (CityAirports searches for them as the city is built).
func _look_for_ports() -> void:
	var dicNear: Dictionary[Vector2i, CityAirports.Site] = {}
	var objAirports: CityAirports = objLayout.objAirports
	if nodAir.share() > 0.0 and objAirports.arrSquare[CityAirports.Kind.AIRPORT] > 0:
		var vc2iHere: Vector2i = objAirports.square_at(CityAirports.Kind.AIRPORT, nodAir.camera_x(), nodAir.camera_z())
		for intDz: int in range(-INT_SEARCH, INT_SEARCH + 1):
			for intDx: int in range(-INT_SEARCH, INT_SEARCH + 1):
				var objSite: CityAirports.Site = objAirports.known_at(CityAirports.Kind.AIRPORT, vc2iHere + Vector2i(intDx, intDz))
				if objSite != null and far_from_you(objSite.fltX, objSite.fltZ) < resSettings.fltNear:
					dicNear[objSite.vc2iSquare] = objSite
	for intI: int in range(arrPorts.size() - 1, -1, -1):
		var objSite: CityAirports.Site = arrPorts[intI].objSite
		if nodAir.share() <= 0.0 or far_from_you(objSite.fltX, objSite.fltZ) > resSettings.fltNear * 1.15:
			for objCraft: AirportCraft in arrCraft:
				if objCraft.objPort == arrPorts[intI]:
					objCraft.bolLeaving = true
			arrPorts.remove_at(intI)
		else:
			dicNear.erase(objSite.vc2iSquare)
	for vc2iSquare: Vector2i in dicNear:
		var objPort: Port = Port.new()
		objPort.objSite = dicNear[vc2iSquare]
		if not _dicLines.has(vc2iSquare):
			_dicLines[vc2iSquare] = AirportLines.new(objPort.objSite)
		objPort.objLines = _dicLines[vc2iSquare]
		var bolLight: bool = ViewOptions.is_light()
		for intPlaces: int in [mini(resSettings.intStands, 3) if bolLight else resSettings.intStands, mini(resSettings.intHangars, 1) if bolLight else resSettings.intHangars, 1 if resSettings.bolShips else 0]:
			var pckFree: PackedFloat32Array = PackedFloat32Array()
			pckFree.resize(intPlaces)
			objPort.arrFree.append(pckFree)
		arrPorts.append(objPort)


func _take_lines() -> void:
	if _intLinesTask >= 0 and WorkerThreadPool.is_task_completed(_intLinesTask):
		WorkerThreadPool.wait_for_task_completion(_intLinesTask)
		_intLinesTask = -1
		_objLinesNow = null


## The nearest airport whose ways in and out aren't known yet has them worked out.
func _find_lines() -> void:
	if _intLinesTask >= 0:
		return
	var objNearest: Port = null
	for objPort: Port in arrPorts:
		if not objPort.objLines.bolReady and (objNearest == null or far_from_you(objPort.objSite.fltX, objPort.objSite.fltZ) < far_from_you(objNearest.objSite.fltX, objNearest.objSite.fltZ)):
			objNearest = objPort
	if objNearest != null:
		_objLinesNow = objNearest.objLines
		_intLinesTask = WorkerThreadPool.add_task(_objLinesNow.run.bind(objLayout), false, "Ways into an airport")


# ---------------------------------------------------------------- who goes where

func _look_round() -> void:
	_look_for_ports()
	_find_lines()
	if nodAir.share() <= 0.0:
		for objCraft: AirportCraft in arrCraft:
			objCraft.bolLeaving = true
		return
	for objPort: Port in arrPorts:
		if objPort.objLines.bolReady and not objPort.bolFilled and nodDraw.has_all():
			_fill(objPort)
	if _intPlanTask >= 0:
		return
	# The one that has waited longest: a craft to leave, or a free place to be filled.
	var fltFirst: float = clock()
	var objLeaves: AirportCraft = null
	var objAt: Port = null
	var intWhat: int = -1
	var intPlace: int = -1
	for objCraft: AirportCraft in arrCraft:
		if objCraft.objMove == null and not objCraft.bolLeaving and objCraft.fltUntil < fltFirst:
			fltFirst = objCraft.fltUntil
			objLeaves = objCraft
	for objPort: Port in arrPorts:
		if not objPort.bolFilled:
			continue
		for intKind: int in range(3):
			for intI: int in range(objPort.arrFree[intKind].size()):
				if objPort.arrFree[intKind][intI] < fltFirst and nodDraw.has_kind(intKind):
					fltFirst = objPort.arrFree[intKind][intI]
					objAt = objPort
					intWhat = intKind
					intPlace = intI
	if objAt != null:
		_plan_in(objAt, intWhat, intPlace, false)
	elif objLeaves != null:
		_plan_out(objLeaves)
	elif resSettings.bolShips and nodDraw.has_kind(AirportPlan.Kind.SHIP):
		_plan_past()


## Some of an airport's places are taken when you first come near, and a few craft are on their way in.
func _fill(objPort: Port) -> void:
	objPort.bolFilled = true
	for intKind: int in range(3):
		var vc2Stay: Vector2 = _stay(intKind)
		for intPlace: int in range(objPort.arrFree[intKind].size()):
			if _objDice.randf() < 0.65:
				var objCraft: AirportCraft = _new_craft(intKind, objPort, intPlace)
				objCraft.stand(objPort.objLines, AirportPlan.stand_x(objPort.objSite, intKind, intPlace))
				objCraft.fltUntil = clock() + _objDice.randf_range(0.05, 1.0) * vc2Stay.y
			else:
				objPort.arrFree[intKind][intPlace] = clock() + _objDice.randf_range(0.0, 40.0)


func _stay(intKind: int) -> Vector2:
	return resSettings.vc2PlaneStay if intKind == AirportPlan.Kind.PLANE else resSettings.vc2CargoStay if intKind == AirportPlan.Kind.CARGO_PLANE else resSettings.vc2ShipStay


## A little longer when there is less traffic.
func _roll(vc2Between: Vector2) -> float:
	return _objDice.randf_range(vc2Between.x, vc2Between.y) / clampf(nodAir.share(), 0.35, 1.0)


func _new_craft(intKind: int, objPort: Port, intPlace: int) -> AirportCraft:
	var objNew: AirportCraft = AirportCraft.new()
	objNew.intWhat = intKind as AirportPlan.Kind
	objNew.intDesign = nodDraw.pick(intKind, _objDice)
	objNew.objPort = objPort
	objNew.intPlace = intPlace
	if objPort != null:
		objPort.arrFree[intKind][intPlace] = INF
	objNew.objGiant = nodDraw.giant(objNew.intDesign)
	nodAir.arrGiants.append(objNew.objGiant)
	arrCraft.append(objNew)
	return objNew


func _forget(objCraft: AirportCraft) -> void:
	nodAir.arrGiants.erase(objCraft.objGiant)
	_leave_place(objCraft)


## Its place is free for the next one, after a while.
func _leave_place(objCraft: AirportCraft) -> void:
	if objCraft.objPort != null and objCraft.intPlace >= 0:
		objCraft.objPort.arrFree[objCraft.intWhat][objCraft.intPlace] = clock() + _roll(resSettings.vc2ShipEmpty if objCraft.intWhat == AirportPlan.Kind.SHIP else resSettings.vc2Empty)
	objCraft.intPlace = -1


func _begin(intKind: int, objCraft: AirportCraft) -> void:
	_objPlan = AirportPlan.new()
	_objPlan.resSettings = resSettings
	_objPlan.intKind = intKind as AirportPlan.Kind
	_objPlan.intSeed = _objDice.randi()
	_objPlan.fltNow = clock() + 1.0
	for objOther: AirportCraft in arrCraft:
		if objOther.objMove != null and objOther != objCraft and not objOther.bolLeaving:
			_objPlan.arrOthers.append([objOther.objMove, objOther.fltStart])
	for objGiant: AirGiant in nodAir.arrGiants:
		if not arrCraft.any(func(objOwn: AirportCraft) -> bool: return objOwn.objGiant == objGiant):
			_objPlan.arrGiants.append(objGiant.kept())
	_objPlanFor = objCraft


func _send_off() -> void:
	_intPlanTask = WorkerThreadPool.add_task(_objPlan.run, false, "Plan a plane's move")


func _plan_in(objPort: Port, intKind: int, intPlace: int, bolUnderWay: bool) -> void:
	var objNew: AirportCraft = _new_craft(intKind, objPort, intPlace)
	_begin(intKind, objNew)
	_objPlan.objTo = objPort.objLines
	_objPlan.fltToX = AirportPlan.stand_x(objPort.objSite, intKind, intPlace)
	# The first ones since you came are already coming down.
	_objPlan.bolUnderWay = bolUnderWay or not _has_moves(objPort)
	_send_off()


func _has_moves(objPort: Port) -> bool:
	for objCraft: AirportCraft in arrCraft:
		if objCraft.objPort == objPort and objCraft.objMove != null:
			return true
	return false


func _plan_out(objCraft: AirportCraft) -> void:
	_begin(objCraft.intWhat, objCraft)
	_objPlan.objFrom = objCraft.objPort.objLines
	_objPlan.fltFromX = AirportPlan.stand_x(objCraft.objPort.objSite, objCraft.intWhat, objCraft.intPlace)
	if objCraft.intWhat == AirportPlan.Kind.SHIP:
		for objPort: Port in arrPorts:
			if objPort != objCraft.objPort and objPort.bolFilled and objPort.arrFree[AirportPlan.Kind.SHIP].size() > 0 and objPort.arrFree[AirportPlan.Kind.SHIP][0] < INF:
				_objPlan.objTo = objPort.objLines
				_objPlan.fltToX = AirportPlan.stand_x(objPort.objSite, AirportPlan.Kind.SHIP, 0)
	_send_off()


func _plan_past() -> void:
	var intWant: int = ceili(float(resSettings.intPassing) * nodAir.share() - 0.3)
	for objCraft: AirportCraft in arrCraft:
		if objCraft.objPort == null:
			intWant -= 1
	if intWant <= 0:
		_bolFirstPast = false
		return
	if not _bolFirstPast and clock() < _fltNextPast:
		return
	_fltNextPast = clock() + _objDice.randf_range(30.0, 150.0)
	_begin(AirportPlan.Kind.SHIP, _new_craft(AirportPlan.Kind.SHIP, null, -1))
	_objPlan.fltPastX = nodAir.camera_x()
	_objPlan.fltPastZ = nodAir.camera_z()
	_objPlan.bolUnderWay = _bolFirstPast
	_send_off()


func _take_plan() -> void:
	if _intPlanTask < 0 or not WorkerThreadPool.is_task_completed(_intPlanTask):
		return
	WorkerThreadPool.wait_for_task_completion(_intPlanTask)
	_intPlanTask = -1
	var objPlan: AirportPlan = _objPlan
	var objCraft: AirportCraft = _objPlanFor
	_objPlan = null
	_objPlanFor = null
	if objCraft.bolLeaving or objCraft.bolGone:
		return
	if objPlan.objMove == null:
		if objPlan.objFrom != null:
			objCraft.fltUntil = clock() + 15.0 # Later, then.
		else:
			objCraft.bolLeaving = true
			objCraft.bolGone = true
		return
	objCraft.start(objPlan.objMove, objPlan.fltStart)
	if objPlan.objFrom != null and objPlan.objTo != null:
		# It keeps its old place until it has left the ground, and has one at the airport it goes to from now on.
		for objPort: Port in arrPorts:
			if objPort.objLines == objPlan.objTo:
				_leave_place(objCraft)
				objCraft.objPort = objPort
				objCraft.intPlace = 0
				objPort.arrFree[AirportPlan.Kind.SHIP][0] = INF


# ---------------------------------------------------------------- you in their way

func _you() -> Vector3:
	var vc3You: Vector3 = nodAir.nodPlayer.body().global_position
	return Vector3(nodAir.nodOrigin.world_x(vc3You.x), vc3You.y, nodAir.nodOrigin.world_z(vc3You.z))


## Planes that roll stop for you, all at that airport, so nobody runs into anybody. Not if one is about to land or take off: the rest of its
## timetable can't wait. And not for ever: then it pushes you aside.
func _wait_for_you(objPort: Port, fltDelta: float) -> void:
	if not nodAir.nodPlayer.bolPlaying or far_from_you(objPort.objSite.fltX, objPort.objSite.fltZ) > 1500.0:
		objPort.fltWaited = 0.0
		return
	var vc3You: Vector3 = _you()
	var bolStop: bool = false
	for objCraft: AirportCraft in arrCraft:
		if objCraft.objPort != objPort or objCraft.objMove == null or objCraft.bolLeaving:
			continue
		var fltTime: float = objCraft.move_time(clock())
		if fltTime < 0.0:
			continue
		var vc3To: Vector3 = objCraft.trnAt.affine_inverse() * (vc3You - Vector3(objCraft.fltBaseX, 0.0, objCraft.fltBaseZ))
		if objCraft.intWhat == AirportPlan.Kind.SHIP:
			if objCraft.trnAt.origin.y > objPort.objSite.fltLevel + FLT_SHIP_WAITS and fltTime > objCraft.objFlight.fltDown and absf(vc3To.x) < 24.0 and absf(vc3To.z) < 44.0 and vc3To.y < 0.0:
				_delay(objCraft, fltDelta)
			continue
		if objCraft.is_up(clock()):
			if fltTime < objCraft.objMove.fltOn and objCraft.objMove.fltOn < INF:
				return
			continue
		if fltTime > objCraft.objMove.fltRunwayFrom and fltTime < objCraft.objMove.fltRunwayTo:
			return
		var fltFast: float = objCraft.objFlight.at(fltTime + 0.2).distance_to(objCraft.objFlight.at(fltTime)) * 5.0
		var fltAhead: float = vc3To.z if fltTime < _pushed(objCraft) else -vc3To.z
		bolStop = bolStop or (fltFast < 14.0 and fltAhead > -4.0 and fltAhead < FLT_AHEAD and absf(vc3To.x) < FLT_BESIDE and absf(vc3To.y) < 7.0)
	if not bolStop:
		objPort.fltWaited = maxf(objPort.fltWaited - fltDelta * 0.5, 0.0)
		return
	if objPort.fltWaited >= FLT_PATIENCE:
		return
	objPort.fltWaited += fltDelta
	for objCraft: AirportCraft in arrCraft:
		if objCraft.objPort == objPort and objCraft.objMove != null and not objCraft.is_up(clock()):
			_delay(objCraft, fltDelta)


## Until when a plane that leaves is pushed backwards.
func _pushed(objCraft: AirportCraft) -> float:
	return 0.0 if objCraft.objMove.fltOff == INF else objCraft.objFlight.fltDown


func _delay(objCraft: AirportCraft, fltDelta: float) -> void:
	objCraft.fltStart += fltDelta
	objCraft.objGiant.fltStart = objCraft.fltStart


# ---------------------------------------------------------------- each frame

func _move(objCraft: AirportCraft, fltDelta: float) -> void:
	var fltTime: float = 0.0
	var bolTurns: bool = false
	if objCraft.objMove != null:
		fltTime = objCraft.move_time(clock())
		var fltLong: float = objCraft.objFlight.seconds()
		objCraft.trnAt = objCraft.objFlight.placed(clampf(fltTime, 0.0, fltLong))
		bolTurns = fltTime > -6.0
		if objCraft.intPlace >= 0 and objCraft.objMove.fltOff < INF and fltTime > objCraft.objMove.fltOff and objCraft.objMove.fltOn == INF:
			_leave_place(objCraft)
		if fltTime >= fltLong:
			if objCraft.objMove.fltOn < INF:
				objCraft.stand(objCraft.objPort.objLines, AirportPlan.stand_x(objCraft.objPort.objSite, objCraft.intWhat, objCraft.intPlace))
				objCraft.fltUntil = clock() + _roll(_stay(objCraft.intWhat))
			else:
				objCraft.bolLeaving = true
	elif objCraft.objPort == null or (objCraft.fltUntil == 0.0 and not objCraft.bolLeaving):
		objCraft.bolGone = objCraft.bolLeaving
		return # Still being planned.
	# Left behind by a jump across the map.
	if objCraft.objPort == null and far_from_you(objCraft.fltBaseX + objCraft.trnAt.origin.x, objCraft.fltBaseZ + objCraft.trnAt.origin.z) > AirportPlan.FLT_SHIP_FAR * 1.6:
		objCraft.bolLeaving = true
	objCraft.fltShown = move_toward(objCraft.fltShown, 1.0 if not objCraft.bolLeaving and _is_there(objCraft, fltTime) else 0.0, fltDelta / FLT_FADE)
	objCraft.bolGone = objCraft.bolLeaving and objCraft.fltShown <= 0.0
	objCraft.fltSpin = move_toward(objCraft.fltSpin, 1.0 if bolTurns else 0.0, fltDelta * 0.2)
	objCraft.fltBlades = fposmod(objCraft.fltBlades + objCraft.fltSpin * nodAir.resSettings.fltBladeTurns * fltDelta, 1.0)
	if objCraft.fltShown > 0.0:
		nodDraw.show_craft(objCraft)


## Before its move from far away begins it isn't, nor on the ground where the city isn't built.
func _is_there(objCraft: AirportCraft, fltTime: float) -> bool:
	if objCraft.objMove != null and fltTime < 0.0 and objCraft.objMove.fltOff == INF:
		return false
	var fltFar: float = far_from_you(objCraft.fltBaseX + objCraft.trnAt.origin.x, objCraft.fltBaseZ + objCraft.trnAt.origin.z)
	if fltFar < nodAir.nodStreamer.fltRing - FLT_EDGE:
		return true
	return fltFar < FarLook.reach() and (objCraft.objPort == null or objCraft.trnAt.origin.y > objCraft.objPort.objSite.fltLevel + FLT_LOW)
