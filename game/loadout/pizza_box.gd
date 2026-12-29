class_name PizzaBox
extends Resource
## One kind of pizza box to fit to a vehicle: how much room it adds to the vehicle's and how fast pizzas cool in it.
## The kinds there are stand in game/loadout/loadout_settings.tres (LoadoutSettings.arrBoxes).

## What the saved game calls it: don't change it once there are saves.
@export var strId: String = ""
@export var strName: String = ""
## The vehicle's room with this box, as a multiple of its own (VehicleRecipe.carries): 1.25 is a quarter more.
@export_range(0.25, 4.0, 0.05) var fltRoom: float = 1.0
## How fast a pizza cools in it, as a multiple of DeliverySettings.fltCooling.
@export_range(0.0, 2.0, 0.05) var fltCooling: float = 1.0
## Credits, once: then it can go in any loadout of any vehicle. 0: yours from the start.
@export var intPrice: int = 0
## Whose it is (CityPeople.Kind), sold once their faction has trusted you; or -1: anyone can buy it.
@export_range(-1, 12) var intPeople: int = -1
## The placeholder's height, as a multiple of the ordinary box's, and bright bands round it.
@export_range(0.5, 2.0, 0.05) var fltTall: float = 1.0
@export var bolBands: bool = false


## "holds 5 units, pizzas cool 50% slower". intHolds: the vehicle's room with it (LoadoutSettings.room_on).
func about(intHolds: int) -> String:
	var strCools: String = "pizzas cool as usual"
	if fltCooling < 1.0:
		strCools = "pizzas cool %.0f%% slower" % ((1.0 - fltCooling) * 100.0)
	elif fltCooling > 1.0:
		strCools = "pizzas cool %.0f%% faster" % ((fltCooling - 1.0) * 100.0)
	return "holds %s, %s" % [CargoItem.units_text(intHolds), strCools]
