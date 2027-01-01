class_name Blimp
extends RefCounted
## One cargo blimp in the air or at a mast (Blimps).

var intDesign: int = 0
var intPaint: int = 0
## Its flight, or its stay at a mast, and when that began (AirTraffic.fltClock). And the flight after it, once it is planned.
var objFlight: AirFlight = null
var fltStart: float = 0.0
var objNext: AirFlight = null
## The mast it is at or on its way to, and the one its next flight goes to.
var objDock: DockingSpires.Dock = null
var objNextDock: DockingSpires.Dock = null
## Standing at objDock, not on its way.
var bolDocked: bool = false
var trnAt: Transform3D = Transform3D.IDENTITY
var fltShown: float = 0.0
var bolLeaving: bool = false
## No new plan before this moment, after one that failed.
var fltTryAt: float = 0.0
## Turns of its fans, and its own beat of the flashing lamps.
var fltBlades: float = 0.0
var fltBeat: float = 0.0
## What the everyday craft go round.
var objGiant: AirGiant = AirGiant.new()


func fly(objOn: AirFlight, fltFrom: float, objTo: DockingSpires.Dock, bolAtMast: bool) -> void:
	objFlight = objOn
	fltStart = fltFrom
	objDock = objTo
	bolDocked = bolAtMast
	objNext = null
	objNextDock = null
	objGiant.fly(objOn, fltFrom)


func ends() -> float:
	return fltStart + objFlight.seconds()
