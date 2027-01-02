class_name CityStartMenu
extends CityMapsMenu
## The card of the city's own start screen (CityStart): the maps, and for the one picked the time, the weather and what the city is built with.
## What is picked goes straight into CityOptions. "used" is the big button: fly there. "closed" is Quit.

## By CityNight.TimeOfNight, as short as a button needs.
const DIC_TIMES: Dictionary[int, String] = {CityNight.TimeOfNight.FULL_NIGHT: "Night to dawn", CityNight.TimeOfNight.DUSK: "Dusk",
	CityNight.TimeOfNight.MIDNIGHT: "Midnight", CityNight.TimeOfNight.BEFORE_DAWN: "Before dawn", CityNight.TimeOfNight.MIDDAY: "Midday",
	CityNight.TimeOfNight.CLOCK: "Your own clock"}


func open(intMap: int = -1, intSeed: int = -1) -> void:
	if intSeed >= 0:
		CityOptions.intCitySeed = intSeed # The list's pictures go by it.
	super(intMap, intSeed)
	nodBack.visible = not OS.has_feature("web") # A page can't close itself.


func _title_words() -> String:
	return str(ProjectSettings.get_setting("application/config/name", "The city"))


func _back_words() -> String:
	return "Quit"


func _use_words() -> String:
	return "Fly over %s" % OwnMaps.region_name(intLook)


func _tag_of(_intMap: int) -> String:
	return ""


func _seed_before() -> int:
	return CityStartOptions.intSeedBefore


func _make_choices(nodColumn: VBoxContainer) -> void:
	var arrTimes: Array[int] = DIC_TIMES.keys()
	var arrNames: Array[String] = DIC_TIMES.values()
	nodColumn.add_child(Ui.row("Time", Ui.picks(arrNames, arrTimes.find(CityOptions.intTimeOfNight), func(intPick: int) -> void:
		CityOptions.intTimeOfNight = arrTimes[intPick], 3, 38.0, 17), FLT_LABEL))
	nodColumn.add_child(Ui.row("Weather", Ui.picks(CityWeather.STR_CHOICE_NAMES, CityOptions.intWeather, func(intPick: int) -> void:
		CityOptions.intWeather = intPick, 0, 38.0, 17), FLT_LABEL))
	var nodBuilt: GridContainer = GridContainer.new()
	nodBuilt.columns = 2
	nodBuilt.add_theme_constant_override("h_separation", 30)
	nodBuilt.add_child(Ui.check("Highways", CityOptions.bolHighways, func(bolOn: bool) -> void: CityOptions.bolHighways = bolOn))
	nodBuilt.add_child(Ui.check("Giant walls", CityOptions.bolWalls, func(bolOn: bool) -> void: CityOptions.bolWalls = bolOn))
	nodBuilt.add_child(Ui.check("Subway", CityOptions.bolSubway, func(bolOn: bool) -> void: CityOptions.bolSubway = bolOn))
	nodBuilt.add_child(Ui.check("Sewers", CityOptions.bolSewers, func(bolOn: bool) -> void: CityOptions.bolSewers = bolOn))
	nodColumn.add_child(Ui.row("Built with", nodBuilt, FLT_LABEL))


func _show_look() -> void:
	super()
	CityOptions.intRegionPreset = intLook
	CityOptions.intCitySeed = int(nodSeed.value)


## The list's pictures too, for another city number.
func show_list_pictures() -> void:
	for intMap: int in dicPictures:
		dicPictures[intMap].show_region(intMap, CityOptions.intCitySeed)
