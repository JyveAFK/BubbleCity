class_name ViewFeel
extends Node
## What hits and speed do to the view while you are down in the street: it shakes after a hard knock, and
## widens as you go faster. How much it shakes is also the player's choice on the options card
## (GameSettings.intShake), Off included.
##
## The shake only turns the camera, after CityPlayer has placed it, and never adds up: each frame starts from
## where the camera really points.

## How quickly the view widens and narrows, a second.
const FLT_EASE: float = 2.2
## The noise seldom goes past a third either way: this makes it about 1.
const FLT_NOISE: float = 2.8

var resSettings: JuiceSettings
var nodPlayer: CityPlayer
var nodCamera: FlyCamera
## The view's usual width, degrees.
var fltUsual: float = 75.0
## 0 to 1, dying away.
var fltShake: float = 0.0
var fltTime: float = 0.0
var objNoise: FastNoiseLite = FastNoiseLite.new()


func setup(resNewSettings: JuiceSettings, nodPlayerIn: CityPlayer, nodCameraIn: FlyCamera) -> void:
	resSettings = resNewSettings
	nodPlayer = nodPlayerIn
	nodCamera = nodCameraIn
	fltUsual = nodCamera.fov
	objNoise.frequency = 1.0
	process_priority = 10 # After CityPlayer has moved the camera.


## fltStrength 0 to 1. A new knock never makes a shake smaller.
func shake(fltStrength: float) -> void:
	fltShake = maxf(fltShake, clampf(fltStrength, 0.0, 1.0))


func _process(fltDelta: float) -> void:
	if nodPlayer == null:
		return
	var bolDown: bool = nodPlayer.bolPlaying and not nodPlayer.bolRiding and not nodPlayer.bolWaiting
	var fltWant: float = fltUsual
	if bolDown and nodPlayer.is_driving():
		fltWant += resSettings.fltWiden * smoothstep(resSettings.fltWidenFrom, resSettings.fltWidenFull, nodPlayer.velocity().length())
	nodCamera.fov = lerpf(nodCamera.fov, fltWant, 1.0 - exp(-FLT_EASE * fltDelta))
	if fltShake <= 0.0:
		return
	fltShake = maxf(fltShake - fltDelta / resSettings.fltShakeSeconds, 0.0)
	if not bolDown:
		fltShake = 0.0
		return
	fltTime = fmod(fltTime + fltDelta * resSettings.fltShakeSpeed, 1000.0)
	nodCamera._apply_rotation()
	# Squared, it fades out softly.
	var fltMost: float = deg_to_rad(resSettings.fltShakeDeg) * fltShake * fltShake * GameSettings.ARR_SHAKES[GameSettings.intShake] * FLT_NOISE
	nodCamera.rotate_object_local(Vector3.RIGHT, objNoise.get_noise_2d(fltTime, 0.0) * fltMost)
	nodCamera.rotate_object_local(Vector3.UP, objNoise.get_noise_2d(fltTime, 40.0) * fltMost)
	nodCamera.rotate_object_local(Vector3.BACK, objNoise.get_noise_2d(fltTime, 80.0) * fltMost * 0.8)
