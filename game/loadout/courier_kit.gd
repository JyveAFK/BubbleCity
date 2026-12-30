class_name CourierKit
extends RefCounted
## What you have to work with: the vehicles and pizza boxes you own, each vehicle's loadouts, and the
## ones picked for this shift. Yours from the vehicle editor that are for sale are among them (PlayerVehicles.load_own). You choose and buy on the StartScreen; CityPlayer asks owns() before a vehicle
## comes, and CityDelivery how much you carry, how fast it cools and how far the orders are. The prices
## and the boxes are in LoadoutSettings. What you buy is kept for good (SavedGame).
##
## A loadout is a box, an engine part and a gadget (VehicleUpgrade). The engine part and the gadget work on the vehicle they
## are fitted to, in the loadout picked for it. The box picked at the start of the shift goes with you onto whatever
## you ride, but how much room there is depends on that: a van has more than a bicycle, and the big box adds a quarter (room_on).
##
## The upgrades are for sale once their faction has trusted you, and stay so whatever it thinks of you later (arrOpened).
## What you wear is in objTrinkets.
##
## "All vehicles, boxes and trinkets" on the options card (GameSettings.bolAllVehicles) lends you everything, and
## changes nothing you own.

var resSettings: LoadoutSettings
## What each vehicle costs, by CityPlayer.Mode: added up once, as the parts' costs don't change while you play.
var dicPrices: Dictionary[int, int] = {}
## No shifts tonight (a frozen time or machine time), so nothing to earn: every vehicle is there.
var bolNoShifts: bool = false
## The vehicles you own (CityPlayer.Mode), and the boxes (PizzaBox.strId).
var arrVehicles: Array[int] = []
## The files of yours from the vehicle editor that you bought and that aren't there now: kept, in case they come back.
var arrMissing: Array[String] = []
## Lent to you for a mission (MissionRunner), and how to earn the ones that aren't for sale, by CityPlayer.Mode.
var arrLent: Array[int] = []
var dicHow: Dictionary[int, String] = {}
## Whose colours a vehicle from a mission is in (CityFactions.Faction).
var dicLiveries: Dictionary[int, int] = {}
## Whose a vehicle from a mission was, whatever colours you put it in since.
var dicGivers: Dictionary[int, int] = {}
## How often you have done a mission without getting the vehicle it had a chance of, by Mission.strId. The next time is likelier.
var dicMisses: Dictionary[String, int] = {}
var arrBoxes: Array[String] = []
## The upgrades you own (VehicleUpgrade.strId), and the factions that have trusted you (CityFactions.Faction).
var arrUpgrades: Array[String] = []
var arrOpened: Array[int] = []
var objTrinkets: CourierTrinkets
## By vehicle: the box id in each of its loadouts, and which loadout was picked last.
var dicLoadouts: Dictionary[int, Array] = {}
var dicPicked: Dictionary[int, int] = {}
## The same for the engine part and the gadget in each loadout ("" for none), by VehicleUpgrade.Place.
var arrFitted: Array[Dictionary] = [{}, {}]
## The vehicle picked last.
var intVehicle: int = CityPlayer.Mode.BICYCLE
## By vehicle, the ones in CityPlayer.DIC_STRIPED: the stripes on it (CarStripes.Kind). Only for looks.
var dicStripes: Dictionary[int, int] = {}
## The vehicle you were on last, whose room counts.
var intRiding: int = CityPlayer.Mode.BICYCLE
## The units that what you carry takes (CityDelivery.units).
var cbUnits: Callable = Callable()
## This shift's box, and whether its orders are only nearby ones.
var resBox: PizzaBox
var bolNearby: bool = false


func _init(resNewSettings: LoadoutSettings, resTrinkets: TrinketSettings, bolHasShifts: bool) -> void:
	resSettings = resNewSettings
	bolNoShifts = not bolHasShifts
	objTrinkets = CourierTrinkets.new(resTrinkets)
	objTrinkets.cbHasAll = has_all
	resBox = resSettings.arrBoxes[0]
	for intWhich: int in CityPlayer.vehicles():
		dicPrices[intWhich] = resSettings.price(intWhich)
		if price(intWhich) == 0:
			arrVehicles.append(intWhich)
		var arrIds: Array[String] = []
		for intI: int in range(resSettings.intLoadouts):
			arrIds.append(resSettings.arrBoxes[0].strId)
		dicLoadouts[intWhich] = arrIds
		for dicPlace: Dictionary in arrFitted:
			var arrNone: Array[String] = []
			arrNone.resize(resSettings.intLoadouts)
			dicPlace[intWhich] = arrNone
		dicPicked[intWhich] = 0
	for intWhich: int in CityPlayer.DIC_STRIPED:
		dicStripes[intWhich] = CarStripes.Kind.CLASSIC


# ---------------------------------------------------------------- what is yours

func has_all() -> bool:
	return bolNoShifts or GameSettings.bolAllVehicles


func owns(intWhich: int) -> bool:
	return (has_all() and intWhich != CityPlayer.Mode.LENT) or arrVehicles.has(intWhich) or arrLent.has(intWhich)


func owns_box(resWhich: PizzaBox) -> bool:
	return has_all() or resWhich.intPrice <= 0 or arrBoxes.has(resWhich.strId)


## Credits for a vehicle; LoadoutSettings.INT_EARNED if it isn't for sale.
func price(intWhich: int) -> int:
	return dicPrices.get(intWhich, LoadoutSettings.INT_EARNED)


## How to get a vehicle that isn't yours, for the phone.
func how_to_get(intWhich: int) -> String:
	if price(intWhich) == LoadoutSettings.INT_EARNED:
		return dicHow.get(intWhich, "This one has to be earned")
	return "%d credits, at the start of a shift%s" % [price(intWhich), ". Or: %s" % dicHow[intWhich] if dicHow.has(intWhich) else ""]


## Whether a mission can still bring you this vehicle: it isn't yours, or you bought it and it isn't in anybody's colours yet.
func can_earn(intWhich: int) -> bool:
	return not owns(intWhich) or (not has_all() and arrVehicles.has(intWhich) and price(intWhich) > 0 and livery(intWhich) < 0)


## A vehicle from a mission wears the colours of whoever it is from (CityFactions.Faction), or the stripes if it takes those.
func paint(intWhich: int, intFaction: int) -> void:
	dicLiveries[intWhich] = intFaction
	if dicStripes.has(intWhich):
		dicStripes[intWhich] = CarStripes.of_faction(intFaction)


## A mission gives you this vehicle for good, in the colours of whoever it is from; below 0 in its own.
func earn(intWhich: int, intFaction: int) -> void:
	arrLent.erase(intWhich)
	if not arrVehicles.has(intWhich):
		arrVehicles.append(intWhich)
	if intFaction >= 0:
		dicGivers[intWhich] = intFaction
		paint(intWhich, intFaction)


## Whose this vehicle was before it was yours, or -1. An older save only knows its colours, which were still theirs.
func giver(intWhich: int) -> int:
	return dicGivers.get(intWhich, livery(intWhich)) if arrVehicles.has(intWhich) else -1


## Whose colours a vehicle from a mission can be painted in: none until both whoever gave it and their rival have trusted you, then those
## of everybody who has. Those with stripes to pick (CityPlayer.DIC_STRIPED) need none of this.
func paints(intWhich: int) -> Array[int]:
	var arrOut: Array[int] = []
	var intFrom: int = giver(intWhich)
	if intFrom < 0 or dicStripes.has(intWhich) or not arrOpened.has(intFrom) or not arrOpened.has(CityFactions.ARR_RIVALS[intFrom]):
		return arrOut
	for intFaction: int in range(CityFactions.STR_NAMES.size()):
		if arrOpened.has(intFaction):
			arrOut.append(intFaction)
	return arrOut


## Puts it in the next of those colours.
func paint_next(intWhich: int) -> void:
	var arrCan: Array[int] = paints(intWhich)
	if not arrCan.is_empty():
		paint(intWhich, arrCan[(arrCan.find(livery(intWhich)) + 1) % arrCan.size()])


## A vehicle that went back is in nobody's colours: if you buy one after all it is a plain one, and a mission can still paint it.
func unpaint(intWhich: int) -> void:
	dicLiveries.erase(intWhich)
	if dicStripes.has(intWhich):
		dicStripes[intWhich] = CarStripes.Kind.CLASSIC


func buy_vehicle(intWhich: int, nodDelivery: CityDelivery) -> bool:
	if owns(intWhich) or price(intWhich) < 0 or not nodDelivery.spend(price(intWhich)):
		return false
	arrVehicles.append(intWhich)
	return true


func buy_box(resWhich: PizzaBox, nodDelivery: CityDelivery) -> bool:
	if owns_box(resWhich) or not is_open(resWhich.intPeople) or not nodDelivery.spend(resWhich.intPrice):
		return false
	arrBoxes.append(resWhich.strId)
	return true


func owns_upgrade(resWhich: VehicleUpgrade) -> bool:
	return has_all() or arrUpgrades.has(resWhich.strId)


## Whether the things of one of a people (CityPeople.Kind) are for sale to you; -1 for nobody's.
func is_open(intPeople: int) -> bool:
	return has_all() or intPeople < 0 or arrOpened.has(CityFactions.of_people(intPeople))


func buy_upgrade(resWhich: VehicleUpgrade, nodDelivery: CityDelivery) -> bool:
	if owns_upgrade(resWhich) or not is_open(resWhich.intPeople) or not nodDelivery.spend(resWhich.intPrice):
		return false
	arrUpgrades.append(resWhich.strId)
	return true


## Opens the upgrades of every faction that trusts you now. Returns those that are new.
func open_trusted(objFactions: CityFactions) -> Array[int]:
	var arrNew: Array[int] = []
	for intFaction: int in range(objFactions.arrStanding.size()):
		if objFactions.arrStanding[intFaction] >= objFactions.resSettings.intTrusted and not arrOpened.has(intFaction):
			arrOpened.append(intFaction)
			arrNew.append(intFaction)
	return arrNew


# ---------------------------------------------------------------- the loadouts

## The box in a loadout; the first one if what was fitted isn't yours (the option has been turned off).
func box_in(intWhich: int, intLoadout: int) -> PizzaBox:
	var resFitted: PizzaBox = resSettings.box_by_id(dicLoadouts[intWhich][intLoadout])
	return resFitted if owns_box(resFitted) else resSettings.arrBoxes[0]


func fit(intWhich: int, intLoadout: int, resWhich: PizzaBox) -> void:
	dicLoadouts[intWhich][intLoadout] = resWhich.strId


## The engine part or gadget (VehicleUpgrade.Place) in a loadout, or null.
func upgrade_in(intWhich: int, intLoadout: int, intPlace: int) -> VehicleUpgrade:
	if not arrFitted[intPlace].has(intWhich):
		return null
	var resFitted: VehicleUpgrade = resSettings.upgrade_by_id(arrFitted[intPlace][intWhich][intLoadout])
	return resFitted if resFitted != null and owns_upgrade(resFitted) and resFitted.fits(intWhich) else null


## resWhich null: takes out what is in that place.
func fit_upgrade(intWhich: int, intLoadout: int, intPlace: int, resWhich: VehicleUpgrade) -> void:
	arrFitted[intPlace][intWhich][intLoadout] = resWhich.strId if resWhich != null else ""


## What a vehicle has in the loadout picked for it, or null.
func engine_on(intWhich: int) -> VehicleUpgrade:
	return upgrade_in(intWhich, dicPicked.get(intWhich, 0), VehicleUpgrade.Place.ENGINE)


func gadget_on(intWhich: int) -> VehicleUpgrade:
	return upgrade_in(intWhich, dicPicked.get(intWhich, 0), VehicleUpgrade.Place.GADGET)


## The gadget at hand: the one of the vehicle you ride, or on foot of the last.
func gadget() -> VehicleUpgrade:
	return gadget_on(intRiding)


func sees_orders() -> bool:
	return gadget() != null and gadget().bolSeesOrders


## What share of the usual time a checkpoint holds you: 0 with a pass.
func check_times() -> float:
	return 0.0 if gadget() != null and gadget().bolPolicePass else objTrinkets.check_times()


## Whose colours a vehicle is in, or -1 for its own.
func livery(intWhich: int) -> int:
	return dicLiveries.get(intWhich, -1) if arrVehicles.has(intWhich) or arrLent.has(intWhich) else -1


## The vehicle to offer first: the last one, if it is still yours.
func last_vehicle() -> int:
	return intVehicle if owns(intVehicle) else int(CityPlayer.Mode.BICYCLE)


func stripes(intWhich: int) -> int:
	return dicStripes.get(intWhich, CarStripes.Kind.NONE)


## You get on a vehicle. On foot the last one still counts: that is where the pizzas go.
func ride(intWhich: int) -> void:
	if intWhich != CityPlayer.Mode.FOOT:
		intRiding = intWhich


## The units you have room for now (CargoItem).
func room() -> int:
	return room_on(intRiding)


func room_on(intWhich: int) -> int:
	return resSettings.room_on(intWhich, resBox)


## How fast what you carry cools now, as times the usual: the box, and what you ride.
func cooling() -> float:
	return resBox.fltCooling * resSettings.cools(intRiding)


## You carry more than fits on this vehicle. Not if it has no less room than the last one: what you carry already
## stays with you.
func is_too_full(intWhich: int) -> bool:
	return cbUnits.is_valid() and room_on(intWhich) < room() and int(cbUnits.call()) > room_on(intWhich)


## The shift begins with this vehicle and the loadout picked for it.
func begin(intWhich: int) -> void:
	intVehicle = intWhich
	intRiding = intWhich
	resBox = box_in(intWhich, dicPicked[intWhich])
	bolNearby = intWhich == CityPlayer.Mode.BICYCLE


## How far off this shift's orders may be, metres in a straight line.
func reach(fltUsual: float) -> float:
	return minf(resSettings.fltBicycleReach, fltUsual) if bolNearby else fltUsual


# ---------------------------------------------------------------- for the saved game

func to_save() -> Dictionary:
	return {"vehicles": arrVehicles.duplicate(), "boxes": arrBoxes.duplicate(), "loadouts": dicLoadouts.duplicate(true), "picked": dicPicked.duplicate(),
		"vehicle": intVehicle, "stripes": dicStripes.duplicate(), "upgrades": arrUpgrades.duplicate(), "opened": arrOpened.duplicate(),
		"engines": arrFitted[VehicleUpgrade.Place.ENGINE].duplicate(true), "gadgets": arrFitted[VehicleUpgrade.Place.GADGET].duplicate(true),
		"trinkets": objTrinkets.to_save(), "liveries": dicLiveries.duplicate(),
		"givers": dicGivers.duplicate(), "misses": dicMisses.duplicate(), "own": PlayerVehicles.own_files(), "missing": arrMissing.duplicate()}


## The files of yours from the vehicle editor that were bought in a saved game, for PlayerVehicles.load_own().
static func bought_files(dicSaved: Dictionary) -> PackedStringArray:
	var pckOut: PackedStringArray = PackedStringArray(dicSaved.get("missing", []))
	var dicFiles: Dictionary = dicSaved.get("own", {})
	for varWhich: Variant in dicSaved.get("vehicles", []):
		if dicFiles.has(varWhich):
			pckOut.append(str(dicFiles[varWhich]))
	return pckOut


## The name of the vehicle picked last in a saved game, or "".
static func last_name(dicSaved: Dictionary) -> String:
	return _saved_name(int(dicSaved.get("vehicle", CityPlayer.Mode.LENT)), dicSaved)


## The names of the vehicles that are yours in a saved game.
static func vehicle_names(dicSaved: Dictionary) -> PackedStringArray:
	var pckOut: PackedStringArray = PackedStringArray()
	for varWhich: Variant in dicSaved.get("vehicles", []):
		var strVehicle: String = _saved_name(int(varWhich), dicSaved)
		if strVehicle != "":
			pckOut.append(strVehicle)
	return pckOut


## A vehicle's name by its number in a saved game, or "" if it is gone or only lent.
static func _saved_name(intWhich: int, dicSaved: Dictionary) -> String:
	var dicFiles: Dictionary = dicSaved.get("own", {})
	if dicFiles.has(intWhich):
		var strFile: String = str(dicFiles[intWhich])
		var resRecipe: VehicleRecipe = load(strFile) as VehicleRecipe if ResourceLoader.exists(strFile) else null
		return resRecipe.strName if resRecipe != null else ""
	return CityPlayer.STR_NAMES[intWhich] if CityPlayer.ARR_VEHICLES.has(intWhich) and intWhich != CityPlayer.Mode.LENT else ""


## The same with the numbers yours from the vehicle editor have now, as those change when you make more or the game gets more.
static func _renumbered(dicSaved: Dictionary) -> Dictionary:
	var dicFiles: Dictionary = dicSaved.get("own", {})
	if dicFiles.is_empty():
		return dicSaved
	var dicOut: Dictionary = dicSaved.duplicate(true)
	var arrBought: Array[int] = []
	for varWhich: Variant in dicSaved.get("vehicles", []):
		arrBought.append(_number_now(int(varWhich), dicFiles))
	dicOut["vehicles"] = arrBought
	if dicSaved.has("vehicle"):
		dicOut["vehicle"] = _number_now(int(dicSaved["vehicle"]), dicFiles)
	for strKey: String in ["loadouts", "picked", "stripes", "engines", "gadgets", "liveries", "givers"]:
		var dicWas: Dictionary = dicSaved.get(strKey, {})
		var dicNow: Dictionary = {}
		for varWhich: Variant in dicWas:
			if _number_now(int(varWhich), dicFiles) >= 0:
				dicNow[_number_now(int(varWhich), dicFiles)] = dicWas[varWhich]
		dicOut[strKey] = dicNow
	return dicOut


## -1 if it is gone.
static func _number_now(intWas: int, dicFiles: Dictionary) -> int:
	return PlayerVehicles.own_by_file(str(dicFiles[intWas])) if dicFiles.has(intWas) else intWas


## An older save has none of this: then you have what everybody starts with.
func restore(dicFrom: Dictionary) -> void:
	var dicSaved: Dictionary = _renumbered(dicFrom)
	for strFile: String in bought_files(dicFrom):
		var intOwn: int = PlayerVehicles.own_by_file(strFile)
		if intOwn < 0:
			arrMissing.append(strFile)
		elif not arrVehicles.has(intOwn):
			arrVehicles.append(intOwn)
	for varWhich: Variant in dicSaved.get("vehicles", []):
		if CityPlayer.vehicles().has(int(varWhich)) and not arrVehicles.has(int(varWhich)):
			arrVehicles.append(int(varWhich))
	for varId: Variant in dicSaved.get("boxes", []):
		if not arrBoxes.has(str(varId)):
			arrBoxes.append(str(varId))
	for varId: Variant in dicSaved.get("upgrades", []):
		if not arrUpgrades.has(str(varId)):
			arrUpgrades.append(str(varId))
	for varFaction: Variant in dicSaved.get("opened", []):
		if not arrOpened.has(int(varFaction)):
			arrOpened.append(int(varFaction))
	for intPlace: int in range(arrFitted.size()):
		var dicPlace: Dictionary = dicSaved.get(["engines", "gadgets"][intPlace], {})
		for intWhich: int in arrFitted[intPlace]:
			var arrSaved: Array = dicPlace.get(intWhich, [])
			for intI: int in range(mini(arrSaved.size(), resSettings.intLoadouts)):
				arrFitted[intPlace][intWhich][intI] = str(arrSaved[intI])
	var dicPlaces: Dictionary = dicSaved.get("liveries", {})
	for varWhich: Variant in dicPlaces:
		dicLiveries[int(varWhich)] = clampi(int(dicPlaces[varWhich]), 0, CityFactions.STR_NAMES.size() - 1)
	var dicGave: Dictionary = dicSaved.get("givers", {})
	for varWhich: Variant in dicGave:
		dicGivers[int(varWhich)] = clampi(int(dicGave[varWhich]), 0, CityFactions.STR_NAMES.size() - 1)
	var dicTimes: Dictionary = dicSaved.get("misses", {})
	for varId: Variant in dicTimes:
		dicMisses[str(varId)] = int(dicTimes[varId])
	objTrinkets.restore(dicSaved.get("trinkets", {}))
	var dicFitted: Dictionary = dicSaved.get("loadouts", {})
	var dicLast: Dictionary = dicSaved.get("picked", {})
	for intWhich: int in CityPlayer.vehicles():
		var arrIds: Array = dicFitted.get(intWhich, [])
		for intI: int in range(mini(arrIds.size(), resSettings.intLoadouts)):
			dicLoadouts[intWhich][intI] = str(arrIds[intI])
		dicPicked[intWhich] = clampi(int(dicLast.get(intWhich, 0)), 0, resSettings.intLoadouts - 1)
	var intLast: int = int(dicSaved.get("vehicle", intVehicle))
	if CityPlayer.vehicles().has(intLast):
		intVehicle = intLast
		intRiding = intLast
	var dicPainted: Dictionary = dicSaved.get("stripes", {})
	for intWhich: int in dicStripes:
		dicStripes[intWhich] = clampi(int(dicPainted.get(intWhich, dicStripes[intWhich])), 0, CarStripes.STR_NAMES.size() - 1)
	# Saved while it was only lent.
	for intWhich: int in dicLiveries.keys():
		if not arrVehicles.has(intWhich):
			unpaint(intWhich)
