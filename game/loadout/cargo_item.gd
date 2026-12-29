class_name CargoItem
extends Resource
## One kind of thing to carry, and how much room it takes. A vehicle's room (VehicleRecipe.carries, LoadoutSettings.room_on) is
## counted in the same units. A pizza is 1.
##
## To add one: a file in game/loadout/items/ called after its id, "wedding_cake.tres" for "wedding_cake". Orders are for pizzas
## unless something sets DeliveryOrder.resItem.

const STR_FOLDER: String = "res://game/loadout/items/"
const STR_PIZZA: String = "pizza"

## The same as the file's name. The saved game keeps it, so don't change it once there are saves.
@export var strId: String = ""
## One of it, and more than one: "pizza", "pizzas".
@export var strName: String = ""
@export var strNames: String = ""
## The room one takes.
@export_range(1, 1000) var intUnits: int = 1
## It loses quality as time goes by, as a pizza does. Crashes spoil it either way.
@export var bolCools: bool = true


## The item with this id, or a pizza if there is none.
static func by_id(strWhich: String) -> CargoItem:
	var strFile: String = STR_FOLDER + strWhich + ".tres"
	var resOut: CargoItem = load(strFile) as CargoItem if strWhich.is_valid_filename() and ResourceLoader.exists(strFile) else null
	return resOut if resOut != null else load(STR_FOLDER + STR_PIZZA + ".tres") as CargoItem


static func pizza() -> CargoItem:
	return by_id(STR_PIZZA)


## All there are, by file name.
static func all() -> Array[CargoItem]:
	var arrOut: Array[CargoItem] = []
	for strFile: String in KitLibrary.files(STR_FOLDER):
		var resEach: CargoItem = load(strFile) as CargoItem
		if resEach != null:
			arrOut.append(resEach)
	return arrOut


## "1 unit", "12 units".
static func units_text(intHowMany: int) -> String:
	return "1 unit" if intHowMany == 1 else "%d units" % intHowMany
