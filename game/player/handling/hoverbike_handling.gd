class_name HoverbikeHandling
extends VehicleHandling
## How the hoverbike drives (hoverbike.tres): it floats on a spring over the ground or water
## (HoverBikeController).

@export_group("Speed")
## Top speed, metres a second. Times 3.6 for km/h: 45 is about 160 km/h.
@export_range(1.0, 100.0, 0.5, "or_greater") var fltMaxSpeed: float = 45.0
## Top speed and pick-up with Shift held, as a multiple of the ordinary ones.
@export_range(1.0, 3.0, 0.05, "or_greater") var fltBoostMultiplier: float = 1.6
## Top speed backwards, as a share of the one forwards.
@export_range(0.0, 1.0, 0.01) var fltReverseShare: float = 0.3
## Metres a second gained each second.
@export_range(1.0, 100.0, 0.5, "or_greater") var fltAcceleration: float = 20.0
## Metres a second lost each second with no throttle.
@export_range(0.0, 60.0, 0.5, "or_greater") var fltDeceleration: float = 10.0
## Metres a second lost each second when braking.
@export_range(0.0, 100.0, 0.5, "or_greater") var fltBraking: float = 32.0

@export_group("Steering")
## How fast it turns when slow, radians a second (3.14 is half a turn).
@export_range(0.1, 10.0, 0.05, "or_greater") var fltTurnSpeed: float = 3.0
## How much of that is left at top speed.
@export_range(0.0, 1.0, 0.01) var fltTurnShareFast: float = 0.3
## How much faster it turns while sliding (Ctrl).
@export_range(0.1, 6.0, 0.05, "or_greater") var fltClutchTurn: float = 2.5
## How quickly a slide turns into the new heading when you let go of Ctrl. Lower: longer slides.
@export_range(0.1, 20.0, 0.1, "or_greater") var fltClutchBlend: float = 4.0
## How much steering and throttle are left in the air.
@export_range(0.0, 1.0, 0.01) var fltAirControl: float = 0.4

@export_group("Hover")
## How high its middle floats, metres. Much over 1.1 and it no longer fits the drains.
@export_range(0.5, 5.0, 0.05, "or_greater") var fltHoverHeight: float = 1.1
## Over this height it is flying, not hovering, metres. Keep it well above the hover height.
@export_range(0.6, 10.0, 0.05, "or_greater") var fltHoverReach: float = 2.6
## How hard it is pushed back to its height. Lower: softer.
@export_range(1.0, 200.0, 1.0, "or_greater") var fltSpring: float = 45.0
## How quickly the bouncing dies away. Lower: bouncier.
@export_range(0.0, 40.0, 0.5, "or_greater") var fltDamper: float = 11.0
## The hardest the spring can push, so a heavy landing doesn't fling it up again.
@export_range(10.0, 500.0, 5.0, "or_greater") var fltMaxLift: float = 140.0

@export_group("Walls")
## Hitting a wall always takes off the speed going into it. This is how much it also slows along the
## wall, as a share of that. 0: slides along freely. Higher: scrapes to a stop sooner.
@export_range(0.0, 1.0, 0.01, "or_greater") var fltWallScrape: float = 0.3

@export_group("Jumps and thruster")
## How hard it is pulled down, metres a second each second.
@export_range(1.0, 80.0, 0.5, "or_greater") var fltGravity: float = 25.0
## The same on the way down, as a multiple. Lower: floatier.
@export_range(0.1, 5.0, 0.05, "or_greater") var fltAirGravityMultiplier: float = 1.5
## How fast the thruster lifts it, metres a second.
@export_range(0.0, 60.0, 0.5, "or_greater") var fltThrustSpeed: float = 18.0
## What Space does. -1: nothing, no jump at all. 0: an ordinary jump. Above 0: the thruster, and this
## is how long it can be held on a full charge, seconds.
@export_range(-1.0, 300.0, 1.0, "or_greater") var fltAllowThrust: float = 100.0
## How long an empty charge takes to fill up again, seconds. It only fills once the bike has landed
## (hovering over a street, a roof or water) with Space let go.
@export_range(0.1, 60.0, 0.1, "or_greater") var fltThrustRefill: float = 3.0
## How fast a jump leaves the ground, metres a second (when Allow Thrust is 0).
@export_range(0.0, 40.0, 0.5, "or_greater") var fltJumpSpeed: float = 12.0

@export_group("Looks")
## How far it leans in a turn, degrees.
@export_range(-60.0, 60.0, 0.5) var fltBankDeg: float = 25.0
