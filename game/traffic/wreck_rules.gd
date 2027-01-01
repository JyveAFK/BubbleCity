class_name WreckRules
extends Resource
## What happens when you run into the city's cars and the things on its streets. As it is here they are only knocked about; a game that has you
## wreck them puts its own in resNow.

## The one in use.
static var resNow: WreckRules = WreckRules.new()

## A crushed car lies in the road this long before it is towed away, seconds.
@export_range(5.0, 120.0, 1.0) var fltLies: float = 30.0
## Going over a car takes this share of your speed.
@export_range(0.0, 1.0, 0.01) var fltSlows: float = 0.12


## Whether you flatten what you hit just now.
func is_wrecking() -> bool:
	return false


## How much more you knock others about than usual, just now.
func caused_times() -> float:
	return 1.0


func can_crush(_intKind: int) -> bool:
	return false


## What one of the things on the streets costs (StreetKinds).
func of_thing(_strKind: String) -> int:
	return 0


## What a car costs, by its kind in the TrafficFleet.
func of_car(_intKind: int) -> int:
	return 0
