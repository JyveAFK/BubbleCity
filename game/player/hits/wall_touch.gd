class_name WallTouch
extends RefCounted
## The wall a vehicle is touching, for its controller: tells the first touch, which is a hit, from
## leaning on the same wall after that.

## Out of touch this long, seconds, the engine no longer pushes along the wall.
const FLT_LET_GO: float = 0.12
## Something this fast is not moving but being put somewhere else, metres a second.
const FLT_TOO_FAST: float = 90.0

## Which way the wall faces, or ZERO: not touching one.
var vc3Facing: Vector3 = Vector3.ZERO
## The last one, and seconds since.
var vc3Last: Vector3 = Vector3.ZERO
var fltSince: float = INF


## Every physics tick, before meeting anything.
func age(fltDelta: float) -> void:
	fltSince += fltDelta
	if fltSince > FLT_LET_GO:
		vc3Facing = Vector3.ZERO


func forget() -> void:
	vc3Facing = Vector3.ZERO
	fltSince = INF


## Touching it without going into it.
func lean(vc3Normal: Vector3) -> void:
	vc3Facing = level(vc3Normal).normalized()
	vc3Last = vc3Normal
	fltSince = 0.0


## Touching something at a speed of vc3Velocity against it. The hit, if this is the first of it, or null.
func meet(resFeel: HitFeel, vc3Velocity: Vector3, objTouch: KinematicCollision3D) -> VehicleHit:
	return meet_at(resFeel, vc3Velocity, objTouch.get_normal(), objTouch.get_position(), is_traffic(objTouch.get_collider()))


func meet_at(resFeel: HitFeel, vc3Velocity: Vector3, vc3Normal: Vector3, vc3At: Vector3, bolTraffic: bool) -> VehicleHit:
	var bolSame: bool = fltSince < HitFeel.FLT_SAME_WALL and vc3Last.dot(vc3Normal) > 0.7
	lean(vc3Normal)
	if bolSame:
		return null
	var objHit: VehicleHit = VehicleHit.make(resFeel, vc3Velocity, vc3Normal, vc3At)
	objHit.bolTraffic = bolTraffic
	return objHit


## How fast what it touches is moving itself, level.
static func moving(objTouch: KinematicCollision3D) -> Vector3:
	return level(objTouch.get_collider_velocity()) if is_traffic(objTouch.get_collider()) else Vector3.ZERO


static func is_traffic(objCollider: Object) -> bool:
	return objCollider is AnimatableBody3D and (objCollider as AnimatableBody3D).collision_layer & TrafficDraw.INT_LAYER != 0


static func level(vc3Any: Vector3) -> Vector3:
	return Vector3(vc3Any.x, 0.0, vc3Any.z) if vc3Any.length() < FLT_TOO_FAST else Vector3.ZERO
