class_name CityDelivery
extends Node
## The deliveries. A few orders wait at your pizza place (CityHome); you take as many of them there as your
## vehicle and its box have room for, in units (CourierKit, CargoItem), with the phone (PhoneOrdersApp), each with its own time to be there and a pizza that cools. Stop
## at the door and it is delivered: in time for the full pay and a tip, late for less. It adds up your
## credits, which the break saves (SavedGame).
##
## The orders you carry are numbered on the maps (doors()). The first you take is set as your waypoint,
## then the one with the least time left, then home for more. All the numbers are in
## DeliverySettings.
##
## What you wear (CourierTrinkets) changes the pay, the tips, how many wait and how much they like you: pay_now().
##
## The news (CityNews) can bring more orders, better tips and the food critic's order.
##
## Some orders are for larger goods or many at once (DeliverySettings.fill), if the vehicle you ride has room for them. What is fragile
## (CargoItem.fltDamage) can be lost on the way: spoil() and touch().
##
## From the desert pizza parlor (ShiftBases) the orders are for homesteads round it and truck stops down the highway (CityDesert): _desert_order().
##
## With World.bolDebugTools on, G hands you an order near you, wherever you are.

## One handed over: the order, its pay and tip, and what it did to your standing, in words. DeliveryFuss shows it.
signal delivered(objOrder: DeliveryOrder, vc2iPay: Vector2i, strStanding: String)

## This close to the door you can hand it over, metres (along the ground, and up or down): from the
## road beside the pavement will do. In a vehicle you have to stop, or nearly, metres a second.
const FLT_ARRIVE: float = 9.0
const FLT_ARRIVE_UP: float = 6.0
const FLT_STOPPED: float = 4.0
## Seconds before looking for more orders, and where there were none (out in the country).
const FLT_NEXT: float = 1.0
const FLT_NONE: float = 15.0
## This many random spots are tried for each order.
const INT_TRIES: int = 24

var resSettings: DeliverySettings
var objLayout: CityLayout
var nodOrigin: CityOrigin
var nodCamera: Node3D
var nodStreamer: CityStreamer
var nodPlayer: CityPlayer
var nodWaypoint: CityWaypoint
var nodHome: CityHome
## While it waits at the end of a shift there are no new orders.
var nodClock: NightClock
## The news, or null.
var nodNews: CityNews = null

## The orders you carry, by number (the first is 1 on the maps); null where one has been delivered. It grows as you take more.
var arrOrders: Array[DeliveryOrder] = []
## The orders waiting at the pizza place.
var arrOffers: Array[DeliveryOrder] = []
var intCredits: int = 0
## The room that what you carry for a job takes (MissionRunner), next to the orders.
var intJobUnits: int = 0
## This shift's box, and how far off its orders are.
var objKit: CourierKit
## How you stand with the peoples you deliver to.
var objFactions: CityFactions
## This shift's: credits, deliveries, and how many of those were late.
var intShiftCredits: int = 0
var intShiftDone: int = 0
var intShiftLate: int = 0

var fltWait: float = FLT_NEXT
var bolWasAtCounter: bool = false
## You have been shown the way to your first orders.
var bolGuided: bool = false
var intTask: int = -1
## The worker is finding the order G asked for, not ones for the pizza place.
var bolGo: bool = false
## The event of the food critic whose order the worker is finding, or null.
var objCritic: NewsEvent = null
## The room of the vehicle that the orders waiting were made for.
var intMadeFor: int = 0
## And the pizza place they are at (ShiftBases.Base).
var intMadeAt: int = ShiftBases.Base.CITY
## The doors in the desert the worker knows, once it has looked from there: of homesteads, and of truck stops.
var arrHomesteads: Array[CityAddresses.Address] = []
var arrDiners: Array[CityAddresses.Address] = []
var bolDesertKnown: bool = false
## The way there by road, metres, by where from and the address's id(); 0 with no road.
var dicDesertRoads: Dictionary[String, float] = {}
## What may be ordered besides pizzas.
var arrGoods: Array[CargoItem] = []
## Seconds until a light touch counts again.
var fltTouch: float = 0.0
## What the worker found.
var arrFound: Array[DeliveryOrder] = []


func setup(resNewSettings: DeliverySettings, objNewKit: CourierKit, objNewFactions: CityFactions, objLayoutIn: CityLayout, nodOriginIn: CityOrigin, nodCameraIn: Node3D, nodStreamerIn: CityStreamer,
		nodPlayerIn: CityPlayer, nodWaypointIn: CityWaypoint, nodHomeIn: CityHome, nodClockIn: NightClock) -> void:
	resSettings = resNewSettings
	arrGoods = CargoItem.goods()
	objKit = objNewKit
	objKit.cbUnits = units
	objFactions = objNewFactions
	objLayout = objLayoutIn
	nodOrigin = nodOriginIn
	nodCamera = nodCameraIn
	nodStreamer = nodStreamerIn
	nodPlayer = nodPlayerIn
	nodWaypoint = nodWaypointIn
	nodHome = nodHomeIn
	nodClock = nodClockIn
	fit_box()
	nodClock.shift_started.connect(_on_shift_started)


# ---------------------------------------------------------------- for the phone, the maps and the save

## The doors of the orders you carry, by number; null where one has been delivered.
func doors() -> Array[CityAddresses.Address]:
	var arrOut: Array[CityAddresses.Address] = []
	for objOrder: DeliveryOrder in arrOrders:
		arrOut.append(objOrder.objAddress if objOrder != null else null)
	return arrOut


func carried() -> int:
	return arrOrders.size() - arrOrders.count(null)


## The units you can carry.
func room() -> int:
	return objKit.room()


## The units that what you carry takes: the orders, and what you have for a job.
func units() -> int:
	var intOut: int = intJobUnits
	for objOrder: DeliveryOrder in arrOrders:
		if objOrder != null:
			intOut += objOrder.units()
	return intOut


## "3 / 4 units".
func room_text() -> String:
	return "%d / %s" % [units(), CargoItem.units_text(room())]


## Whether this many more units fit.
func has_room(intUnits: int = 1) -> bool:
	return units() + intUnits <= room()


## The box is another one (a shift begins). What you still carry stays with you, even if that is more than there is room for. Orders waiting too far off for this shift go, and all
## of them if they were made for a vehicle with more or less room.
func fit_box() -> void:
	var arrKept: Array[DeliveryOrder] = []
	for objOrder: DeliveryOrder in arrOrders:
		if objOrder != null:
			arrKept.append(objOrder)
	arrOrders = arrKept
	if nodHome.objHome == null:
		return
	for objOrder: DeliveryOrder in arrOffers.duplicate():
		if objOrder.fltBonusTimes <= 0.0 and (intMadeFor != room() or _crow_metres(objOrder.objAddress, nodHome.objHome.fltX, nodHome.objHome.fltZ) > reach()):
			arrOffers.erase(objOrder)


## How far off the orders may be, metres in a straight line.
func reach() -> float:
	if nodHome.intBase == ShiftBases.Base.DESERT:
		return resSettings.fltDesertNear if objKit.bolNearby else resSettings.fltDesertFar
	return objKit.reach(resSettings.fltFar)


static func _crow_metres(objAddress: CityAddresses.Address, fltX: float, fltZ: float) -> float:
	return Vector2(objAddress.fltX - fltX, objAddress.fltZ - fltZ).length()


## Pays for something; false, and nothing paid, if you haven't that many credits.
func spend(intPrice: int) -> bool:
	if intPrice > intCredits:
		return false
	intCredits -= intPrice
	return true


## What an order pays if it is handed over now, with what your trinkets make of it: the pay and the tip.
func pay_now(objOrder: DeliveryOrder) -> Vector2i:
	var vc2iPay: Vector2i = resSettings.pay_now(objOrder)
	var fltTimes: float = objKit.objTrinkets.pay_times()
	# The critic's bonus is in the tip, and the critic doesn't care what you wear.
	var fltTip: float = 1.0 if objOrder.fltBonusTimes > 0.0 else objKit.objTrinkets.tip_times(CityFactions.of_people(objOrder.objAddress.intPeople), objOrder.fltQuality,
		is_corporate(objOrder.objAddress))
	return Vector2i(maxi(roundi(float(vc2iPay.x) * fltTimes), 1), roundi(float(vc2iPay.y) * fltTimes * fltTip))


static func is_corporate(objAddress: CityAddresses.Address) -> bool:
	return objAddress.strDistrict == CityDistrictStyle.STR_STYLE_NAMES[CityDistrictStyle.Style.CORE]


## True at the pizza place's door, where orders are picked up. With no pizza place, anywhere will do.
func at_counter() -> bool:
	return nodPlayer.bolPlaying and not nodPlayer.bolWaiting and not nodPlayer.bolRiding and nodHome.bolSearched and nodHome.distance() < CityHome.FLT_THERE


## Why you can't take an order now, or "".
func why_not() -> String:
	if nodClock.bolWaiting:
		return "Shift over: no new orders"
	if not has_room():
		return "You can't carry any more"
	return "" if at_counter() else "Pick up at your pizza place"


## Takes one of arrOffers; false if you can't now.
func take(objOrder: DeliveryOrder) -> bool:
	if why_not() != "" or not arrOffers.has(objOrder) or not has_room(objOrder.units()):
		return false
	arrOffers.erase(objOrder)
	_carry(objOrder)
	return true


## A crash: a pizza loses this much (percent), other goods their own share of it (CargoItem.fltDamage). Returns what that did, in words, or "".
func spoil(fltPercent: float, objHit: VehicleHit) -> String:
	if carried() == 0:
		return ""
	var bolPizzas: bool = arrOrders.any(func(objOrder: DeliveryOrder) -> bool: return objOrder != null and objOrder.resItem.fltDamage == 1.0)
	var arrOut: Array[String] = []
	if bolPizzas:
		arrOut.append("pizza -%.0f%%" % fltPercent if arrOrders.all(func(objOrder: DeliveryOrder) -> bool: return objOrder == null or objOrder.units() == 1) else "food -%.0f%%" % fltPercent)
	for objLost: DeliveryOrder in _harm_all(fltPercent, objHit, false):
		arrOut.append("%s ruined" % objLost.what())
	return ", ".join(arrOut)


## A touch lighter than a crash: only what is fragile feels it.
func touch(objHit: VehicleHit) -> void:
	if fltTouch > 0.0 or objHit.fltHardness >= HitFeel.FLT_CRASH or not GameSettings.bolCrashPizzas:
		return
	fltTouch = MissionRunner.FLT_TOUCH_REST
	for objLost: DeliveryOrder in _harm_all(0.0, objHit, true):
		nodPlayer.say("That was one knock too many: the %s for %s is ruined" % [objLost.what(), objLost.objAddress.strAddress], 6.0)


## Takes it off everything you carry, or only off what is fragile, and gives back the orders that are lost by it.
func _harm_all(fltPercent: float, objHit: VehicleHit, bolOnlyFragile: bool) -> Array[DeliveryOrder]:
	var arrLost: Array[DeliveryOrder] = []
	for intI: int in range(arrOrders.size()):
		var objOrder: DeliveryOrder = arrOrders[intI]
		if objOrder == null or (bolOnlyFragile and objOrder.resItem.fltDamage <= 1.0):
			continue
		# Never less than a mere touch, for what is fragile.
		if objOrder.harm(maxf(fltPercent, MissionRunner.touch_from(objHit)) if objOrder.resItem.fltDamage > 1.0 else fltPercent):
			continue
		arrLost.append(objOrder)
		arrOrders[intI] = null
		print("[CityDelivery] %s: %s lost, %.0f%% whole" % [objOrder.objAddress.strAddress, objOrder.what(), objOrder.fltQuality])
		if nodWaypoint.target() == objOrder.objAddress:
			nodWaypoint.clear()
	if not arrLost.is_empty():
		_head_on()
	return arrLost


func to_save() -> Array:
	var arrOut: Array = []
	for objOrder: DeliveryOrder in arrOrders:
		if objOrder != null:
			arrOut.append(objOrder.to_save())
	return arrOut


## Goes on from a saved game.
func restore(intSavedCredits: int, arrSaved: Array) -> void:
	intCredits = maxi(intSavedCredits, 0)
	arrOrders.resize(arrSaved.size())
	for intI: int in range(arrSaved.size()):
		arrOrders[intI] = DeliveryOrder.from_save(arrSaved[intI])
	_head_on()


## This shift in words, for the break: "This shift: 142 credits from 6 deliveries (1 late)".
func shift_text() -> String:
	if intShiftDone == 0:
		return "This shift: no deliveries"
	var strLate: String = "all in time" if intShiftLate == 0 else "%d late" % intShiftLate
	return "This shift: %d credits from %d %s (%s)" % [intShiftCredits, intShiftDone, "delivery" if intShiftDone == 1 else "deliveries", strLate]


# ---------------------------------------------------------------- the running of it

func _process(fltDelta: float) -> void:
	if objLayout == null:
		return
	fltTouch -= fltDelta
	if intTask >= 0 and WorkerThreadPool.is_task_completed(intTask):
		WorkerThreadPool.wait_for_task_completion(intTask)
		intTask = -1
		_finish()
	if nodClock.bolRunning:
		_carry_on(fltDelta)
		_look_for_you()
	_drop_stale(fltDelta)
	fltWait -= fltDelta
	# Not while the first ring is being built: that has the workers busy enough.
	if intTask >= 0 or fltWait > 0.0 or not nodStreamer.first_ring_ready() or not nodHome.bolSearched:
		return
	fltWait = FLT_NEXT
	if nodClock.bolWaiting:
		return
	if nodNews != null and nodNews.critic() != null and nodHome.intBase == ShiftBases.Base.CITY:
		objCritic = nodNews.critic()
		_start(1, false)
	elif arrOffers.size() < wanted():
		_start(wanted() - arrOffers.size(), false)


## The most that ever wait at once: the phone has a row for each.
func most_offers() -> int:
	return maxi(resSettings.intOffers, resSettings.intMostOffers) + objKit.objTrinkets.most_orders() + (nodNews.most_orders() if nodNews != null else 0)


## How many orders should wait at the pizza place now.
func wanted() -> int:
	return maxi(resSettings.intOffers, mini(room(), resSettings.intMostOffers)) + objKit.objTrinkets.more_orders() + (nodNews.more_orders() if nodNews != null else 0)


## The orders you carry get older, and are delivered at their doors.
func _carry_on(fltDelta: float) -> void:
	for intI: int in range(arrOrders.size()):
		var objOrder: DeliveryOrder = arrOrders[intI]
		if objOrder == null:
			continue
		var fltBefore: float = objOrder.left()
		resSettings.age(objOrder, fltDelta, objKit.cooling())
		if is_handing_over(objOrder.objAddress):
			_deliver(intI)
			continue
		if fltBefore >= resSettings.fltWarning and objOrder.left() < resSettings.fltWarning:
			nodPlayer.say("Hurry: %s left for %s" % [DeliveryOrder.time_text(resSettings.fltWarning), objOrder.objAddress.strAddress], 5.0)
		elif fltBefore >= 0.0 and objOrder.is_late():
			nodPlayer.say("Late for %s: it pays less now, and no tip" % objOrder.objAddress.strAddress, 5.0)


## At a door, and on foot or stopped.
func is_handing_over(objDoor: CityAddresses.Address) -> bool:
	return _is_at_door(objDoor) and (nodPlayer.intMode == CityPlayer.Mode.FOOT or absf(nodPlayer._speed(nodPlayer.intMode)) < FLT_STOPPED)


func _is_at_door(objDoor: CityAddresses.Address) -> bool:
	if not nodPlayer.bolPlaying or nodPlayer.bolWaiting or nodPlayer.bolRiding:
		return false
	var vc3At: Vector3 = nodPlayer.body().global_position
	var fltAway: float = Vector2(nodOrigin.world_x(vc3At.x) - objDoor.fltX, nodOrigin.world_z(vc3At.z) - objDoor.fltZ).length()
	return fltAway < FLT_ARRIVE and absf(vc3At.y - CityGen.ground_height(objDoor.fltX, objDoor.fltZ)) < FLT_ARRIVE_UP


func _deliver(intWhich: int) -> void:
	var objOrder: DeliveryOrder = arrOrders[intWhich]
	var vc2iPay: Vector2i = pay_now(objOrder)
	var bolFast: bool = objOrder.left() >= objOrder.fltLimit * objFactions.resSettings.fltFast
	var strStanding: String = objFactions.delivered_to(objOrder.objAddress.intPeople,
		nodNews.standing_times(objOrder.objAddress.fltX, objOrder.objAddress.fltZ, objOrder.objAddress.intPeople) if nodNews != null else Vector2.ONE,
		bolFast, objKit.objTrinkets.standing_more(CityFactions.of_people(objOrder.objAddress.intPeople), is_corporate(objOrder.objAddress)))
	arrOrders[intWhich] = null
	intCredits += vc2iPay.x + vc2iPay.y
	intShiftCredits += vc2iPay.x + vc2iPay.y
	intShiftDone += 1
	if objOrder.is_late():
		intShiftLate += 1
	print("[CityDelivery] %s: %s, %s %.0f%%, %d + %d credits, %s" % [objOrder.objAddress.strAddress, objOrder.left_text(), objOrder.what(), objOrder.fltQuality,
		vc2iPay.x, vc2iPay.y, strStanding])
	if nodWaypoint.target() == objOrder.objAddress:
		nodWaypoint.clear()
	_head_on()
	delivered.emit(objOrder, vc2iPay, strStanding)
	_open_trusted()


## Credits for something else than an order (MissionRunner).
func earn(intPay: int) -> void:
	intCredits += intPay
	intShiftCredits += intPay


## A faction likes you this much better for a job (MissionRunner). Returns how far it really moved.
func like(intFaction: int, intBy: int) -> int:
	var intMoved: int = objFactions.reward(intFaction, intBy)
	_open_trusted()
	return intMoved


## Somebody of a people got what they wanted (MissionRunner): credits, and they like you better for it.
func thank(intPeople: int, intPay: int) -> void:
	earn(intPay)
	objFactions.delivered_to(intPeople, Vector2.ONE, true)
	_open_trusted()


func _open_trusted() -> void:
	for intFaction: int in objKit.open_trusted(objFactions):
		nodPlayer.say("%s trust you: their upgrades are for sale at the start of a shift" % CityFactions.STR_NAMES[intFaction], 8.0)


## Heads for the order with the least time left, or home with none; not if you have a waypoint of
## your own.
func _head_on() -> void:
	if nodWaypoint.target() != null and nodWaypoint.target() != nodHome.objHome:
		return
	var objNext: DeliveryOrder = null
	for objOrder: DeliveryOrder in arrOrders:
		if objOrder != null and (objNext == null or objOrder.left() < objNext.left()):
			objNext = objOrder
	if objNext != null:
		nodWaypoint.go_to(objNext.objAddress)
	else:
		nodHome.go_home()


func _carry(objOrder: DeliveryOrder) -> void:
	objOrder.fltTaken = 0.0
	if arrOrders.find(null) < 0:
		arrOrders.append(null)
	arrOrders[arrOrders.find(null)] = objOrder
	# The first one taken is where you go first.
	if nodWaypoint.target() == null or nodWaypoint.target() == nodHome.objHome:
		nodWaypoint.go_to(objOrder.objAddress)


## Shows you the way to your first orders, and says so when you are where they are.
func _look_for_you() -> void:
	if not nodPlayer.bolPlaying or nodPlayer.bolWaiting or not nodHome.bolSearched or nodClock.bolWaiting:
		return
	var bolAt: bool = at_counter()
	if bolAt and not bolWasAtCounter and has_room():
		if arrOffers.is_empty():
			return # In a moment, then.
		bolGuided = true
		nodPlayer.say("%s: choose your orders" % GameSettings.prompt_text("city_phone"), 6.0)
	bolWasAtCounter = bolAt
	if not bolGuided:
		bolGuided = true
		if carried() == 0:
			_head_on()
			nodPlayer.say("Pick up your first orders at your pizza place", 8.0)


## Orders nobody took are swapped for others, but not while you are choosing.
func _drop_stale(fltDelta: float) -> void:
	for objOrder: DeliveryOrder in arrOffers.duplicate():
		objOrder.fltTaken += fltDelta
		if objOrder.fltTaken > resSettings.fltStaleMinutes * 60.0 and not at_counter() and not _is_kept(objOrder):
			arrOffers.erase(objOrder)


## The critic's order waits as long as the critic is in town.
func _is_kept(objOrder: DeliveryOrder) -> bool:
	if objOrder.fltBonusTimes <= 0.0 or nodNews == null:
		return false
	for objEvent: NewsEvent in nodNews.going_on():
		if objEvent.resKind.bolCritic:
			return true
	return false


func _on_shift_started(_intShift: int) -> void:
	intShiftCredits = 0
	intShiftDone = 0
	intShiftLate = 0
	bolWasAtCounter = false
	fit_box()
	# The clock's signal reaches CityHome as well, which clears the way home.
	_head_on.call_deferred()


# ---------------------------------------------------------------- finding orders

## G: an order near you, straight into your bag, and the way to it.
func pick() -> void:
	if intTask >= 0 or not has_room():
		return
	nodPlayer.say("Finding an address...", 10.0)
	_start(1, true)


func _start(intCount: int, bolForYou: bool) -> void:
	bolGo = bolForYou
	if not bolForYou:
		intMadeFor = room()
		intMadeAt = nodHome.intBase
	arrFound = []
	var arrNews: Array[NewsEvent] = []
	if nodNews != null:
		arrNews = nodNews.going_on()
	var fltX: float = nodOrigin.world_x(nodCamera.global_position.x)
	var fltZ: float = nodOrigin.world_z(nodCamera.global_position.z)
	if not bolForYou and nodHome.objHome != null:
		fltX = nodHome.objHome.fltX
		fltZ = nodHome.objHome.fltZ
	var dicTaken: Dictionary[String, bool] = {}
	for objOrder: DeliveryOrder in arrOffers + arrOrders:
		if objOrder != null:
			dicTaken[objOrder.objAddress.id()] = true
	intTask = WorkerThreadPool.add_task(_work.bind(CityWaypoint.ready_layouts(nodStreamer), fltX, fltZ, intCount, randi(), dicTaken, arrNews, reach(), room() - units() if bolForYou else room(),
		CityDesert.is_desert(objLayout.objRegion, fltX, fltZ)), false, "Delivery orders")


## On a worker thread: arrFound is only read once the task is done.
func _work(dicReady: Dictionary[Vector2i, CityCellData], fltX: float, fltZ: float, intCount: int, intRoll: int, dicTaken: Dictionary[String, bool],
		arrNews: Array[NewsEvent], fltReach: float, intRoom: int, bolDesert: bool) -> void:
	var arrOut: Array[DeliveryOrder] = []
	if bolDesert and (bolGo or not bolDesertKnown):
		arrHomesteads = CityDesert.homesteads_near(objLayout, fltX, fltZ, resSettings.fltDesertNear)
		arrDiners = CityDesert.diners_near(objLayout, fltX, fltZ, resSettings.fltDesertFar)
		bolDesertKnown = not bolGo # Those round you are not those round the parlor.
	for intI: int in range(intCount):
		var intEach: int = CitySettings.hash_ints([intRoll, intI])
		var objOrder: DeliveryOrder = _desert_order(fltX, fltZ, intEach, dicTaken, arrNews, fltReach, intRoom) if bolDesert else _random_order(dicReady, fltX, fltZ, intEach, dicTaken, arrNews, fltReach, intRoom)
		if objOrder == null:
			break
		dicTaken[objOrder.objAddress.id()] = true
		arrOut.append(objOrder)
	arrFound = arrOut


## An order for an address you can get to by road, from a few tries at random spots; null if there is
## none round here.
func _random_order(dicReady: Dictionary[Vector2i, CityCellData], fltX: float, fltZ: float, intRoll: int, dicTaken: Dictionary[String, bool],
		arrNews: Array[NewsEvent], fltReach: float, intRoom: int) -> DeliveryOrder:
	for intTry: int in range(INT_TRIES):
		var fltAngle: float = CitySettings.rand01([intRoll, intTry, 1]) * TAU
		var fltOut: float = lerpf(minf(resSettings.fltNear, fltReach), fltReach, CitySettings.rand01([intRoll, intTry, 2]))
		var vc2iCell: Vector2i = objLayout.cell_at(fltX + cos(fltAngle) * fltOut, fltZ + sin(fltAngle) * fltOut)
		# Many of them from where the news is, while it lasts, if that isn't too far for this shift.
		for objEvent: NewsEvent in arrNews:
			if not objEvent.arrCells.is_empty() and objCritic == null and Vector2(objEvent.fltX - fltX, objEvent.fltZ - fltZ).length() < fltReach \
					and CitySettings.rand01([intRoll, intTry, 4]) < objEvent.resKind.fltShare:
				vc2iCell = objEvent.arrCells[CitySettings.hash_ints([intRoll, intTry, 5]) % objEvent.arrCells.size()]
		if not objLayout.cell_builds(vc2iCell):
			continue
		if not dicReady.has(vc2iCell):
			dicReady[vc2iCell] = objLayout.make_cell(vc2iCell)
		var objAddress: CityAddresses.Address = CityAddresses.pick(dicReady[vc2iCell], CitySettings.hash_ints([intRoll, intTry, 3]))
		if objAddress == null or dicTaken.has(objAddress.id()):
			continue
		var fltCrow: float = _crow_metres(objAddress, fltX, fltZ)
		if fltCrow < resSettings.fltNear * 0.5 or fltCrow > fltReach:
			continue
		var fltRoad: float = _road_metres(CityWaypoint.route_between(objLayout, dicReady, fltX, fltZ, objAddress))
		if fltRoad <= 0.0 or (objCritic != null and fltRoad > nodNews.resSettings.fltCriticFar):
			continue
		var objOrder: DeliveryOrder = DeliveryOrder.new()
		objOrder.objAddress = objAddress
		objOrder.fltRoad = fltRoad
		objOrder.intPay = resSettings.pay_for(fltRoad)
		objOrder.fltLimit = resSettings.time_for(fltRoad)
		if objCritic == null: # The critic wants a pizza.
			resSettings.fill(objOrder, arrGoods, intRoom, CitySettings.rand01([intRoll, intTry, 6]), CitySettings.rand01([intRoll, intTry, 7]))
		_mark(objOrder, arrNews)
		return objOrder
	return null


## An order for a homestead or a truck stop, or null with none left in reach.
func _desert_order(fltX: float, fltZ: float, intRoll: int, dicTaken: Dictionary[String, bool], arrNews: Array[NewsEvent], fltReach: float, intRoom: int) -> DeliveryOrder:
	var cbFree: Callable = func(objDoor: CityAddresses.Address) -> bool:
		var fltOff: float = _crow_metres(objDoor, fltX, fltZ)
		return fltOff > resSettings.fltNear * 0.5 and fltOff <= fltReach and not dicTaken.has(objDoor.id())
	var arrNear: Array[CityAddresses.Address] = arrHomesteads.filter(cbFree)
	var arrFar: Array[CityAddresses.Address] = arrDiners.filter(cbFree)
	var bolFar: bool = arrNear.is_empty() or (not arrFar.is_empty() and CitySettings.rand01([intRoll, 1]) < resSettings.fltDesertTruckStops)
	var arrFrom: Array[CityAddresses.Address] = arrFar if bolFar else arrNear
	if arrFrom.is_empty():
		return null
	var objOrder: DeliveryOrder = DeliveryOrder.new()
	objOrder.objAddress = arrFrom[CitySettings.hash_ints([intRoll, 2]) % arrFrom.size()]
	var strWay: String = "%d,%d %s" % [roundi(fltX), roundi(fltZ), objOrder.objAddress.id()]
	if not dicDesertRoads.has(strWay):
		dicDesertRoads[strWay] = _road_metres(CityLongWay.new(objLayout, Callable()).find(fltX, fltZ, objOrder.objAddress.fltX, objOrder.objAddress.fltZ))
	objOrder.fltRoad = maxf(dicDesertRoads[strWay], _crow_metres(objOrder.objAddress, fltX, fltZ) * (resSettings.fltDesertRoad if dicDesertRoads[strWay] <= 0.0 else 1.0))
	objOrder.intPay = resSettings.pay_for_desert(objOrder.fltRoad, bolFar)
	objOrder.fltLimit = resSettings.time_for_desert(objOrder.fltRoad, bolFar)
	resSettings.fill(objOrder, arrGoods, intRoom, CitySettings.rand01([intRoll, 6]), CitySettings.rand01([intRoll, 7]))
	_mark(objOrder, arrNews)
	return objOrder


## What the news changes about a new order.
func _mark(objOrder: DeliveryOrder, arrNews: Array[NewsEvent]) -> void:
	if objCritic != null:
		objOrder.fltBonusTimes = nodNews.resSettings.fltCriticPay
		objOrder.fltPerfect = nodNews.resSettings.fltCriticPizza
		objOrder.strNote = "Mystery order"
		return
	for objEvent: NewsEvent in arrNews:
		var resKind: NewsKind = objEvent.resKind
		if (resKind.fltPay == 1.0 and resKind.fltTip == 1.0) or not objEvent.holds(objOrder.objAddress.fltX, objOrder.objAddress.fltZ):
			continue
		objOrder.intPay = roundi(float(objOrder.intPay) * resKind.fltPay)
		objOrder.fltTipTimes *= resKind.fltTip
		objOrder.strNote = resKind.strShort


static func _road_metres(pckRoute: PackedVector2Array) -> float:
	var fltOut: float = 0.0
	for intI: int in range(pckRoute.size() - 1):
		fltOut += pckRoute[intI].distance_to(pckRoute[intI + 1])
	return fltOut


func _finish() -> void:
	var objWasCritic: NewsEvent = objCritic
	objCritic = null
	if objWasCritic != null:
		objWasCritic.bolOrdered = true
		if arrFound.is_empty():
			print("[CityDelivery] Nowhere near enough for the critic's order")
			return
	elif not bolGo and (intMadeFor != room() or intMadeAt != nodHome.intBase):
		return # You have changed vehicles since: others, in a moment.
	if arrFound.is_empty():
		fltWait = FLT_NONE
		if bolGo:
			nodPlayer.say("No addresses near here", 4.0)
		return
	for objOrder: DeliveryOrder in arrFound:
		print("[CityDelivery] Order: %s to %s (%s) at %.1f, %.1f, %.0f m, %d credits, %s" % [objOrder.what(), objOrder.objAddress.strAddress, objOrder.objAddress.id(),
			objOrder.objAddress.fltX, objOrder.objAddress.fltZ, objOrder.fltRoad, objOrder.intPay, DeliveryOrder.time_text(objOrder.fltLimit)])
		if not bolGo:
			arrOffers.append(objOrder)
		elif has_room(objOrder.units()):
			_carry(objOrder)
			nodWaypoint.go_to(objOrder.objAddress)
			nodPlayer.say("Deliver to %s, %s" % [objOrder.objAddress.strAddress, objOrder.objAddress.strDistrict], 12.0)
	arrFound = []


func _exit_tree() -> void:
	if intTask >= 0:
		WorkerThreadPool.wait_for_task_completion(intTask)
		intTask = -1
