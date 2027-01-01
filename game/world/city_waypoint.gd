class_name CityWaypoint
extends Node3D
## The place you are heading for: a spot clicked on a map, or an address (a delivery's door). Only
## one at a time. A beam of light stands at it, with bands winding down it and an arrowhead turning over the door
## (waypoint_beam.gdshader), and the maps draw the way there and a pin
## (CityMapView reads target() and route_points()).
##
## The route is worked out on a worker thread, and again if you stray from it. Further off than
## FLT_ROUTE_FAR there is only the pin, until you get nearer; but to and from the desert the way goes by the highways (CityLongWay).
##
## Drop it in: call setup(), then go_to() or go_to_spot(). A spot is cleared when you get to it; an
## address stays until whoever set it clears it (CityDelivery does, at the door).

## Further from the route than this, it is worked out again (at most this often, seconds).
const FLT_STRAY: float = 60.0
const FLT_AGAIN: float = 3.0
## No route further than this, metres: too many districts to lay out.
const FLT_ROUTE_FAR: float = 4000.0
## With no way found, it is looked for again once you have moved this far, metres.
const FLT_RETRY: float = 200.0
## This close to a spot you have arrived, metres (it may be inside a block).
const FLT_ARRIVE: float = 25.0
const FLT_BEAM: float = 90.0
const FLT_RADIUS: float = 0.7
const INT_SIDES: int = 20
## The arrowhead over the door: its point and its flat top, metres up, and half its width.
const FLT_ARROW_LOW: float = 2.7
const FLT_ARROW_HIGH: float = 4.5
const FLT_ARROW_WIDE: float = 1.2
const STR_SPOT: String = "Waypoint"

var objLayout: CityLayout
var nodOrigin: CityOrigin
var nodCamera: Node3D
var nodStreamer: CityStreamer
var nodPlayer: CityPlayer
var nodBeam: MeshInstance3D

## Where to; a spot on the map is an Address with only its place and STR_SPOT filled in.
var objTarget: CityAddresses.Address = null
var bolSpot: bool = false
## The route, metres from (fltBaseX, fltBaseZ) in the world.
var pckRoute: PackedVector2Array = PackedVector2Array()
var fltBaseX: float = 0.0
var fltBaseZ: float = 0.0
var fltWait: float = 0.0
## Where you were when the route was last asked for, and whether it has been.
var fltAskedX: float = 0.0
var fltAskedZ: float = 0.0
var bolAsked: bool = false
## The news about the roads it was asked with, and whether in a car.
var intAskedNews: int = 0
var bolAskedCar: bool = false
var intTask: int = -1
## The address the worker is finding the way to; its answer is dropped if that has changed.
var objAskedFor: CityAddresses.Address = null
var objMutex: Mutex = Mutex.new()
## What the worker found (null while it works): {route, x, z}.
var varResult: Variant = null


func setup(objLayoutIn: CityLayout, nodOriginIn: CityOrigin, nodCameraIn: Node3D, nodStreamerIn: CityStreamer, nodPlayerIn: CityPlayer) -> void:
	objLayout = objLayoutIn
	nodOrigin = nodOriginIn
	nodCamera = nodCameraIn
	nodStreamer = nodStreamerIn
	nodPlayer = nodPlayerIn
	nodOrigin.origin_shifted.connect(func(_vc3Offset: Vector3) -> void: _place_beam())


func _ready() -> void:
	var matBeam: ShaderMaterial = ShaderMaterial.new()
	matBeam.shader = load("res://game/world/waypoint_beam.gdshader") as Shader
	matBeam.set_shader_parameter("arrow_low", FLT_ARROW_LOW)
	matBeam.render_priority = 1 # Its middle is far up, so signs behind it would be drawn over it.
	var mshBeam: ArrayMesh = _make_mesh()
	mshBeam.surface_set_material(0, matBeam)
	nodBeam = MeshInstance3D.new()
	nodBeam.name = "Beam"
	nodBeam.mesh = mshBeam
	nodBeam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader makes it wider from afar.
	nodBeam.custom_aabb = AABB(Vector3(-7.0, -1.0, -7.0), Vector3(14.0, FLT_BEAM + 2.0, 14.0))
	nodBeam.visible = false
	add_child(nodBeam)


## The tube and the arrowhead in one mesh, standing on 0. What its colours and UVs mean is in waypoint_beam.gdshader.
static func _make_mesh() -> ArrayMesh:
	var objTool: SurfaceTool = SurfaceTool.new()
	objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
	objTool.set_color(Color.BLACK)
	objTool.set_uv2(Vector2.ZERO)
	for intI: int in range(INT_SIDES):
		var fltA: float = float(intI) / float(INT_SIDES)
		var fltB: float = float(intI + 1) / float(INT_SIDES)
		for vc2Corner: Vector2 in [Vector2(fltA, 0.0), Vector2(fltA, FLT_BEAM), Vector2(fltB, FLT_BEAM), Vector2(fltA, 0.0), Vector2(fltB, FLT_BEAM), Vector2(fltB, 0.0)]:
			var vc3Out: Vector3 = Vector3(cos(vc2Corner.x * TAU), 0.0, sin(vc2Corner.x * TAU))
			objTool.set_normal(vc3Out)
			objTool.set_uv(vc2Corner)
			objTool.add_vertex(vc3Out * FLT_RADIUS + Vector3.UP * vc2Corner.y)
	# After the tube, so it is drawn over it.
	objTool.set_color(Color.WHITE)
	var vc3Point: Vector3 = Vector3.UP * FLT_ARROW_LOW
	var arrTop: Array[Vector3] = []
	for intI: int in range(4):
		var fltTurn: float = TAU * float(intI) / 4.0
		arrTop.append(Vector3(cos(fltTurn) * FLT_ARROW_WIDE, FLT_ARROW_HIGH, sin(fltTurn) * FLT_ARROW_WIDE))
	for intI: int in range(4):
		var vc3A: Vector3 = arrTop[intI]
		var vc3B: Vector3 = arrTop[(intI + 1) % 4]
		objTool.set_normal((vc3A + vc3B).normalized())
		objTool.set_uv2(Vector2(float(intI % 2), 0.0))
		objTool.set_uv(Vector2(0.5, 0.0))
		objTool.add_vertex(vc3Point)
		objTool.set_uv(Vector2(0.0, 1.0))
		objTool.add_vertex(vc3A)
		objTool.set_uv(Vector2(1.0, 1.0))
		objTool.add_vertex(vc3B)
	objTool.set_normal(Vector3.UP)
	objTool.set_uv2(Vector2(1.0, 0.0))
	for intI: int in [0, 1, 2, 0, 2, 3]:
		objTool.set_uv(Vector2(0.5, 0.5))
		objTool.add_vertex(arrTop[intI])
	return objTool.commit()


## Heads for an address.
func go_to(objAddress: CityAddresses.Address) -> void:
	clear()
	objTarget = objAddress
	_place_beam()


## Heads for a spot, world metres.
func go_to_spot(fltX: float, fltZ: float, strCalled: String = STR_SPOT) -> void:
	var objSpot: CityAddresses.Address = CityAddresses.Address.new()
	objSpot.strAddress = strCalled
	objSpot.vc2iCell = objLayout.cell_at(fltX, fltZ)
	objSpot.fltX = fltX
	objSpot.fltZ = fltZ
	objSpot.vc2Out = Vector2.ZERO
	go_to(objSpot)
	bolSpot = true


func clear() -> void:
	objTarget = null
	bolSpot = false
	bolAsked = false
	fltWait = 0.0
	pckRoute = PackedVector2Array()
	if nodBeam != null:
		nodBeam.visible = false


## Where you are heading, or null.
func target() -> CityAddresses.Address:
	return objTarget


## The route as scene positions (x, z).
func route_points() -> PackedVector2Array:
	var pckOut: PackedVector2Array = PackedVector2Array()
	var vc2Base: Vector2 = Vector2(nodOrigin.scene_x(fltBaseX), nodOrigin.scene_z(fltBaseZ))
	for vc2P: Vector2 in pckRoute:
		pckOut.append(vc2P + vc2Base)
	return pckOut


## How far it is in words: what is left of the route by road, or the straight line without one.
func distance_text() -> String:
	if objTarget == null:
		return ""
	var fltX: float = nodOrigin.world_x(nodCamera.global_position.x)
	var fltZ: float = nodOrigin.world_z(nodCamera.global_position.z)
	if pckRoute.size() < 2:
		var strFar: String = "%s in a straight line" % metres_text(Vector2(objTarget.fltX - fltX, objTarget.fltZ - fltZ).length())
		return "%s, %s up" % [strFar, metres_text(objTarget.fltRise)] if objTarget.bolMoves else strFar
	return "%s by road" % metres_text(_left_of_route(Vector2(fltX - fltBaseX, fltZ - fltBaseZ)))


## "850 m" or "1.2 km".
static func metres_text(fltMetres: float) -> String:
	return "%.0f m" % fltMetres if fltMetres < 999.5 else "%.1f km" % (fltMetres / 1000.0)


## The length of the route from the place on it nearest a spot (in the route's own metres).
func _left_of_route(vc2At: Vector2) -> float:
	var fltBest: float = INF
	var fltLeft: float = 0.0
	var fltAfter: float = 0.0
	for intI: int in range(pckRoute.size() - 2, -1, -1):
		var vc2On: Vector2 = CityGeom.closest_on_segment(vc2At, pckRoute[intI], pckRoute[intI + 1])
		if vc2On.distance_to(vc2At) < fltBest:
			fltBest = vc2On.distance_to(vc2At)
			fltLeft = fltAfter + vc2On.distance_to(pckRoute[intI + 1])
		fltAfter += pckRoute[intI].distance_to(pckRoute[intI + 1])
	return fltLeft


func _place_beam() -> void:
	if objTarget == null:
		return
	# A little out from the wall, so it stands on the pavement.
	var fltX: float = objTarget.fltX + float(objTarget.vc2Out.x) * 1.5
	var fltZ: float = objTarget.fltZ + float(objTarget.vc2Out.y) * 1.5
	nodBeam.position = Vector3(nodOrigin.scene_x(fltX), CityGen.ground_height(fltX, fltZ) + objTarget.fltRise - 0.1, nodOrigin.scene_z(fltZ))
	nodBeam.visible = true


func _process(fltDelta: float) -> void:
	if objLayout == null:
		return
	if intTask >= 0 and WorkerThreadPool.is_task_completed(intTask):
		WorkerThreadPool.wait_for_task_completion(intTask)
		intTask = -1
		_finish()
	if objTarget == null:
		return
	if objTarget.bolMoves:
		_place_beam()
		return # In the air: no roads lead there.
	var fltX: float = nodOrigin.world_x(nodCamera.global_position.x)
	var fltZ: float = nodOrigin.world_z(nodCamera.global_position.z)
	var fltAway: float = Vector2(objTarget.fltX - fltX, objTarget.fltZ - fltZ).length()
	if bolSpot and nodPlayer.bolPlaying and not nodPlayer.bolWaiting and fltAway < FLT_ARRIVE:
		nodPlayer.say("You're at your waypoint", 4.0)
		clear()
		return
	fltWait -= fltDelta
	if intTask >= 0 or fltWait > 0.0:
		return
	if fltAway > FLT_ROUTE_FAR and not CityLongWay.is_for(objLayout, fltX, fltZ, objTarget.fltX, objTarget.fltZ):
		pckRoute = PackedVector2Array()
		bolAsked = false
		return
	if not bolAsked or _is_news() or _is_astray(fltX, fltZ):
		_start(fltX, fltZ)


## True if roads have been closed or jammed since, or are clear again: another way may be better. Some of it only matters in a car.
func _is_news() -> bool:
	var objRoads: NewsRoads = NewsRoads.current()
	return objRoads.intVersion != intAskedNews or (objRoads.minds_cars() and _in_car() != bolAskedCar)


func _in_car() -> bool:
	return nodPlayer.bolPlaying and CityPlayer.is_car(nodPlayer.intMode)


## True if the route should be worked out again from world x, z: well off it, or none was found
## and you have moved on.
func _is_astray(fltX: float, fltZ: float) -> bool:
	if pckRoute.is_empty():
		return Vector2(fltX - fltAskedX, fltZ - fltAskedZ).length() > FLT_RETRY
	var vc2At: Vector2 = Vector2(fltX - fltBaseX, fltZ - fltBaseZ)
	for intI: int in range(pckRoute.size() - 1):
		if CityGeom.closest_on_segment(vc2At, pckRoute[intI], pckRoute[intI + 1]).distance_to(vc2At) < FLT_STRAY:
			return false
	return true


## Whether a lockdown lets you in by car.
func _passes() -> bool:
	return nodPlayer.objKit != null and nodPlayer.objKit.objTrinkets.opens_lockdown()


func _start(fltX: float, fltZ: float) -> void:
	fltWait = FLT_AGAIN
	bolAsked = true
	fltAskedX = fltX
	fltAskedZ = fltZ
	objAskedFor = objTarget
	varResult = null
	intAskedNews = NewsRoads.current().intVersion
	bolAskedCar = _in_car()
	intTask = WorkerThreadPool.add_task(_work.bind(ready_layouts(nodStreamer), fltX, fltZ, objTarget, bolAskedCar, _passes()), false, "Route")


## The layouts already in the scene, so a worker only has to lay out the missing districts.
static func ready_layouts(nodFrom: CityStreamer) -> Dictionary[Vector2i, CityCellData]:
	var dicOut: Dictionary[Vector2i, CityCellData] = {}
	for vc2iCell: Vector2i in nodFrom.dicChunks:
		dicOut[vc2iCell] = nodFrom.dicChunks[vc2iCell].objData
	return dicOut


## On a worker thread.
func _work(dicReady: Dictionary[Vector2i, CityCellData], fltX: float, fltZ: float, objTo: CityAddresses.Address, bolByCar: bool, bolPasses: bool) -> void:
	if CityLongWay.is_for(objLayout, fltX, fltZ, objTo.fltX, objTo.fltZ):
		var objLong: CityLongWay = CityLongWay.new(objLayout, _streets.bind(dicReady))
		var pckLong: PackedVector2Array = objLong.find(fltX, fltZ, objTo.fltX, objTo.fltZ)
		objMutex.lock()
		varResult = {"route": pckLong, "x": objLong.fltBaseX, "z": objLong.fltBaseZ}
		objMutex.unlock()
		return
	var objRoute: CityRoute = CityRoute.new()
	objRoute.bolVillages = true
	objRoute.bolCar = bolByCar
	objRoute.bolPasses = bolPasses
	var pckFound: PackedVector2Array = objRoute.find(_cells_between(objLayout, dicReady, fltX, fltZ, objTo), fltX, fltZ, objTo.fltX, objTo.fltZ)
	if pckFound.is_empty() and bolByCar and NewsRoads.current().minds_cars():
		# Not by car just now: the way there, to walk or ride the last bit.
		objRoute = CityRoute.new()
		objRoute.bolVillages = true
		pckFound = objRoute.find(_cells_between(objLayout, dicReady, fltX, fltZ, objTo), fltX, fltZ, objTo.fltX, objTo.fltZ)
	objMutex.lock()
	varResult = {"route": pckFound, "x": objRoute.fltBaseX, "z": objRoute.fltBaseZ}
	objMutex.unlock()


## For CityLongWay: the streets between two world spots, in metres from fltX, fltZ of the whole way.
func _streets(fltFromX: float, fltFromZ: float, fltToX: float, fltToZ: float, dicReady: Dictionary[Vector2i, CityCellData]) -> PackedVector2Array:
	var objTo: CityAddresses.Address = CityAddresses.Address.new()
	objTo.fltX = fltToX
	objTo.fltZ = fltToZ
	objTo.vc2iCell = objLayout.cell_at(fltToX, fltToZ)
	var objRoute: CityRoute = CityRoute.new()
	var pckOut: PackedVector2Array = objRoute.find(_cells_between(objLayout, dicReady, fltFromX, fltFromZ, objTo), fltFromX, fltFromZ, fltToX, fltToZ)
	return Transform2D(0.0, Vector2(objRoute.fltBaseX - fltAskedX, objRoute.fltBaseZ - fltAskedZ)) * pckOut


## The way by road from world x, z to an address, only good for its length; empty if there is none. For
## a worker thread. Districts it has to lay out are added to dicReady.
static func route_between(objFrom: CityLayout, dicReady: Dictionary[Vector2i, CityCellData], fltX: float, fltZ: float, objTo: CityAddresses.Address) -> PackedVector2Array:
	var objRoute: CityRoute = CityRoute.new()
	objRoute.bolVillages = true
	return objRoute.find(_cells_between(objFrom, dicReady, fltX, fltZ, objTo), fltX, fltZ, objTo.fltX, objTo.fltZ)


## The layouts of the districts between here and there, with one more all round so the way can go
## round a block or over a bridge.
static func _cells_between(objFrom: CityLayout, dicReady: Dictionary[Vector2i, CityCellData], fltX: float, fltZ: float, objTo: CityAddresses.Address) -> Array[CityCellData]:
	var vc2iA: Vector2i = objFrom.cell_at(fltX, fltZ)
	var vc2iB: Vector2i = objTo.vc2iCell
	var arrOut: Array[CityCellData] = []
	for intZ: int in range(mini(vc2iA.y, vc2iB.y) - 1, maxi(vc2iA.y, vc2iB.y) + 2):
		for intX: int in range(mini(vc2iA.x, vc2iB.x) - 1, maxi(vc2iA.x, vc2iB.x) + 2):
			var vc2iCell: Vector2i = Vector2i(intX, intZ)
			if not dicReady.has(vc2iCell):
				dicReady[vc2iCell] = objFrom.make_cell(vc2iCell)
			arrOut.append(dicReady[vc2iCell])
	return arrOut


func _finish() -> void:
	objMutex.lock()
	var varDone: Variant = varResult
	varResult = null
	objMutex.unlock()
	if varDone == null or objTarget == null or objAskedFor != objTarget:
		return # You have picked somewhere else since.
	var dicDone: Dictionary = varDone
	pckRoute = dicDone["route"]
	fltBaseX = float(dicDone["x"])
	fltBaseZ = float(dicDone["z"])


func _exit_tree() -> void:
	if intTask >= 0:
		WorkerThreadPool.wait_for_task_completion(intTask)
		intTask = -1
