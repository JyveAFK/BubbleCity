class_name CourierKit
extends RefCounted
## What you have to work with: the vehicles and pizza boxes you own, each vehicle's loadouts, and the
## ones picked for this shift. You choose and buy on the StartScreen; CityPlayer asks owns() before a vehicle
## comes, and CityDelivery how much you carry, how fast it cools and how far the orders are. The prices
## and the boxes are in LoadoutSettings. What you buy is kept for good (SavedGame).
##
## A loadout is only a box so far. The box picked at the start of the shift goes with you onto whatever
## you ride.
##
## "All vehicles and boxes" on the options card (GameSettings.bolAllVehicles) lends you everything, and
## changes nothing you own.

var resSettings: LoadoutSettings
## No shifts tonight (a frozen time or machine time), so nothing to earn: every vehicle is there.
var bolNoShifts: bool = false
## The vehicles you own (CityPlayer.Mode), and the boxes (PizzaBox.strId).
var arrVehicles: Array[int] = []
var arrBoxes: Array[String] = []
## By vehicle: the box id in each of its loadouts, and which loadout was picked last.
var dicLoadouts: Dictionary[int, Array] = {}
var dicPicked: Dictionary[int, int] = {}
## The vehicle picked last.
var intVehicle: int = CityPlayer.Mode.BICYCLE
## This shift's box, and whether its orders are only nearby ones.
var resBox: PizzaBox
var bolNearby: bool = false


func _init(resNewSettings: LoadoutSettings, bolHasShifts: bool) -> void:
	resSettings = resNewSettings
	bolNoShifts = not bolHasShifts
	resBox = resSettings.arrBoxes[0]
	for intWhich: int in CityPlayer.ARR_VEHICLES:
		if price(intWhich) == 0:
			arrVehicles.append(intWhich)
		var arrIds: Array[String] = []
		for intI: int in range(resSettings.intLoadouts):
			arrIds.append(resSettings.arrBoxes[0].strId)
		dicLoadouts[intWhich] = arrIds
		dicPicked[intWhich] = 0


# ---------------------------------------------------------------- what is yours

func has_all() -> bool:
	return bolNoShifts or GameSettings.bolAllVehicles


func owns(intWhich: int) -> bool:
	return has_all() or arrVehicles.has(intWhich)


func owns_box(resWhich: PizzaBox) -> bool:
	return has_all() or resWhich.intPrice <= 0 or arrBoxes.has(resWhich.strId)


## Credits for a vehicle; LoadoutSettings.INT_EARNED if it isn't for sale.
func price(intWhich: int) -> int:
	return resSettings.pckPrices[intWhich] if intWhich < resSettings.pckPrices.size() else LoadoutSettings.INT_EARNED


## How to get a vehicle that isn't yours, for the phone.
func how_to_get(intWhich: int) -> String:
	if price(intWhich) == LoadoutSettings.INT_EARNED:
		return "This one has to be earned"
	return "%d credits, at the start of a shift" % price(intWhich)


func buy_vehicle(intWhich: int, nodDelivery: CityDelivery) -> bool:
	if owns(intWhich) or price(intWhich) < 0 or not nodDelivery.spend(price(intWhich)):
		return false
	arrVehicles.append(intWhich)
	return true


func buy_box(resWhich: PizzaBox, nodDelivery: CityDelivery) -> bool:
	if owns_box(resWhich) or not nodDelivery.spend(resWhich.intPrice):
		return false
	arrBoxes.append(resWhich.strId)
	return true


# ---------------------------------------------------------------- the loadouts

## The box in a loadout; the first one if what was fitted isn't yours (the option has been turned off).
func box_in(intWhich: int, intLoadout: int) -> PizzaBox:
	var resFitted: PizzaBox = resSettings.box_by_id(dicLoadouts[intWhich][intLoadout])
	return resFitted if owns_box(resFitted) else resSettings.arrBoxes[0]


func fit(intWhich: int, intLoadout: int, resWhich: PizzaBox) -> void:
	dicLoadouts[intWhich][intLoadout] = resWhich.strId


## The vehicle to offer first: the last one, if it is still yours.
func last_vehicle() -> int:
	return intVehicle if owns(intVehicle) else int(CityPlayer.Mode.BICYCLE)


## The shift begins with this vehicle and the loadout picked for it.
func begin(intWhich: int) -> void:
	intVehicle = intWhich
	resBox = box_in(intWhich, dicPicked[intWhich])
	bolNearby = intWhich == CityPlayer.Mode.BICYCLE


## How far off this shift's orders may be, metres in a straight line.
func reach(fltUsual: float) -> float:
	return minf(resSettings.fltBicycleReach, fltUsual) if bolNearby else fltUsual


# ---------------------------------------------------------------- for the saved game

func to_save() -> Dictionary:
	return {"vehicles": arrVehicles.duplicate(), "boxes": arrBoxes.duplicate(), "loadouts": dicLoadouts.duplicate(true), "picked": dicPicked.duplicate(),
		"vehicle": intVehicle}


## An older save has none of this: then you have what everybody starts with.
func restore(dicSaved: Dictionary) -> void:
	for varWhich: Variant in dicSaved.get("vehicles", []):
		if CityPlayer.ARR_VEHICLES.has(int(varWhich)) and not arrVehicles.has(int(varWhich)):
			arrVehicles.append(int(varWhich))
	for varId: Variant in dicSaved.get("boxes", []):
		if not arrBoxes.has(str(varId)):
			arrBoxes.append(str(varId))
	var dicFitted: Dictionary = dicSaved.get("loadouts", {})
	var dicLast: Dictionary = dicSaved.get("picked", {})
	for intWhich: int in CityPlayer.ARR_VEHICLES:
		var arrIds: Array = dicFitted.get(intWhich, [])
		for intI: int in range(mini(arrIds.size(), resSettings.intLoadouts)):
			dicLoadouts[intWhich][intI] = str(arrIds[intI])
		dicPicked[intWhich] = clampi(int(dicLast.get(intWhich, 0)), 0, resSettings.intLoadouts - 1)
	var intLast: int = int(dicSaved.get("vehicle", intVehicle))
	if CityPlayer.ARR_VEHICLES.has(intLast):
		intVehicle = intLast
