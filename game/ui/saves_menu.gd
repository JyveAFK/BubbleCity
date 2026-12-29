class_name SavesMenu
extends PanelContainer
## The title's card of the other cities with a saved game (SavedGame), the one played last first: pressing one carries on
## there. make_words is a saved game in a few words, also shown over the title's Continue.
##
## Drop it in: make one, set arrSaved, call open() and listen for its signals.

signal closed
signal picked(dicSave: Dictionary)

const FLT_WIDE: float = 720.0
const FLT_ROW: float = 142.0
const FLT_GAP: float = 14.0
## More cities than this scroll.
const INT_SHOWN: int = 4

## From SavedGame.list.
var arrSaved: Array[Dictionary] = []
var nodFirst: Button


func _ready() -> void:
	add_theme_stylebox_override("panel", Ui.card_style(0.88))
	custom_minimum_size = Vector2(FLT_WIDE, 0.0)
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.add_theme_constant_override("separation", 14)
	add_child(nodColumn)
	var nodTop: HBoxContainer = HBoxContainer.new()
	nodTop.add_child(Ui.title("Your other cities", 38))
	nodTop.add_spacer(false)
	var nodBack: Button = Ui.side_button("Back", func() -> void: closed.emit(), 46.0)
	nodBack.size_flags_horizontal = Control.SIZE_FILL
	nodBack.custom_minimum_size.x = 100.0
	nodTop.add_child(nodBack)
	nodColumn.add_child(nodTop)
	nodColumn.add_child(Ui.soft("Each keeps its own nights, credits, vehicles and standing with the factions. Pick one to carry on there."))
	var nodScroll: ScrollContainer = ScrollContainer.new()
	var intRows: int = mini(arrSaved.size(), INT_SHOWN)
	nodScroll.custom_minimum_size = Vector2(0.0, intRows * (FLT_ROW + FLT_GAP) + 16.0)
	nodScroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nodScroll.follow_focus = true
	nodColumn.add_child(nodScroll)
	# Room for the edge round the button that has the focus.
	var nodMargin: MarginContainer = MarginContainer.new()
	nodMargin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for strSide: String in ["left", "right", "top", "bottom"] as Array[String]:
		nodMargin.add_theme_constant_override("margin_" + strSide, 8)
	nodScroll.add_child(nodMargin)
	var nodRows: VBoxContainer = VBoxContainer.new()
	nodRows.add_theme_constant_override("separation", int(FLT_GAP))
	nodMargin.add_child(nodRows)
	for dicSave: Dictionary in arrSaved:
		var nodRow: Button = Ui.side_button("", func() -> void: picked.emit(dicSave), FLT_ROW)
		nodRows.add_child(nodRow)
		var nodInside: Control = make_words(dicSave)
		nodRow.add_child(nodInside)
		nodInside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
		_let_through(nodInside)
		if nodFirst == null:
			nodFirst = nodRow


func open() -> void:
	show()
	if nodFirst != null:
		nodFirst.grab_focus.call_deferred()


## A saved game in a few words, with a picture of its map.
static func make_words(dicSave: Dictionary) -> Control:
	var resNight: NightSettings = NightSettings.load_shared()
	var intShift: int = clampi(int(dicSave["shift"]), 0, resNight.intShifts - 1)
	var intPreset: int = int(dicSave["region_preset"])
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 18)
	var nodPicture: RegionPicture = RegionPicture.new()
	nodPicture.custom_minimum_size = Vector2(162.0, 108.0)
	nodRow.add_child(nodPicture)
	nodPicture.show_region(MapsMenu.shown_preset(intPreset), int(dicSave["city"]))
	var nodWords: VBoxContainer = VBoxContainer.new()
	nodWords.alignment = BoxContainer.ALIGNMENT_CENTER
	nodWords.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodRow.add_child(nodWords)
	nodWords.add_child(Ui.text("Night %d, shift %d of %d" % [int(dicSave["night"]) + 1, intShift + 1, resNight.intShifts], 26))
	nodWords.add_child(Ui.text("%s, %s, city number %d" % [NightSettings.watch_text(resNight.hour_at(float(intShift) / float(resNight.intShifts))),
		MapsMenu.region_name(intPreset), int(dicSave["city"])], 19))
	var intVehicle: int = int((dicSave["kit"] as Dictionary).get("vehicle", CityPlayer.Mode.LENT))
	var bolNamed: bool = CityPlayer.ARR_VEHICLES.has(intVehicle) and intVehicle != CityPlayer.Mode.LENT
	nodWords.add_child(Ui.soft("%d credits%s" % [int(dicSave["credits"]), ", last out with the %s" % CityPlayer.STR_NAMES[intVehicle] if bolNamed else ""], 19))
	return nodRow


## The words and picture on a button leave the mouse to it.
static func _let_through(nodControl: Control) -> void:
	nodControl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for nodChild: Node in nodControl.get_children():
		if nodChild is Control:
			_let_through(nodChild as Control)
