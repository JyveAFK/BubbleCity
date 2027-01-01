class_name TerrainPanel
extends PanelContainer
## The terrain editor's column on the right: starting points, a slider for each of LandValues.DIC_SLIDERS, what the land is like now,
## a second page to put pits, mounds, canyons and mesas on it (ShapesPanel), "Show the city", and saving under a name of your own. It only shows and asks; TerrainEditor does the work.

signal changed(dicValues: Dictionary[String, float])
signal city_pressed
signal save_pressed(bolNew: bool, strName: String)
signal back_pressed
signal page_shown

const FLT_WIDE: float = 440.0

var dicValues: Dictionary[String, float] = {}
## The map as the game has it.
var dicPlain: Dictionary[String, float] = {}
var dicSliders: Dictionary[String, HSlider] = {}
var dicWords: Dictionary[String, Label] = {}
var nodPages: GridContainer
var nodHills: VBoxContainer = VBoxContainer.new()
var nodShapes: ShapesPanel = ShapesPanel.new()
var strNoMountainsYet: String = ""
var nodName: Label
var nodAbout: Label
var nodLand: Label
var nodCity: Button
var nodBar: ProgressBar
var nodSaveName: LineEdit
var nodSaveNew: Button
var nodSaveOver: Button
var nodSaved: Label


## resPreset: the game's map this one is made from. strNoMountains: how to get mountains, for a map without.
func setup(resPreset: CityRegionPreset, dicNow: Dictionary[String, float], strNoMountains: String) -> void:
	strNoMountainsYet = strNoMountains
	dicPlain = LandValues.read(resPreset)
	dicValues = dicNow.duplicate()
	theme = Ui.theme()
	var resCard: StyleBoxFlat = Ui.card_style(0.9)
	resCard.set_content_margin_all(12)
	add_theme_stylebox_override("panel", resCard)
	custom_minimum_size.x = FLT_WIDE
	set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE, Control.PRESET_MODE_MINSIZE, 16)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var nodScroll: ScrollContainer = ScrollContainer.new()
	nodScroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nodScroll.follow_focus = true
	add_child(nodScroll)
	var nodMargin: MarginContainer = MarginContainer.new()
	nodMargin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for strSide: String in ["left", "right", "top", "bottom"] as Array[String]:
		nodMargin.add_theme_constant_override("margin_" + strSide, 6)
	nodScroll.add_child(nodMargin)
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.add_theme_constant_override("separation", 5)
	nodMargin.add_child(nodColumn)
	_make_top(nodColumn)
	nodPages = Ui.picks(["Hills and roads", "Pits and mesas"] as Array[String], 0, show_page, 0, 40.0, 18)
	nodColumn.add_child(nodPages)
	nodHills.add_theme_constant_override("separation", 5)
	nodColumn.add_child(nodHills)
	_make_starts()
	for strValue: String in LandValues.DIC_SLIDERS:
		if not ShapesPanel.ARR_WILD.has(strValue):
			_make_slider(nodHills, strValue)
	nodColumn.add_child(nodShapes)
	nodShapes.setup(dicValues, LandValues.has_open_country(resPreset))
	nodShapes.changed.connect(func(_dicNow: Dictionary[String, float]) -> void: changed.emit(dicValues))
	nodShapes.hide()
	nodLand = Ui.soft("Shaping the land...", 15)
	nodLand.custom_minimum_size.y = 62.0
	nodColumn.add_child(nodLand)
	nodBar = ProgressBar.new()
	nodBar.max_value = 1.0
	nodBar.show_percentage = false
	nodBar.custom_minimum_size.y = 8.0
	nodBar.modulate.a = 0.0
	nodColumn.add_child(nodBar)
	nodCity = Ui.main_button("Show the city", func() -> void: city_pressed.emit(), 52.0)
	nodCity.add_theme_font_size_override("font_size", 24)
	nodColumn.add_child(nodCity)
	_make_saving(nodColumn)


func _make_top(nodColumn: VBoxContainer) -> void:
	var nodTop: HBoxContainer = HBoxContainer.new()
	nodTop.add_theme_constant_override("separation", 12)
	nodColumn.add_child(nodTop)
	nodName = Ui.text("", 24)
	nodName.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nodName.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodTop.add_child(nodName)
	var nodBack: Button = Ui.side_button("Back", func() -> void: back_pressed.emit(), 42.0)
	nodBack.size_flags_horizontal = Control.SIZE_FILL
	nodTop.add_child(nodBack)
	nodAbout = Ui.soft("", 15)
	nodColumn.add_child(nodAbout)


## 0 the hills, 1 the pits and mesas.
func show_page(intPage: int) -> void:
	nodHills.visible = intPage == 0
	nodShapes.visible = intPage == 1
	for intPick: int in nodPages.get_child_count():
		(nodPages.get_child(intPick) as Button).set_pressed_no_signal(intPick == intPage)
	nodShapes.show_picked()
	page_shown.emit()


func _make_starts() -> void:
	var nodStarts: HBoxContainer = HBoxContainer.new()
	nodStarts.add_theme_constant_override("separation", 10)
	nodHills.add_child(nodStarts)
	nodStarts.add_child(Ui.text("Start from", 17))
	var nodPlain: Button = Ui.side_button("As it is", func() -> void: _start_from({}), 40.0, 8.0)
	var nodSteep: Button = Ui.side_button("San Francisco", func() -> void: _start_from(LandValues.DIC_SAN_FRANCISCO), 40.0, 8.0)
	for nodStart: Button in [nodPlain, nodSteep] as Array[Button]:
		nodStart.add_theme_font_size_override("font_size", 18)
		nodStarts.add_child(nodStart)


func _make_slider(nodColumn: VBoxContainer, strValue: String) -> void:
	var arrAbout: Array = LandValues.DIC_SLIDERS[strValue]
	var bolThere: bool = dicValues.has(strValue)
	var nodBox: VBoxContainer = VBoxContainer.new()
	nodBox.add_theme_constant_override("separation", 0)
	nodBox.tooltip_text = arrAbout[4]
	nodColumn.add_child(nodBox)
	var nodTop: HBoxContainer = HBoxContainer.new()
	nodBox.add_child(nodTop)
	var nodWhat: Label = Ui.text(arrAbout[0], 18)
	nodWhat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodTop.add_child(nodWhat)
	var nodValue: Label = Ui.text(LandValues.text(strValue, dicValues[strValue]) if bolThere else "No mountains yet", 18)
	nodTop.add_child(nodValue)
	dicWords[strValue] = nodValue
	if not bolThere:
		nodWhat.add_theme_color_override("font_color", Ui.COL_SOFT)
		nodValue.add_theme_color_override("font_color", Ui.COL_SOFT)
		nodBox.add_child(Ui.soft(strNoMountainsYet, 15))
		return
	var nodSlider: HSlider = Ui.slider(dicValues[strValue], arrAbout[1], arrAbout[2], arrAbout[3], _on_slider.bind(strValue))
	nodSlider.custom_minimum_size.y = 22.0
	nodSlider.tooltip_text = arrAbout[4]
	nodSlider.scrollable = false # The wheel moves the column, or sets how fast you fly.
	nodBox.add_child(nodSlider)
	dicSliders[strValue] = nodSlider


func _make_saving(nodColumn: VBoxContainer) -> void:
	nodSaveName = LineEdit.new()
	nodSaveName.placeholder_text = "Name for your map"
	nodSaveName.max_length = OwnMaps.INT_NAME_LONG
	nodSaveName.custom_minimum_size.y = 40.0
	nodSaveName.select_all_on_focus = true
	nodSaveName.add_theme_font_size_override("font_size", 19)
	nodSaveName.add_theme_stylebox_override("normal", Ui.button_box(Ui.COL_CARD, Ui.COL_LINE, 2, 12.0))
	nodSaveName.text_submitted.connect(func(_strText: String) -> void:
		if not nodSaveNew.disabled:
			save_pressed.emit(true, nodSaveName.text))
	nodColumn.add_child(nodSaveName)
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 10)
	nodColumn.add_child(nodRow)
	nodSaveNew = Ui.side_button("Save as a new map", func() -> void: save_pressed.emit(true, nodSaveName.text), 42.0, 8.0)
	nodSaveOver = Ui.side_button("Save changes", func() -> void: save_pressed.emit(false, ""), 42.0, 8.0)
	for nodSave: Button in [nodSaveNew, nodSaveOver] as Array[Button]:
		nodSave.add_theme_font_size_override("font_size", 18)
		nodSave.add_theme_stylebox_override("disabled", Ui.button_box(Color(Ui.COL_BLOCK, 0.4), Color(Ui.COL_LINE, 0.4), 2, 8.0))
		nodRow.add_child(nodSave)
	nodSaved = Ui.soft("", 15)
	nodColumn.add_child(nodSaved)


func _on_slider(fltValue: float, strValue: String) -> void:
	dicValues[strValue] = fltValue
	dicWords[strValue].text = LandValues.text(strValue, fltValue)
	changed.emit(dicValues)


## The game's map with these values on it.
func _start_from(dicStart: Dictionary[String, float]) -> void:
	for strValue: String in dicSliders:
		dicSliders[strValue].set_value_no_signal(dicStart.get(strValue, dicPlain[strValue]))
		dicValues[strValue] = float(dicStart.get(strValue, dicPlain[strValue]))
		dicWords[strValue].text = LandValues.text(strValue, dicValues[strValue])
	changed.emit(dicValues)


# ---------------------------------------------------------------- what it says

## strFrom: the name of the game's map that a map of yours is made from, or "".
func show_map(strMap: String, intSeed: int, strFrom: String) -> void:
	nodName.text = strMap
	nodAbout.text = "%sCity number %d. Fly: W A S D, E up, Q down, Shift or the wheel faster. Right mouse button: look round." % [
		"Made from %s. " % strFrom if strFrom != "" else "", intSeed]
	if nodSaveName.text == "" or strFrom != "":
		nodSaveName.text = OwnMaps.free_name("Hilly %s" % strMap if strFrom == "" else strMap)


## bolChanged: not as the map is now. bolOwn: it is a map of yours, with intGames saved games on it.
func show_saving(bolChanged: bool, bolOwn: bool, intGames: int) -> void:
	nodSaveNew.disabled = not bolChanged
	nodSaveOver.visible = bolOwn
	nodSaveOver.disabled = not bolChanged or intGames > 0
	if not bolChanged:
		nodSaved.text = "Nothing changed yet."
	elif bolOwn and intGames > 0:
		nodSaved.text = "You have a saved game on this map, so it stays as it is. Save this as a new map instead."
	else:
		nodSaved.text = "Not saved yet. A new map leaves the one you started from as it is."


func say_saved(strWords: String) -> void:
	nodSaved.text = strWords


func say_land(fltHighest: float, fltSteepest: float, fltShare: float) -> void:
	nodLand.text = "Highest ground round here %d m. Steepest main road %d%%; %d%% of the main roads are steeper than %d%%, drawn striped." % [
		roundi(fltHighest), roundi(fltSteepest * 100.0), roundi(fltShare * 100.0), roundi(LandPreview.FLT_STEEP * 100.0)]


func say_city(strWords: String, fltDone: float, bolBusy: bool) -> void:
	nodLand.text = strWords
	nodBar.value = fltDone
	nodBar.modulate.a = 1.0 if bolBusy else 0.0
	nodCity.text = "Stop building" if bolBusy else "Back to the bare land"


func city_gone() -> void:
	nodBar.modulate.a = 0.0
	nodCity.text = "Show the city"
