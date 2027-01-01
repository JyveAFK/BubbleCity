class_name SteerRamp
extends RefCounted
## Turns a steering key, which is only ever up or down, into a gradual push: a tap turns a little, and
## holding it builds up to the full turn. How much and how fast is set for each vehicle in its handling file
## ("Steering keys" in VehicleHandling), and "Steering" on the options card makes that gentler or quicker.
##
## A pad's stick and the touch stick go straight through: a thumb already does this by itself.

## How far through the build-up it is, 0 to 1.
var fltHeld: float = 0.0
## What it gives, -1 left to 1 right.
var fltOut: float = 0.0
## A stick had it last, so letting go is felt at once too.
var bolStick: bool = false


func reset() -> void:
	fltHeld = 0.0
	fltOut = 0.0


## The steering this physics tick for two input actions, with a vehicle's settings.
func steer(strLeft: String, strRight: String, resHandling: VehicleHandling, fltDelta: float) -> float:
	var fltAsked: float = Input.get_axis(strLeft, strRight)
	if not is_zero_approx(fltAsked) and not _is_key_down(strLeft) and not _is_key_down(strRight):
		bolStick = true
	elif not is_zero_approx(fltAsked):
		bolStick = false
	if bolStick:
		fltHeld = 0.0
		fltOut = fltAsked
		return fltOut
	return step(signf(fltAsked), resHandling, fltDelta)


## The same for a key: -1 left, 0 let go, 1 right.
func step(fltKey: float, resHandling: VehicleHandling, fltDelta: float) -> float:
	var fltBack: float = fltDelta / maxf(resHandling.fltSteerBack, 0.001)
	if fltKey == 0.0 or fltKey * fltOut < 0.0:
		# Let go, or over to the other side: a quick tap again carries on from what is left.
		fltHeld = maxf(fltHeld - fltBack, 0.0) if fltKey == 0.0 else 0.0
	else:
		fltHeld = minf(fltHeld + fltDelta / maxf(resHandling.fltSteerBuild * VehicleOptions.steer_time(), 0.001), 1.0)
	var fltTap: float = clampf(resHandling.fltSteerTap * VehicleOptions.steer_tap(), 0.0, 1.0)
	fltOut = move_toward(fltOut, fltKey * lerpf(fltTap, 1.0, smoothstep(0.0, 1.0, fltHeld)), fltBack)
	return fltOut


## A key or a button, rather than a stick, holds this action down.
static func _is_key_down(strAction: String) -> bool:
	for evBinding: InputEvent in InputMap.action_get_events(strAction):
		var evKey: InputEventKey = evBinding as InputEventKey
		if evKey != null and (Input.is_physical_key_pressed(evKey.physical_keycode) if evKey.physical_keycode != 0 else Input.is_key_pressed(evKey.keycode)):
			return true
		var evButton: InputEventJoypadButton = evBinding as InputEventJoypadButton
		if evButton != null and Input.is_joy_button_pressed(maxi(evButton.device, 0), evButton.button_index):
			return true
	return false
