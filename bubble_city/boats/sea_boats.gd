class_name SeaBoats
extends Node3D
## The boats in the background (Jyve, 2027-01-02): a few in view wherever there is open water, each going round and round far out (BoatRounds),
## with its lights on. Their designs come from the BoatFleet; without one there are none. They never land and nobody rides them, but the
## nearest are solid. Like the ferries, they stop when the game is paused.

## Drawn up to this far away, if the city and its water are, and fading in over the last of it, metres.
const FLT_SEEN: float = 3500.0
const FLT_FADE: float = 200.0
## Of each design at a time.
const INT_MOST: int = 24
## The nearest, up to this far from the camera, are solid.
const INT_BODIES: int = 2
const FLT_SOLID: float = 160.0
## Seconds between two looks at which squares are near.
const FLT_LOOK: float = 1.0
## How much they rock, radians, and how far they rise and fall, metres: less for the longer ones.
const FLT_ROCK: float = 0.5
const FLT_HEAVE: float = 0.12


class Design:
	extends RefCounted
	var mmsAll: MultiMesh
	var intShown: int = 0
	var fltLong: float = 10.0
	## From the small ferry's foam to this one's: as wide and long as its hull, and where that is.
	var trnWash: Transform3D = Transform3D.IDENTITY
	var arrSolid: Array[AABB] = []


class Body:
	extends RefCounted
	var nodBody: AnimatableBody3D
	var objRound: BoatRounds.Round = null


var objLayout: CityLayout
var nodOrigin: CityOrigin
var nodCamera: Camera3D
var nodStreamer: CityStreamer
var objRounds: BoatRounds
var fltClock: float = 0.0
## By square: its round, or null.
var dicRounds: Dictionary[Vector2i, BoatRounds.Round] = {}
var _arrDesigns: Array[Design] = []
var _mmsWash: MultiMesh
var _arrBodies: Array[Body] = []
var _intTask: int = -1
var _bolStop: bool = false
## What the task works on, and finds.
var _arrTodo: Array[Vector2i] = []
var _arrFound: Array[BoatRounds.Round] = []
var _fltWait: float = 0.0
var _bolShifted: bool = false
var _fltWater: float = 0.0


func setup(objLayoutIn: CityLayout, nodOriginIn: CityOrigin, nodCameraIn: Camera3D, nodStreamerIn: CityStreamer) -> void:
	objLayout = objLayoutIn
	nodOrigin = nodOriginIn
	nodCamera = nodCameraIn
	nodStreamer = nodStreamerIn
	objRounds = BoatRounds.new(objLayout)
	_fltWater = objLayout.objRegion.resPreset.fltWaterLevel
	# The giant sea wall runs out where they would sail.
	if BoatFleet.objNow.count() == 0 or objLayout.objWalls.objSeaWall.enabled():
		set_process(false)
		set_physics_process(false)
		return
	var matBoat: ShaderMaterial = CarLook.make_car_material()
	for intI: int in range(BoatFleet.objNow.count()):
		var objDesign: Design = Design.new()
		var mshBoat: ArrayMesh = BoatFleet.objNow.mesh(intI, matBoat)
		objDesign.mmsAll = _add_copies(mshBoat, INT_MOST, null)
		objDesign.fltLong = mshBoat.get_aabb().size.z
		objDesign.trnWash = _wash_for(BoatFleet.objNow.hull(intI), mshBoat.get_aabb())
		objDesign.arrSolid = BoatFleet.objNow.solid(intI)
		_arrDesigns.append(objDesign)
	_mmsWash = _add_copies(SmallFerry.new().wash(), INT_MOST * 2, CityChunk.matBlockout)
	for intI: int in range(INT_BODIES):
		var objBody: Body = Body.new()
		objBody.nodBody = AnimatableBody3D.new()
		objBody.nodBody.sync_to_physics = false
		objBody.nodBody.collision_layer = FerryBoat.INT_LAYER
		objBody.nodBody.collision_mask = 0
		add_child(objBody.nodBody)
		_arrBodies.append(objBody)
	nodOrigin.origin_shifted.connect(func(_vc3Offset: Vector3) -> void: _bolShifted = true)


static func _wash_for(aabHull: AABB, aabMesh: AABB) -> Transform3D:
	var aabOf: AABB = aabHull if aabHull.has_surface() else aabMesh
	var vc3Mid: Vector3 = aabOf.get_center()
	return Transform3D(Basis.from_scale(Vector3(aabOf.size.x / (SmallFerry.FLT_SIDE * 2.0), 1.0, aabOf.size.z / (SmallFerry.FLT_HALF * 2.0))), Vector3(vc3Mid.x, 0.07, vc3Mid.z))


func _add_copies(mshOf: Mesh, intMost: int, matOver: Material) -> MultiMesh:
	var nodCopies: MultiMeshInstance3D = MultiMeshInstance3D.new()
	nodCopies.multimesh = CarLook.make_copies(mshOf, intMost)
	nodCopies.multimesh.visible_instance_count = 0
	nodCopies.material_override = matOver
	nodCopies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# They are all over the sea, and move with the origin.
	nodCopies.custom_aabb = AABB(Vector3.ONE * -50000.0, Vector3.ONE * 100000.0)
	add_child(nodCopies)
	return nodCopies.multimesh


func _exit_tree() -> void:
	_bolStop = true
	_end_task()


func _end_task() -> void:
	if _intTask >= 0:
		WorkerThreadPool.wait_for_task_completion(_intTask)
		_intTask = -1


func _camera_at() -> Vector2:
	return Vector2(nodOrigin.world_x(nodCamera.global_position.x), nodOrigin.world_z(nodCamera.global_position.z))


## How far off they are seen now: there is no water beyond the built ring.
func seen() -> float:
	return clampf(nodStreamer.fltRing - 100.0, 300.0, FLT_SEEN)


# ---------------------------------------------------------------- which are near

## Finds the rounds of the squares that have come near, on a worker thread, a batch at a time. Not before the ferries' ways are known.
func _look() -> void:
	if _intTask >= 0:
		if not WorkerThreadPool.is_task_completed(_intTask):
			return
		_end_task()
		for intI: int in range(_arrFound.size()):
			dicRounds[_arrTodo[intI]] = _arrFound[intI]
	if not objLayout.objFerries.is_ready():
		return
	_arrTodo.clear()
	_arrFound.clear()
	var vc2Eye: Vector2 = _camera_at()
	var intReach: int = ceili(seen() / BoatRounds.FLT_SQUARE)
	var vc2iHere: Vector2i = Vector2i((vc2Eye / BoatRounds.FLT_SQUARE).floor())
	for intZ: int in range(-intReach, intReach + 1):
		for intX: int in range(-intReach, intReach + 1):
			if not dicRounds.has(vc2iHere + Vector2i(intX, intZ)):
				_arrTodo.append(vc2iHere + Vector2i(intX, intZ))
	# Those left far behind are found again if need be.
	for vc2iSquare: Vector2i in dicRounds.keys():
		if maxi(absi(vc2iSquare.x - vc2iHere.x), absi(vc2iSquare.y - vc2iHere.y)) > intReach + 2:
			dicRounds.erase(vc2iSquare)
	if not _arrTodo.is_empty():
		_intTask = WorkerThreadPool.add_task(_find_all, false, "Find the boats' rounds")


func _find_all() -> void:
	for vc2iSquare: Vector2i in _arrTodo:
		if _bolStop:
			return
		_arrFound.append(objRounds.find(vc2iSquare))


# ---------------------------------------------------------------- every frame

func _process(fltDelta: float) -> void:
	_fltWait -= fltDelta
	if _fltWait <= 0.0:
		_fltWait = FLT_LOOK
		_look()
	fltClock += fltDelta
	for objDesign: Design in _arrDesigns:
		objDesign.intShown = 0
	var vc2Eye: Vector2 = _camera_at()
	var fltSeen: float = seen()
	var intWash: int = 0
	for objRound: BoatRounds.Round in dicRounds.values():
		if objRound == null:
			continue
		var fltFar: float = objRound.at(fltClock)[0].distance_to(vc2Eye)
		var objDesign: Design = _arrDesigns[objRound.intDesign]
		if fltFar > fltSeen or objDesign.intShown >= INT_MOST:
			continue
		var trnAt: Transform3D = place(objRound)
		objDesign.mmsAll.set_instance_transform(objDesign.intShown, trnAt * _rocking(objRound, objDesign))
		objDesign.mmsAll.set_instance_custom_data(objDesign.intShown, Color(0.0, 0.0, clampf((fltSeen - fltFar) / FLT_FADE, 0.0, 1.0), 0.0))
		objDesign.intShown += 1
		if intWash < _mmsWash.instance_count and fltFar < fltSeen * 0.6:
			_mmsWash.set_instance_transform(intWash, trnAt * objDesign.trnWash)
			intWash += 1
	for objDesign: Design in _arrDesigns:
		objDesign.mmsAll.visible_instance_count = objDesign.intShown
	_mmsWash.visible_instance_count = intWash


## Where a boat is in the scene now.
func place(objRound: BoatRounds.Round) -> Transform3D:
	var pckAt: PackedVector2Array = objRound.at(fltClock)
	return Transform3D(Basis.looking_at(Vector3(pckAt[1].x, 0.0, pckAt[1].y)), Vector3(nodOrigin.scene_x(pckAt[0].x), _fltWater, nodOrigin.scene_z(pckAt[0].y)))


func _rocking(objRound: BoatRounds.Round, objDesign: Design) -> Transform3D:
	var fltTime: float = fltClock * 1.1 + objRound.fltFrom
	var fltMuch: float = FLT_ROCK / maxf(objDesign.fltLong, 6.0)
	return Transform3D(Basis.from_euler(Vector3(sin(fltTime * 0.83) * fltMuch * 0.5, 0.0, sin(fltTime) * fltMuch)), Vector3(0.0, sin(fltTime * 0.61) * FLT_HEAVE, 0.0))


# ---------------------------------------------------------------- what is solid

func _physics_process(_fltDelta: float) -> void:
	var vc2Eye: Vector2 = _camera_at()
	for objBody: Body in _arrBodies:
		if objBody.objRound != null and objBody.objRound.at(fltClock)[0].distance_to(vc2Eye) > FLT_SOLID * 1.2:
			_give(objBody, null)
	for objRound: BoatRounds.Round in dicRounds.values():
		if objRound == null or objRound.at(fltClock)[0].distance_to(vc2Eye) > FLT_SOLID or _arrBodies.any(func(objBody: Body) -> bool: return objBody.objRound == objRound):
			continue
		for objBody: Body in _arrBodies:
			if objBody.objRound == null:
				_give(objBody, objRound)
				break
	for objBody: Body in _arrBodies:
		if objBody.objRound != null:
			objBody.nodBody.transform = place(objBody.objRound)
			# Moved across the map in one step it would hit like a train.
			objBody.nodBody.process_mode = Node.PROCESS_MODE_DISABLED if _bolShifted else Node.PROCESS_MODE_INHERIT
	_bolShifted = false


## Makes a body the shape of a round's boat, or of nothing.
func _give(objBody: Body, objRound: BoatRounds.Round) -> void:
	objBody.objRound = objRound
	for nodShape: Node in objBody.nodBody.get_children():
		nodShape.queue_free()
	if objRound == null:
		return
	objBody.nodBody.transform = place(objRound)
	for aabbPart: AABB in _arrDesigns[objRound.intDesign].arrSolid:
		FerryMesh.add_box(objBody.nodBody, Transform3D(Basis.IDENTITY, aabbPart.get_center()), aabbPart.size)
