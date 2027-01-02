class_name CityStart
extends Control
## The city's own start screen, which Play opens: pick a map (CityStartMenu) and fly there (CityVisit, where Esc comes back here), make one
## from scratch (CityNewMapMenu), or change its land (TerrainEditor, which also comes back here). A game has its own title instead, and can put
## the same cards on it. While you choose, the airports of the city picked are looked for already (LandSurvey), so that flying there starts sooner.

const STR_SCENE: String = "res://bubble_city/maps/city_start.tscn"
const STR_CITY_SCENE: String = "res://bubble_city/city_demo.tscn"

var nodMaps: CityStartMenu = CityStartMenu.new()
var nodNewMap: CityNewMapMenu = CityNewMapMenu.new()
var bolLeaving: bool = false
## The city picked, as last seen, and the seconds until its land is surveyed.
var arrPicked: Array[int] = []
var fltWait: float = 0.0


func _ready() -> void:
	StartUp.run()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Ui.theme()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var nodBack: ColorRect = ColorRect.new()
	nodBack.color = Ui.COL_CARD.darkened(0.4)
	nodBack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(nodBack)
	nodBack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(nodMaps)
	nodMaps.closed.connect(func() -> void:
		CityOptions.save()
		get_tree().quit())
	nodMaps.used.connect(_fly)
	nodMaps.edit_pressed.connect(_edit_terrain)
	nodMaps.new_pressed.connect(func(intMap: int, intSeed: int, bolCopy: bool) -> void:
		nodMaps.hide()
		nodNewMap.open(intMap, intSeed, bolCopy))
	add_child(nodNewMap)
	nodNewMap.closed.connect(func() -> void: _show_map(nodMaps.intLook, nodNewMap.intSeed))
	nodNewMap.made.connect(func(intMap: int, intSeed: int, bolEdit: bool) -> void:
		if bolEdit:
			_edit_terrain(intMap, intSeed)
		else:
			_show_map(intMap, intSeed))
	var arrBack: Array[int] = TerrainEditor.take_back()
	_show_map(arrBack[0] if not arrBack.is_empty() else -1, arrBack[1] if not arrBack.is_empty() else -1)


func _show_map(intMap: int, intSeed: int) -> void:
	nodNewMap.hide()
	nodMaps.open(intMap, intSeed)


func _process(fltDelta: float) -> void:
	if bolLeaving:
		return
	LandSurvey.keep()
	var arrNow: Array[int] = [CityOptions.intCitySeed, CityOptions.intRegionPreset, int(CityOptions.bolHighways), int(CityOptions.bolWalls)]
	if arrNow != arrPicked:
		if not arrPicked.is_empty() and arrNow[0] != arrPicked[0]:
			nodMaps.show_list_pictures()
		arrPicked = arrNow
		fltWait = LandSurvey.FLT_SETTLE
	if fltWait <= 0.0:
		return
	fltWait -= fltDelta
	if fltWait > 0.0 or LandSurvey.is_for_now():
		return
	if LandSurvey.stop():
		LandSurvey.prepare()
	else:
		fltWait = 0.001 # The old search is ending: again next frame.


## The loading cover comes up at once, and the city's own takes over looking the same.
func _fly() -> void:
	if bolLeaving:
		return
	bolLeaving = true
	LoadTimings.start_pressed(0)
	CityOptions.bolOldWalls = false
	CityOptions.save()
	nodMaps.hide()
	var nodCover: LoadingCover = LoadingCover.new()
	nodCover.bolHold = true
	add_child(nodCover)
	# Two frames, so that it is drawn before the city is put together.
	await get_tree().process_frame
	await get_tree().process_frame
	# If it is still on a city picked before.
	if not LandSurvey.is_for_now():
		while not LandSurvey.stop():
			await get_tree().process_frame
	LoadTimings.files_loaded()
	get_tree().change_scene_to_file(STR_CITY_SCENE)


func _edit_terrain(intMap: int, intSeed: int) -> void:
	bolLeaving = true
	CityOptions.save()
	LandSurvey.drop()
	TerrainEditor.open_from(get_tree(), intMap, intSeed, STR_SCENE)


func _exit_tree() -> void:
	if not bolLeaving:
		LandSurvey.drop()


func _unhandled_input(evInput: InputEvent) -> void:
	if nodNewMap.visible and (evInput.is_action_pressed("city_pause") or evInput.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		nodNewMap.leave()
