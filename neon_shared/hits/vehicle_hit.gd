class_name VehicleHit
extends RefCounted
## One time a vehicle ran into something: what the vehicles report (hit_wall), and what VehicleWear,
## GameJuice and the vehicle test scene go by.

## How fast it was going, against what it hit, metres a second; and the same afterwards.
var fltSpeed: float = 0.0
var fltAfter: float = 0.0
## To the wall, degrees: 90 is straight into it.
var fltAngle: float = 0.0
## 0 to 1 (HitFeel.hardness).
var fltHardness: float = 0.0
## Where they touched, and the way it pushed the vehicle.
var vc3At: Vector3 = Vector3.ZERO
var vc3Out: Vector3 = Vector3.ZERO
## Against one of the traffic's cars: CityTraffic judges those.
var bolTraffic: bool = false


## A vehicle going vc3Velocity (against what it hits) meets something that faces vc3Facing.
static func make(resFeel: HitFeel, vc3Velocity: Vector3, vc3Facing: Vector3, vc3Touch: Vector3) -> VehicleHit:
	var objHit: VehicleHit = VehicleHit.new()
	objHit.fltSpeed = vc3Velocity.length()
	objHit.fltAngle = HitFeel.angle_to(vc3Velocity, vc3Facing)
	objHit.fltHardness = resFeel.hardness(objHit.fltSpeed, objHit.fltAngle)
	objHit.fltAfter = resFeel.slide(vc3Velocity, vc3Facing, true).length()
	objHit.vc3At = vc3Touch
	objHit.vc3Out = vc3Facing
	return objHit


## The part of its speed that went into the wall, metres a second.
func into() -> float:
	return fltSpeed * sin(deg_to_rad(fltAngle))
