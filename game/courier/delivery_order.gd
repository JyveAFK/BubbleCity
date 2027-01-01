class_name DeliveryOrder
extends RefCounted
## One order, for a pizza unless resItem and intCount say otherwise: where it goes, how far that is, what it pays and how long you have; and once you
## carry it, how long you have had it and how good the pizza still is. CityDelivery keeps them,
## DeliverySettings does the sums.

var objAddress: CityAddresses.Address
## What it is, and how many of them.
var resItem: CargoItem = CargoItem.pizza()
var intCount: int = 1
## Metres by road from where it is picked up.
var fltRoad: float = 0.0
## Credits, without the tip.
var intPay: int = 0
## Seconds to deliver it in, from picking it up.
var fltLimit: float = 0.0
## Seconds since it was picked up; or, not taken yet, since it came in.
var fltTaken: float = 0.0
## The pizza, percent. It cools; anything else that spoils it can take from this too.
var fltQuality: float = 100.0
## From the news (CityNews): the tip is this many times as much; the critic's order (above 0) pays this many times
## intPay as well if it is in time with the pizza at least fltPerfect percent; and what the phone says about it, or "".
var fltTipTimes: float = 1.0
var fltBonusTimes: float = 0.0
var fltPerfect: float = 0.0
var strNote: String = ""


## The room it takes, all of it.
func units() -> int:
	return resItem.intUnits * intCount


## What it is, counted: "pizza", "12 catering trays".
func what() -> String:
	return resItem.count_text(intCount)


## "12 catering trays, 24 units", with what to look out for; "" for a single pizza, which needs no words.
func load_text() -> String:
	if units() <= 1:
		return ""
	var strCare: String = resItem.care_text()
	return "%s, %s%s" % [what().left(1).to_upper() + what().substr(1), CargoItem.units_text(units()), "" if strCare == "" else "\n! %s" % strCare]


## A crash or a touch takes this much off it, percent. False if nobody will want it now.
func harm(fltPercent: float) -> bool:
	fltQuality = maxf(fltQuality - fltPercent * resItem.fltDamage, 0.0)
	return fltQuality >= resItem.fltWhole


## Seconds left; below 0 it is late.
func left() -> float:
	return fltLimit - fltTaken


func is_late() -> bool:
	return left() < 0.0


## "2:10 left" or "0:40 late".
func left_text() -> String:
	return "%s late" % time_text(-left()) if is_late() else "%s left" % time_text(left())


## Seconds as "2:10".
static func time_text(fltSeconds: float) -> String:
	var intSeconds: int = maxi(ceili(fltSeconds), 0)
	@warning_ignore("integer_division")
	return "%d:%02d" % [intSeconds / 60, intSeconds % 60]


# ---------------------------------------------------------------- for the saved game

func to_save() -> Dictionary:
	return {"cell": objAddress.vc2iCell, "block": objAddress.vc2iBlock, "piece": objAddress.intPiece, "lot": objAddress.intLot,
		"address": objAddress.strAddress, "district": objAddress.strDistrict, "x": objAddress.fltX, "z": objAddress.fltZ, "out": objAddress.vc2Out, "people": objAddress.intPeople,
		"road": fltRoad, "pay": intPay, "limit": fltLimit, "taken": fltTaken, "quality": fltQuality,
		"tip_times": fltTipTimes, "bonus": fltBonusTimes, "perfect": fltPerfect, "note": strNote, "item": resItem.strId, "count": intCount}


static func from_save(dicSaved: Dictionary) -> DeliveryOrder:
	var objOut: DeliveryOrder = DeliveryOrder.new()
	objOut.objAddress = CityAddresses.Address.new()
	objOut.objAddress.vc2iCell = dicSaved.get("cell", Vector2i.ZERO)
	objOut.objAddress.vc2iBlock = dicSaved.get("block", Vector2i.ZERO)
	objOut.objAddress.intPiece = int(dicSaved.get("piece", 0))
	objOut.objAddress.intLot = int(dicSaved.get("lot", 0))
	objOut.objAddress.strAddress = str(dicSaved.get("address", ""))
	objOut.objAddress.strDistrict = str(dicSaved.get("district", ""))
	objOut.objAddress.fltX = float(dicSaved.get("x", 0.0))
	objOut.objAddress.fltZ = float(dicSaved.get("z", 0.0))
	objOut.objAddress.vc2Out = dicSaved.get("out", Vector2.RIGHT)
	objOut.objAddress.intPeople = int(dicSaved.get("people", 0))
	objOut.fltRoad = float(dicSaved.get("road", 0.0))
	objOut.intPay = int(dicSaved.get("pay", 0))
	objOut.fltLimit = float(dicSaved.get("limit", 0.0))
	objOut.fltTaken = float(dicSaved.get("taken", 0.0))
	objOut.fltQuality = float(dicSaved.get("quality", 100.0))
	objOut.fltTipTimes = float(dicSaved.get("tip_times", 1.0))
	objOut.fltBonusTimes = float(dicSaved.get("bonus", 0.0))
	objOut.fltPerfect = float(dicSaved.get("perfect", 0.0))
	objOut.strNote = str(dicSaved.get("note", ""))
	objOut.resItem = CargoItem.by_id(str(dicSaved.get("item", CargoItem.STR_PIZZA)))
	objOut.intCount = maxi(int(dicSaved.get("count", 1)), 1)
	return objOut
