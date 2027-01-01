class_name GarageSettings
extends Resource
## What a garage charges and how long it takes, before the faction's own price and time (FactionSettings).
## The values in use are in game/courier/garage_settings.tres: open it in the inspector to change them.

const STR_PATH: String = "res://game/courier/garage_settings.tres"

@export_group("Fuel")
## Credits for a full tank from empty, and the seconds it takes.
@export var fltFuelPrice: float = 15.0
@export var fltFuelSeconds: float = 10.0
@export_group("Repairs")
## Credits to mend 100% damage, and the seconds it takes.
@export var fltRepairPrice: float = 60.0
@export var fltRepairSeconds: float = 24.0
## A bicycle costs this share of that.
@export_range(0.0, 1.0, 0.05) var fltBicycle: float = 0.25


static func load_shared() -> GarageSettings:
	var resOut: GarageSettings = load(STR_PATH) as GarageSettings
	return resOut if resOut != null else GarageSettings.new()
