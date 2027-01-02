class_name FerryBoats
extends Node3D
## The ferries running: finds their lines on a worker thread (CityFerries), then sails the boats by the timetables and keeps
## the boards at the landings. Without a ferry in this city it does nothing.
##
## Each line's clock is the game's own time: it stops when the game is paused, so nobody misses a boat in a menu. It also
## waits while you are on a boat's ramp as that is about to go up (waiting).
##
## For a game: boat_at, holds, landing_near and closes_in say what to tell whoever rides along; route_of and way_left where a boat goes.

## You are in the way of the ramp: it waits for you to go on or off.
signal waiting

## At each stop, seconds: the ramp is down for 9 less (FerryBoat).
const FLT_STAY: float = 69.0
const FLT_STAY_SMALL: float = 39.0
const FLT_BOARD_SEEN: float = 350.0


## A line under way.
class Running:
	extends RefCounted
	var objRoute: CityFerries.Route
	var fltClock: float = 0.0
	var arrBoats: Array[FerryBoat] = []
	var bolWaits: bool = false


## The board over a landing's ramp.
class Board:
	extends RefCounted
	var objLanding: CityFerries.Landing
	var nodSign: Node3D
	var nodTime: Label3D


var objLayout: CityLayout
var objFerries: CityFerries
var nodPlayer: Rider
var nodOrigin: CityOrigin
var nodCamera: Camera3D
var arrRunning: Array[Running] = []
var arrBoats: Array[FerryBoat] = []
var _intTask: int = -1
var _arrBoards: Array[Board] = []
var _fltBoardWait: float = 0.0


func setup(objLayoutIn: CityLayout, nodOriginIn: CityOrigin, nodCameraIn: Camera3D, nodPlayerIn: Rider) -> void:
	objLayout = objLayoutIn
	objFerries = objLayout.objFerries
	nodOrigin = nodOriginIn
	nodCamera = nodCameraIn
	nodPlayer = nodPlayerIn
	process_physics_priority = -10 # A deck has moved before anybody on it does.
	nodOrigin.origin_shifted.connect(func(_vc3Offset: Vector3) -> void: _place_signs())
	_intTask = WorkerThreadPool.add_task(objFerries.make_ready, false, "Find the ferries")


func _exit_tree() -> void:
	if _intTask >= 0:
		objFerries.bolStop = true
		WorkerThreadPool.wait_for_task_completion(_intTask)
		_intTask = -1


## The lines are known: their boats and boards.
func _begin() -> void:
	if objFerries.arrRoutes.is_empty():
		set_process(false)
		set_physics_process(false)
		return
	for objRoute: CityFerries.Route in objFerries.arrRoutes:
		var objRun: Running = Running.new()
		objRun.objRoute = objRoute
		objRoute.objLine.fltStay = FLT_STAY_SMALL if objRoute.bolSmall else FLT_STAY
		for intI: int in range(objRoute.objLine.intCraft):
			var nodBoat: FerryBoat = FerryBoat.new()
			nodBoat.name = "Ferry%d" % arrBoats.size()
			add_child(nodBoat)
			nodBoat.setup(nodPlayer, nodOrigin, objRoute.objLine, intI, SmallFerry.new() if objRoute.bolSmall else FerryHull.new(), objRun.fltClock)
			objRun.arrBoats.append(nodBoat)
			arrBoats.append(nodBoat)
		arrRunning.append(objRun)
		for objLanding: CityFerries.Landing in objRoute.arrLandings:
			_add_board(objLanding)
	_place_signs()


## On the frame over the boats' ramp, for whoever comes from the land.
func _add_board(objLanding: CityFerries.Landing) -> void:
	var objBoard: Board = Board.new()
	objBoard.objLanding = objLanding
	objBoard.nodSign = Node3D.new()
	objBoard.nodSign.name = "Board%d" % _arrBoards.size()
	add_child(objBoard.nodSign)
	if objLanding.objRoute.bolSmall:
		BoardSign.words(objBoard.nodSign, "ISLAND FERRY", Vector3(0.0, 4.75, 0.0), 75, 0.0)
		BoardSign.words(objBoard.nodSign, "", Vector3(0.0, 3.95, 0.35), 42, 0.0)
	else:
		BoardSign.words(objBoard.nodSign, "FERRY", Vector3(0.0, FerryMesh.FLT_GATE + 2.3, 0.0), 220, 0.0)
		BoardSign.words(objBoard.nodSign, "", Vector3(0.0, FerryMesh.FLT_GATE + 0.4, 0.5), 90, 0.0)
	objBoard.nodTime = objBoard.nodSign.get_child(objBoard.nodSign.get_child_count() - 1) as Label3D
	_arrBoards.append(objBoard)


func _place_signs() -> void:
	for objBoard: Board in _arrBoards:
		var vc2Out: Vector2 = objBoard.objLanding.vc2Out
		var vc2At: Vector2 = objBoard.objLanding.vc2End - vc2Out * 0.6
		objBoard.nodSign.transform = Transform3D(Basis.looking_at(Vector3(vc2Out.x, 0.0, vc2Out.y)),
			Vector3(nodOrigin.scene_x(vc2At.x), CityBuildings.Y_DECK, nodOrigin.scene_z(vc2At.y)))


func _process(fltDelta: float) -> void:
	if _intTask >= 0:
		if not WorkerThreadPool.is_task_completed(_intTask):
			return
		WorkerThreadPool.wait_for_task_completion(_intTask)
		_intTask = -1
		_begin()
		return
	_fltBoardWait -= fltDelta
	if _fltBoardWait > 0.0:
		return
	_fltBoardWait = 0.25
	for objBoard: Board in _arrBoards:
		objBoard.nodSign.visible = objBoard.nodSign.global_position.distance_to(nodCamera.global_position) < FLT_BOARD_SEEN
		if objBoard.nodSign.visible:
			objBoard.nodTime.text = "Leaves in %s" % clock_text(closes_in(objBoard.objLanding))


func _physics_process(fltDelta: float) -> void:
	for objRun: Running in arrRunning:
		var bolWaits: bool = _must_wait(objRun, fltDelta)
		if bolWaits and not objRun.bolWaits:
			waiting.emit()
		objRun.bolWaits = bolWaits
		if not bolWaits:
			objRun.fltClock += fltDelta
		for nodBoat: FerryBoat in objRun.arrBoats:
			nodBoat.tick(objRun.fltClock)


## Whether you are on the ramp of a boat that would pull it up now.
func _must_wait(objRun: Running, fltDelta: float) -> bool:
	if not nodPlayer.bolPlaying or nodPlayer.bolRiding or nodPlayer.bolWaiting or nodPlayer.body() == null:
		return false
	for nodBoat: FerryBoat in objRun.arrBoats:
		if nodBoat.is_open() and nodBoat.closes_in() <= fltDelta and nodBoat.is_on_ramp(nodPlayer.body().global_position, nodPlayer.half().y):
			return true
	return false


# ---------------------------------------------------------------- for a game

func has_line() -> bool:
	return not arrBoats.is_empty()


## The boat a scene position is on board of, or null.
func boat_at(vc3At: Vector3) -> FerryBoat:
	for nodBoat: FerryBoat in arrBoats:
		if nodBoat.is_aboard(vc3At):
			return nodBoat
	return null


## Whether a boat holds a vehicle there in its place: it is under way, or about to be.
func holds(vc3At: Vector3) -> bool:
	return arrBoats.any(func(nodBoat: FerryBoat) -> bool: return nodBoat.holds(vc3At))


## The landing a scene position is on or right by, or null.
func landing_near(vc3At: Vector3, fltReach: float = 12.0) -> CityFerries.Landing:
	if absf(vc3At.y) > 12.0:
		return null
	var vc2At: Vector2 = Vector2(nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z))
	for objRun: Running in arrRunning:
		for objLanding: CityFerries.Landing in objRun.objRoute.arrLandings:
			var vc2Rel: Vector2 = vc2At - objLanding.vc2End
			var fltIn: float = -vc2Rel.dot(objLanding.vc2Out)
			if fltIn > -2.0 and fltIn < objLanding.objPier.fltLength + fltReach \
					and absf(vc2Rel.dot(Vector2(-objLanding.vc2Out.y, objLanding.vc2Out.x))) < objLanding.objPier.fltWidth * 0.5 + 1.0:
				return objLanding
	return null


func _running(objRoute: CityFerries.Route) -> Running:
	for objRun: Running in arrRunning:
		if objRun.objRoute == objRoute:
			return objRun
	return null


func route_of(nodBoat: FerryBoat) -> CityFerries.Route:
	for objRun: Running in arrRunning:
		if nodBoat in objRun.arrBoats:
			return objRun.objRoute
	return null


## The rest of a boat's way to its next stop, from where it is, world metres.
func way_left(nodBoat: FerryBoat) -> PackedVector2Array:
	var pckWay: PackedVector2Array = nodBoat.objLine.arrLegs[nodBoat.objSpot.intStop].pckPoints
	var intNearest: int = 0
	for intI: int in range(pckWay.size()):
		if pckWay[intI].distance_squared_to(nodBoat.objSpot.vc2At) < pckWay[intNearest].distance_squared_to(nodBoat.objSpot.vc2At):
			intNearest = intI
	return pckWay.slice(intNearest)


## Seconds until the ramp of the next boat to leave a landing goes up.
func closes_in(objLanding: CityFerries.Landing) -> float:
	var objLine: TransitLine = objLanding.objRoute.objLine
	var fltOut: float = objLine.until_leaves(objLanding.intStop, _running(objLanding.objRoute).fltClock) - FerryBoat.FLT_CLOSES
	return fltOut if fltOut > 0.0 else fltOut + objLine.period() / float(objLine.intCraft)


## Moves the line's clock on so that a boat's ramp goes up at a landing in this many seconds (at most a boat's stay or so): for trying it out.
func leave_in(objLanding: CityFerries.Landing, fltSeconds: float) -> void:
	_running(objLanding.objRoute).fltClock += closes_in(objLanding) - fltSeconds


static func clock_text(fltSeconds: float) -> String:
	var intSeconds: int = maxi(ceili(fltSeconds), 0)
	@warning_ignore("integer_division")
	return "%d:%02d" % [intSeconds / 60, intSeconds % 60]
