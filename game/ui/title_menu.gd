class_name TitleMenu
extends Control
## The title screen card, over the empty city ground at night: pick the city's seed (it stays
## as it was last set, 1 to begin with; Previous brings back the one before), the time of
## night (CityNight.ARR_TITLE_ORDER; the view behind eases to it), the weather and the region preset, then Start. Continue is there once a game has been saved (SavedGame). Options opens the settings card. Adapted from SolarPunkGlider's title menu
## (desktop only).

signal start_pressed

var nodMenu: PanelContainer
var nodOptions: OptionsMenu
var nodSeedBox: SpinBox
var nodStart: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Ui.theme()
	nodMenu = Ui.card(self, 0.78)
	var nodColumn: VBoxContainer = nodMenu.get_child(0) as VBoxContainer
	nodColumn.add_child(Ui.title("BubbleCity", 58))
	var nodSub: Label = Ui.text("An endless city, all night long.", 20)
	nodSub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodColumn.add_child(nodSub)
	var nodSeedRow: HBoxContainer = HBoxContainer.new()
	nodSeedRow.add_theme_constant_override("separation", 10)
	nodSeedBox = SpinBox.new()
	nodSeedBox.min_value = 0
	nodSeedBox.max_value = GameSettings.INT_MAX_SEED
	nodSeedBox.value = GameSettings.intCitySeed
	nodSeedBox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodSeedBox.value_changed.connect(func(fltValue: float) -> void: GameSettings.intCitySeed = int(fltValue))
	nodSeedRow.add_child(nodSeedBox)
	nodSeedRow.add_child(Ui.button("Now", func() -> void: nodSeedBox.value = GameSettings.time_seed()))
	if GameSettings.intPreviousSeed >= 0:
		var nodPrevious: Button = Ui.button("Previous", func() -> void: nodSeedBox.value = GameSettings.intPreviousSeed)
		nodPrevious.tooltip_text = "The seed before this one: %d" % GameSettings.intPreviousSeed
		nodSeedRow.add_child(nodPrevious)
	nodSeedRow.add_child(Ui.button("Random", func() -> void: nodSeedBox.value = randi() % 100000))
	nodColumn.add_child(Ui.row("City seed", nodSeedRow, 160.0))
	var arrTimes: Array[String] = []
	for intTime: int in CityNight.ARR_TITLE_ORDER:
		arrTimes.append(CityNight.STR_TIME_NAMES[intTime])
	nodColumn.add_child(Ui.row("Time", Ui.options(arrTimes, CityNight.ARR_TITLE_ORDER.find(GameSettings.intTimeOfNight),
		func(intIndex: int) -> void: GameSettings.intTimeOfNight = CityNight.ARR_TITLE_ORDER[intIndex]), 160.0))
	nodColumn.add_child(Ui.row("Weather", Ui.options(CityWeather.STR_CHOICE_NAMES, GameSettings.intWeather,
		func(intIndex: int) -> void: GameSettings.intWeather = intIndex), 160.0))
	nodColumn.add_child(Ui.row("Region", Ui.options(CityRegionPreset.STR_PRESET_NAMES, GameSettings.intRegionPreset,
		func(intIndex: int) -> void: GameSettings.intRegionPreset = intIndex), 160.0))
	nodColumn.add_child(Ui.row("Big loops", Ui.options(["Off", "Highways", "Walls"], GameSettings.intRouteKind,
		func(intIndex: int) -> void: GameSettings.intRouteKind = intIndex), 160.0))
	nodColumn.add_child(Ui.row("Subway", Ui.options(["Off", "On"], 1 if GameSettings.bolSubway else 0,
		func(intIndex: int) -> void: GameSettings.bolSubway = intIndex == 1), 160.0))
	nodColumn.add_child(Ui.row("Sewers", Ui.options(["Off", "On"], 1 if GameSettings.bolSewers else 0,
		func(intIndex: int) -> void: GameSettings.bolSewers = intIndex == 1), 160.0))
	if SavedGame.exists():
		var nodContinue: Button = Ui.button("Continue: %s" % SavedGame.text(NightSettings.load_shared()), func() -> void:
			if SavedGame.apply():
				SavedGame.bolContinue = true
				start_pressed.emit(), 52.0)
		nodContinue.add_theme_font_size_override("font_size", 18)
		nodColumn.add_child(nodContinue)
	nodStart = Ui.button("Start" if not SavedGame.exists() else "Start a new game", func() -> void:
		SavedGame.bolContinue = false
		GameSettings.save_settings()
		start_pressed.emit(), 60.0)
	nodColumn.add_child(nodStart)
	var nodButtons: HBoxContainer = HBoxContainer.new()
	nodButtons.add_theme_constant_override("separation", 12)
	var nodOptionsButton: Button = Ui.button("Options", _show_options, 46.0)
	nodOptionsButton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodButtons.add_child(nodOptionsButton)
	var nodQuit: Button = Ui.button("Quit", func() -> void: get_tree().quit(), 46.0)
	nodQuit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodButtons.add_child(nodQuit)
	nodColumn.add_child(nodButtons)
	nodColumn.add_child(Ui.text("W A S D fly · E / Q up and down · Shift fast\nMouse wheel slower / faster · Right mouse (or Tab) to look · Esc menu\nB borders · T teleport · 1 / 2 / 3 jump 10 / 100 / 1000 km · F3 overlay", 15))
	nodMenu.custom_minimum_size = Vector2(620, 0)
	# On the left, leaving the right for the view.
	nodMenu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 48)
	nodMenu.grow_horizontal = Control.GROW_DIRECTION_END

	nodOptions = OptionsMenu.new()
	nodOptions.visible = false
	add_child(nodOptions)
	nodOptions.closed.connect(func() -> void:
		nodOptions.visible = false
		nodMenu.visible = true
		nodStart.grab_focus())
	visibility_changed.connect(func() -> void:
		if visible:
			nodStart.grab_focus.call_deferred())
	nodStart.grab_focus.call_deferred()


func _show_options() -> void:
	nodMenu.visible = false
	nodOptions.visible = true


func _unhandled_input(evInput: InputEvent) -> void:
	if visible and evInput.is_action_pressed("city_pause") and nodOptions.visible:
		get_viewport().set_input_as_handled()
		nodOptions.closed.emit()
