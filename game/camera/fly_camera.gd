class_name FlyCamera
extends Camera3D
## A free-fly camera for exploring the city (M0 / M1).
##
## Keys (CityControls): W / S forward and back along the view, A / D sideways, E / Q straight up
## and down, Shift for x5. The mouse wheel changes the speed in steps, from walking pace up to
## about a kilometre a second, and the speed is kept between sessions. Hold the right mouse
## button to look round, or press Tab to capture the mouse and look with it free.
## The camera never goes below fltMinClearance over CityGen.ground_height().

signal speed_changed(fltSpeed: float)

## Slowest and fastest speed the wheel reaches, m/s (walking pace to ~1 km/s).
@export var fltMinSpeed: float = 1.4
@export var fltMaxSpeed: float = 1000.0
## Each wheel step multiplies or divides the speed by this.
@export var fltWheelStep: float = 1.25
## Shift multiplies the speed by this.
@export var fltFastFactor: float = 5.0
## How quickly the camera gets up to speed and stops (higher is snappier).
@export var fltResponse: float = 8.0
## Radians of turn per pixel of mouse movement, before the sensitivity setting.
@export var fltMouseTurn: float = 0.0025
## Never closer to the ground than this, metres.
@export var fltMinClearance: float = 1.5

var fltSpeed: float = 20.0
var fltYaw: float = 0.0
var fltPitch: float = 0.0
var vc3Velocity: Vector3 = Vector3.ZERO
var bolLooking: bool = false
## On while the phone has the mouse (CityPhone): Tab does not capture it.
var bolMouseFree: bool = false
## Set while riding a subway train (CityTrains): the camera is carried, not flown.
var bolFrozen: bool = false
## Underground mode (U, M7): the ground is no floor, so the camera can fly down trench
## entrances and through the drains.
var bolUnderground: bool = false


func _ready() -> void:
	CityControls.ensure()
	fltSpeed = clampf(GameSettings.fltFlySpeed, fltMinSpeed, fltMaxSpeed)
	fltYaw = rotation.y
	fltPitch = rotation.x
	far = GameSettings.view_distance()


## Points the camera from where it is towards vc3Target.
func look_toward(vc3Target: Vector3) -> void:
	var vc3To: Vector3 = vc3Target - global_position
	if vc3To.length_squared() < 0.0001:
		return
	fltYaw = atan2(-vc3To.x, -vc3To.z)
	fltPitch = atan2(vc3To.y, Vector2(vc3To.x, vc3To.z).length())
	_apply_rotation()


## Turns the view by this much, radians (left and up are positive).
func turn(fltLeft: float, fltUp: float) -> void:
	fltYaw += fltLeft
	fltPitch = clampf(fltPitch + fltUp * (-1.0 if GameSettings.bolInvertY else 1.0), deg_to_rad(-89.0), deg_to_rad(89.0))
	_apply_rotation()


func _unhandled_input(evInput: InputEvent) -> void:
	if evInput is InputEventMouseButton:
		var evButton: InputEventMouseButton = evInput as InputEventMouseButton
		if evButton.button_index == MOUSE_BUTTON_RIGHT:
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or bolLooking:
				bolLooking = evButton.pressed
				if evButton.pressed:
					GameSettings.capture_mouse()
				else:
					Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif evButton.pressed and evButton.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_speed(fltSpeed * fltWheelStep)
		elif evButton.pressed and evButton.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_speed(fltSpeed / fltWheelStep)
	elif evInput is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var vc2Turn: Vector2 = (evInput as InputEventMouseMotion).relative * fltMouseTurn * GameSettings.fltMouseSensitivity
		turn(-vc2Turn.x, -vc2Turn.y)
	elif evInput.is_action_pressed("fly_capture_mouse") and not bolMouseFree:
		bolLooking = false
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			GameSettings.capture_mouse()


func _process(fltDelta: float) -> void:
	if bolFrozen:
		return
	var vc3Want: Vector3 = Vector3.ZERO
	var vc2Move: Vector2 = Input.get_vector("fly_left", "fly_right", "fly_forward", "fly_back")
	vc3Want += global_transform.basis.x * vc2Move.x
	vc3Want += global_transform.basis.z * vc2Move.y
	vc3Want.y += Input.get_action_strength("fly_up") - Input.get_action_strength("fly_down")
	if vc3Want.length_squared() > 1.0:
		vc3Want = vc3Want.normalized()
	var fltTop: float = fltSpeed * (fltFastFactor if Input.is_action_pressed("fly_fast") else 1.0)
	vc3Velocity = vc3Velocity.lerp(vc3Want * fltTop, clampf(fltResponse * fltDelta, 0.0, 1.0))
	var vc3Next: Vector3 = global_position + vc3Velocity * fltDelta
	var fltFloor: float = CityGen.ground_height(vc3Next.x, vc3Next.z) + fltMinClearance
	if vc3Next.y < fltFloor and not bolUnderground:
		vc3Next.y = fltFloor
		vc3Velocity.y = maxf(vc3Velocity.y, 0.0)
	global_position = vc3Next


func _apply_rotation() -> void:
	rotation = Vector3(fltPitch, fltYaw, 0.0)


func _set_speed(fltNew: float) -> void:
	fltSpeed = clampf(fltNew, fltMinSpeed, fltMaxSpeed)
	GameSettings.fltFlySpeed = fltSpeed
	speed_changed.emit(fltSpeed)


func _exit_tree() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameSettings.save_settings()
