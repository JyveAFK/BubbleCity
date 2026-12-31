class_name NewMapMenu
extends PanelContainer
## The card behind "New map" on MapsMenu: a map from scratch. For each way from the start you pick what lies there (city, sea,
## farmland, plains, desert or mountains) and how far off it begins, then how big the city is, its lakes and how high the mountains are, with a picture
## that follows. It is saved as a map of your own (OwnMaps) with these values (MapLayout). "Edit layout" on MapsMenu opens
## it again for a map that was made here; the hills set in the terrain editor stay as they are.
##
## Drop it in: make one, call open() and listen for closed and made.

signal closed
## bolEdit: straight on to the terrain editor.
signal made(intMap: int, intSeed: int, bolEdit: bool)

const VC2_PICTURE: Vector2 = Vector2(612.0, 408.0)

## The map being changed, or 0 for a new one; and the one whose hills it takes over, or 0.
var intMap: int = 0
var intFrom: int = 0
var intSeed: int = 1
var dicLayout: Dictionary[String, float] = {}
## The hills it keeps (LandValues). The mountains' height is set here.
var dicHills: Dictionary[String, float] = {}
## As it was when the card opened.
var dicWas: Dictionary[String, float] = {}
var nodTitle: Label
var nodPicture: RegionPicture
var nodAbout: Label
var nodSaid: Label
var nodName: LineEdit
var nodMake: Button
var nodMakeEdit: Button
var nodConfirm: ConfirmPopup
var nodFirst: Button
## By "north" and so on: its picks, slider, words, and label on the picture.
var dicPicks: Dictionary[String, GridContainer] = {}
var dicSliders: Dictionary[String, HSlider] = {}
var dicWords: Dictionary[String, Label] = {}
var dicLabels: Dictionary[String, Label] = {}


func _ready() -> void:
	add_theme_stylebox_override("panel", Ui.card_style(0.94))
	custom_minimum_size = MapsMenu.VC2_CARD
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.add_theme_constant_override("separation", 14)
	add_child(nodColumn)
	var nodTop: HBoxContainer = HBoxContainer.new()
	nodColumn.add_child(nodTop)
	nodTitle = Ui.title("New map", 38)
	nodTop.add_child(nodTitle)
	nodTop.add_spacer(false)
	var nodBack: Button = Ui.side_button("Back to the maps", leave, 48.0)
	nodBack.size_flags_horizontal = Control.SIZE_FILL
	nodTop.add_child(nodBack)
	var nodSides: HBoxContainer = HBoxContainer.new()
	nodSides.add_theme_constant_override("separation", 24)
	nodSides.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodColumn.add_child(nodSides)
	_make_look(nodSides)
	_make_values(nodSides)
	nodConfirm = ConfirmPopup.new()
	nodConfirm.top_level = true # Over the whole screen, not laid out in this card.
	add_child(nodConfirm)
	hide()


func _make_look(nodSides: HBoxContainer) -> void:
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.add_theme_constant_override("separation", 10)
	nodSides.add_child(nodColumn)
	nodPicture = RegionPicture.new()
	nodPicture.custom_minimum_size = VC2_PICTURE
	nodColumn.add_child(nodPicture)
	var arrPlaces: Array[int] = [Control.PRESET_CENTER_TOP, Control.PRESET_CENTER_BOTTOM, Control.PRESET_CENTER_RIGHT, Control.PRESET_CENTER_LEFT]
	for intWay: int in MapLayout.STR_WAYS.size():
		var nodLabel: Label = Ui.text("", 19)
		nodLabel.add_theme_stylebox_override("normal", Ui.box(Color(Ui.COL_CARD, 0.8), Ui.COL_LINE, 0, 6.0))
		nodLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nodPicture.add_child(nodLabel)
		dicLabels[MapLayout.STR_WAYS[intWay]] = nodLabel
		nodLabel.set_anchors_and_offsets_preset(arrPlaces[intWay] as Control.LayoutPreset, Control.PRESET_MODE_MINSIZE, 8)
		nodLabel.grow_horizontal = [Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_END][intWay]
		nodLabel.grow_vertical = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BOTH][intWay]
	nodAbout = Ui.soft("")
	nodColumn.add_child(nodAbout)
	var nodSpace: Control = Control.new()
	nodSpace.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodColumn.add_child(nodSpace)
	nodSaid = Ui.soft("")
	nodColumn.add_child(nodSaid)
	nodName = LineEdit.new()
	nodName.placeholder_text = "Name for your map"
	nodName.max_length = OwnMaps.INT_NAME_LONG
	nodName.select_all_on_focus = true
	nodName.custom_minimum_size.y = 48.0
	nodName.add_theme_stylebox_override("normal", Ui.button_box(Ui.COL_CARD, Ui.COL_LINE, 2, 14.0))
	nodColumn.add_child(Ui.row("Name", nodName, 70.0))
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 12)
	nodColumn.add_child(nodRow)
	nodMakeEdit = Ui.side_button("Save, then edit terrain", _make.bind(true), 62.0, 10.0)
	nodRow.add_child(nodMakeEdit)
	nodMake = Ui.main_button("Save map", _make.bind(false), 62.0)
	nodMake.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodRow.add_child(nodMake)


func _make_values(nodSides: HBoxContainer) -> void:
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.add_theme_constant_override("separation", 10)
	nodColumn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodSides.add_child(nodColumn)
	for strWay: String in MapLayout.STR_WAYS:
		var nodInside: VBoxContainer = VBoxContainer.new()
		nodInside.add_theme_constant_override("separation", 6)
		var nodBlock: PanelContainer = Ui.block(nodInside)
		nodBlock.add_theme_stylebox_override("panel", Ui.box(Ui.COL_BLOCK, Ui.COL_BLOCK, 0, 9.0))
		nodColumn.add_child(nodBlock)
		var nodPicks: GridContainer = Ui.picks(MapLayout.STR_KINDS, 0, _on_kind.bind(strWay), 0, 40.0, 17)
		nodInside.add_child(Ui.row(strWay.capitalize(), nodPicks, 74.0))
		dicPicks[strWay] = nodPicks
		if nodFirst == null:
			nodFirst = nodPicks.get_child(0) as Button
		nodInside.add_child(_slider_row(strWay, "Begins at", MapLayout.ARR_NEAREST[0], MapLayout.FLT_FURTHEST, MapLayout.FLT_STEP, "How far from the start it begins."))
	var nodRest: VBoxContainer = VBoxContainer.new()
	nodRest.add_theme_constant_override("separation", 4)
	var nodRestBlock: PanelContainer = Ui.block(nodRest)
	nodRestBlock.add_theme_stylebox_override("panel", Ui.box(Ui.COL_BLOCK, Ui.COL_BLOCK, 0, 9.0))
	nodColumn.add_child(nodRestBlock)
	for strValue: String in MapLayout.DIC_SLIDERS:
		var arrAbout: Array = MapLayout.DIC_SLIDERS[strValue]
		nodRest.add_child(_slider_row(strValue, str(arrAbout[0]), float(arrAbout[1]), float(arrAbout[2]), float(arrAbout[3]), str(arrAbout[5])))


## Words, a slider, and its value in words. strKey: the way, or the value's name.
func _slider_row(strKey: String, strWords: String, fltLeast: float, fltMost: float, fltStep: float, strAbout: String) -> HBoxContainer:
	var nodSlider: HSlider = Ui.slider(fltLeast, fltLeast, fltMost, fltStep, _on_slider.bind(strKey))
	nodSlider.tooltip_text = strAbout
	nodSlider.scrollable = false
	nodSlider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dicSliders[strKey] = nodSlider
	var nodRow: HBoxContainer = Ui.row(strWords, nodSlider, 150.0)
	(nodRow.get_child(0) as Label).add_theme_font_size_override("font_size", 19)
	var nodValue: Label = Ui.text("", 19)
	nodValue.custom_minimum_size.x = 190.0
	nodValue.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	nodRow.add_child(nodValue)
	dicWords[strKey] = nodValue
	return nodRow


## intMapIn: 0 for a new map, else one made here whose layout to change; bolCopy: as another map, leaving that one as it is.
func open(intMapIn: int, intSeedIn: int, bolCopy: bool) -> void:
	intFrom = intMapIn
	intMap = 0 if bolCopy else intMapIn
	intSeed = intSeedIn
	dicLayout = MapLayout.fitted(OwnMaps.layout_of(intFrom))
	dicHills = OwnMaps.values_of(intFrom)
	# The terrain editor may have set it since.
	dicLayout["mountain_height"] = dicHills.get("fltMountains", dicLayout["mountain_height"])
	dicHills.erase("fltMountains")
	dicWas = dicLayout.duplicate()
	nodTitle.text = "New map" if intMap == 0 else "Edit layout"
	nodName.text = OwnMaps.free_name(OwnMaps.name_of(intFrom) if intFrom != 0 else "My map", intMap)
	nodSaid.text = "The game's maps stay as they are. The hills are set in the terrain editor."
	nodMake.text = "Save map" if intMap == 0 else "Save changes"
	show()
	_show_values()
	nodFirst.grab_focus.call_deferred()


func _on_kind(intKind: int, strWay: String) -> void:
	dicLayout[strWay + "_is"] = float(intKind)
	_show_values()


func _on_slider(fltValue: float, strKey: String) -> void:
	dicLayout[strKey + "_at" if MapLayout.STR_WAYS.has(strKey) else strKey] = fltValue
	_show_values()


## Everything on the card as the values are now.
func _show_values() -> void:
	dicLayout = MapLayout.fitted(dicLayout)
	for strWay: String in MapLayout.STR_WAYS:
		var intKind: int = MapLayout.kind_of(dicLayout, strWay)
		var bolCity: bool = intKind == MapLayout.Kind.CITY
		for intPick: int in dicPicks[strWay].get_child_count():
			(dicPicks[strWay].get_child(intPick) as Button).set_pressed_no_signal(intPick == intKind)
		var nodSlider: HSlider = dicSliders[strWay]
		nodSlider.set_block_signals(true)
		nodSlider.min_value = MapLayout.ARR_NEAREST[intKind]
		nodSlider.value = dicLayout[strWay + "_at"]
		nodSlider.set_block_signals(false)
		nodSlider.editable = not bolCity
		nodSlider.focus_mode = Control.FOCUS_NONE if bolCity else Control.FOCUS_ALL
		nodSlider.modulate.a = 0.35 if bolCity else 1.0
		var strAt: String = MapLayout.text("", dicLayout[strWay + "_at"])
		dicWords[strWay].text = "-" if bolCity else strAt
		dicLabels[strWay].text = "%s: %s" % [strWay.capitalize(), "city" if bolCity else "%s at %s" % [MapLayout.STR_KINDS[intKind].to_lower(), strAt]]
	for strValue: String in MapLayout.DIC_SLIDERS:
		dicSliders[strValue].set_value_no_signal(dicLayout[strValue])
		dicWords[strValue].text = MapLayout.text(strValue, dicLayout[strValue])
	_show_use("lake_size", dicLayout["lakes"] > 0.0, "No lakes yet")
	_show_use("mountain_height", MapLayout.has_mountains(dicLayout), "Pick Mountains above")
	var fltAcross: float = MapLayout.across(dicLayout, VC2_PICTURE.x / VC2_PICTURE.y)
	nodAbout.text = "City number %d. The dot is where you start; the picture is %d km across." % [intSeed, roundi(fltAcross / 1000.0)]
	nodPicture.show_preset(OwnMaps.made_from(OwnMaps.blank_base(), dicHills, "", dicLayout), intSeed, fltAcross)


## A slider that does nothing as things are is off, and its words say what it needs.
func _show_use(strValue: String, bolUsed: bool, strNeeds: String) -> void:
	dicSliders[strValue].editable = bolUsed
	dicSliders[strValue].focus_mode = Control.FOCUS_ALL if bolUsed else Control.FOCUS_NONE
	dicSliders[strValue].modulate.a = 1.0 if bolUsed else 0.35
	if not bolUsed:
		dicWords[strValue].text = strNeeds


func _make(bolEdit: bool) -> void:
	var intSaved: int = OwnMaps.save(intMap, nodName.text, OwnMaps.blank_base(), dicHills, dicLayout)
	if intSaved == 0:
		nodSaid.text = "The map could not be saved."
		return
	RegionPicture.forget(intSaved)
	made.emit(intSaved, intSeed, bolEdit)


## Asks first if something would be lost. Also for Esc.
func leave() -> void:
	if dicLayout != dicWas and not await nodConfirm.ask("Leave without saving?", "What you set for this map is not saved.", "Leave", "Stay here"):
		nodFirst.grab_focus()
		return
	closed.emit()
