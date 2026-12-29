class_name OddRequests
extends Node
## The odd requests: now and then in a shift, however the factions feel about you, somebody asks for something odd on your
## phone (the Orders app). Say yes, fetch what they have at their door, and take it to another door in time and in
## one piece, and you get a trinket you haven't got yet (Trinket). Say no, or get it wrong, and another comes later;
## the same trinket can come round again. It doesn't take up room for pizzas.
##
## The two doors are found on a worker thread, somewhere near you. How often, how far and how long:
## TrinketSettings, "Odd requests".

## Something about it has changed: a new one, or it is over.
signal changed

## SHOWN: asked, not answered. FETCH: on the way to whoever asked. BRING: carrying it.
enum State { NONE, SHOWN, FETCH, BRING }

## This many districts out from yours are searched for doors.
const INT_REACH: int = 2
## Seconds until it is tried again where nothing was found.
const FLT_NONE: float = 45.0


## One request.
class Request:
	extends RefCounted
	## The trinket it brings (CourierTrinkets), whose door asked and where it goes, and the seconds for each leg.
	var strTrinket: String = ""
	var objFrom: CityAddresses.Address
	var objTo: CityAddresses.Address
	var fltFetchLimit: float = 0.0
	var fltBringLimit: float = 0.0
	## Seconds left of what is going on now, and how whole the parcel is, percent.
	var fltLeft: float = 0.0
	var fltWhole: float = 100.0


var resSettings: TrinketSettings
var objTrinkets: CourierTrinkets
var objFactions: CityFactions
var objLayout: CityLayout
var nodOrigin: CityOrigin
var nodStreamer: CityStreamer
var nodPlayer: CityPlayer
var nodWaypoint: CityWaypoint
var nodDelivery: CityDelivery
var nodClock: NightClock

var intState: int = State.NONE
var objRequest: Request = null
## Seconds of play until the next one.
var fltNext: float = 0.0
var intTask: int = -1
## What the worker found, only read once the task is done.
var objFound: Request = null


func setup(resNewSettings: TrinketSettings, nodDeliveryIn: CityDelivery, nodWear: VehicleWear) -> void:
	resSettings = resNewSettings
	nodDelivery = nodDeliveryIn
	objTrinkets = nodDelivery.objKit.objTrinkets
	objFactions = nodDelivery.objFactions
	objLayout = nodDelivery.objLayout
	nodOrigin = nodDelivery.nodOrigin
	nodStreamer = nodDelivery.nodStreamer
	nodPlayer = nodDelivery.nodPlayer
	nodWaypoint = nodDelivery.nodWaypoint
	nodClock = nodDelivery.nodClock
	nodWear.crashed.connect(_on_crashed)
	nodClock.shift_started.connect(func(_intShift: int) -> void: _wait(resSettings.vc2FirstMinutes))
	_wait(resSettings.vc2FirstMinutes)


func _wait(vc2Minutes: Vector2) -> void:
	fltNext = randf_range(vc2Minutes.x, vc2Minutes.y) * 60.0


# ---------------------------------------------------------------- for the phone and the screen

## The trinket it brings.
func trinket() -> Trinket:
	return resSettings.by_id(objRequest.strTrinket)


## Where you have to go now.
func door() -> CityAddresses.Address:
	return objRequest.objTo if intState == State.BRING else objRequest.objFrom


## What they say.
func words() -> String:
	return trinket().strOdd.format({"who": CityFactions.STR_NAMES[CityFactions.of_people(objRequest.objFrom.intPeople)].to_lower()})


## One line under the orders while you drive, or "".
func line() -> String:
	match intState:
		State.SHOWN:
			return "Odd request: see your phone"
		State.FETCH:
			return "Fetch the %s:  %s" % [trinket().strParcel, _left_text()]
		State.BRING:
			return "%s:  %s  ·  %.0f%% whole" % [trinket().strParcel.left(1).to_upper() + trinket().strParcel.substr(1), _left_text(), objRequest.fltWhole]
	return ""


func _left_text() -> String:
	return "%s left" % DeliveryOrder.time_text(objRequest.fltLeft)


func accept() -> void:
	if intState != State.SHOWN:
		return
	intState = State.FETCH
	objRequest.fltLeft = objRequest.fltFetchLimit
	nodWaypoint.go_to(objRequest.objFrom)
	nodPlayer.say("Fetch the %s from %s" % [trinket().strParcel, objRequest.objFrom.strAddress], 6.0)
	changed.emit()


## No thanks, or giving up.
func refuse() -> void:
	if intState != State.NONE:
		_over("")


# ---------------------------------------------------------------- the running of it

func _process(fltDelta: float) -> void:
	if nodDelivery == null:
		return
	if intTask >= 0 and WorkerThreadPool.is_task_completed(intTask):
		WorkerThreadPool.wait_for_task_completion(intTask)
		intTask = -1
		_show(objFound)
		objFound = null
	if not nodClock.has_shifts() or not nodClock.bolRunning:
		return
	if intState == State.NONE:
		fltNext -= fltDelta
		if fltNext <= 0.0 and intTask < 0 and not nodClock.bolWaiting and nodPlayer.bolPlaying and nodClock.shift_left() > 240.0 and nodStreamer.first_ring_ready():
			look_now()
		return
	objRequest.fltLeft -= fltDelta
	if objRequest.fltLeft < 0.0:
		_over("" if intState == State.SHOWN else "Too late: the %s is no use to anyone now" % trinket().strParcel)
	elif intState != State.SHOWN and nodDelivery.is_handing_over(door()):
		_at_door()


func _at_door() -> void:
	if intState == State.FETCH:
		intState = State.BRING
		objRequest.fltLeft = objRequest.fltBringLimit
		nodWaypoint.go_to(objRequest.objTo)
		nodPlayer.say("You have the %s. Take it to %s in one piece" % [trinket().strParcel, objRequest.objTo.strAddress], 7.0)
		changed.emit()
		return
	var strId: String = objRequest.strTrinket
	objTrinkets.earn(strId)
	print("[OddRequests] Earned %s" % strId)
	_over("You got: %s. Wear it from your pizza place (phone, Trinkets)" % objTrinkets.name_of(strId))


## It is over, one way or another, and this is said about it.
func _over(strSay: String) -> void:
	var bolWasGoing: bool = intState != State.SHOWN
	if bolWasGoing and nodWaypoint.target() == door():
		nodWaypoint.clear()
	intState = State.NONE
	objRequest = null
	_wait(resSettings.vc2NextMinutes)
	if strSay != "":
		nodPlayer.say(strSay, 7.0)
	if bolWasGoing:
		nodDelivery._head_on()
	changed.emit()


## A crash harms it as much as it does a pizza.
func _on_crashed(objHit: VehicleHit) -> void:
	if intState != State.BRING:
		return
	objRequest.fltWhole -= HitFeel.current().fltPizzaMost * objHit.fltHardness
	if objRequest.fltWhole < resSettings.fltWhole:
		_over("The %s is broken: nobody will want it now" % trinket().strParcel)


# ---------------------------------------------------------------- finding one

## The trinkets there still are to get, one of which it could be.
func _wanted() -> Array[String]:
	var arrOut: Array[String] = []
	for strId: String in resSettings.all_ids():
		var intSuit: int = CourierTrinkets.faction_of(strId)
		if objTrinkets.arrEarned.has(strId) or (intSuit >= 0 and objFactions.arrStanding[intSuit] < objFactions.resSettings.intLiked):
			continue
		arrOut.append(strId)
	arrOut.shuffle()
	return arrOut


## Looks for somebody to ask, whatever the time.
func look_now() -> void:
	var arrWanted: Array[String] = _wanted()
	if intTask >= 0 or arrWanted.is_empty():
		fltNext = FLT_NONE
		return
	var vc3At: Vector3 = nodPlayer.where()
	intTask = WorkerThreadPool.add_task(_work.bind(CityWaypoint.ready_layouts(nodStreamer), nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z), arrWanted, randi()), false, "Odd request")


## On a worker thread: the first of the trinkets that somebody near can ask for.
func _work(dicReady: Dictionary[Vector2i, CityCellData], fltX: float, fltZ: float, arrWanted: Array[String], intRoll: int) -> void:
	var arrDoors: Array[CityAddresses.Address] = []
	var vc2iHere: Vector2i = objLayout.cell_at(fltX, fltZ)
	for intDz: int in range(-INT_REACH, INT_REACH + 1):
		for intDx: int in range(-INT_REACH, INT_REACH + 1):
			var vc2iCell: Vector2i = vc2iHere + Vector2i(intDx, intDz)
			if not dicReady.has(vc2iCell) or not objLayout.cell_builds(vc2iCell):
				continue # Only what is near enough to be there already.
			for objAddress: CityAddresses.Address in CityAddresses.of_cell(dicReady[vc2iCell]):
				if not objAddress.bolPizza and objAddress.intLotType != CityCellData.LotType.KIOSK:
					arrDoors.append(objAddress)
	var objRandom: RandomNumberGenerator = RandomNumberGenerator.new()
	objRandom.seed = intRoll
	for strId: String in arrWanted:
		var arrFrom: Array[CityAddresses.Address] = arrDoors.filter(func(objDoor: CityAddresses.Address) -> bool:
			return _can_ask(objDoor, strId) and _is_between(objDoor, fltX, fltZ, resSettings.vc2FromFar))
		for intTry: int in range(3):
			if arrFrom.is_empty():
				break
			var objFrom: CityAddresses.Address = arrFrom[objRandom.randi() % arrFrom.size()]
			var arrTo: Array[CityAddresses.Address] = arrDoors.filter(func(objDoor: CityAddresses.Address) -> bool:
				return _is_between(objDoor, objFrom.fltX, objFrom.fltZ, resSettings.vc2ToFar))
			if arrTo.is_empty():
				continue
			var objTo: CityAddresses.Address = arrTo[objRandom.randi() % arrTo.size()]
			var fltFetch: float = CityDelivery._road_metres(CityWaypoint.route_between(objLayout, dicReady, fltX, fltZ, objFrom))
			var fltBring: float = CityDelivery._road_metres(CityWaypoint.route_between(objLayout, dicReady, objFrom.fltX, objFrom.fltZ, objTo))
			if fltFetch <= 0.0 or fltBring <= 0.0:
				continue
			objFound = Request.new()
			objFound.strTrinket = strId
			objFound.objFrom = objFrom
			objFound.objTo = objTo
			objFound.fltFetchLimit = nodDelivery.resSettings.time_for(fltFetch) * resSettings.fltTime + 30.0
			objFound.fltBringLimit = nodDelivery.resSettings.time_for(fltBring) * resSettings.fltTime
			return


## Whether whoever lives there could ask for this trinket's errand.
func _can_ask(objDoor: CityAddresses.Address, strId: String) -> bool:
	var intFaction: int = CityFactions.of_people(objDoor.intPeople)
	if CourierTrinkets.faction_of(strId) >= 0:
		return intFaction == CourierTrinkets.faction_of(strId) and CityDelivery.is_corporate(objDoor)
	var intFrom: int = resSettings.by_id(strId).intFrom
	return intFrom < 0 or intFrom == intFaction


static func _is_between(objDoor: CityAddresses.Address, fltX: float, fltZ: float, vc2Far: Vector2) -> bool:
	var fltAway: float = Vector2(objDoor.fltX - fltX, objDoor.fltZ - fltZ).length()
	return fltAway >= vc2Far.x and fltAway <= vc2Far.y


func _show(objNew: Request) -> void:
	if objNew == null or nodClock.bolWaiting or intState != State.NONE:
		fltNext = FLT_NONE
		return
	objRequest = objNew
	objRequest.fltLeft = resSettings.fltAnswerMinutes * 60.0
	intState = State.SHOWN
	print("[OddRequests] %s: from %s to %s" % [objNew.strTrinket, objNew.objFrom.strAddress, objNew.objTo.strAddress])
	nodPlayer.say("An odd request on your phone (%s, Orders)" % GameSettings.prompt_text("city_phone"), 8.0)
	changed.emit()


func _exit_tree() -> void:
	if intTask >= 0:
		WorkerThreadPool.wait_for_task_completion(intTask)
		intTask = -1
