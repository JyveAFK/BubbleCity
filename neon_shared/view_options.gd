class_name ViewOptions
extends RefCounted
## The options that both the city and the vehicles look at: the picture (full, or light for the web and phones), how far it draws, and the
## mouse, touch and key prompts. The game's GameSettings extends this (by way of CityOptions), and saves and loads them.

enum Detail { LOW, MEDIUM, HIGH }
## The picture as a whole: AUTO is LIGHT on the web and on phones and FULL on a desktop. LIGHT is a far
## smaller city in fog, for browsers and phones (QualitySettings).
enum Quality { AUTO, FULL, LIGHT }
## The buttons on the screen: AUTO shows them once the screen is touched (TouchControls).
enum Touch { AUTO, ON, OFF }
## What to call them on a touch screen (the names on TouchControls' buttons).
const DIC_TOUCH_PROMPTS: Dictionary[String, String] = {
	"city_play": "Street", "city_phone": "Phone", "city_view_lock": "Lock view", "city_ride": "Train", "city_gadget": "Gadget", "move_use": "Get on",
	"move_fast": "Engine", "move_back": "Stick down", "move_forward": "Stick up", "move_left": "Stick left", "move_right": "Stick right",
}
## Read as the world loads (is_light), so a change shows from the next Start.
static var intQuality: int = Quality.AUTO
static var intTouch: int = Touch.AUTO
## True once the screen has been touched, false again once a key or the real mouse is used (TouchControls).
static var bolTouched: bool = false
## The light picture's values, once asked for.
static var resLight: QualitySettings
static var intDetail: int = Detail.MEDIUM
## Mouse look speed, as a multiple of the default.
static var fltMouseSensitivity: float = 1.0
static var bolInvertY: bool = false


## How far the world draws, metres, for the detail setting (the camera's far plane and fog).
static func view_distance() -> float:
	if is_light():
		return light().fltViewDistance
	var arrDistances: Array[float] = [3000.0, 6000.0, 12000.0]
	return arrDistances[clampi(intDetail, 0, arrDistances.size() - 1)]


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
