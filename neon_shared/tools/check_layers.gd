extends SceneTree
## Checks that the city and the vehicles know nothing of each other, or of the game. A pull request must pass it (CLAUDE.md). Run it without a
## window; it takes a second or two and changes no files:
##   godot --headless --path . -s neon_shared/tools/check_layers.gd
## Each part has a folder of its own at the top of the project (DIC_FOLDERS); a project only has the parts it uses.
##   bubble_city    may name itself and what is shared
##   neon_vehicles  may name themselves and what is shared
##   neon_shared    may name only itself
##   game           may name everything
## Naming is: a class_name in a script's code, or a res:// path in a script, scene, resource or shader. Comments may say anything. The addons may be
## used by all. Each line it prints is one place to mend, and it ends in ALL GOOD when there are none.
## To mend one: where the city or the vehicles need something from the game, they ask for it through something of their own that the game fills in
## (TrafficFleet, SkyFleet, StreetEvents, Rider, WreckRules...: the game's own GameLinks does that).

enum Part { SHARED, CITY, VEHICLES, GAME }

const STR_PARTS: Array[String] = ["shared", "the city", "the vehicles", "the game"]
const DIC_FOLDERS: Dictionary[String, Part] = {"neon_shared": Part.SHARED, "bubble_city": Part.CITY, "neon_vehicles": Part.VEHICLES, "game": Part.GAME}
## What each part may name, by Part.
const ARR_MAY_NAME: Array[Array] = [[Part.SHARED], [Part.SHARED, Part.CITY], [Part.SHARED, Part.VEHICLES], [Part.SHARED, Part.CITY, Part.VEHICLES, Part.GAME]]
const ARR_KINDS: Array[String] = ["gd", "tres", "tscn", "gdshader", "gdshaderinc"]

## Where each class_name is, by name.
var dicClasses: Dictionary[String, String] = {}
var rgxWord: RegEx = RegEx.create_from_string("\\b[A-Z]\\w+")
var rgxPath: RegEx = RegEx.create_from_string("res://[\\w./-]+")
var intFound: int = 0


func _initialize() -> void:
	for dicClass: Dictionary in ProjectSettings.get_global_class_list():
		dicClasses[str(dicClass["class"])] = str(dicClass["path"])
	var pckFiles: PackedStringArray = []
	for strFolder: String in DIC_FOLDERS:
		if DirAccess.dir_exists_absolute("res://" + strFolder):
			pckFiles.append_array(_files_in("res://" + strFolder))
	var arrCount: Array[int] = [0, 0, 0, 0]
	for strFile: String in pckFiles:
		arrCount[_part_of(strFile)] += 1
		if _part_of(strFile) != Part.GAME:
			_check(strFile)
	print("%d files: %d shared, %d of the city, %d of the vehicles, %d of the game" % [pckFiles.size(), arrCount[Part.SHARED], arrCount[Part.CITY],
			arrCount[Part.VEHICLES], arrCount[Part.GAME]])
	# With no classes listed (the project was never imported) or nothing in the shared part, which every project has, nothing was really checked.
	if dicClasses.is_empty() or arrCount[Part.SHARED] == 0:
		print("NOT CHECKED: no classes or files found. Open the project in the editor once first, or run godot --headless --import")
		quit(1)
		return
	print("ALL GOOD" if intFound == 0 else "%d PLACES TO MEND" % intFound)
	quit(0 if intFound == 0 else 1)


func _files_in(strFolder: String) -> PackedStringArray:
	var pckOut: PackedStringArray = []
	for strFile: String in DirAccess.get_files_at(strFolder):
		if ARR_KINDS.has(strFile.get_extension()):
			pckOut.append(strFolder.path_join(strFile))
	for strInside: String in DirAccess.get_directories_at(strFolder):
		pckOut.append_array(_files_in(strFolder.path_join(strInside)))
	return pckOut


## The folder at the top of the project that a path is in.
func _folder_of(strPath: String) -> String:
	return strPath.trim_prefix("res://").get_slice("/", 0)


func _part_of(strPath: String) -> Part:
	return DIC_FOLDERS[_folder_of(strPath)]


func _check(strFile: String) -> void:
	var bolScript: bool = strFile.ends_with(".gd")
	var intLine: int = 0
	for strLine: String in FileAccess.get_file_as_string(strFile).split("\n"):
		intLine += 1
		var strCode: String = _without_comment(strLine, "#" if bolScript else "//" if strFile.contains(".gdshader") else "")
		for objPath: RegExMatch in rgxPath.search_all(strCode):
			_judge(strFile, intLine, objPath.get_string(), objPath.get_string())
		if strCode.begins_with("#include \"") and not strCode.contains("res://"):
			var strNear: String = strFile.get_base_dir().path_join(strCode.get_slice("\"", 1)).simplify_path()
			_judge(strFile, intLine, strNear, strNear)
		if bolScript:
			for objWord: RegExMatch in rgxWord.search_all(_without_strings(strCode)):
				if dicClasses.has(objWord.get_string()):
					_judge(strFile, intLine, objWord.get_string(), dicClasses[objWord.get_string()])


## strName: a class or path named in strFile, which is at strPath.
func _judge(strFile: String, intLine: int, strName: String, strPath: String) -> void:
	if not DIC_FOLDERS.has(_folder_of(strPath)) or ARR_MAY_NAME[_part_of(strFile)].has(_part_of(strPath)):
		return
	intFound += 1
	print("%s:%d  is %s and names %s, of %s" % [strFile, intLine, STR_PARTS[_part_of(strFile)], strName, STR_PARTS[_part_of(strPath)]])


## The line up to strMark, unless that is inside a string, such as a colour's "#ff0000" or a path's //. strMark "": the whole line.
func _without_comment(strLine: String, strMark: String) -> String:
	if strMark == "":
		return strLine
	var intFrom: int = strLine.find(strMark)
	while intFrom >= 0:
		if strLine.substr(0, intFrom).replace("\\\"", "").count("\"") % 2 == 0:
			return strLine.substr(0, intFrom)
		intFrom = strLine.find(strMark, intFrom + 1)
	return strLine


func _without_strings(strCode: String) -> String:
	var pckParts: PackedStringArray = strCode.replace("\\\"", "").split("\"")
	var strOut: String = ""
	for intI: int in range(0, pckParts.size(), 2):
		strOut += pckParts[intI] + " "
	return strOut
