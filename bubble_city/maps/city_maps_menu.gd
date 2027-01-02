class_name CityMapsMenu
extends PanelContainer
## The card to pick a map on: the regions with a picture of each, and for the one looked at a bigger picture and its city number (the seed).
## "Edit terrain live" asks for the terrain editor (TerrainEditor) on the one looked at; the maps you save there (OwnMaps) are on the list too.
## "New map" asks for one from scratch (CityNewMapMenu), and "Edit layout" changes what such a map has each way. A map of yours can be deleted
## here, or saved as a file and opened in another project that has the city: each keeps its own maps.
##
## Drop it in: make one, call open() and listen for its signals. Only "Use this map" changes anything (CityOptions). What a game adds, such as its
## saved games, it adds in the functions under "what a game adds"; CityStartMenu is the city's own way in. The names come from
## CityRegionPreset.STR_PRESET_NAMES, so a new region there shows here by itself.

signal closed
signal used
## Edit the terrain of this map in this city.
signal edit_pressed(intMap: int, intSeed: int)
## Make a map from scratch, or change the layout of one (intMap; 0: a new one). bolCopy: as another map, leaving that one as it is.
signal new_pressed(intMap: int, intSeed: int, bolCopy: bool)

const VC2_CARD: Vector2 = Vector2(1504.0, 804.0)
## How wide the words in front of a row are.
const FLT_LABEL: float = 124.0
## The list's pictures, and the big one.
const VC2_SMALL: Vector2 = Vector2(150.0, 100.0)
const VC2_BIG: Vector2 = Vector2(282.0, 188.0)
## The highest city number you can type.
const INT_MAX_SEED: int = 99999999
## A map saved as a file.
const STR_FILE_KIND: String = "citymap"

var intLook: int = 0
var dicRows: Dictionary[int, Button] = {}
var dicTags: Dictionary[int, Label] = {}
var dicPictures: Dictionary[int, RegionPicture] = {}
var nodBack: Button
var nodBig: RegionPicture
var nodName: Label
## What the game has to say about the city looked at, or what became of a file.
var nodSaved: Label
var nodAbout: Label
var nodSeed: SpinBox
var nodPrevious: Button
var nodGrid: GridContainer
var nodDelete: Button
var nodLayout: Button
var nodToFile: Button
var nodUse: Button
var nodConfirm: ConfirmPopup
## What became of a file just now; gone at the next change.
var strSaid: String = ""
## Asks where a map's file is or goes; made the first time it is wanted.
var nodFiles: FileDialog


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
	nodColumn.add_child(nodTop)
	var nodTitle: Label = Ui.title(_title_words(), 38)
	nodTop.add_child(nodTitle)
	nodTop.add_spacer(false)
	nodTop.add_theme_constant_override("separation", 14)
	var nodNew: Button = Ui.side_button("New map", func() -> void:
		nodSeed.apply()
		new_pressed.emit(0, int(nodSeed.value), false), 48.0)
	nodNew.size_flags_horizontal = Control.SIZE_FILL
	nodTop.add_child(nodNew)
	if _has_files():
		var nodOpen: Button = Ui.side_button("Open a map file", _ask_open, 48.0)
		nodOpen.size_flags_horizontal = Control.SIZE_FILL
		nodTop.add_child(nodOpen)
	nodBack = Ui.side_button("", func() -> void: closed.emit(), 48.0)
	nodBack.size_flags_horizontal = Control.SIZE_FILL
	nodTop.add_child(nodBack)
	var nodSides: HBoxContainer = HBoxContainer.new()
	nodSides.add_theme_constant_override("separation", 28)
	nodSides.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodColumn.add_child(nodSides)
	_make_list(nodSides)
	_make_look(nodSides)
	nodConfirm = ConfirmPopup.new()
	nodConfirm.top_level = true # Over the whole screen, not laid out in this card.
	add_child(nodConfirm)


func _make_list(nodSides: HBoxContainer) -> void:
	var nodScroll: ScrollContainer = ScrollContainer.new()
	nodScroll.custom_minimum_size = Vector2(850.0, 0.0)
	nodScroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nodScroll.follow_focus = true
	nodSides.add_child(nodScroll)
	# Room for the edge round the button that has the focus.
	var nodMargin: MarginContainer = MarginContainer.new()
	nodMargin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for strSide: String in ["left", "right", "top", "bottom"] as Array[String]:
		nodMargin.add_theme_constant_override("margin_" + strSide, 8)
	nodScroll.add_child(nodMargin)
	nodGrid = GridContainer.new()
	nodGrid.columns = 2
	nodGrid.add_theme_constant_override("h_separation", 16)
	nodGrid.add_theme_constant_override("v_separation", 16)
	nodMargin.add_child(nodGrid)
	_fill_list()


## Again when your own maps have changed.
func _fill_list() -> void:
	for nodOld: Node in nodGrid.get_children():
		nodGrid.remove_child(nodOld)
		nodOld.queue_free()
	dicRows.clear()
	dicTags.clear()
	dicPictures.clear()
	var objGroup: ButtonGroup = ButtonGroup.new()
	for intPreset: int in listed():
		nodGrid.add_child(_make_row(intPreset, objGroup))


func _make_row(intPreset: int, objGroup: ButtonGroup) -> Button:
	var nodRow: Button = Ui.side_button("", _look_at.bind(intPreset), 190.0)
	nodRow.toggle_mode = true
	nodRow.button_group = objGroup
	var resPicked: StyleBoxFlat = Ui.box(Ui.COL_BLOCK.lightened(0.12), Ui.COL_ACCENT, 5, 8.0)
	nodRow.add_theme_stylebox_override("pressed", resPicked)
	nodRow.add_theme_stylebox_override("hover_pressed", resPicked)
	var nodInside: HBoxContainer = HBoxContainer.new()
	nodInside.add_theme_constant_override("separation", 14)
	nodInside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodRow.add_child(nodInside)
	nodInside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	var nodPicture: RegionPicture = RegionPicture.new()
	nodPicture.custom_minimum_size = VC2_SMALL
	nodPicture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nodInside.add_child(nodPicture)
	dicPictures[intPreset] = nodPicture
	var nodWords: VBoxContainer = VBoxContainer.new()
	nodWords.alignment = BoxContainer.ALIGNMENT_CENTER
	nodWords.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodWords.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodInside.add_child(nodWords)
	var nodRowName: Label = Ui.text(OwnMaps.region_name(intPreset), 23)
	nodRowName.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nodWords.add_child(nodRowName)
	var strAbout: String = region_about(intPreset)
	if not strAbout.is_empty():
		nodWords.add_child(Ui.soft(strAbout))
	var nodTag: Label = Ui.text("", 17)
	nodTag.add_theme_color_override("font_color", Ui.COL_ACCENT)
	nodWords.add_child(nodTag)
	dicTags[intPreset] = nodTag
	dicRows[intPreset] = nodRow
	return nodRow


func _make_look(nodSides: HBoxContainer) -> void:
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.add_theme_constant_override("separation", 12)
	var nodBlock: PanelContainer = Ui.block(nodColumn)
	nodBlock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodSides.add_child(nodBlock)
	var nodFirst: HBoxContainer = HBoxContainer.new()
	nodFirst.add_theme_constant_override("separation", 16)
	nodColumn.add_child(nodFirst)
	nodBig = RegionPicture.new()
	nodBig.custom_minimum_size = VC2_BIG
	nodBig.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	nodFirst.add_child(nodBig)
	var nodWords: VBoxContainer = VBoxContainer.new()
	nodWords.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodFirst.add_child(nodWords)
	nodName = Ui.text("", 26)
	nodName.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nodWords.add_child(nodName)
	nodAbout = Ui.soft("The dot is where you start; the picture is %d km across. Another city number (seed) is another city on this map." % roundi(RegionPicture.FLT_ACROSS / 1000.0), 16)
	nodWords.add_child(nodAbout)
	nodSaved = Ui.text("", 18)
	nodSaved.add_theme_color_override("font_color", Ui.COL_ACCENT)
	nodSaved.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nodWords.add_child(nodSaved)
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 12)
	nodColumn.add_child(Ui.row("City number", nodRow, FLT_LABEL))
	nodSeed = SpinBox.new()
	nodSeed.min_value = 0
	nodSeed.max_value = INT_MAX_SEED
	nodSeed.custom_minimum_size = Vector2(150.0, 46.0)
	nodSeed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodSeed.select_all_on_focus = true
	nodSeed.get_line_edit().add_theme_stylebox_override("normal", Ui.button_box(Ui.COL_CARD, Ui.COL_LINE, 2, 14.0))
	nodSeed.value_changed.connect(func(_fltValue: float) -> void: _show_look())
	nodRow.add_child(nodSeed)
	var nodRandom: Button = Ui.side_button("Random", func() -> void: nodSeed.value = randi() % 100000, 46.0)
	nodRow.add_child(nodRandom)
	nodPrevious = Ui.side_button("Previous", func() -> void: nodSeed.value = _seed_before(), 46.0)
	nodRow.add_child(nodPrevious)
	_make_choices(nodColumn)
	var nodSpace: Control = Control.new()
	nodSpace.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodColumn.add_child(nodSpace)
	var nodEdits: HBoxContainer = HBoxContainer.new()
	nodEdits.add_theme_constant_override("separation", 12)
	nodColumn.add_child(nodEdits)
	nodEdits.add_child(Ui.side_button("Edit terrain live", func() -> void:
		nodSeed.apply()
		edit_pressed.emit(intLook, int(nodSeed.value)), 50.0, 10.0))
	nodLayout = Ui.side_button("Edit layout", _edit_layout, 50.0, 10.0)
	nodEdits.add_child(nodLayout)
	nodToFile = Ui.side_button("Save to a file", _ask_save, 50.0, 10.0)
	nodEdits.add_child(nodToFile)
	nodDelete = Ui.side_button("Delete map", _ask_delete, 50.0, 10.0)
	nodEdits.add_child(nodDelete)
	# Small enough for all four beside each other.
	for nodEdit: Node in nodEdits.get_children():
		(nodEdit as Button).add_theme_font_size_override("font_size", 17)
	nodUse = Ui.main_button("", _use, 66.0)
	nodUse.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nodColumn.add_child(nodUse)


## Shows it with the map picked now, or looking at another one and its city number.
func open(intMap: int = -1, intSeed: int = -1) -> void:
	if listed() != dicRows.keys():
		_fill_list()
	intLook = OwnMaps.shown_preset(CityOptions.intRegionPreset if intMap < 0 else intMap)
	nodBack.text = _back_words()
	strSaid = ""
	nodPrevious.visible = _seed_before() >= 0
	nodPrevious.tooltip_text = "The city number before this one: %d" % _seed_before()
	nodSeed.set_value_no_signal(CityOptions.intCitySeed if intSeed < 0 else intSeed)
	show()
	for intPreset: int in dicPictures:
		dicPictures[intPreset].show_region(intPreset, CityOptions.intCitySeed)
	_show_look()
	_focus_look()


## A frame later: until the rows are laid out, the list would not scroll far enough.
func _focus_look() -> void:
	await get_tree().process_frame
	if is_visible_in_tree():
		dicRows[intLook].grab_focus()


func _look_at(intPreset: int) -> void:
	intLook = intPreset
	_show_look()


func _show_look() -> void:
	nodBig.show_region(intLook, int(nodSeed.value))
	nodName.text = "%s, city number %d" % [OwnMaps.region_name(intLook), int(nodSeed.value)]
	var strNote: String = strSaid if strSaid != "" else _note_on(intLook, int(nodSeed.value))
	nodSaved.text = strNote
	nodSaved.visible = strNote != ""
	nodAbout.visible = strSaid == "" # There is no room for both.
	strSaid = ""
	nodUse.text = _use_words()
	nodToFile.visible = OwnMaps.is_own(intLook) and _has_files()
	nodDelete.visible = OwnMaps.is_own(intLook)
	nodLayout.visible = not OwnMaps.layout_of(intLook).is_empty()
	for intPreset: int in dicRows:
		dicRows[intPreset].set_pressed_no_signal(intPreset == intLook)
		dicTags[intPreset].text = _tag_of(intPreset)


## A map with a saved game must stay as it is, so that one is copied.
func _edit_layout() -> void:
	nodSeed.apply()
	var bolCopy: bool = _games_on(intLook) > 0
	if bolCopy and not await nodConfirm.ask("%s has a saved game" % OwnMaps.region_name(intLook),
			"Its city would change under that game, so it stays as it is. You can make a copy with another layout.", "Make a copy", "Back"):
		nodLayout.grab_focus()
		return
	new_pressed.emit(intLook, int(nodSeed.value), bolCopy)


## A map of yours goes for good, unless a saved game still needs it.
func _ask_delete() -> void:
	var intMap: int = intLook
	var intGames: int = _games_on(intMap)
	if intGames > 0:
		await nodConfirm.ask("%s has %s" % [OwnMaps.region_name(intMap), "a saved game" if intGames == 1 else "%d saved games" % intGames],
			"Delete those first, under Your saves. They can't be played without their map.", "OK", "Back")
	elif await nodConfirm.ask("Delete %s?" % OwnMaps.region_name(intMap), "The map you made is gone for good.", "Delete it", "Keep it"):
		var intBase: int = OwnMaps.base_of(intMap)
		if _games_on(intMap) == 0 and OwnMaps.delete(intMap):
			if CityOptions.intRegionPreset == intMap:
				CityOptions.intRegionPreset = intBase
			open(intBase, int(nodSeed.value))
			return
	nodDelete.grab_focus()


func _use() -> void:
	nodSeed.apply() # A number typed but not entered yet.
	CityOptions.intCitySeed = int(nodSeed.value)
	if intLook != OwnMaps.shown_preset(CityOptions.intRegionPreset):
		CityOptions.intRegionPreset = intLook
	used.emit()


# ---------------------------------------------------------------- what a game adds

func _title_words() -> String:
	return "Change map"


func _back_words() -> String:
	return "Back, keep %s" % OwnMaps.region_name(CityOptions.intRegionPreset)


func _use_words() -> String:
	return "Use this map"


## On a map's row.
func _tag_of(intMap: int) -> String:
	return "In use now" if intMap == OwnMaps.shown_preset(CityOptions.intRegionPreset) else ""


## Rows of your own, between the city number and the buttons.
func _make_choices(_nodColumn: VBoxContainer) -> void:
	pass


## What there is to say about a city, such as the saved game in it; empty for nothing.
func _note_on(_intMap: int, _intSeed: int) -> String:
	return ""


## How many saved games are on a map: then it can't be changed or deleted.
func _games_on(_intMap: int) -> int:
	return 0


## The city number before the one in use, or -1.
func _seed_before() -> int:
	return -1


# ---------------------------------------------------------------- a map as a file

## A page in a browser can't ask for a file this way.
func _has_files() -> bool:
	return not OS.has_feature("web")


func _ask_open() -> void:
	nodSeed.apply()
	_ask_file(FileDialog.FILE_MODE_OPEN_FILE, "Open a map file", "")


func _ask_save() -> void:
	nodSeed.apply()
	_ask_file(FileDialog.FILE_MODE_SAVE_FILE, "Save %s to a file" % OwnMaps.region_name(intLook), "%s.%s" % [OwnMaps.region_name(intLook).validate_filename(), STR_FILE_KIND])


func _ask_file(intMode: FileDialog.FileMode, strTitle: String, strFile: String) -> void:
	if nodFiles == null:
		nodFiles = FileDialog.new()
		nodFiles.access = FileDialog.ACCESS_FILESYSTEM
		nodFiles.use_native_dialog = true
		nodFiles.size = Vector2i(900, 600)
		add_child(nodFiles)
		nodFiles.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
		nodFiles.file_selected.connect(_on_file)
	nodFiles.file_mode = intMode
	nodFiles.title = strTitle
	nodFiles.filters = PackedStringArray(["*.%s;Maps" % STR_FILE_KIND])
	nodFiles.current_file = strFile
	nodFiles.popup_centered()


func _on_file(strPath: String) -> void:
	if nodFiles.file_mode == FileDialog.FILE_MODE_OPEN_FILE:
		open_file(strPath)
	else:
		save_file(strPath)


## Adds the map in a file to yours, and looks at it in the city it was saved with.
func open_file(strPath: String) -> void:
	var arrCity: Array[int] = OwnMaps.from_file(strPath)
	if arrCity.is_empty():
		strSaid = "%s could not be read as a map. It may come from a newer version of the city." % strPath.get_file()
		_show_look()
		return
	open(arrCity[0], clampi(arrCity[1], 0, INT_MAX_SEED) if arrCity[1] >= 0 else int(nodSeed.value))
	strSaid = "Opened, and kept with your maps here as %s." % OwnMaps.region_name(intLook)
	_show_look()


func save_file(strPath: String) -> void:
	var strTo: String = strPath if strPath.get_extension().to_lower() == STR_FILE_KIND else "%s.%s" % [strPath, STR_FILE_KIND]
	strSaid = "Saved as %s. Open it in another project with Open a map file." % strTo.get_file() if OwnMaps.to_file(intLook, int(nodSeed.value), strTo) else "The file could not be saved there."
	_show_look()


# ---------------------------------------------------------------- the regions' names

## The regions to pick from: the city settings' own only if it is none of the others, and your own maps last.
static func listed() -> Array[int]:
	var arrOut: Array[int] = []
	for intPreset: int in range(1, CityRegionPreset.STR_PRESET_PATHS.size()):
		arrOut.append(intPreset)
	if OwnMaps.shown_preset(0) == 0:
		arrOut.append(0)
	arrOut.append_array(OwnMaps.list())
	return arrOut


static func region_about(intPreset: int) -> String:
	if OwnMaps.is_own(OwnMaps.shown_preset(intPreset)):
		return "Your map, made from %s" % OwnMaps.made_from_name(intPreset)
	var strFull: String = CityRegionPreset.STR_PRESET_NAMES[OwnMaps.shown_preset(intPreset)]
	if not strFull.contains(": "):
		return ""
	var strAbout: String = strFull.get_slice(": ", 1)
	return strAbout.left(1).to_upper() + strAbout.substr(1)
