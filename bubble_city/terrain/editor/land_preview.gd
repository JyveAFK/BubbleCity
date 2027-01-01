class_name LandPreview
extends Node3D
## The land as the terrain editor shows it while you move its sliders: the ground, the water, the main roads and the highways'
## lines, without a city on them. It is made again from the values on a worker thread, as fast as that goes, while the one
## before stays in view.
##
## Near the camera it is a grid of FLT_NEAR_STEP, the same as CityTerrainSettings' own grid for the road limit, so
## its heights are the city's; the limit itself is worked out here in two sweeps over the whole grid instead of point by
## point, which is far quicker and as good as the same. Past that the land is a coarser grid, brought up to
## date once the near one has settled. Pits, mounds, canyons and mesas (CityLandforms) are on it. Mountain lakes, airports' level ground and golf courses are not on it: "Show the city" has those.
##
## What does not change with the values (water, distance to the shore, bands, road lines) is worked out once for a place
## and kept until the camera has gone FLT_MOVE from there.

signal refreshed

const SHD_LAND: Shader = preload("res://bubble_city/terrain/editor/land_preview.gdshader")
const FLT_NEAR_STEP: float = 50.0
const INT_NEAR: int = 129
const FLT_FAR_STEP: float = 200.0
const INT_FAR: int = 141
## Far grid squares under the near grid, and near steps in one of them.
@warning_ignore("integer_division")
const INT_HOLE: int = (INT_NEAR - 1) / 4
@warning_ignore("integer_division")
const INT_HOLE_FROM: int = (INT_FAR - 1 - INT_HOLE) / 2
const INT_PER_FAR: int = 4
const FLT_MOVE: float = 1200.0
## A road is measured and laid in lengths of this, metres. Steeper than FLT_STEEP it is drawn striped.
const FLT_ROAD_STEP: float = 25.0
const FLT_STEEP: float = 0.12
const FLT_ROAD_LIFT: float = 1.0
const FLT_ROAD_HALF: float = 9.0
const FLT_HIGHWAY_HALF: float = 17.0
## By CityRegion.Band. Alpha 1 is water.
const COL_LAND: Array[Color] = [Color(0.25, 0.24, 0.27, 0.0), Color(0.2, 0.28, 0.11, 0.0), Color(0.24, 0.29, 0.16, 0.0),
	Color(0.42, 0.35, 0.21, 0.0), Color(0.3, 0.28, 0.26, 0.0), Color(0.03, 0.09, 0.2, 1.0)]
const COL_ROAD: Color = Color(0.92, 0.9, 0.82, 0.0)
const COL_HIGHWAY: Color = Color(0.06, 0.06, 0.08, 0.0)

## What one grid knows about its place, whatever the values are.
class Place:
	extends RefCounted
	var vc2Mid: Vector2 = Vector2.INF
	var intSide: int = 0
	var fltStep: float = 0.0
	var pckWet: PackedByteArray = PackedByteArray()
	var pckBand: PackedByteArray = PackedByteArray()
	## How much of the hills is left this close to water, 0 to 1.
	var pckShore: PackedFloat32Array = PackedFloat32Array()
	## To be looked at again: the mountains reach further or less far out.
	var bolStale: bool = false
	## The mountains at the map's own height, with their ridges.
	var pckMountain: PackedFloat32Array = PackedFloat32Array()
	var pckIndices: PackedInt32Array = PackedInt32Array()
	## The last heights.
	var pckHeight: PackedFloat32Array = PackedFloat32Array()

var nodCamera: Node3D
var objOrigin: CityOrigin
var objLayout: CityLayout
## The hills' noise and sums, with a preset of its own that takes the sliders' values.
var objLand: CityTerrainSettings
var resLand: CityRegionPreset
var fltMountainsWere: float = 0.0
## What a map made from scratch has each way (MapLayout), or nothing.
var dicLayout: Dictionary[String, float] = {}
var dicValues: Dictionary[String, float] = {}
var objNear: Place = Place.new()
var objFar: Place = Place.new()
## Straight pieces of road round the near grid's middle: [from, to, is it a highway].
var arrRoads: Array[Array] = []
var nodNear: MeshInstance3D = MeshInstance3D.new()
var nodFar: MeshInstance3D = MeshInstance3D.new()
var nodRoads: MeshInstance3D = MeshInstance3D.new()
var nodStart: Label3D = Label3D.new()
## For the words beside the sliders, round the camera: the highest ground, the steepest main road and the share of them that is steep.
var fltHighest: float = 0.0
var fltSteepest: float = 0.0
var fltSteepShare: float = 0.0

var _intTask: int = -1
var _bolValuesNew: bool = false
var _bolFarOld: bool = false
var _bolStop: bool = false
var _arrMade: Array = []


## resPreset: the map as it is without the values.
func setup(objLayoutIn: CityLayout, resPreset: CityRegionPreset, objOriginIn: CityOrigin, nodCameraIn: Node3D, dicLayoutIn: Dictionary[String, float]) -> void:
	dicLayout = dicLayoutIn.duplicate()
	objLayout = objLayoutIn
	objOrigin = objOriginIn
	nodCamera = nodCameraIn
	resLand = resPreset.with_overrides({"fltRoadGradeMax": 0.0}) # The limit is done here.
	fltMountainsWere = LandValues.mountains_of(resPreset)
	objLand = CityTerrainSettings.new()
	_set_region()
	var matLand: ShaderMaterial = ShaderMaterial.new()
	matLand.shader = SHD_LAND
	var matRoad: ShaderMaterial = ShaderMaterial.new()
	matRoad.shader = SHD_LAND
	matRoad.set_shader_parameter("is_road", true)
	for nodMesh: MeshInstance3D in [nodNear, nodFar, nodRoads] as Array[MeshInstance3D]:
		nodMesh.material_override = matRoad if nodMesh == nodRoads else matLand
		nodMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(nodMesh)
	nodStart.text = "Start"
	nodStart.font_size = 40
	nodStart.outline_size = 14
	nodStart.fixed_size = true
	nodStart.pixel_size = 0.0008
	nodStart.no_depth_test = true
	nodStart.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nodStart.hide()
	add_child(nodStart)


func _set_region() -> void:
	objLand.setup(CityRegion.new(resLand, objLayout.intLayoutSeed, objLayout.resSettings.arrWaterOverrides), objLayout.resSettings.intMasterSeed)
	objLand.objRegion.bolFormsClear = false


func show_values(dicNew: Dictionary[String, float]) -> void:
	dicValues = dicNew.duplicate()
	_bolValuesNew = true


## Whether what is in view is up to date.
func is_settled() -> bool:
	return _intTask < 0 and not _bolValuesNew and not _bolFarOld and nodNear.mesh != null


## The land's height at a spot near the camera, world metres; 0 where it isn't known.
func height_at(fltX: float, fltZ: float) -> float:
	if objNear.pckHeight.is_empty():
		return 0.0
	var fltHalf: float = float(INT_NEAR - 1) * 0.5 * FLT_NEAR_STEP
	var vc2At: Vector2 = Vector2(fltX, fltZ) - objNear.vc2Mid
	if absf(vc2At.x) >= fltHalf or absf(vc2At.y) >= fltHalf:
		return 0.0
	return _on_grid(objNear.pckHeight, vc2At + Vector2(fltHalf, fltHalf))


func _process(_fltDelta: float) -> void:
	if objLand == null:
		return
	if _intTask >= 0 and WorkerThreadPool.is_task_completed(_intTask):
		WorkerThreadPool.wait_for_task_completion(_intTask)
		_intTask = -1
		_take()
	if _intTask < 0 and is_visible_in_tree():
		_start()
	for nodMesh: MeshInstance3D in [nodNear, nodRoads, nodFar] as Array[MeshInstance3D]:
		var vc2Mid: Vector2 = objFar.vc2Mid if nodMesh == nodFar else objNear.vc2Mid
		if vc2Mid != Vector2.INF:
			nodMesh.position = Vector3(objOrigin.scene_x(vc2Mid.x), 0.0, objOrigin.scene_z(vc2Mid.y))
	nodStart.position = Vector3(objOrigin.scene_x(0.0), height_at(0.0, 0.0) + 30.0, objOrigin.scene_z(0.0))


func _exit_tree() -> void:
	_bolStop = true
	if _intTask >= 0:
		WorkerThreadPool.wait_for_task_completion(_intTask)
		_intTask = -1


## The next thing to do, if any. The worker reads the values from resLand, so they only change here, between two tasks.
func _start() -> void:
	var vc3At: Vector3 = nodCamera.global_position
	var vc2At: Vector2 = Vector2(objOrigin.world_x(vc3At.x), objOrigin.world_z(vc3At.z))
	var bolMoved: bool = objNear.vc2Mid == Vector2.INF or vc2At.distance_to(objNear.vc2Mid) > FLT_MOVE
	if not bolMoved and not _bolValuesNew and not _bolFarOld:
		return
	if _bolValuesNew:
		for strValue: String in dicValues:
			if strValue in resLand and strValue != "fltRoadGradeMax":
				resLand.set(strValue, dicValues[strValue])
		_move_mountains()
		resLand.fltHillsFullAt = resLand.fltHillsStartAt + LandValues.FLT_FADE if resLand.fltHillsStartAt > 0.0 else 0.0
		objLand.noiHill.frequency = 1.0 / maxf(resLand.fltHillSize, 10.0)
		objLand.noiRipple.frequency = 1.0 / maxf(resLand.fltBumpSize, 10.0)
		resLand.arrLandforms = LandValues.shapes_of(dicValues)
		objLand.objRegion.objForms = CityLandforms.new(resLand, objLayout.intLayoutSeed)
		objLand.objRegion.objForms.cbLoopsAway = objLayout.loops_away
	var bolFar: bool = not _bolValuesNew and not bolMoved
	_bolFarOld = not bolFar
	_bolValuesNew = false
	var vc2Mid: Vector2 = vc2At.snappedf(FLT_FAR_STEP) if bolMoved else objNear.vc2Mid
	_arrMade = []
	_intTask = WorkerThreadPool.add_task(_make.bind(vc2Mid, bolFar, float(dicValues.get("fltRoadGradeMax", 0.08)),
		float(dicValues.get("fltMountains", fltMountainsWere)) / maxf(fltMountainsWere, 1.0)), true, "Shape the land")


## On a map made from scratch, higher mountains also reach further out (MapLayout), as they will on the saved map.
func _move_mountains() -> void:
	var fltNew: float = float(dicValues.get("fltMountains", fltMountainsWere))
	if dicLayout.is_empty() or is_equal_approx(fltNew, fltMountainsWere):
		return
	dicLayout["mountain_height"] = fltNew
	resLand = resLand.with_overrides(MapLayout.overrides(dicLayout))
	fltMountainsWere = fltNew
	_set_region()
	objNear.bolStale = true
	objFar.bolStale = true


## Puts what the worker made in view.
func _take() -> void:
	if _arrMade.is_empty():
		return
	var bolFar: bool = _arrMade[0]
	var objPlace: Place = _arrMade[1]
	if bolFar:
		objFar = objPlace
		nodFar.mesh = _mesh_of(_arrMade[2])
	else:
		objNear = objPlace
		arrRoads = _arrMade[3]
		nodNear.mesh = _mesh_of(_arrMade[2])
		nodRoads.mesh = _mesh_of(_arrMade[4])
		fltHighest = _arrMade[5]
		fltSteepest = _arrMade[6]
		fltSteepShare = _arrMade[7]
		nodStart.show()
	_arrMade = []
	refreshed.emit()


static func _mesh_of(arrArrays: Array) -> ArrayMesh:
	var mshOut: ArrayMesh = ArrayMesh.new()
	if not (arrArrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrArrays)
	return mshOut


# ---------------------------------------------------------------- on a worker thread

func _make(vc2Mid: Vector2, bolFar: bool, fltGrade: float, fltMountains: float) -> void:
	var objPlace: Place = objFar if bolFar else objNear
	var arrLines: Array[Array] = arrRoads
	if objPlace.vc2Mid != vc2Mid or objPlace.bolStale:
		objPlace = _look_round(vc2Mid, INT_FAR if bolFar else INT_NEAR, FLT_FAR_STEP if bolFar else FLT_NEAR_STEP, bolFar)
		if objPlace == null:
			return
		if not bolFar:
			arrLines = _find_roads(vc2Mid)
	objLand.set_levels(fltGrade)
	objPlace.pckHeight = _heights(objPlace, fltGrade, fltMountains)
	if bolFar:
		_fit_hole(objPlace)
		_arrMade = [true, objPlace, _arrays(objPlace, objLand.objRegion.objForms)]
		return
	_fit_rim(objPlace)
	var arrLaid: Array = _lay_roads(objPlace, arrLines)
	var fltTop: float = 0.0
	for fltY: float in objPlace.pckHeight:
		fltTop = maxf(fltTop, fltY)
	_arrMade = [false, objPlace, _arrays(objPlace, objLand.objRegion.objForms), arrLines, arrLaid[0], fltTop, arrLaid[1], arrLaid[2]]


## What the land is like round a place: null if the screen was left meanwhile.
func _look_round(vc2Mid: Vector2, intSide: int, fltStep: float, bolFar: bool) -> Place:
	var objOut: Place = Place.new()
	objOut.vc2Mid = vc2Mid
	objOut.intSide = intSide
	objOut.fltStep = fltStep
	var objRegion: CityRegion = objLand.objRegion
	var fltHalf: float = float(intSide - 1) * 0.5 * fltStep
	var pckShoreFar: PackedFloat32Array = PackedFloat32Array()
	for intJ: int in intSide:
		if _bolStop:
			return null
		for intI: int in intSide:
			var fltX: float = vc2Mid.x - fltHalf + float(intI) * fltStep
			var fltZ: float = vc2Mid.y - fltHalf + float(intJ) * fltStep
			var vc4S: Vector4 = objRegion.sample_packed(fltX, fltZ)
			var bolWet: bool = vc4S.x > 0.5
			objOut.pckWet.append(1 if bolWet else 0)
			objOut.pckBand.append(int(CityRegion.Band.WATER) if bolWet else clampi(int(vc4S.y), 0, COL_LAND.size() - 1))
			pckShoreFar.append(0.0 if bolWet else CityTerrainSettings.FLT_SHORE_FAR * 2.0)
			var fltMountain: float = 0.0 if bolWet else objRegion.mountain_height(fltX, fltZ)
			if fltMountain > 0.0:
				var fltRidge: float = objLand.noiRidge.get_noise_2d(fltX, fltZ) * 0.5 + 0.5
				fltMountain *= 0.6 + 0.4 * fltRidge * fltRidge * objLand.fltRidgeAmount
			objOut.pckMountain.append(fltMountain)
	_spread(pckShoreFar, intSide, fltStep)
	for intK: int in pckShoreFar.size():
		if _bolStop:
			return null
		var fltShore: float = smoothstep(CityTerrainSettings.FLT_SHORE_NEAR, CityTerrainSettings.FLT_SHORE_FAR, pckShoreFar[intK])
		# Exactly as the city has it, but only asked where there is water about: that is slow.
		if not bolFar and pckShoreFar[intK] > 0.0 and pckShoreFar[intK] < CityTerrainSettings.FLT_SHORE_FAR + 150.0:
			@warning_ignore("integer_division")
			var intRow: int = intK / intSide
			fltShore = objLand._shore_factor(vc2Mid.x - fltHalf + float(intK % intSide) * fltStep, vc2Mid.y - fltHalf + float(intRow) * fltStep)
		objOut.pckShore.append(fltShore)
	for intJ: int in intSide - 1:
		for intI: int in intSide - 1:
			if bolFar and intI >= INT_HOLE_FROM and intI < INT_HOLE_FROM + INT_HOLE and intJ >= INT_HOLE_FROM and intJ < INT_HOLE_FROM + INT_HOLE:
				continue
			var intAt: int = intJ * intSide + intI
			objOut.pckIndices.append_array(PackedInt32Array([intAt, intAt + 1, intAt + intSide + 1, intAt, intAt + intSide + 1, intAt + intSide]))
	return objOut


## Lowers every point to no more than fltPerStep, for each step of the way, above any other one: two sweeps, there and back.
## The way goes straight, across or two on and one aside, so it is at most some 3% longer than as the crow flies.
static func _spread(pckOf: PackedFloat32Array, intSide: int, fltPerStep: float) -> void:
	var intAll: int = pckOf.size()
	for intTurn: int in 2:
		var intSign: int = 1 if intTurn == 0 else -1
		# Back over the points already done: how far aside, how far back, and what that way may climb.
		var arrWays: Array[Vector3] = [Vector3(-1, 0, fltPerStep), Vector3(0, -1, fltPerStep), Vector3(-1, -1, fltPerStep * sqrt(2.0)), Vector3(1, -1, fltPerStep * sqrt(2.0)),
			Vector3(-1, -2, fltPerStep * sqrt(5.0)), Vector3(1, -2, fltPerStep * sqrt(5.0)), Vector3(-2, -1, fltPerStep * sqrt(5.0)), Vector3(2, -1, fltPerStep * sqrt(5.0))]
		var pckAside: PackedInt32Array = PackedInt32Array()
		var pckAt: PackedInt32Array = PackedInt32Array()
		var pckClimb: PackedFloat32Array = PackedFloat32Array()
		for vc3Way: Vector3 in arrWays:
			pckAside.append(int(vc3Way.x) * intSign)
			pckAt.append((int(vc3Way.x) + int(vc3Way.y) * intSide) * intSign)
			pckClimb.append(vc3Way.z)
		for intK: int in intAll:
			var intAt: int = intK if intTurn == 0 else intAll - 1 - intK
			var intI: int = intAt % intSide
			var fltBest: float = pckOf[intAt]
			for intW: int in 8:
				var intFrom: int = intAt + pckAt[intW]
				var intColumn: int = intI + pckAside[intW]
				if intFrom >= 0 and intFrom < intAll and intColumn >= 0 and intColumn < intSide:
					fltBest = minf(fltBest, pckOf[intFrom] + pckClimb[intW])
			pckOf[intAt] = fltBest


## CityTerrainSettings.dry_height for a whole grid.
func _heights(objPlace: Place, fltGrade: float, fltMountains: float) -> PackedFloat32Array:
	var pckOut: PackedFloat32Array = PackedFloat32Array()
	var intSide: int = objPlace.intSide
	var fltHalf: float = float(intSide - 1) * 0.5 * objPlace.fltStep
	pckOut.resize(intSide * intSide)
	for intJ: int in intSide:
		var fltZ: float = objPlace.vc2Mid.y - fltHalf + float(intJ) * objPlace.fltStep
		for intI: int in intSide:
			var intAt: int = intJ * intSide + intI
			var fltShore: float = objPlace.pckShore[intAt]
			if fltShore > 0.0:
				pckOut[intAt] = objLand.hills(objPlace.vc2Mid.x - fltHalf + float(intI) * objPlace.fltStep, fltZ) * fltShore
	if fltGrade > 0.0:
		_spread(pckOut, intSide, objPlace.fltStep * fltGrade)
	var objForms: CityLandforms = objLand.objRegion.objForms
	for intAt: int in pckOut.size():
		if objPlace.pckWet[intAt] == 1:
			pckOut[intAt] = resLand.fltWaterLevel
			continue
		var fltUp: float = objPlace.pckMountain[intAt] * fltMountains
		if objForms.is_empty():
			pckOut[intAt] += fltUp
			continue
		@warning_ignore("integer_division")
		var intRow: int = intAt / intSide
		var fltAtX: float = objPlace.vc2Mid.x - fltHalf + float(intAt % intSide) * objPlace.fltStep
		var fltAtZ: float = objPlace.vc2Mid.y - fltHalf + float(intRow) * objPlace.fltStep
		var fltHill: float = lerpf(pckOut[intAt], objForms.streets(fltAtX, fltAtZ, pckOut[intAt], fltGrade), objPlace.pckShore[intAt])
		pckOut[intAt] = objLand.with_open(fltAtX, fltAtZ, fltHill + fltUp, objPlace.pckShore[intAt])
	return pckOut


## The far grid takes the near one's heights along the hole it lies in, so there is no gap between them.
func _fit_hole(objPlace: Place) -> void:
	for intJ: int in INT_HOLE + 1:
		for intI: int in INT_HOLE + 1:
			objPlace.pckHeight[(INT_HOLE_FROM + intJ) * INT_FAR + INT_HOLE_FROM + intI] = objNear.pckHeight[intJ * INT_PER_FAR * INT_NEAR + intI * INT_PER_FAR]


## And the near grid's edge runs straight between the points they share.
static func _fit_rim(objPlace: Place) -> void:
	for intK: int in INT_NEAR:
		var intOver: int = intK % INT_PER_FAR
		if intOver == 0:
			continue
		var fltT: float = float(intOver) / float(INT_PER_FAR)
		for vc2iLine: Vector2i in [Vector2i(0, 1), Vector2i((INT_NEAR - 1) * INT_NEAR, 1), Vector2i(0, INT_NEAR), Vector2i(INT_NEAR - 1, INT_NEAR)] as Array[Vector2i]:
			var intA: int = vc2iLine.x + (intK - intOver) * vc2iLine.y
			objPlace.pckHeight[vc2iLine.x + intK * vc2iLine.y] = lerpf(objPlace.pckHeight[intA], objPlace.pckHeight[intA + INT_PER_FAR * vc2iLine.y], fltT)


static func _arrays(objPlace: Place, objForms: CityLandforms) -> Array:
	var intSide: int = objPlace.intSide
	var fltStep: float = objPlace.fltStep
	var fltHalf: float = float(intSide - 1) * 0.5 * fltStep
	var pckH: PackedFloat32Array = objPlace.pckHeight
	var pckVerts: PackedVector3Array = PackedVector3Array()
	var pckNormals: PackedVector3Array = PackedVector3Array()
	var pckColours: PackedColorArray = PackedColorArray()
	pckVerts.resize(pckH.size())
	pckNormals.resize(pckH.size())
	pckColours.resize(pckH.size())
	for intJ: int in intSide:
		for intI: int in intSide:
			var intAt: int = intJ * intSide + intI
			pckVerts[intAt] = Vector3(float(intI) * fltStep - fltHalf, pckH[intAt], float(intJ) * fltStep - fltHalf)
			var fltDx: float = pckH[mini(intI + 1, intSide - 1) + intJ * intSide] - pckH[maxi(intI - 1, 0) + intJ * intSide]
			var fltDz: float = pckH[intI + mini(intJ + 1, intSide - 1) * intSide] - pckH[intI + maxi(intJ - 1, 0) * intSide]
			pckNormals[intAt] = Vector3(-fltDx, 2.0 * fltStep, -fltDz).normalized()
			var intBand: int = objPlace.pckBand[intAt]
			if (intBand == CityRegion.Band.CITY or intBand == CityRegion.Band.FARMLAND) and not objForms.arrOpen.is_empty() \
					and objForms.is_open(objPlace.vc2Mid.x - fltHalf + float(intI) * fltStep, objPlace.vc2Mid.y - fltHalf + float(intJ) * fltStep):
				intBand = CityRegion.Band.PLAINS
			pckColours[intAt] = COL_LAND[intBand]
	var arrOut: Array = []
	arrOut.resize(Mesh.ARRAY_MAX)
	arrOut[Mesh.ARRAY_VERTEX] = pckVerts
	arrOut[Mesh.ARRAY_NORMAL] = pckNormals
	arrOut[Mesh.ARRAY_COLOR] = pckColours
	arrOut[Mesh.ARRAY_INDEX] = objPlace.pckIndices
	return arrOut


## A height on the near grid's triangles, vc2At from its corner.
static func _on_grid(pckH: PackedFloat32Array, vc2At: Vector2) -> float:
	var intI: int = clampi(int(vc2At.x / FLT_NEAR_STEP), 0, INT_NEAR - 2)
	var intJ: int = clampi(int(vc2At.y / FLT_NEAR_STEP), 0, INT_NEAR - 2)
	var fltTx: float = vc2At.x / FLT_NEAR_STEP - float(intI)
	var fltTz: float = vc2At.y / FLT_NEAR_STEP - float(intJ)
	var intAt: int = intJ * INT_NEAR + intI
	var fltFar: float = pckH[intAt + INT_NEAR + 1]
	if fltTx > fltTz:
		return pckH[intAt] + (pckH[intAt + 1] - pckH[intAt]) * fltTx + (fltFar - pckH[intAt + 1]) * fltTz
	return pckH[intAt] + (pckH[intAt + INT_NEAR] - pckH[intAt]) * fltTz + (fltFar - pckH[intAt + INT_NEAR]) * fltTx


# ---------------------------------------------------------------- the roads' lines

## The main roads and highways within the near grid, as straight pieces round its middle.
func _find_roads(vc2Mid: Vector2) -> Array[Array]:
	var arrOut: Array[Array] = []
	var fltHalf: float = float(INT_NEAR - 1) * 0.5 * FLT_NEAR_STEP
	var fltCell: float = objLayout.fltCell
	var dicSeen: Dictionary[int, bool] = {}
	for intZ: int in range(floori((vc2Mid.y - fltHalf) / fltCell) - 1, floori((vc2Mid.y + fltHalf) / fltCell) + 2):
		for intX: int in range(floori((vc2Mid.x - fltHalf) / fltCell) - 1, floori((vc2Mid.x + fltHalf) / fltCell) + 2):
			var vc2iCell: Vector2i = Vector2i(intX, intZ)
			if _bolStop or not objLayout.cell_builds(vc2iCell):
				continue
			var vc2Shift: Vector2 = Vector2(vc2iCell) * fltCell - vc2Mid
			var arrVor: Array = objLayout.voronoi(vc2iCell)
			var pckEdge: PackedVector2Array = arrVor[0]
			var arrBeyond: Array[Vector2i] = arrVor[1]
			for intE: int in pckEdge.size():
				var bolFirst: bool = not objLayout.cell_builds(arrBeyond[intE]) or CityLayout._less(vc2iCell, arrBeyond[intE])
				if bolFirst and objLayout.edge_is_arterial(vc2iCell, arrBeyond[intE]):
					arrOut.append([pckEdge[intE] + vc2Shift, pckEdge[(intE + 1) % pckEdge.size()] + vc2Shift, false])
			for arrAvenue: Array in objLayout.avenues_near(vc2iCell):
				if not dicSeen.has(int(arrAvenue[2])):
					dicSeen[int(arrAvenue[2])] = true
					arrOut.append([(arrAvenue[0] as Vector2) + vc2Shift, (arrAvenue[1] as Vector2) + vc2Shift, false])
	if _bolStop:
		return arrOut
	for objRoute: CityHighways.Route in objLayout.objHighways.routes_in(vc2Mid.x - fltHalf, vc2Mid.y - fltHalf, vc2Mid.x + fltHalf, vc2Mid.y + fltHalf, true):
		var vc2From: Vector2 = Vector2(objRoute.vc2iFrame) * fltCell - vc2Mid
		for intK: int in range(0, objRoute.pckFine.size() - 1, 2):
			arrOut.append([objRoute.pckFine[intK] + vc2From, objRoute.pckFine[mini(intK + 2, objRoute.pckFine.size() - 1)] + vc2From, true])
	return arrOut


## Lays them on the ground: [mesh arrays, steepest main road, share of the main roads' length that is steep].
func _lay_roads(objPlace: Place, arrLines: Array[Array]) -> Array:
	var pckVerts: PackedVector3Array = PackedVector3Array()
	var pckColours: PackedColorArray = PackedColorArray()
	var pckUvs: PackedVector2Array = PackedVector2Array()
	var pckH: PackedFloat32Array = objPlace.pckHeight
	var fltHalf: float = float(INT_NEAR - 1) * 0.5 * FLT_NEAR_STEP
	var vc2Corner: Vector2 = Vector2(fltHalf, fltHalf)
	var fltMost: float = 0.0
	var fltSteep: float = 0.0
	var fltAll: float = 0.0
	for arrLine: Array in arrLines:
		var vc2A: Vector2 = arrLine[0]
		var vc2B: Vector2 = arrLine[1]
		var bolHighway: bool = arrLine[2]
		var intPieces: int = maxi(1, ceili(vc2A.distance_to(vc2B) / FLT_ROAD_STEP))
		var fltLong: float = vc2A.distance_to(vc2B) / float(intPieces)
		if fltLong < 0.5:
			continue
		var vc2Side: Vector2 = (vc2B - vc2A).normalized().orthogonal() * (FLT_HIGHWAY_HALF if bolHighway else FLT_ROAD_HALF)
		var vc2P: Vector2 = vc2A
		for intP: int in intPieces:
			var vc2Q: Vector2 = vc2A.lerp(vc2B, float(intP + 1) / float(intPieces))
			var vc2At: Vector2 = vc2P
			vc2P = vc2Q
			var vc2M: Vector2 = (vc2At + vc2Q) * 0.5
			if absf(vc2M.x) > fltHalf - 30.0 or absf(vc2M.y) > fltHalf - 30.0:
				continue
			# Bridges are not drawn.
			if objPlace.pckWet[roundi((vc2M.y + fltHalf) / FLT_NEAR_STEP) * INT_NEAR + roundi((vc2M.x + fltHalf) / FLT_NEAR_STEP)] == 1:
				continue
			# Nor is there a street on an open pit or mesa.
			var bolOpen: bool = false
			for vc2On: Vector2 in [vc2At, vc2M, vc2Q] as Array[Vector2]:
				bolOpen = bolOpen or (not bolHighway and objLand.objRegion.objForms.is_open(objPlace.vc2Mid.x + vc2On.x, objPlace.vc2Mid.y + vc2On.y))
			if bolOpen:
				continue
			var fltClimb: float = absf(_on_grid(pckH, vc2Q + vc2Corner) - _on_grid(pckH, vc2At + vc2Corner)) / fltLong
			if not bolHighway:
				fltMost = maxf(fltMost, fltClimb)
				fltAll += fltLong
				fltSteep += fltLong if fltClimb > FLT_STEEP else 0.0
			var colPiece: Color = COL_HIGHWAY if bolHighway else COL_ROAD
			colPiece.a = 0.5 if not bolHighway and fltClimb > FLT_STEEP else 0.0
			var arrCorners: Array[Vector2] = [vc2At - vc2Side, vc2At + vc2Side, vc2Q + vc2Side, vc2Q - vc2Side]
			var arrLifted: Array[Vector3] = []
			for vc2C: Vector2 in arrCorners:
				arrLifted.append(Vector3(vc2C.x, _on_grid(pckH, vc2C + vc2Corner) + FLT_ROAD_LIFT, vc2C.y))
			for intC: int in [0, 1, 2, 0, 2, 3] as Array[int]:
				pckVerts.append(arrLifted[intC])
				pckColours.append(colPiece)
				pckUvs.append(Vector2(0.0, 0.0 if intC < 2 else fltLong))
	var pckNormals: PackedVector3Array = PackedVector3Array()
	pckNormals.resize(pckVerts.size())
	pckNormals.fill(Vector3.UP)
	var arrArrays: Array = []
	arrArrays.resize(Mesh.ARRAY_MAX)
	arrArrays[Mesh.ARRAY_VERTEX] = pckVerts
	arrArrays[Mesh.ARRAY_NORMAL] = pckNormals
	arrArrays[Mesh.ARRAY_COLOR] = pckColours
	arrArrays[Mesh.ARRAY_TEX_UV] = pckUvs
	return [arrArrays, fltMost, fltSteep / maxf(fltAll, 1.0)]
