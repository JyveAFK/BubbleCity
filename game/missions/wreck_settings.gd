class_name WreckSettings
extends WreckRules
## Wrecking things, in a mission in which you flatten what you hit (Mission.crushes): what each costs, for a damage bill (Mission.Job.WRECK),
## and which cars can be crushed at all. The values in use are in game/missions/wreck_settings.tres: open it in the Inspector to change them.

const STR_PATH: String = "res://game/missions/wreck_settings.tres"

## Credits, by the names in StreetKinds.DIC_KINDS. What isn't here costs intThing.
@export var dicThings: Dictionary[String, int] = {}
@export_range(0, 1000) var intThing: int = 10
## A car, parked or driving, costs this much for each kilogram it weighs: 0.3 is 390 for a saloon.
@export_range(0.0, 5.0, 0.05) var fltPerKilo: float = 0.3
## Running into a car without wrecking it.
@export_range(0, 1000) var intDent: int = 50
## Only cars up to this weight are crushed, kilograms: buses and big trucks are not.
@export_range(500.0, 20000.0, 100.0) var fltHeaviest: float = 4000.0

static var resShared: WreckSettings = null


static func load_shared() -> WreckSettings:
	if resShared == null:
		resShared = load(STR_PATH) as WreckSettings
		if resShared == null:
			resShared = WreckSettings.new()
	return resShared


## What one of the things on the streets costs (StreetKinds).
func of_thing(strKind: String) -> int:
	if StreetKinds.ARR_PARKED.has(strKind):
		return of_car(PizzaTraffic.DIC_PARKED[strKind])
	return dicThings.get(strKind, intThing)


## What a car costs (TrafficModels.Kind).
func of_car(intKind: int) -> int:
	return roundi(TrafficModels.weight_of(intKind) * fltPerKilo / 10.0) * 10


func can_crush(intKind: int) -> bool:
	return TrafficModels.weight_of(intKind) <= fltHeaviest


func is_wrecking() -> bool:
	return MissionRunner.is_wrecking()


func caused_times() -> float:
	return MissionRunner.caused_times()
