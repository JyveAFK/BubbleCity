class_name NearMiss
extends Node3D
## A whoosh when you squeeze past one of the other cars at speed. It comes from the car, so you hear which side
## it went by on; a bus or a big truck sounds deeper. Not if you hit it after all.

## Cars further off than this are not looked at, metres, nor those on another level.
const FLT_LOOK: float = 16.0
const FLT_LEVEL: float = 3.0
## Wait this long before the sound, to see whether it is a hit, seconds, and this long before the same car
## can do it again.
const FLT_SURE: float = 0.09
const FLT_AGAIN: float = 3.0
const INT_PLAYERS: int = 3
## Half your width and length, by CityPlayer.Mode, metres (as CityTraffic's shapes).
const ARR_HALF: Array[Vector2] = [Vector2(0.3, 0.3), Vector2(0.45, 0.9), Vector2(0.4, 1.1), Vector2(1.0, 2.1), Vector2(0.6, 1.4), Vector2(1.0, 1.7),
	Vector2(1.0, 2.3), Vector2(1.05, 2.25), Vector2(1.1, 2.75), Vector2(1.05, 2.5)]

signal missed(objCar: TrafficCar)

var resSettings: JuiceSettings
var nodPlayer: CityPlayer
var nodTraffic: CityTraffic
var nodOrigin: CityOrigin
var arrPlayers: Array[AudioStreamPlayer3D] = []
## Seconds until each car can do it again.
var dicDone: Dictionary[TrafficCar, float] = {}
## The one just passed, how fast, and seconds until it is sure to be no hit.
var objPassed: TrafficCar = null
var fltPassed: float = 0.0
var fltSure: float = 0.0


func setup(resNewSettings: JuiceSettings, nodPlayerIn: CityPlayer, nodTrafficIn: CityTraffic, nodOriginIn: CityOrigin) -> void:
	resSettings = resNewSettings
	nodPlayer = nodPlayerIn
	nodTraffic = nodTrafficIn
	nodOrigin = nodOriginIn
	for intI: int in range(INT_PLAYERS):
		var nodSound: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		nodSound.name = "Whoosh%d" % (intI + 1)
		nodSound.stream = resSettings.sndNearMiss
		nodSound.bus = CitySound.STR_BUS
		nodSound.unit_size = 9.0
		nodSound.max_distance = 60.0
		add_child(nodSound)
		arrPlayers.append(nodSound)


## You hit something: whatever was passed was no near miss.
func cancel() -> void:
	objPassed = null


func _process(fltDelta: float) -> void:
	for objCar: TrafficCar in dicDone.keys():
		dicDone[objCar] -= fltDelta
		if dicDone[objCar] <= 0.0:
			dicDone.erase(objCar)
	if objPassed != null:
		fltSure -= fltDelta
		if fltSure <= 0.0:
			_whoosh(objPassed, fltPassed)
			objPassed = null
	if nodTraffic == null or nodTraffic.objGraph == null or not nodPlayer.is_driving() or nodPlayer.is_knocked():
		return
	for objCar: TrafficCar in nodTraffic.arrCars:
		_look_at(objCar)
		if objCar.objTrailer != null:
			_look_at(objCar.objTrailer)


func _look_at(objCar: TrafficCar) -> void:
	var vc2To: Vector2 = nodTraffic.objYou.vc2At - objCar.vc2At
	if vc2To.length_squared() > FLT_LOOK * FLT_LOOK or objCar.bolLeaving:
		return
	var objDriver: TrafficCar = objCar.driver()
	if dicDone.has(objDriver) or objDriver.fltHitWait > 0.0 or absf(nodPlayer.body().global_position.y - objCar.fltHeight) > FLT_LEVEL:
		return
	var vc3Yours: Vector3 = nodPlayer.velocity()
	var fltFast: float = (Vector2(vc3Yours.x, vc3Yours.z) - objCar.vc2Way * objCar.fltSpeed).length()
	if fltFast < resSettings.fltMissSpeed or _gap(objCar, vc2To) > resSettings.fltMissGap:
		return
	dicDone[objDriver] = FLT_AGAIN
	objPassed = objCar
	fltPassed = fltFast
	fltSure = FLT_SURE


## Metres between your outside and the car's.
func _gap(objCar: TrafficCar, vc2To: Vector2) -> float:
	var vc3Size: Vector3 = TrafficModels.size_of(objCar.intKind)
	var vc2Nose: Vector2 = objCar.nose()
	var vc2Side: Vector2 = Vector2(-vc2Nose.y, vc2Nose.x)
	var vc3Z: Vector3 = nodPlayer.body().global_basis.z
	var vc2Yours: Vector2 = Vector2(vc3Z.x, vc3Z.z).normalized()
	var vc2Half: Vector2 = PlayerVehicles.half(nodPlayer.intMode) if PlayerVehicles.has(nodPlayer.intMode) else ARR_HALF[nodPlayer.intMode]
	# How far you reach across the car and along it, the way you are turned.
	var fltTurn: float = absf(vc2Yours.dot(vc2Nose))
	var fltAcross: float = absf(vc2Yours.dot(vc2Side))
	var fltX: float = absf(vc2To.dot(vc2Side)) - vc3Size.x * 0.5 - vc2Half.x * fltTurn - vc2Half.y * fltAcross
	var fltZ: float = absf(vc2To.dot(vc2Nose)) - vc3Size.z * 0.5 - vc2Half.y * fltTurn - vc2Half.x * fltAcross
	return Vector2(maxf(fltX, 0.0), maxf(fltZ, 0.0)).length()


func _whoosh(objCar: TrafficCar, fltFast: float) -> void:
	missed.emit(objCar)
	var nodSound: AudioStreamPlayer3D = arrPlayers[0]
	for nodOther: AudioStreamPlayer3D in arrPlayers:
		if not nodOther.playing:
			nodSound = nodOther
			break
	nodSound.global_position = Vector3(nodOrigin.scene_x(nodTraffic.objGraph.fltBaseX + objCar.vc2At.x), objCar.fltHeight + 1.0,
		nodOrigin.scene_z(nodTraffic.objGraph.fltBaseZ + objCar.vc2At.y))
	nodSound.volume_db = resSettings.fltNearMissDb + clampf(remap(fltFast, resSettings.fltMissSpeed, 40.0, -7.0, 0.0), -7.0, 2.0)
	nodSound.pitch_scale = clampf(fltFast / 24.0, 0.8, 1.35) * (0.7 if objCar.is_long() or objCar.objPuller != null else 1.0) * randf_range(0.95, 1.05)
	nodSound.play()
