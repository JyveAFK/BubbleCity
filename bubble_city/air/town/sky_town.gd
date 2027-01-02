class_name SkyTown
extends Node3D
## A neighbourhood that hangs in the sky under its balloons (Jyve, 2027-01-02): always in the same place over the city, never on the ground, with shops,
## a casino and homes on it (SkyTownModel), craft that come and go (SkyVisitors) and masts where cargo blimps dock (Blimps.add_docks). A shuttle
## goes up to it from the nearest skyport and back, by a timetable, and works as the ferries do (SkyShuttle). Where it all is: SkyTownPlace.
##
## Nothing is there until the place has been found, on a worker thread, and never in a city without a skyport in reach. The shuttle's looks come
## from the SkyFleet: without one there is a neighbourhood and no way up by shuttle.
##
## For a game: has_town, boat_at, holds, stop_near and closes_in say what to tell whoever rides along; is_aboard, pad_at and hose_at are as on a massive
## blimp's back (BlimpDeck), but it stands still, so it carries nobody.

## You have fallen off it, or off its shuttle.
signal fell
## You are in the way of the shuttle's ramp: it waits for you to go on or off.
signal waiting

## It is solid while you are this near, metres.
const FLT_SOLID: float = 900.0
const FLT_BOARD_SEEN: float = 350.0
## This far to each side of its middle, and this far under and over its deck, somebody is on it.
const FLT_WIDE: float = 92.0
const FLT_UNDER: float = 6.0
const FLT_OVER: float = 45.0
## This far under the deck, so long after your feet were on it, you have fallen off, metres and seconds. And this far over the ground you are still falling.
const FLT_FALLEN: float = 40.0
const FLT_FALL_TIME: float = 20.0
const FLT_LANDED: float = 15.0
## Falling, not stepping down, metres a second.
const FLT_FALL_FAST: float = 15.0
const FLT_FADE: float = 4.0
## It serves what stands this near the middle of the pad, metres.
const FLT_PAD_NEAR: float = 10.5
enum Stop { GROUND, TOWN }

var nodAir: AirTraffic
var nodBlimps: Blimps
var nodOrigin: CityOrigin
var nodPlayer: Rider
## Whether what you are on (Rider.intMode) flies: a game's own craft leave without falling.
var cbFlies: Callable = func(_intMode: int) -> bool: return false
var objLayout: CityLayout
var objPlace: SkyTownPlace
var objHull: FerryHull
## Where its middle is in the scene; its -Z is towards the skyport.
var trnTown: Transform3D = Transform3D.IDENTITY
## The box that other craft keep away from.
var objGiant: AirGiant = AirGiant.new()
var arrBoats: Array[SkyShuttle] = []
var fltClock: float = 0.0
var nodVisitors: SkyVisitors
var _intTask: int = -1
var _bolThere: bool = false
var _nodTown: Node3D
var _nodStand: Node3D
var _mmsTown: MultiMesh
var _mmsStand: MultiMesh
## The time on the sign at each stop.
var _arrTimes: Array[Label3D] = []
var _fltBoardWait: float = 0.0
var _fltShown: float = 0.0
var _fltBlades: float = 0.0
var _bolWaits: bool = false
var _bolSolid: bool = true
var _fltSinceDeck: float = INF


func setup(objLayoutIn: CityLayout, nodAirIn: AirTraffic, nodBlimpsIn: Blimps) -> void:
	objLayout = objLayoutIn
	nodAir = nodAirIn
	nodBlimps = nodBlimpsIn
	nodOrigin = nodAir.nodOrigin
	nodPlayer = nodAir.nodPlayer
	objPlace = objLayout.objSkyTown
	process_physics_priority = -10 # A deck has moved before anybody on it does.
	var matFar: ShaderMaterial = FarLook.material(nodAir.nodDraw.matCar)
	objHull = SkyFleet.objNow.shuttle(matFar)
	if objHull != null:
		objPlace.fltReach = objHull.fltLong + objHull.fltRamp
	# All that is drawn is made now, behind the loading cover.
	var arrSolid: Array[Array] = []
	_nodTown = _add_part("Town", SkyTownModel.mesh(matFar, arrSolid), arrSolid)
	_mmsTown = (_nodTown.get_child(0) as MultiMeshInstance3D).multimesh
	arrSolid = []
	_nodStand = _add_part("Stand", SkyTownModel.stand(matFar, objPlace.fltReach, SkyTownPlace.FLT_STAND, arrSolid), arrSolid)
	_mmsStand = (_nodStand.get_child(0) as MultiMeshInstance3D).multimesh
	_add_signs()
	nodVisitors = SkyVisitors.new()
	nodVisitors.name = "Visitors"
	add_child(nodVisitors)
	nodVisitors.setup(self, matFar)
	_set_solid(false)
	nodOrigin.origin_shifted.connect(func(_vc3Offset: Vector3) -> void: _place())
	_intTask = WorkerThreadPool.add_task(objPlace.make_ready, false, "Find the sky town")


func _exit_tree() -> void:
	if _intTask >= 0:
		objPlace.bolStop = true
		WorkerThreadPool.wait_for_task_completion(_intTask)
		_intTask = -1


## Something that stands still: how it looks, as a single copy, and its solid shapes. Hidden until it has its place.
func _add_part(strName: String, mshIn: ArrayMesh, arrSolid: Array[Array]) -> Node3D:
	var nodOut: Node3D = Node3D.new()
	nodOut.name = strName
	nodOut.visible = false
	add_child(nodOut)
	var mmsOne: MultiMesh = CarLook.make_copies(mshIn, 1)
	mmsOne.set_instance_transform(0, Transform3D.IDENTITY)
	mmsOne.set_instance_custom_data(0, Color(0.0, 0.0, 0.0, 0.0))
	var nodCopies: MultiMeshInstance3D = MultiMeshInstance3D.new()
	nodCopies.multimesh = mmsOne
	nodCopies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodOut.add_child(nodCopies)
	var nodBody: StaticBody3D = StaticBody3D.new()
	nodBody.name = "Solid"
	nodBody.collision_layer = BlimpDeck.INT_LAYER
	nodBody.collision_mask = 0
	for arrOne: Array in arrSolid:
		var nodShape: CollisionShape3D = CollisionShape3D.new()
		nodShape.shape = arrOne[0]
		nodShape.transform = arrOne[1]
		nodBody.add_child(nodShape)
	nodOut.add_child(nodBody)
	return nodOut


func _add_signs() -> void:
	var fltEnd: float = -SkyTownPlace.FLT_PIER + 11.6
	BoardSign.words(_nodTown, "SHUTTLE DOWN", Vector3(0.0, 5.65, fltEnd + 0.17), 120, 0.0)
	_arrTimes = [_time_on(_nodStand, Vector3(0.0, 4.0, objPlace.fltReach + 0.65)), _time_on(_nodTown, Vector3(0.0, 4.75, fltEnd + 0.17))]
	BoardSign.words(_nodStand, "SKY SHUTTLE", Vector3(0.0, 4.75, objPlace.fltReach + 0.65), 110, 0.0)
	BoardSign.light(_nodStand, Vector3(0.0, 3.4, objPlace.fltReach + 2.0))
	BoardSign.light(_nodTown, Vector3(0.0, 3.4, -SkyTownPlace.FLT_PIER + 7.0))
	for intI: int in [0, 3, 7]:
		BoardSign.light(_nodTown, SkyTownModel.out_at(float(intI) + 0.5, SkyTownModel.FLT_HOUSES - 9.5).origin + Vector3(0.0, 4.0, 0.0))
	var trnPost: Transform3D = Transform3D(SkyTownModel.out_at(float(SkyTownModel.INT_YOURS), 0.0).basis, SkyTownModel.post_at())
	for fltSide: float in [-1.0, 1.0]:
		BoardSign.words(_nodTown, "FUEL + REPAIRS", trnPost * Vector3(fltSide * 0.13, 3.35, 0.0), 74, trnPost.basis.get_euler().y + fltSide * PI * 0.5)
	BoardSign.light(_nodTown, trnPost * Vector3(-3.0, 3.6, 0.0))


static func _time_on(nodInto: Node3D, vc3At: Vector3) -> Label3D:
	BoardSign.words(nodInto, "", vc3At, 74, 0.0)
	return nodInto.get_child(nodInto.get_child_count() - 1) as Label3D


## Its place is known: everything goes there.
func _begin() -> void:
	if not objPlace.bolFound:
		set_process(false)
		set_physics_process(false)
		return
	_bolThere = true
	_place()
	_nodTown.visible = true
	_nodStand.visible = objHull != null
	objGiant.vc3Size = SkyTownModel.VC3_ALL
	objGiant.vc3Middle = SkyTownModel.VC3_ALL_MIDDLE
	var objStill: AirFlight = AirFlight.new()
	objStill.fltBaseX = objPlace.fltX
	objStill.fltBaseZ = objPlace.fltZ
	for fltTime: float in [0.0, 60.0]:
		objStill.add(fltTime, Vector3(0.0, objPlace.fltDeck, 0.0), Vector3(0.0, trnTown.basis.get_euler().y, 0.0))
	objStill.finish()
	objGiant.fly(objStill, 0.0)
	nodAir.arrGiants.append(objGiant)
	var arrMasts: Array[DockingSpires.Dock] = []
	for intEighth: int in SkyTownModel.ARR_MASTS:
		var vc3Way: Vector3 = trnTown.basis * SkyTownModel.way(float(intEighth))
		var objDock: DockingSpires.Dock = DockingSpires.Dock.new()
		objDock.fltX = objPlace.fltX + vc3Way.x * SkyTownModel.FLT_MAST
		objDock.fltZ = objPlace.fltZ + vc3Way.z * SkyTownModel.FLT_MAST
		objDock.fltY = objPlace.fltDeck + SkyTownModel.FLT_NOSE
		objDock.bolHigh = true
		objDock.vc2Along = -Vector2(vc3Way.x, vc3Way.z)
		arrMasts.append(objDock)
	nodBlimps.add_docks(arrMasts)
	nodVisitors.begin()
	if objHull == null:
		return
	for intI: int in range(objPlace.objLine.intCraft):
		var nodBoat: SkyShuttle = SkyShuttle.new()
		nodBoat.name = "Shuttle%d" % intI
		add_child(nodBoat)
		nodBoat.setup(nodPlayer, nodOrigin, objPlace.objLine, intI, objHull, fltClock)
		arrBoats.append(nodBoat)


func _place() -> void:
	if not _bolThere:
		return
	var basTown: Basis = Basis.looking_at(Vector3(objPlace.vc2Front.x, 0.0, objPlace.vc2Front.y))
	trnTown = Transform3D(basTown, Vector3(nodOrigin.scene_x(objPlace.fltX), objPlace.fltDeck, nodOrigin.scene_z(objPlace.fltZ)))
	_nodTown.transform = trnTown
	_nodStand.transform = Transform3D(basTown.rotated(Vector3.UP, PI), Vector3(nodOrigin.scene_x(objPlace.vc2Stand.x), objPlace.fltStand, nodOrigin.scene_z(objPlace.vc2Stand.y)))


func _set_solid(bolOn: bool) -> void:
	if bolOn == _bolSolid:
		return
	_bolSolid = bolOn
	for nodPart: Node3D in [_nodTown, _nodStand]:
		for nodShape: Node in nodPart.get_node("Solid").get_children():
			(nodShape as CollisionShape3D).disabled = not bolOn


# ---------------------------------------------------------------- each frame

func _process(fltDelta: float) -> void:
	if _intTask >= 0:
		if not WorkerThreadPool.is_task_completed(_intTask):
			return
		WorkerThreadPool.wait_for_task_completion(_intTask)
		_intTask = -1
		_begin()
		return
	if not _bolThere:
		return
	_fltShown = move_toward(_fltShown, 1.0, fltDelta / FLT_FADE)
	_fltBlades = fposmod(_fltBlades + fltDelta * 0.9, 1.0)
	_mmsTown.set_instance_custom_data(0, Color(0.0, 1.0 if fmod(nodAir.fltClock, 1.8) < 0.25 else 0.0, _fltShown, -_fltBlades))
	_mmsStand.set_instance_custom_data(0, Color(0.0, 0.0, _fltShown, 0.0))
	_fltBoardWait -= fltDelta
	if _fltBoardWait > 0.0:
		return
	_fltBoardWait = 0.25
	var vc3Camera: Vector3 = nodAir.nodCamera.global_position
	for intStop: int in range(_arrTimes.size()):
		_arrTimes[intStop].visible = has_shuttle() and _arrTimes[intStop].global_position.distance_to(vc3Camera) < FLT_BOARD_SEEN
		if _arrTimes[intStop].visible:
			_arrTimes[intStop].text = "Leaves in %s" % FerryBoats.clock_text(closes_in(intStop))


func _physics_process(fltDelta: float) -> void:
	if not _bolThere:
		return
	var nodYou: Node3D = nodPlayer.body() if nodPlayer.bolPlaying else null
	_set_solid(nodYou != null and minf(nodYou.global_position.distance_to(trnTown.origin), nodYou.global_position.distance_to(_nodStand.position)) < FLT_SOLID)
	var bolWaits: bool = _must_wait(fltDelta)
	if bolWaits and not _bolWaits:
		waiting.emit()
	_bolWaits = bolWaits
	if not bolWaits:
		fltClock += fltDelta
	for nodBoat: SkyShuttle in arrBoats:
		nodBoat.tick(fltClock)
	_watch_fall(fltDelta)


## Whether you are on the ramp of a shuttle that would pull it up now.
func _must_wait(fltDelta: float) -> bool:
	if not nodPlayer.bolPlaying or nodPlayer.bolRiding or nodPlayer.bolWaiting or nodPlayer.body() == null:
		return false
	return arrBoats.any(func(nodBoat: SkyShuttle) -> bool:
		return nodBoat.is_open() and nodBoat.closes_in() <= fltDelta and nodBoat.is_on_ramp(nodPlayer.body().global_position, nodPlayer.half().y))


func _watch_fall(fltDelta: float) -> void:
	_fltSinceDeck += fltDelta
	var nodBody: Node3D = nodPlayer.body()
	if nodBody == null or nodPlayer.bolWaiting:
		return
	var vc3At: Vector3 = nodBody.global_position
	if is_aboard(vc3At) or boat_at(vc3At) != null:
		_fltSinceDeck = 0.0
	elif _fltSinceDeck < FLT_FALL_TIME and vc3At.y < objPlace.fltDeck - FLT_FALLEN and nodPlayer.velocity().y < -FLT_FALL_FAST and not cbFlies.call(nodPlayer.intMode) \
			and vc3At.y > CityGen.ground_height(nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z)) + FLT_LANDED:
		_fltSinceDeck = INF
		fell.emit()


# ---------------------------------------------------------------- for a game

## Whether this city has one, and it has been found.
func has_town() -> bool:
	return _bolThere


func has_shuttle() -> bool:
	return not arrBoats.is_empty()


## Whether a scene position is on it, or close over it.
func is_aboard(vc3At: Vector3) -> bool:
	if not _bolThere:
		return false
	var vc3In: Vector3 = vc3At - trnTown.origin
	return Vector2(vc3In.x, vc3In.z).length() < FLT_WIDE and vc3In.y > -FLT_UNDER and vc3In.y < FLT_OVER


## The shuttle a scene position is on board of, or null.
func boat_at(vc3At: Vector3) -> SkyShuttle:
	for nodBoat: SkyShuttle in arrBoats:
		if nodBoat.is_aboard(vc3At):
			return nodBoat
	return null


## Whether a shuttle holds a vehicle there in its place: it is under way, or about to be.
func holds(vc3At: Vector3) -> bool:
	return arrBoats.any(func(nodBoat: SkyShuttle) -> bool: return nodBoat.holds(vc3At))


## The stop a scene position is at or right by (Stop), or -1.
func stop_near(vc3At: Vector3) -> int:
	if not has_shuttle():
		return -1
	var vc3Ground: Vector3 = _nodStand.transform.affine_inverse() * vc3At
	if absf(vc3Ground.x) < 9.0 and vc3Ground.z > 0.0 and vc3Ground.z < objPlace.fltReach + 24.0 and vc3Ground.y > -4.0 and vc3Ground.y < 6.0:
		return Stop.GROUND
	var vc3Up: Vector3 = trnTown.affine_inverse() * vc3At
	if absf(vc3Up.x) < SkyTownModel.FLT_BRIDGE + 1.0 and vc3Up.z < -SkyTownModel.FLT_DECK + 2.0 and vc3Up.z > -SkyTownPlace.FLT_PIER - 2.0 and vc3Up.y > -2.0 and vc3Up.y < 6.0:
		return Stop.TOWN
	return -1


## Seconds until the ramp of the next shuttle to leave a stop goes up.
func closes_in(intStop: int) -> float:
	var objLine: TransitLine = objPlace.objLine
	var fltOut: float = objLine.until_leaves(intStop, fltClock) - FerryBoat.FLT_CLOSES
	return fltOut if fltOut > 0.0 else fltOut + objLine.period() / float(objLine.intCraft)


## Moves the clock on so that a shuttle's ramp goes up at a stop in this many seconds (at most its stay or so): for trying it out.
func leave_in(intStop: int, fltSeconds: float) -> void:
	fltClock += closes_in(intStop) - fltSeconds


## Before the slope up to the stand on the ground, world metres, and the way from there to the shuttle.
func stand_spot() -> Vector2:
	return objPlace.vc2Stand + objPlace.vc2Front * (objPlace.fltReach + 17.0)


func stand_way() -> Vector2:
	return -objPlace.vc2Front


## The middle of the pad for whoever rides here, and the end of the hose at its post, in the scene.
func pad_at() -> Vector3:
	return trnTown * SkyTownModel.pad_at(SkyTownModel.INT_YOURS)


func hose_at() -> Vector3:
	return trnTown * (SkyTownModel.post_at() + SkyTownModel.out_at(float(SkyTownModel.INT_YOURS), 0.0).basis * Vector3(-0.7, 1.3, 0.0))
