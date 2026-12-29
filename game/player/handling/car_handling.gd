class_name CarHandling
extends VehicleHandling
## How a car or van (car.tres, coupe.tres, wedge.tres, big_van.tres, off_roader.tres) or the bicycle (bicycle.tres) drives: a hidden ball rolls along the ground
## and the vehicle rides on it (CarController).

@export_group("Speed")
## Top speed, metres a second. Times 3.6 for km/h: 28 is about 100 km/h.
@export_range(1.0, 70.0, 0.5, "or_greater") var fltMaxSpeed: float = 28.0
## Top speed backwards, metres a second.
@export_range(0.0, 70.0, 0.5, "or_greater") var fltMaxReverseSpeed: float = 28.0
## Top speed with Shift held, as a multiple of the ordinary one. The car can't pass about 70 m/s (250 km/h).
@export_range(1.0, 3.0, 0.05, "or_greater") var fltBoostMultiplier: float = 1.5
## How soon it reaches top speed. Higher: quicker off the mark.
@export_range(0.1, 5.0, 0.05, "or_greater") var fltThrottleResponse: float = 1.0
## How hard it brakes, metres a second lost each second (on top of its own slowing).
@export_range(0.0, 40.0, 0.5, "or_greater") var fltBraking: float = 12.0

@export_group("Steering")
## How fast it turns at top speed, degrees a second.
@export_range(10.0, 360.0, 5.0, "or_greater") var fltSteerDeg: float = 190.0
## How much of that is left when slow or stopped. 0: can't turn on the spot.
@export_range(0.0, 1.0, 0.01) var fltStoppedSteer: float = 0.24
## How much of it is left in the air.
@export_range(0.0, 1.0, 0.01) var fltAirSteer: float = 0.3
## How quickly it answers the wheel. Lower: heavier, lazier.
@export_range(0.5, 20.0, 0.1, "or_greater") var fltSteerResponse: float = 4.0

@export_group("Grip")
## How quickly a sideways slide stops. Lower: longer drifts. 0: like ice.
@export_range(0.0, 20.0, 0.1, "or_greater") var fltSideGrip: float = 5.0
## How well the tyres pass on the engine's push. Lower: slower to change speed, wheels spin.
@export_range(0.2, 20.0, 0.1, "or_greater") var fltGrip: float = 4.0

@export_group("Weight")
## Gravity, as a multiple of the ordinary one. Lower: longer, floatier jumps.
@export_range(0.1, 5.0, 0.05, "or_greater") var fltGravityScale: float = 1.5
## Speed lost to the air. Mostly felt in jumps.
@export_range(0.0, 2.0, 0.01, "or_greater") var fltAirDrag: float = 0.2
## The ball's weight, kg: only matters when it hits something loose.
@export_range(1.0, 2000.0, 1.0, "or_greater") var fltBallMass: float = 200.0
## The ball's size, metres. Bigger: smoother over kerbs, but it needs more room beside walls.
@export_range(0.2, 3.0, 0.05, "or_greater") var fltBallRadius: float = 1.5
## Still counts as on the ground this far above it, metres.
@export_range(0.0, 3.0, 0.05, "or_greater") var fltGroundReach: float = 1.0
## Rolls up onto steps this high without being thrown up, metres.
@export_range(0.0, 1.0, 0.05, "or_greater") var fltKerbHeight: float = 0.35

@export_group("Looks")
## How far it leans in a turn, degrees. Below 0: leans out of it.
@export_range(-45.0, 45.0, 0.5) var fltRollDeg: float = 9.5
## The most the nose lifts or dips when speeding up or slowing down, degrees.
@export_range(0.0, 30.0, 0.5) var fltPitchDeg: float = 5.0
## The most the body drops on landing, metres.
@export_range(0.0, 1.0, 0.01) var fltLandingDip: float = 0.15
## How quickly it settles to the slope of the ground.
@export_range(1.0, 40.0, 0.5, "or_greater") var fltTiltSmoothing: float = 13.0
## How far the front wheels turn, degrees.
@export_range(0.0, 70.0, 1.0) var fltWheelSteerDeg: float = 38.0


func apply_to(nodVehicle: Node) -> void:
	super.apply_to(nodVehicle)
	# The controller sets its ball up once, from the values it starts with: change it here after that.
	var nodBall: RigidBody3D = (nodVehicle as CarController).nodBall
	if nodBall == null:
		return
	nodBall.mass = fltBallMass
	nodBall.gravity_scale = fltGravityScale
	nodBall.linear_damp = fltAirDrag
	for nodShape: Node in nodBall.find_children("*", "CollisionShape3D", false, false):
		var resSphere: SphereShape3D = (nodShape as CollisionShape3D).shape as SphereShape3D
		if resSphere != null and not is_equal_approx(resSphere.radius, fltBallRadius):
			nodBall.global_position.y += fltBallRadius - resSphere.radius # Still resting on the ground.
			resSphere.radius = fltBallRadius
