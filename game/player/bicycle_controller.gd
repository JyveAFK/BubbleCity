class_name BicycleController
extends CarController
## The bicycle (M5): CarController's rolling ball on a smaller ball, slower, and leaning well
## into its turns. Everything else (keys, overrides, teleport(), signals) is CarController's.
##
## Drop it in: as a CarController. The model's wheels need "wheel" in their names; the front
## one steers. Values set after BicycleController.new() win over the ones here.


func _init() -> void:
	fltBallRadius = 0.45
	fltBallMass = 80.0
	fltGroundReach = 0.6
	fltMaxSpeed = 8.0                           # about 29 km/h, 43 sprinting
	fltMaxReverseSpeed = 1.5
	fltBoostMultiplier = 1.5
	fltThrottleResponse = 1.5
	fltBraking = 7.0
	fltSteerDeg = 130.0
	fltStoppedSteer = 0.35
	fltSteerResponse = 5.0
	fltSideGrip = 9.0
	fltWheelSteerDeg = 28.0
	fltRollDeg = 24.0
	fltPitchDeg = 1.0
	fltLandingDip = 0.05
	bolSmoke = false
	bolMakeCamera = false
