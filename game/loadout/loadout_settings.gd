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
## The ones whose looks don't come from the vehicle kit (PlayerModels), but their room does: their recipes in it.
const DIC_ROOM_RECIPES: Dictionary[int, String] = {CityPlayer.Mode.BICYCLE: "bicycle", CityPlayer.Mode.HOVERBIKE: "hoverbike",
	CityPlayer.Mode.JETSKI: "jetski", CityPlayer.Mode.MICROLIGHT: "microlight"}

## Credits for each vehicle, in the order of CityPlayer.Mode (on foot, bicycle, hoverbike, car, jetski,
## microlight, coupe, wedge, big van, 4WD van). 0: yours from the start. -1: not for sale, it has to be earned.
## The rest follow in the same order (PlayerVehicles); after the jet pod come the one a mission lends, the hearse, the hauler, the tanker and the six rare ones.
## -2: what its parts cost together, from the vehicle editor; only for the coupe and those after it, which are made from parts.
@export var pckPrices: PackedInt32Array = PackedInt32Array([0, 0, -1, 600, -1, -1, INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS,
	INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS, INT_PARTS, INT_EARNED, INT_EARNED,
	INT_PARTS, INT_PARTS, INT_EARNED, INT_EARNED, INT_EARNED, INT_EARNED, INT_EARNED, INT_EARNED])
## The units the car has room for (a pizza is 1, CargoItem). The other vehicles' room is "Carries" in the vehicle editor.
@export_range(1, 1000) var intCarCarries: int = 20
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


## Credits for a vehicle (CityPlayer.Mode), its parts added up if that is its price, as it is for yours from the vehicle editor.
## INT_EARNED if it isn't for sale.
func price(intWhich: int) -> int:
	if PlayerVehicles.is_own(intWhich):
		var resOwn: VehicleRecipe = PlayerVehicles.recipe(intWhich)
		return VehicleKit.cost(resOwn) if resOwn.bolForSale else INT_EARNED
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


## The units a vehicle (CityPlayer.Mode) has room for with this box: always one at least.
func room_on(intWhich: int, resBox: PizzaBox) -> int:
	return maxi(roundi(float(carries(intWhich)) * resBox.fltRoom), 1)


## The units it has room for by itself, from its recipe.
func carries(intWhich: int) -> int:
	var resRecipe: VehicleRecipe = CityPlayer.recipe_of(intWhich)
	if resRecipe == null and DIC_ROOM_RECIPES.has(intWhich):
		resRecipe = load(KitLibrary.STR_KIT + DIC_ROOM_RECIPES[intWhich] + ".tres") as VehicleRecipe
	return resRecipe.carries() if resRecipe != null else intCarCarries


## How fast pizzas cool in a vehicle, as times the usual, before its box.
func cools(intWhich: int) -> float:
	var resRecipe: VehicleRecipe = CityPlayer.recipe_of(intWhich)
	return resRecipe.fltCooling if resRecipe != null else 1.0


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
