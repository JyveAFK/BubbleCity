class_name VehicleMissions
extends Node
## The missions that earn you a vehicle (VehicleMission): when the news shuts the streets somewhere and a faction that likes you has the
## vehicle for it, they ask on the phone's Orders app. Say yes, fetch the pizzas at your pizza place, and the vehicle is lent to you:
## the phone brings it. Get enough of them there on it, in time, and it is yours, in the colours of whoever gave it. If not, they take it back,
## and it can come round again with the next such news.
##
## The stops are found on a worker thread. The news stays on for as long as you are at it. A shift without news for a mission you could
## have may get some (ask_for_news).

## Something about it has changed.
signal changed

## OFFERED: asked, not answered. LOAD: on the way to the pizza place. RUN: under way.
enum State { NONE, OFFERED, LOAD, RUN }

## How near a roof's middle you have to pass, metres, and how far under and over its top.
const FLT_ROOF_NEAR: float = 38.0
const FLT_ROOF_UNDER: float = 12.0
const FLT_ROOF_OVER: float = 55.0
## The same for a spot in the drains.
const FLT_DRAIN_NEAR: float = 6.0
const FLT_DRAIN_UP: float = 5.0
## Stops are no closer together than this, metres.
const FLT_APART: float = 60.0
## The way by road is about this much longer than the straight line.
const FLT_DETOUR: float = 1.4
## The water is looked at this far out from a door, metres.
const FLT_FRONT: float = 7.0
## Drain stops are within this far of the way down, and the way down within this many districts.
const FLT_DRAIN_FAR: float = 400.0
const INT_DRAIN_REACH: int = 2
const FLT_LOOK: float = 1.0


## What the worker found.
class Plan:
	extends RefCounted
	var resMission: VehicleMission
	var objEvent: NewsEvent
	var arrStops: Array[CityAddresses.Address] = []
	## Where the stops are after all (VehicleMission.Where), and for the drains the way down to them.
	var intWhere: int = VehicleMission.Where.DOORS
	var objDown: CityAddresses.Address = null
	var fltLimit: float = 0.0


var resSettings: MissionSettings
var objKit: CourierKit
var objFactions: CityFactions
var objLayout: CityLayout
var nodOrigin: CityOrigin
var nodStreamer: CityStreamer
var nodPlayer: CityPlayer
var nodWaypoint: CityWaypoint
var nodDelivery: CityDelivery
var nodHome: CityHome
var nodNews: CityNews
var nodWear: VehicleWear
var nodClock: NightClock

var intState: int = State.NONE
var objPlan: Plan = null
## Seconds left of what is going on now.
var fltLeft: float = 0.0
var intDone: int = 0
## You have found the way down to the drains.
var bolDown: bool = false
## The events that have had their mission, whatever came of it.
var arrTried: Array[NewsEvent] = []
var fltLook: float = 0.0
## The shift that has been looked at for news: night, shift.
var vc2iAsked: Vector2i = Vector2i(-1, -1)
var intTask: int = -1
var objFound: Plan = null


func setup(resNewSettings: MissionSettings, nodDeliveryIn: CityDelivery, nodWearIn: VehicleWear) -> void:
	resSettings = resNewSettings
	nodDelivery = nodDeliveryIn
	nodWear = nodWearIn
	objKit = nodDelivery.objKit
	objFactions = nodDelivery.objFactions
	objLayout = nodDelivery.objLayout
	nodOrigin = nodDelivery.nodOrigin
	nodStreamer = nodDelivery.nodStreamer
	nodPlayer = nodDelivery.nodPlayer
	nodWaypoint = nodDelivery.nodWaypoint
	nodHome = nodDelivery.nodHome
	nodNews = nodDelivery.nodNews
	nodClock = nodDelivery.nodClock
	for resMission: VehicleMission in resSettings.arrMissions:
		objKit.dicHow[resMission.intVehicle] = resMission.strHow


# ---------------------------------------------------------------- for the phone and the screen

func title() -> String:
	return objPlan.resMission.strTitle


## What they say, or where things stand.
func words() -> String:
	var resMission: VehicleMission = objPlan.resMission
	match intState:
		State.OFFERED:
			return resMission.strAsk.format({"place": objPlan.objEvent.strPlace})
		State.LOAD:
			return "Pick up their %d pizzas at your pizza place." % objPlan.arrStops.size()
	return resMission.strLoaded.format({"place": objPlan.objEvent.strPlace})


## What it takes, in a line or two.
func terms() -> String:
	var strVehicle: String = CityPlayer.STR_NAMES[objPlan.resMission.intVehicle]
	if intState == State.OFFERED:
		return "%d pizzas, %d credits each, %s once you have them. %d there in time and the %s is yours." % [objPlan.arrStops.size(), objPlan.resMission.intPay,
			DeliveryOrder.time_text(objPlan.fltLimit), enough(), strVehicle]
	return line()


## One line under the orders while you drive, or "".
func line() -> String:
	match intState:
		State.OFFERED:
			return "Vehicle mission: see your phone"
		State.LOAD:
			return "Mission: to your pizza place,  %s left" % DeliveryOrder.time_text(fltLeft)
		State.RUN:
			return "Mission: %d of %d there (%d to earn it),  %s left" % [intDone, _all(), enough(), DeliveryOrder.time_text(fltLeft)]
	return ""


## How many have to be there in time.
func enough() -> int:
	return mini(objPlan.resMission.intEnough, _all())


func _all() -> int:
	return intDone + objPlan.arrStops.size()


## Where you have to go now.
func target() -> CityAddresses.Address:
	if intState != State.RUN:
		return nodHome.objHome
	if objPlan.objDown != null and not bolDown:
		return objPlan.objDown
	return objPlan.arrStops[0]


func accept() -> void:
	if intState != State.OFFERED:
		return
	intState = State.LOAD
	fltLeft = resSettings.fltLoadMinutes * 60.0
	# The news goes on until this is over.
	objPlan.objEvent.fltTo = maxf(objPlan.objEvent.fltTo, nodNews.now() + fltLeft + objPlan.fltLimit + 30.0)
	if nodHome.objHome != null:
		nodHome.go_home()
	nodPlayer.say("Pick up the mission's pizzas at your pizza place", 6.0)
	changed.emit()


## No thanks, or giving up.
func refuse() -> void:
	if intState != State.NONE:
		_over("" if intState == State.OFFERED else "Mission given up")


## The next shift is about to begin: what isn't done by now isn't done.
func end_shift() -> void:
	if intState != State.NONE:
		_over("")
	objKit.arrLent.clear()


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
	match intState:
		State.NONE:
			_take_back()
			fltLook -= fltDelta
			if fltLook <= 0.0:
				fltLook = FLT_LOOK
				_look()
		State.OFFERED:
			if not objPlan.objEvent.is_on() or nodClock.bolWaiting:
				_over("")
		State.LOAD:
			fltLeft -= fltDelta
			if fltLeft < 0.0:
				_over("Too late: they have sent somebody else")
			elif nodDelivery.at_counter() or nodHome.objHome == null:
				_load()
		State.RUN:
			fltLeft -= fltDelta
			_run()


## A lent vehicle goes back once you are off it.
func _take_back() -> void:
	for intVehicle: int in objKit.arrLent.duplicate():
		if nodPlayer.intMode != intVehicle:
			objKit.arrLent.erase(intVehicle)
			nodPlayer._put_away(intVehicle)


## Whether you could have a mission now, news aside.
func _is_open(resMission: VehicleMission) -> bool:
	return not objKit.owns(resMission.intVehicle) and objFactions.arrStanding[resMission.intFaction] >= objFactions.resSettings.intLiked


func _look() -> void:
	if nodClock.bolWaiting or not nodPlayer.bolPlaying or intTask >= 0 or not nodStreamer.first_ring_ready() or not nodNews.bolPlanned:
		return
	for resMission: VehicleMission in resSettings.arrMissions:
		if not _is_open(resMission):
			continue
		for objEvent: NewsEvent in nodNews.going_on():
			if resMission.arrNews.has(objEvent.resKind.strId) and not arrTried.has(objEvent):
				_start(resMission, objEvent)
				return
	var vc2iNow: Vector2i = Vector2i(nodClock.intNight, nodClock.intShift)
	if vc2iAsked != vc2iNow:
		vc2iAsked = vc2iNow
		ask_for_news()


## Some news for a mission you could have, if this shift has none and luck is with you.
func ask_for_news() -> void:
	var arrIds: Array[String] = []
	for resMission: VehicleMission in resSettings.arrMissions:
		if _is_open(resMission):
			arrIds.append_array(resMission.arrNews)
	if arrIds.is_empty() or randf() >= resSettings.fltNewsChance:
		return
	var fltFrom: float = nodNews.now()
	nodNews.bring(arrIds, fltFrom + resSettings.vc2NewsMinutes.x * 60.0, fltFrom + resSettings.vc2NewsMinutes.y * 60.0, fltFrom + nodClock.shift_left())


func _load() -> void:
	intState = State.RUN
	fltLeft = objPlan.fltLimit
	bolDown = false
	var intVehicle: int = objPlan.resMission.intVehicle
	objKit.arrLent.append(intVehicle)
	objKit.dicLiveries[intVehicle] = objPlan.resMission.intFaction
	nodPlayer.wear_liveries()
	nodWear.fill(intVehicle, 1.0)
	nodWear.mend(intVehicle, 100.0)
	nodPlayer.say(words(), 9.0)
	print("[VehicleMissions] %s: under way, %s" % [objPlan.resMission.strId, DeliveryOrder.time_text(fltLeft)])
	_head_on()
	changed.emit()


func _run() -> void:
	if fltLeft < 0.0:
		_finish()
		return
	if objPlan.objDown != null and not bolDown and _depth() > CityPlayer.FLT_UNDERGROUND:
		bolDown = true
		_head_on()
	for objStop: CityAddresses.Address in objPlan.arrStops:
		if _is_at(objStop):
			_drop(objStop)
			return


## How far under the street you are, metres.
func _depth() -> float:
	var vc3At: Vector3 = nodPlayer.where()
	return CityGen.ground_height(nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z)) - vc3At.y


## Whether you are there, with the vehicle lent for it.
func _is_at(objStop: CityAddresses.Address) -> bool:
	var intVehicle: int = objPlan.resMission.intVehicle
	if not nodPlayer.bolPlaying or nodPlayer.bolWaiting or objKit.intRiding != intVehicle or not [intVehicle, int(CityPlayer.Mode.FOOT)].has(nodPlayer.intMode):
		return false
	if objPlan.intWhere == VehicleMission.Where.DOORS:
		return nodDelivery.is_handing_over(objStop)
	var vc3At: Vector3 = nodPlayer.where()
	var fltAway: float = Vector2(nodOrigin.world_x(vc3At.x) - objStop.fltX, nodOrigin.world_z(vc3At.z) - objStop.fltZ).length()
	var fltOver: float = vc3At.y - CityGen.ground_height(objStop.fltX, objStop.fltZ) - objStop.fltRise
	if objPlan.intWhere == VehicleMission.Where.DRAINS:
		return fltAway < FLT_DRAIN_NEAR and absf(fltOver) < FLT_DRAIN_UP
	return fltAway < FLT_ROOF_NEAR and fltOver > -FLT_ROOF_UNDER and fltOver < FLT_ROOF_OVER


func _drop(objStop: CityAddresses.Address) -> void:
	var bolHeading: bool = nodWaypoint.target() == objStop
	objPlan.arrStops.erase(objStop)
	intDone += 1
	nodDelivery.thank(objStop.intPeople, objPlan.resMission.intPay)
	print("[VehicleMissions] %s: %d of %d" % [objPlan.resMission.strId, intDone, _all()])
	if objPlan.arrStops.is_empty():
		_finish()
		return
	nodPlayer.say("Pizza %d of %d is there.  +%d credits" % [intDone, _all(), objPlan.resMission.intPay], 4.0)
	# The nearest of the others next.
	var vc3At: Vector3 = nodPlayer.where()
	_sort(objPlan.arrStops, nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z))
	if bolHeading or nodWaypoint.target() == null:
		_head_on()
	changed.emit()


func _head_on() -> void:
	nodWaypoint.go_to(target())


## The last pizza is there, or the time is up.
func _finish() -> void:
	var intVehicle: int = objPlan.resMission.intVehicle
	var strVehicle: String = CityPlayer.STR_NAMES[intVehicle]
	if intDone < enough():
		_over("Time's up: %d of %d there. The %s goes back this time" % [intDone, _all(), strVehicle])
		return
	objKit.arrLent.erase(intVehicle)
	objKit.arrVehicles.append(intVehicle)
	print("[VehicleMissions] Earned the %s" % strVehicle)
	_over("Well done: the %s is yours to keep, in the colours of the %s!" % [strVehicle, CityFactions.STR_NAMES[objPlan.resMission.intFaction]])


func _over(strSay: String) -> void:
	var bolWasGoing: bool = intState != State.OFFERED
	if intState == State.RUN and nodWaypoint.target() != null and (nodWaypoint.target() == objPlan.objDown or objPlan.arrStops.has(nodWaypoint.target())):
		nodWaypoint.clear()
	intState = State.NONE
	objPlan = null
	intDone = 0
	if strSay != "":
		nodPlayer.say(strSay, 8.0)
	if bolWasGoing:
		nodDelivery._head_on()
	changed.emit()


# ---------------------------------------------------------------- finding the stops

func _start(resMission: VehicleMission, objEvent: NewsEvent) -> void:
	arrTried.append(objEvent)
	var vc3At: Vector3 = nodPlayer.where()
	var fltX: float = nodHome.objHome.fltX if nodHome.objHome != null else nodOrigin.world_x(vc3At.x)
	var fltZ: float = nodHome.objHome.fltZ if nodHome.objHome != null else nodOrigin.world_z(vc3At.z)
	intTask = WorkerThreadPool.add_task(_work.bind(resMission, objEvent, CityWaypoint.ready_layouts(nodStreamer), fltX, fltZ, randi()), false, "Vehicle mission")


## On a worker thread: objFound is only read once the task is done. The event's place no longer changes.
func _work(resMission: VehicleMission, objEvent: NewsEvent, dicReady: Dictionary[Vector2i, CityCellData], fltX: float, fltZ: float, intRoll: int) -> void:
	var objOut: Plan = Plan.new()
	objOut.resMission = resMission
	objOut.objEvent = objEvent
	objOut.intWhere = resMission.intWhere
	var arrAll: Array[CityAddresses.Address] = []
	if objOut.intWhere == VehicleMission.Where.DRAINS:
		arrAll = _drains(objOut, dicReady)
		if arrAll.size() < resMission.intEnough:
			objOut.intWhere = VehicleMission.Where.DOORS
			objOut.objDown = null
	if objOut.intWhere == VehicleMission.Where.DOORS:
		arrAll = _doors(objOut, dicReady)
	elif objOut.intWhere == VehicleMission.Where.ROOFS:
		arrAll = _roofs(objOut, dicReady)
	var objRandom: RandomNumberGenerator = RandomNumberGenerator.new()
	objRandom.seed = intRoll
	# Their own people first, where there are any. A spread of them, no two side by side.
	for bolOwn: bool in [true, false]:
		var arrFrom: Array[CityAddresses.Address] = arrAll.duplicate()
		while not arrFrom.is_empty() and objOut.arrStops.size() < resMission.intStops:
			var objOne: CityAddresses.Address = arrFrom.pop_at(objRandom.randi() % arrFrom.size())
			if bolOwn and CityFactions.of_people(objOne.intPeople) != resMission.intFaction:
				continue
			if objOut.arrStops.all(func(objOther: CityAddresses.Address) -> bool:
					return Vector2(objOther.fltX - objOne.fltX, objOther.fltZ - objOne.fltZ).length() >= FLT_APART):
				objOut.arrStops.append(objOne)
	if objOut.arrStops.size() < resMission.intEnough:
		return
	# The time: there from the pizza place, and round them, always to the nearest.
	var fltFromX: float = fltX
	var fltFromZ: float = fltZ
	var fltFar: float = 0.0
	if objOut.objDown != null:
		fltFar = Vector2(objOut.objDown.fltX - fltX, objOut.objDown.fltZ - fltZ).length()
		fltFromX = objOut.objDown.fltX
		fltFromZ = objOut.objDown.fltZ
	var arrLeft: Array[CityAddresses.Address] = objOut.arrStops.duplicate()
	objOut.arrStops.clear()
	while not arrLeft.is_empty():
		_sort(arrLeft, fltFromX, fltFromZ)
		var objNext: CityAddresses.Address = arrLeft.pop_front()
		fltFar += Vector2(objNext.fltX - fltFromX, objNext.fltZ - fltFromZ).length()
		fltFromX = objNext.fltX
		fltFromZ = objNext.fltZ
		objOut.arrStops.append(objNext)
	objOut.fltLimit = fltFar * FLT_DETOUR / resMission.fltPace + float(objOut.arrStops.size()) * resMission.fltEach + resMission.fltExtra
	objFound = objOut


## Nearest first.
static func _sort(arrStops: Array[CityAddresses.Address], fltX: float, fltZ: float) -> void:
	arrStops.sort_custom(func(objA: CityAddresses.Address, objB: CityAddresses.Address) -> bool:
		return Vector2(objA.fltX - fltX, objA.fltZ - fltZ).length_squared() < Vector2(objB.fltX - fltX, objB.fltZ - fltZ).length_squared())


func _data(dicReady: Dictionary[Vector2i, CityCellData], vc2iCell: Vector2i) -> CityCellData:
	if not dicReady.has(vc2iCell):
		dicReady[vc2iCell] = objLayout.make_cell(vc2iCell)
	return dicReady[vc2iCell]


func _doors(objOut: Plan, dicReady: Dictionary[Vector2i, CityCellData]) -> Array[CityAddresses.Address]:
	var arrOut: Array[CityAddresses.Address] = []
	for vc2iCell: Vector2i in objOut.objEvent.arrCells:
		for objAddress: CityAddresses.Address in CityAddresses.of_cell(_data(dicReady, vc2iCell)):
			if not objAddress.bolPizza and objAddress.intLotType != CityCellData.LotType.KIOSK and _is_wet_enough(objOut.objEvent, objAddress):
				arrOut.append(objAddress)
	return arrOut


## In a flood, whether the jetski can get to the door: the water is deep enough in front of it.
static func _is_wet_enough(objEvent: NewsEvent, objAddress: CityAddresses.Address) -> bool:
	if not objEvent.resKind.bolFlood:
		return true
	var vc2Front: Vector2 = Vector2(objAddress.fltX - objEvent.fltBaseX, objAddress.fltZ - objEvent.fltBaseZ) + objAddress.vc2Out * FLT_FRONT
	return NewsFlood.share_at(objEvent, vc2Front) > 0.5


## The tallest towers there that aren't too tall, by the middle of their roofs.
func _roofs(objOut: Plan, dicReady: Dictionary[Vector2i, CityCellData]) -> Array[CityAddresses.Address]:
	var arrTall: Array[CityAddresses.Address] = []
	for vc2iCell: Vector2i in objOut.objEvent.arrCells:
		var objData: CityCellData = _data(dicReady, vc2iCell)
		for objBlock: CityCellData.Block in objData.arrBlocks:
			for objLot: CityCellData.Lot in objBlock.arrLots:
				if objLot.strAddress == "" or not CityAddresses.has_building(objLot) or objLot.fltHeight > objOut.resMission.fltTallest or objLot.intLandmark >= 0:
					continue
				var vc2Mid: Vector2 = CityGeom.centroid(objLot.pckPolygon)
				arrTall.append(_spot("The roof of %s" % objLot.strAddress, objData, vc2Mid, objLot.fltHeight, objLot.intPeople))
	arrTall.sort_custom(func(objA: CityAddresses.Address, objB: CityAddresses.Address) -> bool: return objA.fltRise > objB.fltRise)
	return arrTall.slice(0, objOut.resMission.intStops * 4)


## Spots in the tunnels near a way down, which goes into objOut; none where there are no drains.
func _drains(objOut: Plan, dicReady: Dictionary[Vector2i, CityCellData]) -> Array[CityAddresses.Address]:
	var arrOut: Array[CityAddresses.Address] = []
	if not objLayout.resSettings.bolSewers:
		return arrOut
	var objEvent: NewsEvent = objOut.objEvent
	var fltBest: float = INF
	var vc2iMiddle: Vector2i = objEvent.arrCells[0]
	var arrCells: Array[Vector2i] = []
	for intDz: int in range(-INT_DRAIN_REACH, INT_DRAIN_REACH + 1):
		for intDx: int in range(-INT_DRAIN_REACH, INT_DRAIN_REACH + 1):
			var vc2iCell: Vector2i = vc2iMiddle + Vector2i(intDx, intDz)
			if objLayout.cell_builds(vc2iCell) and _data(dicReady, vc2iCell).objSewer != null:
				arrCells.append(vc2iCell)
	for vc2iCell: Vector2i in arrCells:
		var objData: CityCellData = _data(dicReady, vc2iCell)
		for objEntrance: CitySewer.Entrance in objData.objSewer.arrEntrances:
			# The top of its ramp.
			var objDown: CityAddresses.Address = _spot("The way down to the drains", objData, objEntrance.at(-objEntrance.fltHalfLength, 0.0), 0.0, 0)
			var fltFar: float = Vector2(objDown.fltX - objEvent.fltX, objDown.fltZ - objEvent.fltZ).length()
			if fltFar < fltBest:
				fltBest = fltFar
				objOut.objDown = objDown
	if objOut.objDown == null:
		return arrOut
	var intPeople: int = CityFactions.ARR_OF_PEOPLE.find(objOut.resMission.intFaction)
	for vc2iCell: Vector2i in arrCells:
		var objData: CityCellData = _data(dicReady, vc2iCell)
		for objTube: CitySewer.Tube in objData.objSewer.arrTubes:
			if not objTube.bolDraw or objTube.length() < 24.0:
				continue
			var objSpot: CityAddresses.Address = _spot("The crew in the drains", objData, (objTube.vc2A + objTube.vc2B) * 0.5, 0.6 - CitySewer.FLT_FLOOR, intPeople)
			if Vector2(objSpot.fltX - objOut.objDown.fltX, objSpot.fltZ - objOut.objDown.fltZ).length() < FLT_DRAIN_FAR:
				arrOut.append(objSpot)
	return arrOut


static func _spot(strCalled: String, objData: CityCellData, vc2At: Vector2, fltRise: float, intPeople: int) -> CityAddresses.Address:
	var objOut: CityAddresses.Address = CityAddresses.Address.new()
	objOut.strAddress = strCalled
	objOut.vc2iCell = objData.vc2iCell
	objOut.fltX = objData.fltOriginX + vc2At.x
	objOut.fltZ = objData.fltOriginZ + vc2At.y
	objOut.vc2Out = Vector2.ZERO
	objOut.fltRise = fltRise
	objOut.intPeople = intPeople
	return objOut


func _show(objNew: Plan) -> void:
	if objNew == null:
		return
	if intState != State.NONE or not objNew.objEvent.is_on() or nodClock.bolWaiting or nodClock.shift_left() < objNew.fltLimit * 0.5 + 60.0:
		return
	objPlan = objNew
	intState = State.OFFERED
	print("[VehicleMissions] %s in %s: %d stops, %s, %s" % [objNew.resMission.strId, objNew.objEvent.strPlace, objNew.arrStops.size(), DeliveryOrder.time_text(objNew.fltLimit),
		VehicleMission.Where.keys()[objNew.intWhere]])
	nodPlayer.say("The %s have a mission for you on your phone (%s, Orders)" % [CityFactions.STR_NAMES[objNew.resMission.intFaction], GameSettings.prompt_text("city_phone")], 8.0)
	changed.emit()


func _exit_tree() -> void:
	if intTask >= 0:
		WorkerThreadPool.wait_for_task_completion(intTask)
		intTask = -1
