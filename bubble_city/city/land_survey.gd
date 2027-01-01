class_name LandSurvey
extends RefCounted
## Gets the survey of the land (CityAirports: where the airports, skyports and golf courses are, which takes seconds to find) out of the way of
## the start, in three ways:
##
## - What was found is kept in user://surveys/, one small file for each city, and read back the next time that city is
##   laid out. A city is known by everything the search depends on (key()): the city settings with the seed and
##   the region, the scripts that search, and Godot's version. If any of it changes, it is searched for again.
## - An exported game comes with the finished surveys of the first seed, one for every map (addons/land_surveys makes them at
##   each export), so not even its first launch has to search for those.
## - The title starts on the city picked in its menu (prepare()), and the world goes on with that same layout (take()). If the
##   menu changes, the search stops and starts again for the new choice.
##
## All of it is for the main thread, but for _search().

const STR_CITY_SETTINGS: String = "res://bubble_city/city/city_settings.tres"
const STR_FOLDER: String = "user://surveys"
## The ones that come with an exported game, and where they are made before that. The scripts' checksum goes with them.
const STR_SHIPPED: String = "res://surveys"
const STR_MADE: String = "res://.godot/surveys"
const STR_SCRIPTS_FILE: String = "scripts.txt"
## The scripts in these decide where an airport goes.
const ARR_SCRIPT_FOLDERS: Array[String] = ["res://bubble_city/city", "res://bubble_city/city/region", "res://bubble_city/terrain"]
## Settings that do not matter to the search: whole groups of CitySettings, and single ones. Anything new does until it is
## listed here.
const ARR_OTHER_GROUPS: Array[String] = ["Trees", "Materials", "Streaming"]
const ARR_OTHER_SETTINGS: Array[String] = ["bolSewers", "bolSubway", "fltGraveyards", "bolFields"]
## Cities kept; the ones saved longest ago go first.
const INT_KEPT: int = 30
## Raise it if what is in the files changes.
const INT_VERSION: int = 1
## The menu must have been left alone for this long, seconds, before the title starts to search.
const FLT_SETTLE: float = 0.7

## Where the world starts, metres, unless its scene says otherwise.
const VC3_START: Vector3 = Vector3(0.0, 60.0, 120.0)

## The one the title is working on, until a world takes it.
static var objTitle: LandSurvey
static var strScripts: String = ""

var objLayout: CityLayout
var strKey: String = ""
var intTask: int = -1
## The search is to end after the square it is on (the world goes on with the rest), or at once.
var bolHandOver: bool = false


# ---------------------------------------------------------------- the city picked in the menu

## The city settings for the choices in GameSettings. resBase: the ones to start from (null: the game's own).
static func settings_now(resBase: CitySettings) -> CitySettings:
	var resOut: CitySettings = resBase if resBase != null else load(STR_CITY_SETTINGS) as CitySettings
	resOut = resOut.duplicate(true) as CitySettings
	resOut.intMasterSeed = CityOptions.intCitySeed
	resOut.bolHighways = CityOptions.bolHighways
	resOut.bolWalls = CityOptions.bolWalls
	resOut.bolOldWalls = CityOptions.bolOldWalls
	resOut.bolSubway = CityOptions.bolSubway
	resOut.bolSewers = CityOptions.bolSewers
	if ViewOptions.is_light():
		_make_light(resOut, ViewOptions.light())
	var resPreset: CityRegionPreset = OwnMaps.preset(OwnMaps.known(CityOptions.intRegionPreset))
	if resPreset != null:
		resOut.resRegionPreset = resPreset
	return resOut


## Puts the light picture's values (web and phones) into the city settings.
static func _make_light(resCity: CitySettings, resLight: QualitySettings) -> void:
	resCity.fltRingRadius = resLight.fltRingRadius
	resCity.fltRingPerHeight = resLight.fltRingPerHeight
	resCity.fltRingMax = resLight.fltRingMax
	resCity.fltFirstRing = resLight.fltFirstRing
	resCity.fltCacheMemoryMb = resLight.fltCacheMemoryMb
	resCity.bolCacheFromRam = false
	resCity.intWorkers = resLight.intWorkers
	resCity.fltAddBudgetMs = resLight.fltAddBudgetMs
	resCity.fltCollisionRadius = resLight.fltCollisionRadius
	resCity.fltTreeModelDistance = resLight.fltTreeModelDistance
	resCity.fltTreeFadeDistance = minf(resCity.fltTreeFadeDistance, resLight.fltTreeModelDistance * 0.4)
	resCity.intImpostorTileSize = resLight.intTreeTileSize
	resCity.bolImpostorNormalMap = false
	# Each worker with its own copy of the ground, so the main thread, which must never wait in a
	# browser, does not queue behind them for the shared one.
	resCity.bolTaskTerrainCopy = true


## The squares that the first districts round a spot need: [CityAirports.Kind, square].
static func squares_round(objLayoutIn: CityLayout, fltX: float, fltZ: float) -> Array[Array]:
	var arrOut: Array[Array] = []
	_add_squares(arrOut, objLayoutIn.objAirports, 0.0, 0.0) # CityStreamer measures the camera's height from here.
	_add_squares(arrOut, objLayoutIn.objAirports, fltX, fltZ)
	var fltReach: float = objLayoutIn.resSettings.fltFirstRing
	var intReach: int = ceili(fltReach / objLayoutIn.fltCell)
	for intDz: int in range(-intReach, intReach + 1):
		for intDx: int in range(-intReach, intReach + 1):
			_add_squares(arrOut, objLayoutIn.objAirports, fltX + clampf(float(intDx) * objLayoutIn.fltCell, -fltReach, fltReach),
				fltZ + clampf(float(intDz) * objLayoutIn.fltCell, -fltReach, fltReach))
	return arrOut


static func _add_squares(arrTo: Array[Array], objAirports: CityAirports, fltX: float, fltZ: float) -> void:
	for intKind: int in [CityAirports.Kind.AIRPORT, CityAirports.Kind.SKYPORT, CityAirports.Kind.GOLF]:
		if objAirports.arrSquare[intKind] <= 0:
			continue
		var arrSquare: Array = [intKind, objAirports.square_at(intKind, fltX, fltZ)]
		if not arrTo.has(arrSquare):
			arrTo.append(arrSquare)


# ---------------------------------------------------------------- ahead of the start

## Starts on the city picked now, round the world's usual start. Call with nothing going on (stop()).
static func prepare() -> void:
	objTitle = LandSurvey.new()
	objTitle._lay_out(settings_now(null))
	var arrSquares: Array[Array] = squares_round(objTitle.objLayout, VC3_START.x, VC3_START.z)
	objTitle.intTask = WorkerThreadPool.add_task(objTitle._search.bind(arrSquares), true, "Survey the land early")


## On a worker thread.
func _search(arrSquares: Array[Array]) -> void:
	for arrSquare: Array in arrSquares:
		if bolHandOver:
			return
		objLayout.objAirports.site(arrSquare[0], arrSquare[1])


## Calls off what the title is working on, if anything. True once it has ended, soon after: until then, ask again
## each frame.
static func stop() -> bool:
	if objTitle == null:
		return true
	objTitle.bolHandOver = true
	objTitle.objLayout.objAirports.bolStop = true
	if objTitle.intTask >= 0 and not WorkerThreadPool.is_task_completed(objTitle.intTask):
		return false
	objTitle._let_go()
	return true


## The same, waiting for it to end: when the title goes without a world.
static func drop() -> void:
	if not stop():
		objTitle._let_go()


## Whether the title is working on, or done with, the city picked now.
static func is_for_now() -> bool:
	return objTitle != null and not objTitle.bolHandOver and objTitle.strKey == key(settings_now(null))


func _let_go() -> void:
	if intTask >= 0:
		WorkerThreadPool.wait_for_task_completion(intTask)
		intTask = -1
	objTitle = null
	if CityGen.objLayout == objLayout:
		CityGen.objLayout = null
		CityGen.objTerrain = null


## For the world: the layout of its city (its resSettings are the ones to use), the title's if that is the same city. The title's search may still be going
## on: CityAirports.finish() waits for it.
static func take(resSettings: CitySettings) -> CityLayout:
	var objMine: LandSurvey = objTitle
	if objMine != null and objMine.strKey == key(resSettings):
		objMine.bolHandOver = true
		_copy_others(resSettings, objMine.objLayout.resSettings)
		if objMine.intTask >= 0:
			objMine.objLayout.objAirports.dicSearches["title"] = objMine.intTask
		objTitle = null
		return objMine.objLayout
	drop()
	objMine = LandSurvey.new()
	objMine._lay_out(resSettings)
	return objMine.objLayout


## The settings that don't matter to the search may have been changed since it began.
static func _copy_others(resFrom: CitySettings, resTo: CitySettings) -> void:
	var strGroup: String = ""
	for dicProperty: Dictionary in resFrom.get_property_list():
		if int(dicProperty["usage"]) & PROPERTY_USAGE_GROUP:
			strGroup = dicProperty["name"]
		elif _is_kept(dicProperty) and _is_other(strGroup, dicProperty["name"]):
			resTo.set(dicProperty["name"], resFrom.get(dicProperty["name"]))


static func _is_kept(dicProperty: Dictionary) -> bool:
	var intUsage: int = dicProperty["usage"]
	return (intUsage & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0 and (intUsage & PROPERTY_USAGE_STORAGE) != 0


static func _is_other(strGroup: String, strName: String) -> bool:
	return ARR_OTHER_GROUPS.has(strGroup) or ARR_OTHER_SETTINGS.has(strName)


func _lay_out(resSettings: CitySettings) -> void:
	strKey = key(resSettings)
	objLayout = CityLayout.new(resSettings)
	CityGen.objLayout = objLayout
	CityGen.setup_terrain(objLayout, resSettings.intMasterSeed)
	objLayout.objAirports.strSaveKey = strKey
	_read(objLayout.objAirports)


# ---------------------------------------------------------------- kept between launches

## A city's name for its file: everything that decides where the airports are, boiled down.
static func key(resSettings: CitySettings) -> String:
	if strScripts == "":
		strScripts = _scripts()
	return _md5(var_to_bytes([INT_VERSION, strScripts, Engine.get_version_info()["string"], _values(resSettings)]))


static func _md5(pckIn: PackedByteArray) -> String:
	var objHash: HashingContext = HashingContext.new()
	objHash.start(HashingContext.HASH_MD5)
	objHash.update(pckIn)
	return objHash.finish().hex_encode()


## The scripts that search, as one checksum. An exported game holds them in another form (.gdc), so it goes by the checksum
## that came with it, or its shipped surveys would never fit.
static func _scripts() -> String:
	var strShipped: String = STR_SHIPPED.path_join(STR_SCRIPTS_FILE)
	if FileAccess.file_exists(strShipped):
		return FileAccess.get_file_as_string(strShipped)
	var strAll: String = ""
	for strFolder: String in ARR_SCRIPT_FOLDERS:
		for strFile: String in ResourceLoader.list_directory(strFolder):
			if strFile.get_extension() != "gd":
				continue
			var strPath: String = strFolder.path_join(strFile)
			strAll += strFile + FileAccess.get_md5(strPath if FileAccess.file_exists(strPath) else strPath + "c")
	return strAll.md5_text()


## A setting's value with nothing left out, also of the resources in it.
static func _values(varIn: Variant) -> Variant:
	if varIn is Array:
		return (varIn as Array).map(_values)
	if varIn is Texture2D:
		var imgIn: Image = (varIn as Texture2D).get_image()
		return _md5(imgIn.get_data()) if imgIn != null else ""
	if not varIn is Resource:
		return varIn
	var arrOut: Array = []
	var strGroup: String = ""
	for dicProperty: Dictionary in (varIn as Resource).get_property_list():
		var strName: String = dicProperty["name"]
		if int(dicProperty["usage"]) & PROPERTY_USAGE_GROUP:
			strGroup = strName
		elif _is_kept(dicProperty) and not (varIn is CitySettings and _is_other(strGroup, strName)):
			arrOut.append([strName, _values((varIn as Resource).get(strName))])
	return arrOut


static func _path(strKeyIn: String) -> String:
	return STR_FOLDER.path_join(strKeyIn + ".dat")


## What an earlier start found, if this city was surveyed before, or else what came with the game.
static func _read(objAirports: CityAirports) -> void:
	var strPath: String = _path(objAirports.strSaveKey)
	if not FileAccess.file_exists(strPath):
		strPath = STR_SHIPPED.path_join(strPath.get_file())
	if not FileAccess.file_exists(strPath):
		return
	var objFile: FileAccess = FileAccess.open(strPath, FileAccess.READ)
	var varAll: Variant = objFile.get_var() if objFile != null else null
	if varAll is Array:
		objAirports.put_back(varAll)


## Saves what the title has found so far.
static func keep() -> void:
	if objTitle != null:
		save(objTitle.objLayout.objAirports)


## Saves what has been found since the last time.
static func save(objAirports: CityAirports) -> void:
	if not objAirports.bolUnsaved or objAirports.strSaveKey == "" or not OS.is_userfs_persistent():
		return
	DirAccess.make_dir_recursive_absolute(STR_FOLDER)
	var strPath: String = _path(objAirports.strSaveKey)
	if not FileAccess.file_exists(strPath):
		_make_room()
	write(objAirports, strPath)


## Writes what is known to a file; false if it can't. Under another name first, so quitting halfway never leaves half a
## file.
static func write(objAirports: CityAirports, strPath: String) -> bool:
	var arrAll: Array = objAirports.to_keep()
	var objFile: FileAccess = FileAccess.open(strPath + ".part", FileAccess.WRITE)
	if objFile == null:
		print("[LandSurvey] Could not save it (%s)" % error_string(FileAccess.get_open_error()))
		return false
	objFile.store_var(arrAll)
	objFile.close()
	var intError: int = DirAccess.rename_absolute(strPath + ".part", strPath)
	if intError != OK:
		print("[LandSurvey] Could not save it (%s)" % error_string(intError))
	return intError == OK


static func _make_room() -> void:
	var arrFiles: Array[String] = []
	for strFile: String in DirAccess.get_files_at(STR_FOLDER):
		arrFiles.append(STR_FOLDER.path_join(strFile))
	arrFiles.sort_custom(func(strA: String, strB: String) -> bool: return FileAccess.get_modified_time(strA) > FileAccess.get_modified_time(strB))
	for strOld: String in arrFiles.slice(INT_KEPT - 1):
		DirAccess.remove_absolute(strOld)
