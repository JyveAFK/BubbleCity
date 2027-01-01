class_name CityControls
extends RefCounted
## Sets up BubbleCity's input actions (keys and pad), if the project doesn't define them.
## Adapted from SolarPunkGlider's GliderControls.
##
## Fly camera (M0 / M1):
##   W / S        forward / back          A / D   left / right
##   E / Space    up                      Q / C   down
##   Shift        fast (x5)               Mouse wheel  slower / faster (walking pace to ~1 km/s)
##   Right mouse  hold to look round
##   Esc          menu (pauses)
##
## Exploring (M1):
##   B            district borders and cell ids on the ground
##   T            teleport to coordinates
##   1 / 2 / 3    jump 10 / 100 / 1000 km ahead
##   F3           show / hide the debug overlay
##   U            underground mode: fly below the ground (drains, M7)
##   G            an order near you and the way to it (only with CityWorld's bolDebugTools on, M6)
##   R            board the nearest subway train, or leave the one you ride (M8)
##
## Getting around (M5, CityPlayer), with the pad in brackets:
##   F            down to the street (over water: into it, swimming), or fly again (D-pad down)
##   E            get on or off (Y)
##   W A S D      walk or swim, or throttle, brake and steer (left stick; the triggers drive too)
##   Shift        run, sprint or boost (RB)     Space  jump, or the hoverbike's thruster (A)
##   Ctrl         the hoverbike's clutch: slide (B)
##   Microlight   Shift engine and take off, S nose up (brakes on the ground), W nose down
##   Mouse        look round (right stick)
##   Tab          your phone: the map, the minimap on / off, and calling your vehicles (D-pad up). With it up, the D-pad
##                picks a button, X presses it and Start puts the phone away.
##   V            in a vehicle, lock the view where you have turned it, or let it go (R3)
##   X            your gadget, if it has something to do: night sight, or the side step (D-pad right)
##   Backspace    back on the nearest road, if stuck
##   M            the full map (Back)

const DIC_KEYS: Dictionary[String, Array] = {
	"fly_forward": [KEY_W, KEY_UP],
	"fly_back": [KEY_S, KEY_DOWN],
	"fly_left": [KEY_A, KEY_LEFT],
	"fly_right": [KEY_D, KEY_RIGHT],
	"fly_up": [KEY_E, KEY_SPACE],
	"fly_down": [KEY_Q, KEY_C],
	"fly_fast": [KEY_SHIFT],
	"city_pause": [KEY_ESCAPE],
	"city_borders": [KEY_B],
	"city_teleport": [KEY_T],
	"city_jump_10": [KEY_1],
	"city_jump_100": [KEY_2],
	"city_jump_1000": [KEY_3],
	"city_hud": [KEY_F3],
	"city_underground": [KEY_U],
	"city_ride": [KEY_R],
	"city_play": [KEY_F],
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_fast": [KEY_SHIFT],
	"move_jump": [KEY_SPACE],
	"move_slide": [KEY_CTRL],
	"move_use": [KEY_E],
	"look_left": [],
	"look_right": [],
	"look_up": [],
	"look_down": [],
	"city_phone": [KEY_TAB],
	"city_view_lock": [KEY_V],
	"city_unstick": [KEY_BACKSPACE],
	"city_map": [KEY_M],
	"city_address": [KEY_G],
	"city_gadget": [KEY_X],
}
const DIC_BUTTONS: Dictionary[String, Array] = {
	"fly_up": [JOY_BUTTON_RIGHT_SHOULDER],
	"fly_down": [JOY_BUTTON_LEFT_SHOULDER],
	"fly_fast": [JOY_BUTTON_A],
	"city_pause": [JOY_BUTTON_START],
	"city_ride": [JOY_BUTTON_X],
	"city_play": [JOY_BUTTON_DPAD_DOWN],
	"city_phone": [JOY_BUTTON_DPAD_UP],
	"city_view_lock": [JOY_BUTTON_RIGHT_STICK],
	"city_map": [JOY_BUTTON_BACK],
	"city_gadget": [JOY_BUTTON_DPAD_RIGHT],
	"move_fast": [JOY_BUTTON_RIGHT_SHOULDER],
	"move_jump": [JOY_BUTTON_A],
	"move_slide": [JOY_BUTTON_B],
	"move_use": [JOY_BUTTON_Y],
}
## [axis, direction] pairs for the pad's sticks and triggers.
const DIC_AXES: Dictionary[String, Array] = {
	"fly_forward": [[JOY_AXIS_LEFT_Y, -1.0]],
	"fly_back": [[JOY_AXIS_LEFT_Y, 1.0]],
	"fly_left": [[JOY_AXIS_LEFT_X, -1.0]],
	"fly_right": [[JOY_AXIS_LEFT_X, 1.0]],
	"move_forward": [[JOY_AXIS_LEFT_Y, -1.0], [JOY_AXIS_TRIGGER_RIGHT, 1.0]],
	"move_back": [[JOY_AXIS_LEFT_Y, 1.0], [JOY_AXIS_TRIGGER_LEFT, 1.0]],
	"move_left": [[JOY_AXIS_LEFT_X, -1.0]],
	"move_right": [[JOY_AXIS_LEFT_X, 1.0]],
	"look_left": [[JOY_AXIS_RIGHT_X, -1.0]],
	"look_right": [[JOY_AXIS_RIGHT_X, 1.0]],
	"look_up": [[JOY_AXIS_RIGHT_Y, -1.0]],
	"look_down": [[JOY_AXIS_RIGHT_Y, 1.0]],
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
