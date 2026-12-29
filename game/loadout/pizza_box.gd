class_name PizzaBox
extends Resource
## One kind of pizza box to fit to a vehicle: how many orders it holds and how fast they cool in it.
## The kinds there are stand in game/loadout/loadout_settings.tres (LoadoutSettings.arrBoxes).

## What the saved game calls it: don't change it once there are saves.
@export var strId: String = ""
@export var strName: String = ""
## Orders it holds.
@export_range(1, 9) var intCarries: int = 3
## How fast a pizza cools in it, as a multiple of DeliverySettings.fltCooling.
@export_range(0.0, 2.0, 0.05) var fltCooling: float = 1.0
## Credits, once: then it can go in any loadout of any vehicle. 0: yours from the start.
@export var intPrice: int = 0
## Whose it is (CityPeople.Kind), sold once their faction has trusted you; or -1: anyone can buy it.
@export_range(-1, 12) var intPeople: int = -1
## The placeholder's height, as a multiple of the ordinary box's, and bright bands round it.
@export_range(0.5, 2.0, 0.05) var fltTall: float = 1.0
@export var bolBands: bool = false


## "holds 4, pizzas cool 50% slower". intExtra: how many more the vehicle has room for (LoadoutSettings.extra).
func about(intExtra: int = 0) -> String:
	var strCools: String = "pizzas cool as usual"
	if fltCooling < 1.0:
		strCools = "pizzas cool %.0f%% slower" % ((1.0 - fltCooling) * 100.0)
	elif fltCooling > 1.0:
		strCools = "pizzas cool %.0f%% faster" % ((fltCooling - 1.0) * 100.0)
	return "holds %d, %s" % [maxi(intCarries + intExtra, 1), strCools]
