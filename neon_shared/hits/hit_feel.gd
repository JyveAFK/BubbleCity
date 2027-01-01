class_name HitFeel
extends Resource
## How hard it is to run into something: one choice of the options card's "Crashes" (forgiving.tres,
## normal.tres and tough.tres, listed in hit_feels.tres).
##
## Two graphs decide it, multiplied: how squarely you hit (resAngle) and how fast (resSpeed). The result,
## the hardness, runs from 0 (nothing happens) to 1, and everything follows it: the speed you lose, the
## damage, how long the engine is out, what the pizzas lose and how much the view shakes.
##
## To change one: open its .tres in the Inspector, click a graph and drag its points. With the vehicle
## test scene (neon_vehicles/player/test/) running, save, and the next hit uses it.

## A hit is a crash (words on the screen, damage, a stall) from this hardness up.
const FLT_CRASH: float = 0.05
## Still the same wall this long after last touching it, seconds, unless another faces a different way.
const FLT_SAME_WALL: float = 0.3
## The nose swings along a wall in full from this speed up, metres a second, and not at all when stopped.
const FLT_SWING_SPEED: float = 3.0

## On the options card.
@export var strName: String = "Forgiving"

@export_group("The two graphs")
## Across: the angle to the wall, degrees, from 0 (sliding along it) to 90 (straight into it).
## Up: how much of the hit counts. At 0 you slide along and keep all your speed; at 1 all the speed that went into the wall is gone.
@export var resAngle: Curve
## Across: how fast you hit it, km/h. Up: how bad a square hit is at that speed. 1 is the worst there is.
@export var resSpeed: Curve

@export_group("What the hardest hit does")
## Damage to the vehicle and what each carried pizza loses, percent.
@export_range(0.0, 100.0, 1.0) var fltDamageMost: float = 40.0
@export_range(0.0, 100.0, 1.0) var fltPizzaMost: float = 35.0
## Seconds the engine is out: after the lightest crash, and after the hardest.
@export_range(0.0, 5.0, 0.05) var fltStallLeast: float = 0.2
@export_range(0.0, 5.0, 0.05) var fltStallMost: float = 0.5

@export_group("Traffic")
## A car knocks you into a spin from this hardness up. Below it you are only pushed aside, and keep control.
@export_range(0.0, 1.0, 0.01) var fltSpinFrom: float = 0.15

@export_group("Along a wall")
## How fast the nose swings round along a wall it is glancing off, for every radian it points into it
## (0: not at all). Never while you steer into the wall.
@export_range(0.0, 10.0, 0.1) var fltSwing: float = 4.0


## How much of a hit at this angle counts, 0 to 1.
func angle_share(fltDegrees: float) -> float:
	return clampf(resAngle.sample_baked(clampf(fltDegrees, 0.0, 90.0)), 0.0, 1.0)


## How bad a square hit at this speed is, 0 to 1. Metres a second.
func speed_share(fltSpeed: float) -> float:
	return clampf(resSpeed.sample_baked(clampf(fltSpeed * 3.6, resSpeed.min_domain, resSpeed.max_domain)), 0.0, 1.0)


## How hard a hit is, 0 to 1: metres a second, and degrees to the wall.
func hardness(fltSpeed: float, fltDegrees: float) -> float:
	return angle_share(fltDegrees) * speed_share(fltSpeed)


func stall_from(fltHardness: float) -> float:
	return lerpf(fltStallLeast, fltStallMost, fltHardness)


## The angle between a way of going and a wall that faces vc3Out, degrees: 90 is straight into it, 0 along
## it or away from it.
static func angle_to(vc3Way: Vector3, vc3Out: Vector3) -> float:
	return rad_to_deg(asin(clampf(-vc3Way.normalized().dot(vc3Out), 0.0, 1.0)))


## What is left of a velocity after running into a wall that faces vc3Out: it goes along the wall, with
## all its speed at a glancing angle, down to no more than ran along the wall anyway at a square one. The
## first touch (bolFirst) also takes the hit's hardness off that; leaning on the wall after it doesn't.
func slide(vc3Velocity: Vector3, vc3Out: Vector3, bolFirst: bool) -> Vector3:
	var fltInto: float = -vc3Velocity.dot(vc3Out)
	if fltInto <= 0.0:
		return vc3Velocity
	var vc3Along: Vector3 = vc3Velocity + vc3Out * fltInto
	var fltSpeed: float = vc3Velocity.length()
	var fltDegrees: float = angle_to(vc3Velocity, vc3Out)
	var fltKept: float = lerpf(fltSpeed, vc3Along.length(), angle_share(fltDegrees))
	if bolFirst:
		fltKept *= 1.0 - hardness(fltSpeed, fltDegrees)
	return vc3Along.normalized() * fltKept


## Which way an engine pushing along vc3Push moves you with a wall there that faces vc3Out: along the
## wall. Shorter than 1 by as much of the push as the wall takes. ZERO for vc3Out: no wall.
func way_along(vc3Push: Vector3, vc3Out: Vector3) -> Vector3:
	var fltInto: float = -vc3Push.dot(vc3Out)
	if vc3Out == Vector3.ZERO or fltInto <= 0.0:
		return vc3Push
	var vc3Along: Vector3 = vc3Push + vc3Out * fltInto
	return vc3Along.normalized() * (1.0 - angle_share(angle_to(vc3Push, vc3Out)) * fltInto * fltInto)


## How far the nose turns this tick to lie along a wall that faces vc3Out, radians, left is positive.
## vc3Nose is where it points, fltSpeed metres a second, fltSteer -1 left to 1 right.
func swing(vc3Nose: Vector3, vc3Out: Vector3, fltSpeed: float, fltSteer: float, fltDelta: float) -> float:
	var fltInto: float = -vc3Nose.dot(vc3Out)
	if vc3Out == Vector3.ZERO or fltInto <= 0.0:
		return 0.0
	var fltSide: float = signf(vc3Nose.cross(vc3Out).y)
	if fltSteer * fltSide > 0.1: # Steering is the other way round: right is negative.
		return 0.0
	return fltSide * asin(minf(fltInto, 1.0)) * (1.0 - angle_share(angle_to(vc3Nose, vc3Out))) * (1.0 - exp(-fltSwing * fltDelta)) \
		* clampf(fltSpeed / FLT_SWING_SPEED, 0.0, 1.0)


## The one picked on the options card.
static func current() -> HitFeel:
	return HitFeels.shared().pick(HitFeels.intCrashes)
