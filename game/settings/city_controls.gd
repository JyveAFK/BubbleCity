class_name CityControls
extends RefCounted
## Sets up BubbleCity's input actions (keys and pad), if the project doesn't define them.
## Adapted from SolarPunkGlider's GliderControls.
##
## Fly camera (M0 / M1):
##   W / S        forward / back          A / D   left / right
##   E / Space    up                      Q / C   down
##   Shift        fast (x5)               Mouse wheel  slower / faster (walking pace to ~1 km/s)
##   Right mouse  hold to look round (or Tab to capture the mouse)
##   Esc          menu (pauses)
##
## Exploring (M1):
##   B            district borders and cell ids on the ground
##   T            teleport to coordinates
##   1 / 2 / 3    jump 10 / 100 / 1000 km ahead
##   F3           show / hide the debug overlay
##   U            underground mode: fly below the ground (drains, M7)
##   R            board the nearest subway train, or leave the one you ride (M8)

const DIC_KEYS: Dictionary[String, Array] = {
	"fly_forward": [KEY_W, KEY_UP],
	"fly_back": [KEY_S, KEY_DOWN],
	"fly_left": [KEY_A, KEY_LEFT],
	"fly_right": [KEY_D, KEY_RIGHT],
	"fly_up": [KEY_E, KEY_SPACE],
	"fly_down": [KEY_Q, KEY_C],
	"fly_fast": [KEY_SHIFT],
	"fly_capture_mouse": [KEY_TAB],
	"city_pause": [KEY_ESCAPE],
	"city_borders": [KEY_B],
	"city_teleport": [KEY_T],
	"city_jump_10": [KEY_1],
	"city_jump_100": [KEY_2],
	"city_jump_1000": [KEY_3],
	"city_hud": [KEY_F3],
	"city_underground": [KEY_U],
	"city_ride": [KEY_R],
}
const DIC_BUTTONS: Dictionary[String, Array] = {
	"fly_up": [JOY_BUTTON_RIGHT_SHOULDER],
	"fly_down": [JOY_BUTTON_LEFT_SHOULDER],
	"fly_fast": [JOY_BUTTON_A],
	"city_pause": [JOY_BUTTON_START],
}
## [axis, direction] pairs for the pad's left stick.
const DIC_AXES: Dictionary[String, Array] = {
	"fly_forward": [[JOY_AXIS_LEFT_Y, -1.0]],
	"fly_back": [[JOY_AXIS_LEFT_Y, 1.0]],
	"fly_left": [[JOY_AXIS_LEFT_X, -1.0]],
	"fly_right": [[JOY_AXIS_LEFT_X, 1.0]],
}


static func ensure() -> void:
	for strAction: String in DIC_KEYS:
		_add(strAction)
	for strAction: String in DIC_BUTTONS:
		_add(strAction)
	for strAction: String in DIC_AXES:
		_add(strAction)


static func _add(strAction: String) -> void:
	if InputMap.has_action(strAction):
		return
	InputMap.add_action(strAction, 0.2)
	for intKey: int in DIC_KEYS.get(strAction, []):
		var evKey: InputEventKey = InputEventKey.new()
		evKey.physical_keycode = intKey as Key
		InputMap.action_add_event(strAction, evKey)
	for intButton: int in DIC_BUTTONS.get(strAction, []):
		var evButton: InputEventJoypadButton = InputEventJoypadButton.new()
		evButton.button_index = intButton as JoyButton
		InputMap.action_add_event(strAction, evButton)
	for arrAxis: Array in DIC_AXES.get(strAction, []):
		var evMotion: InputEventJoypadMotion = InputEventJoypadMotion.new()
		evMotion.axis = arrAxis[0] as JoyAxis
		evMotion.axis_value = arrAxis[1]
		InputMap.action_add_event(strAction, evMotion)
