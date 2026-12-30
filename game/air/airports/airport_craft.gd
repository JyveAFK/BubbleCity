class_name AirportCraft
extends AirCraft
## A passenger or cargo plane or a cargo ship (AirportTraffic): at its place at an airport, or on a move (AirportPlan.Move). Where a ship is on
## its way from one airport to another, it belongs to the one it is going to.

## AirportPlan.Kind.
var intWhat: AirportPlan.Kind = AirportPlan.Kind.PLANE
## Its airport, or null for one that is only passing.
var objPort: AirportTraffic.Port = null
## Which of its kind's places it stands at, is coming to or has just left; -1: none.
var intPlace: int = -1
var objMove: AirportPlan.Move = null
## What the everyday craft keep clear of.
var objGiant: AirGiant = null


## Its own seconds on its move.
func move_time(fltClock: float) -> float:
	return fltClock - fltStart


func is_up(fltClock: float) -> bool:
	return objMove != null and move_time(fltClock) > 0.0 and objMove.is_up(move_time(fltClock))


func start(objOn: AirportPlan.Move, fltFrom: float) -> void:
	objMove = objOn
	fly(objOn.objFlight, fltFrom)
	objGiant.fly(objOn.objFlight, fltFrom)


func stand(objLines: AirportLines, fltX: float) -> void:
	objMove = null
	objFlight = null
	fltBaseX = objLines.objSite.fltX
	fltBaseZ = objLines.objSite.fltZ
	trnAt = AirportPlan.standing(objLines, intWhat, fltX)
	objGiant.objFlight = null
