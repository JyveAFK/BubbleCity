class_name AirCraft
extends RefCounted
## One flying craft of the traffic in the air (AirTraffic): on a landing pad, or on a flight.

## Number of its kind in AirSettings.arrKinds, and of its design in AirDraw.arrDesigns.
var intKind: int = 0
var intDesign: int = 0
## How much of it is there, 0 to 1, as it fades in and out.
var fltShown: float = 0.0
var bolLeaving: bool = false
var bolGone: bool = false

## The flight it is on, when that began (AirTraffic.fltClock), and the one that follows on from it at the edge of the map.
var objFlight: AirFlight = null
var fltStart: float = 0.0
var objNext: AirFlight = null
## The pad it stands on, which way it faces there, and until when.
var objPad: RoofPads.Pad = null
var fltFacing: float = 0.0
var fltUntil: float = 0.0
## Hopeless plans in a row.
var intStuck: int = 0

## Blades: how far round, in turns, and how fast now, 0 to 1. And its own moment in the flashing of its lamps.
var fltBlades: float = 0.0
var fltSpin: float = 0.0
var fltBeat: float = randf()

## An escort: the limo it stays with. And a limo's escorts; bolEscorted: it is to have some.
var objLead: AirCraft = null
var arrEscorts: Array[AirCraft] = []
var bolEscorted: bool = false
## How much it sways, 0 to 1, as it hovers. How far an ambulance's hatch is open, 0 to 1.
var fltSway: float = 0.0
var fltHatch: float = 0.0
## Its searchlight (AirSearch): how far it reaches before it falls on something, metres (0: on nothing), and which way that faces.
var fltBeam: float = 0.0
var vc3Falls: Vector3 = Vector3.UP

## Where it is now: world metres of the base, and the place from there.
var fltBaseX: float = 0.0
var fltBaseZ: float = 0.0
var trnAt: Transform3D = Transform3D.IDENTITY


func stand_on(objOn: RoofPads.Pad, fltWay: float) -> void:
	objPad = objOn
	objFlight = null
	objNext = null
	fltFacing = fltWay
	fltBaseX = objOn.fltX
	fltBaseZ = objOn.fltZ
	trnAt = Transform3D(Basis(Vector3.UP, fltWay), Vector3(0.0, objOn.fltY, 0.0))


func fly(objOn: AirFlight, fltFrom: float) -> void:
	objFlight = objOn
	objNext = null
	fltStart = fltFrom
	fltBaseX = objOn.fltBaseX
	fltBaseZ = objOn.fltBaseZ


## It hangs in the air, at a place where it hovers or as an escort whose limo has landed.
func is_hovering(fltClock: float) -> bool:
	return (objFlight == null and objPad != null and objPad.bolAir) or (objLead != null and objFlight != null and fltClock > fltStart + objFlight.seconds())


## The pads nobody else may have: the one it is on or leaving, and the one it is going to.
func pads() -> Array[RoofPads.Pad]:
	var arrOut: Array[RoofPads.Pad] = []
	if objPad != null:
		arrOut.append(objPad)
	if objFlight != null and objFlight.objTo != null:
		arrOut.append(objFlight.objTo)
	return arrOut
