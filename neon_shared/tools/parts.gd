extends SceneTree
## Looks after the parts of this project that come from another repository: fixed copies, each in folders of its own, listed in parts.cfg at the top of
## the project with the commit they were taken from. Needs git. Without a window:
##   godot --headless --path . -s neon_shared/tools/parts.gd
##       checks that nobody changed a copy here, as the next update would undo it. Ends in ALL GOOD, or lists the files.
##   godot --headless --path . -s neon_shared/tools/parts.gd -- --update=bubble_city
##       takes the newest version of a part (its main branch); --commit=... takes another one, --repo=... takes it from a folder on this machine.
##       It stops if a copy was changed here; --force replaces it all the same. Look over what it did with git, then run the other checks.
## A change to a part goes into its own repository first, and comes here with an update.

const STR_LIST: String = "res://parts.cfg"
## Where the other repositories are kept between runs. Godot leaves this folder alone and git ignores it.
const STR_CLONES: String = "res://.godot/parts"
## Made by the editor beside other files, and different on each machine.
const ARR_EDITORS: Array[String] = ["uid", "import"]

var cfgList: ConfigFile = ConfigFile.new()


func _initialize() -> void:
	if cfgList.load(STR_LIST) != OK or cfgList.get_sections().is_empty():
		print("NOT CHECKED: there is no parts.cfg here, so nothing comes from another repository")
		quit(1)
		return
	var dicArgs: Dictionary[String, String] = {}
	for strArg: String in OS.get_cmdline_user_args():
		dicArgs[strArg.get_slice("=", 0)] = strArg.get_slice("=", 1) if strArg.contains("=") else ""
	var bolGood: bool = _update(dicArgs) if dicArgs.has("--update") else _check()
	quit(0 if bolGood else 1)


func _check() -> bool:
	var intFound: int = 0
	for strPart: String in cfgList.get_sections():
		print("%s: %s" % [strPart, _version(strPart)])
		if _is_as_taken(strPart):
			continue
		var pckChanged: PackedStringArray = _changed_files(strPart)
		intFound += maxi(pckChanged.size(), 1)
		if pckChanged.is_empty():
			print("  changed here, and the original could not be fetched to see where")
		for strLine: String in pckChanged:
			print("  ", strLine)
	print("ALL GOOD" if intFound == 0 else "%d CHANGED: make these changes in the part's own repository, then update it here" % intFound)
	return intFound == 0


func _update(dicArgs: Dictionary[String, String]) -> bool:
	var strPart: String = dicArgs["--update"]
	if not cfgList.has_section(strPart):
		print("NOT UPDATED: parts.cfg has no part \"%s\", only %s" % [strPart, ", ".join(cfgList.get_sections())])
		return false
	if not dicArgs.has("--force") and str(cfgList.get_value(strPart, "checksum", "")) != "" and not _is_as_taken(strPart):
		print("NOT UPDATED: %s was changed here. Run this without --update to see where, or add --force to lose those changes." % strPart)
		return false
	var strFolder: String = _fetch(strPart, dicArgs.get("--commit", ""), dicArgs.get("--repo", ""))
	if strFolder == "":
		print("NOT UPDATED")
		return false
	# Everything is read before anything here is changed.
	var dicNew: Dictionary[String, PackedByteArray] = {}
	for strFile: String in _listed_files(strFolder, strPart):
		dicNew[strFile] = FileAccess.get_file_as_bytes(strFolder.path_join(strFile))
	if dicNew.is_empty():
		print("NOT UPDATED: that version has none of the folders %s" % ", ".join(_folders(strPart)))
		return false
	for strFile: String in _files_here(strPart, true):
		var strOf: String = strFile.get_basename() if ARR_EDITORS.has(strFile.get_extension()) else strFile
		if not dicNew.has(strOf) and not dicNew.has(strFile):
			DirAccess.remove_absolute("res://" + strFile)
	for strFile: String in dicNew:
		DirAccess.make_dir_recursive_absolute(("res://" + strFile).get_base_dir())
		var objFile: FileAccess = FileAccess.open("res://" + strFile, FileAccess.WRITE)
		if objFile == null or not objFile.store_buffer(dicNew[strFile]):
			print("NOT FINISHED: could not write %s" % strFile)
			return false
		objFile.close()
	var strWas: String = _version(strPart)
	cfgList.set_value(strPart, "commit", _git(strFolder, ["rev-parse", "HEAD"]).strip_edges())
	cfgList.set_value(strPart, "checksum", _checksum(strPart))
	cfgList.save(STR_LIST)
	print("%s: %d files, from %s to %s" % [strPart, dicNew.size(), strWas, _version(strPart)])
	_compare_lists(strPart, strFolder)
	return true


## A part can hold copies itself, such as the vehicles with the shared part. Says so if it was made with another version than the one here.
func _compare_lists(strPart: String, strFolder: String) -> void:
	var cfgTheirs: ConfigFile = ConfigFile.new()
	if cfgTheirs.load(strFolder.path_join("parts.cfg")) != OK:
		return
	for strOther: String in cfgTheirs.get_sections():
		if cfgList.has_section(strOther) and cfgTheirs.get_value(strOther, "checksum", "") != cfgList.get_value(strOther, "checksum", ""):
			print("NOTE: %s was made with %s %s, and here it is %s" % [strPart, strOther, str(cfgTheirs.get_value(strOther, "commit", "")).left(10), _version(strOther)])


func _version(strPart: String) -> String:
	var strCommit: String = str(cfgList.get_value(strPart, "commit", ""))
	return strCommit.left(10) if strCommit != "" else "nothing yet"


func _folders(strPart: String) -> PackedStringArray:
	return PackedStringArray(cfgList.get_value(strPart, "folders", []) as Array)


func _is_as_taken(strPart: String) -> bool:
	return _checksum(strPart) == str(cfgList.get_value(strPart, "checksum", ""))


## The files of a part in this project, sorted. Without bolAll not those the editor makes.
func _files_here(strPart: String, bolAll: bool = false) -> PackedStringArray:
	var pckOut: PackedStringArray = []
	for strFolder: String in _folders(strPart):
		_add_files(strFolder, bolAll, pckOut)
	pckOut.sort()
	return pckOut


func _add_files(strFolder: String, bolAll: bool, pckOut: PackedStringArray) -> void:
	if not DirAccess.dir_exists_absolute("res://" + strFolder):
		return
	for strFile: String in DirAccess.get_files_at("res://" + strFolder):
		if bolAll or not ARR_EDITORS.has(strFile.get_extension()):
			pckOut.append(strFolder.path_join(strFile))
	for strInside: String in DirAccess.get_directories_at("res://" + strFolder):
		_add_files(strFolder.path_join(strInside), bolAll, pckOut)


## One number for all of a part's files here.
func _checksum(strPart: String) -> String:
	var pckLines: PackedStringArray = []
	for strFile: String in _files_here(strPart):
		pckLines.append("%s %s" % [_hash_of("res://" + strFile), strFile])
	return "\n".join(pckLines).sha256_text()


## Git on Windows may write its text files with other line ends, so those don't count.
func _hash_of(strPath: String) -> String:
	return FileAccess.get_file_as_bytes(strPath).hex_encode().replace("0d0a", "0a").sha256_text()


## What is different here from the version in parts.cfg, one line for each file.
func _changed_files(strPart: String) -> PackedStringArray:
	var pckOut: PackedStringArray = []
	var strFolder: String = _fetch(strPart, str(cfgList.get_value(strPart, "commit", "")), "")
	if strFolder == "":
		return pckOut
	var pckHere: PackedStringArray = _files_here(strPart)
	for strFile: String in _listed_files(strFolder, strPart):
		if ARR_EDITORS.has(strFile.get_extension()):
			continue
		if not pckHere.has(strFile):
			pckOut.append("gone:    " + strFile)
		elif _hash_of("res://" + strFile) != _hash_of(strFolder.path_join(strFile)):
			pckOut.append("changed: " + strFile)
	for strFile: String in pckHere:
		if not FileAccess.file_exists(strFolder.path_join(strFile)):
			pckOut.append("added:   " + strFile)
	return pckOut


## The files of a part that git has in the folder with its repository.
func _listed_files(strFolder: String, strPart: String) -> PackedStringArray:
	var pckAsk: PackedStringArray = ["-c", "core.quotepath=off", "ls-files", "--"]
	pckAsk.append_array(_folders(strPart))
	return _git(strFolder, pckAsk).replace("\r", "").split("\n", false)


## Gets a part's repository at a commit (empty: its newest main), from strRepo or the one in parts.cfg. Returns its folder, or "" if that failed.
func _fetch(strPart: String, strCommit: String, strRepo: String) -> String:
	var strFolder: String = ProjectSettings.globalize_path(STR_CLONES.path_join(strPart))
	if not DirAccess.dir_exists_absolute(strFolder.path_join(".git")):
		DirAccess.make_dir_recursive_absolute(strFolder)
		if not _git_works(strFolder, ["init", "-q"]):
			return ""
	var strFrom: String = strRepo if strRepo != "" else str(cfgList.get_value(strPart, "repo", ""))
	var strWant: String = strCommit if strCommit != "" else "main"
	if not _git_works(strFolder, ["fetch", "-q", "--depth=1", strFrom, strWant]):
		return ""
	return strFolder if _git_works(strFolder, ["checkout", "-q", "--force", "--detach", "FETCH_HEAD"]) else ""


func _git(strFolder: String, pckWhat: PackedStringArray) -> String:
	var arrSaid: Array = []
	OS.execute("git", PackedStringArray(["-C", strFolder]) + pckWhat, arrSaid)
	return str(arrSaid[0]) if not arrSaid.is_empty() else ""


func _git_works(strFolder: String, pckWhat: PackedStringArray) -> bool:
	var arrSaid: Array = []
	var intCode: int = OS.execute("git", PackedStringArray(["-C", strFolder]) + pckWhat, arrSaid, true)
	if intCode != 0:
		print("git %s: %s" % [pckWhat[0], "".join(PackedStringArray(arrSaid)).strip_edges()])
	return intCode == 0
