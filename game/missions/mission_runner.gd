class_name MissionRunner
extends Node
## Runs the jobs of the missions (Mission): finds one you could have now, offers it on the phone's Orders app, and once you say yes
## sees it through: fetching what there is to fetch, the vehicle that is lent to you, the stops or the things to knock about, the time,
## what your crashes do to what you carry, and the reward. If it goes wrong it can come round again another time.
##
## World has two: one for the jobs that come with the news (Mission.Comes.NEWS and WITH_NEWS), and one for those that come by phone
## (PHONE), so you can have one of each at a time. Where a job happens is found on a worker thread.
##
## The news a job belongs to stays on for as long as you are at it. What a job by itself changes in the city, and the area it is in, are
## an event of their own in the news (CityNews.begin) from when you say yes until it is over.
##
## A mission for a whole shift (Mission.Comes.SHIFT) comes by phone too, as the shift begins. Its parts are missions of their own, all of them
## found before you are asked, and run one after another as any job, but with the shift's clock for all of them: objPlan is the part at
## hand, resWhole the whole of it. While it is on nobody else asks you for anything.
##
## Others ask vehicle_damage_times() and caused_times() what a crash does while a job is on, and is_wrecking() whether you flatten what you hit.

## Something about it has changed.
signal changed
## Something was wanted (start), and there was no place for it.
signal nowhere

## OFFERED: asked, not answered. FETCH: on the way to what you have to pick up. RUN: under way.
enum State { NONE, OFFERED, FETCH, RUN }

## How near a roof's middle you have to pass, metres, and how far under and over its top.
const FLT_ROOF_NEAR: float = 38.0
const FLT_ROOF_UNDER: float = 12.0
const FLT_ROOF_OVER: float = 55.0
## The same for a spot in the drains.
const FLT_DRAIN_NEAR: float = 6.0
const FLT_DRAIN_UP: float = 5.0
## The same for a guard on a wall or at its gate, and how high over the street you have to be to be on your way along the top.
const FLT_GUARD_NEAR: float = 7.0
const FLT_GUARD_UP: float = 4.0
const FLT_ON_WALL: float = 15.0
## One of this many of the nearest gates is picked.
const INT_GATES: int = 3
## Stops are no closer together than this, metres.
const FLT_APART: float = 60.0
## The way by road is about this much longer than the straight line.
const FLT_DETOUR: float = 1.4
## The water is looked at this far out from a door, metres.
const FLT_FRONT: float = 7.0
## Drain stops are within this far of the way down, and the way down within this many districts.
const FLT_DRAIN_FAR: float = 400.0
const INT_DRAIN_REACH: int = 2
## This many random spots are tried for a door, and this many times a whole job, or all the jobs of a whole shift, which has to fit in it.
const INT_TRIES: int = 60
const INT_JOB_TRIES: int = 3
const INT_WHOLE_TRIES: int = 8
const FLT_LOOK: float = 1.0
## Seconds until it is tried again where there was nowhere for a job.
const FLT_NONE: float = 45.0
## A job isn't offered with less of the shift left than this, seconds.
const FLT_SHIFT_LEAST: float = 240.0
## This many seconds more to fetch something, and a job's news lasts this much longer than its time.
const FLT_FETCH_MORE: float = 30.0
const FLT_AFTER: float = 30.0
## One of this many of the nearest villages is picked. A door is this far in front of a house's middle, and where a village has to be made
## up for by doors in the city they are within this far of the first, metres.
const INT_VILLAGES: int = 2
const FLT_HOUSE_FRONT: float = 5.0
const FLT_TOGETHER: float = 400.0
## This many of the nearest graveyards are looked at for one with a mausoleum and enough tombs.
const INT_GRAVEYARDS: int = 2
## Touches lighter than a crash hurt what you carry this much, percent, for each metre a second that stopped you, up to that many; only
## with a Mission.fltCargoDamage over 1, and no more often than this, seconds.
const FLT_TOUCH: float = 1.0
const FLT_TOUCH_MOST: float = 3.0
const FLT_TOUCH_REST: float = 0.4
## The same car isn't knocked twice in this time, seconds.
const FLT_KNOCK_REST: float = 0.4


## What the worker found.
class Plan:
	extends RefCounted
	var resMission: Mission
	## Whose job it is (CityFactions.Faction), or -1, and the trinket it brings (CourierTrinkets).
	var intAsker: int = Mission.INT_NOBODY
	var strTrinket: String = ""
	## The news it came with, or null; what it changes by itself, or null; and the area it happens in: one of those, or one that only
	## marks it on the map.
	var objNews: NewsEvent = null
	var objOwn: NewsEvent = null
	var objArea: NewsEvent = null
	var strPlace: String = ""
	## Whose door it is fetched from, or null for the pizza place, or for nothing to fetch.
	var objFrom: CityAddresses.Address = null
	var arrStops: Array[CityAddresses.Address] = []
	## The stop that has to wait until the others are done, also in arrStops, always at its end; or null.
	var objLast: CityAddresses.Address = null
	## Where the stops are after all (Mission.Where), and for the drains the way down to them, for the guards the way up.
	var intWhere: int = Mission.Where.NEAR
	var objDown: CityAddresses.Address = null
	## The middle of the area, to head for.
	var objMiddle: CityAddresses.Address = null
	## Seconds to fetch it, and for the rest.
	var fltFetch: float = 0.0
	var fltLimit: float = 0.0
	## In the first part of a mission for a whole shift: that mission, and the parts after this one.
	var resWhole: Mission = null
	var arrAfter: Array[Plan] = []


	## Seconds for all of it.
	func time_needed() -> float:
		return arrAfter.reduce(func(fltSum: float, objPart: Plan) -> float: return fltSum + objPart.fltFetch + objPart.fltLimit, fltFetch + fltLimit)


## What the worker needs to know, taken down before it starts.
class Search:
	extends RefCounted
	var objPlace: NewsPlace
	var dicReady: Dictionary[Vector2i, CityCellData] = {}
	var dicDoors: Dictionary[Vector2i, Array] = {}
	var objRandom: RandomNumberGenerator = RandomNumberGenerator.new()
	## Your pizza place, and where you are.
	var arrHome: Array[float] = [0.0, 0.0]
	var arrYou: Array[float] = [0.0, 0.0]
	## Who likes you well enough to ask, for a mission anybody can ask for: by faction. And the trinkets you have.
	var arrLiked: Array[int] = []
	var arrTrusted: Array[int] = []
	var arrDisliked: Array[int] = []
	var arrEarned: Array[String] = []
	## The doors on the massive blimps, nearest to your pizza place first. They go on moving.
	var arrBlimps: Array[CityAddresses.Address] = []
	## The desert pizza parlor, or null.
	var objParlor: CityAddresses.Address = null
	## Seconds left of the shift.
	var fltShift: float = INF


## Those with a job under way.
static var arrRunning: Array[MissionRunner] = []
## The one with a mission for a whole shift under way, or null.
static var nodWhole: MissionRunner = null
## All there are.
static var arrRunners: Array[MissionRunner] = []

var resSettings: MissionSettings
## Its jobs come by phone, not with the news.
var bolPhone: bool = false
var arrMissions: Array[Mission] = []
## The parts of those for a whole shift, by id.
var dicParts: Dictionary[String, Mission] = {}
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
var nodWeather: CityWeather

var intState: int = State.NONE
var objPlan: Plan = null
## The mission for a whole shift that is asked or under way, or null; the parts still to come, and which one this is (0: the first).
var resWhole: Mission = null
var arrAfter: Array[Plan] = []
var intPart: int = 0
## Seconds left of what is going on now.
var fltLeft: float = 0.0
## How many are there, or have been knocked about, and how whole what you carry is, percent.
var intDone: int = 0
## WRECK: the damage so far, credits.
var intBill: int = 0
var fltWhole: float = 100.0
## You have found the way down to the drains, or the area.
var bolThere: bool = false
var bolToldFull: bool = false
## You have been told that the last stop has to wait.
var bolToldLast: bool = false
## The vehicle this has lent you, or Mission.INT_NO_VEHICLE.
var intLent: int = Mission.INT_NO_VEHICLE
## Lent for a part before this one, and you are still on it.
var arrGoingBack: Array[int] = []
## It goes on crushing cars until it is given back, job or no job.
var bolLentCrushes: bool = false
var fltTouch: float = 0.0
var fltKnock: float = 0.0
## The events that have had their job, whatever came of it.
var arrTried: Array[NewsEvent] = []
var fltLook: float = 0.0
## Seconds of play until somebody phones.
var fltNext: float = 0.0
## The shift that has been looked at for news: night, shift. And by phone, for a mission for all of it.
var vc2iAsked: Vector2i = Vector2i(-1, -1)
var intTask: int = -1
## Only read once the task is done.
var objFound: Plan = null


func setup(resNewSettings: MissionSettings, bolByPhone: bool, nodDeliveryIn: CityDelivery, nodWearIn: VehicleWear, nodWeatherIn: CityWeather) -> void:
	resSettings = resNewSettings
	bolPhone = bolByPhone
	nodDelivery = nodDeliveryIn
	nodWear = nodWearIn
	nodWeather = nodWeatherIn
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
	for resMission: Mission in MissionLibrary.all():
		if resMission.intComes == Mission.Comes.PART:
			dicParts[resMission.strId] = resMission
			continue
		if (resMission.intComes == Mission.Comes.PHONE or resMission.is_whole()) != bolPhone or not resMission.has_job():
			continue
		arrMissions.append(resMission)
		if resMission.intKeep != Mission.INT_NO_VEHICLE and resMission.strHow != "" and resMission.bolOn:
			objKit.dicHow[resMission.intKeep] = resMission.strHow
	arrRunners.append(self)
	nodWear.crashed.connect(_on_crashed)
	nodWear.bumped.connect(_on_touched)
	nodPlayer.knocked.connect(_on_touched)
	nodClock.shift_started.connect(func(_intShift: int) -> void: _wait(resSettings.vc2FirstMinutes))
	_wait(resSettings.vc2FirstMinutes)


## What you knock about counts, for a job that asks for it.
func watch(nodTraffic: CityTraffic, nodThings: StreetThings) -> void:
	nodTraffic.you_hit.connect(func(objHit: VehicleHit) -> void:
		if fltKnock <= 0.0:
			fltKnock = FLT_KNOCK_REST
			_count_knock()
			if objHit.fltHardness > 0.0: # Leaning on a bus dents nothing.
				_count_damage(WreckSettings.load_shared().intDent))
	nodThings.knocked_over.connect(func(_vc3At: Vector3, _vc3Speed: Vector3) -> void: _count_knock())
	# Whatever else is wrecked has been knocked over as well.
	nodTraffic.you_wrecked.connect(func(_vc3At: Vector3, _vc3Speed: Vector3, intPrice: int) -> void:
		_count_knock()
		_count_damage(intPrice))
	nodThings.wrecked.connect(func(_vc3At: Vector3, _vc3Speed: Vector3, intPrice: int, bolCar: bool) -> void:
		if bolCar:
			_count_knock()
		_count_damage(intPrice))


func _wait(vc2Minutes: Vector2) -> void:
	fltNext = randf_range(vc2Minutes.x, vc2Minutes.y) * 60.0


# ---------------------------------------------------------------- what others ask

## The damage your vehicle takes just now, as times the usual (VehicleWear).
static func vehicle_damage_times() -> float:
	var fltOut: float = 1.0
	for nodRunner: MissionRunner in arrRunning:
		fltOut *= nodRunner.objPlan.resMission.fltVehicleDamage
	return fltOut


## The damage you do, as times the usual (CityTraffic, StreetThings).
static func caused_times() -> float:
	var fltOut: float = 1.0
	for nodRunner: MissionRunner in arrRunning:
		fltOut *= nodRunner.objPlan.resMission.fltCaused
	return fltOut


## Whether you drive something just now that flattens cars and tears things off the pavement (CityTraffic, StreetThings).
static func is_wrecking() -> bool:
	return arrRunners.any(func(nodRunner: MissionRunner) -> bool: return nodRunner._crushes_now())


func _crushes_now() -> bool:
	if nodPlayer == null or not nodPlayer.is_driving():
		return false
	if intLent != Mission.INT_NO_VEHICLE and nodPlayer.intMode == intLent:
		return bolLentCrushes
	return intState == State.RUN and objPlan.resMission.crushes() and _may_count()


## Something is being asked or done.
func is_busy() -> bool:
	return intState != State.NONE


func title() -> String:
	var resFrom: Mission = resWhole if resWhole != null else objPlan.resMission
	return _fill(resFrom.strJobTitle if resFrom.strJobTitle != "" else resFrom.strShort)


## What they say, or where things stand.
func words() -> String:
	var resMission: Mission = objPlan.resMission
	if resWhole != null and intState == State.OFFERED:
		return _fill(resWhole.strAsk)
	if intState == State.RUN and is_last_left() and resMission.strLast != "":
		return _fill(resMission.strLast)
	if intState == State.RUN and resMission.strLoaded != "":
		return _fill(resMission.strLoaded)
	if intState == State.FETCH and resMission.intPickup == Mission.Pickup.PIZZA_PLACE and resWhole == null:
		return "Pick up %s at your pizza place." % _what()
	return _fill(resMission.strAsk)


## Whether all that is left is the stop that had to wait.
func is_last_left() -> bool:
	return objPlan.objLast != null and intDone > 0 and objPlan.arrStops.size() == 1


## What it takes, in a line or two.
func terms() -> String:
	if intState != State.OFFERED:
		return line()
	if resWhole != null:
		return "It takes the whole shift: %d jobs, one after another, all done before it ends. For you: %s." % [arrAfter.size() + 1,
			resWhole.reward_text(false, objKit.dicMisses.get(resWhole.strId, 0) if objKit != null else 0)]
	var resMission: Mission = objPlan.resMission
	var arrOut: Array[String] = []
	var intAll: int = objPlan.arrStops.size()
	if resMission.is_rampage():
		if resMission.intJob == Mission.Job.WRECK:
			arrOut.append("Do %s credits of damage in %s, in %s." % [thousands(resMission.intBill), objPlan.strPlace, DeliveryOrder.time_text(objPlan.fltLimit)])
		else:
			arrOut.append("Knock %d cars and street things about in %s, in %s." % [resMission.intKnocks, objPlan.strPlace, DeliveryOrder.time_text(objPlan.fltLimit)])
		if resMission.intPickup != Mission.Pickup.NOTHING:
			arrOut.append("Come to %s first." % _pickup_text())
	else:
		var bolOne: bool = intAll * resMission.intAtEach == 1
		var strTo: String = "take %s on from there" % ("it" if bolOne else "them") if intAll == 1 else "take %s to each of %d places" % ["one" if resMission.intAtEach == 1 else str(resMission.intAtEach), intAll]
		if resMission.intPickup == Mission.Pickup.NOTHING:
			arrOut.append("Take %s to %s, in %s." % [resMission.cargo_text(intAll), objPlan.arrStops[0].strAddress if intAll == 1 else "%d places" % intAll,
				DeliveryOrder.time_text(objPlan.fltLimit)])
		else:
			arrOut.append("Fetch %s from %s and %s: %s once you have %s." % ["the %s" % resMission.strOne if bolOne else resMission.cargo_text(intAll), _pickup_text(), strTo,
				DeliveryOrder.time_text(objPlan.fltLimit), "it" if bolOne else "them"])
		if objPlan.objLast != null and intAll > 1:
			arrOut.append("%s comes last." % objPlan.objLast.strAddress.get_slice(",", 0))
		if enough() < intAll:
			arrOut.append(("%d there in time is enough." if resMission.intAtEach == 1 else "%d of the places in time is enough.") % enough())
	arrOut.append_array(resMission.risk_lines())
	arrOut.append("For you: %s." % resMission.reward_text(false))
	return " ".join(arrOut)


func _pickup_text() -> String:
	return objPlan.objFrom.strAddress if objPlan.objFrom != null else "your pizza place"


## What you fetch: "the wedding cake", "their 4 pizzas".
func _what() -> String:
	var resMission: Mission = objPlan.resMission
	if resMission.is_rampage():
		return "the %s" % resMission.lent_name() if resMission.lends() else "what they have for you"
	return "the %s" % resMission.strOne if objPlan.arrStops.size() * resMission.intAtEach == 1 else "their %s" % resMission.cargo_text(objPlan.arrStops.size())


## One line under the orders while you drive, or "".
func line() -> String:
	var strLeft: String = "%s left" % DeliveryOrder.time_text(fltLeft)
	if resWhole != null and intState != State.OFFERED:
		return "Job %d of %d.  %s" % [intPart + 1, intPart + arrAfter.size() + 1, _line_now(strLeft)]
	return _line_now(strLeft)


func _line_now(strLeft: String) -> String:
	match intState:
		State.OFFERED:
			return "%s: see your phone" % (title() if bolPhone else "Mission")
		State.FETCH:
			return "Fetch %s:  %s" % [_what(), strLeft]
		State.RUN:
			var resMission: Mission = objPlan.resMission
			if resMission.is_rampage():
				var strOnly: String = "" if _is_inside() else " (only in %s)" % objPlan.strPlace
				if resMission.intJob == Mission.Job.WRECK:
					return "Damage: %s of %s credits%s,  %s" % [thousands(intBill), thousands(resMission.intBill), strOnly, strLeft]
				return "%d of %d knocked about%s,  %s" % [intDone, resMission.intKnocks, strOnly, strLeft]
			var strWhole: String = "  ·  %.0f%% whole" % fltWhole if resMission.fltCargoDamage > 0.0 else ""
			if _all() == 1:
				return "%s:  %s%s" % [resMission.strOne.left(1).to_upper() + resMission.strOne.substr(1) if resMission.intAtEach == 1 else resMission.cargo_text(1), strLeft, strWhole]
			return "Mission: %d of %d there%s,  %s%s" % [intDone, _all(), " (%d needed)" % enough() if enough() < _all() else "", strLeft, strWhole]
	return ""


## Where you have to go now; null once you are in the area.
func target() -> CityAddresses.Address:
	if objPlan == null:
		return null
	if intState != State.RUN:
		return objPlan.objFrom if objPlan.objFrom != null or objPlan.resMission.intPickup == Mission.Pickup.NOTHING else nodHome.objHome
	if objPlan.resMission.is_rampage():
		return null if bolThere else objPlan.objMiddle
	if objPlan.objDown != null and not bolThere and (objPlan.intWhere != Mission.Where.GUARDS or (not objPlan.arrStops.is_empty() and objPlan.arrStops[0].fltRise > FLT_ON_WALL)):
		return objPlan.objDown
	return objPlan.arrStops[0] if not objPlan.arrStops.is_empty() else null


## 12500 as "12,500".
static func thousands(intNumber: int) -> String:
	@warning_ignore("integer_division")
	return str(intNumber) if intNumber < 1000 else "%s,%03d" % [thousands(intNumber / 1000), intNumber % 1000]


## Whether the job is done.
func _is_enough() -> bool:
	return intBill >= objPlan.resMission.intBill if objPlan.resMission.intJob == Mission.Job.WRECK else intDone >= enough()


## How many have to be there in time.
func enough() -> int:
	if resWhole != null and objPlan.resMission.intJob == Mission.Job.DELIVER: # They all count.
		return _all()
	return objPlan.resMission.intKnocks if objPlan.resMission.is_rampage() else mini(objPlan.resMission.intEnough, _all())


func _all() -> int:
	return intDone + objPlan.arrStops.size()


func _fill(strText: String) -> String:
	return strText.format({"place": objPlan.strPlace, "who": "somebody" if objPlan.intAsker < 0 else CityFactions.STR_NAMES[objPlan.intAsker].to_lower()})


# ---------------------------------------------------------------- yes and no

func accept() -> void:
	if intState != State.OFFERED:
		return
	if resWhole != null:
		nodWhole = self
		print("[MissionRunner] %s: %d jobs" % [resWhole.strId, arrAfter.size() + 1])
	_set_out()


## On the way to fetch what the job at hand is about, or to do it at once if there is nothing to fetch.
func _set_out(strFirst: String = "") -> void:
	var fltAll: float = (objPlan.fltFetch + objPlan.fltLimit if resWhole == null else nodClock.shift_left()) + FLT_AFTER
	if objPlan.objNews != null:
		# The news goes on until this is over.
		objPlan.objNews.fltTo = maxf(objPlan.objNews.fltTo, nodNews.now() + fltAll)
	for objEvent: NewsEvent in _own_events():
		if not nodNews.arrEvents.has(objEvent):
			nodNews.begin(objEvent, fltAll)
	if objPlan.resMission.intPickup == Mission.Pickup.NOTHING:
		_load()
		return
	intState = State.FETCH
	fltLeft = objPlan.fltFetch if resWhole == null else nodClock.shift_left()
	if objPlan.objFrom != null:
		nodWaypoint.go_to(objPlan.objFrom)
	elif nodHome.objHome != null:
		nodHome.go_home()
	nodPlayer.say("%sFetch %s from %s" % [strFirst, _what(), _pickup_text()], 6.0 if strFirst == "" else 9.0)
	changed.emit()


## No thanks, or giving up.
func refuse() -> void:
	if intState != State.NONE:
		_over("" if intState == State.OFFERED else "Given up: %s" % title())


## The next shift is about to begin: what isn't done by now isn't done, but for a parcel that needs nothing else.
func end_shift() -> void:
	if intState != State.NONE and (not bolPhone or resWhole != null or objPlan.resMission.lends() or objPlan.objArea != null or objPlan.objOwn != null):
		_over("")
	if intState == State.NONE:
		_take_back(true)


## The events that are only there for this job.
func _own_events() -> Array[NewsEvent]:
	var arrOut: Array[NewsEvent] = []
	if objPlan.objOwn != null:
		arrOut.append(objPlan.objOwn)
	if objPlan.objArea != null and objPlan.objArea != objPlan.objNews and objPlan.objArea != objPlan.objOwn:
		arrOut.append(objPlan.objArea)
	return arrOut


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
	fltTouch -= fltDelta
	fltKnock -= fltDelta
	if intState != State.NONE:
		fltLeft -= fltDelta
		if resWhole != null and intState != State.OFFERED:
			fltLeft = nodClock.shift_left() if not nodClock.bolWaiting else -1.0
	_see_off()
	match intState:
		State.NONE:
			_take_back(false)
			fltLook -= fltDelta
			fltNext -= fltDelta
			if fltLook <= 0.0:
				fltLook = FLT_LOOK
				_look()
		State.OFFERED:
			if fltLeft < 0.0 or (objPlan.objNews != null and not objPlan.objNews.is_on()) or ((not bolPhone or resWhole != null) and nodClock.bolWaiting):
				_over("")
		State.FETCH:
			if resWhole != null and intLent != objPlan.resMission.intLend:
				_take_back(false)
			if fltLeft < 0.0:
				_over("Too late: they have sent somebody else" if resWhole == null else _shift_gone())
			elif (nodDelivery.is_handing_over(objPlan.objFrom) if objPlan.objFrom != null else nodDelivery.at_counter() or nodHome.objHome == null) and _has_room():
				_load()
		State.RUN:
			_run()


## What was lent for a part before this one goes back once you are off it.
func _see_off() -> void:
	for intWhich: int in arrGoingBack.duplicate():
		if nodPlayer.intMode == intWhich or nodPlayer.is_on_blimp():
			continue
		arrGoingBack.erase(intWhich)
		if objKit.owns(intWhich):
			continue # Lent again since.
		objKit.unpaint(intWhich)
		nodPlayer._put_away(intWhich)


## A lent vehicle goes back once you are off it, or at once; but not while you need it to get down from a massive blimp.
func _take_back(bolNow: bool) -> void:
	if intLent == Mission.INT_NO_VEHICLE or ((nodPlayer.intMode == intLent or nodPlayer.is_on_blimp()) and not bolNow):
		return
	objKit.arrLent.erase(intLent)
	if nodPlayer.intMode != intLent:
		if not objKit.arrVehicles.has(intLent):
			objKit.unpaint(intLent)
		nodPlayer._put_away(intLent)
		intLent = Mission.INT_NO_VEHICLE
		bolLentCrushes = false


## Room among your pizzas for what it takes, on the vehicle that is lent for it if there is one.
func _has_room() -> bool:
	var resMission: Mission = objPlan.resMission
	var intNeeds: int = resMission.units_needed(objPlan.arrStops.size())
	var intRoom: int = maxi(objKit.room(), resMission.lent_room(objKit.resBox))
	if intNeeds == 0 or nodDelivery.units() + intNeeds <= intRoom:
		return true
	if not bolToldFull:
		bolToldFull = true
		nodPlayer.say("No room for %s: it needs %d of the %d units you have, and you carry %d. Deliver those first" % [_what(), intNeeds, intRoom, nodDelivery.units()], 7.0)
	return false


func _load() -> void:
	var resMission: Mission = objPlan.resMission
	intState = State.RUN
	fltLeft = objPlan.fltLimit
	fltWhole = 100.0
	bolThere = false
	arrRunning.append(self)
	nodDelivery.intJobUnits += resMission.units_needed(objPlan.arrStops.size())
	if resWhole != null:
		fltLeft = nodClock.shift_left()
		if intLent != Mission.INT_NO_VEHICLE and intLent != resMission.intLend:
			objKit.arrLent.erase(intLent)
			arrGoingBack.append(intLent)
			intLent = Mission.INT_NO_VEHICLE
	# Trying it out, everything is there anyway, but it should be as it will be.
	if resMission.lends() and intLent != resMission.intLend and (MissionTry.is_on() or not objKit.owns(resMission.intLend)):
		_lend()
	bolLentCrushes = resMission.crushes() # Also on one that is still there from the part before.
	var strSay: String = words()
	if resMission.strLoaded == "" and resMission.intJob == Mission.Job.DELIVER:
		strSay = "You have %s. Take it to %s%s" % [_what(), objPlan.arrStops[0].strAddress, " in one piece" if resMission.fltCargoDamage > 0.0 else ""] if objPlan.arrStops.size() == 1 \
			else "You have %s. Take them round" % _what()
	nodPlayer.say(strSay, 9.0)
	print("[MissionRunner] %s: under way, %s" % [resMission.strId, DeliveryOrder.time_text(fltLeft)])
	_head_on()
	changed.emit()


func _lend() -> void:
	var resMission: Mission = objPlan.resMission
	intLent = resMission.intLend
	if intLent == CityPlayer.Mode.LENT:
		nodPlayer.lend(resMission.lent_recipe())
	objKit.arrLent.append(intLent)
	if objPlan.intAsker >= 0:
		objKit.paint(intLent, objPlan.intAsker)
	else:
		objKit.dicLiveries.erase(intLent)
	nodPlayer.wear_liveries()
	nodPlayer.wear_stripes()
	nodWear.fill(intLent, 1.0)
	nodWear.mend(intLent, 100.0)


func _run() -> void:
	if fltLeft < 0.0:
		if resWhole != null:
			_over(_shift_gone())
		else:
			_finish()
		return
	if objPlan.resMission.is_rampage():
		if not bolThere and _is_inside():
			bolThere = true
			if nodWaypoint.target() == objPlan.objMiddle:
				nodWaypoint.clear()
			nodPlayer.say("You are in %s: this is the place" % objPlan.strPlace, 5.0)
			changed.emit()
		return
	if objPlan.objDown != null and not bolThere and (_depth() < -FLT_ON_WALL if objPlan.intWhere == Mission.Where.GUARDS else _depth() > CityPlayer.FLT_UNDERGROUND):
		bolThere = true
		_head_on()
	for objStop: CityAddresses.Address in objPlan.arrStops:
		if not _is_at(objStop):
			continue
		if objStop != objPlan.objLast or objPlan.arrStops.size() == 1:
			_drop(objStop)
			return
		if not bolToldLast:
			bolToldLast = true
			nodPlayer.say("%s comes last: the others first" % objStop.strAddress.get_slice(",", 0), 5.0)


## Where you are in the world, x and z.
func _here() -> Array[float]:
	var vc3At: Vector3 = nodPlayer.where()
	return [nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z)]


func _is_inside() -> bool:
	return objPlan.objArea == null or objPlan.objArea.is_inside(_here()[0], _here()[1])


## How far under the street you are, metres.
func _depth() -> float:
	return CityGen.ground_height(_here()[0], _here()[1]) - nodPlayer.where().y


## Whether you are there, with the vehicle lent for it if it has to be that one.
func _is_at(objStop: CityAddresses.Address) -> bool:
	if not nodPlayer.bolPlaying or nodPlayer.bolWaiting or not _is_on_it():
		return false
	if [Mission.Where.AREA, Mission.Where.NEAR, Mission.Where.GRAVEYARD, Mission.Where.PARLOR, Mission.Where.HOMESTEADS].has(objPlan.intWhere):
		return nodDelivery.is_handing_over(objStop)
	if objPlan.intWhere == Mission.Where.BLIMP:
		return nodPlayer.nodDeck != null and nodPlayer.nodDeck.is_at_door(objStop)
	var fltAway: float = Vector2(_here()[0] - objStop.fltX, _here()[1] - objStop.fltZ).length()
	var fltOver: float = nodPlayer.where().y - CityGen.ground_height(objStop.fltX, objStop.fltZ) - objStop.fltRise
	if objPlan.intWhere == Mission.Where.DRAINS:
		return fltAway < FLT_DRAIN_NEAR and absf(fltOver) < FLT_DRAIN_UP
	if objPlan.intWhere == Mission.Where.GUARDS:
		return fltAway < FLT_GUARD_NEAR and absf(fltOver) < FLT_GUARD_UP
	return fltAway < FLT_ROOF_NEAR and fltOver > -FLT_ROOF_UNDER and fltOver < FLT_ROOF_OVER


## On the vehicle it asks for, or just off it.
func _is_on_it() -> bool:
	var intVehicle: int = objPlan.resMission.intLend
	return not objPlan.resMission.lends() or not objPlan.resMission.bolOnIt \
		or (objKit.intRiding == intVehicle and [intVehicle, int(CityPlayer.Mode.FOOT)].has(nodPlayer.intMode))


func _drop(objStop: CityAddresses.Address) -> void:
	var resMission: Mission = objPlan.resMission
	var bolHeading: bool = nodWaypoint.target() == objStop
	objPlan.arrStops.erase(objStop)
	intDone += 1
	nodDelivery.intJobUnits -= resMission.units_needed(1)
	if resMission.bolLikeStops:
		nodDelivery.thank(objStop.intPeople, resMission.intPay)
	else:
		nodDelivery.earn(resMission.intPay)
	print("[MissionRunner] %s: %d of %d" % [resMission.strId, intDone, _all()])
	if objPlan.arrStops.is_empty():
		if bolHeading:
			nodWaypoint.clear()
		_finish()
		return
	var strPay: String = ".  +%d credits" % resMission.intPay if resMission.intPay > 0 else ""
	nodPlayer.say("%s %d of %d is %s%s" % [resMission.strOne.left(1).to_upper() + resMission.strOne.substr(1) if resMission.intAtEach == 1 else "Place", intDone, _all(),
		"there" if resMission.intAtEach == 1 else "done", strPay], 4.0)
	if is_last_left() and resMission.strLast != "":
		nodPlayer.say(words(), 8.0)
	# The nearest of the others next.
	_sort(objPlan.arrStops, _here()[0], _here()[1])
	if objPlan.objLast != null:
		objPlan.arrStops.erase(objPlan.objLast)
		objPlan.arrStops.append(objPlan.objLast)
	if bolHeading or nodWaypoint.target() == null:
		_head_on()
	changed.emit()


## A car or something in the street has been knocked about by you.
func _count_knock() -> void:
	if intState != State.RUN or not objPlan.resMission.is_rampage() or not _is_inside() or not _may_count():
		return
	intDone += 1
	if objPlan.resMission.intPay > 0:
		nodDelivery.earn(objPlan.resMission.intPay)
	if objPlan.resMission.intJob == Mission.Job.KNOCK and intDone >= objPlan.resMission.intKnocks:
		_finish()


## Something is dented or wrecked, and this is what it costs.
func _count_damage(intPrice: int) -> void:
	if intState != State.RUN or objPlan.resMission.intJob != Mission.Job.WRECK or not _is_inside() or not _may_count():
		return
	intBill += intPrice
	if _is_enough():
		_finish()


## Whether you are on the vehicle that is lent for it, if it has to be that one.
func _may_count() -> bool:
	return not objPlan.resMission.lends() or not objPlan.resMission.bolOnIt or nodPlayer.intMode == objPlan.resMission.intLend


## A crash harms what you carry as much as it does a pizza, times the mission's own.
func _on_crashed(objHit: VehicleHit) -> void:
	var fltPercent: float = HitFeel.current().fltPizzaMost * objHit.fltHardness
	if intState == State.RUN and objPlan.resMission.fltCargoDamage > 1.0: # Never less than a mere touch.
		fltPercent = maxf(fltPercent, touch_from(objHit))
	_harm(fltPercent)


## You have fallen off a massive blimp, with all you carry.
func fell() -> void:
	_harm(1000.0)


## With something fragile the lightest touch does too.
func _on_touched(objHit: VehicleHit) -> void:
	if fltTouch <= 0.0 and objHit.fltHardness < HitFeel.FLT_CRASH and intState == State.RUN and objPlan.resMission.fltCargoDamage > 1.0:
		fltTouch = FLT_TOUCH_REST
		_harm(touch_from(objHit))


## What a touch takes off something fragile, percent, before its own times (CityDelivery asks too).
static func touch_from(objHit: VehicleHit) -> float:
	return FLT_TOUCH * minf(objHit.into(), FLT_TOUCH_MOST)


func _harm(fltPercent: float) -> void:
	if intState != State.RUN or objPlan.resMission.intJob != Mission.Job.DELIVER or objPlan.resMission.fltCargoDamage <= 0.0:
		return
	fltWhole = maxf(fltWhole - fltPercent * objPlan.resMission.fltCargoDamage, 0.0)
	if fltWhole < objPlan.resMission.fltWhole:
		var resMission: Mission = objPlan.resMission
		var bolOne: bool = objPlan.arrStops.size() * resMission.intAtEach == 1
		var strWhat: String = resMission.strOne if bolOne else resMission.strMany
		if resWhole != null and resMission.intPickup != Mission.Pickup.NOTHING:
			# There is time to fetch another, if you hurry.
			_let_go()
			_set_out("Broken! They have more. ")
			return
		_over("%s %s broken: nobody will want %s now" % [strWhat.left(1).to_upper() + strWhat.substr(1), "is" if bolOne else "are", "it" if bolOne else "them"])


func _head_on() -> void:
	if target() != null:
		nodWaypoint.go_to(target())


## All of it is done, or the time is up.
func _finish() -> void:
	var resMission: Mission = objPlan.resMission
	if not _is_enough():
		var strBack: String = ". The %s goes back%s" % [CityPlayer.name_of(intLent), " this time" if resMission.intKeep == intLent else ""] if intLent != Mission.INT_NO_VEHICLE else ""
		if resMission.intJob == Mission.Job.WRECK:
			_over("Time's up: %s of %s credits of damage%s" % [thousands(intBill), thousands(resMission.intBill), strBack])
			return
		_over("Time's up: %d of %d%s" % [intDone, resMission.intKnocks if resMission.is_rampage() else _all(), strBack])
		return
	print("[MissionRunner] %s: done" % resMission.strId)
	if resWhole != null and not arrAfter.is_empty():
		_next_part()
		return
	_over(_reward())


## The part at hand is done: on to the next.
func _next_part() -> void:
	var arrGot: Array[String] = _got(objPlan.resMission)
	var strDone: String = objPlan.resMission.strDone if objPlan.resMission.strDone != "" else "Done"
	var strSay: String = "%s%s. " % [_fill(strDone), ": %s" % ", ".join(arrGot) if not arrGot.is_empty() else ""]
	_let_go()
	_clear_up()
	objPlan = arrAfter.pop_front()
	intPart += 1
	intDone = 0
	intBill = 0
	bolToldFull = false
	bolToldLast = false
	_set_out(strSay)


func _shift_gone() -> String:
	return "The shift is over: %d of %d jobs done. They will ask again another time" % [intPart, intPart + arrAfter.size() + 1]


## Hands over what it brings, and says so.
func _reward() -> String:
	var resMission: Mission = objPlan.resMission
	var arrGot: Array[String] = _got(resMission)
	if resWhole != null:
		arrGot = _got(resWhole)
		resMission = resWhole
	var strSay: String = _fill(resMission.strDone) if resMission.strDone != "" else "Well done"
	return strSay if arrGot.is_empty() else "%s: %s" % [strSay, ", ".join(arrGot)]


## Hands over what a mission, a whole one or a part, brings at its end. In words.
func _got(resMission: Mission) -> Array[String]:
	var arrGot: Array[String] = []
	var intCredits: int = resMission.intBonus + (resMission.intPay if resMission.intJob == Mission.Job.DELIVER else resMission.intPay * intDone)
	if resMission.intBonus > 0:
		nodDelivery.earn(resMission.intBonus)
	if intCredits > 0:
		arrGot.append("+%d credits" % intCredits)
	if resMission.intStanding > 0 and objPlan.intAsker >= 0:
		arrGot.append("%s %s" % [CityFactions.STR_NAMES[objPlan.intAsker], CityFactions.signed(nodDelivery.like(objPlan.intAsker, resMission.intStanding))])
	if objPlan.strTrinket != "":
		objKit.objTrinkets.earn(objPlan.strTrinket)
		print("[MissionRunner] Earned %s" % objPlan.strTrinket)
		arrGot.append("%s. Wear it from your pizza place (phone, Trinkets)" % objKit.objTrinkets.name_of(objPlan.strTrinket))
	if resMission.bolOpensDesert:
		nodHome.objBases.open(ShiftBases.Base.DESERT)
		arrGot.append("%s is open to you on the start of a shift" % ShiftBases.STR_NAMES[ShiftBases.Base.DESERT])
	if resMission.intKeep != Mission.INT_NO_VEHICLE:
		var intMisses: int = objKit.dicMisses.get(resMission.strId, 0)
		if randf() < resMission.keep_chance(intMisses):
			objKit.dicMisses.erase(resMission.strId)
			arrGot.push_front(_keep(resMission.intKeep))
		else:
			objKit.dicMisses[resMission.strId] = intMisses + 1
			print("[MissionRunner] No %s this time" % CityPlayer.name_of(resMission.intKeep))
			arrGot.append("they hold on to the %s for now, but next time the chance is %.0f%%" % [CityPlayer.name_of(resMission.intKeep), resMission.keep_chance(intMisses + 1) * 100.0])
	return arrGot


func _keep(intVehicle: int) -> String:
	if intLent == intVehicle:
		intLent = Mission.INT_NO_VEHICLE
	var strYours: String = "your %s is" % CityPlayer.name_of(intVehicle) if objKit.arrVehicles.has(intVehicle) else "the %s is yours to keep," % CityPlayer.name_of(intVehicle)
	print("[MissionRunner] Earned the %s" % CityPlayer.name_of(intVehicle))
	objKit.earn(intVehicle, objPlan.intAsker)
	if objPlan.intAsker < 0:
		return "the %s is yours to keep" % CityPlayer.name_of(intVehicle)
	nodPlayer.wear_liveries()
	nodPlayer.wear_stripes()
	return "%s in the colours of the %s" % [strYours, CityFactions.STR_NAMES[objPlan.intAsker]]


## It is over, one way or another, and this is said about it.
func _over(strSay: String) -> void:
	var bolWasGoing: bool = intState != State.OFFERED
	_let_go()
	if bolWasGoing:
		_clear_up()
	if nodWhole == self:
		nodWhole = null
	intState = State.NONE
	objPlan = null
	resWhole = null
	arrAfter = []
	intPart = 0
	intDone = 0
	intBill = 0
	bolToldFull = false
	bolToldLast = false
	_wait(resSettings.vc2NextMinutes)
	if strSay != "":
		nodPlayer.say(strSay, 8.0)
	if bolWasGoing:
		nodDelivery._head_on()
	changed.emit()


## You no longer have what the job at hand is about.
func _let_go() -> void:
	if intState == State.RUN:
		nodDelivery.intJobUnits -= objPlan.resMission.units_needed(objPlan.arrStops.size())
	arrRunning.erase(self)


## The job at hand leaves nothing behind: its waypoint and its news go.
func _clear_up() -> void:
	var arrMine: Array[CityAddresses.Address] = objPlan.arrStops.duplicate()
	arrMine.append_array([objPlan.objFrom, objPlan.objDown, objPlan.objMiddle])
	if nodWaypoint.target() != null and arrMine.has(nodWaypoint.target()):
		nodWaypoint.clear()
	for objEvent: NewsEvent in _own_events():
		if nodNews.arrEvents.has(objEvent):
			nodNews.stop(objEvent)


# ---------------------------------------------------------------- which one

func _look() -> void:
	if MissionTry.is_on() or nodClock.bolWaiting or not nodPlayer.bolPlaying or intTask >= 0 or not nodStreamer.first_ring_ready():
		return
	if bolPhone:
		if vc2iAsked != _shift_now():
			vc2iAsked = _shift_now()
			if _ask_for_shift():
				return
		if fltNext <= 0.0 and nodClock.shift_left() > FLT_SHIFT_LEAST:
			look_now()
		return
	if not nodNews.bolPlanned:
		return
	for objEvent: NewsEvent in nodNews.going_on():
		if arrTried.has(objEvent) or objEvent.bolJob:
			continue
		var arrFor: Array[Mission] = arrMissions.filter(func(resMission: Mission) -> bool: return is_of(resMission, objEvent) and is_open(resMission))
		if not arrFor.is_empty():
			arrTried.append(objEvent)
			start([_pick(arrFor)], objEvent)
			return
	if vc2iAsked != _shift_now():
		vc2iAsked = _shift_now()
		ask_for_news()


func _shift_now() -> Vector2i:
	return Vector2i(nodClock.intNight, nodClock.intShift)


## The shift has just begun: perhaps somebody who trusts you wants all of it. True if one is being looked for.
func _ask_for_shift() -> bool:
	if nodClock.shift_left() < nodClock.resSettings.fltShiftMinutes * 60.0 - resSettings.fltWholeWithin * 60.0 or randf() >= resSettings.fltWholeShift:
		return false
	return ask_whole()


## Somebody asks for the whole shift now, if anybody could.
func ask_whole() -> bool:
	var arrOpen: Array[Mission] = arrMissions.filter(func(resMission: Mission) -> bool: return resMission.is_whole() and is_open(resMission))
	if intTask >= 0 or arrOpen.is_empty():
		return false
	start(_in_turn(arrOpen), null)
	return true


## Whether it comes with this news: its own, or one it waits for.
static func is_of(resMission: Mission, objEvent: NewsEvent) -> bool:
	return objEvent.resKind == resMission or (resMission.intComes == Mission.Comes.WITH_NEWS and resMission.arrNews.has(objEvent.resKind.strId))


## Whether you could have it now, news aside.
func is_open(resMission: Mission) -> bool:
	if not resMission.bolOn or resMission.fltWeight <= 0.0 or not is_wanted(resMission) or nodWhole != null:
		return false
	if resMission.intFaction >= 0 and objFactions.arrStanding[resMission.intFaction] < _least(resMission):
		return false
	if resMission.is_whole() and (resMission.arrParts.is_empty() or not resMission.arrParts.all(func(strId: String) -> bool: return dicParts.has(strId) and _is_part_open(dicParts[strId]))):
		return false
	# With what you ride now, or what it lends.
	if resMission.units_needed(resMission.intStops) > maxi(objKit.room(), resMission.lent_room(objKit.resBox)):
		return false
	if resMission.intComes == Mission.Comes.NEWS: # Its news has looked at the rest.
		return true
	# What it does to the city is for a quiet moment.
	if bolPhone and resMission.changes_city() and not nodNews.shown().is_empty():
		return false
	return resMission.is_hour(nodClock.hour()) and resMission.is_weather(nodWeather.kind_at(nodClock.share()))


## Whether you could do this part of a whole shift: with what you ride now, or what it lends.
func _is_part_open(resPart: Mission) -> bool:
	return is_wanted(resPart) and resPart.units_needed(resPart.intStops) <= maxi(objKit.room(), resPart.lent_room(objKit.resBox))


## Whether what it brings is still to be had, and what it lends is free.
func is_wanted(resMission: Mission) -> bool:
	if resMission.intJob == Mission.Job.DELIVER and resMission.intWhere == Mission.Where.GUARDS and not objLayout.objWalls.walled():
		return false # No walls, no guards.
	if resMission.intJob == Mission.Job.DELIVER and resMission.intWhere == Mission.Where.BLIMP and not _can_reach_blimp(resMission):
		return false
	if resMission.bolDesert != (nodHome.intBase == ShiftBases.Base.DESERT):
		return false # Somebody from elsewhere.
	if resMission.intJob == Mission.Job.DELIVER and resMission.intWhere == Mission.Where.PARLOR and not _can_reach_parlor():
		return false
	if resMission.bolOpensDesert and nodHome.objBases.opened(ShiftBases.Base.DESERT):
		return false
	if resMission.lends() and (objKit.arrLent.has(resMission.intLend) or nodPlayer.intMode == CityPlayer.Mode.LENT):
		return false
	if resMission.intKeep != Mission.INT_NO_VEHICLE and not objKit.can_earn(resMission.intKeep):
		return false
	var resTrinket: Trinket = objKit.objTrinkets.resSettings.by_id(resMission.strTrinket) if resMission.strTrinket != "" else null
	return resTrinket == null or resTrinket.bolOneEach or not objKit.objTrinkets.arrEarned.has(resTrinket.strId)


## Whether there is a desert pizza parlor, and you have a car of your own to get there.
func _can_reach_parlor() -> bool:
	return nodHome.arrDoors[ShiftBases.Base.DESERT] != null and CityPlayer.vehicles().any(func(intI: int) -> bool: return CityPlayer.is_car(intI) and objKit.owns(intI) and not objKit.arrLent.has(intI))


## Whether a massive blimp is near enough, and there is something to fly there on.
func _can_reach_blimp(resMission: Mission) -> bool:
	if nodPlayer.nodDeck == null or not (CityPlayer.is_flyer(resMission.intLend) or CityPlayer.vehicles().any(func(intI: int) -> bool: return CityPlayer.is_flyer(intI) and objKit.owns(intI))):
		return false
	var arrFrom: Array[float] = _here()
	if nodHome.objHome != null:
		arrFrom = [nodHome.objHome.fltX, nodHome.objHome.fltZ]
	var arrDoors: Array[CityAddresses.Address] = nodPlayer.nodDeck.doors(arrFrom[0], arrFrom[1])
	return not arrDoors.is_empty() and _crow(arrFrom, [arrDoors[0].fltX, arrDoors[0].fltZ]) <= resMission.fltBlimpFar


func _least(resMission: Mission) -> int:
	match resMission.intNeeds:
		Mission.Needs.LIKED:
			return objFactions.resSettings.intLiked
		Mission.Needs.TRUSTED:
			return objFactions.resSettings.intTrusted
	return -1000000


## One of them, by how often each comes up.
static func _pick(arrFrom: Array[Mission]) -> Mission:
	var fltPick: float = randf() * arrFrom.reduce(func(fltSum: float, resMission: Mission) -> float: return fltSum + resMission.fltWeight, 0.0)
	for resMission: Mission in arrFrom:
		fltPick -= resMission.fltWeight
		if fltPick <= 0.0:
			return resMission
	return arrFrom[-1]


## Somebody phones, whatever the time since the last: one of those you could have, or the next if there is no place for that.
func look_now() -> void:
	var arrOpen: Array[Mission] = arrMissions.filter(func(resMission: Mission) -> bool: return not resMission.is_whole() and is_open(resMission))
	if intTask >= 0 or arrOpen.is_empty():
		fltNext = FLT_NONE
		return
	start(_in_turn(arrOpen), null)


## All of them, the likeliest probably first.
static func _in_turn(arrFrom: Array[Mission]) -> Array[Mission]:
	var arrLeft: Array[Mission] = arrFrom.duplicate()
	var arrOrder: Array[Mission] = []
	while not arrLeft.is_empty():
		arrOrder.append(_pick(arrLeft))
		arrLeft.erase(arrOrder[-1])
	return arrOrder


## Some news for a job you could have, if this shift has none and luck is with you.
func ask_for_news() -> void:
	var arrIds: Array[String] = []
	for resMission: Mission in arrMissions:
		if resMission.intComes == Mission.Comes.WITH_NEWS and is_open(resMission):
			arrIds.append_array(resMission.arrNews)
	if arrIds.is_empty() or randf() >= resSettings.fltNewsChance:
		return
	var fltFrom: float = nodNews.now()
	nodNews.bring(arrIds, fltFrom + resSettings.vc2NewsMinutes.x * 60.0, fltFrom + resSettings.vc2NewsMinutes.y * 60.0, fltFrom + nodClock.shift_left())


# ---------------------------------------------------------------- where it is

## Finds a place for the first of these that there is one for. objEvent: the news it comes with, or null.
func start(arrFor: Array[Mission], objEvent: NewsEvent) -> void:
	var objSearch: Search = Search.new()
	objSearch.objPlace = nodNews.make_place()
	objSearch.dicReady = objSearch.objPlace.dicReady
	objSearch.objRandom.seed = randi()
	objSearch.arrYou = _here()
	objSearch.arrHome = _here()
	if nodHome.objHome != null:
		objSearch.arrHome = [nodHome.objHome.fltX, nodHome.objHome.fltZ]
	for intFaction: int in range(objFactions.arrStanding.size()):
		if objFactions.arrStanding[intFaction] >= objFactions.resSettings.intLiked:
			objSearch.arrLiked.append(intFaction)
		if objFactions.arrStanding[intFaction] >= objFactions.resSettings.intTrusted:
			objSearch.arrTrusted.append(intFaction)
		if objFactions.arrStanding[intFaction] <= -objFactions.resSettings.intLiked:
			objSearch.arrDisliked.append(intFaction)
	objSearch.arrEarned = objKit.objTrinkets.arrEarned.duplicate()
	if nodPlayer.nodDeck != null:
		objSearch.arrBlimps = nodPlayer.nodDeck.doors(objSearch.arrHome[0], objSearch.arrHome[1])
	objSearch.objParlor = nodHome.arrDoors[ShiftBases.Base.DESERT]
	objSearch.fltShift = nodClock.shift_left()
	intTask = WorkerThreadPool.add_task(_work.bind(objSearch, arrFor, objEvent), false, "Mission")


## On a worker thread. The news's place no longer changes.
func _work(objSearch: Search, arrFor: Array[Mission], objEvent: NewsEvent) -> void:
	for resMission: Mission in arrFor:
		for intTry: int in range(INT_WHOLE_TRIES if resMission.is_whole() else INT_JOB_TRIES):
			objFound = _plan_whole(objSearch, resMission) if resMission.is_whole() else _plan(objSearch, resMission, objEvent)
			if objFound != null:
				return


## All the parts of a mission for a whole shift, each from where the last one ends; null if one has no place or there is no time for all.
func _plan_whole(objSearch: Search, resMission: Mission) -> Plan:
	var arrYouAre: Array[float] = objSearch.arrYou
	var arrPlans: Array[Plan] = []
	var fltHave: float = (objSearch.fltShift - resSettings.fltAnswerMinutes * 60.0) / resSettings.fltWholeSpare
	for strId: String in resMission.arrParts:
		var objPart: Plan = null
		for intTry: int in range(INT_JOB_TRIES):
			if objPart == null and dicParts.has(strId):
				objPart = _plan(objSearch, dicParts[strId], null)
		if objPart != null:
			fltHave -= objPart.time_needed()
		if objPart == null or fltHave < 0.0:
			break
		objPart.intAsker = resMission.intFaction
		arrPlans.append(objPart)
		var objEnd: CityAddresses.Address = objPart.arrStops[-1] if not objPart.arrStops.is_empty() else objPart.objMiddle
		if objEnd != null:
			objSearch.arrYou = [objEnd.fltX, objEnd.fltZ]
	objSearch.arrYou = arrYouAre
	if arrPlans.is_empty() or arrPlans.size() < resMission.arrParts.size():
		return null
	var objOut: Plan = arrPlans.pop_front()
	objOut.resWhole = resMission
	objOut.arrAfter = arrPlans
	return objOut


func _plan(objSearch: Search, resMission: Mission, objNews: NewsEvent) -> Plan:
	var objOut: Plan = Plan.new()
	objOut.resMission = resMission
	objOut.objNews = objNews
	objOut.intAsker = resMission.intFaction
	objOut.intWhere = resMission.intWhere
	if resMission.changes_city() and resMission.intComes != Mission.Comes.NEWS:
		objOut.objOwn = _event(objSearch, resMission)
		if objOut.objOwn == null:
			return null
	if resMission.needs_area():
		for objEvent: NewsEvent in [objOut.objOwn, objNews]:
			if objOut.objArea == null and objEvent != null and not objEvent.arrOutlines.is_empty():
				objOut.objArea = objEvent
		if objOut.objArea == null:
			objOut.objArea = _event(objSearch, resMission.marker())
		if objOut.objArea == null:
			return null
		objOut.strPlace = objOut.objArea.strPlace
		objOut.objMiddle = CityAddresses.Address.new()
		objOut.objMiddle.strAddress = objOut.strPlace
		objOut.objMiddle.fltX = objOut.objArea.fltX
		objOut.objMiddle.fltZ = objOut.objArea.fltZ
	# Where you pick it up.
	var arrAt: Array[float] = objSearch.arrHome if resMission.intPickup == Mission.Pickup.PIZZA_PLACE else objSearch.arrYou
	if resMission.intPickup == Mission.Pickup.THEIR_DOOR:
		objOut.objFrom = _door(objSearch, objSearch.arrYou, resMission.vc2FromFar, [], func(objDoor: CityAddresses.Address) -> bool: return _can_ask(objSearch, resMission, objDoor))
		if objOut.objFrom == null and resMission.intComes == Mission.Comes.PART: # None of their own lives near: a friend of theirs has it.
			objOut.objFrom = _door(objSearch, objSearch.arrYou, resMission.vc2FromFar, [], func(_objDoor: CityAddresses.Address) -> bool: return true)
		if objOut.objFrom == null:
			return null
		arrAt = [objOut.objFrom.fltX, objOut.objFrom.fltZ]
		objOut.intAsker = CityFactions.of_people(objOut.objFrom.intPeople)
	if resMission.strTrinket != "":
		objOut.strTrinket = _trinket_id(resMission, objOut.intAsker)
	var fltFetch: float = _road(objSearch, objSearch.arrYou, objOut.objFrom) if objOut.objFrom != null else _crow(objSearch.arrYou, objSearch.arrHome) * FLT_DETOUR
	if objOut.objFrom != null and fltFetch <= 0.0:
		return null
	# And where it goes.
	var fltFar: float = 0.0
	if resMission.is_rampage():
		fltFar = _crow(arrAt, [objOut.objMiddle.fltX, objOut.objMiddle.fltZ]) * FLT_DETOUR
	elif resMission.intWhere == Mission.Where.NEAR:
		fltFar = _find_near(objSearch, objOut, arrAt)
	elif resMission.intWhere == Mission.Where.VILLAGE:
		fltFar = _find_village(objSearch, objOut, arrAt)
	elif resMission.intWhere == Mission.Where.GRAVEYARD:
		fltFar = _find_graves(objSearch, objOut, arrAt)
	elif resMission.intWhere == Mission.Where.GUARDS:
		fltFar = _find_guards(objSearch, objOut, arrAt)
	elif resMission.intWhere == Mission.Where.BLIMP:
		if objSearch.arrBlimps.is_empty():
			return null
		objOut.arrStops = [objSearch.arrBlimps[0]]
		fltFar = _crow(arrAt, [objOut.arrStops[0].fltX, objOut.arrStops[0].fltZ])
		objOut.strPlace = "the massive blimp"
	elif resMission.intWhere == Mission.Where.PARLOR:
		if objSearch.objParlor == null:
			return null
		objOut.arrStops = [objSearch.objParlor]
		objOut.strPlace = "the desert"
		fltFar = _long_way(arrAt, objSearch.objParlor)
	elif resMission.intWhere == Mission.Where.HOMESTEADS:
		objOut.strPlace = "the desert"
		for objHouse: CityAddresses.Address in CityDesert.homesteads_near(objLayout, arrAt[0], arrAt[1], resMission.vc2ToFar.y):
			if objOut.arrStops.size() < resMission.intStops and _crow(arrAt, [objHouse.fltX, objHouse.fltZ]) >= resMission.vc2ToFar.x:
				objOut.arrStops.append(objHouse)
		fltFar = _put_in_order(objOut, arrAt, _long_way)
	else:
		fltFar = _find_stops(objSearch, objOut, arrAt)
	if fltFar < 0.0 or (resMission.intJob == Mission.Job.DELIVER and objOut.arrStops.size() < mini(resMission.intEnough, resMission.intStops)):
		return null
	if objOut.strPlace == "":
		var objAt: CityAddresses.Address = objOut.arrStops[0] if not objOut.arrStops.is_empty() else objOut.objFrom
		if objAt != null:
			objOut.strPlace = CityNames.district_name(CitySettings.hash_ints([objLayout.intLayoutSeed, objAt.vc2iCell.x, objAt.vc2iCell.y]))
	objOut.fltFetch = resMission.fltFetchMinutes * 60.0 if resMission.fltFetchMinutes > 0.0 else fltFetch / resMission.fltPace + resMission.fltExtra + FLT_FETCH_MORE
	objOut.fltLimit = resMission.fltMinutes * 60.0 if resMission.fltMinutes > 0.0 \
		else fltFar / resMission.fltPace + float(resMission.rampage_stops() if resMission.is_rampage() else objOut.arrStops.size()) * resMission.fltEach + resMission.fltExtra
	return objOut


## A new event for what this changes, in its place, or null if there is none.
func _event(objSearch: Search, resMission: Mission) -> NewsEvent:
	var objOut: NewsEvent = NewsEvent.new()
	objOut.resKind = resMission
	objOut.intRoll = objSearch.objRandom.randi()
	objOut.bolJob = true
	return objOut if objSearch.objPlace.find(objOut) else null


## Whether whoever lives there could ask for it.
func _can_ask(objSearch: Search, resMission: Mission, objDoor: CityAddresses.Address) -> bool:
	var intFaction: int = CityFactions.of_people(objDoor.intPeople)
	if (resMission.intFaction >= 0 and intFaction != resMission.intFaction) or (resMission.bolCorporate and not CityDelivery.is_corporate(objDoor)):
		return false
	if (resMission.intNeeds == Mission.Needs.LIKED and not objSearch.arrLiked.has(intFaction)) or (resMission.intNeeds == Mission.Needs.TRUSTED and not objSearch.arrTrusted.has(intFaction)):
		return false
	return MissionTry.is_on() or resMission.strTrinket == "" or not objSearch.arrEarned.has(_trinket_id(resMission, intFaction))


## The trinket's id, "suit:2" where there is one from each faction.
func _trinket_id(resMission: Mission, intFaction: int) -> String:
	var resTrinket: Trinket = objKit.objTrinkets.resSettings.by_id(resMission.strTrinket)
	if resTrinket == null:
		return ""
	return "%s:%d" % [resTrinket.strId, maxi(intFaction, 0)] if resTrinket.bolOneEach else resTrinket.strId


static func _crow(arrFrom: Array[float], arrTo: Array[float]) -> float:
	return Vector2(arrTo[0] - arrFrom[0], arrTo[1] - arrFrom[1]).length()


## The way there by the highways and the desert's tracks, metres, or about that if there is none.
func _long_way(arrFrom: Array[float], objTo: CityAddresses.Address) -> float:
	return maxf(CityDelivery._road_metres(CityLongWay.new(objLayout, Callable()).find(arrFrom[0], arrFrom[1], objTo.fltX, objTo.fltZ)), _crow(arrFrom, [objTo.fltX, objTo.fltZ]) * FLT_DETOUR)


## The way there by road, metres; 0 if there is none.
func _road(objSearch: Search, arrFrom: Array[float], objTo: CityAddresses.Address) -> float:
	return CityDelivery._road_metres(CityWaypoint.route_between(objLayout, objSearch.dicReady, arrFrom[0], arrFrom[1], objTo))


## Every ordinary door of a district; none in a graveyard, as the job's vehicle may not fit through its gates.
func _doors_of(objSearch: Search, vc2iCell: Vector2i) -> Array:
	if not objSearch.dicDoors.has(vc2iCell):
		objSearch.dicDoors[vc2iCell] = [] if not objLayout.cell_builds(vc2iCell) else CityAddresses.of_cell(_data(objSearch, vc2iCell)).filter(
			func(objDoor: CityAddresses.Address) -> bool: return not objDoor.bolPizza and not objDoor.bolGrave and objDoor.intLotType != CityCellData.LotType.KIOSK)
	return objSearch.dicDoors[vc2iCell]


func _data(objSearch: Search, vc2iCell: Vector2i) -> CityCellData:
	if not objSearch.dicReady.has(vc2iCell):
		objSearch.dicReady[vc2iCell] = objLayout.make_cell(vc2iCell)
	return objSearch.dicReady[vc2iCell]


## A door between these many metres from a spot that suits, none of arrNot; null if a good few tries find none.
func _door(objSearch: Search, arrAt: Array[float], vc2Far: Vector2, arrNot: Array[CityAddresses.Address], cbSuits: Callable) -> CityAddresses.Address:
	for intTry: int in range(INT_TRIES):
		var fltAngle: float = objSearch.objRandom.randf() * TAU
		var fltOut: float = objSearch.objRandom.randf_range(vc2Far.x, vc2Far.y)
		var arrGood: Array = _doors_of(objSearch, objLayout.cell_at(arrAt[0] + cos(fltAngle) * fltOut, arrAt[1] + sin(fltAngle) * fltOut)).filter(
			func(objDoor: CityAddresses.Address) -> bool:
				var fltAway: float = _crow(arrAt, [objDoor.fltX, objDoor.fltZ])
				return fltAway >= vc2Far.x and fltAway <= vc2Far.y and bool(cbSuits.call(objDoor)) and _is_apart(objDoor, arrNot))
		if not arrGood.is_empty():
			return arrGood[objSearch.objRandom.randi() % arrGood.size()]
	return null


static func _is_apart(objDoor: CityAddresses.Address, arrNot: Array[CityAddresses.Address]) -> bool:
	return arrNot.all(func(objOther: CityAddresses.Address) -> bool: return Vector2(objOther.fltX - objDoor.fltX, objOther.fltZ - objDoor.fltZ).length() >= FLT_APART)


## Doors that far from the pickup, and the way round them by road, metres; below 0 if there is no way.
func _find_near(objSearch: Search, objOut: Plan, arrAt: Array[float]) -> float:
	for intI: int in range(objOut.resMission.intStops):
		var objOne: CityAddresses.Address = _door(objSearch, arrAt, objOut.resMission.vc2ToFar, objOut.arrStops, func(_objDoor: CityAddresses.Address) -> bool: return true)
		if objOne != null:
			objOut.arrStops.append(objOne)
	return _put_in_order(objOut, arrAt, func(arrFrom: Array[float], objTo: CityAddresses.Address) -> float: return _road(objSearch, arrFrom, objTo))


## Houses in one of the nearest villages, or doors a long way off in the city where there is none, and about how far it is there and
## round them; below 0 if there is nothing.
func _find_village(objSearch: Search, objOut: Plan, arrAt: Array[float]) -> float:
	var resMission: Mission = objOut.resMission
	objOut.intWhere = Mission.Where.NEAR
	var arrVillages: Array[Vector3] = objLayout.objCountry.villages_near(arrAt[0], arrAt[1], resMission.fltVillageFar)
	if not arrVillages.is_empty():
		var vc3Village: Vector3 = arrVillages[objSearch.objRandom.randi() % mini(arrVillages.size(), INT_VILLAGES)]
		var strName: String = CityCountry.village_name(objLayout, vc3Village.x, vc3Village.y)
		var arrHouses: Array[CityAddresses.Address] = _houses(objSearch, vc3Village, strName, maxi(CityFactions.ARR_OF_PEOPLE.find(objOut.intAsker), 0))
		while not arrHouses.is_empty() and objOut.arrStops.size() < resMission.intStops:
			var objHouse: CityAddresses.Address = arrHouses.pop_at(objSearch.objRandom.randi() % arrHouses.size())
			if _is_apart(objHouse, objOut.arrStops):
				objOut.arrStops.append(objHouse)
		if objOut.arrStops.size() >= resMission.intEnough:
			objOut.strPlace = strName
		else:
			objOut.arrStops.clear()
	if objOut.arrStops.is_empty():
		# Their own people first, here too.
		for bolOwn: bool in [true, false]:
			var objFirst: CityAddresses.Address = _door(objSearch, arrAt, resMission.vc2ToFar, [],
				func(objDoor: CityAddresses.Address) -> bool: return not bolOwn or CityFactions.of_people(objDoor.intPeople) == objOut.intAsker)
			if objFirst != null:
				objOut.arrStops.append(objFirst)
				break
		while not objOut.arrStops.is_empty() and objOut.arrStops.size() < resMission.intStops:
			var objNext: CityAddresses.Address = _door(objSearch, [objOut.arrStops[0].fltX, objOut.arrStops[0].fltZ], Vector2(FLT_APART, FLT_TOGETHER), objOut.arrStops,
				func(_objDoor: CityAddresses.Address) -> bool: return true)
			if objNext == null:
				break
			objOut.arrStops.append(objNext)
	return _put_in_order(objOut, arrAt, func(arrFrom: Array[float], objTo: CityAddresses.Address) -> float: return _crow(arrFrom, [objTo.fltX, objTo.fltZ]) * FLT_DETOUR)


## The mausoleum of the nearest graveyard that has one, and tombs there for the other stops, and about how far it is there and round them;
## below 0 if there is none near enough.
func _find_graves(objSearch: Search, objOut: Plan, arrAt: Array[float]) -> float:
	var resMission: Mission = objOut.resMission
	for vc2iCell: Vector2i in CityGraveyard.near(objLayout, arrAt[0], arrAt[1], resMission.fltGraveyardFar, INT_GRAVEYARDS):
		var objMausoleum: CityAddresses.Address = null
		var arrTombs: Array[CityAddresses.Address] = []
		for objDoor: CityAddresses.Address in CityAddresses.of_cell(_data(objSearch, vc2iCell)):
			if objDoor.intPart == CityLandmarkAreas.Part.MAUSOLEUM:
				objMausoleum = objDoor
			elif objDoor.intPart == CityLandmarkAreas.Part.TOMB:
				arrTombs.append(objDoor)
		if objMausoleum == null:
			continue
		objOut.arrStops = [objMausoleum]
		while not arrTombs.is_empty() and objOut.arrStops.size() < resMission.intStops:
			var objTomb: CityAddresses.Address = arrTombs.pop_at(objSearch.objRandom.randi() % arrTombs.size())
			if _is_apart(objTomb, objOut.arrStops):
				objOut.arrStops.append(objTomb)
		if objOut.arrStops.size() < mini(resMission.intEnough, resMission.intStops):
			continue
		objOut.objLast = objMausoleum
		return _put_in_order(objOut, arrAt, func(arrFrom: Array[float], objTo: CityAddresses.Address) -> float: return _crow(arrFrom, [objTo.fltX, objTo.fltZ]) * FLT_DETOUR)
	return -1.0


## The guards of one of the nearest gates in the giant walls: the one at its door first, then some along the top; and about how far it is
## there, up the ramp and along. Below 0 if there is no gate near enough, or only of those who don't like you.
func _find_guards(objSearch: Search, objOut: Plan, arrAt: Array[float]) -> float:
	var resMission: Mission = objOut.resMission
	var arrGates: Array[CityWallGates.Gate] = CityWallGates.near(objLayout, arrAt[0], arrAt[1], resMission.fltGateFar, INT_GATES)
	while not arrGates.is_empty():
		var objGate: CityWallGates.Gate = arrGates.pop_at(objSearch.objRandom.randi() % arrGates.size())
		if (resMission.intFaction >= 0 and objGate.intFaction != resMission.intFaction) or (not MissionTry.is_on() and objSearch.arrDisliked.has(objGate.intFaction)) \
				or (resMission.intNeeds == Mission.Needs.LIKED and not objSearch.arrLiked.has(objGate.intFaction)) or (resMission.intNeeds == Mission.Needs.TRUSTED and not objSearch.arrTrusted.has(objGate.intFaction)):
			continue
		var objDoor: CityAddresses.Address = _guard(objGate, CityWallGates.door_posts(objGate)[0], "The guard at %s" % objGate.title().replace("The ", "the "))
		objOut.arrStops = []
		for objPost: CityWallGates.Post in CityWallGates.top_posts(objLayout.objWalls, objGate):
			if objOut.arrStops.size() < resMission.intStops - 1:
				objOut.arrStops.append(_guard(objGate, objPost, ""))
		if objOut.arrStops.size() + 1 < mini(resMission.intEnough, resMission.intStops):
			continue
		objOut.intAsker = objGate.intFaction
		objOut.strPlace = objGate.title().replace("The ", "the ")
		var objWay: CityWallGates.Post = CityWallGates.Post.new()
		objWay.vc2At = objGate.inside(objGate.fltClimb * (CityHighways.FLT_GATE_HALF - 3.0), 0.0)
		objWay.fltY = CityGen.ground_height(objGate.world_x(objWay.vc2At), objGate.world_z(objWay.vc2At))
		objOut.objDown = _guard(objGate, objWay, "The way up, in the gate")
		# The one at the door first, then up and along the top.
		var fltFar: float = _crow(arrAt, [objDoor.fltX, objDoor.fltZ]) * FLT_DETOUR
		if not objOut.arrStops.is_empty():
			fltFar += maxf(objGate.fltTop - objWay.fltY, 0.0) / CityWallGates.FLT_CLIMB_GRADE + _put_in_order(objOut, [objOut.objDown.fltX, objOut.objDown.fltZ],
					func(arrFrom: Array[float], objTo: CityAddresses.Address) -> float: return _crow(arrFrom, [objTo.fltX, objTo.fltZ]))
			for intPost: int in range(objOut.arrStops.size()):
				objOut.arrStops[intPost].strAddress = "Guard %d on the wall" % (intPost + 1)
		objOut.arrStops.push_front(objDoor)
		return fltFar
	return -1.0


func _guard(objGate: CityWallGates.Gate, objPost: CityWallGates.Post, strCalled: String) -> CityAddresses.Address:
	var objOut: CityAddresses.Address = CityAddresses.Address.new()
	objOut.strAddress = strCalled
	objOut.fltX = objGate.world_x(objPost.vc2At)
	objOut.fltZ = objGate.world_z(objPost.vc2At)
	objOut.vc2iCell = objLayout.cell_at(objOut.fltX, objOut.fltZ)
	objOut.vc2Out = Vector2.ZERO
	objOut.fltRise = objPost.fltY - CityGen.ground_height(objOut.fltX, objOut.fltZ)
	objOut.intPeople = maxi(CityFactions.ARR_OF_PEOPLE.find(objGate.intFaction), 0)
	return objOut


## The front doors of a village's cottages and farms.
func _houses(objSearch: Search, vc3Village: Vector3, strName: String, intPeople: int) -> Array[CityAddresses.Address]:
	var arrOut: Array[CityAddresses.Address] = []
	var fltReach: float = objLayout.objRegion.resPreset.fltVillageSize * CityVillages.FLT_REACH
	var arrCells: Array[Vector2i] = []
	for intZ: int in range(-2, 3):
		for intX: int in range(-2, 3):
			var vc2iCell: Vector2i = objLayout.cell_at(vc3Village.x + float(intX) * fltReach * 0.5, vc3Village.y + float(intZ) * fltReach * 0.5)
			if not arrCells.has(vc2iCell):
				arrCells.append(vc2iCell)
	for vc2iCell: Vector2i in arrCells:
		var objData: CityCellData = _data(objSearch, vc2iCell)
		for objHouse: CityCellData.RuralBuilding in objData.arrRural:
			if objHouse.intKind != CityCellData.RuralKind.COTTAGE and objHouse.intKind != CityCellData.RuralKind.FARMHOUSE:
				continue
			var vc2Front: Vector2 = Vector2(sin(objHouse.fltAngle), cos(objHouse.fltAngle))
			var objDoor: CityAddresses.Address = _spot("", objData, objHouse.vc2Position + vc2Front * FLT_HOUSE_FRONT, 0.0, intPeople)
			if Vector2(objDoor.fltX - vc3Village.x, objDoor.fltZ - vc3Village.y).length() > fltReach:
				continue
			objDoor.vc2Out = vc2Front
			arrOut.append(objDoor)
			objDoor.strAddress = "%s %d in %s" % ["Cottage" if objHouse.intKind == CityCellData.RuralKind.COTTAGE else "Farmhouse", arrOut.size(), strName]
	return arrOut


## Stops in the area, and about how far it is round them.
func _find_stops(objSearch: Search, objOut: Plan, arrAt: Array[float]) -> float:
	var resMission: Mission = objOut.resMission
	var arrAll: Array[CityAddresses.Address] = []
	if objOut.intWhere == Mission.Where.DRAINS:
		arrAll = _drains(objSearch, objOut)
		if arrAll.size() < resMission.intEnough:
			objOut.intWhere = Mission.Where.AREA
			objOut.objDown = null
	if objOut.intWhere == Mission.Where.AREA:
		arrAll = _doors(objSearch, objOut)
	elif objOut.intWhere == Mission.Where.ROOFS:
		arrAll = _roofs(objSearch, objOut)
	# Their own people first, where there are any. A spread of them, no two side by side.
	for bolOwn: bool in [true, false]:
		var arrFrom: Array[CityAddresses.Address] = arrAll.duplicate()
		while not arrFrom.is_empty() and objOut.arrStops.size() < resMission.intStops:
			var objOne: CityAddresses.Address = arrFrom.pop_at(objSearch.objRandom.randi() % arrFrom.size())
			if (not bolOwn or CityFactions.of_people(objOne.intPeople) == objOut.intAsker) and _is_apart(objOne, objOut.arrStops):
				objOut.arrStops.append(objOne)
	var fltDown: float = 0.0
	var arrFirst: Array[float] = arrAt
	if objOut.objDown != null:
		fltDown = _crow(arrAt, [objOut.objDown.fltX, objOut.objDown.fltZ]) * FLT_DETOUR
		arrFirst = [objOut.objDown.fltX, objOut.objDown.fltZ]
	return fltDown + _put_in_order(objOut, arrFirst, func(arrFrom: Array[float], objTo: CityAddresses.Address) -> float: return _crow(arrFrom, [objTo.fltX, objTo.fltZ]) * FLT_DETOUR)


## Puts the stops in the order you'd go round them, always to the nearest (but objLast at the end), and adds up the way: cbWay(from, to) is how long one leg is.
## Below 0 if there is no way to one.
func _put_in_order(objOut: Plan, arrAt: Array[float], cbWay: Callable) -> float:
	var arrFrom: Array[float] = arrAt
	var fltFar: float = 0.0
	var arrLeft: Array[CityAddresses.Address] = objOut.arrStops.duplicate()
	arrLeft.erase(objOut.objLast)
	objOut.arrStops.clear()
	while not arrLeft.is_empty() or (objOut.objLast != null and not objOut.arrStops.has(objOut.objLast)):
		_sort(arrLeft, arrFrom[0], arrFrom[1])
		var objNext: CityAddresses.Address = arrLeft.pop_front() if not arrLeft.is_empty() else objOut.objLast
		var fltLeg: float = cbWay.call(arrFrom, objNext)
		if fltLeg <= 0.0:
			return -1.0
		fltFar += fltLeg
		arrFrom = [objNext.fltX, objNext.fltZ]
		objOut.arrStops.append(objNext)
	return fltFar


## Nearest first.
static func _sort(arrStops: Array[CityAddresses.Address], fltX: float, fltZ: float) -> void:
	arrStops.sort_custom(func(objA: CityAddresses.Address, objB: CityAddresses.Address) -> bool:
		return Vector2(objA.fltX - fltX, objA.fltZ - fltZ).length_squared() < Vector2(objB.fltX - fltX, objB.fltZ - fltZ).length_squared())


func _doors(objSearch: Search, objOut: Plan) -> Array[CityAddresses.Address]:
	var arrOut: Array[CityAddresses.Address] = []
	for vc2iCell: Vector2i in objOut.objArea.arrCells:
		for objAddress: CityAddresses.Address in _doors_of(objSearch, vc2iCell):
			if _is_wet_enough(objOut.objArea, objAddress):
				arrOut.append(objAddress)
	return arrOut


## In a flood, whether the jetski can get to the door: the water is deep enough in front of it.
static func _is_wet_enough(objEvent: NewsEvent, objAddress: CityAddresses.Address) -> bool:
	if not objEvent.resKind.bolFlood:
		return true
	var vc2Front: Vector2 = Vector2(objAddress.fltX - objEvent.fltBaseX, objAddress.fltZ - objEvent.fltBaseZ) + objAddress.vc2Out * FLT_FRONT
	return NewsFlood.share_at(objEvent, vc2Front) > 0.5


## The tallest towers there that aren't too tall, by the middle of their roofs.
func _roofs(objSearch: Search, objOut: Plan) -> Array[CityAddresses.Address]:
	var arrTall: Array[CityAddresses.Address] = []
	for vc2iCell: Vector2i in objOut.objArea.arrCells:
		var objData: CityCellData = _data(objSearch, vc2iCell)
		for objBlock: CityCellData.Block in objData.arrBlocks:
			for objLot: CityCellData.Lot in objBlock.arrLots:
				if objLot.strAddress == "" or not CityAddresses.has_building(objLot) or objLot.fltHeight > objOut.resMission.fltTallest or objLot.intLandmark >= 0:
					continue
				var vc2Mid: Vector2 = CityGeom.centroid(objLot.pckPolygon)
				arrTall.append(_spot("The roof of %s" % objLot.strAddress, objData, vc2Mid, objLot.fltHeight, objLot.intPeople))
	arrTall.sort_custom(func(objA: CityAddresses.Address, objB: CityAddresses.Address) -> bool: return objA.fltRise > objB.fltRise)
	return arrTall.slice(0, objOut.resMission.intStops * 4)


## Spots in the tunnels near a way down, which goes into objOut; none where there are no drains.
func _drains(objSearch: Search, objOut: Plan) -> Array[CityAddresses.Address]:
	var arrOut: Array[CityAddresses.Address] = []
	if not objLayout.resSettings.bolSewers:
		return arrOut
	var objEvent: NewsEvent = objOut.objArea
	var fltBest: float = INF
	var vc2iMiddle: Vector2i = objEvent.arrCells[0]
	var arrCells: Array[Vector2i] = []
	for intDz: int in range(-INT_DRAIN_REACH, INT_DRAIN_REACH + 1):
		for intDx: int in range(-INT_DRAIN_REACH, INT_DRAIN_REACH + 1):
			var vc2iCell: Vector2i = vc2iMiddle + Vector2i(intDx, intDz)
			if objLayout.cell_builds(vc2iCell) and _data(objSearch, vc2iCell).objSewer != null:
				arrCells.append(vc2iCell)
	for vc2iCell: Vector2i in arrCells:
		var objData: CityCellData = _data(objSearch, vc2iCell)
		for objEntrance: CitySewer.Entrance in objData.objSewer.arrEntrances:
			# The top of its ramp.
			var objDown: CityAddresses.Address = _spot("The way down to the drains", objData, objEntrance.at(-objEntrance.fltHalfLength, 0.0), 0.0, 0)
			var fltFar: float = Vector2(objDown.fltX - objEvent.fltX, objDown.fltZ - objEvent.fltZ).length()
			if fltFar < fltBest:
				fltBest = fltFar
				objOut.objDown = objDown
	if objOut.objDown == null:
		return arrOut
	var intPeople: int = maxi(CityFactions.ARR_OF_PEOPLE.find(objOut.intAsker), 0)
	for vc2iCell: Vector2i in arrCells:
		var objData: CityCellData = _data(objSearch, vc2iCell)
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


## What has to be left of the shift to be asked, seconds. A vehicle that is lent by phone goes back at the end of the shift, so there has
## to be time for all of it; another job by phone just goes on.
func _shift_needed(objNew: Plan) -> float:
	if not bolPhone:
		return objNew.fltLimit * 0.5 + 60.0
	if objNew.resWhole != null:
		return objNew.time_needed()
	return objNew.fltFetch + objNew.fltLimit if objNew.resMission.lends() else 0.0


## The worker is done: asks you.
func _show(objNew: Plan) -> void:
	if objNew == null:
		fltNext = FLT_NONE
		nowhere.emit()
		return
	if intState != State.NONE or nodClock.bolWaiting or (objNew.objNews != null and not objNew.objNews.is_on()) \
			or (not MissionTry.is_on() and nodClock.shift_left() < _shift_needed(objNew)):
		fltNext = FLT_NONE
		return
	objPlan = objNew
	resWhole = objNew.resWhole
	arrAfter = objNew.arrAfter
	intPart = 0
	intState = State.OFFERED
	if resWhole != null:
		print("[MissionRunner] %s: %d jobs, about %s in all" % [resWhole.strId, arrAfter.size() + 1, DeliveryOrder.time_text(objNew.time_needed())])
	fltLeft = resSettings.fltAnswerMinutes * 60.0 if bolPhone else INF
	print("[MissionRunner] %s in %s: %s, %d stops, %s, %s" % [objNew.resMission.strId, objNew.strPlace, Mission.Job.keys()[objNew.resMission.intJob], objNew.arrStops.size(),
		DeliveryOrder.time_text(objNew.fltLimit), Mission.Where.keys()[objNew.intWhere]])
	var strOn: String = "on your phone (%s, Orders)" % GameSettings.prompt_text("city_phone")
	if bolPhone:
		nodPlayer.say("%s %s" % [title(), strOn], 8.0)
	elif objNew.intAsker < 0:
		nodPlayer.say("There is a mission for you %s" % strOn, 8.0)
	else:
		nodPlayer.say("The %s have a mission for you %s" % [CityFactions.STR_NAMES[objNew.intAsker], strOn], 8.0)
	changed.emit()


func _exit_tree() -> void:
	arrRunning.erase(self)
	if nodWhole == self:
		nodWhole = null
	arrRunners.erase(self)
	if intTask >= 0:
		WorkerThreadPool.wait_for_task_completion(intTask)
		intTask = -1
