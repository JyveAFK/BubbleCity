class_name LoadoutSettings
extends Resource
## What you can set up at the start of a shift (StartScreen): the vehicles' prices, the pizza boxes and
## how many loadouts each vehicle has. The values in use are in game/loadout/loadout_settings.tres: open
## it in the inspector to change them. What you own and have fitted is in CourierKit.

const STR_PATH: String = "res://game/loadout/loadout_settings.tres"
## In pckPrices: not for sale.
const INT_EARNED: int = -1

## Credits for each vehicle, in the order of CityPlayer.Mode (on foot, bicycle, hoverbike, car, jetski,
## microlight). 0: yours from the start. -1: not for sale, it has to be earned.
@export var pckPrices: PackedInt32Array = PackedInt32Array([0, 0, -1, 600, -1, -1])
## How many loadouts each vehicle has.
@export_range(1, 5) var intLoadouts: int = 3
## A shift begun on the bicycle gets orders no further off than this, metres in a straight line. The
## other vehicles go as far as DeliverySettings.fltFar.
@export var fltBicycleReach: float = 700.0
## The first is the one everybody has.
@export var arrBoxes: Array[PizzaBox] = []


static func load_shared() -> LoadoutSettings:
	var resOut: LoadoutSettings = load(STR_PATH) as LoadoutSettings
	if resOut == null:
		resOut = LoadoutSettings.new()
	if resOut.arrBoxes.is_empty():
		resOut.arrBoxes.append(PizzaBox.new())
	return resOut


## The most orders any box holds: the phone has a row for each.
func most_carry() -> int:
	var intOut: int = 1
	for resBox: PizzaBox in arrBoxes:
		intOut = maxi(intOut, resBox.intCarries)
	return intOut


## The box with this id, or the first.
func box_by_id(strId: String) -> PizzaBox:
	for resBox: PizzaBox in arrBoxes:
		if resBox.strId == strId:
			return resBox
	return arrBoxes[0]
