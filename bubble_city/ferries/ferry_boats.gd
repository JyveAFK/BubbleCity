class_name FerryBoats
extends Node3D
## The car ferry running: finds the line on a worker thread (CityFerries), then sails its boats by the timetable and keeps
## the boards at the port and the dock. Without a ferry in this city it does nothing.
##
## The line's clock is the game's own time: it stops when the game is paused, so nobody misses a boat in a menu. It also
## waits while you are on a boat's ramp as that is about to go up (waiting).
##
## For a game: boat_at, holds, landing_near and closes_in say what to tell whoever rides along.

## You are in the way of the ramp: it waits for you to go on or off.
signal waiting

const FLT_STAY: float = 69.0
const FLT_BOARD_SEEN: float = 350.0

var objLayout: CityLayout
var objFerries: CityFerries
var nodPlayer: Rider
var nodOrigin: CityOrigin
var nodCamera: Camera3D
var fltClock: float = 0.0
var arrBoats: Array[FerryBoat] = []
var _intTask: int = -1
var _bolWaits: bool = false
var _arrSigns: Array[Node3D] = []
var _arrBoards: Array[Label3D] = []
var _fltBoardWait: float = 0.0


func setup(objLayoutIn: CityLayout, nodOriginIn: CityOrigin, nodCameraIn: Camera3D, nodPlayerIn: Rider) -> void:
	objLayout = objLayoutIn
	objFerries = objLayout.objFerries
	nodOrigin = nodOriginIn
	nodCamera = nodCameraIn
	nodPlayer = nodPlayerIn
	process_physics_priority = -10 # A deck has moved before anybody on it does.
	nodOrigin.origin_shifted.connect(func(_vc3Offset: Vector3) -> void: _place_signs())
	_intTask = WorkerThreadPool.add_task(objFerries.make_ready, false, "Find the ferry")


func _exit_tree() -> void:
	if _intTask >= 0:
		objFerries.bolStop = true
		WorkerThreadPool.wait_for_task_completion(_intTask)
		_intTask = -1


## The line is known: its boats and boards.
func _begin() -> void:
	if objFerries.objLine == null:
		set_process(false)
		set_physics_process(false)
		return
	objFerries.objLine.fltStay = FLT_STAY
	for intI: int in range(objFerries.objLine.intCraft):
		var nodBoat: FerryBoat = FerryBoat.new()
		nodBoat.name = "Ferry%d" % intI
		add_child(nodBoat)
		nodBoat.setup(nodPlayer, nodOrigin, objFerries.objLine, intI, fltClock)
		arrBoats.append(nodBoat)
	for objLanding: CityFerries.Landing in objFerries.arrLandings:
		var nodSign: Node3D = Node3D.new()
		nodSign.name = "Board%d" % _arrSigns.size()
		add_child(nodSign)
		# On the frame over the boats' ramp, for whoever comes from the land.
		BoardSign.words(nodSign, "FERRY", Vector3(0.0, FerryMesh.FLT_GATE + 2.3, 0.0), 220, 0.0)
		BoardSign.words(nodSign, "", Vector3(0.0, FerryMesh.FLT_GATE + 0.4, 0.5), 90, 0.0)
		_arrBoards.append(nodSign.get_child(nodSign.get_child_count() - 1) as Label3D)
		_arrSigns.append(nodSign)
	_place_signs()


func _place_signs() -> void:
	for intI: int in range(_arrSigns.size()):
		var objLanding: CityFerries.Landing = objFerries.arrLandings[intI]
		var vc2At: Vector2 = objLanding.vc2End - objLanding.vc2Out * 0.6
		_arrSigns[intI].transform = Transform3D(Basis.looking_at(Vector3(objLanding.vc2Out.x, 0.0, objLanding.vc2Out.y)),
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
	for intI: int in range(_arrSigns.size()):
		_arrSigns[intI].visible = _arrSigns[intI].global_position.distance_to(nodCamera.global_position) < FLT_BOARD_SEEN
		_arrBoards[intI].text = "Leaves in %s" % clock_text(closes_in(intI))


func _physics_process(fltDelta: float) -> void:
	if arrBoats.is_empty():
		return
	var bolWaits: bool = _must_wait(fltDelta)
	if bolWaits and not _bolWaits:
		waiting.emit()
	_bolWaits = bolWaits
	if not bolWaits:
		fltClock += fltDelta
	for nodBoat: FerryBoat in arrBoats:
		nodBoat.tick(fltClock)


## Whether you are on the ramp of a boat that would pull it up now.
func _must_wait(fltDelta: float) -> bool:
	if not nodPlayer.bolPlaying or nodPlayer.bolRiding or nodPlayer.bolWaiting or nodPlayer.body() == null:
		return false
	for nodBoat: FerryBoat in arrBoats:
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


## Which landing (0 the port, 1 the dock) a scene position is on or right by, or -1.
func landing_near(vc3At: Vector3, fltReach: float = 12.0) -> int:
	if arrBoats.is_empty():
		return -1
	var vc2At: Vector2 = Vector2(nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z))
	for intI: int in range(objFerries.arrLandings.size()):
		var objLanding: CityFerries.Landing = objFerries.arrLandings[intI]
		var vc2Rel: Vector2 = vc2At - objLanding.vc2End
		var fltIn: float = -vc2Rel.dot(objLanding.vc2Out)
		if fltIn > -2.0 and fltIn < objLanding.objPier.fltLength + fltReach \
				and absf(vc2Rel.dot(Vector2(-objLanding.vc2Out.y, objLanding.vc2Out.x))) < objLanding.objPier.fltWidth * 0.5 + 1.0 and absf(vc3At.y) < 12.0:
			return intI
	return -1


## Seconds until the ramp of the next boat to leave a landing goes up.
func closes_in(intLanding: int) -> float:
	var fltOut: float = objFerries.objLine.until_leaves(intLanding, fltClock) - FerryBoat.FLT_CLOSES
	return fltOut if fltOut > 0.0 else fltOut + objFerries.objLine.period() / float(objFerries.objLine.intCraft)


## Moves the clock on so that a boat's ramp goes up at a landing in this many seconds (at most FLT_STAY or so): for trying it out.
func leave_in(intLanding: int, fltSeconds: float) -> void:
	fltClock += closes_in(intLanding) - fltSeconds


static func clock_text(fltSeconds: float) -> String:
	var intSeconds: int = maxi(ceili(fltSeconds), 0)
	@warning_ignore("integer_division")
	return "%d:%02d" % [intSeconds / 60, intSeconds % 60]
