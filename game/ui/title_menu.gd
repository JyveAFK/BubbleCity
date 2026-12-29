class_name TitleMenu
extends Control
## The title screen, over the empty city ground at night. With a saved game (SavedGame), Continue is the big button,
## with what you carry on with above it; without one it is Play, with the map and kind of game as they were last set.
## New game opens NewGameMenu, which leads to MapsMenu; Options opens the settings card. The keys are at the bottom right.
## Every choice is kept from launch to launch (GameSettings).

signal start_pressed

const FLT_WIDE: float = 660.0
const FLT_EDGE: float = 48.0

var nodMenu: PanelContainer
var nodNewGame: NewGameMenu
var nodMaps: MapsMenu
var nodOptions: OptionsMenu
var nodKeys: PanelContainer
var nodKeyWords: Label
var nodPicture: RegionPicture
## The big button: Continue, or Play.
var nodStart: Button
var nodStartWords: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Ui.theme()
	_make_menu()
	_make_keys()
	nodNewGame = NewGameMenu.new()
	_put_left(nodNewGame)
	nodNewGame.closed.connect(_show_menu)
	nodNewGame.start_pressed.connect(_start_new)
	nodNewGame.maps_pressed.connect(func() -> void:
		_hide_cards()
		nodMaps.open())
	nodMaps = MapsMenu.new()
	add_child(nodMaps)
	nodMaps.closed.connect(_show_new_game)
	nodMaps.used.connect(_show_new_game)
	nodOptions = OptionsMenu.new()
	add_child(nodOptions)
	nodOptions.closed.connect(_show_menu)
	visibility_changed.connect(func() -> void:
		if visible:
			(nodNewGame.nodStart if nodNewGame.visible else nodStart).grab_focus.call_deferred())
	_show_menu()


func _make_menu() -> void:
	nodMenu = Ui.card(null, 0.84)
	nodMenu.custom_minimum_size = Vector2(FLT_WIDE, 0.0)
	_put_left(nodMenu)
	var nodColumn: VBoxContainer = nodMenu.get_child(0) as VBoxContainer
	nodColumn.add_theme_constant_override("separation", 16)
	nodColumn.add_child(Ui.title("BubbleCity", 58))
	var nodSub: Label = Ui.text("An endless city, all night long.", 20)
	nodSub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodColumn.add_child(nodSub)
	var bolSaved: bool = SavedGame.exists()
	if bolSaved:
		nodColumn.add_child(_make_saved())
	nodStart = Ui.main_button("Continue" if bolSaved else "Play", _continue if bolSaved else _start_new, 74.0)
	nodColumn.add_child(nodStart)
	nodStartWords = Ui.soft("")
	nodStartWords.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodColumn.add_child(nodStartWords)
	nodColumn.add_child(Ui.side_button("New game" if bolSaved else "New game with options", _show_new_game, 56.0))
	var nodButtons: HBoxContainer = HBoxContainer.new()
	nodButtons.add_theme_constant_override("separation", 14)
	nodButtons.add_child(Ui.side_button("Options", func() -> void:
		_hide_cards()
		nodOptions.show()))
	if not OS.has_feature("web"): # A page can't close itself.
		nodButtons.add_child(Ui.side_button("Quit", func() -> void: get_tree().quit()))
	nodColumn.add_child(nodButtons)


## The saved game in a few words, with a picture of its map.
func _make_saved() -> Control:
	var dicNight: Dictionary = SavedGame.night()
	var dicCity: Dictionary = SavedGame.city()
	var resNight: NightSettings = NightSettings.load_shared()
	var intShift: int = clampi(int(dicNight["shift"]), 0, resNight.intShifts - 1)
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 18)
	nodPicture = RegionPicture.new()
	nodPicture.custom_minimum_size = Vector2(162.0, 108.0)
	nodRow.add_child(nodPicture)
	nodPicture.show_region(MapsMenu.shown_preset(int(dicCity["region_preset"])), int(dicCity["seed"]))
	var nodWords: VBoxContainer = VBoxContainer.new()
	nodWords.alignment = BoxContainer.ALIGNMENT_CENTER
	nodWords.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodRow.add_child(nodWords)
	nodWords.add_child(Ui.text("Night %d, shift %d of %d" % [int(dicNight["night"]) + 1, intShift + 1, resNight.intShifts], 26))
	nodWords.add_child(Ui.text("%s, %s, city number %d" % [NightSettings.watch_text(resNight.hour_at(float(intShift) / float(resNight.intShifts))),
		MapsMenu.region_name(int(dicCity["region_preset"])), int(dicCity["seed"])], 19))
	var intVehicle: int = int((dicNight["kit"] as Dictionary).get("vehicle", CityPlayer.Mode.LENT))
	var bolNamed: bool = CityPlayer.ARR_VEHICLES.has(intVehicle) and intVehicle != CityPlayer.Mode.LENT
	nodWords.add_child(Ui.soft("%d credits%s" % [int(dicNight["credits"]), ", last out with the %s" % CityPlayer.STR_NAMES[intVehicle] if bolNamed else ""], 19))
	return Ui.block(nodRow)


func _make_keys() -> void:
	nodKeys = PanelContainer.new()
	nodKeys.add_theme_stylebox_override("panel", Ui.box(Color(Ui.COL_CARD, 0.84), Ui.COL_LINE, 2, 18.0))
	nodKeys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodKeyWords = Ui.text("", 17)
	nodKeys.add_child(nodKeyWords)
	add_child(nodKeys)
	nodKeys.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, int(FLT_EDGE))
	nodKeys.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	nodKeys.grow_vertical = Control.GROW_DIRECTION_BEGIN


## On the left, half way down whatever its height, leaving the right for the view.
func _put_left(nodCard: Control) -> void:
	var nodSide: MarginContainer = MarginContainer.new()
	nodSide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(nodSide)
	nodSide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nodSide.add_theme_constant_override("margin_left", int(FLT_EDGE))
	nodCard.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	nodCard.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nodSide.add_child(nodCard)


# ---------------------------------------------------------------- one card at a time

func _hide_cards() -> void:
	for nodCard: Control in [nodMenu, nodKeys, nodNewGame, nodMaps, nodOptions] as Array[Control]:
		nodCard.hide()


func _show_menu() -> void:
	_hide_cards()
	nodMenu.show()
	nodKeys.show()
	nodKeyWords.text = _keys_text()
	if SavedGame.exists():
		nodStartWords.text = "Pick your vehicle, then out for the next shift"
	else:
		var strPlace: String = "%s, city number %d" % [MapsMenu.region_name(GameSettings.intRegionPreset), GameSettings.intCitySeed]
		nodStartWords.text = ("Explores %s" if NewGameMenu.exploring() else "Starts night 1 in %s") % strPlace
	nodStart.grab_focus.call_deferred()


func _show_new_game() -> void:
	_hide_cards()
	nodNewGame.open()


func _continue() -> void:
	if SavedGame.apply():
		SavedGame.bolContinue = true
		start_pressed.emit()


func _start_new() -> void:
	SavedGame.bolContinue = false
	GameSettings.save_settings()
	start_pressed.emit()


# ---------------------------------------------------------------- the keys

## The few you need first, as they are set in Options.
static func _keys_text() -> String:
	if GameSettings.uses_touch():
		return "The stick and buttons are on the screen once you start."
	var strMove: String = " ".join(["move_forward", "move_left", "move_back", "move_right"].map(_key))
	return "%s  move and steer      %s  run, boost      %s  jump\n%s  get on or off      %s  phone      %s  map      %s  menu" % [strMove,
		_key("move_fast"), _key("move_jump"), _key("move_use"), _key("city_phone"), _key("city_map"), _key("city_pause")]


## The first key of an action, or whatever it has.
static func _key(strAction: String) -> String:
	for evBinding: InputEvent in InputMap.action_get_events(strAction):
		var evKey: InputEventKey = evBinding as InputEventKey
		if evKey != null:
			return OS.get_keycode_string(evKey.physical_keycode if evKey.physical_keycode != 0 else evKey.keycode)
	return GameSettings.binding_text(strAction)


func _unhandled_input(evInput: InputEvent) -> void:
	if not visible or nodMenu.visible or not (evInput.is_action_pressed("city_pause") or evInput.is_action_pressed("ui_cancel")):
		return
	get_viewport().set_input_as_handled()
	if nodMaps.visible:
		nodMaps.closed.emit()
	elif nodNewGame.visible:
		nodNewGame.closed.emit()
	else:
		nodOptions.closed.emit()
