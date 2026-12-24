class_name CityDelivery
extends Node3D
## A test delivery (M6): picks a random address near you and shows the way to it, so addresses,
## doors and routes can be tried before there is a game. Only with World.bolDebugTools on.
##
## G picks one: its name shows at the bottom of the screen, a beam of light stands at the door,
## and the minimap and full map draw the route and a pin (CityMapView reads route_points() and
## target()). The route is worked out on a worker thread and again if you stray from it. G again
## picks another. Getting to the door ends it.

## How far away the address may be, metres.
const FLT_NEAR: float = 250.0
const FLT_FAR: float = 1500.0
## Further from the route than this, it is worked out again (at most this often, seconds).
const FLT_STRAY: float = 60.0
const FLT_AGAIN: float = 3.0
## This close to the door you have arrived, metres (along the ground, and up or down).
const FLT_ARRIVE: float = 4.0
const FLT_ARRIVE_UP: float = 6.0
## Further away than this (a teleport, or a long flight) it is dropped, metres.
const FLT_GIVE_UP: float = 4000.0
const FLT_BEAM: float = 90.0
const COL_BEAM: Color = Color(0.25, 0.9, 1.0)

var objLayout: CityLayout
var nodOrigin: CityOrigin
var nodCamera: Node3D
var nodStreamer: CityStreamer
var nodPlayer: CityPlayer
var nodBeam: MeshInstance3D

var objTarget: CityAddresses.Address = null
## The route, metres from (fltBaseX, fltBaseZ) in the world.
var pckRoute: PackedVector2Array = PackedVector2Array()
var fltBaseX: float = 0.0
var fltBaseZ: float = 0.0
var fltWait: float = 0.0
var intTask: int = -1
var objMutex: Mutex = Mutex.new()
## What the worker found (null while it works): {address, route, x, z}.
var varResult: Variant = null


func setup(objLayoutIn: CityLayout, nodOriginIn: CityOrigin, nodCameraIn: Node3D, nodStreamerIn: CityStreamer, nodPlayerIn: CityPlayer) -> void:
	objLayout = objLayoutIn
	nodOrigin = nodOriginIn
	nodCamera = nodCameraIn
	nodStreamer = nodStreamerIn
	nodPlayer = nodPlayerIn
	nodOrigin.origin_shifted.connect(func(_vc3Offset: Vector3) -> void: _place_beam())


func _ready() -> void:
	var mshBeam: CylinderMesh = CylinderMesh.new()
	mshBeam.top_radius = 0.5
	mshBeam.bottom_radius = 0.5
	mshBeam.height = FLT_BEAM
	mshBeam.radial_segments = 12
	mshBeam.rings = 1
	var matBeam: StandardMaterial3D = StandardMaterial3D.new()
	matBeam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matBeam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matBeam.albedo_color = Color(COL_BEAM, 0.35)
	matBeam.cull_mode = BaseMaterial3D.CULL_DISABLED
	mshBeam.material = matBeam
	nodBeam = MeshInstance3D.new()
	nodBeam.name = "Beam"
	nodBeam.mesh = mshBeam
	nodBeam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodBeam.visible = false
	add_child(nodBeam)


## G: a new random address near you.
func pick() -> void:
	if intTask >= 0:
		return
	_clear()
	nodPlayer.say("Finding an address...", 10.0)
	_start(null)


## The address you are being sent to, or null.
func target() -> CityAddresses.Address:
	return objTarget


## The route as scene positions (x, z).
func route_points() -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	var vc2Base: Vector2 = Vector2(nodOrigin.scene_x(fltBaseX), nodOrigin.scene_z(fltBaseZ))
	for vc2P: Vector2 in pckRoute:
		pckOut.append(vc2P + vc2Base)
	return pckOut


func _clear() -> void:
	objTarget = null
	pckRoute = PackedVector2Array()
	nodBeam.visible = false


func _place_beam() -> void:
	if objTarget == null:
		return
	# A little out from the wall, so it stands on the pavement.
	var fltX: float = objTarget.fltX + float(objTarget.vc2Out.x) * 1.5
	var fltZ: float = objTarget.fltZ + float(objTarget.vc2Out.y) * 1.5
	nodBeam.position = Vector3(nodOrigin.scene_x(fltX), CityGen.ground_height(fltX, fltZ) + FLT_BEAM * 0.5, nodOrigin.scene_z(fltZ))
	nodBeam.visible = true


func _process(fltDelta: float) -> void:
	if objLayout == null:
		return
	if intTask >= 0 and WorkerThreadPool.is_task_completed(intTask):
		WorkerThreadPool.wait_for_task_completion(intTask)
		intTask = -1
		_finish()
	if objTarget == null or intTask >= 0:
		return
	var fltX: float = nodOrigin.world_x(nodCamera.global_position.x)
	var fltZ: float = nodOrigin.world_z(nodCamera.global_position.z)
	var fltAway: float = Vector2(objTarget.fltX - fltX, objTarget.fltZ - fltZ).length()
	if fltAway > FLT_GIVE_UP:
		_clear()
		return
	if nodPlayer.bolPlaying:
		var fltUp: float = absf(nodCamera.global_position.y - CityGen.ground_height(objTarget.fltX, objTarget.fltZ))
		# The camera trails a few metres behind you.
		if fltAway < FLT_ARRIVE + 4.0 and fltUp < FLT_ARRIVE_UP:
			nodPlayer.say("Delivered: %s" % objTarget.strAddress, 6.0)
			_clear()
			return
	fltWait -= fltDelta
	if fltWait > 0.0:
		return
	fltWait = FLT_AGAIN
	if _off_route(Vector2(fltX - fltBaseX, fltZ - fltBaseZ)):
		_start(objTarget)


## True if a spot (in the route's own metres) is well off the route.
func _off_route(vc2At: Vector2) -> bool:
	for intI: int in range(pckRoute.size() - 1):
		if CityGeom.closest_on_segment(vc2At, pckRoute[intI], pckRoute[intI + 1]).distance_to(vc2At) < FLT_STRAY:
			return false
	return not pckRoute.is_empty()


## Starts the worker: to objTo, or to a random address (null).
func _start(objTo: CityAddresses.Address) -> void:
	# The layouts already in the scene, so only the missing districts have to be laid out.
	var dicReady: Dictionary[Vector2i, CityCellData] = {}
	for vc2iCell: Vector2i in nodStreamer.dicChunks:
		dicReady[vc2iCell] = nodStreamer.dicChunks[vc2iCell].objData
	var fltX: float = nodOrigin.world_x(nodCamera.global_position.x)
	var fltZ: float = nodOrigin.world_z(nodCamera.global_position.z)
	varResult = null
	intTask = WorkerThreadPool.add_task(_work.bind(dicReady, fltX, fltZ, objTo, randi()), false, "Delivery route")


## On a worker thread.
func _work(dicReady: Dictionary[Vector2i, CityCellData], fltX: float, fltZ: float, objTo: CityAddresses.Address, intRoll: int) -> void:
	var objAddress: CityAddresses.Address = objTo
	if objAddress == null:
		objAddress = _random_address(dicReady, fltX, fltZ, intRoll)
	var dicOut: Dictionary = {"address": objAddress, "route": PackedVector2Array(), "x": 0.0, "z": 0.0}
	if objAddress != null:
		var objRoute: CityRoute = CityRoute.new()
		dicOut["route"] = objRoute.find(_cells_between(dicReady, fltX, fltZ, objAddress), fltX, fltZ, objAddress.fltX, objAddress.fltZ)
		dicOut["x"] = objRoute.fltBaseX
		dicOut["z"] = objRoute.fltBaseZ
	objMutex.lock()
	varResult = dicOut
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
		var objFound: CityAddresses.Address = CityAddresses.pick(_layout_of(dicReady, vc2iCell), CitySettings.hash_ints([intRoll, intTry, 3]))
		if objFound != null and Vector2(objFound.fltX - fltX, objFound.fltZ - fltZ).length() > FLT_NEAR * 0.5:
			return objFound
	return null


func _layout_of(dicReady: Dictionary[Vector2i, CityCellData], vc2iCell: Vector2i) -> CityCellData:
	if not dicReady.has(vc2iCell):
		dicReady[vc2iCell] = objLayout.make_cell(vc2iCell)
	return dicReady[vc2iCell]


## The layouts of the districts between here and the address, with one more all round so the way
## can go round a block or over a bridge.
func _cells_between(dicReady: Dictionary[Vector2i, CityCellData], fltX: float, fltZ: float, objAddress: CityAddresses.Address) -> Array[CityCellData]:
	var vc2iA: Vector2i = objLayout.cell_at(fltX, fltZ)
	var vc2iB: Vector2i = objAddress.vc2iCell
	var arrOut: Array[CityCellData] = []
	for intZ: int in range(mini(vc2iA.y, vc2iB.y) - 1, maxi(vc2iA.y, vc2iB.y) + 2):
		for intX: int in range(mini(vc2iA.x, vc2iB.x) - 1, maxi(vc2iA.x, vc2iB.x) + 2):
			arrOut.append(_layout_of(dicReady, Vector2i(intX, intZ)))
	return arrOut


func _finish() -> void:
	objMutex.lock()
	var varDone: Variant = varResult
	varResult = null
	objMutex.unlock()
	if varDone == null:
		return
	var dicDone: Dictionary = varDone
	var bolNew: bool = objTarget == null
	objTarget = dicDone["address"]
	if objTarget == null:
		nodPlayer.say("No addresses near here", 4.0)
		return
	pckRoute = dicDone["route"]
	fltBaseX = float(dicDone["x"])
	fltBaseZ = float(dicDone["z"])
	fltWait = FLT_AGAIN
	_place_beam()
	if not bolNew:
		return
	var fltLength: float = 0.0
	for intI: int in range(pckRoute.size() - 1):
		fltLength += pckRoute[intI].distance_to(pckRoute[intI + 1])
	var strFar: String = "%.1f km" % (fltLength / 1000.0) if fltLength > 0.0 else "no way there by road"
	nodPlayer.say("Deliver to %s, %s  ·  %s" % [objTarget.strAddress, objTarget.strDistrict, strFar], 12.0)
	print("[CityDelivery] %s (%s) at %.1f, %.1f, %s" % [objTarget.strAddress, objTarget.id(), objTarget.fltX, objTarget.fltZ, strFar])


func _exit_tree() -> void:
	if intTask >= 0:
		WorkerThreadPool.wait_for_task_completion(intTask)
		intTask = -1
