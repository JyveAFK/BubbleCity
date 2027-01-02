class_name OwnMaps
extends RefCounted
## The maps you made yourself in the terrain editor (bubble_city/terrain/editor/), and the one place that turns a map's number
## into its region preset. A map of yours is one of the game's maps with its ground set differently: the file holds which map
## it is made from, your name for it and the values (LandValues). The water, districts, roads and so on stay those of the map
## it is made from, which is never changed itself.
## A map made from scratch (CityNewMapMenu) has its water, bands, city size and lakes from its own layout (MapLayout) as well.
##
## The game's own maps are numbered as in CityRegionPreset.STR_PRESET_PATHS; yours from INT_FIRST up. A number is never used
## again, so a saved game (SavedGame) can't end up on another map than its own. One file each in user://maps/, because
## an exported game can't write anywhere else.

const STR_FOLDER: String = "user://maps"
const INT_FIRST: int = 1001
const INT_VERSION: int = 1
## The most letters in a name.
const INT_NAME_LONG: int = 28
## Remembers the last number given out.
const STR_COUNT_PATH: String = "user://maps/count.txt"

## Read from the files once: number -> {name, base, values, layout, city}.
static var dicMaps: Dictionary[int, Dictionary] = {}
static var bolRead: bool = false


## The numbers of all your maps, oldest first.
static func list() -> Array[int]:
	_read_all()
	var arrOut: Array[int] = []
	arrOut.assign(dicMaps.keys())
	arrOut.sort()
	return arrOut


static func is_own(intMap: int) -> bool:
	return intMap >= INT_FIRST


## Whether there is a map with this number, the game's or yours.
static func exists(intMap: int) -> bool:
	if not is_own(intMap):
		return intMap >= 0 and intMap < CityRegionPreset.STR_PRESET_PATHS.size()
	_read_all()
	return dicMaps.has(intMap)


## intMap if there is such a map; a number out of range becomes the nearest of the game's, and a map of yours that is gone the city
## settings' own (0).
static func known(intMap: int) -> int:
	if exists(intMap):
		return intMap
	return 0 if is_own(intMap) else clampi(intMap, 0, CityRegionPreset.STR_PRESET_PATHS.size() - 1)


static func name_of(intMap: int) -> String:
	return str(dicMaps[intMap]["name"]) if is_own(intMap) and exists(intMap) else ""


## The game's map that a map is made from: itself, if it is one.
static func base_of(intMap: int) -> int:
	if not is_own(intMap):
		return known(intMap)
	return int(dicMaps[intMap]["base"]) if exists(intMap) else 0


## What you set on it (LandValues' names), or nothing for one of the game's.
static func values_of(intMap: int) -> Dictionary[String, float]:
	var dicOut: Dictionary[String, float] = {}
	if is_own(intMap) and exists(intMap):
		dicOut.assign(dicMaps[intMap]["values"])
	return dicOut


## What a map made from scratch has each way (MapLayout), or nothing for any other.
static func layout_of(intMap: int) -> Dictionary[String, float]:
	var dicOut: Dictionary[String, float] = {}
	if is_own(intMap) and exists(intMap):
		dicOut.assign(dicMaps[intMap]["layout"])
	return dicOut


## The number of the map under one made from scratch.
static func blank_base() -> int:
	for intPreset: int in CityRegionPreset.STR_PRESET_PATHS.size():
		if _file_name(intPreset) == MapLayout.STR_BASE:
			return intPreset
	return 1


## A map's region preset; null for 0 (the city settings' own) and for one that isn't there.
static func preset(intMap: int) -> CityRegionPreset:
	if not is_own(intMap):
		var strPath: String = CityRegionPreset.STR_PRESET_PATHS[known(intMap)]
		return load(strPath) as CityRegionPreset if strPath != "" else null
	if not exists(intMap):
		return null
	return made_from(base_of(intMap), values_of(intMap), name_of(intMap), layout_of(intMap))


## One of the game's maps with these values, and this layout if there is one, whether or not it is saved.
static func made_from(intBase: int, dicValues: Dictionary[String, float], strName: String, dicLayout: Dictionary[String, float] = {}) -> CityRegionPreset:
	var resBase: CityRegionPreset = preset(intBase)
	if resBase == null:
		resBase = (load(LandSurvey.STR_CITY_SETTINGS) as CitySettings).region_preset()
	if not dicLayout.is_empty():
		# Higher mountains also reach further out, so their height goes in here.
		var dicWith: Dictionary[String, float] = dicLayout.duplicate()
		dicWith["mountain_height"] = dicValues.get("fltMountains", dicLayout.get("mountain_height", MapLayout.blank()["mountain_height"]))
		resBase = resBase.with_overrides(MapLayout.overrides(dicWith))
	var resOut: CityRegionPreset = resBase.with_overrides(LandValues.overrides(resBase, dicValues))
	resOut.strName = strName
	return resOut


## Saves a map, a new one if intMap is 0. Returns its number, or 0 if it could not be written.
static func save(intMap: int, strName: String, intBase: int, dicValues: Dictionary[String, float], dicLayout: Dictionary[String, float] = {}) -> int:
	_read_all()
	DirAccess.make_dir_recursive_absolute(STR_FOLDER)
	var intNumber: int = intMap if is_own(intMap) else _next_number()
	if intNumber == 0:
		return 0
	var strPath: String = _path(intNumber)
	if not _write(_as_config(free_name(strName, intNumber), intBase, dicValues, dicLayout), strPath):
		return 0
	dicMaps[intNumber] = _read(strPath)
	return intNumber


## Deletes a map of yours for good. Not for one that has saved games (CityMapsMenu looks): they could not be opened any more.
static func delete(intMap: int) -> bool:
	if not is_own(intMap) or not exists(intMap):
		return false
	var intError: Error = DirAccess.remove_absolute(_path(intMap))
	if intError != OK:
		push_warning("[OwnMaps] Could not delete %s: %s" % [_path(intMap), error_string(intError)])
		return false
	dicMaps.erase(intMap)
	return true


## A name as it will be saved: not empty, not too long, and with a number behind it if another map has it already.
static func free_name(strWanted: String, intMap: int = 0) -> String:
	var strName: String = strWanted.strip_edges().left(INT_NAME_LONG).strip_edges()
	if strName == "":
		strName = "My map"
	var arrTaken: Array[String] = []
	for intPreset: int in CityRegionPreset.STR_PRESET_NAMES.size():
		arrTaken.append(CityRegionPreset.STR_PRESET_NAMES[intPreset].get_slice(":", 0).to_lower())
	for intOther: int in list():
		if intOther != intMap:
			arrTaken.append(name_of(intOther).to_lower())
	var strOut: String = strName
	var intTry: int = 2
	var arrWords: PackedStringArray = strName.split(" ")
	if arrTaken.has(strOut.to_lower()) and arrWords.size() > 1 and arrWords[-1].is_valid_int():
		strName = strName.trim_suffix(" " + arrWords[-1]) # "Hills 3" after "Hills 2", not "Hills 2 2".
	while arrTaken.has(strOut.to_lower()):
		strOut = "%s %d" % [strName, intTry]
		intTry += 1
	return strOut


## The region meant by 0, "From the city settings": one of the others, or 0 if it is one of its own.
static func shown_preset(intPreset: int) -> int:
	if intPreset != 0:
		var intKnown: int = known(intPreset)
		return intKnown if intKnown != 0 else shown_preset(0)
	var resOwn: CityRegionPreset = (load(LandSurvey.STR_CITY_SETTINGS) as CitySettings).resRegionPreset
	return maxi(CityRegionPreset.STR_PRESET_PATHS.find(resOwn.resource_path), 0) if resOwn != null else 0


## "Miami" of "Miami: long beach island, ...", and the rest of it.
static func region_name(intPreset: int) -> String:
	if is_own(shown_preset(intPreset)):
		return name_of(intPreset)
	return CityRegionPreset.STR_PRESET_NAMES[shown_preset(intPreset)].get_slice(":", 0)


## What a map of yours is made from: "Seattle" or "scratch". Empty for one of the game's.
static func made_from_name(intPreset: int) -> String:
	if not is_own(shown_preset(intPreset)):
		return ""
	return region_name(base_of(intPreset)) if layout_of(intPreset).is_empty() else "scratch"


# ---------------------------------------------------------------- to another project and back

## Each project keeps its own maps, so this is how one goes from one to the other: the same file as in user://maps/, with the city number you
## had with it. False if it could not be written.
static func to_file(intMap: int, intSeed: int, strPath: String) -> bool:
	if not is_own(intMap) or not exists(intMap):
		return false
	var objConfig: ConfigFile = _as_config(name_of(intMap), base_of(intMap), values_of(intMap), layout_of(intMap))
	objConfig.set_value("city", "number", intSeed)
	return _write(objConfig, strPath)


## Adds the map in such a file to yours, as a new one: [its number here, its city number or -1]. Empty if it can't be read or kept.
static func from_file(strPath: String) -> Array[int]:
	var dicMap: Dictionary = _read(strPath)
	if dicMap.is_empty():
		return []
	var dicValues: Dictionary[String, float] = dicMap["values"]
	var dicLayout: Dictionary[String, float] = dicMap["layout"]
	var intNumber: int = save(0, str(dicMap["name"]), int(dicMap["base"]), dicValues, dicLayout)
	if intNumber == 0:
		return []
	return [intNumber, int(dicMap["city"])]


# ---------------------------------------------------------------- the files

static func _as_config(strName: String, intBase: int, dicValues: Dictionary[String, float], dicLayout: Dictionary[String, float]) -> ConfigFile:
	var objConfig: ConfigFile = ConfigFile.new()
	objConfig.set_value("map", "version", INT_VERSION)
	objConfig.set_value("map", "name", strName)
	objConfig.set_value("map", "base", _file_name(intBase))
	for strValue: String in dicValues:
		objConfig.set_value("land", strValue, dicValues[strValue])
	for strValue: String in dicLayout:
		objConfig.set_value("layout", strValue, dicLayout[strValue])
	return objConfig


## Under another name first, so that quitting halfway never leaves half a file.
static func _write(objConfig: ConfigFile, strPath: String) -> bool:
	var intError: Error = objConfig.save(strPath + ".part")
	if intError == OK:
		intError = DirAccess.rename_absolute(strPath + ".part", strPath)
	if intError != OK:
		push_warning("[OwnMaps] Could not save to %s: %s" % [strPath, error_string(intError)])
	return intError == OK


static func _path(intMap: int) -> String:
	return STR_FOLDER.path_join("map%d.cfg" % intMap)


## "seattle": the maps' order in the list may change, their files' names don't.
static func _file_name(intBase: int) -> String:
	return CityRegionPreset.STR_PRESET_PATHS[known(intBase)].get_file().get_basename()


static func _read_all() -> void:
	if bolRead:
		return
	bolRead = true
	if not DirAccess.dir_exists_absolute(STR_FOLDER):
		return
	for strFile: String in DirAccess.get_files_at(STR_FOLDER):
		var intMap: int = strFile.get_basename().trim_prefix("map").to_int()
		if strFile != "map%d.cfg" % intMap or not is_own(intMap):
			continue
		var dicMap: Dictionary = _read(STR_FOLDER.path_join(strFile))
		if not dicMap.is_empty():
			dicMaps[intMap] = dicMap


static func _read(strPath: String) -> Dictionary:
	var objConfig: ConfigFile = ConfigFile.new()
	# A file from someone else must hold nothing but words and numbers: Godot would make any object written in it, scripts and all.
	var strText: String = FileAccess.get_file_as_string(strPath)
	if strText.contains("Object(") or strText.contains("Resource(") or objConfig.parse(strText) != OK or int(_number(objConfig, "map", "version")) != INT_VERSION:
		push_warning("[OwnMaps] Could not read %s" % strPath)
		return {}
	var strBase: String = str(objConfig.get_value("map", "base", ""))
	var intBase: int = -1
	for intPreset: int in CityRegionPreset.STR_PRESET_PATHS.size():
		if _file_name(intPreset) == strBase:
			intBase = intPreset
	if intBase < 0:
		push_warning("[OwnMaps] %s is made from a map that isn't there: %s" % [strPath, strBase])
		return {}
	var dicValues: Dictionary[String, float] = {}
	if objConfig.has_section("land"):
		for strValue: String in objConfig.get_section_keys("land"):
			if LandValues.DIC_SLIDERS.has(strValue):
				dicValues[strValue] = LandValues.fitted(strValue, _number(objConfig, "land", strValue))
			elif LandValues.is_shape(strValue):
				dicValues[strValue] = _number(objConfig, "land", strValue)
		LandValues.set_shapes(dicValues, LandValues.shapes_of(dicValues)) # Within their ranges.
	var dicLayout: Dictionary[String, float] = {}
	if objConfig.has_section("layout"):
		for strValue: String in objConfig.get_section_keys("layout"):
			dicLayout[strValue] = _number(objConfig, "layout", strValue)
		dicLayout = MapLayout.fitted(dicLayout)
	return {"name": str(objConfig.get_value("map", "name", "My map")), "base": intBase, "values": dicValues, "layout": dicLayout,
		"city": int(_number(objConfig, "city", "number", -1.0))}


## 0 for what is no number.
static func _number(objConfig: ConfigFile, strSection: String, strValue: String, fltElse: float = 0.0) -> float:
	var varValue: Variant = objConfig.get_value(strSection, strValue, fltElse)
	return float(varValue) if (varValue is float or varValue is int) and is_finite(float(varValue)) else 0.0


## Counted in a file of its own, so a deleted map's number is not given out again. 0 if that can't be written.
static func _next_number() -> int:
	var intLast: int = INT_FIRST - 1
	if FileAccess.file_exists(STR_COUNT_PATH):
		intLast = maxi(intLast, FileAccess.get_file_as_string(STR_COUNT_PATH).to_int())
	for intMap: int in list():
		intLast = maxi(intLast, intMap)
	var objFile: FileAccess = FileAccess.open(STR_COUNT_PATH, FileAccess.WRITE)
	if objFile == null:
		push_warning("[OwnMaps] Could not write %s: %s" % [STR_COUNT_PATH, error_string(FileAccess.get_open_error())])
		return 0
	objFile.store_string(str(intLast + 1))
	return intLast + 1
