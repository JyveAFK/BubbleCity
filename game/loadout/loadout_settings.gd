class_name LoadoutSettings
extends Resource
## What you can set up at the start of a shift (StartScreen): the vehicles' prices, the pizza boxes, the upgrades and
## how many loadouts each vehicle has. The values in use are in game/loadout/loadout_settings.tres: open
## it in the inspector to change them. What you own and have fitted is in CourierKit.

const STR_PATH: String = "res://game/loadout/loadout_settings.tres"
## In pckPrices: not for sale.
const INT_EARNED: int = -1
## In pckPrices: what its parts cost together (KitCosts), for the ones made from the vehicle kit.
const INT_PARTS: int = -2

## Credits for each vehicle, in the order of CityPlayer.Mode (on foot, bicycle, hoverbike, car, jetski,
## microlight, coupe, wedge, big van, 4WD van). 0: yours from the start. -1: not for sale, it has to be earned.
## The rest follow in the same order (PlayerVehicles).
## -2: what its parts cost together, from the vehicle editor; only for the coupe and those after it, which are made from parts.
@export var pckPrices: PackedInt32Array = PackedInt32Array([0, 0, -1, 600, -1, -1, INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS,
	INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS])
## How many more orders than its box holds each vehicle has room for, in the same order. Below 0: fewer.
@export var pckRoom: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0, 0, 0, -2, 3, 1, 0, 1, 2, 3, -1, 2, 0, 0, 0, 0, 0, 0, 0])
## How many loadouts each vehicle has.
@export_range(1, 5) var intLoadouts: int = 3
## A shift begun on the bicycle gets orders no further off than this, metres in a straight line. The
## other vehicles go as far as DeliverySettings.fltFar.
@export var fltBicycleReach: float = 700.0
## The first is the one everybody has.
@export var arrBoxes: Array[PizzaBox] = []
## Engine parts and gadgets, for those a faction trusts.
@export var arrUpgrades: Array[VehicleUpgrade] = []


static func load_shared() -> LoadoutSettings:
	var resOut: LoadoutSettings = load(STR_PATH) as LoadoutSettings
	if resOut == null:
		resOut = LoadoutSettings.new()
	if resOut.arrBoxes.is_empty():
		resOut.arrBoxes.append(PizzaBox.new())
	return resOut


## Credits for a vehicle (CityPlayer.Mode), its parts added up if that is its price. INT_EARNED if it isn't for sale.
func price(intWhich: int) -> int:
	var intPrice: int = pckPrices[intWhich] if intWhich < pckPrices.size() else INT_EARNED
	if intPrice != INT_PARTS:
		return intPrice
	if CityPlayer.recipe_of(intWhich) == null:
		push_warning("The %s isn't made from parts, so it needs a price of its own in %s" % [CityPlayer.STR_NAMES[intWhich], STR_PATH])
		return INT_EARNED
	return VehicleKit.cost(CityPlayer.recipe_of(intWhich))


## Whether the shop asks what this vehicle's parts cost, for the vehicle editor.
func sells_by_parts(resRecipe: VehicleRecipe) -> bool:
	for intWhich: int in CityPlayer.ARR_VEHICLES:
		if intWhich < pckPrices.size() and pckPrices[intWhich] == INT_PARTS and CityPlayer.recipe_of(intWhich) != null \
				and CityPlayer.recipe_of(intWhich).resource_path == resRecipe.resource_path:
			return true
	return false


## The most orders there is ever room for: the phone has a row for each.
func most_carry() -> int:
	var intOut: int = 1
	for resBox: PizzaBox in arrBoxes:
		for intWhich: int in range(CityPlayer.STR_NAMES.size()):
			intOut = maxi(intOut, room_on(intWhich, resBox))
	return intOut


## How many orders a vehicle (CityPlayer.Mode) has room for with this box: always one at least.
func room_on(intWhich: int, resBox: PizzaBox) -> int:
	return maxi(resBox.intCarries + extra(intWhich), 1)


func extra(intWhich: int) -> int:
	return pckRoom[intWhich] if intWhich < pckRoom.size() else 0


## The box with this id, or the first.
func box_by_id(strId: String) -> PizzaBox:
	for resBox: PizzaBox in arrBoxes:
		if resBox.strId == strId:
			return resBox
	return arrBoxes[0]


## The upgrade with this id, or null.
func upgrade_by_id(strId: String) -> VehicleUpgrade:
	for resUpgrade: VehicleUpgrade in arrUpgrades:
		if resUpgrade.strId == strId:
			return resUpgrade
	return null
