class_name ShiftBases
extends RefCounted
## The pizza places a shift can start and end at, one for each kind of shift: City Pizzas from the first, Desert Pizzas once its far delivery
## is done (Mission.bolOpensDesert). Each is where your orders come from for that shift, and has orders of its own (CityDelivery). Which are
## open to you and the one you picked last are in the saved game. CityHome knows where they stand, StartScreen lets you pick.
##
## To add one: a name, its words here, a door for it in CityHome, and its orders in CityDelivery. SKY has its place but nothing else yet:
## it is not shown (ARR_SHOWN).

enum Base { CITY, DESERT, SKY }

const STR_NAMES: Array[String] = ["City Pizzas", "Desert Pizzas", "Sky Pizzas"]
## On the maps.
const STR_LABELS: Array[String] = ["Home (pizza place)", "Desert pizza parlor", "Sky pizza place"]
## On the start screen: what it is like, and what opens it.
const STR_ABOUT: Array[String] = ["Short trips, all over town", "Long roads, lone homesteads", ""]
const STR_HOW: Array[String] = ["", "Locked: own a car and do the far delivery", ""]
const ARR_SHOWN: Array[int] = [Base.CITY, Base.DESERT]

var arrOpened: Array[int] = [Base.CITY]
var intPicked: int = Base.CITY


func opened(intBase: int) -> bool:
	return arrOpened.has(intBase)


func open(intBase: int) -> void:
	if not arrOpened.has(intBase):
		arrOpened.append(intBase)
		print("[ShiftBases] %s open" % STR_NAMES[intBase])


# ---------------------------------------------------------------- for the saved game

func to_save() -> Dictionary:
	return {"opened": arrOpened.duplicate(), "picked": intPicked}


func restore(dicSaved: Dictionary) -> void:
	for varBase: Variant in dicSaved.get("opened", []):
		if ARR_SHOWN.has(int(varBase)):
			open(int(varBase))
	intPicked = int(dicSaved.get("picked", Base.CITY))
	if not opened(intPicked):
		intPicked = Base.CITY
