extends Node3D
## The title screen: the empty city ground at night, the camera drifting round in a slow wide
## circle, and the title menu. Nothing has to be built, so it comes up at once. Start saves the
## choices, puts the loading cover up straight away and loads the world (game/world.tscn), whose
## own loading cover takes over looking the same. Adapted from SolarPunkGlider's title scene
## (no music yet). The view eases to the time of night picked on the menu, as the glider's
## title eases to its time of day.
##
## A Camera3D, WorldEnvironment or Moon (DirectionalLight3D) already in the scene is used as it
## is instead of a new one; only what is missing is made.

const STR_WORLD_SCENE: String = "res://game/world.tscn"

## Height of the camera's circle and its radius, metres.
@export var fltCameraHeight: float = 45.0
@export var fltCircleRadius: float = 160.0
## Seconds for one circle.
@export var fltCircleTime: float = 120.0

var nodCamera: Camera3D
var nodTitle: TitleMenu
var nodMoon: DirectionalLight3D
var resEnv: Environment
var fltTime: float = 0.0
## The time of night shown now (-1 before the first), its values as shown (eased between), and
## the tween easing them.
var intShownTime: int = -1
var dicShown: Dictionary = {}
var objTween: Tween


func _ready() -> void:
	GameSettings.setup()
	var fltView: float = GameSettings.view_distance()
	var nodEnv: WorldEnvironment = _find_existing("WorldEnvironment") as WorldEnvironment
	if nodEnv == null:
		nodEnv = WorldEnvironment.new()
		nodEnv.name = "WorldEnvironment"
		add_child(nodEnv)
	if nodEnv.environment == null:
		nodEnv.environment = CityNight.make_environment(fltView, GameSettings.intTimeOfNight)
	resEnv = nodEnv.environment
	nodMoon = _find_existing("DirectionalLight3D") as DirectionalLight3D
	if nodMoon == null:
		nodMoon = CityNight.make_moon(GameSettings.intTimeOfNight)
		add_child(nodMoon)
	nodCamera = _find_existing("Camera3D") as Camera3D
	if nodCamera == null:
		nodCamera = Camera3D.new()
		nodCamera.name = "Camera"
		nodCamera.far = fltView
		add_child(nodCamera)
	nodCamera.current = true
	var nodGround: CityGround = CityGround.new()
	nodGround.name = "CityGround"
	nodGround.nodCamera = nodCamera
	add_child(nodGround)
	var nodLayer: CanvasLayer = CanvasLayer.new()
	add_child(nodLayer)
	nodTitle = TitleMenu.new()
	nodTitle.name = "Title"
	nodLayer.add_child(nodTitle)
	nodTitle.start_pressed.connect(_on_start)
	fltTime = randf() * fltCircleTime # Start somewhere round the circle.
	_place()


func _process(fltDelta: float) -> void:
	fltTime += fltDelta
	if intShownTime != GameSettings.intTimeOfNight:
		_apply_time_of_night(intShownTime < 0)
	_place()


## Sky, light and haze for the chosen time of night; eases there when it changes on the menu.
func _apply_time_of_night(bolAtOnce: bool) -> void:
	intShownTime = GameSettings.intTimeOfNight
	var dicTarget: Dictionary = CityNight.time_values(intShownTime)
	if bolAtOnce or dicShown.is_empty():
		_show_time(dicTarget)
		return
	var dicFrom: Dictionary = dicShown.duplicate()
	if objTween != null:
		objTween.kill()
	objTween = create_tween()
	objTween.set_trans(Tween.TRANS_SINE).tween_method(func(fltF: float) -> void:
		_show_time(CityNight.blend_times(dicFrom, dicTarget, fltF)), 0.0, 1.0, 1.5)


func _show_time(dicTime: Dictionary) -> void:
	dicShown = dicTime
	CityNight.apply_time(dicTime, nodMoon, resEnv)


## Start: the loading cover comes up at once (the same one the world shows while it builds),
## and the world scene loads once it has been drawn, so the button answers straight away.
func _on_start() -> void:
	nodTitle.hide()
	var nodCoverLayer: CanvasLayer = CanvasLayer.new()
	nodCoverLayer.layer = 10
	add_child(nodCoverLayer)
	var nodCover: LoadingCover = LoadingCover.new()
	nodCover.bolHold = true
	nodCoverLayer.add_child(nodCover)
	print("[Title] Start: loading the world scene (seed %d)" % GameSettings.intCitySeed)
	# Two frames, so the cover is drawn before the (blocking) scene load.
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(STR_WORLD_SCENE)


## The camera round its circle, looking ahead and a little in, so the ground sweeps past on the
## right of the menu.
func _place() -> void:
	var fltAngle: float = TAU * fltTime / fltCircleTime
	var vc3Eye: Vector3 = Vector3(cos(fltAngle) * fltCircleRadius, fltCameraHeight + sin(fltTime * 0.2) * 4.0, sin(fltAngle) * fltCircleRadius)
	var vc3Ahead: Vector3 = Vector3(-sin(fltAngle), 0.0, cos(fltAngle))
	nodCamera.position = vc3Eye
	nodCamera.look_at(vc3Eye * 0.6 + vc3Ahead * fltCircleRadius * 0.8 + Vector3(0.0, -fltCameraHeight * 0.4, 0.0), Vector3.UP)


## The first node of this class already in the scene (anywhere under this one), or null.
func _find_existing(strClass: String) -> Node:
	var arrFound: Array[Node] = find_children("*", strClass, true, false)
	return arrFound[0] if not arrFound.is_empty() else null
