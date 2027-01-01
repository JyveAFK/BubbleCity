class_name CityNews
extends StreetEvents
## The news: once or twice a night something happens in the city (a late match, a jam, a closed bridge...),
## announced a little before it starts. This node plans the night, finds each event its place
## (NewsPlace, on a worker thread) and starts and ends them. It changes nothing itself: the traffic, the
## orders and the garages ask it for their numbers, and the routes read RoadState.
##
## The kinds, how often they come and what they do are the missions that are news (MissionLibrary, NewsKind); the
## rest of the numbers are in game/news/news_settings.tres (NewsSettings). A night's events come from the night's seed, so a saved game has the same ones. Only a full
## night has events by itself; the other times of night have only those started by hand.
##
## The desert has news of its own (NewsKind.bolDesert): a few each shift you are out there, by the night's seed and the shift. On a shift from
## the desert pizza parlor there is no news from the city.
##
## By hand: start_now(kind). With World.bolDebugTools on, the phone's News has a button for each.

## The news has it, it begins, or it is over.
signal announced(objEvent: NewsEvent)
signal started(objEvent: NewsEvent)
signal ended(objEvent: NewsEvent)
## There was no place for one that was to come.
signal nowhere(objEvent: NewsEvent)

const FLT_TICK: float = 0.2
## The place is looked for this long before the news has it, seconds.
const FLT_AHEAD: float = 40.0
## At least this many minutes on the game's clock between two events.
const FLT_APART: float = 20.0
## An event started by hand is announced this long before it starts, and one that lasts a shift lasts this long, seconds.
const FLT_BY_HAND: float = 10.0
const FLT_BY_HAND_SHIFT: float = 600.0
## Its traffic is felt this far outside its area, metres.
const FLT_ROUND: float = 150.0

var resSettings: NewsSettings
## The missions that are news.
var arrKinds: Array[Mission] = []
var objLayout: CityLayout
var nodOrigin: CityOrigin
var nodCamera: Node3D
var nodStreamer: CityStreamer
var nodPlayer: CityPlayer
var nodHome: CityHome
var nodClock: NightClock
var nodFlood: NewsFlood
var nodWind: NewsWind
## What the weather will be, for those that need it dry or wet.
var nodWeather: CityWeather = null

## All that is still to come or on, in order.
var arrEvents: Array[NewsEvent] = []
## The seed of the night arrEvents is for, and whether it has been planned.
var intPlannedFor: int = 0
var bolPlanned: bool = false
## The pizza place that was for (ShiftBases.Base), and the night and shift the desert's news is for.
var intPlannedAt: int = ShiftBases.Base.CITY
var vc2iDesert: Vector2i = Vector2i(-1, -1)
var nodDust: NewsDust
var nodMound: SandMound
## The clock where the game's doesn't run (NightClock.has_shifts()), seconds.
var fltOwn: float = 0.0
var fltWait: float = 0.0
var intTask: int = -1
var objPlacing: NewsEvent = null
var bolFound: bool = false


func setup(resNewSettings: NewsSettings, objLayoutIn: CityLayout, nodOriginIn: CityOrigin, nodCameraIn: Node3D, nodStreamerIn: CityStreamer,
		nodPlayerIn: CityPlayer, nodHomeIn: CityHome, nodClockIn: NightClock) -> void:
	resSettings = resNewSettings
	arrKinds = MissionLibrary.news()
	objLayout = objLayoutIn
	nodOrigin = nodOriginIn
	nodCamera = nodCameraIn
	nodStreamer = nodStreamerIn
	nodPlayer = nodPlayerIn
	nodHome = nodHomeIn
	nodClock = nodClockIn
	RoadState.set_current(RoadState.new())
	var nodBarriers: NewsBarriers = NewsBarriers.new()
	nodBarriers.name = "Barriers"
	add_child(nodBarriers)
	nodBarriers.setup(self)
	var nodBlackout: NewsBlackout = NewsBlackout.new()
	nodBlackout.name = "Blackout"
	add_child(nodBlackout)
	nodBlackout.setup(self)
	nodFlood = NewsFlood.new()
	nodFlood.name = "Flood"
	add_child(nodFlood)
	nodFlood.setup(self)
	nodWind = NewsWind.new()
	nodWind.name = "Wind"
	add_child(nodWind)
	nodWind.setup(self)
	nodDust = NewsDust.new()
	nodDust.name = "Dust"
	add_child(nodDust)
	nodDust.setup(self)
	nodMound = SandMound.new()
	nodMound.name = "Mound"
	add_child(nodMound)
	nodMound.setup(self)


# ---------------------------------------------------------------- the time

## Seconds of play, on the clock the events go by.
func now() -> float:
	return nodClock.fltElapsed if nodClock.has_shifts() else fltOwn


## How long a minute on the game's clock takes, seconds.
func minute() -> float:
	var resNight: NightSettings = nodClock.resSettings
	var fltHours: float = fposmod(resNight.fltEndHour - resNight.fltStartHour, 24.0)
	return resNight.night_minutes() / (fltHours if fltHours > 0.0 else 24.0)


## A moment in words: "11:40 pm", or "in 1:10" where the game's clock stands still.
func time_text(fltAt: float) -> String:
	if nodClock.has_shifts():
		return NightSettings.watch_text(nodClock.resSettings.hour_at(fltAt / (nodClock.resSettings.night_minutes() * 60.0)))
	return "in %s" % DeliveryOrder.time_text(fltAt - now())


## "Starts 11:40 pm", "On until 1:00 am".
func when_text(objEvent: NewsEvent) -> String:
	if not objEvent.is_on():
		return "Starts %s" % time_text(objEvent.fltFrom)
	return ("On until %s" if nodClock.has_shifts() else "On, over %s") % time_text(objEvent.fltTo)


# ---------------------------------------------------------------- what others ask

## Those the news has had: soon or on.
func shown() -> Array[NewsEvent]:
	var arrOut: Array[NewsEvent] = []
	for objEvent: NewsEvent in arrEvents:
		if objEvent.intState == NewsEvent.State.SOON or objEvent.is_on():
			arrOut.append(objEvent)
	return arrOut


func going_on() -> Array[NewsEvent]:
	var arrOut: Array[NewsEvent] = []
	for objEvent: NewsEvent in arrEvents:
		if objEvent.is_on():
			arrOut.append(objEvent)
	return arrOut


## How many times the usual traffic there is at a world position, and how many more buses.
func traffic_times(fltX: float, fltZ: float) -> float:
	var fltOut: float = 1.0
	for objEvent: NewsEvent in arrEvents:
		if objEvent.is_on() and objEvent.resKind.fltTraffic != 1.0 and _is_felt(objEvent, fltX, fltZ):
			fltOut *= objEvent.resKind.fltTraffic
	return fltOut


func more_buses(fltX: float, fltZ: float) -> int:
	var intOut: int = 0
	for objEvent: NewsEvent in arrEvents:
		if objEvent.is_on() and objEvent.resKind.intBuses > 0 and _is_felt(objEvent, fltX, fltZ):
			intOut += objEvent.resKind.intBuses
	return intOut


static func _is_felt(objEvent: NewsEvent, fltX: float, fltZ: float) -> bool:
	return objEvent.holds(fltX, fltZ) if objEvent.resKind.is_city_wide() else objEvent.distance(fltX, fltZ) < FLT_ROUND


## How many more orders than usual wait at the pizza place.
func more_orders() -> int:
	var intOut: int = 0
	for objEvent: NewsEvent in going_on():
		intOut += objEvent.resKind.intOrders
	return intOut


## The most there can ever be (the phone has a row for each).
func most_orders() -> int:
	var intOut: int = 0
	for resKind: Mission in arrKinds:
		intOut += resKind.intOrders + int(resKind.bolCritic)
	return intOut


## The event whose critic hasn't ordered yet, or null.
func critic() -> NewsEvent:
	for objEvent: NewsEvent in going_on():
		if objEvent.resKind.bolCritic and not objEvent.bolOrdered:
			return objEvent
	return null


## What fuel costs, as times the usual price.
func fuel_times() -> float:
	var fltOut: float = 1.0
	for objEvent: NewsEvent in going_on():
		fltOut *= objEvent.resKind.fltFuel
	return fltOut


## Whether the subway stands still.
func is_strike() -> bool:
	for objEvent: NewsEvent in arrEvents:
		if objEvent.is_on() and objEvent.resKind.bolStrike:
			return true
	return false


## Whether a flood needs its rain.
func is_flood() -> bool:
	for objEvent: NewsEvent in going_on():
		if objEvent.resKind.bolFlood:
			return true
	return false


## How many racers there should be near you, while a race goes by.
func racers() -> int:
	var intOut: int = 0
	for objEvent: NewsEvent in arrEvents:
		if objEvent.is_on() and objEvent.resKind.bolRace:
			intOut += objEvent.resKind.intRacers
	return intOut


## How much more a delivery at a world position to one of a people changes: your standing with them, and with their
## rival (x, y), as times the usual.
func standing_times(fltX: float, fltZ: float, intPeople: int) -> Vector2:
	var vc2Out: Vector2 = Vector2.ONE
	var intFaction: int = CityFactions.of_people(intPeople)
	for objEvent: NewsEvent in going_on():
		if objEvent.resKind.fltStanding != 1.0 and objEvent.holds(fltX, fltZ):
			vc2Out.x *= objEvent.resKind.fltStanding
		if objEvent.resKind.fltDispute > 0.0 and (intFaction == objEvent.intFaction or intFaction == objEvent.intRival):
			vc2Out.y *= objEvent.resKind.fltDispute
	return vc2Out


## Whether the pumps of the garage at this world position are dry. The same ones all through the event.
func is_dry(fltX: float, fltZ: float) -> bool:
	for objEvent: NewsEvent in going_on():
		if objEvent.resKind.fltDry > 0.0 and CitySettings.rand01([objEvent.intRoll, roundi(fltX), roundi(fltZ)]) < objEvent.resKind.fltDry:
			return true
	return false


# ---------------------------------------------------------------- the running of it

func _process(fltDelta: float) -> void:
	if resSettings == null or not nodClock.bolRunning:
		return
	if not nodClock.has_shifts():
		fltOwn += fltDelta
	if intTask >= 0 and WorkerThreadPool.is_task_completed(intTask):
		WorkerThreadPool.wait_for_task_completion(intTask)
		intTask = -1
		_finish()
	fltWait -= fltDelta
	if fltWait > 0.0:
		return
	fltWait = FLT_TICK
	if nodClock.has_shifts() and nodHome.bolSearched and (not bolPlanned or intPlannedFor != nodClock.intNightSeed or intPlannedAt != nodHome.intBase):
		_plan()
	if nodClock.has_shifts() and bolPlanned and vc2iDesert != Vector2i(nodClock.intNight, nodClock.intShift) and is_out_there():
		_plan_desert()
	for objEvent: NewsEvent in arrEvents.duplicate():
		_run(objEvent)


func _run(objEvent: NewsEvent) -> void:
	if not objEvent.bolPlaced:
		if now() >= objEvent.fltSaid - FLT_AHEAD and intTask < 0 and nodHome.bolSearched and nodStreamer.first_ring_ready():
			_start_placing(objEvent)
		return
	if objEvent.intState == NewsEvent.State.PLANNED and now() >= objEvent.fltSaid:
		objEvent.intState = NewsEvent.State.SOON
		print("[News] %s, %s" % [objEvent.title(), when_text(objEvent)])
		if now() < objEvent.fltFrom:
			announced.emit(objEvent)
	if objEvent.intState == NewsEvent.State.SOON and now() >= objEvent.fltFrom:
		objEvent.intState = NewsEvent.State.ON
		print("[News] %s: %s" % [objEvent.title(), when_text(objEvent)])
		_tell_roads()
		started.emit(objEvent)
	if objEvent.is_on() and now() >= objEvent.fltTo:
		stop(objEvent)


## Ends an event, or drops one that is still to come.
func stop(objEvent: NewsEvent) -> void:
	var bolWasOn: bool = objEvent.is_on()
	objEvent.intState = NewsEvent.State.OVER
	arrEvents.erase(objEvent)
	if bolWasOn:
		print("[News] Over: %s" % objEvent.title())
		_tell_roads()
	ended.emit(objEvent)


## New closed and jammed roads for the routes and the traffic.
func _tell_roads() -> void:
	var objRoads: RoadState = RoadState.new()
	objRoads.fltJamCost = resSettings.fltJamCost
	objRoads.fltFloodSpeed = resSettings.fltFloodTraffic
	for objEvent: NewsEvent in going_on():
		objRoads.arrClosures.append_array(objEvent.arrClosures)
		if objEvent.resKind.bolJam:
			objRoads.arrJams.append(objEvent)
		if objEvent.resKind.bolRace:
			objRoads.arrRaces.append(objEvent)
		if objEvent.resKind.bolBlackout:
			objRoads.arrDark.append(objEvent)
		if objEvent.resKind.bolFlood:
			objRoads.arrFloods.append(objEvent)
	RoadState.set_current(objRoads)


## Starts an event of this kind, whatever the time. It is announced first if its kind is, only not for long.
func start_now(resKind: Mission) -> NewsEvent:
	var objEvent: NewsEvent = NewsEvent.new()
	objEvent.resKind = resKind
	objEvent.intRoll = randi()
	objEvent.fltSaid = now()
	objEvent.fltFrom = now() + (FLT_BY_HAND if resKind.fltNoticeMinutes > 0.0 else 0.0)
	objEvent.fltTo = objEvent.fltFrom + (FLT_BY_HAND_SHIFT if resKind.bolWholeShift else resKind.vc2LastsMinutes.y * minute())
	arrEvents.append(objEvent)
	return objEvent


## Starts one whose place has been found already (MissionRunner), for this many seconds.
func begin(objEvent: NewsEvent, fltSeconds: float) -> void:
	objEvent.fltSaid = now()
	objEvent.fltFrom = now()
	objEvent.fltTo = now() + fltSeconds
	arrEvents.append(objEvent)
	fltWait = 0.0


## Whether the weather is what it needs when it starts.
func _suits_weather(objEvent: NewsEvent) -> bool:
	if nodWeather == null or not nodClock.has_shifts():
		return true
	return (objEvent.resKind as Mission).is_weather(nodWeather.kind_at(objEvent.fltFrom / (nodClock.resSettings.night_minutes() * 60.0)))


## Brings news of one of these kinds (NewsKind.strId), to start between two moments on the clock and be over by a third, unless some
## is coming in that time already. False if there is no room for it.
func bring(arrIds: Array[String], fltEarliest: float, fltLatest: float, fltOver: float) -> bool:
	for objEvent: NewsEvent in arrEvents:
		if arrIds.has(objEvent.resKind.strId) and objEvent.fltFrom < fltOver:
			return true
	var arrOf: Array[Mission] = []
	for resKind: Mission in arrKinds:
		if resKind.bolOn and arrIds.has(resKind.strId) and not (resKind.bolJam and GameSettings.intTraffic == 0):
			arrOf.append(resKind)
	for intTry: int in range(20):
		if arrOf.is_empty():
			return false
		var objNew: NewsEvent = NewsEvent.new()
		objNew.resKind = arrOf[randi() % arrOf.size()]
		objNew.intRoll = randi()
		objNew.fltFrom = randf_range(fltEarliest, fltLatest)
		objNew.fltTo = objNew.fltFrom + randf_range(objNew.resKind.vc2LastsMinutes.x, objNew.resKind.vc2LastsMinutes.y) * minute()
		objNew.fltSaid = maxf(objNew.fltFrom - objNew.resKind.fltNoticeMinutes * minute(), now())
		if objNew.fltTo <= fltOver and _is_clear(objNew, arrEvents) and _suits_weather(objNew):
			arrEvents.append(objNew)
			print("[News] Also tonight: %s, %s to %s" % [objNew.short_name(), time_text(objNew.fltFrom), time_text(objNew.fltTo)])
			return true
	return false


# ---------------------------------------------------------------- the night's plan

## Picks the night's events. Those already over by now (a saved game) are left out.
func _plan() -> void:
	for objOld: NewsEvent in arrEvents.duplicate():
		stop(objOld)
	bolPlanned = true
	intPlannedFor = nodClock.intNightSeed
	intPlannedAt = nodHome.intBase
	vc2iDesert = Vector2i(-1, -1)
	if MissionTry.is_on():
		return # Only what is being tried out.
	if nodHome.intBase == ShiftBases.Base.DESERT:
		return # Too far from the city.
	var objRandom: RandomNumberGenerator = RandomNumberGenerator.new()
	objRandom.seed = intPlannedFor + 31
	var arrLeft: Array[Mission] = []
	for resKind: Mission in arrKinds:
		if resKind.bolOn and not resKind.bolDesert and resKind.fltWeight > 0.0 and not ((resKind.bolJam or resKind.bolRace) and GameSettings.intTraffic == 0):
			arrLeft.append(resKind)
	var arrPlan: Array[NewsEvent] = []
	for intI: int in range(objRandom.randi_range(resSettings.intLeast, maxi(resSettings.intMost, resSettings.intLeast))):
		if arrLeft.is_empty():
			break
		var resPicked: Mission = _pick(arrLeft, objRandom)
		arrLeft.erase(resPicked)
		for intTry: int in range(20):
			var objEvent: NewsEvent = _event_for(resPicked, objRandom)
			if objEvent != null and _is_clear(objEvent, arrPlan) and _suits_weather(objEvent):
				arrPlan.append(objEvent)
				break
	arrPlan.sort_custom(func(objA: NewsEvent, objB: NewsEvent) -> bool: return objA.fltFrom < objB.fltFrom)
	for objEvent: NewsEvent in arrPlan:
		print("[News] Tonight: %s, %s to %s" % [objEvent.short_name(), time_text(objEvent.fltFrom), time_text(objEvent.fltTo)])
		if objEvent.fltTo > now() + 1.0:
			arrEvents.append(objEvent)


## Out in the desert, or on a shift from there.
func is_out_there() -> bool:
	if nodHome.intBase == ShiftBases.Base.DESERT:
		return true
	var vc3At: Vector3 = nodPlayer.where() if nodPlayer.bolPlaying else nodCamera.global_position
	return CityGen.terrain_at(nodOrigin.world_x(vc3At.x), nodOrigin.world_z(vc3At.z)) == CityTerrainType.Type.DESERT


## The desert's news for what is left of this shift: one after the other, the same ones every time for the same night and shift.
func _plan_desert() -> void:
	vc2iDesert = Vector2i(nodClock.intNight, nodClock.intShift)
	if MissionTry.is_on():
		return
	var objRandom: RandomNumberGenerator = RandomNumberGenerator.new()
	objRandom.seed = CitySettings.hash_ints([nodClock.intNightSeed, nodClock.intShift, 57])
	var arrLeft: Array[Mission] = arrKinds.filter(func(resKind: Mission) -> bool: return resKind.bolDesert and resKind.bolOn and resKind.fltWeight > 0.0)
	var intCount: int = mini(objRandom.randi_range(resSettings.intDesertLeast, maxi(resSettings.intDesertMost, resSettings.intDesertLeast)), arrLeft.size())
	var fltShift: float = nodClock.resSettings.fltShiftMinutes * 60.0
	var fltEnd: float = now() + nodClock.shift_left()
	var fltEach: float = (fltShift - resSettings.fltQuietMinutes * minute()) / float(maxi(intCount, 1))
	for intI: int in range(intCount):
		var objEvent: NewsEvent = NewsEvent.new()
		objEvent.resKind = _pick(arrLeft, objRandom)
		objEvent.intRoll = objRandom.randi()
		arrLeft.erase(objEvent.resKind)
		var fltLasts: float = objRandom.randf_range(objEvent.resKind.vc2LastsMinutes.x, objEvent.resKind.vc2LastsMinutes.y) * minute()
		objEvent.fltFrom = fltEnd - fltEach * float(intCount - intI) + objRandom.randf() * maxf(fltEach - fltLasts - FLT_APART * 0.5 * minute(), 0.0)
		objEvent.fltTo = objEvent.fltFrom + fltLasts
		objEvent.fltSaid = objEvent.fltFrom - objEvent.resKind.fltNoticeMinutes * minute()
		if objEvent.fltTo > now() + 1.0 and _suits_weather(objEvent):
			print("[News] In the desert: %s, %s to %s" % [objEvent.short_name(), time_text(objEvent.fltFrom), time_text(objEvent.fltTo)])
			arrEvents.append(objEvent)


static func _pick(arrFrom: Array[Mission], objRandom: RandomNumberGenerator) -> Mission:
	var fltTotal: float = 0.0
	for resKind: Mission in arrFrom:
		fltTotal += resKind.fltWeight
	var fltPick: float = objRandom.randf() * fltTotal
	for resKind: Mission in arrFrom:
		fltPick -= resKind.fltWeight
		if fltPick <= 0.0:
			return resKind
	return arrFrom[-1]


## An event of a kind at some time tonight, or null if it can't be fitted in.
func _event_for(resKind: Mission, objRandom: RandomNumberGenerator) -> NewsEvent:
	var objOut: NewsEvent = NewsEvent.new()
	objOut.resKind = resKind
	objOut.intRoll = objRandom.randi()
	var resNight: NightSettings = nodClock.resSettings
	var fltNight: float = resNight.night_minutes() * 60.0
	if resKind.bolWholeShift:
		var fltShift: float = fltNight / float(resNight.intShifts)
		objOut.fltFrom = float(objRandom.randi_range(0, resNight.intShifts - 1)) * fltShift
		objOut.fltTo = objOut.fltFrom + fltShift
	else:
		var fltHour: float = resKind.fltHourFrom + objRandom.randf() * fposmod(resKind.fltHourTo - resKind.fltHourFrom, 24.0)
		objOut.fltFrom = fposmod(fltHour - resNight.fltStartHour, 24.0) * 60.0 * minute()
		objOut.fltTo = objOut.fltFrom + objRandom.randf_range(resKind.vc2LastsMinutes.x, resKind.vc2LastsMinutes.y) * minute()
		if objOut.fltFrom < resSettings.fltQuietMinutes * minute() or objOut.fltTo > fltNight:
			return null
	objOut.fltSaid = objOut.fltFrom - resKind.fltNoticeMinutes * minute()
	return objOut


func _is_clear(objEvent: NewsEvent, arrPlan: Array[NewsEvent]) -> bool:
	for objOther: NewsEvent in arrPlan:
		if objEvent.fltSaid < objOther.fltTo + FLT_APART * minute() and objOther.fltSaid < objEvent.fltTo + FLT_APART * minute():
			return false
	return true


# ---------------------------------------------------------------- finding places

func _start_placing(objEvent: NewsEvent) -> void:
	objPlacing = objEvent
	bolFound = false
	intTask = WorkerThreadPool.add_task(_place.bind(make_place(), objEvent), false, "News event")


## Looks for places near your pizza place, on a worker thread.
func make_place() -> NewsPlace:
	var objPlace: NewsPlace = NewsPlace.new()
	objPlace.objLayout = objLayout
	objPlace.intChecks = resSettings.intChecks
	objPlace.dicReady = CityWaypoint.ready_layouts(nodStreamer)
	objPlace.fltHomeX = nodOrigin.world_x(nodCamera.global_position.x)
	objPlace.fltHomeZ = nodOrigin.world_z(nodCamera.global_position.z)
	if nodHome.objHome != null:
		objPlace.fltHomeX = nodHome.objHome.fltX
		objPlace.fltHomeZ = nodHome.objHome.fltZ
	return objPlace


## On a worker thread: bolFound is only read once the task is done.
func _place(objPlace: NewsPlace, objEvent: NewsEvent) -> void:
	bolFound = objPlace.find(objEvent)


func _finish() -> void:
	var objEvent: NewsEvent = objPlacing
	objPlacing = null
	if not bolFound:
		print("[News] Nowhere for: %s" % objEvent.short_name())
		arrEvents.erase(objEvent)
		nowhere.emit(objEvent)
		return
	# Finding it took a moment: one started by hand still has its notice.
	if arrEvents.has(objEvent) and objEvent.fltSaid > now() - 5.0 and objEvent.fltSaid < now():
		var fltLate: float = now() - objEvent.fltSaid
		objEvent.fltFrom += fltLate
		objEvent.fltTo += fltLate


func _exit_tree() -> void:
	if intTask >= 0:
		WorkerThreadPool.wait_for_task_completion(intTask)
		intTask = -1
	RoadState.set_current(RoadState.new())


# ---------------------------------------------------------------- the rest of what the traffic and the trains ask (StreetEvents)

func race_band() -> String:
	return resSettings.strRaceBand


func check_seconds() -> float:
	return resSettings.fltCheckSeconds


func tell(strText: String, fltSeconds: float) -> void:
	nodPlayer.say(strText, fltSeconds)


func jam_cars() -> int:
	return resSettings.intJamCars


func jam_reach() -> float:
	return resSettings.fltJamReach


func jam_goes() -> Vector2:
	return resSettings.vc2JamGoes


func jam_wide() -> float:
	return resSettings.fltJamWide
