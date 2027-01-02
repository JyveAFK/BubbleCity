class_name CityStartOptions
extends RefCounted
## What was picked on the city's own start screen (CityStart), kept from launch to launch in user://city_start.cfg. It works on CityOptions, where
## the city reads it. Only for the city by itself: project.godot names this script as "game/start_up" (StartUp). A game names its own there, and
## keeps its own options.

const STR_PATH: String = "user://city_start.cfg"

static var bolSetUp: bool = false
## The city number saved last, and the one before it (-1: none yet).
static var intSavedSeed: int = -1
static var intSeedBefore: int = -1


## The first time only.
static func setup() -> void:
	if bolSetUp:
		return
	bolSetUp = true
	CityControls.ensure()
	_read()
	CityOptions.cbSave = write


static func _read() -> void:
	var objConfig: ConfigFile = ConfigFile.new()
	if objConfig.load(STR_PATH) != OK:
		return
	CityOptions.intCitySeed = clampi(int(objConfig.get_value("city", "number", CityOptions.intCitySeed)), 0, CityMapsMenu.INT_MAX_SEED)
	intSavedSeed = CityOptions.intCitySeed
	intSeedBefore = int(objConfig.get_value("city", "number_before", -1))
	CityOptions.intRegionPreset = OwnMaps.known(int(objConfig.get_value("city", "map", CityOptions.intRegionPreset)))
	CityOptions.intTimeOfNight = clampi(int(objConfig.get_value("city", "time", CityOptions.intTimeOfNight)), 0, CityNight.STR_TIME_NAMES.size() - 1)
	CityOptions.intWeather = clampi(int(objConfig.get_value("city", "weather", CityOptions.intWeather)), 0, CityWeather.STR_CHOICE_NAMES.size() - 1)
	CityOptions.bolHighways = bool(objConfig.get_value("city", "highways", CityOptions.bolHighways))
	CityOptions.bolWalls = bool(objConfig.get_value("city", "walls", CityOptions.bolWalls))
	CityOptions.bolSubway = bool(objConfig.get_value("city", "subway", CityOptions.bolSubway))
	CityOptions.bolSewers = bool(objConfig.get_value("city", "sewers", CityOptions.bolSewers))
	CityOptions.fltFlySpeed = float(objConfig.get_value("fly", "speed", CityOptions.fltFlySpeed))


static func write() -> void:
	if intSavedSeed >= 0 and CityOptions.intCitySeed != intSavedSeed:
		intSeedBefore = intSavedSeed
	intSavedSeed = CityOptions.intCitySeed
	var objConfig: ConfigFile = ConfigFile.new()
	objConfig.set_value("city", "number", CityOptions.intCitySeed)
	objConfig.set_value("city", "number_before", intSeedBefore)
	objConfig.set_value("city", "map", CityOptions.intRegionPreset)
	objConfig.set_value("city", "time", CityOptions.intTimeOfNight)
	objConfig.set_value("city", "weather", CityOptions.intWeather)
	objConfig.set_value("city", "highways", CityOptions.bolHighways)
	objConfig.set_value("city", "walls", CityOptions.bolWalls)
	objConfig.set_value("city", "subway", CityOptions.bolSubway)
	objConfig.set_value("city", "sewers", CityOptions.bolSewers)
	objConfig.set_value("fly", "speed", CityOptions.fltFlySpeed)
	var intError: Error = objConfig.save(STR_PATH)
	if intError != OK:
		push_warning("[CityStart] Could not save %s: %s" % [STR_PATH, error_string(intError)])
