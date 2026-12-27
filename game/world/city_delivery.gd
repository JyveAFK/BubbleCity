class_name CityDelivery
extends Node
## Test deliveries (M6): a few random real addresses near you, numbered on the maps, so there is
## something to look up on the phone before there is a game. Click one on a map to be shown the
## way (CityWaypoint). Getting to its door delivers it, and another takes its place.
##
## With World.bolDebugTools on, G also picks a new one and sets the way to it.
## The delivery game's own missions go here later: the maps only read arrJobs.

## How many there are at a time (0: none).
const INT_JOBS: int = 3
## How far away an address may be, metres.
const FLT_NEAR: float = 250.0
const FLT_FAR: float = 1500.0
## This close to the door you have arrived, metres (along the ground, and up or down).
const FLT_ARRIVE: float = 4.0
const FLT_ARRIVE_UP: float = 6.0
## Further away than this (a teleport, or a long flight) one is dropped, metres.
const FLT_GIVE_UP: float = 4000.0
## Seconds before looking for the next, and where there were none (out in the country).
const FLT_NEXT: float = 1.0
const FLT_NONE: float = 15.0

var objLayout: CityLayout
var nodOrigin: CityOrigin
var nodCamera: Node3D
var nodStreamer: CityStreamer
var nodPlayer: CityPlayer
var nodWaypoint: CityWaypoint
## While it waits at the end of a shift there are no new orders. Null: always open.
var nodClock: NightClock

## The deliveries by number (the first is 1 on the maps); null where one is still being found.
var arrJobs: Array[CityAddresses.Address] = []
var fltWait: float = FLT_NEXT
var intTask: int = -1
## Which number the worker is finding an address for, and whether to set the way to it (G).
var intFor: int = 0
var bolGo: bool = false
var objMutex: Mutex = Mutex.new()
var objFound: CityAddresses.Address = null


func setup(objLayoutIn: CityLayout, nodOriginIn: CityOrigin, nodCameraIn: Node3D, nodStreamerIn: CityStreamer, nodPlayerIn: CityPlayer, nodWaypointIn: CityWaypoint) -> void:
	objLayout = objLayoutIn
	nodOrigin = nodOriginIn
	nodCamera = nodCameraIn
	nodStreamer = nodStreamerIn
	nodPlayer = nodPlayerIn
	nodWaypoint = nodWaypointIn
	arrJobs.resize(INT_JOBS)


## G: a new random address near you in place of number 1, and the way to it.
func pick() -> void:
	if intTask >= 0 or arrJobs.is_empty():
		return
	_drop(0)
	nodPlayer.say("Finding an address...", 10.0)
	_start(0, true)


func _process(fltDelta: float) -> void:
	if objLayout == null:
		return
	if intTask >= 0 and WorkerThreadPool.is_task_completed(intTask):
		WorkerThreadPool.wait_for_task_completion(intTask)
		intTask = -1
		_finish()
	_check_doors()
	fltWait -= fltDelta
	# Not while the first ring is being built: that has the workers busy enough.
	if intTask >= 0 or fltWait > 0.0 or not nodStreamer.first_ring_ready():
		return
	fltWait = FLT_NEXT
	if nodClock != null and nodClock.bolWaiting:
		return
	var intFree: int = arrJobs.find(null)
	if intFree >= 0:
		_start(intFree, false)


## Delivers at a door you have got to, and drops the ones left far behind.
func _check_doors() -> void:
	var fltX: float = nodOrigin.world_x(nodCamera.global_position.x)
	var fltZ: float = nodOrigin.world_z(nodCamera.global_position.z)
	for intI: int in range(arrJobs.size()):
		var objJob: CityAddresses.Address = arrJobs[intI]
		if objJob == null:
			continue
		var fltAway: float = Vector2(objJob.fltX - fltX, objJob.fltZ - fltZ).length()
		if fltAway > FLT_GIVE_UP:
			_drop(intI)
		# The camera trails a few metres behind you.
		elif nodPlayer.bolPlaying and not nodPlayer.bolWaiting and fltAway < FLT_ARRIVE + 4.0 \
				and absf(nodCamera.global_position.y - CityGen.ground_height(objJob.fltX, objJob.fltZ)) < FLT_ARRIVE_UP:
			nodPlayer.say("Delivered: %s" % objJob.strAddress, 6.0)
			_drop(intI)


func _drop(intWhich: int) -> void:
	if arrJobs[intWhich] != null and nodWaypoint.target() == arrJobs[intWhich]:
		nodWaypoint.clear()
	arrJobs[intWhich] = null


func _start(intWhich: int, bolGoThere: bool) -> void:
	intFor = intWhich
	bolGo = bolGoThere
	objFound = null
	var fltX: float = nodOrigin.world_x(nodCamera.global_position.x)
	var fltZ: float = nodOrigin.world_z(nodCamera.global_position.z)
	intTask = WorkerThreadPool.add_task(_work.bind(CityWaypoint.ready_layouts(nodStreamer), fltX, fltZ, randi()), false, "Delivery address")


## On a worker thread.
func _work(dicReady: Dictionary[Vector2i, CityCellData], fltX: float, fltZ: float, intRoll: int) -> void:
	var objAddress: CityAddresses.Address = _random_address(dicReady, fltX, fltZ, intRoll)
	objMutex.lock()
	objFound = objAddress
	objMutex.unlock()


## An address FLT_NEAR to FLT_FAR away, from a few tries at random spots; null if there is no
## city round here.
func _random_address(dicReady: Dictionary[Vector2i, CityCellData], fltX: float, fltZ: float, intRoll: int) -> CityAddresses.Address:
	for intTry: int in range(24):
		var fltAngle: float = CitySettings.rand01([intRoll, intTry, 1]) * TAU
		var fltFar: float = lerpf(FLT_NEAR, FLT_FAR, CitySettings.rand01([intRoll, intTry, 2]))
		var vc2iCell: Vector2i = objLayout.cell_at(fltX + cos(fltAngle) * fltFar, fltZ + sin(fltAngle) * fltFar)
		if not objLayout.cell_builds(vc2iCell):
			continue
		if not dicReady.has(vc2iCell):
			dicReady[vc2iCell] = objLayout.make_cell(vc2iCell)
		var objAddress: CityAddresses.Address = CityAddresses.pick(dicReady[vc2iCell], CitySettings.hash_ints([intRoll, intTry, 3]))
		if objAddress != null and Vector2(objAddress.fltX - fltX, objAddress.fltZ - fltZ).length() > FLT_NEAR * 0.5:
			return objAddress
	return null


func _finish() -> void:
	objMutex.lock()
	var objNew: CityAddresses.Address = objFound
	objFound = null
	objMutex.unlock()
	if objNew == null:
		fltWait = FLT_NONE
		if bolGo:
			nodPlayer.say("No addresses near here", 4.0)
		return
	arrJobs[intFor] = objNew
	if bolGo:
		nodWaypoint.go_to(objNew)
		nodPlayer.say("Deliver to %s, %s" % [objNew.strAddress, objNew.strDistrict], 12.0)
	print("[CityDelivery] %d: %s (%s) at %.1f, %.1f" % [intFor + 1, objNew.strAddress, objNew.id(), objNew.fltX, objNew.fltZ])


func _exit_tree() -> void:
	if intTask >= 0:
		WorkerThreadPool.wait_for_task_completion(intTask)
		intTask = -1
