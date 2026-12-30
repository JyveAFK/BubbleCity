class_name NewGameMenu
extends PanelContainer
## The title's New game card: the map (MapsMenu changes it), night shifts or exploring, the weather, and behind
## "More" the highways, giant walls, subway and sewers. The time of night is only asked for exploring: only the full night has
## shifts (NightClock.has_shifts). Says so when the picked city's saved game would be replaced. Every choice goes straight into
## GameSettings; the title scene's view follows the time.
##
## Drop it in: make one, call open() and listen for its signals.

signal closed
signal start_pressed
signal maps_pressed

const FLT_WIDE: float = 720.0
const FLT_LABEL: float = 116.0
const STR_OFF_ON: Array[String] = ["Off", "On"]
## The times to explore at, by CityNight.TimeOfNight, as short as a button needs.
const ARR_TIMES: Array[int] = [CityNight.TimeOfNight.MIDNIGHT, CityNight.TimeOfNight.DUSK, CityNight.TimeOfNight.BEFORE_DAWN,
	CityNight.TimeOfNight.CLOCK, CityNight.TimeOfNight.MIDDAY]
const STR_TIMES: Array[String] = ["Midnight", "Dusk", "Before dawn", "Your own clock", "Midday (testing)"]

## The time picked for exploring, kept while night shifts are picked.
static var intExploreTime: int = CityNight.TimeOfNight.MIDNIGHT

var bolMore: bool = false
var nodPicture: RegionPicture
var nodMap: Label
var nodSeed: Label
var nodKinds: GridContainer
var nodAbout: Label
var nodTimes: Control
var nodMore: Button
var nodMoreRows: VBoxContainer
var nodStart: Button
var nodWarning: Label
## Other cities than the one picked have a saved game.
var bolOthers: bool = false


func _ready() -> void:
	add_theme_stylebox_override("panel", Ui.card_style(0.88))
	custom_minimum_size = Vector2(FLT_WIDE, 0.0)
	if exploring():
		intExploreTime = GameSettings.intTimeOfNight
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.add_theme_constant_override("separation", 13)
	add_child(nodColumn)
	var nodTop: HBoxContainer = HBoxContainer.new()
	nodTop.add_child(Ui.title("New game", 38))
	nodTop.add_spacer(false)
	var nodBack: Button = Ui.side_button("Back", func() -> void: closed.emit(), 46.0)
	nodBack.size_flags_horizontal = Control.SIZE_FILL
	nodBack.custom_minimum_size.x = 100.0
	nodTop.add_child(nodBack)
	nodColumn.add_child(nodTop)
	nodColumn.add_child(_make_map())
	nodKinds = Ui.picks(["Night shifts", "Explore"], 0, _pick_kind, 2, 54.0, 22)
	nodColumn.add_child(nodKinds)
	nodAbout = Ui.soft("")
	nodColumn.add_child(nodAbout)
	nodTimes = Ui.row("Time", Ui.picks(STR_TIMES, ARR_TIMES.find(intExploreTime), func(intPick: int) -> void:
		intExploreTime = ARR_TIMES[intPick]
		GameSettings.intTimeOfNight = intExploreTime
		_refresh(), 3), FLT_LABEL)
	nodColumn.add_child(nodTimes)
	nodColumn.add_child(Ui.row("Weather", Ui.picks(CityWeather.STR_CHOICE_NAMES, GameSettings.intWeather, func(intPick: int) -> void:
		GameSettings.intWeather = intPick), FLT_LABEL))
	nodMore = Ui.side_button("", func() -> void:
		bolMore = not bolMore
		_refresh(), 46.0)
	nodMore.alignment = HORIZONTAL_ALIGNMENT_LEFT
	nodMore.add_theme_font_size_override("font_size", 19)
	nodColumn.add_child(nodMore)
	nodMoreRows = VBoxContainer.new()
	nodMoreRows.add_theme_constant_override("separation", 10)
	nodMoreRows.add_child(Ui.row("Highways", Ui.picks(STR_OFF_ON, int(GameSettings.bolHighways), func(intPick: int) -> void:
		GameSettings.bolHighways = intPick == 1), FLT_LABEL))
	nodMoreRows.add_child(Ui.row("Giant walls", Ui.picks(STR_OFF_ON, int(GameSettings.bolWalls), func(intPick: int) -> void:
		GameSettings.bolWalls = intPick == 1), FLT_LABEL))
	nodMoreRows.add_child(Ui.row("Subway", Ui.picks(STR_OFF_ON, int(GameSettings.bolSubway), func(intPick: int) -> void:
		GameSettings.bolSubway = intPick == 1), FLT_LABEL))
	nodMoreRows.add_child(Ui.row("Sewers", Ui.picks(STR_OFF_ON, int(GameSettings.bolSewers), func(intPick: int) -> void:
		GameSettings.bolSewers = intPick == 1), FLT_LABEL))
	nodColumn.add_child(nodMoreRows)
	nodStart = Ui.main_button("", func() -> void: start_pressed.emit(), 66.0)
	nodColumn.add_child(nodStart)
	nodWarning = Ui.text("", 18)
	nodWarning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nodWarning.add_theme_stylebox_override("normal", Ui.box(Ui.COL_BLOCK, Ui.COL_TEXT, 2, 10.0))
	nodColumn.add_child(nodWarning)


## The map picked, with "Change map" beside it.
func _make_map() -> Control:
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 18)
	nodPicture = RegionPicture.new()
	nodPicture.custom_minimum_size = Vector2(150.0, 100.0)
	nodRow.add_child(nodPicture)
	var nodWords: VBoxContainer = VBoxContainer.new()
	nodWords.alignment = BoxContainer.ALIGNMENT_CENTER
	nodWords.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodRow.add_child(nodWords)
	nodMap = Ui.text("", 26)
	nodWords.add_child(nodMap)
	nodSeed = Ui.soft("", 18)
	nodWords.add_child(nodSeed)
	var nodChange: Button = Ui.side_button("Change map", func() -> void: maps_pressed.emit())
	nodChange.size_flags_horizontal = Control.SIZE_FILL
	nodChange.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nodChange.custom_minimum_size.x = 150.0
	nodRow.add_child(nodChange)
	return Ui.block(nodRow)


## Any time but the full night: no shifts.
static func exploring() -> bool:
	return GameSettings.intTimeOfNight != CityNight.TimeOfNight.FULL_NIGHT


func open() -> void:
	GameSettings.bolOldWalls = false # A new city gets the walls as they are now.
	bolOthers = SavedGame.list().any(func(dicSave: Dictionary) -> bool:
		return SavedGame.path_of(int(dicSave["region_preset"]), int(dicSave["city"])) != SavedGame.path_of(GameSettings.intRegionPreset, GameSettings.intCitySeed))
	show()
	_refresh()
	nodStart.grab_focus.call_deferred()


func _pick_kind(intPick: int) -> void:
	GameSettings.intTimeOfNight = intExploreTime if intPick == 1 else int(CityNight.TimeOfNight.FULL_NIGHT)
	_refresh()


func _refresh() -> void:
	var bolExplore: bool = exploring()
	nodPicture.show_region(MapsMenu.shown_preset(GameSettings.intRegionPreset), GameSettings.intCitySeed)
	nodMap.text = MapsMenu.region_name(GameSettings.intRegionPreset)
	nodSeed.text = "City number %d" % GameSettings.intCitySeed
	for intI: int in nodKinds.get_child_count():
		(nodKinds.get_child(intI) as Button).set_pressed_no_signal(intI == int(bolExplore))
	var resNight: NightSettings = NightSettings.load_shared()
	if not bolExplore:
		nodAbout.text = "Deliver pizza from %s to %s, in %d shifts, saved at each break." % [NightSettings.watch_text(resNight.fltStartHour), NightSettings.watch_text(resNight.fltEndHour), resNight.intShifts]
	elif GameSettings.intTimeOfNight == CityNight.TimeOfNight.CLOCK:
		nodAbout.text = "No shifts, and nothing is saved. The city follows your own clock, and only opens at night."
	else:
		nodAbout.text = "No shifts, and nothing is saved. The city stays at one time of night."
	if not bolExplore and bolOthers:
		nodAbout.text += " Your other cities keep their own saves."
	nodTimes.visible = bolExplore
	nodMoreRows.visible = bolMore
	nodMore.text = "Less" if bolMore else "More: highways %s, giant walls %s, subway %s, sewers %s" % ["on" if GameSettings.bolHighways else "off",
		"on" if GameSettings.bolWalls else "off", "on" if GameSettings.bolSubway else "off", "on" if GameSettings.bolSewers else "off"]
	nodStart.text = "Explore %s" % nodMap.text if bolExplore else "Start night 1"
	var dicSaved: Dictionary = SavedGame.night()
	nodWarning.visible = not bolExplore and not dicSaved.is_empty()
	if nodWarning.visible:
		nodWarning.text = "You have a saved game in this city: night %d, %d credits and what you own there. A new one replaces it at the first break. To keep it, change the map or city number." % [int(dicSaved["night"]) + 1, int(dicSaved["credits"])]
