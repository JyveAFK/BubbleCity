class_name DeliverySettings
extends Resource
## The delivery game's numbers: how far the orders are, how long you have, how fast a pizza cools and
## what it pays. The values in use are in game/courier/delivery_settings.tres: open it in the inspector
## to change them. The sums are here too, so they are all in one place.

const STR_PATH: String = "res://game/courier/delivery_settings.tres"

@export_group("Orders")
## How many orders wait at the pizza place to choose from: as many as you have room for (CourierKit.room), but at least
## the first number and at most the second. Others come in as you take them.
@export_range(1, 6) var intOffers: int = 4
@export_range(1, 20) var intMostOffers: int = 8
## How far from the pizza place an address may be, metres in a straight line.
@export var fltNear: float = 250.0
@export var fltFar: float = 1500.0
## An order nobody took is swapped for another after this many minutes, while you are out.
@export var fltStaleMinutes: float = 4.0

@export_group("Desert")
## From the desert pizza parlor (ShiftBases): how far off a homestead may be, and a truck stop along the highway, metres in a straight line.
## By bicycle there are only the homesteads.
@export var fltDesertNear: float = 1900.0
@export var fltDesertFar: float = 9000.0
## This share of the orders out there is for a truck stop, if there is one in reach.
@export_range(0.0, 1.0, 0.05) var fltDesertTruckStops: float = 0.35
## With no track to a homestead the way there counts as this much longer than the straight line.
@export var fltDesertRoad: float = 1.3
## Down the highway you have time for the way at this speed, metres a second, and get this much for every 100 metres.
@export var fltDesertSpeed: float = 13.0
@export var fltDesertPayPer100: float = 1.2

@export_group("Larger goods")
## This share of new orders is for something larger than a pizza, or for many at once: the files in game/loadout/items/ say what, how
## many and what each is worth. One your vehicle has no room for is a pizza after all, so a bicycle gets few and a van the lot.
@export_range(0.0, 1.0, 0.05) var fltGoods: float = 0.4

@export_group("Time")
## You have this many seconds, and more for the way there at this speed (metres a second by road).
@export var fltTimeBase: float = 90.0
@export var fltTimeSpeed: float = 6.0
## You are warned with this many seconds left.
@export var fltWarning: float = 60.0

@export_group("Pizza")
## What the pizza loses as it cools, percent a minute, and how low cooling can take it.
@export_range(0.0, 50.0, 0.5) var fltCooling: float = 8.0
@export_range(0.0, 100.0, 1.0) var fltColdest: float = 10.0

@export_group("Pay")
## Credits for any delivery, and more for every 100 metres by road.
@export var fltPayBase: float = 10.0
@export var fltPayPer100: float = 1.5
## In time you get a tip too: this share of the pay for a pizza at 100%, less as it cools.
@export_range(0.0, 2.0, 0.05) var fltTip: float = 0.5
## Late you get this share of the pay at first and no tip, falling to the second share once you have
## taken twice the time you had. It never falls further.
@export_range(0.0, 1.0, 0.05) var fltLatePay: float = 0.7
@export_range(0.0, 1.0, 0.05) var fltLatestPay: float = 0.3


static func load_shared() -> DeliverySettings:
	var resOut: DeliverySettings = load(STR_PATH) as DeliverySettings
	return resOut if resOut != null else DeliverySettings.new()


## Seconds to deliver something this far by road.
func time_for(fltRoad: float) -> float:
	return fltTimeBase + fltRoad / maxf(fltTimeSpeed, 0.1)


func pay_for(fltRoad: float) -> int:
	return roundi(fltPayBase + fltRoad * 0.01 * fltPayPer100)


## The same in the desert, to a homestead or (bolFar) to a truck stop down the highway.
func time_for_desert(fltRoad: float, bolFar: bool) -> float:
	return fltTimeBase + fltRoad / maxf(fltDesertSpeed, 0.1) if bolFar else time_for(fltRoad)


func pay_for_desert(fltRoad: float, bolFar: bool) -> int:
	return roundi(fltPayBase + fltRoad * 0.01 * fltDesertPayPer100) if bolFar else pay_for(fltRoad)


## Makes an order one for some of these goods, or leaves it a pizza: rolls from 0 to 1, and the room of your vehicle.
func fill(objOrder: DeliveryOrder, arrGoods: Array[CargoItem], intRoom: int, fltRoll: float, fltCountRoll: float) -> void:
	var fltPick: float = fltRoll / maxf(fltGoods, 0.001)
	if fltPick >= 1.0:
		return
	fltPick *= arrGoods.reduce(func(fltSum: float, resEach: CargoItem) -> float: return fltSum + resEach.fltOften, 0.0)
	for resEach: CargoItem in arrGoods:
		fltPick -= resEach.fltOften
		if fltPick < 0.0:
			if resEach.fits(intRoom):
				objOrder.resItem = resEach
				objOrder.intCount = resEach.count_for(intRoom, fltCountRoll)
				objOrder.intPay += resEach.intWorth * objOrder.intCount
				objOrder.fltLimit *= resEach.fltTime
			return


## What an order pays if it is handed over now: the pay, and the tip with the critic's bonus in it (0 when it is late).
func pay_now(objOrder: DeliveryOrder) -> Vector2i:
	if not objOrder.is_late():
		var fltMore: float = fltTip * objOrder.fltTipTimes * objOrder.fltQuality * 0.01
		if objOrder.fltBonusTimes > 0.0 and objOrder.fltQuality >= objOrder.fltPerfect:
			fltMore += objOrder.fltBonusTimes
		return Vector2i(objOrder.intPay, roundi(float(objOrder.intPay) * fltMore))
	var fltLate: float = clampf(-objOrder.left() / maxf(objOrder.fltLimit, 1.0), 0.0, 1.0)
	return Vector2i(maxi(roundi(float(objOrder.intPay) * lerpf(fltLatePay, fltLatestPay, fltLate)), 1), 0)


## Lets an order you carry get older by fltDelta seconds, and its pizza colder: fltShare of the usual, in
## a box that keeps it warm (PizzaBox.fltCooling).
func age(objOrder: DeliveryOrder, fltDelta: float, fltShare: float = 1.0) -> void:
	objOrder.fltTaken += fltDelta
	if objOrder.resItem.bolCools and objOrder.fltQuality > fltColdest:
		objOrder.fltQuality = maxf(objOrder.fltQuality - fltCooling * fltShare * fltDelta / 60.0, fltColdest)
