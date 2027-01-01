extends SceneTree
## Lists every warning and error Godot has about the project's scripts, the same ones the editor shows in its Debugger panel. A pull request must have none
## (CLAUDE.md). Run it before opening one, without a window; it takes a few seconds and changes no files:
##   godot --headless --path . -s neon_shared/tools/check_warnings.gd
## Godot only tells a debugger about warnings, so this starts a second Godot that loads every script, and listens to it as the editor would. The addons are
## left out, as in the editor. On a fresh copy of the project, open it in the editor once first (or run godot --headless --import).

const STR_LOADER: String = "--load-scripts"
const STR_DONE: String = "ALL SCRIPTS LOADED: "
const INT_WAIT_MS: int = 120000

var srvEars: TCPServer = TCPServer.new()
var tcpGodot: StreamPeerTCP = null
var pckTalk: PacketPeerStream = PacketPeerStream.new()
var intLoader: int = -1
var intStarted: int = 0
var intLoaded: int = -1
var dicFound: Dictionary[String, bool] = {}


func _initialize() -> void:
	if OS.get_cmdline_user_args().has(STR_LOADER):
		_load_all()
		return
	var intError: Error = srvEars.listen(0, "127.0.0.1")
	if intError != OK:
		_stop("Could not listen for the second Godot: %s" % error_string(intError))
		return
	intStarted = Time.get_ticks_msec()
	intLoader = OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--ignore-error-breaks", "--remote-debug",
			"tcp://127.0.0.1:%d" % srvEars.get_local_port(), "-s", "res://neon_shared/tools/check_warnings.gd", "--", STR_LOADER])
	if intLoader < 0:
		_stop("Could not start the second Godot.")


func _process(_fltDelta: float) -> bool:
	if intLoader < 0:
		return false
	if tcpGodot == null and srvEars.is_connection_available():
		tcpGodot = srvEars.take_connection()
		pckTalk.input_buffer_max_size = 8 * 1024 * 1024
		pckTalk.stream_peer = tcpGodot
	var bolRunning: bool = OS.is_process_running(intLoader)
	if tcpGodot != null:
		tcpGodot.poll()
		while pckTalk.get_available_packet_count() > 0:
			_hear(pckTalk.get_var())
	if intLoaded >= 0:
		_report()
	elif not bolRunning:
		_stop("The second Godot stopped before it had loaded every script.")
	elif Time.get_ticks_msec() - intStarted > INT_WAIT_MS:
		OS.kill(intLoader)
		_stop("The second Godot took too long.")
	return false


## The second Godot: loads every script outside the addons, then says how many.
func _load_all() -> void:
	var pckScripts: PackedStringArray = _scripts_in("res://")
	for strScript: String in pckScripts:
		if load(strScript) == null:
			push_error("%s does not load" % strScript)
	print(STR_DONE, pckScripts.size())
	# In a small project this is over so soon that the first Godot would miss it.
	create_timer(1.0).timeout.connect(quit)


func _scripts_in(strFolder: String) -> PackedStringArray:
	var pckOut: PackedStringArray = []
	for strFile: String in DirAccess.get_files_at(strFolder):
		if strFile.ends_with(".gd"):
			pckOut.append(strFolder.path_join(strFile))
	for strInside: String in DirAccess.get_directories_at(strFolder):
		var strPath: String = strFolder.path_join(strInside)
		if not strInside.begins_with(".") and strPath != "res://addons" and not FileAccess.file_exists(strPath.path_join(".gdignore")):
			pckOut.append_array(_scripts_in(strPath))
	return pckOut


## One message from the second Godot: [what, thread, contents]. An "error" holds four parts of the time, then file, function, line, error, explanation, and
## whether it is only a warning.
func _hear(varMessage: Variant) -> void:
	if not varMessage is Array or (varMessage as Array).size() < 3:
		return
	var arrMessage: Array = varMessage
	var arrContents: Array = arrMessage[2]
	if arrMessage[0] == "output":
		for strLine: String in "\n".join(PackedStringArray(arrContents[0] as Array)).split("\n"):
			if strLine.begins_with(STR_DONE):
				intLoaded = strLine.trim_prefix(STR_DONE).to_int()
	elif arrMessage[0] == "error":
		var strWhat: String = "%s:%d  %s  %s %s" % [arrContents[4], arrContents[6], "WARNING" if arrContents[9] else "ERROR", arrContents[7], arrContents[8]]
		dicFound[strWhat] = true


func _report() -> void:
	intLoader = -1
	var arrFound: Array[String] = dicFound.keys()
	arrFound.sort()
	for strWhat: String in arrFound:
		print(strWhat)
	print("%d scripts loaded in %.0f s: %s" % [intLoaded, float(Time.get_ticks_msec() - intStarted) / 1000.0,
			"ALL GOOD" if arrFound.is_empty() else "%d WARNINGS OR ERRORS" % arrFound.size()])
	quit(0 if arrFound.is_empty() and intLoaded > 0 else 1)


func _stop(strWhy: String) -> void:
	intLoader = -1
	for strWhat: String in dicFound:
		print(strWhat)
	print("NOT CHECKED: ", strWhy)
	quit(1)
