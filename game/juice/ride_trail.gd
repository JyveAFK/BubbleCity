class_name RideTrail
extends Node3D
## What you leave behind you: steam off the pizzas you carry, the water your wheels throw up, and
## the dust out in the desert.
##
## The steam says how good the pizzas still are without the numbers, and not by its colour: a hot one has a tall,
## thick plume, a cooling one a low, thin wisp, and a cold one none. With more than one it is the average.

## Where the steam comes from in each vehicle's own frame, by CityPlayer.Mode, if its model has no part
## named "Delivery" (the pizza box): that part's top is used otherwise. The first ten; the rest are in PlayerVehicles.
const ARR_BOX: Array[Vector3] = [Vector3(0.0, 1.5, 0.3), Vector3(0.0, 1.15, 0.62), Vector3(0.0, 0.7, 0.85), Vector3(0.0, 1.7, 0.3), Vector3(0.0, 0.72, 1.18),
	Vector3(0.0, 0.85, 0.55), Vector3(0.0, 1.55, 0.7), Vector3(0.0, 1.35, 0.6), Vector3(0.0, 2.4, 0.6), Vector3(0.0, 2.7, 0.6)]
## The wheels that throw water, on the ground, by CityPlayer.Mode.
const DIC_WHEELS: Dictionary[int, Array] = {
	CityPlayer.Mode.BICYCLE: [Vector3(0.0, 0.08, 0.7)],
	CityPlayer.Mode.CAR: [Vector3(-0.84, 0.1, 1.65), Vector3(0.84, 0.1, 1.65)],
	CityPlayer.Mode.COUPE: [Vector3(-0.84, 0.1, 1.65), Vector3(0.84, 0.1, 1.65)],
	CityPlayer.Mode.WEDGE: [Vector3(-0.9, 0.1, 1.7), Vector3(0.9, 0.1, 1.7)],
	CityPlayer.Mode.BIG_VAN: [Vector3(-0.92, 0.1, 1.95), Vector3(0.92, 0.1, 1.95)],
	CityPlayer.Mode.OFF_ROADER: [Vector3(-0.86, 0.1, 1.8), Vector3(0.86, 0.1, 1.8)],
}
## Below the ground by this much there is no rain on the road, metres.
const FLT_UNDER: float = 2.0
## How far the wind of going fast bends the steam, metres a second squared for each metre a second.
const FLT_WIND: float = 0.32

var resSettings: JuiceSettings
var nodPlayer: CityPlayer
var nodDelivery: CityDelivery
var nodWeather: CityWeather
var nodRain: CityRain
var nodOrigin: CityOrigin
var nodSteam: GPUParticles3D
var arrSpray: Array[GPUParticles3D] = []
var arrDust: Array[GPUParticles3D] = []
## Whether you are on the desert's sand, and seconds until it looks again.
var bolSand: bool = false
var fltLook: float = 0.0
## By CityPlayer.Mode: the model's pizza box, or null; looked up once.
var dicBoxes: Dictionary[int, Node3D] = {}


func setup(resNewSettings: JuiceSettings, fltShare: float, nodPlayerIn: CityPlayer, nodDeliveryIn: CityDelivery, nodWeatherIn: CityWeather, nodRainIn: CityRain,
		nodOriginIn: CityOrigin) -> void:
	resSettings = resNewSettings
	nodPlayer = nodPlayerIn
	nodDelivery = nodDeliveryIn
	nodWeather = nodWeatherIn
	nodRain = nodRainIn
	nodOrigin = nodOriginIn
	nodSteam = JuiceBursts.make_steam(fltShare)
	add_child(nodSteam)
	for intI: int in range(2):
		var nodSpray: GPUParticles3D = JuiceBursts.make_wheel_spray(fltShare)
		nodSpray.name = "WheelSpray%d" % (intI + 1)
		add_child(nodSpray)
		arrSpray.append(nodSpray)
		var nodDust: GPUParticles3D = JuiceBursts.make_dust(fltShare)
		nodDust.name = "WheelDust%d" % (intI + 1)
		add_child(nodDust)
		arrDust.append(nodDust)
	nodOrigin.origin_shifted.connect(_on_origin_shifted)


## How hot what you carry is, 0 to 1; 0 with nothing.
func heat() -> float:
	var fltAll: float = 0.0
	var intCount: int = 0
	for objOrder: DeliveryOrder in nodDelivery.arrOrders:
		if objOrder != null and objOrder.resItem.bolCools:
			fltAll += objOrder.fltQuality
			intCount += 1
	return resSettings.steam_share(fltAll / float(intCount)) if intCount > 0 else 0.0


func _process(fltDelta: float) -> void:
	if nodPlayer == null or nodPlayer.nodWalker == null:
		return
	var bolThere: bool = nodPlayer.bolPlaying and not nodPlayer.bolRiding and not nodPlayer.bolWaiting
	_steam(bolThere)
	_spray(bolThere and nodPlayer.is_driving())
	fltLook -= fltDelta
	if fltLook <= 0.0:
		fltLook = 0.25
		bolSand = bolThere and nodPlayer.is_driving() and _is_on_sand()
	_dust(bolSand and bolThere and nodPlayer.is_driving())


func _steam(bolThere: bool) -> void:
	var fltHeat: float = heat() if bolThere and not (nodPlayer.intMode == CityPlayer.Mode.FOOT and nodPlayer.in_water()) else 0.0
	nodSteam.emitting = fltHeat > 0.0
	if fltHeat <= 0.0:
		return
	var trnBody: Transform3D = nodPlayer.body().get_global_transform_interpolated().orthonormalized()
	nodSteam.global_position = _box_top(trnBody)
	nodSteam.amount_ratio = lerpf(0.2, 1.0, fltHeat)
	var matFlow: ParticleProcessMaterial = nodSteam.process_material as ParticleProcessMaterial
	matFlow.scale_min = lerpf(0.3, 0.9, fltHeat)
	matFlow.scale_max = lerpf(0.45, 1.4, fltHeat)
	matFlow.initial_velocity_min = lerpf(0.05, 1.0, fltHeat * fltHeat)
	matFlow.initial_velocity_max = lerpf(0.15, 1.7, fltHeat * fltHeat)
	# It rides along with the box and is only bent back by the wind, so it is still seen at speed.
	matFlow.gravity = (-nodPlayer.velocity() * FLT_WIND).limit_length(7.0)


func _box_top(trnBody: Transform3D) -> Vector3:
	var intMode: int = nodPlayer.intMode
	if not dicBoxes.has(intMode):
		dicBoxes[intMode] = nodPlayer.arrModels[intMode].find_child("Delivery", true, false) as Node3D
	var nodPart: Node3D = dicBoxes[intMode]
	if nodPart == null or not is_instance_valid(nodPart):
		return trnBody * (PlayerVehicles.box_at(intMode) if PlayerVehicles.has(intMode) else ARR_BOX[intMode])
	var nodBox: MeshInstance3D = nodPart as MeshInstance3D
	if nodBox == null: # An empty in a model of your own.
		return nodPart.get_global_transform_interpolated().origin
	var aabbBox: AABB = nodBox.get_aabb()
	return nodBox.get_global_transform_interpolated() * (aabbBox.get_center() + Vector3.UP * aabbBox.size.y * 0.5)


## Where a vehicle's back wheels touch the ground, in its own frame (none: it has no wheels).
static func back_wheels(intMode: int) -> Array:
	return PlayerVehicles.back_wheels(intMode) if PlayerVehicles.has(intMode) else DIC_WHEELS.get(intMode, [])


func _spray(bolDriving: bool) -> void:
	var arrWheels: Array = back_wheels(nodPlayer.intMode) if bolDriving else []
	var fltSpeed: float = nodPlayer.velocity().length() if bolDriving else 0.0
	var fltMuch: float = clampf(inverse_lerp(resSettings.fltSprayFrom, resSettings.fltSprayFull, fltSpeed), 0.0, 1.0) * wetness()
	if arrWheels.is_empty() or fltMuch <= 0.01 or not nodPlayer._grounded(nodPlayer.intMode) or _is_dry_here():
		arrWheels = []
	var trnBody: Transform3D = nodPlayer.body().get_global_transform_interpolated().orthonormalized()
	for intI: int in range(arrSpray.size()):
		var bolOn: bool = intI < arrWheels.size()
		arrSpray[intI].emitting = bolOn
		if bolOn:
			arrSpray[intI].global_transform = trnBody.translated_local(arrWheels[intI])
			arrSpray[intI].amount_ratio = clampf(fltMuch, 0.05, 1.0)


## On the desert's own ground: not up on a highway.
func _is_on_sand() -> bool:
	var vc3At: Vector3 = nodPlayer.body().global_position
	var fltX: float = nodOrigin.world_x(vc3At.x)
	var fltZ: float = nodOrigin.world_z(vc3At.z)
	return CityGen.terrain_at(fltX, fltZ) == CityTerrainType.Type.DESERT and absf(vc3At.y - CityGen.ground_height(fltX, fltZ)) < FLT_UNDER


func _dust(bolDriving: bool) -> void:
	var fltSpeed: float = nodPlayer.velocity().length() if bolDriving else 0.0
	# Rain lays the dust.
	var fltMuch: float = clampf(inverse_lerp(resSettings.fltDustFrom, resSettings.fltDustFull, fltSpeed), 0.0, 1.0) * (1.0 - nodWeather.wet() * 0.9)
	var arrWheels: Array = back_wheels(nodPlayer.intMode) if fltMuch > 0.01 and nodPlayer._grounded(nodPlayer.intMode) else []
	for intI: int in range(arrDust.size()):
		var bolOn: bool = intI < arrWheels.size()
		arrDust[intI].emitting = bolOn
		if bolOn:
			arrDust[intI].global_transform = nodPlayer.body().get_global_transform_interpolated().orthonormalized().translated_local(arrWheels[intI])
			arrDust[intI].amount_ratio = clampf(fltMuch, 0.1, 1.0)


## How much water lies on the road, 0 to 1.
func wetness() -> float:
	return lerpf(resSettings.fltSprayDamp, 1.0, maxf(nodWeather.wet(), nodWeather.rain()))


## In the drains and tunnels, or out of the rain under a deck.
func _is_dry_here() -> bool:
	var vc3At: Vector3 = nodPlayer.body().global_position
	return vc3At.y < CityGen.ground_height(nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z)) - FLT_UNDER \
		or (nodRain.visible and nodRain.covered(vc3At) > 0.9)


## The drops already in the air are left where the city was: they go.
func _on_origin_shifted(_vc3Offset: Vector3) -> void:
	for nodSpray: GPUParticles3D in arrSpray + arrDust:
		if nodSpray.emitting:
			nodSpray.restart()
