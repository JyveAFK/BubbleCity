class_name CargoItem
extends Resource
## One kind of thing to carry, and how much room it takes. A vehicle's room (VehicleRecipe.carries, LoadoutSettings.room_on) is
## counted in the same units. A pizza is 1.
##
## To add one: a file in game/loadout/items/ called after its id, "wedding_cake.tres" for "wedding_cake". With fltOften above 0 it is
## ordered at the pizza place by itself, once your vehicle has room for it. The mission editor has all of them to pick from.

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
## What a crash takes off it, as times what it takes off a pizza. Above 1 even a light touch does, as with Mission.fltCargoDamage.
@export_range(0.0, 50.0, 0.1) var fltDamage: float = 1.0
## Less whole than this, percent, nobody wants it any more, and the order is lost. 0: they take it as it is.
@export_range(0.0, 100.0, 1.0) var fltWhole: float = 0.0

@export_group("Orders")
## How often it is what an order is for, against the other goods (DeliverySettings.fltGoods is for all of them). 0: never.
@export_range(0.0, 10.0, 0.1) var fltOften: float = 0.0
## How many there are in one order, at least and at most, and never more than your vehicle has room for.
@export_range(1, 1000) var intLeast: int = 1
@export_range(1, 1000) var intMost: int = 1
## Credits for each, on top of what the way there pays.
@export_range(0, 1000) var intWorth: int = 0
## The time to deliver it in, as times the usual.
@export_range(0.5, 5.0, 0.1) var fltTime: float = 1.0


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


## Those that are ordered by themselves.
static func goods() -> Array[CargoItem]:
	return all().filter(func(resEach: CargoItem) -> bool: return resEach.fltOften > 0.0)


## Whether the smallest order of it goes into this much room.
func fits(intRoom: int) -> bool:
	return intLeast * intUnits <= intRoom


## So many of it for one order, for a vehicle with room for this many units: fltRoll from 0 to 1.
func count_for(intRoom: int, fltRoll: float) -> int:
	@warning_ignore("integer_division")
	var intFits: int = clampi(intRoom / intUnits, intLeast, maxi(intMost, intLeast))
	return clampi(intLeast + floori(fltRoll * float(intFits - intLeast + 1)), intLeast, intFits)


## "wedding cake", "12 catering trays".
func count_text(intHowMany: int) -> String:
	return strName if intHowMany == 1 else "%d %s" % [intHowMany, strNames]


## What to look out for, in a few words, or "".
func care_text() -> String:
	return "Fragile: no good under %.0f%%" % fltWhole if fltDamage > 1.0 and fltWhole > 0.0 else "Fragile" if fltDamage > 1.0 else ""


## "1 unit", "12 units".
static func units_text(intHowMany: int) -> String:
	return "1 unit" if intHowMany == 1 else "%d units" % intHowMany
