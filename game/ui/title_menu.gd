class_name TitleMenu
extends Control
## The title screen, over the empty city ground at night. With a saved game (SavedGame), Continue is the big button,
## with what you carry on with above it: the city played last. SavesMenu has all of them, by map. Without one it is Play, with the map and kind of game as they were last set.
## New game opens NewGameMenu, which leads to MapsMenu; Options opens the settings card. The keys are there, on its Controls tab.
## MapsMenu's "Edit terrain live" goes to the terrain editor (TerrainEditor), which comes back to MapsMenu.
## Its "New map" opens NewMapMenu.
## Every choice is kept from launch to launch (GameSettings).

signal start_pressed

const FLT_WIDE: float = 660.0
const FLT_EDGE: float = 48.0

var nodMenu: PanelContainer
var nodNewGame: NewGameMenu
var nodMaps: MapsMenu
var nodNewMap: NewMapMenu
var nodOptions: OptionsMenu
var nodSaves: SavesMenu
## The cities with a saved game, the one played last first (SavedGame.list).
var arrSaved: Array[Dictionary] = []
## The big button: Continue, or Play.
var nodStart: Button
var nodStartWords: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Ui.theme()
	arrSaved = SavedGame.list()
	_make_menu()
	nodSaves = SavesMenu.new()
	add_child(nodSaves)
	nodSaves.closed.connect(_show_menu)
	nodSaves.picked.connect(_continue)
	nodSaves.changed.connect(func() -> void:
		arrSaved = SavedGame.list()
		_fill_menu())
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
	nodMaps.edit_pressed.connect(_edit_terrain)
	nodMaps.new_pressed.connect(func(intMap: int, intSeed: int, bolCopy: bool) -> void:
		_hide_cards()
		nodNewMap.open(intMap, intSeed, bolCopy))
	nodNewMap = NewMapMenu.new()
	add_child(nodNewMap)
	nodNewMap.closed.connect(func() -> void: _show_map(nodMaps.intLook, nodNewMap.intSeed))
	nodNewMap.made.connect(func(intMap: int, intSeed: int, bolEdit: bool) -> void:
		if bolEdit:
			_edit_terrain(intMap, intSeed)
		else:
			_show_map(intMap, intSeed))
	nodOptions = OptionsMenu.new()
	add_child(nodOptions)
	nodOptions.closed.connect(_show_menu)
	visibility_changed.connect(func() -> void:
		if visible:
			(nodNewGame.nodStart if nodNewGame.visible else nodStart).grab_focus.call_deferred())
	_show_menu()
	# Back from the terrain editor.
	var arrBack: Array[int] = TerrainEditor.take_back()
	if not arrBack.is_empty():
		_show_map(arrBack[0], arrBack[1])


func _make_menu() -> void:
	nodMenu = Ui.card(null, 0.84)
	nodMenu.custom_minimum_size = Vector2(FLT_WIDE, 0.0)
	_put_left(nodMenu)
	(nodMenu.get_child(0) as VBoxContainer).add_theme_constant_override("separation", 16)
	_fill_menu()


## Again when a save was named or deleted.
func _fill_menu() -> void:
	var nodColumn: VBoxContainer = nodMenu.get_child(0) as VBoxContainer
	for nodOld: Node in nodColumn.get_children():
		nodColumn.remove_child(nodOld)
		nodOld.queue_free()
	nodColumn.add_child(Ui.title("BubbleCity", 58))
	var nodSub: Label = Ui.text("An endless city, all night long.", 20)
	nodSub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodColumn.add_child(nodSub)
	var bolSaved: bool = not arrSaved.is_empty()
	if bolSaved:
		nodColumn.add_child(Ui.block(SavesMenu.make_words(arrSaved[0])))
	nodStart = Ui.main_button("Continue" if bolSaved else "Play", (func() -> void: _continue(arrSaved[0])) if bolSaved else _start_new, 74.0)
	nodColumn.add_child(nodStart)
	nodStartWords = Ui.soft("")
	nodStartWords.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodColumn.add_child(nodStartWords)
	if bolSaved:
		nodColumn.add_child(Ui.side_button("Your saves (%d)" % arrSaved.size(), func() -> void:
			_hide_cards()
			nodSaves.open(), 56.0))
	nodColumn.add_child(Ui.side_button("New game" if bolSaved else "New game with options", _show_new_game, 56.0))
	var nodButtons: HBoxContainer = HBoxContainer.new()
	nodButtons.add_theme_constant_override("separation", 14)
	nodButtons.add_child(Ui.side_button("Options", func() -> void:
		_hide_cards()
		nodOptions.show()))
	if not OS.has_feature("web"): # A page can't close itself.
		nodButtons.add_child(Ui.side_button("Quit", func() -> void: get_tree().quit()))
	nodColumn.add_child(nodButtons)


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
	for nodCard: Control in [nodMenu, nodNewGame, nodMaps, nodNewMap, nodSaves, nodOptions] as Array[Control]:
		nodCard.hide()


func _show_menu() -> void:
	_hide_cards()
	nodMenu.show()
	if not arrSaved.is_empty():
		nodStartWords.text = "Pick your vehicle, then out for the next shift"
	else:
		var strPlace: String = "%s, city number %d" % [MapsMenu.region_name(GameSettings.intRegionPreset), GameSettings.intCitySeed]
		nodStartWords.text = ("Explores %s" if NewGameMenu.exploring() else "Starts night 1 in %s") % strPlace
	nodStart.grab_focus.call_deferred()


func _show_new_game() -> void:
	_hide_cards()
	nodNewGame.open()


## Change map, looking at this one.
func _show_map(intMap: int, intSeed: int) -> void:
	_hide_cards()
	nodMaps.open(intMap, intSeed)


func _edit_terrain(intMap: int, intSeed: int) -> void:
	GameSettings.save_settings()
	TerrainEditor.open(get_tree(), intMap, intSeed)


## Carries on in one of the saved cities.
func _continue(dicSave: Dictionary) -> void:
	if SavedGame.apply(int(dicSave["region_preset"]), int(dicSave["city"])):
		SavedGame.bolContinue = true
		start_pressed.emit()


func _start_new() -> void:
	SavedGame.bolContinue = false
	GameSettings.save_settings()
	start_pressed.emit()


func _unhandled_input(evInput: InputEvent) -> void:
	if not visible or nodMenu.visible or not (evInput.is_action_pressed("city_pause") or evInput.is_action_pressed("ui_cancel")):
		return
	get_viewport().set_input_as_handled()
	if nodMaps.visible:
		nodMaps.closed.emit()
	elif nodNewMap.visible:
		nodNewMap.leave()
	elif nodNewGame.visible:
		nodNewGame.closed.emit()
	elif nodSaves.visible:
		nodSaves.closed.emit()
	else:
		nodOptions.closed.emit()
