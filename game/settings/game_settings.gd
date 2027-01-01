class_name GameSettings
extends RefCounted
## Settings that last between sessions (volumes, view, fly camera, controls), saved to
## user://settings.cfg, and the choices for the next session (the city seed, time of night and region preset), which the title
## screen sets and the world reads as it loads.
## All static, so scripts and headless tools reach it without an autoload; setup() runs once,
## from the title or the world, whichever loads first.
## Adapted from SolarPunkGlider's GameSettings.

enum Detail { LOW, MEDIUM, HIGH }
## What the wet roads show: OFF only the sky and the shine; LOW and HIGH the streets round them as well, and the
## glow of the signs nearby (CityNight.set_reflections, CitySignLights).
enum Reflections { OFF, LOW, HIGH }

## The picture as a whole: AUTO is LIGHT on the web and on phones and FULL on a desktop. LIGHT is a far
## smaller city in fog, for browsers and phones (QualitySettings).
enum Quality { AUTO, FULL, LIGHT }
## What everything is painted with (SharedSheet): the plain look, your texture sheet if it is installed, with your own metallic and roughness
## maps or the clean ones, or the sheet that comes with the game.
enum Sheet { OFF, MINE, CLEAN, DEFAULT }
## The buttons on the screen: AUTO shows them once the screen is touched (TouchControls).
enum Touch { AUTO, ON, OFF }

const STR_QUALITY_NAMES: Array[String] = ["Automatic", "Full: the desktop's", "Light: for web and phones"]
const STR_TOUCH_NAMES: Array[String] = ["When the screen is touched", "Always shown", "Off"]
const STR_DETAIL_NAMES: Array[String] = ["Low: nearer view, fewer details", "Medium", "High: far view, full detail"]
const STR_SHEET_NAMES: Array[String] = ["Off: plain", "Your sheet, your own maps", "Your sheet, the clean maps", "The game's own"]
const STR_TRAFFIC_NAMES: Array[String] = ["Off", "Fewer cars", "Normal"]
const STR_VEHICLE_ERA_NAMES: Array[String] = ["Mixed", "Old", "Contemporary", "Futuristic"]
## How much the view shakes when you hit something, and what that leaves of JuiceSettings.fltShakeDeg.
const STR_SHAKE_NAMES: Array[String] = ["Off", "Gentle", "Normal"]
const ARR_SHAKES: Array[float] = [0.0, 0.45, 1.0]
## How quickly a steering key builds up to the full turn, and what each leaves of a vehicle's own tap strength and
## build-up time (VehicleHandling, "Steering keys").
const STR_STEERING_NAMES: Array[String] = ["Gentle", "Normal", "Quick"]
const ARR_STEER_TAPS: Array[float] = [0.6, 1.0, 2.0]
const ARR_STEER_TIMES: Array[float] = [1.6, 1.0, 0.4]
const STR_REFLECTION_NAMES: Array[String] = ["Off: fastest", "Low", "High: sharper, more signs"]
## Actions the player can rebind, with their names on the options screen.
const DIC_ACTIONS: Dictionary[String, String] = {
	"move_forward": "Walk, drive forward", "move_back": "Back, brake",
	"move_left": "Left, steer left", "move_right": "Right, steer right", "move_fast": "Run, boost", "move_jump": "Jump, thruster",
	"move_use": "Get on / off", "city_phone": "Phone (map, vehicles)", "city_map": "Map", "city_pause": "Menu",
	"move_slide": "Hoverbike slide", "city_view_lock": "Lock the view (driving)",
	"city_unstick": "Back to the road", "city_gadget": "Gadget (night sight, side step)",
	"city_ride": "Board / leave a subway train", "city_play": "Down to the street / fly",
	"fly_forward": "Fly forward", "fly_back": "Fly back", "fly_left": "Fly left", "fly_right": "Fly right",
	"fly_up": "Fly up", "fly_down": "Fly down", "fly_fast": "Fly fast",
	"city_underground": "Fly underground (drains)", "city_borders": "District borders and ids", "city_teleport": "Teleport to coordinates",
	"city_jump_10": "Jump 10 km ahead", "city_jump_100": "Jump 100 km ahead", "city_jump_1000": "Jump 1000 km ahead",
	"city_hud": "Show / hide the debug overlay",
}
## What to call them on a touch screen (the names on TouchControls' buttons).
const DIC_TOUCH_PROMPTS: Dictionary[String, String] = {
	"city_play": "Street", "city_phone": "Phone", "city_view_lock": "Lock view", "city_ride": "Train", "city_gadget": "Gadget", "move_use": "Get on",
	"move_fast": "Engine", "move_back": "Stick down", "move_forward": "Stick up", "move_left": "Stick left", "move_right": "Stick right",
}
const STR_BUSES: Array[String] = ["Music", "Effects"]
const STR_PATH: String = "user://settings.cfg"
## 2: the subway starts off, so a choice saved by an older version is not read.
## 3: the seed starts at INT_FIRST_SEED and stays; older versions saved the clock's.
## 4: the phone's key is Tab; older versions saved P.
const INT_SETTINGS_VERSION: int = 4
## The seed until the player picks another.
const INT_FIRST_SEED: int = 1
## The seed's range on the title screen.
const INT_MAX_SEED: int = 99999999

# --- Kept between sessions ---
static var dicVolume: Dictionary[String, float] = {"Master": 0.9, "Music": 0.6, "Effects": 0.8}
## Read as the world loads (is_light), so a change shows from the next Start.
static var intQuality: int = Quality.AUTO
static var intTouch: int = Touch.AUTO
## True once the screen has been touched, false again once a key or the real mouse is used (TouchControls).
static var bolTouched: bool = false
## The light picture's values, once asked for.
static var resLight: QualitySettings
static var intDetail: int = Detail.MEDIUM
static var bolFullscreen: bool = false
## Puddles on the roads (CityChunk.set_puddles); the options card turns them off.
static var bolPuddles: bool = true
static var intReflections: int = Reflections.LOW
static var intSheet: int = Sheet.DEFAULT
## The nearest searchlights throw shadows (AirSearch). Not on phones and the web, whatever this says.
static var bolSearchShadows: bool = false
## The minimap, switched on the phone's map.
static var bolMinimap: bool = true
## The other cars on the road (CityTraffic.ARR_AMOUNTS): 0 off, 1 fewer, 2 as in the traffic settings.
static var intTraffic: int = 2
## How old the traffic looks: 0 every era mixed, else a VehicleRecipe.Era + 1. It never touches the vehicles you own.
static var intVehicleEra: int = 0
## The player has picked the row on the options card, so LiveQuality leaves it alone. Picking the Picture row's
## Automatic hands both back to it.
static var bolTrafficPicked: bool = false
static var bolDetailPicked: bool = false
## The screen shake (ARR_SHAKES): 0 off, 1 gentle, 2 normal.
static var intShake: int = 2
## The steering keys (STR_STEERING_NAMES).
static var intSteering: int = 1
## How forgiving crashes are: which of HitFeels, 0 the most forgiving.
static var intCrashes: int = 0
## What a crash costs besides time: the pizzas you carry, and the vehicle (VehicleWear).
static var bolCrashPizzas: bool = true
static var bolCrashDamage: bool = true
## Every vehicle and pizza box is lent to you, to try things out (CourierKit).
static var bolAllVehicles: bool = false
## Mouse look speed, as a multiple of the default.
static var fltMouseSensitivity: float = 1.0
static var bolInvertY: bool = false
## The fly camera's speed (m/s) when the last session ended; the mouse wheel changes it.
static var fltFlySpeed: float = 20.0

# --- The next session ---
## The city's master seed (CitySettings.intMasterSeed), set on the title screen. It is saved,
## and stays the same from launch to launch until the player changes it.
static var intCitySeed: int = INT_FIRST_SEED
## The seed saved before the last change, so the title can bring it back (-1: none yet).
static var intPreviousSeed: int = -1
## The seed in user://settings.cfg (-1: none yet).
static var intSavedSeed: int = -1
## The time of night (CityNight.TimeOfNight), set on the title screen: a full night,
## the machine's own time (CLOCK), or frozen.
static var intTimeOfNight: int = CityNight.TimeOfNight.FULL_NIGHT
## The weather (CityWeather.Choice), set on the title screen: as it comes, or one kind all night.
static var intWeather: int = CityWeather.Choice.ANY
## The region preset picked on the title screen (CityRegionPreset.STR_PRESET_PATHS): 0 keeps
## the one in the city settings.
static var intRegionPreset: int = 0
## The big highway loops and the giant walls, on or off, from the title screen.
static var bolHighways: bool = true
static var bolWalls: bool = false
## A walled city saved before the two were set apart (CitySettings.bolOldWalls). Never for a new game.
static var bolOldWalls: bool = false
## The subway (stations, tunnels) on or off, from the title screen.
static var bolSubway: bool = false
## The sewers (drains and their trench entrances) on or off, from the title screen.
static var bolSewers: bool = false

static var dicDefaultEvents: Dictionary[String, Array] = {}
static var bolSetUp: bool = false


## Loads saved settings and sets up input actions and audio buses, the first time only.
static func setup() -> void:
	if bolSetUp:
		return
	bolSetUp = true
	CityControls.ensure()
	for strAction: String in DIC_ACTIONS:
		dicDefaultEvents[strAction] = InputMap.action_get_events(strAction).duplicate()
	_make_buses()
	load_settings()
	# A phone or tablet, also in its browser: the buttons are there from the start.
	bolTouched = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	apply()


## The machine's time now as a seed: HHMMSS read as a number (05:30:12 is 53012).
static func time_seed() -> int:
	var dicNow: Dictionary = Time.get_time_dict_from_system()
	return int(dicNow["hour"]) * 10000 + int(dicNow["minute"]) * 100 + int(dicNow["second"])


static func apply() -> void:
	CityChunk.set_puddles(bolPuddles)
	for strBus: String in dicVolume:
		var intIndex: int = AudioServer.get_bus_index(strBus)
		if intIndex >= 0:
			var fltVolume: float = dicVolume[strBus]
			AudioServer.set_bus_volume_db(intIndex, linear_to_db(maxf(fltVolume, 0.0001)))
			AudioServer.set_bus_mute(intIndex, fltVolume <= 0.001)
	if DisplayServer.get_name() != "headless":
		var enmWant: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if bolFullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != enmWant:
			DisplayServer.window_set_mode(enmWant)


## How far the world draws, metres, for the detail setting (the camera's far plane and fog).
static func view_distance() -> float:
	if is_light():
		return light().fltViewDistance
	var arrDistances: Array[float] = [3000.0, 6000.0, 12000.0]
	return arrDistances[clampi(intDetail, 0, arrDistances.size() - 1)]


static func steer_tap() -> float:
	return ARR_STEER_TAPS[intSteering]


static func steer_time() -> float:
	return ARR_STEER_TIMES[intSteering]


## Whether the city is drawn the light way.
static func is_light() -> bool:
	if intQuality == Quality.AUTO:
		return OS.has_feature("web") or OS.has_feature("mobile")
	return intQuality == Quality.LIGHT


static func light() -> QualitySettings:
	if resLight == null:
		resLight = QualitySettings.load_shared()
	return resLight


## Whether the player is using the screen's own buttons.
static func uses_touch() -> bool:
	return intTouch == Touch.ON or (intTouch == Touch.AUTO and bolTouched)


## Takes the mouse for looking round. Not while touching, when there is none; nor, in a browser, while
## the page is not the one being used: it would refuse, and the next click on the game asks again.
static func capture_mouse() -> void:
	if uses_touch() or (OS.has_feature("web") and not DisplayServer.window_is_focused()):
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


static func save_settings() -> void:
	if intSavedSeed >= 0 and intCitySeed != intSavedSeed:
		intPreviousSeed = intSavedSeed
	intSavedSeed = intCitySeed
	var objConfig: ConfigFile = ConfigFile.new()
	objConfig.set_value("meta", "version", INT_SETTINGS_VERSION)
	for strBus: String in dicVolume:
		objConfig.set_value("volume", strBus, dicVolume[strBus])
	objConfig.set_value("view", "quality", intQuality)
	objConfig.set_value("view", "touch", intTouch)
	objConfig.set_value("view", "detail", intDetail)
	objConfig.set_value("view", "fullscreen", bolFullscreen)
	objConfig.set_value("view", "puddles", bolPuddles)
	objConfig.set_value("view", "search_shadows", bolSearchShadows)
	objConfig.set_value("view", "reflections", intReflections)
	objConfig.set_value("view", "sheet", intSheet)
	objConfig.set_value("view", "traffic", intTraffic)
	objConfig.set_value("view", "vehicle_era", intVehicleEra)
	objConfig.set_value("view", "traffic_picked", bolTrafficPicked)
	objConfig.set_value("view", "detail_picked", bolDetailPicked)
	objConfig.set_value("view", "minimap", bolMinimap)
	objConfig.set_value("view", "shake", intShake)
	objConfig.set_value("game", "steering", intSteering)
	objConfig.set_value("game", "crashes", intCrashes)
	objConfig.set_value("game", "crash_pizzas", bolCrashPizzas)
	objConfig.set_value("game", "crash_damage", bolCrashDamage)
	objConfig.set_value("game", "all_vehicles", bolAllVehicles)
	objConfig.set_value("fly", "mouse_sensitivity", fltMouseSensitivity)
	objConfig.set_value("fly", "invert_y", bolInvertY)
	objConfig.set_value("fly", "speed", fltFlySpeed)
	objConfig.set_value("city", "seed", intCitySeed)
	objConfig.set_value("city", "previous_seed", intPreviousSeed)
	objConfig.set_value("city", "time_of_night", intTimeOfNight)
	objConfig.set_value("city", "weather", intWeather)
	objConfig.set_value("city", "region_preset", intRegionPreset)
	objConfig.set_value("city", "highways", bolHighways)
	objConfig.set_value("city", "walls", bolWalls)
	objConfig.set_value("city", "subway", bolSubway)
	objConfig.set_value("city", "sewers", bolSewers)
	for strAction: String in DIC_ACTIONS:
		objConfig.set_value("controls", strAction, InputMap.action_get_events(strAction))
	objConfig.save(STR_PATH)


static func load_settings() -> void:
	var objConfig: ConfigFile = ConfigFile.new()
	if objConfig.load(STR_PATH) != OK:
		return
	for strBus: String in dicVolume:
		dicVolume[strBus] = float(objConfig.get_value("volume", strBus, dicVolume[strBus]))
	intQuality = clampi(int(objConfig.get_value("view", "quality", intQuality)), 0, STR_QUALITY_NAMES.size() - 1)
	intTouch = clampi(int(objConfig.get_value("view", "touch", intTouch)), 0, STR_TOUCH_NAMES.size() - 1)
	intDetail = clampi(int(objConfig.get_value("view", "detail", intDetail)), 0, STR_DETAIL_NAMES.size() - 1)
	bolFullscreen = bool(objConfig.get_value("view", "fullscreen", bolFullscreen))
	bolPuddles = bool(objConfig.get_value("view", "puddles", bolPuddles))
	bolSearchShadows = bool(objConfig.get_value("view", "search_shadows", bolSearchShadows))
	intReflections = clampi(int(objConfig.get_value("view", "reflections", intReflections)), 0, STR_REFLECTION_NAMES.size() - 1)
	intSheet = clampi(int(objConfig.get_value("view", "sheet", intSheet)), 0, STR_SHEET_NAMES.size() - 1)
	intTraffic = clampi(int(objConfig.get_value("view", "traffic", intTraffic)), 0, STR_TRAFFIC_NAMES.size() - 1)
	intVehicleEra = clampi(int(objConfig.get_value("view", "vehicle_era", intVehicleEra)), 0, STR_VEHICLE_ERA_NAMES.size() - 1)
	# Older versions did not save these: anything but the usual was picked.
	bolTrafficPicked = bool(objConfig.get_value("view", "traffic_picked", intTraffic != 2))
	bolDetailPicked = bool(objConfig.get_value("view", "detail_picked", intDetail != Detail.MEDIUM))
	intShake = clampi(int(objConfig.get_value("view", "shake", intShake)), 0, STR_SHAKE_NAMES.size() - 1)
	bolMinimap = bool(objConfig.get_value("view", "minimap", bolMinimap))
	intSteering = clampi(int(objConfig.get_value("game", "steering", intSteering)), 0, STR_STEERING_NAMES.size() - 1)
	intCrashes = clampi(int(objConfig.get_value("game", "crashes", intCrashes)), 0, HitFeels.shared().arrFeels.size() - 1)
	bolCrashPizzas = bool(objConfig.get_value("game", "crash_pizzas", bolCrashPizzas))
	bolCrashDamage = bool(objConfig.get_value("game", "crash_damage", bolCrashDamage))
	bolAllVehicles = bool(objConfig.get_value("game", "all_vehicles", bolAllVehicles))
	fltMouseSensitivity = clampf(float(objConfig.get_value("fly", "mouse_sensitivity", fltMouseSensitivity)), 0.2, 3.0)
	bolInvertY = bool(objConfig.get_value("fly", "invert_y", bolInvertY))
	fltFlySpeed = float(objConfig.get_value("fly", "speed", fltFlySpeed))
	if int(objConfig.get_value("meta", "version", 1)) >= 3:
		intCitySeed = clampi(int(objConfig.get_value("city", "seed", intCitySeed)), 0, INT_MAX_SEED)
		intSavedSeed = intCitySeed
		intPreviousSeed = clampi(int(objConfig.get_value("city", "previous_seed", intPreviousSeed)), -1, INT_MAX_SEED)
	else:
		# The clock's, from an older version: only Previous brings it back.
		intPreviousSeed = clampi(int(objConfig.get_value("city", "seed", intPreviousSeed)), -1, INT_MAX_SEED)
	intTimeOfNight = clampi(int(objConfig.get_value("city", "time_of_night", intTimeOfNight)), 0, CityNight.STR_TIME_NAMES.size() - 1)
	intWeather = clampi(int(objConfig.get_value("city", "weather", intWeather)), 0, CityWeather.STR_CHOICE_NAMES.size() - 1)
	intRegionPreset = OwnMaps.known(int(objConfig.get_value("city", "region_preset", intRegionPreset)))
	read_loops(objConfig)
	bolOldWalls = false
	if int(objConfig.get_value("meta", "version", 1)) >= 2:
		bolSubway = bool(objConfig.get_value("city", "subway", bolSubway))
	bolSewers = bool(objConfig.get_value("city", "sewers", bolSewers))
	for strAction: String in DIC_ACTIONS:
		if not objConfig.has_section_key("controls", strAction):
			continue
		if strAction == "city_phone" and int(objConfig.get_value("meta", "version", 1)) < 4:
			continue
		var varEvents: Variant = objConfig.get_value("controls", strAction, null)
		if varEvents is Array and not (varEvents as Array).is_empty():
			InputMap.action_erase_events(strAction)
			for varEvent: Variant in varEvents:
				if varEvent is InputEvent:
					InputMap.action_add_event(strAction, varEvent as InputEvent)


## Reads the highways and walls from settings or a saved game. Older versions had one choice, "route_kind":
## neither (0), highways (1) or walls (2). With none of it there they stay as they are.
static func read_loops(objConfig: ConfigFile) -> void:
	if objConfig.has_section_key("city", "highways"):
		bolHighways = bool(objConfig.get_value("city", "highways", bolHighways))
		bolWalls = bool(objConfig.get_value("city", "walls", bolWalls))
		bolOldWalls = bool(objConfig.get_value("city", "old_walls", false))
	elif objConfig.has_section_key("city", "route_kind"):
		var intWas: int = int(objConfig.get_value("city", "route_kind", 1))
		bolHighways = intWas == 1
		bolWalls = intWas == 2
		bolOldWalls = bolWalls


## True for an input event that means someone is playing (a key or button press; not the
## mouse resting, nor a pad stick drifting near its centre).
static func is_player_input(evInput: InputEvent) -> bool:
	if evInput is InputEventKey or evInput is InputEventMouseButton or evInput is InputEventJoypadButton:
		return evInput.is_pressed()
	if evInput is InputEventMouseMotion:
		return (evInput as InputEventMouseMotion).relative.length() > 2.0
	if evInput is InputEventJoypadMotion:
		return absf((evInput as InputEventJoypadMotion).axis_value) > 0.35
	return false


## Replace the keyboard (or pad) binding of an action with `evNew`, keeping the other kind.
static func rebind(strAction: String, evNew: InputEvent) -> void:
	var bolPad: bool = evNew is InputEventJoypadButton or evNew is InputEventJoypadMotion
	for evOld: InputEvent in InputMap.action_get_events(strAction):
		var bolOldPad: bool = evOld is InputEventJoypadButton or evOld is InputEventJoypadMotion
		if bolOldPad == bolPad:
			InputMap.action_erase_event(strAction, evOld)
	InputMap.action_add_event(strAction, evNew)


static func reset_controls() -> void:
	for strAction: String in DIC_ACTIONS:
		InputMap.action_erase_events(strAction)
		for evDefault: InputEvent in dicDefaultEvents[strAction]:
			InputMap.action_add_event(strAction, evDefault)


## Readable names of an action's bindings, e.g. "A, Left, Pad stick".
static func binding_text(strAction: String) -> String:
	var arrParts: Array[String] = []
	var dicPadNames: Dictionary[int, String] = {0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 5: "Guide", 6: "Start",
		7: "L3", 8: "R3", 9: "LB", 10: "RB", 11: "Up", 12: "Down", 13: "Left", 14: "Right"}
	for evBinding: InputEvent in InputMap.action_get_events(strAction):
		if evBinding is InputEventKey:
			var evKey: InputEventKey = evBinding as InputEventKey
			var intCode: int = evKey.physical_keycode if evKey.physical_keycode != 0 else evKey.keycode
			arrParts.append(OS.get_keycode_string(intCode))
		elif evBinding is InputEventJoypadButton:
			var intButton: int = (evBinding as InputEventJoypadButton).button_index
			arrParts.append("Pad %s" % dicPadNames.get(intButton, str(intButton)))
		elif evBinding is InputEventJoypadMotion:
			arrParts.append("Pad trigger" if (evBinding as InputEventJoypadMotion).axis >= 4 else "Pad stick")
	return ", ".join(arrParts)


## The same for telling the player what to press: the name of the button on the screen while they use that.
static func prompt_text(strAction: String) -> String:
	return DIC_TOUCH_PROMPTS.get(strAction, binding_text(strAction)) if uses_touch() else binding_text(strAction)


static func _make_buses() -> void:
	for strBus: String in STR_BUSES:
		if AudioServer.get_bus_index(strBus) >= 0:
			continue
		AudioServer.add_bus()
		var intIndex: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(intIndex, strBus)
		AudioServer.set_bus_send(intIndex, "Master")
