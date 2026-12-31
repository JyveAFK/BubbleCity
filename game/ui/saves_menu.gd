class_name SavesMenu
extends PanelContainer
## The title's card of the saved games (SavedGame), map by map: pick a map on the left and every save on it is on the
## right, the one played last first, to carry on with, name or delete (after a warning). make_words is a saved game in a few
## words, for over the title's Continue.
##
## Drop it in: make one, call open() and listen for its signals.

signal closed
signal picked(dicSave: Dictionary)
## A save was named or deleted.
signal changed

const VC2_CARD: Vector2 = Vector2(1504.0, 804.0)
const FLT_MAPS: float = 430.0
const FLT_BUTTONS: float = 250.0
const VC2_PICTURE: Vector2 = Vector2(162.0, 108.0)
## More of a save's vehicles than this are only counted.
const INT_NAMED: int = 4
const STR_MONTHS: Array[String] = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

## From SavedGame.list.
var arrSaved: Array[Dictionary] = []
## The map looked at, as in CityRegionPreset.STR_PRESET_PATHS.
var intLook: int = 0
## The save being named (SavedGame.path_of), or "".
var strNaming: String = ""
var dicMaps: Dictionary[int, Button] = {}
var dicCounts: Dictionary[int, Label] = {}
var nodMaps: VBoxContainer
var nodMapName: Label
var nodAbout: Label
var nodRows: VBoxContainer
var nodScrollRows: ScrollContainer
var nodConfirm: ConfirmPopup


func _ready() -> void:
	add_theme_stylebox_override("panel", Ui.card_style(0.94))
	custom_minimum_size = VC2_CARD
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.add_theme_constant_override("separation", 18)
	add_child(nodColumn)
	var nodTop: HBoxContainer = HBoxContainer.new()
	nodTop.add_child(Ui.title("Your saves", 38))
	nodTop.add_spacer(false)
	var nodBack: Button = Ui.side_button("Back", func() -> void: closed.emit(), 48.0)
	nodBack.size_flags_horizontal = Control.SIZE_FILL
	nodBack.custom_minimum_size.x = 100.0
	nodTop.add_child(nodBack)
	nodColumn.add_child(nodTop)
	var nodSides: HBoxContainer = HBoxContainer.new()
	nodSides.add_theme_constant_override("separation", 28)
	nodSides.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodColumn.add_child(nodSides)
	nodMaps = _make_scroll(nodSides, 10)
	(nodMaps.get_parent().get_parent() as Control).custom_minimum_size.x = FLT_MAPS
	_fill_maps()
	var nodRight: VBoxContainer = VBoxContainer.new()
	nodRight.add_theme_constant_override("separation", 6)
	nodRight.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodSides.add_child(nodRight)
	nodMapName = Ui.text("", 28)
	nodRight.add_child(nodMapName)
	nodAbout = Ui.soft("", 18)
	nodRight.add_child(nodAbout)
	nodRows = _make_scroll(nodRight, 12)
	nodScrollRows = nodRows.get_parent().get_parent() as ScrollContainer
	nodScrollRows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodConfirm = ConfirmPopup.new()
	nodConfirm.top_level = true # Over the whole screen, not laid out in this card.
	add_child(nodConfirm)


## A column that scrolls, with room for the edge round the button that has the focus.
func _make_scroll(nodInto: Control, intGap: int) -> VBoxContainer:
	var nodScroll: ScrollContainer = ScrollContainer.new()
	nodScroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nodScroll.follow_focus = true
	nodInto.add_child(nodScroll)
	var nodMargin: MarginContainer = MarginContainer.new()
	nodMargin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for strSide: String in ["left", "right", "top", "bottom"] as Array[String]:
		nodMargin.add_theme_constant_override("margin_" + strSide, 8)
	nodScroll.add_child(nodMargin)
	var nodList: VBoxContainer = VBoxContainer.new()
	nodList.add_theme_constant_override("separation", intGap)
	nodMargin.add_child(nodList)
	return nodList


## Again when your own maps (OwnMaps) have changed.
func _fill_maps() -> void:
	for nodOld: Node in nodMaps.get_children():
		nodMaps.remove_child(nodOld)
		nodOld.queue_free()
	dicMaps.clear()
	dicCounts.clear()
	var objGroup: ButtonGroup = ButtonGroup.new()
	for intPreset: int in MapsMenu.listed():
		nodMaps.add_child(_make_map(intPreset, objGroup))


func _make_map(intPreset: int, objGroup: ButtonGroup) -> Button:
	var nodMap: Button = Ui.side_button("", _look_at.bind(intPreset), 88.0)
	nodMap.toggle_mode = true
	nodMap.button_group = objGroup
	var resPicked: StyleBoxFlat = Ui.box(Ui.COL_BLOCK.lightened(0.12), Ui.COL_ACCENT, 5, 8.0)
	nodMap.add_theme_stylebox_override("pressed", resPicked)
	nodMap.add_theme_stylebox_override("hover_pressed", resPicked)
	var nodWords: VBoxContainer = VBoxContainer.new()
	nodWords.alignment = BoxContainer.ALIGNMENT_CENTER
	nodWords.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodMap.add_child(nodWords)
	nodWords.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 18)
	nodWords.add_child(Ui.text(MapsMenu.region_name(intPreset), 23))
	dicCounts[intPreset] = Ui.soft("")
	nodWords.add_child(dicCounts[intPreset])
	dicMaps[intPreset] = nodMap
	return nodMap


## Shows it with the map played last.
func open() -> void:
	arrSaved = SavedGame.list()
	strNaming = ""
	if MapsMenu.listed() != dicMaps.keys():
		_fill_maps()
	if not arrSaved.is_empty():
		intLook = MapsMenu.shown_preset(int(arrSaved[0]["region_preset"]))
	elif not dicMaps.has(intLook):
		intLook = dicMaps.keys()[0]
	show()
	_refresh()
	nodScrollRows.scroll_vertical = 0
	_focus_first()


func _look_at(intPreset: int) -> void:
	intLook = intPreset
	strNaming = ""
	_refresh()
	nodScrollRows.scroll_vertical = 0


func _saves_on(intPreset: int) -> Array[Dictionary]:
	return arrSaved.filter(func(dicSave: Dictionary) -> bool: return MapsMenu.shown_preset(int(dicSave["region_preset"])) == intPreset)


func _refresh() -> void:
	for intPreset: int in dicMaps:
		dicMaps[intPreset].set_pressed_no_signal(intPreset == intLook)
		dicCounts[intPreset].text = _count_text(_saves_on(intPreset).size())
	var arrHere: Array[Dictionary] = _saves_on(intLook)
	nodMapName.text = "%s: %s" % [MapsMenu.region_name(intLook), _count_text(arrHere.size()).to_lower()]
	if arrHere.is_empty():
		nodAbout.text = "Start a new game with night shifts on this map, and it is saved here at the first break."
	else:
		nodAbout.text = "One for each city number. Each keeps its own nights, credits, vehicles and standing with the factions."
	for nodOld: Node in nodRows.get_children():
		nodRows.remove_child(nodOld)
		nodOld.queue_free()
	for dicSave: Dictionary in arrHere:
		nodRows.add_child(_make_save(dicSave))


static func _count_text(intSaves: int) -> String:
	return "No saves" if intSaves == 0 else "1 save" if intSaves == 1 else "%d saves" % intSaves


## To the first save's Continue, or to the map if it has none.
func _focus_first() -> void:
	var nodFirst: Button = dicMaps[intLook]
	if nodRows.get_child_count() > 0:
		nodFirst = nodRows.get_child(0).find_child("Continue", true, false) as Button
	_focus(nodFirst)


## A frame later: until the rows are laid out, the list would scroll to the wrong one.
func _focus(nodWhich: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(nodWhich) and nodWhich.is_visible_in_tree():
		nodWhich.grab_focus()


# ---------------------------------------------------------------- one save

func _make_save(dicSave: Dictionary) -> Control:
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 18)
	nodRow.add_child(_make_picture(dicSave))
	var nodWords: VBoxContainer = VBoxContainer.new()
	nodWords.alignment = BoxContainer.ALIGNMENT_CENTER
	nodWords.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodRow.add_child(nodWords)
	var nodButtons: VBoxContainer = VBoxContainer.new()
	nodButtons.alignment = BoxContainer.ALIGNMENT_CENTER
	nodButtons.add_theme_constant_override("separation", 12)
	nodButtons.custom_minimum_size.x = FLT_BUTTONS
	nodRow.add_child(nodButtons)
	var nodPair: HBoxContainer = HBoxContainer.new()
	nodPair.add_theme_constant_override("separation", 12)
	if strNaming == _path(dicSave):
		var nodName: LineEdit = _make_name_field(dicSave)
		nodWords.add_child(nodName)
		_focus(nodName)
		nodPair.add_child(Ui.side_button("Keep name", func() -> void: _name_save(dicSave, nodName.text), 48.0, 8.0))
		nodPair.add_child(Ui.side_button("Cancel", _stop_naming, 48.0, 8.0))
	else:
		var nodTitle: Label = Ui.text(_title_of(dicSave), 26)
		nodTitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nodWords.add_child(nodTitle)
		var nodContinue: Button = Ui.side_button("Continue", func() -> void: picked.emit(dicSave), 52.0)
		nodContinue.name = "Continue"
		nodButtons.add_child(nodContinue)
		var nodRename: Button = Ui.side_button("Rename", func() -> void:
			strNaming = _path(dicSave)
			_refresh(), 46.0, 8.0)
		nodRename.name = "Rename"
		nodPair.add_child(nodRename)
		nodPair.add_child(Ui.side_button("Delete", _ask_delete.bind(dicSave), 46.0, 8.0))
	nodButtons.add_child(nodPair)
	nodWords.add_child(Ui.text(_night_text(dicSave), 19))
	nodWords.add_child(Ui.text("%d credits%s" % [int(dicSave["credits"]), ", city number %d" % int(dicSave["city"]) if str(dicSave["name"]) != "" else ""], 19))
	nodWords.add_child(Ui.soft(_vehicles_text(dicSave["kit"])))
	if int(dicSave["saved_at"]) > 0:
		nodWords.add_child(Ui.soft("Saved %s" % _day_text(int(dicSave["saved_at"]))))
	return Ui.block(nodRow)


func _make_name_field(dicSave: Dictionary) -> LineEdit:
	var nodName: LineEdit = LineEdit.new()
	nodName.text = str(dicSave["name"])
	nodName.placeholder_text = "City number %d" % int(dicSave["city"])
	nodName.max_length = SavedGame.INT_NAME_LONG
	nodName.select_all_on_focus = true
	nodName.custom_minimum_size.y = 46.0
	nodName.add_theme_stylebox_override("normal", Ui.button_box(Ui.COL_CARD, Ui.COL_LINE, 2, 12.0))
	nodName.text_submitted.connect(func(strText: String) -> void: _name_save(dicSave, strText))
	return nodName


func _name_save(dicSave: Dictionary, strText: String) -> void:
	var bolDone: bool = SavedGame.rename(int(dicSave["region_preset"]), int(dicSave["city"]), strText)
	arrSaved = SavedGame.list()
	_stop_naming()
	if bolDone:
		changed.emit()
	else:
		nodAbout.text = "The name could not be saved."


## Back to the save's own words, with the focus on its Rename.
func _stop_naming() -> void:
	var strWas: String = strNaming
	strNaming = ""
	_refresh()
	var arrHere: Array[Dictionary] = _saves_on(intLook)
	for intI: int in arrHere.size():
		if _path(arrHere[intI]) == strWas:
			_focus(nodRows.get_child(intI).find_child("Rename", true, false) as Button)


func _ask_delete(dicSave: Dictionary) -> void:
	var strWhat: String = "%s, city number %d: night %d, %d credits and everything you own there.\nThis can't be undone." % [
		MapsMenu.region_name(int(dicSave["region_preset"])), int(dicSave["city"]), int(dicSave["night"]) + 1, int(dicSave["credits"])]
	var nodAsked: Control = get_viewport().gui_get_focus_owner()
	if not await nodConfirm.ask("Delete %s?" % _title_of(dicSave), strWhat, "Delete it", "Keep it"):
		_focus(nodAsked)
		return
	var bolDone: bool = SavedGame.delete(int(dicSave["region_preset"]), int(dicSave["city"]))
	arrSaved = SavedGame.list()
	strNaming = ""
	_refresh()
	_focus_first()
	if bolDone:
		changed.emit()
	else:
		nodAbout.text = "The save could not be deleted."


## Esc or pad B while naming only stops that. Before the field sees it, which would only stop the typing.
func _input(evInput: InputEvent) -> void:
	if is_visible_in_tree() and strNaming != "" and not nodConfirm.visible and evInput.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_stop_naming()


# ---------------------------------------------------------------- in words

## A saved game in a few words, with a picture of its map.
static func make_words(dicSave: Dictionary) -> Control:
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 18)
	nodRow.add_child(_make_picture(dicSave))
	var nodWords: VBoxContainer = VBoxContainer.new()
	nodWords.alignment = BoxContainer.ALIGNMENT_CENTER
	nodWords.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodRow.add_child(nodWords)
	if str(dicSave["name"]) != "":
		var nodTitle: Label = Ui.text(str(dicSave["name"]), 26)
		nodTitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nodWords.add_child(nodTitle)
	nodWords.add_child(Ui.text(_night_text(dicSave), 22))
	nodWords.add_child(Ui.text("%s, city number %d" % [MapsMenu.region_name(int(dicSave["region_preset"])), int(dicSave["city"])], 19))
	var strVehicle: String = CourierKit.last_name(dicSave["kit"])
	nodWords.add_child(Ui.soft("%d credits%s" % [int(dicSave["credits"]), ", last out with the %s" % strVehicle if strVehicle != "" else ""], 19))
	return nodRow


static func _make_picture(dicSave: Dictionary) -> RegionPicture:
	var nodPicture: RegionPicture = RegionPicture.new()
	nodPicture.custom_minimum_size = VC2_PICTURE
	nodPicture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nodPicture.show_region(MapsMenu.shown_preset(int(dicSave["region_preset"])), int(dicSave["city"]))
	return nodPicture


static func _path(dicSave: Dictionary) -> String:
	return SavedGame.path_of(int(dicSave["region_preset"]), int(dicSave["city"]))


## Your name for it, or its city number.
static func _title_of(dicSave: Dictionary) -> String:
	return str(dicSave["name"]) if str(dicSave["name"]) != "" else "City number %d" % int(dicSave["city"])


## The shift that comes next: "Night 2, shift 3 of 3, 3:00 am".
static func _night_text(dicSave: Dictionary) -> String:
	var resNight: NightSettings = NightSettings.load_shared()
	var intShift: int = clampi(int(dicSave["shift"]), 0, resNight.intShifts - 1)
	return "Night %d, shift %d of %d, %s" % [int(dicSave["night"]) + 1, intShift + 1, resNight.intShifts,
		NightSettings.watch_text(resNight.hour_at(float(intShift) / float(resNight.intShifts)))]


static func _vehicles_text(dicKit: Dictionary) -> String:
	var pckNames: PackedStringArray = CourierKit.vehicle_names(dicKit)
	if pckNames.is_empty():
		return "No vehicles bought yet"
	var strNamed: String = ", ".join(pckNames.slice(0, INT_NAMED))
	if pckNames.size() > INT_NAMED:
		strNamed += " and %d more" % (pckNames.size() - INT_NAMED)
	return "%s: %s" % ["1 vehicle" if pckNames.size() == 1 else "%d vehicles" % pckNames.size(), strNamed]


## By this machine's own clock: "29 Dec 2026, 21:40".
static func _day_text(intUnix: int) -> String:
	var dicDay: Dictionary = Time.get_datetime_dict_from_unix_time(intUnix + int(Time.get_time_zone_from_system()["bias"]) * 60)
	return "%d %s %d, %02d:%02d" % [int(dicDay["day"]), STR_MONTHS[int(dicDay["month"]) - 1], int(dicDay["year"]), int(dicDay["hour"]), int(dicDay["minute"])]
