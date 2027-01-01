extends Node3D
## The title screen: the empty city ground at night, the camera drifting round in a slow wide
## circle, and the title menu. Nothing has to be built, so it comes up at once. Start saves the
## choices, puts the loading cover up straight away and loads the world (game/world.tscn), whose
## own loading cover takes over looking the same. Adapted from SolarPunkGlider's title scene
## (no music yet). The view eases to the time of night picked on the menu, as the glider's
## title eases to its time of day.
##
## The Sun (DirectionalLight3D) and WorldEnvironment are nodes in game/title.tscn, so they can be
## edited there; the time of night only sets their colours and angle (CityNight.apply_time).
## On machine time (CityNight.TimeOfNight.CLOCK) the view keeps following the time, and Start by day
## shows TooBrightScreen instead of the city.
## A Camera3D already in the scene is used as it is.

const STR_WORLD_SCENE: String = "res://game/world.tscn"
## Milliseconds of each frame for loading the world behind the menu, and once Start is pressed.
const INT_LOAD_MS: int = 4
const INT_LOAD_MS_STARTING: int = 30
const STR_PLAYER_SCRIPT: String = "res://game/courier/city_player.gd"

## Height of the camera's circle and its radius, metres.
@export var fltCameraHeight: float = 45.0
@export var fltCircleRadius: float = 160.0
## Seconds for one circle.
@export var fltCircleTime: float = 120.0
## The scene's sun (or moon) and its WorldEnvironment.
@export var nodSun: DirectionalLight3D
@export var nodEnvironment: WorldEnvironment
## Off: the time of night leaves the Sun and environment exactly as edited in the scene.
@export var bolTimeSetsLook: bool = true

var nodCamera: Camera3D
var nodTitle: TitleMenu
var nodTooBright: TooBrightScreen
var resNight: NightSettings
var resEnv: Environment
var fltTime: float = 0.0
## Seconds until the clock's look is next brought up to date.
var fltClockWait: float = 0.0
## The time of night shown now (-1 before the first), its values as shown (eased between), and
## the tween easing them.
var intShownTime: int = -1
var dicShown: Dictionary = {}
var objTween: Tween
## What is still to be loaded behind the menu, and what has been.
var arrToLoad: Array[String] = []
var arrLoaded: Array[Resource] = []
var bolStarting: bool = false
## The city picked in the menu, as last seen, and the seconds until its land is surveyed (LandSurvey).
var arrPicked: Array[int] = []
var fltSurveyWait: float = 0.0


func _ready() -> void:
	WebLooks.skip_unused()
	GameSettings.setup()
	resNight = NightSettings.load_shared()
	var fltView: float = GameSettings.view_distance()
	if nodEnvironment == null:
		nodEnvironment = _find_existing("WorldEnvironment") as WorldEnvironment
	if nodSun == null:
		nodSun = _find_existing("DirectionalLight3D") as DirectionalLight3D
	if nodEnvironment == null or nodSun == null:
		push_warning("[Title] The scene needs a WorldEnvironment and a Sun (DirectionalLight3D): see game/title.tscn")
	if nodEnvironment != null and nodEnvironment.environment != null:
		# A copy, so the time of night never changes the saved resource.
		nodEnvironment.environment = nodEnvironment.environment.duplicate(true)
		resEnv = nodEnvironment.environment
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
	nodTooBright = TooBrightScreen.new()
	nodTooBright.name = "TooBright"
	nodLayer.add_child(nodTooBright)
	nodTooBright.closed.connect(func() -> void:
		nodTooBright.hide()
		nodTitle.show())
	fltTime = randf() * fltCircleTime # Start somewhere round the circle.
	_place()
	# The biggest piece, before the title is first seen: the player's script needs most of the others.
	arrLoaded.append(load(STR_PLAYER_SCRIPT))
	_list_to_load()


func _process(fltDelta: float) -> void:
	fltTime += fltDelta
	if not bolStarting and _load_some(INT_LOAD_MS):
		_survey_ahead(fltDelta)
	if intShownTime != GameSettings.intTimeOfNight:
		_apply_time_of_night(intShownTime < 0)
	elif intShownTime == CityNight.TimeOfNight.CLOCK and (objTween == null or not objTween.is_running()):
		fltClockWait -= fltDelta
		if fltClockWait <= 0.0:
			fltClockWait = 1.0
			_show_time(CityNight.time_values(CityNight.TimeOfNight.CLOCK, resNight))
	_place()


## Sky, light and haze for the chosen time of night; eases there when it changes on the menu.
func _apply_time_of_night(bolAtOnce: bool) -> void:
	intShownTime = GameSettings.intTimeOfNight
	var dicTarget: Dictionary = CityNight.time_values(intShownTime, resNight)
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
	if bolTimeSetsLook:
		CityNight.apply_time(dicTime, nodSun, resEnv)


## Start: the loading cover comes up at once (the same one the world shows while it builds),
## and the world scene, loaded behind the menu meanwhile, takes over once it has been drawn. On
## machine time the city only opens at night.
func _on_start() -> void:
	nodTitle.hide()
	if GameSettings.intTimeOfNight == CityNight.TimeOfNight.CLOCK and not resNight.is_night(CityNight.clock_hour()):
		nodTooBright.open(resNight)
		return
	var nodCoverLayer: CanvasLayer = CanvasLayer.new()
	nodCoverLayer.layer = 10
	add_child(nodCoverLayer)
	var nodCover: LoadingCover = LoadingCover.new()
	nodCover.bolHold = true
	nodCoverLayer.add_child(nodCover)
	bolStarting = true
	print("[Title] Start: loading the world scene (seed %d)" % GameSettings.intCitySeed)
	LoadTimings.start_pressed(arrToLoad.size())
	# Two frames, so the cover is drawn before the world is put together.
	await get_tree().process_frame
	await get_tree().process_frame
	while not _load_some(INT_LOAD_MS_STARTING):
		await get_tree().process_frame
	LoadTimings.files_loaded()
	# If it is still on a city picked before.
	if not LandSurvey.is_for_now():
		while not LandSurvey.stop():
			await get_tree().process_frame
	get_tree().change_scene_to_packed(arrLoaded.back() as PackedScene)


## Loads the next pieces of the game, for about intMs, so that Start does not freeze the page on all
## of it. True once the world's scene, the last piece, is in. (Loading it on another thread hangs in a
## browser.)
func _load_some(intMs: int) -> bool:
	var intUntil: int = Time.get_ticks_msec() + intMs
	while not arrToLoad.is_empty() and Time.get_ticks_msec() < intUntil:
		arrLoaded.append(load(arrToLoad.pop_front()))
	return arrToLoad.is_empty()


## Has the land of the city picked in the menu surveyed meanwhile, once the choice has stood for a moment.
func _survey_ahead(fltDelta: float) -> void:
	LandSurvey.keep()
	var arrNow: Array[int] = [GameSettings.intCitySeed, GameSettings.intRegionPreset, int(GameSettings.bolHighways), int(GameSettings.bolWalls)]
	if arrNow != arrPicked:
		arrPicked = arrNow
		fltSurveyWait = LandSurvey.FLT_SETTLE
	if fltSurveyWait <= 0.0:
		return
	fltSurveyWait -= fltDelta
	if fltSurveyWait > 0.0 or LandSurvey.is_for_now():
		return
	if LandSurvey.stop():
		LandSurvey.prepare()
	else:
		fltSurveyWait = 0.001 # The old search is ending: again next frame.


func _exit_tree() -> void:
	if not bolStarting:
		LandSurvey.drop()


## The game's scripts and then the world's scene.
func _list_to_load() -> void:
	for dicClass: Dictionary in ProjectSettings.get_global_class_list():
		if not String(dicClass["path"]).contains("/test/"):
			arrToLoad.append(dicClass["path"])
	arrToLoad.append(STR_WORLD_SCENE)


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
