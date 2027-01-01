class_name CityFarGround
extends Node3D
## The ground past the built ring (M4a): one coarse mesh of the hills, mountains and water out
## to the view distance, coloured by the region's bands. Its heights are worked out on a worker
## thread and remade as the camera moves. far_ground.gdshader sinks it under the built cells,
## so it never shows through their ground, and leaves it open close round the camera.

const SHD_FAR: Shader = preload("res://bubble_city/world/far_ground.gdshader")
## Remade when the camera is this far from the mesh's middle, metres.
const FLT_MOVE: float = 400.0
## Grid spacing (metres) out to each distance from the middle.
const ARR_STEPS: Array[Vector2] = [Vector2(100.0, 3000.0), Vector2(200.0, 6000.0), Vector2(400.0, 1.0e9)]

## Near the built ring, ground this close to a mountain lake is held below its water, metres.
const FLT_LAKE_CLEAR: float = 250.0

var objLayout: CityLayout
var objOrigin: CityOrigin
var nodCamera: Node3D
var nodStreamer: CityStreamer
var nodMesh: MeshInstance3D = MeshInstance3D.new()
var matFar: ShaderMaterial = ShaderMaterial.new()
var fltHalf: float = 6000.0
## The world x, z of the shown mesh's middle, and of the one being made.
var vc2Centre: Vector2 = Vector2.INF
var vc2Next: Vector2 = Vector2.ZERO
var intTask: int = -1
var arrResult: Array = []


func setup(objLayoutIn: CityLayout, objOriginIn: CityOrigin, nodCameraIn: Node3D, nodStreamerIn: CityStreamer) -> void:
	objLayout = objLayoutIn
	objOrigin = objOriginIn
	nodCamera = nodCameraIn
	nodStreamer = nodStreamerIn
	fltHalf = ViewOptions.view_distance()
	matFar.shader = SHD_FAR
	nodMesh.material_override = matFar
	nodMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodMesh)


func _process(_fltDelta: float) -> void:
	if nodCamera == null:
		return
	var vc3At: Vector3 = nodCamera.global_position
	var vc2At: Vector2 = Vector2(objOrigin.world_x(vc3At.x), objOrigin.world_z(vc3At.z))
	if intTask >= 0 and WorkerThreadPool.is_task_completed(intTask):
		_finish()
	# The first one waits for the cells round the camera, which want the worker threads.
	if vc2Centre == Vector2.INF and intTask < 0 and not nodStreamer.first_ring_ready():
		return
	if intTask < 0 and (vc2Centre == Vector2.INF or vc2At.distance_to(vc2Centre) > FLT_MOVE):
		vc2Next = vc2At.snappedf(FLT_MOVE)
		intTask = WorkerThreadPool.add_task(_build.bind(vc2Next, nodStreamer.fltRing), false, "Far ground")
	if vc2Centre != Vector2.INF:
		nodMesh.position = Vector3(vc2Centre.x - float(objOrigin.intOriginX), 0.0, vc2Centre.y - float(objOrigin.intOriginZ))
	matFar.set_shader_parameter("ring_radius", nodStreamer.fltRing)


func _exit_tree() -> void:
	if intTask >= 0:
		WorkerThreadPool.wait_for_task_completion(intTask)
		intTask = -1


func _finish() -> void:
	WorkerThreadPool.wait_for_task_completion(intTask)
	intTask = -1
	var mshOut: ArrayMesh = ArrayMesh.new()
	mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrResult)
	nodMesh.mesh = mshOut
	vc2Centre = vc2Next
	arrResult = []


## The grid lines' offsets from the middle, fine near it and coarser further out.
func _offsets() -> PackedFloat32Array:
	var pckOut: PackedFloat32Array = PackedFloat32Array([0.0])
	var fltAt: float = 0.0
	while fltAt < fltHalf:
		for vc2Step: Vector2 in ARR_STEPS:
			if fltAt < vc2Step.y:
				fltAt += vc2Step.x
				break
		pckOut.append(fltAt)
		pckOut.insert(0, -fltAt)
	return pckOut


## Worker thread: the mesh's arrays for a middle at world vc2Mid.
func _build(vc2Mid: Vector2, fltRing: float) -> void:
	var pckOffsets: PackedFloat32Array = _offsets()
	var intSide: int = pckOffsets.size()
	var pckVerts: PackedVector3Array = PackedVector3Array()
	var pckColours: PackedColorArray = PackedColorArray()
	pckVerts.resize(intSide * intSide)
	pckColours.resize(intSide * intSide)
	var objRegion: CityRegion = objLayout.objRegion
	var objTerrain: CityTerrainSettings = CityGen.objTerrain
	for intJ: int in range(intSide):
		for intI: int in range(intSide):
			var fltX: float = vc2Mid.x + pckOffsets[intI]
			var fltZ: float = vc2Mid.y + pckOffsets[intJ]
			var vc4S: Vector4 = objRegion.sample_packed(fltX, fltZ)
			var fltY: float = objRegion.resPreset.fltWaterLevel
			var colAt: Color = CityBlockout.COL_BANDS[CityRegion.Band.WATER]
			if vc4S.x < 0.5:
				# The city's own heights near the ring, where the two meet.
				var bolNear: bool = Vector2(pckOffsets[intI], pckOffsets[intJ]).length() < fltRing + 800.0
				if bolNear:
					fltY = CityGen.ground_height(fltX, fltZ)
				else:
					fltY = objTerrain.far_height(fltX, fltZ)
				var intBand: int = int(vc4S.y)
				colAt = CityBlockout.COL_BANDS[clampi(intBand, 0, CityBlockout.COL_BANDS.size() - 1)]
				var objLake: CityMountainLakes.Lake = objTerrain.objLakes.lake_near(objTerrain, fltX, fltZ)
				if objLake != null:
					if objLake.is_wet(fltX, fltZ):
						fltY = objLake.fltLevel
						colAt = CityBlockout.COL_BANDS[CityRegion.Band.WATER]
					elif bolNear and objLake.is_wet(fltX, fltZ, FLT_LAKE_CLEAR):
						# A steep bank's coarse triangles would cut through the water of the built
						# cells above, so they are kept down here.
						fltY = minf(fltY, objLake.fltLevel)
			pckVerts[intJ * intSide + intI] = Vector3(pckOffsets[intI], fltY, pckOffsets[intJ])
			pckColours[intJ * intSide + intI] = colAt
	var pckNormals: PackedVector3Array = PackedVector3Array()
	pckNormals.resize(intSide * intSide)
	var pckIndices: PackedInt32Array = PackedInt32Array()
	for intJ: int in range(intSide):
		for intI: int in range(intSide):
			var intAt: int = intJ * intSide + intI
			var vc3W: Vector3 = pckVerts[intAt - 1 if intI > 0 else intAt]
			var vc3E: Vector3 = pckVerts[intAt + 1 if intI < intSide - 1 else intAt]
			var vc3N: Vector3 = pckVerts[intAt - intSide if intJ > 0 else intAt]
			var vc3S: Vector3 = pckVerts[intAt + intSide if intJ < intSide - 1 else intAt]
			pckNormals[intAt] = Vector3(-(vc3E.y - vc3W.y) / (vc3E.x - vc3W.x), 1.0, -(vc3S.y - vc3N.y) / (vc3S.z - vc3N.z)).normalized()
			if intI < intSide - 1 and intJ < intSide - 1:
				pckIndices.append_array(PackedInt32Array([intAt, intAt + 1, intAt + intSide + 1, intAt, intAt + intSide + 1, intAt + intSide]))
	var arrOut: Array = []
	arrOut.resize(Mesh.ARRAY_MAX)
	arrOut[Mesh.ARRAY_VERTEX] = pckVerts
	arrOut[Mesh.ARRAY_NORMAL] = pckNormals
	arrOut[Mesh.ARRAY_COLOR] = pckColours
	arrOut[Mesh.ARRAY_INDEX] = pckIndices
	arrResult = arrOut
