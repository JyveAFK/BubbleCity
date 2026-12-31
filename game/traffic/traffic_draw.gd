class_name TrafficDraw
extends Node3D
## Draws CityTraffic's cars, one MultiMesh for each kind (TrafficModels), gives the nearest few real
## headlights, and puts something solid where the ones next to you are, so you can't drive through them.

## At most this many of one kind are drawn.
const INT_MOST: int = 128
## The nearest cars, up to this far away, are solid, metres.
const INT_BODIES: int = 24
const FLT_SOLID: float = 45.0
## In your car or on the bicycle, which are rolling balls, they are solid up to this high or you would
## climb onto them, metres. To the rest they are as high as they look, so a microlight's wing passes over.
const FLT_TALL: float = 4.0
## The physics layer they are on (3): your vehicles run into it (CityPlayer), and nothing else does.
const INT_LAYER: int = 4
## For the car material's lamps: a crushed car, dark all over.
const INT_WRECKED: int = 16
## The web keeps custom data in half precision: nearer to a whole turn than this could count as the next kind of stripes.
const FLT_TURN_MOST: float = 0.99
## Real headlights only this near, metres.
const FLT_LIT: float = 90.0
## Out on the roads whatever the "Road vehicles" option says (TrafficModels.Kind).
const ARR_ALWAYS: Array[int] = [TrafficModels.Kind.POLICE, TrafficModels.Kind.BUS, TrafficModels.Kind.LORRY, TrafficModels.Kind.TRAILER]

var nodTraffic: CityTraffic
var matCar: ShaderMaterial
var matPool: ShaderMaterial
var arrMulti: Array[MultiMesh] = []
var arrCounts: Array[int] = []
var arrLights: Array[SpotLight3D] = []
var arrBodies: Array[AnimatableBody3D] = []
## The car each body stands for.
var arrBodyOf: Array[TrafficCar] = []
var bolShifted: bool = false

var _arrPlaced: Dictionary[TrafficCar, Transform3D] = {}
var _fltPick: float = 0.0
var _arrLit: Array[TrafficCar] = []


func setup(nodTrafficIn: CityTraffic) -> void:
	nodTraffic = nodTrafficIn
	var resSettings: TrafficSettings = nodTraffic.resSettings
	matCar = make_car_material()
	matPool = ShaderMaterial.new()
	matPool.shader = load("res://game/traffic/traffic_pool.gdshader") as Shader
	for intKind: int in range(TrafficModels.count()):
		var mmsKind: MultiMesh = make_copies(null, INT_MOST)
		mmsKind.visible_instance_count = 0
		mmsKind.custom_aabb = AABB(Vector3(-2400.0, -300.0, -2400.0), Vector3(4800.0, 1500.0, 4800.0))
		var nodKind: MultiMeshInstance3D = MultiMeshInstance3D.new()
		nodKind.name = TrafficModels.name_of(intKind).to_pascal_case()
		nodKind.multimesh = mmsKind
		add_child(nodKind)
		CopiesHider.watch(self, nodKind)
		arrMulti.append(mmsKind)
		arrCounts.append(0)
		if TrafficModels.is_wanted(intKind) or intKind in ARR_ALWAYS:
			_make_mesh(intKind)
	for intI: int in range(resSettings.intHeadlights):
		var nodLight: SpotLight3D = SpotLight3D.new()
		nodLight.name = "Headlights%d" % intI
		nodLight.light_color = TrafficModels.COL_HEADLIGHT
		nodLight.light_energy = 5.0
		nodLight.spot_range = 32.0
		nodLight.spot_angle = 34.0
		nodLight.shadow_enabled = false
		nodLight.light_volumetric_fog_energy = 0.0
		nodLight.visible = false
		add_child(nodLight)
		arrLights.append(nodLight)
	for intI: int in range(INT_BODIES):
		var nodBody: AnimatableBody3D = AnimatableBody3D.new()
		nodBody.name = "Solid%d" % intI
		nodBody.collision_layer = INT_LAYER
		nodBody.collision_mask = 0
		nodBody.sync_to_physics = false
		nodBody.physics_material_override = PhysicsMaterial.new()
		nodBody.physics_material_override.friction = 0.0
		var nodShape: CollisionShape3D = CollisionShape3D.new()
		nodShape.name = "Shape"
		nodShape.shape = BoxShape3D.new()
		nodShape.disabled = true
		nodBody.add_child(nodShape)
		add_child(nodBody)
		arrBodies.append(nodBody)
		arrBodyOf.append(null)
	nodTraffic.nodOrigin.origin_shifted.connect(func(_vc3Offset: Vector3) -> void: bolShifted = true)


## The model for a kind. The ones the "Road vehicles" option leaves out wait until one is about after all.
func _make_mesh(intKind: int) -> void:
	var arrSlots: Array[Mesh] = nodTraffic.resSettings.arrMeshes
	arrMulti[intKind].mesh = OwnModels.traffic(intKind, matCar, matPool, arrSlots[intKind] if intKind < arrSlots.size() else null,
		nodTraffic.nodStreamer.objLayout.resSettings.bolDriveOnLeft)


## Every paint, by TrafficCar.intPaint.
static func paints() -> PackedColorArray:
	var arrPaints: Array[Color] = TrafficModels.ARR_PAINT + TrafficModels.ARR_LOUD + TrafficModels.ARR_STRIPED
	arrPaints.resize(16)
	return PackedColorArray(arrPaints)


## What paints the cars and works their lights.
static func make_car_material() -> ShaderMaterial:
	var matOut: ShaderMaterial = ShaderMaterial.new()
	matOut.shader = load("res://game/traffic/traffic.gdshader") as Shader
	matOut.set_shader_parameter("paints", paints())
	matOut.set_shader_parameter("stripes", PackedColorArray(CarStripes.ARR_COLOURS))
	return matOut


## Room for this many copies of a vehicle, for the car material's custom data. Each copy is white: without a colour of its own, Godot
## 4.8's web renderer makes it black, and with it the lamps and windows (fixed in later versions).
static func make_copies(mshOf: Mesh, intCount: int) -> MultiMesh:
	var mmsOut: MultiMesh = MultiMesh.new()
	mmsOut.transform_format = MultiMesh.TRANSFORM_3D
	mmsOut.use_colors = true
	mmsOut.use_custom_data = true
	mmsOut.mesh = mshOf
	mmsOut.instance_count = intCount
	for intI: int in range(intCount):
		mmsOut.set_instance_color(intI, Color.WHITE)
	return mmsOut


## Draws a car this frame, moving sideways at fltSideways, and its trailer.
func show_car(objCar: TrafficCar, fltSideways: float) -> void:
	_show(objCar, fltSideways, _lamps(objCar))
	if objCar.objTrailer != null:
		_show(objCar.objTrailer, 0.0, _lamps(objCar))


## Which of its lamps are lit, as traffic.gdshader has them.
func _lamps(objCar: TrafficCar) -> int:
	if objCar.bolWreck:
		return INT_WRECKED
	var intLamps: int = 1 if objCar.fltAccel < -0.8 or objCar.fltSpeed < 0.2 else 0
	var intSide: int = 0
	if objCar.fltHurt > 0.0:
		intLamps += 6
	elif objCar.bolStopping:
		# Into a stop, and out again just before it leaves.
		intSide = int(signf(objCar.objPath.pckLanes[-1])) * (-1 if objCar.fltAtStop > 0.0 and objCar.fltAtStop < 2.5 else 1)
	elif objCar.bolTurning or objCar.objPath.fltLeave - objCar.fltS < 45.0:
		intSide = objCar.intTurns
	if intSide != 0:
		intLamps += 2 if intSide < 0 else 4
	if objCar.objChased != null:
		intLamps += 8
	return intLamps


func _show(objCar: TrafficCar, fltSideways: float, intLamps: int) -> void:
	var intAt: int = arrCounts[objCar.intKind]
	if intAt >= INT_MOST:
		return
	var trnAt: Transform3D = objCar.placed(fltSideways)
	_arrPlaced[objCar] = trnAt
	if objCar.bolWreck:
		trnAt.basis = trnAt.basis.scaled_local(StreetThings.VC3_CRUSHED)
	var mmsKind: MultiMesh = arrMulti[objCar.intKind]
	if mmsKind.mesh == null:
		_make_mesh(objCar.intKind)
	mmsKind.set_instance_transform(intAt, trnAt)
	mmsKind.set_instance_custom_data(intAt, Color(float(objCar.intPaint), float(intLamps), objCar.fltShown, float(objCar.intStripes) + minf(objCar.fltWheelTurn, FLT_TURN_MOST)))
	arrCounts[objCar.intKind] = intAt + 1


## After the last car of a frame.
func finish(fltDelta: float) -> void:
	position = Vector3(nodTraffic.nodOrigin.scene_x(nodTraffic.objGraph.fltBaseX), 0.0, nodTraffic.nodOrigin.scene_z(nodTraffic.objGraph.fltBaseZ))
	for intKind: int in range(arrMulti.size()):
		arrMulti[intKind].visible_instance_count = arrCounts[intKind]
		arrCounts[intKind] = 0
	_fltPick -= fltDelta
	if _fltPick <= 0.0:
		_fltPick = 0.25
		_pick()
	for intI: int in range(arrLights.size()):
		var objCar: TrafficCar = _arrLit[intI] if intI < _arrLit.size() else null
		arrLights[intI].visible = objCar != null and _arrPlaced.has(objCar) and not objCar.bolWreck
		if arrLights[intI].visible:
			arrLights[intI].transform = _arrPlaced[objCar] * Transform3D(Basis.from_euler(Vector3(-0.09, 0.0, 0.0)), Vector3(0.0, 0.8, -objCar.fltHalf - 0.05))
			arrLights[intI].light_energy = 5.0 * objCar.fltShown
	_arrPlaced.clear()


## Chooses who gets the real headlights and the solid bodies: the nearest.
func _pick() -> void:
	var vc2Camera: Vector2 = nodTraffic.camera_at()
	var arrNear: Array[TrafficCar] = []
	for objCar: TrafficCar in nodTraffic.arrCars:
		if objCar.vc2At.distance_to(vc2Camera) < FLT_LIT and not objCar.bolLeaving and not objCar.bolWreck:
			arrNear.append(objCar)
	arrNear.sort_custom(func(objA: TrafficCar, objB: TrafficCar) -> bool:
		return objA.vc2At.distance_squared_to(vc2Camera) < objB.vc2At.distance_squared_to(vc2Camera))
	_arrLit = arrNear.slice(0, arrLights.size())
	for objCar: TrafficCar in nodTraffic.arrCars:
		if objCar.objTrailer != null and not objCar.bolLeaving:
			arrNear.append(objCar.objTrailer)
	var arrSolid: Array[TrafficCar] = []
	if nodTraffic.bolYouThere:
		for objCar: TrafficCar in arrNear:
			if arrSolid.size() < INT_BODIES and objCar.vc2At.distance_to(nodTraffic.objYou.vc2At) < FLT_SOLID + objCar.fltHalf:
				arrSolid.append(objCar)
	for intI: int in range(INT_BODIES):
		if arrBodyOf[intI] != null and not arrSolid.has(arrBodyOf[intI]):
			arrBodyOf[intI] = null
			_shape(intI).disabled = true
	for objCar: TrafficCar in arrSolid:
		if arrBodyOf.has(objCar):
			continue
		var intFree: int = arrBodyOf.find(null)
		if intFree < 0:
			break
		arrBodyOf[intFree] = objCar
		var vc3Size: Vector3 = TrafficModels.size_of(objCar.intKind)
		(_shape(intFree).shape as BoxShape3D).size = vc3Size
		_shape(intFree).disabled = true # Until it has been put in its place.


## How high a car is solid, over the road, metres.
func solid_height(objCar: TrafficCar) -> float:
	return FLT_TALL if nodTraffic.nodPlayer.is_on_ball() else TrafficModels.size_of(objCar.intKind).y


func _shape(intBody: int) -> CollisionShape3D:
	return arrBodies[intBody].get_child(0) as CollisionShape3D


func _physics_process(_fltDelta: float) -> void:
	for intI: int in range(arrBodies.size()):
		var objCar: TrafficCar = arrBodyOf[intI]
		if objCar == null:
			continue
		if objCar.bolGone or objCar.bolLeaving or objCar.bolWreck:
			arrBodyOf[intI] = null
			_shape(intI).disabled = true
			continue
		arrBodies[intI].transform = objCar.placed(0.0)
		var resBox: BoxShape3D = _shape(intI).shape as BoxShape3D
		var fltTall: float = solid_height(objCar) - 0.12
		if not is_equal_approx(resBox.size.y, fltTall) or _shape(intI).position.y == 0.0:
			resBox.size.y = fltTall
			_shape(intI).position = Vector3(0.0, fltTall * 0.5 + 0.12, 0.0)
		# A body moved across the map in one step would hit like a train: not solid for that one.
		_shape(intI).disabled = bolShifted or not nodTraffic.bolYouThere or arrBodies[intI].get_meta("of", 0) != objCar.get_instance_id()
		arrBodies[intI].set_meta("of", objCar.get_instance_id())
	bolShifted = false
