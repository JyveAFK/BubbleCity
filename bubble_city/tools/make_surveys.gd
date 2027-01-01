extends SceneTree
## Makes the land surveys that go with an export: the airports, skyports and golf courses round the start for the first seed, for every map in the
## title's menu. They go in .godot/surveys/, with the checksum of the scripts that made them. The ones that still hold are left
## alone and old ones are deleted. addons/land_surveys runs it at every export; by hand:
##   godot --headless --path . --script bubble_city/tools/make_surveys.gd


func _initialize() -> void:
	quit(0 if _make_all() else 1)


func _make_all() -> bool:
	DirAccess.make_dir_recursive_absolute(LandSurvey.STR_MADE)
	CityOptions.intCitySeed = CityOptions.INT_FIRST_SEED
	var arrKeep: Array[String] = [LandSurvey.STR_SCRIPTS_FILE]
	for intPreset: int in range(CityRegionPreset.STR_PRESET_PATHS.size()):
		CityOptions.intRegionPreset = intPreset
		var resSettings: CitySettings = LandSurvey.settings_now(null)
		var strFile: String = LandSurvey.key(resSettings) + ".dat"
		var strPath: String = LandSurvey.STR_MADE.path_join(strFile)
		if arrKeep.has(strFile):
			continue
		arrKeep.append(strFile)
		if FileAccess.file_exists(strPath):
			continue
		var intStart: int = Time.get_ticks_msec()
		var objLayout: CityLayout = LandSurvey.take(resSettings)
		for arrSquare: Array in LandSurvey.squares_round(objLayout, LandSurvey.VC3_START.x, LandSurvey.VC3_START.z):
			objLayout.objAirports.site(arrSquare[0], arrSquare[1])
		if not LandSurvey.write(objLayout.objAirports, strPath):
			return false
		print("Land surveys: map %d done in %.1f s" % [intPreset, float(Time.get_ticks_msec() - intStart) / 1000.0])
	for strOld: String in DirAccess.get_files_at(LandSurvey.STR_MADE):
		if not arrKeep.has(strOld):
			DirAccess.remove_absolute(LandSurvey.STR_MADE.path_join(strOld))
	var objFile: FileAccess = FileAccess.open(LandSurvey.STR_MADE.path_join(LandSurvey.STR_SCRIPTS_FILE), FileAccess.WRITE)
	if objFile == null:
		return false
	return objFile.store_string(LandSurvey.strScripts)
