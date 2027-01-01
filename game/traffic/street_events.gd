class_name StreetEvents
extends Node
## What is going on in the city tonight, as far as its traffic and trains need to know: busier streets, more buses, a street race, jams, checkpoints,
## a strike. Nothing, as it is here. Which roads are shut or jammed is in RoadState.


## How busy the roads are at world x, z, as a multiple of the usual.
func traffic_times(_fltX: float, _fltZ: float) -> float:
	return 1.0


## Extra buses at world x, z.
func more_buses(_fltX: float, _fltZ: float) -> int:
	return 0


## How many race along the roads of a street race, and the band they are of (TrafficBand.strName).
func racers() -> int:
	return 0


func race_band() -> String:
	return ""


## Each car waits this long at a police checkpoint, seconds.
func check_seconds() -> float:
	return 9.0


## Whether the trains are on strike.
func is_strike() -> bool:
	return false


## A line for whoever is playing.
func tell(strText: String, _fltSeconds: float) -> void:
	print(strText)


# ---------------------------------------------------------------- jammed roads

## Cars standing in a jam near you, at most.
func jam_cars() -> int:
	return 0


## And how far out, metres.
func jam_reach() -> float:
	return 150.0


## The front of a row goes after this long, from and to, seconds.
func jam_goes() -> Vector2:
	return Vector2(7.0, 18.0)


## The road each row takes, metres.
func jam_wide() -> float:
	return 3.4
