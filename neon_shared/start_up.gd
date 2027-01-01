class_name StartUp
extends RefCounted
## What has to be set up before any scene of the vehicles' or the city's own runs: the keys, and whatever options the game has saved. The game says
## who does that in the project settings ("game/start_up": a script with a static setup()), so nothing here has to know it.

const STR_SETTING: String = "game/start_up"


static func run() -> void:
	var strScript: String = str(ProjectSettings.get_setting(STR_SETTING, ""))
	if strScript == "":
		CityControls.ensure()
		return
	(load(strScript) as GDScript).call("setup")
