class_name TerrainEditor
extends Node3D
## The terrain editor: fly over a map while you set how
## hilly it is, and see the ground, the water and the main roads' lines change as you drag (LandPreview). "Show the city"
## builds the real city on it, the way the world does; moving a slider goes back to the bare land. Saving
## makes a map of your own (OwnMaps): the one you started from never changes.
##
## Its second page puts pits, mounds, canyons and mesas on the land: where you look, or where you click (LandMarks shows their names and rims).
## TerrainPanel is the column with the sliders; the Compass is the game's. Always by day, with no fog over the bare land, so that you can see it.
## open_from opens it and says where its Back goes. A game with saved games extends it, to say which maps can't be changed (_games_on).

## Never closer to the bare land than this, metres.
const FLT_CLEAR: float = 4.0
## How far you can see over the bare land, metres.
const FLT_VIEW: float = 17000.0
## While the city is being built the bare land stays in view this far below its own height, metres, so the streets cover it.
const FLT_SINK: float = 5.0
## The sun over the bare land: low, so that the hills have a light and a dark side.
const VC3_LOW_SUN: Vector3 = Vector3(-24.0, 125.0, 0.0)
const FLT_LOW_AMBIENT: float = 0.32
## Pieces of an old city thrown away in one frame.
const INT_FREE: int = 6

enum Show { LAND, SURVEY, BUILDING, CITY }

static var intMap: int = 0
static var intSeed: int = 1
## The map and seed to look at when the title is back, or empty.
static var arrBack: Array[int] = []
## The scene that Back goes to; empty: none, it quits.
static var strBackTo: String = ""

@export var nodSun: DirectionalLight3D
@export var nodEnvironment: WorldEnvironment

var nodCamera: FlyCamera = FlyCamera.new()
var nodOrigin: CityOrigin = CityOrigin.new()
var nodLand: LandPreview = LandPreview.new()
var nodMarks: LandMarks = LandMarks.new()
var nodPanel: TerrainPanel = TerrainPanel.new()
var nodConfirm: ConfirmPopup = ConfirmPopup.new()
## The game's map that this one is made from (its number), as it is without the values.
var intBase: int = 0
var resBase: CityRegionPreset
## What a map made from scratch has each way (MapLayout). It stays as it is here.
var dicLayout: Dictionary[String, float] = {}
var dicValues: Dictionary[String, float] = {}
## The values when last saved, or as they came.
var dicSaved: Dictionary[String, float] = {}
## The look of the middle of the day (CityNight).
var dicTime: Dictionary = {}
var intShow: int = Show.LAND
var bolPlaced: bool = false
## A click, rather than a key or a pad, was the last thing to press a button.
var bolClicked: bool = false
var objCity: CityLayout
var nodCity: Node3D
var nodStreamer: CityStreamer
var intSurvey: int = -1
## Old cities on their way out: their workers must finish first.
var arrOld: Array[Dictionary] = []
var bolCityWanted: bool = false


static func open_from(nodTree: SceneTree, intMapIn: int, intSeedIn: int, strSceneBack: String) -> void:
	intMap = intMapIn
	intSeed = intSeedIn
	strBackTo = strSceneBack
	nodTree.change_scene_to_file("res://bubble_city/terrain/editor/terrain_editor.tscn")


## [map, seed] once after the editor was left, else empty.
static func take_back() -> Array[int]:
	var arrOut: Array[int] = arrBack
	arrBack = []
	return arrOut


func _ready() -> void:
	_prepare()
	CityWebLooks.add()
	intMap = OwnMaps.known(intMap)
	intBase = OwnMaps.base_of(intMap)
	dicLayout = OwnMaps.layout_of(intMap)
	resBase = OwnMaps.made_from(intBase, {}, "", dicLayout)
	dicValues = LandValues.read(OwnMaps.made_from(intBase, OwnMaps.values_of(intMap), "", dicLayout))
	dicSaved = dicValues.duplicate()
	if WebLooks.is_on():
		WebLooks.skip_unused()
	dicTime = CityNight.time_values(CityNight.TimeOfNight.MIDDAY, NightSettings.load_shared())
	# A copy, so the look never changes the saved resource.
	nodEnvironment.environment = nodEnvironment.environment.duplicate(true)
	CityNight.set_windows(dicTime)
	WebLooks.set_light(dicTime)
	nodCamera.name = "FlyCamera"
	add_child(nodCamera)
	nodCamera.current = true
	nodCamera.fltSpeed = maxf(nodCamera.fltSpeed, 120.0)
	nodOrigin.name = "CityOrigin"
	nodOrigin.nodTarget = nodCamera
	add_child(nodOrigin)
	nodLand.name = "Land"
	add_child(nodLand)
	nodLand.setup(CityLayout.new(_settings({})), resBase, nodOrigin, nodCamera, dicLayout)
	nodLand.add_child(nodMarks)
	nodMarks.setup(nodLand, nodOrigin)
	nodLand.show_values(dicValues)
	nodLand.refreshed.connect(_on_land)
	var nodLayer: CanvasLayer = CanvasLayer.new()
	add_child(nodLayer)
	nodPanel.name = "Panel"
	nodLayer.add_child(nodPanel)
	nodPanel.setup(resBase, dicValues, "To add them: Back, then %s, and pick Mountains for a direction." % (
		"New map" if dicLayout.is_empty() else "Edit layout"))
	nodPanel.changed.connect(_on_changed)
	nodPanel.city_pressed.connect(_on_city_pressed)
	nodPanel.save_pressed.connect(_on_save)
	nodPanel.back_pressed.connect(_leave)
	nodPanel.page_shown.connect(_show_marks)
	nodPanel.nodShapes.picked.connect(func(_intForm: int) -> void: _show_marks())
	nodPanel.nodShapes.add_pressed.connect(_on_add_form)
	nodPanel.nodShapes.here_pressed.connect(_on_form_here)
	nodPanel.nodShapes.go_pressed.connect(_on_form_go)
	var nodCompass: Compass = Compass.new()
	nodCompass.name = "Compass"
	nodCompass.fltBeside = TerrainPanel.FLT_WIDE + 16.0
	nodCompass.setup(nodCamera, nodOrigin)
	nodLayer.add_child(nodCompass)
	nodLayer.add_child(nodConfirm)
	_show_names()
	_look_as_land(true)
	# After the camera and the city have moved.
	process_priority = 10


## The city settings for this map with these values, as the world would have them.
func _settings(dicWith: Dictionary[String, float]) -> CitySettings:
	var resOut: CitySettings = LandSurvey.settings_now(null)
	resOut.intMasterSeed = intSeed
	resOut.resRegionPreset = OwnMaps.made_from(intBase, dicWith, OwnMaps.name_of(intMap), dicLayout)
	return resOut


func _process(_fltDelta: float) -> void:
	var nodFocus: Control = get_viewport().gui_get_focus_owner()
	var bolArrows: bool = Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_DOWN)
	# The keys that you type or move a slider with must not fly you off as well.
	nodCamera.bolFrozen = nodConfirm.visible or nodFocus is LineEdit or (nodFocus != null and bolArrows)
	if intShow != Show.CITY and bolPlaced:
		var vc3At: Vector3 = nodCamera.global_position
		var fltFloor: float = nodLand.height_at(nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z)) + FLT_CLEAR
		if vc3At.y < fltFloor:
			nodCamera.global_position.y = fltFloor
	_free_old()
	if bolCityWanted and arrOld.is_empty() and intShow == Show.LAND and nodLand.is_settled():
		bolCityWanted = false
		_build_city()
	if intShow == Show.SURVEY and WorkerThreadPool.is_task_completed(intSurvey):
		WorkerThreadPool.wait_for_task_completion(intSurvey)
		intSurvey = -1
		_add_city()
	elif intShow == Show.BUILDING:
		_watch_city()


func _input(evInput: InputEvent) -> void:
	if evInput is InputEventMouseButton or evInput is InputEventScreenTouch:
		bolClicked = true
	elif evInput is InputEventKey or evInput is InputEventJoypadButton:
		bolClicked = false


func _unhandled_input(evInput: InputEvent) -> void:
	if nodConfirm.visible:
		return
	if evInput.is_action_pressed("city_pause") or evInput.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave()
		return
	# Off the panel's controls, so that Space and the arrows fly again.
	for strAction: String in ["fly_forward", "fly_back", "fly_left", "fly_right", "fly_up", "fly_down"] as Array[String]:
		if evInput.is_action_pressed(strAction):
			get_viewport().gui_release_focus()
	if evInput is InputEventMouseButton and evInput.is_pressed():
		get_viewport().gui_release_focus()
		if (evInput as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and nodPanel.nodShapes.visible and nodPanel.nodShapes.form() != null and intShow == Show.LAND:
			var vc2Mouse: Vector2 = (evInput as InputEventMouseButton).position
			var vc2At: Vector2 = _land_along(nodCamera.project_ray_origin(vc2Mouse), nodCamera.project_ray_normal(vc2Mouse))
			if vc2At != Vector2.INF:
				nodPanel.nodShapes.move_to(vc2At.x, vc2At.y)


# ---------------------------------------------------------------- the land

func _on_changed(dicNew: Dictionary[String, float]) -> void:
	dicValues = dicNew.duplicate()
	bolCityWanted = false
	_drop_city()
	nodLand.show_values(dicValues)
	_release_click()
	_show_names()


# ---------------------------------------------------------------- pits, mounds, canyons and mesas

func _show_marks() -> void:
	nodMarks.visible = nodPanel.nodShapes.visible
	if nodMarks.visible:
		nodMarks.show_forms(nodPanel.nodShapes.arrForms, nodPanel.nodShapes.intPicked)


## Where a line of sight meets the land, in world metres; INF if that is nowhere near.
func _land_along(vc3From: Vector3, vc3Way: Vector3) -> Vector2:
	var fltFar: float = 0.0
	while fltFar < 6000.0:
		var vc3At: Vector3 = vc3From + vc3Way * fltFar
		var vc2World: Vector2 = Vector2(nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z))
		var fltOver: float = vc3At.y - nodLand.height_at(vc2World.x, vc2World.y)
		if fltOver < 1.0:
			return vc2World
		fltFar += maxf(fltOver * 0.4, 2.0)
	return Vector2.INF


## What the middle of the free part of the screen looks at, or a little way ahead if that is the sky.
func _looked_at() -> Vector2:
	var vc2Screen: Vector2 = get_viewport().get_visible_rect().size
	var vc2Mid: Vector2 = Vector2((vc2Screen.x - TerrainPanel.FLT_WIDE) * 0.5, vc2Screen.y * 0.5)
	var vc2At: Vector2 = _land_along(nodCamera.project_ray_origin(vc2Mid), nodCamera.project_ray_normal(vc2Mid))
	var vc2Here: Vector2 = Vector2(nodOrigin.world_x(nodCamera.global_position.x), nodOrigin.world_z(nodCamera.global_position.z))
	if vc2At != Vector2.INF and vc2At.distance_to(vc2Here) < 3000.0:
		return vc2At
	var vc3Ahead: Vector3 = nodCamera.project_ray_normal(vc2Mid)
	return vc2Here + Vector2(vc3Ahead.x, vc3Ahead.z).normalized() * 1200.0


func _on_add_form(intKind: int) -> void:
	var vc2At: Vector2 = _looked_at()
	nodPanel.nodShapes.add(intKind, vc2At.x, vc2At.y)


func _on_form_here() -> void:
	var vc2At: Vector2 = _looked_at()
	nodPanel.nodShapes.move_to(vc2At.x, vc2At.y)


## To where all of the one picked is in view.
func _on_form_go() -> void:
	_release_click()
	var resForm: CityLandform = nodPanel.nodShapes.form()
	if resForm == null:
		return
	var fltOff: float = maxf(resForm.fltLong, resForm.fltWide) * 0.75 + 250.0
	nodCamera.global_position = Vector3(nodOrigin.scene_x(resForm.fltX), resForm.fltHeight + fltOff * 0.6 + 60.0, nodOrigin.scene_z(resForm.fltZ + fltOff))
	nodCamera.look_toward(Vector3(nodOrigin.scene_x(resForm.fltX), 0.0, nodOrigin.scene_z(resForm.fltZ)))


## The keys and options, before anything is made.
func _prepare() -> void:
	StartUp.run()


## How many saved games are on a map: then it can't be changed.
func _games_on(_intMap: int) -> int:
	return 0


## Out of the editor, to where it was opened.
func _go_back() -> void:
	if strBackTo == "":
		get_tree().quit()
	else:
		get_tree().change_scene_to_file(strBackTo)


## The bare land has been brought up to date.
func _on_land() -> void:
	_show_marks()
	if not bolPlaced:
		bolPlaced = true
		nodCamera.global_position = Vector3(nodOrigin.scene_x(0.0), nodLand.height_at(0.0, 900.0) + 260.0, nodOrigin.scene_z(900.0))
		nodCamera.look_toward(Vector3(nodOrigin.scene_x(0.0), nodLand.height_at(0.0, -300.0), nodOrigin.scene_z(-300.0)))
	if intShow == Show.LAND and not bolCityWanted:
		nodPanel.say_land(nodLand.fltHighest, nodLand.fltSteepest, nodLand.fltSteepShare)


## Far sight and no fog over the bare land; over the city as the world has it.
func _look_as_land(bolLand: bool) -> void:
	nodCamera.far = FLT_VIEW if bolLand else ViewOptions.view_distance()
	CityNight.apply_time(dicTime, nodSun, nodEnvironment.environment)
	nodEnvironment.environment.fog_enabled = not bolLand
	if bolLand:
		nodSun.rotation_degrees = VC3_LOW_SUN
		nodEnvironment.environment.ambient_light_energy = FLT_LOW_AMBIENT


# ---------------------------------------------------------------- the city on it

func _on_city_pressed() -> void:
	_release_click()
	if intShow != Show.LAND or bolCityWanted:
		bolCityWanted = false
		_drop_city()
		_on_land()
		return
	bolCityWanted = true
	nodPanel.say_city("Getting ready...", 0.0, true)


func _build_city() -> void:
	var resSettings: CitySettings = _settings(dicValues)
	objCity = CityLayout.new(resSettings)
	CityGen.objLayout = objCity
	CityGen.setup_terrain(objCity, resSettings.intMasterSeed)
	objCity.objAirports.bolNeverWait = true
	CityChunk.set_peoples(objCity.objCommunities.arrPeoples)
	CityChunk.fltRangeShare = ViewOptions.light().fltDetailRange if ViewOptions.is_light() else 1.0
	CityTrees.setup(resSettings, get_tree().root)
	var vc3At: Vector3 = nodCamera.global_position
	var arrSquares: Array[Array] = LandSurvey.squares_round(objCity, nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z))
	intSurvey = WorkerThreadPool.add_task(_survey.bind(objCity, arrSquares), true, "Survey the land")
	intShow = Show.SURVEY
	nodPanel.say_city("Surveying the land...", 0.0, true)


## On a worker thread. Where the airports are has to be known before any height is asked for.
static func _survey(objLayout: CityLayout, arrSquares: Array[Array]) -> void:
	for arrSquare: Array in arrSquares:
		if objLayout.objAirports.bolStop:
			return
		objLayout.objAirports.site(arrSquare[0], arrSquare[1])


func _add_city() -> void:
	nodCity = Node3D.new()
	nodCity.name = "City"
	add_child(nodCity)
	nodStreamer = CityStreamer.new()
	nodCity.add_child(nodStreamer)
	nodStreamer.setup(objCity, nodOrigin, nodCamera)
	var nodFar: CityFarGround = CityFarGround.new()
	nodFar.name = "Far"
	nodCity.add_child(nodFar)
	nodFar.setup(objCity, nodOrigin, nodCamera, nodStreamer)
	nodFar.hide()
	nodLand.position.y = -FLT_SINK
	intShow = Show.BUILDING


func _watch_city() -> void:
	var intAll: int = nodStreamer.arrWanted.size()
	var intDone: int = mini(nodStreamer.loaded_count(), intAll)
	nodPanel.say_city("Building the city: %d of %d districts" % [intDone, intAll], float(intDone) / maxf(float(intAll), 1.0), true)
	if intAll == 0 or nodStreamer.pending_count() > 0 or intDone + nodStreamer.dicFailed.size() < intAll:
		return
	intShow = Show.CITY
	nodLand.hide()
	(nodCity.get_node("Far") as Node3D).show()
	_look_as_land(false)
	nodPanel.say_city("This is the city on this land. Move a slider to go back to the bare land.", 1.0, false)


## Back to the bare land at once; the city is thrown away behind it, bit by bit.
func _drop_city() -> void:
	if intShow == Show.LAND:
		return
	objCity.objAirports.bolStop = true
	if nodCity != null:
		nodStreamer.bolStopping = true
		nodCity.hide()
		nodCity.process_mode = Node.PROCESS_MODE_DISABLED
	arrOld.append({"layout": objCity, "city": nodCity, "streamer": nodStreamer, "survey": intSurvey})
	objCity = null
	nodCity = null
	nodStreamer = null
	intSurvey = -1
	intShow = Show.LAND
	nodLand.position.y = 0.0
	nodLand.show()
	_look_as_land(true)
	nodPanel.city_gone()


## Once nothing works on an old city any more, a few of its districts go each frame, and then the rest of it.
func _free_old() -> void:
	if arrOld.is_empty():
		return
	var dicOld: Dictionary = arrOld[0]
	var objOld: CityLayout = dicOld["layout"]
	var intTask: int = dicOld["survey"]
	if intTask >= 0:
		if not WorkerThreadPool.is_task_completed(intTask):
			return
		WorkerThreadPool.wait_for_task_completion(intTask)
		dicOld["survey"] = -1
	for strKey: String in objOld.objAirports.dicSearches:
		if not WorkerThreadPool.is_task_completed(objOld.objAirports.dicSearches[strKey]):
			return
	if dicOld["city"] != null:
		var nodOld: CityStreamer = dicOld["streamer"]
		var nodFar: CityFarGround = (dicOld["city"] as Node3D).get_node("Far") as CityFarGround
		if nodFar.intTask >= 0 and not WorkerThreadPool.is_task_completed(nodFar.intTask):
			return
		for vc2iCell: Vector2i in nodOld.dicTasks:
			if not WorkerThreadPool.is_task_completed(nodOld.dicTasks[vc2iCell]):
				return
		if nodOld.get_child_count() > 0:
			for intI: int in mini(INT_FREE, nodOld.get_child_count()):
				nodOld.get_child(intI).queue_free()
			return
		(dicOld["city"] as Node3D).free()
	objOld.objAirports.finish()
	if CityGen.objLayout == objOld:
		CityGen.objLayout = null
		CityGen.objTerrain = null
	arrOld.remove_at(0)


## The nodes have gone before this, and waited for their workers.
func _exit_tree() -> void:
	_drop_city()
	for dicOld: Dictionary in arrOld:
		if int(dicOld["survey"]) >= 0:
			WorkerThreadPool.wait_for_task_completion(int(dicOld["survey"]))
		(dicOld["layout"] as CityLayout).objAirports.finish()
	arrOld.clear()
	CityGen.objLayout = null
	CityGen.objTerrain = null


# ---------------------------------------------------------------- saving and leaving

func _show_names() -> void:
	var bolOwn: bool = OwnMaps.is_own(intMap)
	nodPanel.show_map(OwnMaps.region_name(intMap), intSeed, OwnMaps.made_from_name(intMap))
	nodPanel.show_saving(not _is_as(OwnMaps.values_of(intMap)), bolOwn, _games_on(intMap) if bolOwn else 0)


## Whether the sliders are where these values, on the map this one is made from, have them.
func _is_as(dicOther: Dictionary[String, float]) -> bool:
	return _same(dicValues, LandValues.read(OwnMaps.made_from(intBase, dicOther, "", dicLayout)))


static func _same(dicA: Dictionary[String, float], dicB: Dictionary[String, float]) -> bool:
	for strValue: String in dicA:
		if LandValues.is_shape(strValue) and not dicB.has(strValue):
			return false
		if not is_equal_approx(dicA[strValue], float(dicB.get(strValue, dicA[strValue]))):
			return false
	for strValue: String in dicB:
		if LandValues.is_shape(strValue) and not dicA.has(strValue):
			return false
	return true


## bolNew: as another map with this name. Otherwise over the map of yours that is open.
func _on_save(bolNew: bool, strName: String) -> void:
	_release_click()
	if not bolNew and _games_on(intMap) > 0:
		return
	# Only what you changed, so the rest follows the game's own map.
	var dicKeep: Dictionary[String, float] = {}
	var dicWas: Dictionary[String, float] = LandValues.read(resBase)
	for strValue: String in dicValues:
		if LandValues.is_shape(strValue) or not is_equal_approx(dicValues[strValue], dicWas[strValue]):
			dicKeep[strValue] = dicValues[strValue]
	var intSaved: int = OwnMaps.save(0 if bolNew else intMap, strName if bolNew else OwnMaps.name_of(intMap), intBase, dicKeep, dicLayout)
	if intSaved == 0:
		nodPanel.say_saved("The map could not be saved.")
		return
	RegionPicture.forget(intSaved)
	intMap = intSaved
	dicSaved = dicValues.duplicate()
	_show_names()
	nodPanel.say_saved("Saved as \"%s\". It is on the list of maps now." % OwnMaps.name_of(intMap))


func _leave() -> void:
	if not _same(dicValues, dicSaved):
		if not await nodConfirm.ask("Leave without saving?", "What you changed on this map is not saved.", "Leave", "Stay here"):
			return
	arrBack = [intMap, intSeed]
	_go_back()


## A click leaves no focus behind, or Space would press the button again instead of flying up.
func _release_click() -> void:
	if bolClicked and not get_viewport().gui_get_focus_owner() is HSlider:
		get_viewport().gui_release_focus()
