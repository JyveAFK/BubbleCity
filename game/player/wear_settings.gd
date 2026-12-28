class_name WearSettings
extends Resource
## What crashes and driving cost: when a knock counts as a crash, what it does to the vehicle and the
## pizzas, the smoke, and how far a tank goes. The values in use are in game/player/wear_settings.tres:
## open it in the inspector to change them. What a garage charges is in GarageSettings.

const STR_PATH: String = "res://game/player/wear_settings.tres"

@export_group("Crashes")
## A knock that changes your speed by less than this costs nothing, metres a second (6 is 22 km/h).
@export var fltHitFrom: float = 6.0
## Coming down on your wheels counts only past this fall speed, and then only by this share.
@export var fltLandingFrom: float = 9.0
@export_range(0.0, 1.0, 0.05) var fltLandingShare: float = 0.5
## Damage for every metre a second past fltHitFrom, percent; and what each carried pizza loses.
@export var fltDamagePer: float = 1.6
@export var fltPizzaPer: float = 1.5
## The most one crash can do of either, percent.
@export_range(0.0, 100.0, 1.0) var fltDamageMost: float = 40.0
@export_range(0.0, 100.0, 1.0) var fltPizzaMost: float = 35.0
## The engine cuts out after a crash: seconds for the lightest and for one of 30 m/s or more.
@export var fltStallLeast: float = 0.6
@export var fltStallMost: float = 2.5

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
## Minutes flat out on a full tank, by CityPlayer.Mode (0: no engine). The microlight's is in
## handling/microlight.tres (Fuel Seconds).
@export var pckMinutes: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 10.0, 12.0, 10.0, 0.0])
## Boost and the hoverbike's thruster burn this many times as much.
@export var fltBoostBurns: float = 2.0
## With an empty tank this share of the speed is left, so you can always limp to a pump.
@export_range(0.1, 1.0, 0.05) var fltReserve: float = 0.3
## The gauge says LOW from this much down, percent, and you are told.
@export_range(0.0, 100.0, 1.0) var fltLow: float = 20.0


static func load_shared() -> WearSettings:
	var resOut: WearSettings = load(STR_PATH) as WearSettings
	return resOut if resOut != null else WearSettings.new()


func damage_from(fltHit: float) -> float:
	return clampf((fltHit - fltHitFrom) * fltDamagePer, 0.0, fltDamageMost)


func pizza_from(fltHit: float) -> float:
	return clampf((fltHit - fltHitFrom) * fltPizzaPer, 0.0, fltPizzaMost)


func stall_from(fltHit: float) -> float:
	return remap(clampf(fltHit, fltHitFrom, 30.0), fltHitFrom, 30.0, fltStallLeast, fltStallMost)
