class_name CityCisterns
extends Node3D
## The water in the cisterns under the parks (CitySewer.Cistern): while a flash flood is in the streets (NewsFlood), the ones
## under that district fill, and they empty slowly once it is over. The halls themselves are part of the city
## (CitySewerMesh); this only has the sheets of water in them, and none at all when there is no flood.
##
## The water is the flood's shader with a material of its own, so a browser has no new shader to prepare.

## How long filling and emptying take, seconds.
const FLT_FILLS: float = 75.0
const FLT_EMPTIES: float = 180.0
## Looks for districts that have come or gone this often, seconds.
const FLT_LOOK_EVERY: float = 0.5
## A sheet's squares, as its shape follows the ground like the hall does, metres.
const FLT_SQUARE: float = 8.0
## Drawn no further off than the drains, metres.
const FLT_RANGE: float = 500.0
## Whoever is further over the water than this isn't in it, and water shallower than the second counts as none, metres.
const FLT_OVER: float = 3.0
const FLT_LEAST: float = 0.15


## One cistern with water in it.
class Pool:
	extends RefCounted
	var objData: CityCellData
	var objCistern: CitySewer.Cistern
	var nodSheet: MeshInstance3D


var nodNews: CityNews
var nodOrigin: CityOrigin
var nodStreamer: CityStreamer
var nodPlayer: CityPlayer
var matWater: ShaderMaterial
var objEvent: NewsEvent = null
var bolRising: bool = false
## 0 empty to 1 full.
var fltFull: float = 0.0
var fltLook: float = 0.0
var bolTold: bool = false
## By district and which of its cisterns.
var dicPools: Dictionary[Vector3i, Pool] = {}


func setup(nodNewsIn: CityNews, nodOriginIn: CityOrigin, nodStreamerIn: CityStreamer, nodPlayerIn: CityPlayer) -> void:
	nodNews = nodNewsIn
	nodOrigin = nodOriginIn
	nodStreamer = nodStreamerIn
	nodPlayer = nodPlayerIn
	matWater = ShaderMaterial.new()
	matWater.shader = NewsFlood.SHD_FLOOD
	WebLooks.simplify(matWater)
	nodNews.started.connect(_on_started)
	nodNews.ended.connect(_on_ended)
	nodOrigin.origin_shifted.connect(func(_vc3Offset: Vector3) -> void: _put_in_place())


func _on_started(objNew: NewsEvent) -> void:
	if not objNew.resKind.bolFlood:
		return
	_clear() # Another district's, still emptying.
	objEvent = objNew
	bolRising = true
	bolTold = false
	fltFull = 0.0
	fltLook = 0.0


func _on_ended(objOld: NewsEvent) -> void:
	if objOld == objEvent:
		bolRising = false


func _process(fltDelta: float) -> void:
	if objEvent == null:
		return
	fltFull = move_toward(fltFull, 1.0 if bolRising else 0.0, fltDelta / (FLT_FILLS if bolRising else FLT_EMPTIES))
	matWater.set_shader_parameter("depth", depth())
	if not bolRising and fltFull <= 0.0:
		_clear()
		objEvent = null
		return
	fltLook -= fltDelta
	if fltLook <= 0.0:
		fltLook = FLT_LOOK_EVERY
		_look_round()
		_tell()


## How deep the water is, metres.
func depth() -> float:
	return CitySewer.FLT_CISTERN_FULL * fltFull


## The water's surface at a place in the scene, or NAN: no cistern there, or no water in it.
func surface(vc3At: Vector3) -> float:
	if depth() < FLT_LEAST:
		return NAN
	var objPool: Pool = _pool_at(vc3At)
	if objPool == null:
		return NAN
	var fltBed: float = CityGen.ground_height(nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z)) - CitySewer.FLT_CISTERN_FLOOR
	return fltBed + depth() if vc3At.y > fltBed - 1.0 and vc3At.y < fltBed + depth() + FLT_OVER else NAN


## The one whose sunken floor is under a place, at any height, or null.
func _pool_at(vc3At: Vector3) -> Pool:
	for objPool: Pool in dicPools.values():
		var vc2From: Vector2 = Vector2(nodOrigin.world_x(vc3At.x) - objPool.objData.fltOriginX, nodOrigin.world_z(vc3At.z) - objPool.objData.fltOriginZ) \
			- objPool.objCistern.vc2Centre
		var fltU: float = vc2From.dot(objPool.objCistern.vc2U)
		var vc2Pit: Vector2 = objPool.objCistern.pit()
		if fltU > vc2Pit.x and fltU < vc2Pit.y and absf(vc2From.dot(objPool.objCistern.vc2V)) < objPool.objCistern.vc2Half.y:
			return objPool
	return null


## Water for the cisterns of districts that have come into the scene, and none for those that have left it.
func _look_round() -> void:
	for vc3iKey: Vector3i in dicPools.keys():
		var vc2iCell: Vector2i = Vector2i(vc3iKey.x, vc3iKey.y)
		if not nodStreamer.dicChunks.has(vc2iCell) or nodStreamer.dicChunks[vc2iCell].objData != dicPools[vc3iKey].objData:
			dicPools[vc3iKey].nodSheet.queue_free()
			dicPools.erase(vc3iKey)
	for vc2iCell: Vector2i in nodStreamer.dicChunks:
		var objData: CityCellData = nodStreamer.dicChunks[vc2iCell].objData
		if objData.objSewer == null:
			continue
		for intI: int in range(objData.objSewer.arrCisterns.size()):
			var vc3iKey: Vector3i = Vector3i(vc2iCell.x, vc2iCell.y, intI)
			var objCistern: CitySewer.Cistern = objData.objSewer.arrCisterns[intI]
			var vc2At: Vector2 = Vector2(objData.fltOriginX + objCistern.vc2Centre.x - objEvent.fltBaseX, objData.fltOriginZ + objCistern.vc2Centre.y - objEvent.fltBaseZ)
			if dicPools.has(vc3iKey) or NewsFlood.share_at(objEvent, vc2At) <= 0.0:
				continue
			var objPool: Pool = Pool.new()
			objPool.objData = objData
			objPool.objCistern = objCistern
			objPool.nodSheet = _make_sheet(objData, objCistern)
			add_child(objPool.nodSheet)
			dicPools[vc3iKey] = objPool
	_put_in_place()


## The sheet lies on the sunken floor; the shader lifts it by the depth. COLOR.r 1: the full depth everywhere (flood.gdshaderinc).
func _make_sheet(objData: CityCellData, objCistern: CitySewer.Cistern) -> MeshInstance3D:
	var vc2Pit: Vector2 = objCistern.pit()
	var intLong: int = ceili((vc2Pit.y - vc2Pit.x) / FLT_SQUARE)
	var intWide: int = ceili(objCistern.vc2Half.y * 2.0 / FLT_SQUARE)
	var pckPoints: PackedVector3Array = PackedVector3Array()
	var pckDeep: PackedColorArray = PackedColorArray()
	var pckFaces: PackedInt32Array = PackedInt32Array()
	for intV: int in range(intWide + 1):
		for intU: int in range(intLong + 1):
			var vc2At: Vector2 = objCistern.at(lerpf(vc2Pit.x, vc2Pit.y, float(intU) / float(intLong)),
				lerpf(-objCistern.vc2Half.y, objCistern.vc2Half.y, float(intV) / float(intWide)))
			var fltGround: float = CityGen.ground_height(objData.fltOriginX + vc2At.x, objData.fltOriginZ + vc2At.y)
			pckPoints.append(Vector3(vc2At.x, fltGround - CitySewer.FLT_CISTERN_FLOOR, vc2At.y))
			pckDeep.append(Color(1.0, 0.0, 0.0))
			if intU < intLong and intV < intWide:
				var intAt: int = intV * (intLong + 1) + intU
				# Clockwise from above: vc2V is a quarter turn from vc2U, as z is from x.
				pckFaces.append_array(PackedInt32Array([intAt, intAt + 1, intAt + intLong + 2, intAt, intAt + intLong + 2, intAt + intLong + 1]))
	var arrData: Array = []
	arrData.resize(Mesh.ARRAY_MAX)
	arrData[Mesh.ARRAY_VERTEX] = pckPoints
	arrData[Mesh.ARRAY_COLOR] = pckDeep
	arrData[Mesh.ARRAY_INDEX] = pckFaces
	var mshSheet: ArrayMesh = ArrayMesh.new()
	mshSheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrData)
	var nodSheet: MeshInstance3D = MeshInstance3D.new()
	nodSheet.name = "Water"
	nodSheet.mesh = mshSheet
	nodSheet.material_override = matWater
	nodSheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodSheet.extra_cull_margin = CitySewer.FLT_CISTERN_FULL
	nodSheet.visibility_range_end = FLT_RANGE
	nodSheet.layers = 2 # Like the drains: not lit by the Sun (World).
	return nodSheet


func _put_in_place() -> void:
	for objPool: Pool in dicPools.values():
		objPool.nodSheet.position = Vector3(nodOrigin.scene_x(objPool.objData.fltOriginX), 0.0, nodOrigin.scene_z(objPool.objData.fltOriginZ))


## Says so once if you are down in one as it fills.
func _tell() -> void:
	if bolTold or not bolRising or not nodPlayer.bolPlaying or nodPlayer.body() == null:
		return
	if not is_nan(surface(nodPlayer.body().global_position)):
		bolTold = true
		nodPlayer.say("The storm is running into this cistern: the ramp leads up to the ledge", 6.0)


func _clear() -> void:
	for objPool: Pool in dicPools.values():
		objPool.nodSheet.queue_free()
	dicPools.clear()
