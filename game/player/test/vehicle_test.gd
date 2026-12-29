class_name VehicleTest
extends Node3D
## A small place to try the vehicles and set how they drive, without loading the city: a road
## circuit, cones, ramps, a hill, street corners with kerbs, and a lake.
##
## To set a vehicle up:
##   1. Open vehicle_test.tscn and click the top node, VehicleTest. In the Inspector, open Car,
##      Bicycle, Hoverbike, Jetski, Microlight or one of the others: every value has a slider, and a note when you point at it.
##   2. Press F6 to run this scene. Drive with the same keys as in the game; 1 to 5, 8, 9, 0 and - change vehicle.
##   3. Leave it running, change a value in the editor and save (Ctrl+S): it is read again at once.
## The values are the files in game/player/handling/, which the game itself reads, so what you save
## here is how it drives in the city.
##
## Hits work the same way: open Hits on the top node, then one of the three in its list, and drag the points of its
## two graphs (HitFeel). Bump into a wall and the top right shows the angle, the speed and what came of it.
##
## Everything in the scene can be moved, copied or deleted in the editor. The road is a Path3D (drag
## its points); the lake is the Water node, whose flat mesh says where there is water.

## The key for each, by CityPlayer.Mode less one: 6 and 7 are the crashes and the steering.
const ARR_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_8, KEY_9, KEY_0, KEY_MINUS]
## How often the files are looked at for changes, seconds.
const FLT_LOOK_EVERY: float = 0.5
## Below this height it has fallen off the edge, metres.
const FLT_FALLEN: float = -20.0
const FLT_CAM_PITCH: float = -0.2

@export_group("How they drive")
@export var resCar: CarHandling
@export var resBicycle: CarHandling
@export var resHoverbike: HoverbikeHandling
@export var resJetski: JetskiHandling
@export var resMicrolight: MicrolightHandling
@export var resCoupe: CarHandling
@export var resWedge: CarHandling
@export var resBigVan: CarHandling
@export var resOffRoader: CarHandling

@export_group("How hits feel")
## The options card's "Crashes": key 6 goes through them.
@export var resHits: HitFeels

@export_group("Scene")
## The vehicle to start in.
@export_enum("Bicycle:1", "Hoverbike:2", "Car:3", "Jetski:4", "Microlight:5", "Coupe:6", "Wedge:7", "Big van:8", "4WD van:9") var intStartIn: int = CityPlayer.Mode.CAR
## Where the vehicles start, facing along the marker's -Z; the jetski has its own.
@export var nodStart: Marker3D
@export var nodStartWater: Marker3D
@export var nodWater: MeshInstance3D

## By CityPlayer.Mode; nothing on foot.
var arrBodies: Array[Node3D] = [null, null, null, null, null, null, null, null, null, null]
var arrHandling: Array[VehicleHandling] = [null, null, null, null, null, null, null, null, null, null]
## When each file was last saved.
var arrSaved: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
var intMode: int = CityPlayer.Mode.CAR
var fltFastest: float = 0.0
var fltLookWait: float = 0.0
var fltCamYaw: float = 0.0
var fltCamDistance: float = 8.0
var strMessage: String = ""
var fltMessage: float = 0.0

var nodCamera: Camera3D
var nodSpeed: Label
var nodInfo: Label
var nodHit: Label
var objSteer: SteerRamp = SteerRamp.new()
## When each file of resHits was last saved.
var arrHitsSaved: Array[int] = []


func _enter_tree() -> void:
	# As in the game: smooth motion for the vehicles, and nothing else.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	get_tree().physics_interpolation = true
	GameSettings.setup()


func _ready() -> void:
	for resFeel: HitFeel in resHits.arrFeels:
		arrHitsSaved.append(_file_time(resFeel.resource_path))
	HitFeels.resShared = resHits
	arrHandling = [null, resBicycle, resHoverbike, resCar, resJetski, resMicrolight, resCoupe, resWedge, resBigVan, resOffRoader]
	for intI: int in CityPlayer.ARR_VEHICLES:
		_make_vehicle(intI)
	nodCamera = Camera3D.new()
	nodCamera.far = 2000.0
	add_child(nodCamera)
	nodCamera.make_current()
	_make_ui()
	drive(intStartIn)


func _make_vehicle(intWhich: int) -> void:
	var nodBody: Node3D = null
	match intWhich:
		CityPlayer.Mode.BICYCLE:
			nodBody = BicycleController.new()
		CityPlayer.Mode.HOVERBIKE:
			nodBody = HoverBikeController.new()
			(nodBody as HoverBikeController).cbWaterHeight = water_height
		CityPlayer.Mode.JETSKI:
			nodBody = JetskiController.new()
			(nodBody as JetskiController).cbWaterHeight = water_height
		CityPlayer.Mode.MICROLIGHT:
			nodBody = MicrolightController.new()
			(nodBody as MicrolightController).cbWaterHeight = water_height
		_:
			nodBody = CarController.new()
	nodBody.name = CityPlayer.title_of(intWhich).to_pascal_case()
	var nodRolling: CarController = nodBody as CarController
	if nodRolling != null:
		nodRolling.bolMakeCamera = false
		nodRolling.bolPlayerControlled = false
		nodRolling.bolUseOverride = true
	if arrHandling[intWhich] == null:
		push_error("[VehicleTest] No settings file for the %s" % CityPlayer.STR_NAMES[intWhich])
	else:
		arrHandling[intWhich].apply_to(nodBody)
		arrSaved[intWhich] = _saved_at(intWhich)
	nodBody.add_child(OwnModels.player(intWhich))
	nodBody.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	arrBodies[intWhich] = nodBody
	nodBody.connect("hit_wall", _on_hit_wall)
	add_child(nodBody)
	_away(intWhich)


## Out of sight, and nothing bumps into it (a body that isn't processed leaves the physics).
func _away(intWhich: int) -> void:
	arrBodies[intWhich].visible = false
	arrBodies[intWhich].process_mode = Node.PROCESS_MODE_DISABLED


## Changes to another vehicle, at the start.
func drive(intWhich: int) -> void:
	_away(intMode)
	intMode = intWhich
	arrBodies[intMode].visible = true
	arrBodies[intMode].process_mode = Node.PROCESS_MODE_INHERIT
	if intMode == CityPlayer.Mode.JETSKI:
		(arrBodies[intMode] as JetskiController).set_live(true)
	restart()


## Back to the start, stopped.
func restart() -> void:
	var trnStart: Transform3D = (nodStartWater if intMode == CityPlayer.Mode.JETSKI else nodStart).global_transform
	arrBodies[intMode].call("teleport", trnStart)
	fltCamYaw = trnStart.basis.get_euler().y
	fltCamDistance = CityPlayer.ARR_CAM_DISTANCE[intMode]
	fltFastest = 0.0
	objSteer.reset()


## The water's height at a spot, or NAN where there is none.
func water_height(vc3At: Vector3) -> float:
	var vc3Local: Vector3 = nodWater.global_transform.affine_inverse() * vc3At
	return nodWater.global_position.y if nodWater.get_aabb().grow(0.01).has_point(Vector3(vc3Local.x, 0.0, vc3Local.z)) else NAN


# ---------------------------------------------------------------- driving

func _physics_process(fltDelta: float) -> void:
	var fltThrottle: float = Input.get_axis("move_back", "move_forward")
	var fltSteer: float = objSteer.steer("move_left", "move_right", arrHandling[intMode], fltDelta)
	var bolFast: bool = Input.is_action_pressed("move_fast")
	match intMode:
		CityPlayer.Mode.HOVERBIKE:
			var nodHoverbike: HoverBikeController = arrBodies[intMode] as HoverBikeController
			nodHoverbike.fltThrottle = fltThrottle
			nodHoverbike.fltSteer = fltSteer
			nodHoverbike.bolBoost = bolFast
			nodHoverbike.bolThrust = Input.is_action_pressed("move_jump")
			nodHoverbike.bolClutch = Input.is_action_pressed("move_slide")
		CityPlayer.Mode.JETSKI:
			var nodJetski: JetskiController = arrBodies[intMode] as JetskiController
			nodJetski.fltThrottle = fltThrottle
			nodJetski.fltSteer = fltSteer
			nodJetski.bolBoost = bolFast
		CityPlayer.Mode.MICROLIGHT:
			var nodMicrolight: MicrolightController = arrBodies[intMode] as MicrolightController
			nodMicrolight.fltBar = fltThrottle
			nodMicrolight.fltSteer = fltSteer
			nodMicrolight.bolEngine = bolFast
			nodMicrolight.bolRun = Input.is_action_pressed("move_jump")
		_:
			var nodRolling: CarController = arrBodies[intMode] as CarController
			nodRolling.fltThrottleOverride = fltThrottle
			nodRolling.fltSteerOverride = fltSteer
			nodRolling.bolBoostOverride = bolFast
	fltFastest = maxf(fltFastest, velocity().length())
	if arrBodies[intMode].global_position.y < FLT_FALLEN:
		restart()


func velocity() -> Vector3:
	var nodRolling: CarController = arrBodies[intMode] as CarController
	return nodRolling.nodBall.linear_velocity if nodRolling != null else (arrBodies[intMode] as CharacterBody3D).velocity


func _unhandled_key_input(evInput: InputEvent) -> void:
	var evKey: InputEventKey = evInput as InputEventKey
	if evKey == null or not evKey.pressed or evKey.echo:
		return
	var intSlot: int = ARR_KEYS.find(evKey.physical_keycode)
	if intSlot >= 0:
		drive(intSlot + 1)
	elif evKey.physical_keycode == KEY_6:
		GameSettings.intCrashes = (GameSettings.intCrashes + 1) % resHits.arrFeels.size() # Not saved.
	elif evKey.physical_keycode == KEY_7:
		GameSettings.intSteering = (GameSettings.intSteering + 1) % GameSettings.STR_STEERING_NAMES.size()
	elif evInput.is_action_pressed("city_unstick"):
		restart()
	elif evInput.is_action_pressed("city_pause"):
		get_tree().quit()


# ---------------------------------------------------------------- the settings files

func _saved_at(intWhich: int) -> int:
	return _file_time(arrHandling[intWhich].resource_path)


static func _file_time(strPath: String) -> int:
	return FileAccess.get_modified_time(strPath) if FileAccess.file_exists(strPath) else 0


## Reads a file again if it has been saved since, and passes it on to the vehicle.
func _look_for_changes() -> void:
	for intI: int in CityPlayer.ARR_VEHICLES:
		if arrHandling[intI] == null:
			continue
		var intSaved: int = _saved_at(intI)
		if intSaved == arrSaved[intI]:
			continue
		var strPath: String = arrHandling[intI].resource_path
		var resNew: VehicleHandling = ResourceLoader.load(strPath, "", ResourceLoader.CACHE_MODE_IGNORE) as VehicleHandling
		if resNew == null:
			continue # Still being written: next time.
		arrSaved[intI] = intSaved
		resNew.apply_to(arrBodies[intI])
		arrHandling[intI] = resNew # The steering keys read it.
		arrHandling[intI].take_over_path(strPath)
		strMessage = "Read %s again" % strPath.get_file()
		fltMessage = 3.0
	for intI: int in range(resHits.arrFeels.size()):
		var strHitPath: String = resHits.arrFeels[intI].resource_path
		if _file_time(strHitPath) == arrHitsSaved[intI]:
			continue
		var resFeel: HitFeel = ResourceLoader.load(strHitPath, "", ResourceLoader.CACHE_MODE_IGNORE) as HitFeel
		if resFeel == null:
			continue
		arrHitsSaved[intI] = _file_time(strHitPath)
		resFeel.take_over_path(strHitPath)
		resHits.arrFeels[intI] = resFeel
		strMessage = "Read %s again" % strHitPath.get_file()
		fltMessage = 3.0


## Shows what a hit was and what comes of it in the game.
func _on_hit_wall(objHit: VehicleHit) -> void:
	var resFeel: HitFeel = HitFeel.current()
	var strCost: String = "No crash: no damage, the engine keeps running"
	if objHit.fltHardness >= HitFeel.FLT_CRASH:
		strCost = "Crash: damage %.0f%%, pizzas -%.0f%%, engine out %.1f s" % [resFeel.fltDamageMost * objHit.fltHardness, resFeel.fltPizzaMost * objHit.fltHardness,
			resFeel.stall_from(objHit.fltHardness)]
	nodHit.text = "LAST HIT  (%s)\nangle %.0f°   counts %.2f\nspeed %.0f km/h   counts %.2f\nhardness %.2f\n%.0f km/h before, %.0f km/h after\n%s" % [resFeel.strName,
		objHit.fltAngle, resFeel.angle_share(objHit.fltAngle), objHit.fltSpeed * 3.6, resFeel.speed_share(objHit.fltSpeed), objHit.fltHardness,
		objHit.fltSpeed * 3.6, objHit.fltAfter * 3.6, strCost]


# ---------------------------------------------------------------- camera and text

func _process(fltDelta: float) -> void:
	fltLookWait -= fltDelta
	if fltLookWait <= 0.0:
		fltLookWait = FLT_LOOK_EVERY
		_look_for_changes()
	_follow(fltDelta)
	_update_ui(fltDelta)


## The game's chase camera, without looking round: the same distances and heights.
func _follow(fltDelta: float) -> void:
	var trnBody: Transform3D = arrBodies[intMode].get_global_transform_interpolated()
	var fltTop: float = arrBodies[intMode].get("fltMaxSpeed")
	var fltShare: float = clampf(velocity().length() / maxf(fltTop, 0.1), 0.0, 1.0)
	fltCamYaw = lerp_angle(fltCamYaw, atan2(trnBody.basis.z.x, trnBody.basis.z.z), 1.0 - exp(-4.0 * fltDelta))
	fltCamDistance = lerpf(fltCamDistance, CityPlayer.ARR_CAM_DISTANCE[intMode] + CityPlayer.ARR_CAM_FAST[intMode] * fltShare,
		1.0 - exp(-3.0 * fltDelta))
	var vc3Target: Vector3 = trnBody.origin + Vector3.UP * CityPlayer.ARR_CAM_HEIGHT[intMode]
	var basView: Basis = Basis.from_euler(Vector3(FLT_CAM_PITCH, fltCamYaw, 0.0))
	nodCamera.global_transform = Transform3D(basView, vc3Target + basView.z * fltCamDistance)


func _make_ui() -> void:
	var nodLayer: CanvasLayer = CanvasLayer.new()
	add_child(nodLayer)
	nodSpeed = _label(nodLayer, 30, Control.PRESET_BOTTOM_WIDE)
	nodSpeed.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodSpeed.offset_top = -110.0
	nodInfo = _label(nodLayer, 18, Control.PRESET_TOP_LEFT)
	nodInfo.position = Vector2(20.0, 16.0)
	nodHit = _label(nodLayer, 20, Control.PRESET_TOP_RIGHT)
	nodHit.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	nodHit.offset_right = -20.0
	nodHit.offset_top = 16.0
	nodHit.text = "Run into a wall to see the hit here"


static func _label(nodLayer: CanvasLayer, intSize: int, enmPlace: Control.LayoutPreset) -> Label:
	var nodLabel: Label = Ui.text("", intSize)
	nodLabel.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	nodLabel.add_theme_constant_override("outline_size", 8)
	nodLabel.set_anchors_preset(enmPlace)
	nodLayer.add_child(nodLabel)
	return nodLabel


func _update_ui(fltDelta: float) -> void:
	fltMessage = maxf(fltMessage - fltDelta, 0.0)
	var vc3Velocity: Vector3 = velocity()
	var fltSide: float = absf(vc3Velocity.dot(arrBodies[intMode].global_basis.x))
	nodSpeed.text = "%.0f km/h  (%.1f m/s)\nfastest %.0f km/h  ·  sliding sideways %.0f km/h" % [vc3Velocity.length() * 3.6,
		vc3Velocity.length(), fltFastest * 3.6, fltSide * 3.6]
	var strExtra: String = "\nSpace: thruster   Ctrl: slide" if intMode == CityPlayer.Mode.HOVERBIKE else ""
	if intMode == CityPlayer.Mode.MICROLIGHT:
		strExtra = " (the engine)\nS: nose up, brake   W: nose down, roll"
	nodInfo.text = "%s  (%s)\n1 bicycle   2 hoverbike   3 car   4 jetski   5 microlight\n8 coupe   9 wedge   0 big van   - 4WD van\nW A S D: drive   Shift: boost%s\n6: crashes, now %s   7: steering keys, now %s\nBackspace: back to the start   Esc: quit\n\n%s" % [
		CityPlayer.title_of(intMode), arrHandling[intMode].resource_path.get_file() if arrHandling[intMode] != null else "no file",
		strExtra, HitFeel.current().strName, GameSettings.STR_STEERING_NAMES[GameSettings.intSteering], strMessage if fltMessage > 0.0 else ""]
