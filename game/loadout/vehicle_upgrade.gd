class_name VehicleUpgrade
extends Resource
## One thing to fit in a loadout besides the pizza box: an engine part or a gadget. A faction sells them once it has
## trusted you (CourierKit.arrOpened): which one comes from which of its peoples is intPeople. What it does is one or
## more of the fields below, each asked for by whoever it concerns (CourierKit.engine_on, gadget_on). All of them are
## in game/loadout/loadout_settings.tres (LoadoutSettings.arrUpgrades).

enum Place { ENGINE, GADGET }
## What it can be fitted to: anything with an engine, the ones that boost (not the microlight), cars and vans, the
## microlight, or everything.
enum Fits { ENGINES, BOOSTERS, CARS, MICROLIGHT, ALL }

const STR_PLACES: Array[String] = ["Engine", "Gadget"]

## What the saved game calls it: don't change it once there are saves.
@export var strId: String = ""
@export var strName: String = ""
## What it does, in a few words.
@export var strAbout: String = ""
@export var intPlace: Place = Place.ENGINE
@export var intFits: Fits = Fits.ENGINES
## Whose it is.
@export var intPeople: CityPeople.Kind = CityPeople.Kind.HUMAN
## Credits, once: then it can go in any loadout of any vehicle it fits.
@export var intPrice: int = 300

@export_group("Engine")
## The boost is this many times as fast.
@export_range(1.0, 2.0, 0.05) var fltBoost: float = 1.0
## It burns this share of the usual fuel.
@export_range(0.1, 1.0, 0.05) var fltBurns: float = 1.0
## Filling up costs this share of the usual price; and whether any pump will do, dry or not, whatever the news does to prices.
@export_range(0.1, 1.0, 0.05) var fltFuelPrice: float = 1.0
@export var bolBurnsAnything: bool = false
## Grip, and how high a step it rolls onto, as times the usual. bolFloods: as quick through a flood as the 4WD van.
@export_range(1.0, 3.0, 0.05) var fltGrip: float = 1.0
@export_range(1.0, 3.0, 0.05) var fltKerb: float = 1.0
@export var bolFloods: bool = false
## The microlight: how fast it sinks, how slowly it can fly, and how much of the wind it feels, as shares of the usual.
@export_range(0.1, 1.0, 0.05) var fltSink: float = 1.0
@export_range(0.5, 1.0, 0.05) var fltStall: float = 1.0
@export_range(0.0, 1.0, 0.05) var fltWind: float = 1.0

@export_group("Gadget")
## A crash does this share of the usual damage.
@export_range(0.0, 1.0, 0.05) var fltDamage: float = 1.0
## A hit with a car of the traffic does this share of the usual damage, to the pizzas too, and doesn't stop the engine if
## it is below 1.
@export_range(0.0, 1.0, 0.05) var fltRam: float = 1.0
## The gadget key shows the city in ultraviolet (GadgetKey).
@export var bolNightSight: bool = false
## Police checkpoints lift their arm as you come.
@export var bolPolicePass: bool = false
## The phone shows the orders waiting at the pizza place wherever you are.
@export var bolSeesOrders: bool = false
## The gadget key takes you this far along your way, once a shift, metres.
@export var fltJump: float = 0.0


## Whether a vehicle (CityPlayer.Mode) can have it.
func fits(intVehicle: int) -> bool:
	match intFits:
		Fits.ENGINES:
			return VehicleWear.has_engine(intVehicle)
		Fits.BOOSTERS:
			return VehicleWear.has_engine(intVehicle) and intVehicle != CityPlayer.Mode.MICROLIGHT
		Fits.CARS:
			return CityPlayer.is_car(intVehicle)
		Fits.MICROLIGHT:
			return intVehicle == CityPlayer.Mode.MICROLIGHT
	return intVehicle != CityPlayer.Mode.FOOT


## Whether the gadget key does something with it.
func has_key() -> bool:
	return bolNightSight or fltJump > 0.0
