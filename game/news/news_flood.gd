class_name NewsFlood
extends Node3D
## A flash flood from the news: a sheet of water over the streets of a district, that rises at the start and runs off
## at the end. Your car and bicycle crawl through it and the traffic too (NewsRoads.is_flooded), you wade, the hoverbike
## glides over it, and the jetski can ride it. It lies over the ground as that slopes, and runs out at the
## district's edge. A worker thread makes its shape as the event is placed (make_shape).

const SHD_FLOOD: Shader = preload("res://game/news/flood.gdshader")
## The sheet's squares, and how far in from the edge it reaches its full depth, metres.
const FLT_SQUARE: float = 5.0
const FLT_RIM: float = 30.0
## A district with less land than this is not worth a flood, square metres.
const FLT_LEAST: float = 50000.0
## It takes this long to rise and to run off, seconds.
const FLT_RISES: float = 25.0
## The sheet is this far under the ground when there is no water, metres.
const FLT_HIDDEN: float = 0.3
## Whoever is further over the water than this isn't in it (a bridge), or further under it (the drains), metres.
const FLT_OVER: float = 1.2
const FLT_UNDER: float = 1.6
## How hard the water slows you, metres a second squared.
const FLT_DRAG: float = 13.0

var nodNews: CityNews
var matFlood: ShaderMaterial
var objEvent: NewsEvent = null
var nodSheet: MeshInstance3D = null
## 0 dry to 1 fully risen, and which way it goes.
var fltRisen: float = 0.0
var bolRising: bool = false
var bolTold: bool = false


func setup(nodNewsIn: CityNews) -> void:
	nodNews = nodNewsIn
	nodNews.started.connect(_on_started)
	nodNews.ended.connect(_on_ended)
	nodNews.nodOrigin.origin_shifted.connect(func(_vc3Offset: Vector3) -> void: _put_in_place())


func _ready() -> void:
	matFlood = ShaderMaterial.new()
	matFlood.shader = SHD_FLOOD
	# A scrap of it out of sight, so that its shader is ready from the start.
	var nodSample: MeshInstance3D = MeshInstance3D.new()
	nodSample.name = "Sample"
	nodSample.mesh = QuadMesh.new()
	nodSample.material_override = matFlood
	nodSample.visible = false
	add_child(nodSample)


## On a worker thread: the sheet's arrays into objTo.arrSheet, metres from its base and with the ground's height. COLOR.r is
## how deep it is there, 0 to 1. False if hardly any of the district is land.
static func make_shape(objTo: NewsEvent) -> bool:
	var rctAll: Rect2 = Rect2(objTo.arrOutlines[0][0], Vector2.ZERO)
	for vc2Corner: Vector2 in objTo.arrOutlines[0]:
		rctAll = rctAll.expand(vc2Corner)
	var intWide: int = ceili(rctAll.size.x / FLT_SQUARE) + 1
	var intLong: int = ceili(rctAll.size.y / FLT_SQUARE) + 1
	var pckIds: PackedInt32Array = PackedInt32Array()
	pckIds.resize(intWide * intLong)
	pckIds.fill(-1)
	var pckPoints: PackedVector3Array = PackedVector3Array()
	var pckDeep: PackedColorArray = PackedColorArray()
	for intZ: int in range(intLong):
		for intX: int in range(intWide):
			var vc2At: Vector2 = rctAll.position + Vector2(intX, intZ) * FLT_SQUARE
			var fltShare: float = share_at(objTo, vc2At)
			var fltX: float = objTo.fltBaseX + float(vc2At.x)
			var fltZ: float = objTo.fltBaseZ + float(vc2At.y)
			if fltShare <= 0.0 or not is_nan(CityGen.water_height(fltX, fltZ)):
				continue
			pckIds[intZ * intWide + intX] = pckPoints.size()
			pckPoints.append(Vector3(vc2At.x, CityGen.ground_height(fltX, fltZ), vc2At.y))
			pckDeep.append(Color(fltShare, 0.0, 0.0))
	var pckFaces: PackedInt32Array = PackedInt32Array()
	for intZ: int in range(intLong - 1):
		for intX: int in range(intWide - 1):
			var intAt: int = intZ * intWide + intX
			var pckFour: PackedInt32Array = PackedInt32Array([pckIds[intAt], pckIds[intAt + 1], pckIds[intAt + intWide + 1], pckIds[intAt + intWide]])
			if not pckFour.has(-1):
				pckFaces.append_array(PackedInt32Array([pckFour[0], pckFour[1], pckFour[2], pckFour[0], pckFour[2], pckFour[3]]))
	if pckFaces.size() / 6.0 * FLT_SQUARE * FLT_SQUARE < FLT_LEAST:
		return false
	var arrOut: Array = []
	arrOut.resize(Mesh.ARRAY_MAX)
	arrOut[Mesh.ARRAY_VERTEX] = pckPoints
	arrOut[Mesh.ARRAY_COLOR] = pckDeep
	arrOut[Mesh.ARRAY_INDEX] = pckFaces
	objTo.arrSheet = arrOut
	return true


## How much of its full depth the flood has at a spot, 0 (outside) to 1, metres from the event's base.
static func share_at(objOf: NewsEvent, vc2At: Vector2) -> float:
	for pckOutline: PackedVector2Array in objOf.arrOutlines:
		if Geometry2D.is_point_in_polygon(vc2At, pckOutline):
			return clampf(CityGeom.closest_on_boundary(pckOutline, vc2At).distance_to(vc2At) / FLT_RIM, 0.01, 1.0)
	return 0.0


func _on_started(objNew: NewsEvent) -> void:
	if not objNew.resKind.bolFlood:
		return
	if nodSheet != null:
		nodSheet.queue_free()
	objEvent = objNew
	bolRising = true
	bolTold = false
	fltRisen = 0.0
	var mshSheet: ArrayMesh = ArrayMesh.new()
	mshSheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, objEvent.arrSheet)
	nodSheet = MeshInstance3D.new()
	nodSheet.name = "Sheet"
	nodSheet.mesh = mshSheet
	nodSheet.material_override = matFlood
	nodSheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodSheet.extra_cull_margin = 1.0
	add_child(nodSheet)
	_put_in_place()


func _on_ended(objOld: NewsEvent) -> void:
	if objOld == objEvent:
		bolRising = false


func _put_in_place() -> void:
	if nodSheet != null:
		nodSheet.position = Vector3(nodNews.nodOrigin.scene_x(objEvent.fltBaseX), 0.0, nodNews.nodOrigin.scene_z(objEvent.fltBaseZ))


func _process(fltDelta: float) -> void:
	if objEvent == null:
		return
	fltRisen = move_toward(fltRisen, 1.0 if bolRising else 0.0, fltDelta / FLT_RISES)
	matFlood.set_shader_parameter("depth", nodNews.resSettings.fltFloodDeep * fltRisen)
	matFlood.set_shader_parameter("hidden", FLT_HIDDEN)
	if not bolRising and fltRisen <= 0.0:
		nodSheet.queue_free()
		nodSheet = null
		objEvent = null


## The flood's surface at a place in the scene, or NAN: dry there, or not at that height.
func surface(vc3At: Vector3) -> float:
	if objEvent == null or fltRisen < 0.1:
		return NAN
	var fltX: float = nodNews.nodOrigin.world_x(vc3At.x)
	var fltZ: float = nodNews.nodOrigin.world_z(vc3At.z)
	var fltShare: float = share_at(objEvent, Vector2(fltX - objEvent.fltBaseX, fltZ - objEvent.fltBaseZ))
	var fltDeep: float = nodNews.resSettings.fltFloodDeep * fltRisen * fltShare - FLT_HIDDEN * (1.0 - fltShare)
	if fltShare <= 0.0 or fltDeep < 0.05 or not is_nan(CityGen.water_height(fltX, fltZ)):
		return NAN
	var fltY: float = CityGen.ground_height(fltX, fltZ) + fltDeep
	return fltY if vc3At.y < fltY + FLT_OVER and vc3At.y > fltY - FLT_UNDER else NAN


func _physics_process(fltDelta: float) -> void:
	if objEvent == null or not nodNews.nodPlayer.bolPlaying or nodNews.nodPlayer.body() == null:
		return
	var nodPlayer: CityPlayer = nodNews.nodPlayer
	if is_nan(surface(nodPlayer.body().global_position)):
		return
	if not bolTold:
		bolTold = true
		nodPlayer.say("Flooded street: wheels crawl here, off-road vehicles less. Whatever hovers glides over it, and the jetski can ride it", 6.0)
	var resEngine: VehicleUpgrade = nodPlayer.engine_on(nodPlayer.intMode)
	if nodPlayer.intMode == CityPlayer.Mode.OFF_ROADER or PlayerVehicles.is_rough(nodPlayer.intMode) or (resEngine != null and resEngine.bolFloods):
		nodPlayer.slow_to(nodNews.resSettings.fltFloodOffRoader, FLT_DRAG * fltDelta)
	elif CityPlayer.is_car(nodPlayer.intMode):
		nodPlayer.slow_to(nodNews.resSettings.fltFloodCar, FLT_DRAG * fltDelta)
	elif CityPlayer.is_two_wheeled(nodPlayer.intMode):
		nodPlayer.slow_to(nodNews.resSettings.fltFloodBicycle, FLT_DRAG * fltDelta)
