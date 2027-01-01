class_name CityRain
extends MeshInstance3D
## The rain round the camera, as hard as CityWeather says: one mesh of streaks that rain.gdshader
## moves, with none under cover (bridges, decks, arches, gate towers) or underground.
##
## What is under cover comes from the city's collision: a ray straight down for each square metre
## round the camera finds the highest thing there. The heights are a small map that wraps round as
## the camera moves, so only new ground needs rays, a few dozen a physics frame at most. The road's shader
## reads the same map, so ripples stop under a bridge too.

const SHD_RAIN: Shader = preload("res://bubble_city/world/rain.gdshader")
## The map's side and the rain's box, metres (CityOrigin.INT_STEP is a whole multiple of it, and
## rain.gdshader and road.gdshader have the same number).
const INT_SIDE: int = 40
const FLT_BOX_HEIGHT: float = 24.0
const INT_DROPS: int = 14000
## How far over and under the camera the rays look, metres.
const FLT_RAY_UP: float = 500.0
const FLT_RAY_DOWN: float = 60.0
const FLT_NO_COVER: float = -100000.0
## Rays a physics frame: for new ground, and for looking again at ground already mapped (cells and
## their collision come later than the camera).
const INT_NEW_RAYS: int = 80
const INT_AGAIN_RAYS: int = 12
## The four groups' speeds, as shares of the rain's.
const ARR_SPEEDS: Array[float] = [0.84, 0.95, 1.05, 1.18]
## Drizzle and downpour: falling speed (m/s), a streak's length (seconds of fall) and width (m), and
## how solid it looks.
const FLT_FALL: Vector2 = Vector2(5.0, 9.5)
const FLT_EXPOSURE: Vector2 = Vector2(0.035, 0.05)
const FLT_WIDTH: Vector2 = Vector2(0.006, 0.011)
const FLT_SOLID: Vector2 = Vector2(0.4, 0.55)
## Which way and how hard the wind blows, m/s.
const VC2_WIND: Vector2 = Vector2(0.9, 0.5)
## How many of the drops fall, by ViewOptions.Detail.
const ARR_DETAIL: Array[float] = [0.45, 0.75, 1.0]

var nodCamera: Camera3D
var nodOrigin: CityOrigin
var nodWeather: CityWeather
## The light picture (QualitySettings) has fewer streaks.
var fltShare: float = ViewOptions.light().fltRain if ViewOptions.is_light() else 1.0
var matRain: ShaderMaterial
## The wind now: VC2_WIND, and more in high winds (NewsWind).
var vc2Wind: Vector2 = VC2_WIND
var arrFallen: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
## The camera's world position last frame, to know its speed whatever the floating origin does.
var fltLastX: float = 0.0
var fltLastY: float = 0.0
var fltLastZ: float = 0.0
var vc3Speed: Vector3 = Vector3.ZERO
## The cover map: heights by (z, x), each wrapped to INT_SIDE.
var pckHeights: PackedFloat32Array = PackedFloat32Array()
var imgCover: Image
var texCover: ImageTexture
## The square metre the map is centred on (scene x, z), and the ones still to look at.
var vc2iCentre: Vector2i = Vector2i(2147483647, 0)
var arrQueue: Array[Vector2i] = []
var intAgain: int = 0
var qryRay: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()


func setup(nodNewCamera: Camera3D, nodNewOrigin: CityOrigin, nodNewWeather: CityWeather) -> void:
	nodCamera = nodNewCamera
	nodOrigin = nodNewOrigin
	nodWeather = nodNewWeather
	pckHeights.resize(INT_SIDE * INT_SIDE)
	pckHeights.fill(FLT_NO_COVER)
	imgCover = Image.create_from_data(INT_SIDE, INT_SIDE, false, Image.FORMAT_RF, pckHeights.to_byte_array())
	texCover = ImageTexture.create_from_image(imgCover)
	CityChunk.set_rain_cover(texCover)
	qryRay.hit_from_inside = false
	matRain = ShaderMaterial.new()
	matRain.shader = SHD_RAIN
	matRain.set_shader_parameter("cover_map", texCover)
	mesh = _make_mesh()
	material_override = matRain
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	# The shader puts the drops round the camera, so the mesh is never out of view.
	extra_cull_margin = 16384.0
	_remember_camera()
	nodOrigin.origin_shifted.connect(_on_origin_shifted)


## The rain's colour, from the look of the night (CityNight's values): a little lighter than the air.
func set_look(dicTime: Dictionary) -> void:
	if matRain == null:
		return
	var colAir: Color = (dicTime["ambient"] as Color) * (0.55 + 0.75 * float(dicTime["ambient_energy"]))
	colAir = colAir.lerp(dicTime["fog"] as Color, 0.25)
	matRain.set_shader_parameter("tint", Color(minf(colAir.r + 0.2, 1.0), minf(colAir.g + 0.21, 1.0), minf(colAir.b + 0.22, 1.0), 1.0))


## How much of what is right over vc3At (scene) keeps the rain off, 0 to 1. Only known while it rains.
func covered(vc3At: Vector3) -> float:
	var intCovered: int = 0
	for vc2iOff: Vector2i in [Vector2i.ZERO, Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
		var intX: int = posmod(floori(vc3At.x) + vc2iOff.x, INT_SIDE)
		var intZ: int = posmod(floori(vc3At.z) + vc2iOff.y, INT_SIDE)
		if pckHeights[intZ * INT_SIDE + intX] > vc3At.y + 0.5:
			intCovered += 1
	return float(intCovered) / 5.0


func _process(fltDelta: float) -> void:
	if nodCamera == null or fltDelta <= 0.0:
		return
	var fltRain: float = nodWeather.rain()
	visible = fltRain > 0.002
	var fltX: float = nodOrigin.world_x(nodCamera.global_position.x)
	var fltZ: float = nodOrigin.world_z(nodCamera.global_position.z)
	var vc3Now: Vector3 = Vector3(fltX - fltLastX, nodCamera.global_position.y - fltLastY, fltZ - fltLastZ) / fltDelta
	_remember_camera()
	# A teleport is not a speed.
	if vc3Now.length() > 1500.0:
		vc3Now = Vector3.ZERO
	vc3Speed = vc3Speed.lerp(vc3Now, 1.0 - exp(-fltDelta * 10.0))
	if not visible:
		return
	var pckFallen: PackedVector3Array = PackedVector3Array()
	var pckSpeed: PackedVector3Array = PackedVector3Array()
	for intI: int in range(ARR_SPEEDS.size()):
		var vc3Fall: Vector3 = Vector3(vc2Wind.x, -lerpf(FLT_FALL.x, FLT_FALL.y, fltRain) * ARR_SPEEDS[intI], vc2Wind.y)
		arrFallen[intI] = (arrFallen[intI] + vc3Fall * fltDelta).posmodv(Vector3(INT_SIDE, FLT_BOX_HEIGHT, INT_SIDE))
		pckFallen.append(arrFallen[intI])
		pckSpeed.append(vc3Fall)
	matRain.set_shader_parameter("fallen", pckFallen)
	matRain.set_shader_parameter("speed", pckSpeed)
	matRain.set_shader_parameter("camera_velocity", vc3Speed)
	matRain.set_shader_parameter("amount", fltRain * fltShare * ARR_DETAIL[clampi(ViewOptions.intDetail, 0, ARR_DETAIL.size() - 1)])
	matRain.set_shader_parameter("exposure", lerpf(FLT_EXPOSURE.x, FLT_EXPOSURE.y, fltRain))
	matRain.set_shader_parameter("width", lerpf(FLT_WIDTH.x, FLT_WIDTH.y, fltRain))
	matRain.set_shader_parameter("solid", lerpf(FLT_SOLID.x, FLT_SOLID.y, fltRain))


func _remember_camera() -> void:
	fltLastX = nodOrigin.world_x(nodCamera.global_position.x)
	fltLastY = nodCamera.global_position.y
	fltLastZ = nodOrigin.world_z(nodCamera.global_position.z)


func _on_origin_shifted(vc3Offset: Vector3) -> void:
	# The map wraps every INT_SIDE metres, so a shift only renames its squares (a teleport is caught
	# by the camera having moved).
	var vc2iBy: Vector2i = Vector2i(roundi(vc3Offset.x), roundi(vc3Offset.z))
	vc2iCentre -= vc2iBy
	for intI: int in range(arrQueue.size()):
		arrQueue[intI] -= vc2iBy


func _physics_process(_fltDelta: float) -> void:
	if nodCamera == null or not visible:
		return
	var vc3At: Vector3 = nodCamera.global_position
	_move_map(Vector2i(floori(vc3At.x), floori(vc3At.z)))
	var spcWorld: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var intRays: int = mini(arrQueue.size(), INT_NEW_RAYS)
	for intI: int in range(intRays):
		_look(spcWorld, arrQueue.pop_back(), vc3At.y)
	for intI: int in range(INT_AGAIN_RAYS):
		# Steps that go all over the map before coming back, so what changes fills in evenly.
		intAgain = (intAgain + 987) % (INT_SIDE * INT_SIDE)
		@warning_ignore("integer_division")
		_look(spcWorld, vc2iCentre + Vector2i(intAgain % INT_SIDE - INT_SIDE / 2, intAgain / INT_SIDE - INT_SIDE / 2), vc3At.y)
	imgCover.set_data(INT_SIDE, INT_SIDE, false, Image.FORMAT_RF, pckHeights.to_byte_array())
	texCover.update(imgCover)


## Centres the map on vc2iNew, and queues the squares that brings in.
func _move_map(vc2iNew: Vector2i) -> void:
	if vc2iNew == vc2iCentre:
		return
	@warning_ignore("integer_division")
	var intHalf: int = INT_SIDE / 2
	# As floats: the first centre is as far away as an int goes.
	var bolAll: bool = Vector2(vc2iNew).distance_to(Vector2(vc2iCentre)) >= float(intHalf) or arrQueue.size() > INT_SIDE * INT_SIDE
	var rctOld: Rect2i = Rect2i(vc2iCentre - Vector2i(intHalf, intHalf), Vector2i(INT_SIDE, INT_SIDE)) if not bolAll else Rect2i()
	vc2iCentre = vc2iNew
	if bolAll:
		arrQueue.clear()
	for intX: int in range(vc2iNew.x - intHalf, vc2iNew.x + intHalf):
		var bolNewColumn: bool = bolAll or intX < rctOld.position.x or intX >= rctOld.end.x
		if bolNewColumn:
			for intZ: int in range(vc2iNew.y - intHalf, vc2iNew.y + intHalf):
				arrQueue.append(Vector2i(intX, intZ))
			continue
		for intZ: int in range(rctOld.end.y, vc2iNew.y + intHalf):
			arrQueue.append(Vector2i(intX, intZ))
		for intZ: int in range(vc2iNew.y - intHalf, rctOld.position.y):
			arrQueue.append(Vector2i(intX, intZ))


## Finds the highest thing over one square metre.
func _look(spcWorld: PhysicsDirectSpaceState3D, vc2iAt: Vector2i, fltY: float) -> void:
	@warning_ignore("integer_division")
	var intHalf: int = INT_SIDE / 2
	if absi(vc2iAt.x - vc2iCentre.x) > intHalf or absi(vc2iAt.y - vc2iCentre.y) > intHalf:
		return # The camera has left it behind.
	qryRay.from = Vector3(float(vc2iAt.x) + 0.5, fltY + FLT_RAY_UP, float(vc2iAt.y) + 0.5)
	qryRay.to = Vector3(qryRay.from.x, fltY - FLT_RAY_DOWN, qryRay.from.z)
	var dicHit: Dictionary = spcWorld.intersect_ray(qryRay)
	pckHeights[posmod(vc2iAt.y, INT_SIDE) * INT_SIDE + posmod(vc2iAt.x, INT_SIDE)] = FLT_NO_COVER if dicHit.is_empty() else (dicHit["position"] as Vector3).y


## Every drop as a thin quad (see rain.gdshader for what the vertices hold).
static func _make_mesh() -> ArrayMesh:
	var objRandom: RandomNumberGenerator = RandomNumberGenerator.new()
	objRandom.seed = 1
	var pckVerts: PackedVector3Array = PackedVector3Array()
	var pckUvs: PackedVector2Array = PackedVector2Array()
	var pckUv2s: PackedVector2Array = PackedVector2Array()
	var pckIndices: PackedInt32Array = PackedInt32Array()
	for intI: int in range(INT_DROPS):
		var vc3At: Vector3 = Vector3(objRandom.randf(), objRandom.randf(), objRandom.randf())
		var vc2Drop: Vector2 = Vector2((float(intI) + 0.5) / float(INT_DROPS), float(intI % ARR_SPEEDS.size()))
		for vc2Corner: Vector2 in [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)]:
			pckVerts.append(vc3At)
			pckUvs.append(vc2Corner)
			pckUv2s.append(vc2Drop)
		for intCorner: int in [0, 1, 2, 0, 2, 3]:
			pckIndices.append(intI * 4 + intCorner)
	var arrArrays: Array = []
	arrArrays.resize(Mesh.ARRAY_MAX)
	arrArrays[Mesh.ARRAY_VERTEX] = pckVerts
	arrArrays[Mesh.ARRAY_TEX_UV] = pckUvs
	arrArrays[Mesh.ARRAY_TEX_UV2] = pckUv2s
	arrArrays[Mesh.ARRAY_INDEX] = pckIndices
	var mshOut: ArrayMesh = ArrayMesh.new()
	mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrArrays)
	return mshOut
