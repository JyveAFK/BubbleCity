class_name MissionLibrary
extends RefCounted
## Every mission there is: the files in game/missions/list/, one each (Mission). They go to GitHub with the rest and into an exported
## game. The mission editor opens and saves them; the game reads them once, as the world starts. A mission being tried out from the
## editor (MissionTry) stands in for its file.

const STR_FOLDER: String = "res://game/missions/list/"


## All of them by name of file, also those switched off.
static func all() -> Array[Mission]:
	var arrOut: Array[Mission] = []
	for strFile: String in KitLibrary.files(STR_FOLDER):
		var resMission: Mission = load(strFile) as Mission
		if resMission == null:
			push_warning("%s is not a mission" % strFile)
		elif MissionTry.resTry == null or MissionTry.resTry.strId != resMission.strId:
			arrOut.append(resMission)
	if MissionTry.resTry != null:
		arrOut.append(MissionTry.resTry)
	return arrOut


## Those that are news by themselves.
static func news() -> Array[Mission]:
	return all().filter(func(resMission: Mission) -> bool: return resMission.intComes == Mission.Comes.NEWS)


## Those that are only parts of a mission for a whole shift.
static func parts() -> Array[Mission]:
	return all().filter(func(resMission: Mission) -> bool: return resMission.intComes == Mission.Comes.PART)


## The mission with this id, or null.
static func by_id(strId: String) -> Mission:
	for resMission: Mission in all():
		if resMission.strId == strId:
			return resMission
	return null


## A file's name, and a mission's id, from what it is called: "Main roads jammed" is main_roads_jammed. "" if it has no letters or
## numbers to make one from.
static func id_for(strName: String) -> String:
	var strOut: String = KitLibrary.path_for(strName).get_file().get_basename()
	while strOut.contains("__"):
		strOut = strOut.replace("__", "_")
	return strOut


static func path_for(strId: String) -> String:
	return "%s%s.tres" % [STR_FOLDER, strId]


static func save(resMission: Mission, strPath: String) -> Error:
	DirAccess.make_dir_recursive_absolute(STR_FOLDER)
	var resOut: Mission = resMission.copy()
	var enmError: Error = ResourceSaver.save(resOut, strPath)
	if enmError == OK:
		resOut.take_over_path(strPath)
	return enmError
