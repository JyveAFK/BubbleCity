class_name MapsMenu
extends PanelContainer
## The card behind "Change map" on the title's New game screen: the regions with a picture of each, and for the
## one looked at a bigger picture and its city number (the seed). Only "Use this map" changes anything, so looking
## round never sets off a search for its airports (LandSurvey). "Edit terrain live" opens the terrain editor
## (TerrainEditor) on the one looked at; the maps you save there (OwnMaps) are on the list too, and can be deleted here. "New map" makes one from scratch
## (NewMapMenu), and "Edit layout" changes what such a map has each way.
##
## Drop it in: make one, call open() and listen for closed and used. The names come from
## CityRegionPreset.STR_PRESET_NAMES, so a new region there shows here by itself.

signal closed
signal used
## Edit the terrain of this map in this city.
signal edit_pressed(intMap: int, intSeed: int)
## Make a map from scratch, or change the layout of one (intMap; 0: a new one). bolCopy: as another map, leaving that one as it is.
signal new_pressed(intMap: int, intSeed: int, bolCopy: bool)

const VC2_CARD: Vector2 = Vector2(1504.0, 804.0)
## The list's pictures, and the big one.
const VC2_SMALL: Vector2 = Vector2(150.0, 100.0)
const FLT_BIG: float = 250.0

var intLook: int = 0
var dicRows: Dictionary[int, Button] = {}
var dicTags: Dictionary[int, Label] = {}
var dicPictures: Dictionary[int, RegionPicture] = {}
var nodBack: Button
var nodBig: RegionPicture
var nodName: Label
## Whether you have a saved game in the city looked at.
var nodSaved: Label
var nodSeed: SpinBox
var nodPrevious: Button
var nodGrid: GridContainer
var nodDelete: Button
var nodLayout: Button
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
	nodColumn.add_child(nodTop)
	var nodTitle: Label = Ui.title("Change map", 38)
	nodTop.add_child(nodTitle)
	nodTop.add_spacer(false)
	nodTop.add_theme_constant_override("separation", 14)
	var nodNew: Button = Ui.side_button("New map", func() -> void:
		nodSeed.apply()
		new_pressed.emit(0, int(nodSeed.value), false), 48.0)
	nodNew.size_flags_horizontal = Control.SIZE_FILL
	nodTop.add_child(nodNew)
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
	nodWords.add_child(Ui.text(region_name(intPreset), 23))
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
	nodBig = RegionPicture.new()
	nodBig.custom_minimum_size = Vector2(0.0, FLT_BIG)
	nodColumn.add_child(nodBig)
	nodName = Ui.text("", 28)
	nodColumn.add_child(nodName)
	nodSaved = Ui.text("", 19)
	nodSaved.add_theme_color_override("font_color", Ui.COL_ACCENT)
	nodColumn.add_child(nodSaved)
	nodColumn.add_child(Ui.soft("The dot is where you start; the picture is %d km across. Another city number (seed) is another city on this map." % roundi(RegionPicture.FLT_ACROSS / 1000.0)))
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 12)
	nodColumn.add_child(nodRow)
	nodSeed = SpinBox.new()
	nodSeed.min_value = 0
	nodSeed.max_value = GameSettings.INT_MAX_SEED
	nodSeed.custom_minimum_size = Vector2(0.0, 50.0)
	nodSeed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodSeed.select_all_on_focus = true
	nodSeed.get_line_edit().add_theme_stylebox_override("normal", Ui.button_box(Ui.COL_CARD, Ui.COL_LINE, 2, 14.0))
	nodSeed.value_changed.connect(func(_fltValue: float) -> void: _show_look())
	nodRow.add_child(nodSeed)
	var nodRandom: Button = Ui.side_button("Random", func() -> void: nodSeed.value = randi() % 100000)
	nodRow.add_child(nodRandom)
	nodPrevious = Ui.side_button("Previous", func() -> void: nodSeed.value = GameSettings.intPreviousSeed)
	nodRow.add_child(nodPrevious)
	var nodSpace: Control = Control.new()
	nodSpace.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodColumn.add_child(nodSpace)
	var nodEdits: HBoxContainer = HBoxContainer.new()
	nodEdits.add_theme_constant_override("separation", 12)
	nodColumn.add_child(nodEdits)
	nodEdits.add_child(Ui.side_button("Edit terrain live", func() -> void:
		nodSeed.apply()
		edit_pressed.emit(intLook, int(nodSeed.value)), 54.0, 10.0))
	nodLayout = Ui.side_button("Edit layout", _edit_layout, 54.0, 10.0)
	nodEdits.add_child(nodLayout)
	nodDelete = Ui.side_button("Delete map", _ask_delete, 54.0, 10.0)
	nodEdits.add_child(nodDelete)
	nodColumn.add_child(Ui.main_button("Use this map", _use, 66.0))


## Shows it with the map picked now, or looking at another one and its city number.
func open(intMap: int = -1, intSeed: int = -1) -> void:
	if listed() != dicRows.keys():
		_fill_list()
	intLook = shown_preset(GameSettings.intRegionPreset if intMap < 0 else intMap)
	nodBack.text = "Back, keep %s" % region_name(GameSettings.intRegionPreset)
	nodPrevious.visible = GameSettings.intPreviousSeed >= 0
	nodPrevious.tooltip_text = "The city number before this one: %d" % GameSettings.intPreviousSeed
	nodSeed.set_value_no_signal(GameSettings.intCitySeed if intSeed < 0 else intSeed)
	show()
	for intPreset: int in dicPictures:
		dicPictures[intPreset].show_region(intPreset, GameSettings.intCitySeed)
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
	nodName.text = "%s, city number %d" % [region_name(intLook), int(nodSeed.value)]
	var dicSave: Dictionary = SavedGame.night(intLook, int(nodSeed.value))
	nodSaved.text = "No saved game in this city" if dicSave.is_empty() else "Saved game here: night %d, %d credits" % [int(dicSave["night"]) + 1, int(dicSave["credits"])]
	nodDelete.visible = OwnMaps.is_own(intLook)
	nodLayout.visible = not OwnMaps.layout_of(intLook).is_empty()
	for intPreset: int in dicRows:
		dicRows[intPreset].set_pressed_no_signal(intPreset == intLook)
		dicTags[intPreset].text = "In use now" if intPreset == shown_preset(GameSettings.intRegionPreset) else ""


## A map with a saved game must stay as it is, so that one is copied.
func _edit_layout() -> void:
	nodSeed.apply()
	var bolCopy: bool = SavedGame.count_on(intLook) > 0
	if bolCopy and not await nodConfirm.ask("%s has a saved game" % region_name(intLook),
			"Its city would change under that game, so it stays as it is. You can make a copy with another layout.", "Make a copy", "Back"):
		nodLayout.grab_focus()
		return
	new_pressed.emit(intLook, int(nodSeed.value), bolCopy)


## A map of yours goes for good, unless a saved game still needs it.
func _ask_delete() -> void:
	var intMap: int = intLook
	var intGames: int = SavedGame.count_on(intMap)
	if intGames > 0:
		await nodConfirm.ask("%s has %s" % [region_name(intMap), "a saved game" if intGames == 1 else "%d saved games" % intGames],
			"Delete those first, under Your saves. They can't be played without their map.", "OK", "Back")
	elif await nodConfirm.ask("Delete %s?" % region_name(intMap), "The map you made is gone for good. No saved game is on it.", "Delete it", "Keep it"):
		var intBase: int = OwnMaps.base_of(intMap)
		if OwnMaps.delete(intMap):
			if GameSettings.intRegionPreset == intMap:
				GameSettings.intRegionPreset = intBase
			open(intBase, int(nodSeed.value))
			return
	nodDelete.grab_focus()


func _use() -> void:
	nodSeed.apply() # A number typed but not entered yet.
	GameSettings.intCitySeed = int(nodSeed.value)
	if intLook != shown_preset(GameSettings.intRegionPreset):
		GameSettings.intRegionPreset = intLook
	used.emit()


# ---------------------------------------------------------------- the regions' names

## The regions to pick from: the city settings' own only if it is none of the others, and your own maps last.
static func listed() -> Array[int]:
	var arrOut: Array[int] = []
	for intPreset: int in range(1, CityRegionPreset.STR_PRESET_PATHS.size()):
		arrOut.append(intPreset)
	if shown_preset(0) == 0:
		arrOut.append(0)
	arrOut.append_array(OwnMaps.list())
	return arrOut


## The region meant by 0, "From the city settings": one of the others, or 0 if it is one of its own.
static func shown_preset(intPreset: int) -> int:
	if intPreset != 0:
		var intKnown: int = OwnMaps.known(intPreset)
		return intKnown if intKnown != 0 else shown_preset(0)
	var resOwn: CityRegionPreset = (load(LandSurvey.STR_CITY_SETTINGS) as CitySettings).resRegionPreset
	return maxi(CityRegionPreset.STR_PRESET_PATHS.find(resOwn.resource_path), 0) if resOwn != null else 0


## "Miami" of "Miami: long beach island, ...", and the rest of it.
static func region_name(intPreset: int) -> String:
	if OwnMaps.is_own(shown_preset(intPreset)):
		return OwnMaps.name_of(intPreset)
	return CityRegionPreset.STR_PRESET_NAMES[shown_preset(intPreset)].get_slice(":", 0)


## What a map of yours is made from: "Seattle" or "scratch". Empty for one of the game's.
static func made_from_name(intPreset: int) -> String:
	if not OwnMaps.is_own(shown_preset(intPreset)):
		return ""
	return region_name(OwnMaps.base_of(intPreset)) if OwnMaps.layout_of(intPreset).is_empty() else "scratch"


static func region_about(intPreset: int) -> String:
	if OwnMaps.is_own(shown_preset(intPreset)):
		return "Your map, made from %s" % made_from_name(intPreset)
	var strFull: String = CityRegionPreset.STR_PRESET_NAMES[shown_preset(intPreset)]
	if not strFull.contains(": "):
		return ""
	var strAbout: String = strFull.get_slice(": ", 1)
	return strAbout.left(1).to_upper() + strAbout.substr(1)
