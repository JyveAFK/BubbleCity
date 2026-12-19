extends Node3D
## The world scene's root (M0): an empty, endless flat ground at night with a free-fly
## camera. As it enters the tree it copies the city settings and sets the master seed chosen
## on the title screen (GameSettings.intCitySeed); the sky and light follow the time of night
## chosen there (GameSettings.intTimeOfNight, CityNight). Esc pauses (PauseMenu); the loading cover
## hides the first frames. M1 adds the streamed city and the floating origin here.
##
## Made in code unless already in the scene: a FlyCamera, WorldEnvironment, Moon
## (DirectionalLight3D) and CityGround placed in the scene are used as they are.

const STR_TITLE_SCENE: String = "res://game/title.tscn"
const STR_SETTINGS_PATH: String = "res://game/city/city_settings.tres"

## The city's settings. Left empty: res://game/city/city_settings.tres. The world works on a
## copy, with the seed from the title screen.
@export var resCitySettings: CitySettings
## Where the camera starts, and the point it looks at.
@export var vc3StartPosition: Vector3 = Vector3(0.0, 60.0, 120.0)
@export var vc3StartLookAt: Vector3 = Vector3(0.0, 0.0, 0.0)

var nodCamera: FlyCamera
var nodPause: PauseMenu
var nodConfirm: ConfirmPopup
var nodCover: LoadingCover
var nodHud: Label


func _enter_tree() -> void:
	GameSettings.setup()
	if resCitySettings == null:
		resCitySettings = load(STR_SETTINGS_PATH) as CitySettings
	resCitySettings = resCitySettings.duplicate(true) as CitySettings
	resCitySettings.intMasterSeed = GameSettings.intCitySeed


func _ready() -> void:
	print("[World] City seed %d (layout sub-seed %d), %s" % [resCitySettings.intMasterSeed, resCitySettings.system_seed("layout"),
		CityNight.STR_TIME_SHORT[clampi(GameSettings.intTimeOfNight, 0, 2)]])
	var fltView: float = GameSettings.view_distance()
	var nodEnv: WorldEnvironment = get_node_or_null("WorldEnvironment") as WorldEnvironment
	if nodEnv == null:
		nodEnv = WorldEnvironment.new()
		nodEnv.name = "WorldEnvironment"
		add_child(nodEnv)
	if nodEnv.environment == null:
		nodEnv.environment = CityNight.make_environment(fltView, GameSettings.intTimeOfNight)
	else:
		# One set in the editor: a copy, so the time of night doesn't change the saved resource.
		nodEnv.environment = nodEnv.environment.duplicate(true)
	var nodMoon: DirectionalLight3D = get_node_or_null("Moon") as DirectionalLight3D
	if nodMoon == null:
		nodMoon = CityNight.make_moon(GameSettings.intTimeOfNight)
		add_child(nodMoon)
	CityNight.apply_time(CityNight.time_values(GameSettings.intTimeOfNight), nodMoon, nodEnv.environment)
	nodCamera = _find_existing("FlyCamera") as FlyCamera
	if nodCamera == null:
		nodCamera = FlyCamera.new()
		nodCamera.name = "FlyCamera"
		add_child(nodCamera)
	nodCamera.current = true
	_to_start()
	var nodGround: CityGround = _find_existing("CityGround") as CityGround
	if nodGround == null:
		nodGround = CityGround.new()
		nodGround.name = "CityGround"
		add_child(nodGround)
	nodGround.nodCamera = nodCamera
	_make_ui()


func _make_ui() -> void:
	var nodLayer: CanvasLayer = CanvasLayer.new()
	nodLayer.name = "Ui"
	add_child(nodLayer)
	nodHud = Ui.text("", 16)
	nodHud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	nodHud.position = Vector2(16, 12)
	nodLayer.add_child(nodHud)
	nodPause = PauseMenu.new()
	nodPause.name = "PauseMenu"
	nodLayer.add_child(nodPause)
	nodPause.resume_pressed.connect(_resume)
	nodPause.restart_pressed.connect(func() -> void:
		_to_start()
		_resume())
	nodPause.title_pressed.connect(_back_to_title)
	nodConfirm = ConfirmPopup.new()
	nodConfirm.name = "ConfirmPopup"
	nodLayer.add_child(nodConfirm)
	var nodCoverLayer: CanvasLayer = CanvasLayer.new()
	nodCoverLayer.name = "CoverLayer"
	nodCoverLayer.layer = 10
	add_child(nodCoverLayer)
	nodCover = LoadingCover.new()
	nodCover.name = "LoadingCover"
	nodCoverLayer.add_child(nodCover)
	nodCover.set_stage("Laying out the ground...", 0.5)


func _process(_fltDelta: float) -> void:
	if nodHud == null or nodCamera == null:
		return
	var vc3At: Vector3 = nodCamera.global_position
	nodHud.text = "Seed %d   ·   %s   ·   %s   ·   x %.0f  z %.0f  height %.0f m   ·   %.1f km from the start" % [
		resCitySettings.intMasterSeed, CityNight.STR_TIME_SHORT[clampi(GameSettings.intTimeOfNight, 0, 2)], _speed_text(nodCamera.fltSpeed), vc3At.x, vc3At.z,
		vc3At.y - CityGen.ground_height(vc3At.x, vc3At.z), Vector2(vc3At.x, vc3At.z).length() / 1000.0]


func _unhandled_input(evInput: InputEvent) -> void:
	if evInput.is_action_pressed("city_pause") and not get_tree().paused:
		get_viewport().set_input_as_handled()
		_pause()


func _pause() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	nodCamera.bolLooking = false
	get_tree().paused = true
	nodPause.show()


func _resume() -> void:
	nodPause.hide()
	get_tree().paused = false


func _back_to_title() -> void:
	nodPause.hide()
	var bolYes: bool = await nodConfirm.ask("Back to title?")
	if not bolYes:
		nodPause.show()
		return
	get_tree().paused = false
	GameSettings.save_settings()
	get_tree().change_scene_to_file(STR_TITLE_SCENE)


func _to_start() -> void:
	nodCamera.global_position = vc3StartPosition
	nodCamera.vc3Velocity = Vector3.ZERO
	nodCamera.look_toward(vc3StartLookAt)


## The fly speed in words: m/s, and km/h for scale.
func _speed_text(fltSpeed: float) -> String:
	return "%.1f m/s (%.0f km/h)" % [fltSpeed, fltSpeed * 3.6]


## The first node of this class already in the scene (anywhere under this one), or null.
func _find_existing(strClass: String) -> Node:
	for nodChild: Node in find_children("*", "", true, false):
		var resScript: Script = nodChild.get_script() as Script
		if nodChild.is_class(strClass) or (resScript != null and resScript.get_global_name() == StringName(strClass)):
			return nodChild
	return null
