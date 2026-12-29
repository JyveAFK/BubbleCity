class_name WreckSettings
extends Resource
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
## A crushed car lies in the road this long before it is towed away, seconds.
@export_range(5.0, 120.0, 1.0) var fltLies: float = 30.0
## Going over a car takes this share of your speed.
@export_range(0.0, 1.0, 0.01) var fltSlows: float = 0.12

static var resShared: WreckSettings = null


static func load_shared() -> WreckSettings:
	if resShared == null:
		resShared = load(STR_PATH) as WreckSettings
		if resShared == null:
			resShared = WreckSettings.new()
	return resShared


## What one of the things on the streets costs (StreetKinds).
func of_thing(strKind: String) -> int:
	var varCar: Variant = StreetKinds.PARKED.find_key(strKind)
	if varCar != null:
		return of_car(int(varCar))
	return dicThings.get(strKind, intThing)


## What a car costs (TrafficModels.Kind).
func of_car(intKind: int) -> int:
	return roundi(TrafficModels.weight_of(intKind) * fltPerKilo / 10.0) * 10


func can_crush(intKind: int) -> bool:
	return TrafficModels.weight_of(intKind) <= fltHeaviest
