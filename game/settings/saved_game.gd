class_name SavedGame
extends RefCounted
## The saved games, one for each city: a city is a map (region) and its city number (seed). Each is written at the pizza
## place between two shifts (BreakScreen), and carried on from on the title: Continue for the one played last, SavesMenu
## for any of them, by map. It holds the city's choices, which night and shift come next, where the pizza place is, your credits,
## the orders you still carry, how you stand with the factions, your vehicles' damage and fuel, and what you own and have
## fitted (CourierKit): nothing is shared between cities. The city itself comes from its seed.

const STR_FOLDER: String = "user://saves"
## The one saved game of older versions: moved into the folder the first time it is seen, and kept beside it as a .bak.
const STR_OLD_PATH: String = "user://night.cfg"
const INT_VERSION: int = 1
## The most letters in a save's name.
const INT_NAME_LONG: int = 32

## Set by the title's Continue: the world starts from the saved game instead of a new night.
static var bolContinue: bool = false
static var bolOldMoved: bool = false


## A city's saved game: its map by the file's name, as in "miami_42.cfg", or by its number for a map of yours (OwnMaps), as in "map1001_42.cfg".
static func path_of(intPreset: int, intSeed: int) -> String:
	if OwnMaps.is_own(intPreset):
		return "%s/map%d_%d.cfg" % [STR_FOLDER, intPreset, intSeed]
	var strRegion: String = CityRegionPreset.STR_PRESET_PATHS[MapsMenu.shown_preset(intPreset)].get_file().get_basename()
	return "%s/%s_%d.cfg" % [STR_FOLDER, strRegion if not strRegion.is_empty() else "own", intSeed]


## Every city with a saved game, the one played last first: what night() gives, with {city, region_preset, saved_at, name} (name: yours for it, or "").
static func list() -> Array[Dictionary]:
	_move_old()
	var arrOut: Array[Dictionary] = []
	for strFile: String in DirAccess.get_files_at(STR_FOLDER) if DirAccess.dir_exists_absolute(STR_FOLDER) else PackedStringArray():
		var strPath: String = STR_FOLDER.path_join(strFile)
		var objConfig: ConfigFile = _read(strPath) if strFile.get_extension() == "cfg" else null
		if objConfig == null:
			continue
		var intSeed: int = int(objConfig.get_value("city", "seed", 1))
		var intPreset: int = int(objConfig.get_value("city", "region_preset", 0))
		if path_of(intPreset, intSeed) != strPath:
			continue # A copy made by hand: it would open the city's own.
		if OwnMaps.is_own(intPreset) and not OwnMaps.exists(intPreset):
			continue # Its map's file is gone. The save stays, for if that comes back.
		var dicSave: Dictionary = _night_of(objConfig)
		dicSave.merge({"city": intSeed, "region_preset": intPreset, "saved_at": int(objConfig.get_value("meta", "saved_at", 0)),
			"name": str(objConfig.get_value("meta", "name", ""))})
		arrOut.append(dicSave)
	arrOut.sort_custom(func(dicA: Dictionary, dicB: Dictionary) -> bool: return int(dicA["saved_at"]) > int(dicB["saved_at"]))
	return arrOut


## How many saved games there are on a map, by their files' names: also those that can't be read.
static func count_on(intPreset: int) -> int:
	var strStart: String = path_of(intPreset, 0).get_file().trim_suffix("0.cfg")
	var intOut: int = 0
	for strFile: String in DirAccess.get_files_at(STR_FOLDER) if DirAccess.dir_exists_absolute(STR_FOLDER) else PackedStringArray():
		if strFile.begins_with(strStart) and strFile.get_extension() == "cfg":
			intOut += 1
	return intOut


## Saves the city as it is set up now, with the shift to start with next, over that city's last one, whose name it keeps.
static func save(intNight: int, intShift: int, intNightSeed: int, fltHomeX: float, fltHomeZ: float, intCredits: int, arrOrders: Array,
		arrStanding: Array, dicWear: Dictionary, dicKit: Dictionary, dicBases: Dictionary = {}) -> bool:
	var objConfig: ConfigFile = ConfigFile.new()
	objConfig.set_value("meta", "version", INT_VERSION)
	objConfig.set_value("meta", "saved_at", int(Time.get_unix_time_from_system()))
	var objLast: ConfigFile = _read(path_of(GameSettings.intRegionPreset, GameSettings.intCitySeed))
	if objLast != null:
		objConfig.set_value("meta", "name", str(objLast.get_value("meta", "name", "")))
	objConfig.set_value("city", "seed", GameSettings.intCitySeed)
	objConfig.set_value("city", "weather", GameSettings.intWeather)
	objConfig.set_value("city", "region_preset", MapsMenu.shown_preset(GameSettings.intRegionPreset))
	objConfig.set_value("city", "highways", GameSettings.bolHighways)
	objConfig.set_value("city", "walls", GameSettings.bolWalls)
	objConfig.set_value("city", "old_walls", GameSettings.bolOldWalls)
	objConfig.set_value("city", "subway", GameSettings.bolSubway)
	objConfig.set_value("city", "sewers", GameSettings.bolSewers)
	objConfig.set_value("night", "night", intNight)
	objConfig.set_value("night", "shift", intShift)
	objConfig.set_value("night", "seed", intNightSeed)
	objConfig.set_value("home", "x", fltHomeX)
	objConfig.set_value("home", "z", fltHomeZ)
	objConfig.set_value("courier", "credits", intCredits)
	objConfig.set_value("courier", "orders", arrOrders)
	objConfig.set_value("courier", "standing", arrStanding)
	objConfig.set_value("courier", "wear", dicWear)
	objConfig.set_value("courier", "kit", dicKit)
	objConfig.set_value("courier", "bases", dicBases)
	return _write(objConfig, path_of(GameSettings.intRegionPreset, GameSettings.intCitySeed))


## Gives a city's saved game a name of yours, or takes it away with "". When it was saved stays as it was.
static func rename(intPreset: int, intSeed: int, strNew: String) -> bool:
	var objConfig: ConfigFile = _read(path_of(intPreset, intSeed))
	if objConfig == null:
		return false
	objConfig.set_value("meta", "name", strNew.strip_edges().left(INT_NAME_LONG))
	return _write(objConfig, path_of(intPreset, intSeed))


## Deletes a city's saved game for good.
static func delete(intPreset: int, intSeed: int) -> bool:
	var strPath: String = path_of(intPreset, intSeed)
	var intError: Error = DirAccess.remove_absolute(strPath)
	if intError != OK:
		push_warning("[SavedGame] Could not delete %s: %s" % [strPath, error_string(intError)])
	return intError == OK


## Sets this city up as it was saved (GameSettings), for the world to load. False if it has no saved game.
static func apply(intPreset: int, intSeed: int) -> bool:
	var objConfig: ConfigFile = _read(path_of(intPreset, intSeed))
	if objConfig == null or (OwnMaps.is_own(intPreset) and not OwnMaps.exists(intPreset)):
		return false
	GameSettings.intCitySeed = clampi(int(objConfig.get_value("city", "seed", 1)), 0, GameSettings.INT_MAX_SEED)
	GameSettings.intWeather = clampi(int(objConfig.get_value("city", "weather", 0)), 0, CityWeather.STR_CHOICE_NAMES.size() - 1)
	GameSettings.intRegionPreset = OwnMaps.known(int(objConfig.get_value("city", "region_preset", 0)))
	GameSettings.bolHighways = false
	GameSettings.bolWalls = false
	GameSettings.bolOldWalls = false
	GameSettings.read_loops(objConfig)
	GameSettings.bolSubway = bool(objConfig.get_value("city", "subway", false))
	GameSettings.bolSewers = bool(objConfig.get_value("city", "sewers", false))
	GameSettings.intTimeOfNight = CityNight.TimeOfNight.FULL_NIGHT
	return true


## The saved game of a city, the one GameSettings has if none is given, or empty: the night, shift and night's seed to start
## with, the pizza place, and what you had: {night, shift, seed, x, z, credits, orders, standing, wear, kit}
## (orders: DeliveryOrder.to_save; standing: CityFactions.arrStanding; wear: VehicleWear.to_save; kit: CourierKit.to_save).
static func night(intPreset: int = GameSettings.intRegionPreset, intSeed: int = GameSettings.intCitySeed) -> Dictionary:
	_move_old()
	var objConfig: ConfigFile = _read(path_of(intPreset, intSeed))
	return _night_of(objConfig) if objConfig != null else {}


static func _night_of(objConfig: ConfigFile) -> Dictionary:
	return {"night": int(objConfig.get_value("night", "night", 0)), "shift": int(objConfig.get_value("night", "shift", 0)),
		"seed": int(objConfig.get_value("night", "seed", 0)), "x": float(objConfig.get_value("home", "x", 0.0)), "z": float(objConfig.get_value("home", "z", 0.0)),
		"credits": int(objConfig.get_value("courier", "credits", 0)), "orders": objConfig.get_value("courier", "orders", []),
		"standing": objConfig.get_value("courier", "standing", []), "wear": objConfig.get_value("courier", "wear", {}),
		"kit": objConfig.get_value("courier", "kit", {}), "bases": objConfig.get_value("courier", "bases", {})}


static func _read(strPath: String) -> ConfigFile:
	var objConfig: ConfigFile = ConfigFile.new()
	if not FileAccess.file_exists(strPath) or objConfig.load(strPath) != OK or int(objConfig.get_value("meta", "version", 0)) != INT_VERSION:
		return null
	return objConfig


static func _write(objConfig: ConfigFile, strPath: String) -> bool:
	DirAccess.make_dir_recursive_absolute(STR_FOLDER)
	var intError: Error = objConfig.save(strPath)
	if intError != OK:
		push_warning("[SavedGame] Could not save to %s: %s" % [strPath, error_string(intError)])
	return intError == OK


## The saved game of an older version becomes its city's, unless that city has a newer one. The old file stays as a .bak.
static func _move_old() -> void:
	if bolOldMoved:
		return
	bolOldMoved = true
	var objConfig: ConfigFile = _read(STR_OLD_PATH)
	if objConfig == null:
		return
	var intPreset: int = MapsMenu.shown_preset(int(objConfig.get_value("city", "region_preset", 0)))
	var strPath: String = path_of(intPreset, int(objConfig.get_value("city", "seed", 1)))
	var intSavedAt: int = int(FileAccess.get_modified_time(STR_OLD_PATH))
	var objNewer: ConfigFile = _read(strPath)
	if objNewer == null or int(objNewer.get_value("meta", "saved_at", 0)) < intSavedAt:
		objConfig.set_value("city", "region_preset", intPreset)
		objConfig.set_value("meta", "saved_at", intSavedAt)
		if objNewer != null:
			DirAccess.copy_absolute(strPath, strPath + ".bak")
		if not _write(objConfig, strPath):
			return
	DirAccess.rename_absolute(STR_OLD_PATH, STR_OLD_PATH + ".bak")
