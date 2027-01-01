class_name MicrolightHandling
extends VehicleHandling
## How the microlight flies (microlight.tres): MicrolightController. The numbers are those of
## VehicleControllers' microlight, except the engine's climb (2.5 there).

@export_group("Engine")
## How hard the engine (Shift) lifts it, metres a second. It sinks about 1.3 by itself, so 6 climbs at
## about 4.7.
@export_range(0.0, 30.0, 0.1, "or_greater") var fltEngineClimb: float = 6.0
## How much faster it flies with the engine on, metres a second.
@export_range(0.0, 20.0, 0.1, "or_greater") var fltEngineSpeed: float = 2.0
## How long a full tank lasts, seconds.
@export_range(1.0, 1800.0, 1.0, "or_greater") var fltFuelSeconds: float = 300.0
## How long an empty tank takes to fill again, standing on the ground, seconds. Only for the test scene:
## in the city a garage fills it (GarageSettings).
@export_range(0.1, 120.0, 0.1, "or_greater") var fltRefuelSeconds: float = 10.0

@export_group("Speeds and glide")
## Slower than this it stalls and drops, metres a second. Times 3.6 for km/h: 9 is about 32 km/h.
@export_range(1.0, 40.0, 0.5, "or_greater") var fltStallSpeed: float = 9.0
## The speed it flies at by itself.
@export_range(2.0, 60.0, 0.5, "or_greater") var fltTrimSpeed: float = 13.0
## The fastest it dives.
@export_range(3.0, 120.0, 0.5, "or_greater") var fltMaxSpeed: float = 26.0
## How fast it sinks with the engine off at its best speed, metres a second. Lower glides further.
@export_range(0.0, 10.0, 0.05, "or_greater") var fltMinSink: float = 1.2
## The speed it sinks least at.
@export_range(1.0, 60.0, 0.5, "or_greater") var fltBestSpeed: float = 12.0
## How quickly it sinks more when faster or slower than that.
@export_range(0.0, 0.2, 0.001, "or_greater") var fltSinkGrowth: float = 0.02
## Seconds to pick up speed in a dive.
@export_range(0.05, 10.0, 0.05, "or_greater") var fltSpeedResponse: float = 1.0
## Seconds for a dive's extra speed to die away. Higher: it carries further.
@export_range(0.05, 20.0, 0.05, "or_greater") var fltSpeedBleed: float = 4.0
## How much height a turn costs. 0: none.
@export_range(0.0, 6.0, 0.1) var fltBankSinkPower: float = 1.5

@export_group("Handling")
## The steepest it banks, degrees. Steeper turns tighter.
@export_range(5.0, 70.0, 1.0) var fltMaxBankDeg: float = 40.0
## How fast it rolls into a bank, degrees a second.
@export_range(5.0, 180.0, 1.0, "or_greater") var fltBankRateDeg: float = 45.0
## How far the nose goes down (W), degrees.
@export_range(0.0, 60.0, 1.0) var fltMaxPitchDownDeg: float = 28.0
## How far the nose goes up (S), degrees.
@export_range(0.0, 60.0, 1.0) var fltMaxPitchUpDeg: float = 26.0
## The dive that gives the top speed, degrees.
@export_range(5.0, 85.0, 1.0) var fltDiveSpeedAngleDeg: float = 45.0
## How fast the nose moves, degrees a second.
@export_range(5.0, 180.0, 1.0, "or_greater") var fltPitchRateDeg: float = 40.0
## How quickly a roll or pitch gets going. Lower: softer.
@export_range(0.1, 20.0, 0.1, "or_greater") var fltBuildUp: float = 6.0
## How quickly it arrives at the bank or pitch you ask for. Lower: softer.
@export_range(0.1, 10.0, 0.05, "or_greater") var fltSettle: float = 1.5

@export_group("On the ground")
## The speed it lifts off at, metres a second.
@export_range(1.0, 40.0, 0.5, "or_greater") var fltTakeoffSpeed: float = 10.5
## Metres a second gained each second, rolling; half as much again with the engine.
@export_range(0.5, 30.0, 0.1, "or_greater") var fltRunAcceleration: float = 3.0
## Metres a second lost each second, rolling free.
@export_range(0.0, 30.0, 0.1, "or_greater") var fltRollDrag: float = 4.0
## Metres a second lost each second, braking.
@export_range(0.0, 60.0, 0.5, "or_greater") var fltBraking: float = 9.0
## How fast it backs up, metres a second.
@export_range(0.0, 10.0, 0.1) var fltReverseSpeed: float = 1.5
## How fast it turns when slow, radians a second (3.14 is half a turn).
@export_range(0.1, 6.0, 0.05, "or_greater") var fltGroundTurnSlow: float = 1.1
## How fast it turns at take-off speed.
@export_range(0.0, 6.0, 0.05, "or_greater") var fltGroundTurnRate: float = 0.4
## The extra lift as it leaves the ground, metres a second. It fades over 3 seconds.
@export_range(0.0, 20.0, 0.1, "or_greater") var fltLaunchLift: float = 3.0
