class_name JetskiHandling
extends VehicleHandling
## How the jetski drives (jetski.tres): JetskiController.

@export_group("Speed")
## Top speed, metres a second. Times 3.6 for km/h: 26 is about 94 km/h.
@export_range(1.0, 80.0, 0.5, "or_greater") var fltMaxSpeed: float = 26.0
## Top speed and pick-up with Shift held, as a multiple of the ordinary ones.
@export_range(1.0, 3.0, 0.05, "or_greater") var fltBoostMultiplier: float = 1.45
## Top speed backwards, as a share of the one forwards.
@export_range(0.0, 1.0, 0.01) var fltReverseShare: float = 0.2
## Metres a second gained each second.
@export_range(0.5, 60.0, 0.5, "or_greater") var fltAcceleration: float = 11.0
## Metres a second lost each second with no throttle.
@export_range(0.0, 40.0, 0.1, "or_greater") var fltDrag: float = 4.5
## Metres a second lost each second when braking.
@export_range(0.0, 60.0, 0.5, "or_greater") var fltBraking: float = 14.0
## Metres a second lost each second when it runs up a beach.
@export_range(0.0, 100.0, 1.0, "or_greater") var fltAgroundDrag: float = 40.0

@export_group("Walls")
## Hitting a wall always takes off the speed going into it. This is how much it also slows along the
## wall, as a share of that. 0: slides along freely. Higher: scrapes to a stop sooner.
@export_range(0.0, 1.0, 0.01, "or_greater") var fltWallScrape: float = 0.3

@export_group("Steering")
## How fast it turns, radians a second (3.14 is half a turn).
@export_range(0.1, 6.0, 0.05, "or_greater") var fltTurnSpeed: float = 1.7
## How much of that is left at top speed.
@export_range(0.0, 1.0, 0.01) var fltTurnShareFast: float = 0.55
## How quickly a slide turns into the new heading. Lower: wider, slidier turns.
@export_range(0.1, 15.0, 0.1, "or_greater") var fltGrip: float = 2.2

@export_group("Floating")
## How hard the water pushes it up. Higher: stiffer, lower: softer.
@export_range(1.0, 200.0, 1.0, "or_greater") var fltSpring: float = 40.0
## How quickly the bouncing dies away. Lower: bouncier.
@export_range(0.0, 40.0, 0.5, "or_greater") var fltDamper: float = 9.0
## How hard it is pulled down when out of the water, metres a second each second.
@export_range(1.0, 60.0, 0.5, "or_greater") var fltGravity: float = 14.0

@export_group("Looks")
## How far it leans in a turn, degrees.
@export_range(-60.0, 60.0, 0.5) var fltBankDeg: float = 26.0
## How far the nose lifts at top speed, degrees.
@export_range(0.0, 40.0, 0.5) var fltNoseUpDeg: float = 7.0
## How far it bobs up and down when still, metres.
@export_range(0.0, 0.5, 0.01) var fltBob: float = 0.11
## How far it skips up off the waves at top speed, metres.
@export_range(0.0, 0.6, 0.01) var fltBounce: float = 0.16
