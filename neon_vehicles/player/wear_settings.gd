class_name WearSettings
extends Resource
## What landings and driving cost, what damage does, the smoke, and how far a tank goes. How bad a crash is
## and what it does is in HitFeel (neon_vehicles/player/hits/). The values in use are in neon_vehicles/player/wear_settings.tres:
## open it in the inspector to change them. What a garage charges is in GarageSettings.

const STR_PATH: String = "res://neon_vehicles/player/wear_settings.tres"

@export_group("Landings")
## Coming down on your wheels counts only past this fall speed, metres a second, and then only by this
## share, as if you had hit a wall squarely that fast.
@export var fltLandingFrom: float = 9.0
@export_range(0.0, 1.0, 0.05) var fltLandingShare: float = 0.5

@export_group("Damage")
## A vehicle with 100% damage has this share of its speed left.
@export_range(0.1, 1.0, 0.05) var fltSlowest: float = 0.4
## The microlight has to stay in the air, so its engine keeps more.
@export_range(0.1, 1.0, 0.05) var fltSlowestFlying: float = 0.65

@export_group("Smoke")
## It smokes only with more damage than this, percent.
@export_range(0.0, 100.0, 1.0) var fltSmokeFrom: float = 50.0
## Seconds it smokes for after a crash, thinning out all the while.
@export var fltSmoke: float = 180.0

@export_group("Fuel")
## Minutes flat out on a full tank, by Rides.Mode (0: no engine). The microlight's is in
## handling/microlight.tres (Fuel Seconds), the cyberpunk vehicles' in PlayerVehicles.
@export var pckMinutes: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 10.0, 12.0, 10.0, 0.0, 11.0, 8.0, 14.0, 16.0])
## Boost and the hoverbike's thruster burn this many times as much.
@export var fltBoostBurns: float = 2.0
## With an empty tank this share of the speed is left, so you can always limp to a pump.
@export_range(0.1, 1.0, 0.05) var fltReserve: float = 0.3
## The gauge says LOW from this much down, percent, and you are told.
@export_range(0.0, 100.0, 1.0) var fltLow: float = 20.0


static func load_shared() -> WearSettings:
	var resOut: WearSettings = load(STR_PATH) as WearSettings
	return resOut if resOut != null else WearSettings.new()
