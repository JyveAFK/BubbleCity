@tool
extends EditorExportPlugin
## At the start of an export, has bubble_city/tools/make_surveys.gd bring the surveys in .godot/surveys/ up to date, then adds them to the
## export (LandSurvey reads them there). The game's own scripts can't run inside the editor, so a second Godot without a window does
## it: a second or two, and up to half a minute after the city's scripts or settings have changed. Nothing goes to
## GitHub. If it fails, the export goes on without them and the game searches at its first launch.

const STR_TOOL: String = "res://bubble_city/tools/make_surveys.gd"
## Given up after this long, milliseconds.
const INT_LONGEST: int = 180000


func _get_name() -> String:
	return "LandSurveys"


func _export_begin(_pckFeatures: PackedStringArray, _bolDebug: bool, _strPath: String, _intFlags: int) -> void:
	print("Land surveys: bringing them up to date for the export...")
	var strWrong: String = _bring_up_to_date()
	if strWrong != "":
		get_export_platform().add_message(EditorExportPlatform.EXPORT_MESSAGE_WARNING, "Land surveys",
			"%s The game is exported without them: the first launch of each map will take longer." % strWrong)
		return
	var pckFiles: PackedStringArray = DirAccess.get_files_at(LandSurvey.STR_MADE)
	for strFile: String in pckFiles:
		add_file(LandSurvey.STR_SHIPPED.path_join(strFile), FileAccess.get_file_as_bytes(LandSurvey.STR_MADE.path_join(strFile)), false)
	print("Land surveys: %d files added." % pckFiles.size())


## What went wrong, or "".
func _bring_up_to_date() -> String:
	var pckArguments: PackedStringArray = PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", STR_TOOL])
	var intProcess: int = OS.create_process(OS.get_executable_path(), pckArguments)
	if intProcess <= 0:
		return "Godot could not be started to make them."
	var intUntil: int = Time.get_ticks_msec() + INT_LONGEST
	while OS.is_process_running(intProcess):
		if Time.get_ticks_msec() > intUntil:
			OS.kill(intProcess)
			return "Making them took too long."
		OS.delay_msec(50)
	if OS.get_process_exit_code(intProcess) != 0:
		return "Making them failed (run Godot with --headless --script %s to see why)." % STR_TOOL
	return ""
