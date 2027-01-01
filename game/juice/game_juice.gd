class_name GameJuice
extends Node3D
## Makes the game react to what you do: sparks, bits and a shaking view when you hit something, a splash
## with it on the jetski, a wider view at speed, spray off wet roads, steam off the pizzas, fuel and spanners at the
## garages, a whoosh when you just miss a car, and a proper fuss when you deliver.
##
## It only watches: the other parts of the game say what happened with their signals and know nothing of this,
## so it can be left out. The numbers are in JuiceSettings. On the web and phones there are fewer
## particles (QualitySettings.fltEffects); all of them are made here at the start, so CityWarmup gets their
## materials ready behind the loading cover.
##
## Drop it in: call setup() once the player, traffic, deliveries, wear and garages are, and make_ui().

## Seconds before another knock throws sparks: one wall is one hit.
const FLT_AGAIN: float = 0.12
## Fireworks go off this far over the door, metres, this far apart, seconds.
const FLT_FIREWORK_LOW: float = 5.0
const FLT_FIREWORK_HIGH: float = 9.0
const FLT_FIREWORK_WAIT: float = 0.45

var resSettings: JuiceSettings
var nodPlayer: CityPlayer
var nodDelivery: CityDelivery
var nodOrigin: CityOrigin
var nodCamera: FlyCamera
var nodBursts: JuiceBursts
var nodFires: WreckFires
var nodTrail: RideTrail
var nodSkids: SkidMarks
var nodScorches: ScorchMarks
var nodGarageShow: GarageShow
var nodNearMiss: NearMiss
var nodView: ViewFeel
var nodFuss: DeliveryFuss
var nodFanfare: AudioStreamPlayer
var fltQuiet: float = 0.0
## The fireworks still to go off: how many, seconds until the next, and the door they are over (scene).
var intRockets: int = 0
var fltRocketWait: float = 0.0
var vc3Door: Vector3 = Vector3.ZERO


func setup(resNewSettings: JuiceSettings, nodPlayerIn: CityPlayer, nodCameraIn: FlyCamera, nodOriginIn: CityOrigin, nodWear: VehicleWear, nodTraffic: CityTraffic,
		nodThings: StreetThings, nodDeliveryIn: CityDelivery, nodGarages: GarageService, nodWeather: CityWeather, nodRain: CityRain) -> void:
	resSettings = resNewSettings
	nodPlayer = nodPlayerIn
	nodCamera = nodCameraIn
	nodOrigin = nodOriginIn
	nodDelivery = nodDeliveryIn
	var fltShare: float = GameSettings.light().fltEffects if GameSettings.is_light() else 1.0
	nodBursts = JuiceBursts.new()
	nodBursts.name = "Bursts"
	add_child(nodBursts)
	nodBursts.setup(fltShare)
	nodFires = WreckFires.new()
	nodFires.name = "WreckFires"
	add_child(nodFires)
	nodFires.setup(fltShare)
	nodTrail = RideTrail.new()
	nodTrail.name = "Trail"
	add_child(nodTrail)
	nodTrail.setup(resSettings, fltShare, nodPlayer, nodDelivery, nodWeather, nodRain, nodOrigin)
	nodSkids = SkidMarks.new()
	nodSkids.name = "SkidMarks"
	add_child(nodSkids)
	nodSkids.setup(roundi(float(resSettings.intSkidPieces) * fltShare), resSettings.fltSkidPiece, resSettings.fltSkidDark, nodPlayer)
	nodScorches = ScorchMarks.new()
	nodScorches.name = "ScorchMarks"
	add_child(nodScorches)
	nodScorches.setup(ceili(float(resSettings.intScorches) * fltShare), resSettings.fltScorchWide, nodPlayer)
	nodGarageShow = GarageShow.new()
	nodGarageShow.name = "GarageShow"
	add_child(nodGarageShow)
	nodGarageShow.setup(fltShare, nodPlayer, nodGarages, nodBursts)
	nodNearMiss = NearMiss.new()
	nodNearMiss.name = "NearMiss"
	add_child(nodNearMiss)
	nodNearMiss.setup(resSettings, nodPlayer, nodTraffic, nodOrigin)
	nodView = ViewFeel.new()
	nodView.name = "View"
	add_child(nodView)
	nodView.setup(resSettings, nodPlayer, nodCamera)
	nodFanfare = AudioStreamPlayer.new()
	nodFanfare.name = "Fanfare"
	nodFanfare.stream = resSettings.sndDelivered
	nodFanfare.volume_db = resSettings.fltDeliveredDb
	nodFanfare.bus = CitySound.STR_BUS
	add_child(nodFanfare)
	nodWear.bumped.connect(hit)
	nodTraffic.you_hit.connect(hit)
	nodThings.knocked_over.connect(_on_knocked_over)
	nodThings.wrecked.connect(func(vc3At: Vector3, vc3Speed: Vector3, _intPrice: int, bolCar: bool) -> void:
		if bolCar:
			_on_crushed(vc3At, vc3Speed))
	nodTraffic.you_wrecked.connect(func(vc3At: Vector3, vc3Speed: Vector3, _intPrice: int) -> void: _on_crushed(vc3At, vc3Speed))
	nodDelivery.delivered.connect(_on_delivered)
	nodOrigin.origin_shifted.connect(_on_origin_shifted)


## Under the phone.
func make_ui(nodLayer: CanvasLayer) -> void:
	nodFuss = DeliveryFuss.new()
	nodFuss.name = "DeliveryFuss"
	nodFuss.fltSeconds = resSettings.fltCardSeconds
	nodLayer.add_child(nodFuss)


# ---------------------------------------------------------------- hits

## Your vehicle has hit something.
func hit(objHit: VehicleHit) -> void:
	nodNearMiss.cancel()
	var vc3At: Vector3 = objHit.vc3At
	var vc3Out: Vector3 = objHit.vc3Out
	if objHit.into() < resSettings.fltHitLeast:
		return
	nodView.shake(resSettings.shake_share(objHit.fltHardness))
	if fltQuiet > 0.0:
		return
	fltQuiet = FLT_AGAIN
	var fltShare: float = resSettings.hit_share(objHit.into())
	nodBursts.play(JuiceBursts.Kind.SPARKS, vc3At, vc3Out, lerpf(0.25, 1.0, fltShare))
	nodBursts.play(JuiceBursts.Kind.BITS, vc3At, vc3Out, lerpf(0.2, 1.0, fltShare))
	if nodPlayer.intMode == Rides.Mode.JETSKI and nodPlayer.nodJetski.bolAfloat:
		nodBursts.play(JuiceBursts.Kind.SPLASH, Vector3(vc3At.x, nodPlayer.nodJetski.global_position.y, vc3At.z), vc3Out, lerpf(0.4, 1.0, fltShare))


## A bin or a cone sent flying: a few bits, no shake.
func _on_knocked_over(vc3At: Vector3, vc3Speed: Vector3) -> void:
	nodBursts.play(JuiceBursts.Kind.BITS, vc3At, vc3Speed, 0.35)


## You have driven right over a car: sparks, bits and a shake, and it burns and leaves the road black.
func _on_crushed(vc3At: Vector3, vc3Speed: Vector3) -> void:
	nodNearMiss.cancel()
	nodView.shake(resSettings.fltCrushShake)
	nodBursts.play(JuiceBursts.Kind.SPARKS, vc3At, vc3Speed, 1.0)
	nodBursts.play(JuiceBursts.Kind.BITS, vc3At, vc3Speed, 1.0)
	nodFires.burn(vc3At + Vector3.DOWN * 0.25)
	nodScorches.burn(vc3At)


# ---------------------------------------------------------------- deliveries

func _on_delivered(objOrder: DeliveryOrder, vc2iPay: Vector2i, strStanding: String) -> void:
	var objDoor: CityAddresses.Address = objOrder.objAddress
	vc3Door = Vector3(nodOrigin.scene_x(objDoor.fltX), CityGen.ground_height(objDoor.fltX, objDoor.fltZ), nodOrigin.scene_z(objDoor.fltZ))
	var vc3You: Vector3 = nodPlayer.body().global_position + Vector3.UP * 1.2
	if nodFuss != null:
		# The coins come from the door, or from you if the door is not in view.
		var vc3From: Vector3 = vc3Door + Vector3.UP * 1.3
		if not nodCamera.is_position_in_frustum(vc3From):
			vc3From = vc3You
		nodFuss.show_for(objOrder, vc2iPay, strStanding, resSettings.fltHot, nodDelivery.intShiftDone, nodDelivery.intShiftLate, nodCamera.unproject_position(vc3From))
	nodFanfare.pitch_scale = 0.8 if objOrder.is_late() else 1.0
	nodFanfare.play()
	if objOrder.is_late():
		return
	nodBursts.play(JuiceBursts.Kind.CONFETTI, vc3Door + Vector3.UP * 1.5)
	intRockets = resSettings.intFireworks + (resSettings.intHotFireworks if objOrder.fltQuality >= resSettings.fltHot else 0)
	fltRocketWait = 0.35


func _process(fltDelta: float) -> void:
	fltQuiet = maxf(fltQuiet - fltDelta, 0.0)
	if intRockets <= 0:
		return
	fltRocketWait -= fltDelta
	if fltRocketWait > 0.0:
		return
	fltRocketWait = FLT_FIREWORK_WAIT
	intRockets -= 1
	var vc3Off: Vector3 = Vector3(randf_range(-3.5, 3.5), randf_range(FLT_FIREWORK_LOW, FLT_FIREWORK_HIGH), randf_range(-3.5, 3.5))
	# Between the door and you, so the wall is not in front of them.
	var vc3Over: Vector3 = vc3Door.lerp(nodPlayer.body().global_position, 0.5)
	nodBursts.play(JuiceBursts.Kind.FIREWORK, vc3Over + vc3Off)


func _on_origin_shifted(vc3Offset: Vector3) -> void:
	vc3Door -= vc3Offset
	nodBursts.shift(vc3Offset)
	nodFires.shift(vc3Offset)
	nodSkids.shift(vc3Offset)
	nodScorches.shift(vc3Offset)
	nodGarageShow.shift(vc3Offset)
