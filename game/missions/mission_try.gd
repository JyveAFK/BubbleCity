class_name MissionTry
extends Node
## A mission being tried out from the mission editor ("Try it"): while resTry is set, World starts a full night at a time that suits it,
## skips the StartScreen, lends you every vehicle, saves nothing and has one of these, which starts the mission at once and says yes for
## you. Nothing else is in the news. The pause menu leads back to the editor, or starts the mission again.

const STR_EDITOR: String = "res://game/missions/editor/mission_editor.tscn"
## At least this many minutes of the shift are left to try it in.
const FLT_ROOM: float = 12.0
## You get this long to read what they ask before it is accepted for you, and between one try and the next, seconds.
const FLT_READ: float = 2.5
const FLT_AGAIN: float = 0.5
## The news of the mission lasts at least this long, seconds.
const FLT_LASTS: float = 900.0

## The mission as it is in the editor, saved or not; null in an ordinary game.
static var resTry: Mission = null


static func is_on() -> bool:
	return resTry != null


## Seconds into the night to begin at: the start of its hours, or of the shift after if that shift is nearly over.
static func start_at(resNight: NightSettings) -> float:
	var fltHours: float = fposmod(resNight.fltEndHour - resNight.fltStartHour, 24.0)
	var fltInto: float = fposmod(resTry.fltHourFrom - resNight.fltStartHour, 24.0)
	if fltInto >= fltHours:
		return 0.0
	var fltShift: float = resNight.fltShiftMinutes * 60.0
	var fltAt: float = fltInto / fltHours * resNight.night_minutes() * 60.0
	var fltLeft: float = fltShift - fposmod(fltAt, fltShift)
	if resTry.is_whole(): # It wants all of one.
		return floorf(fltAt / fltShift) * fltShift
	if fltLeft < FLT_ROOM * 60.0:
		# The next one, or back a little in the last.
		fltAt += fltLeft if fltAt + fltLeft < resNight.night_minutes() * 60.0 - 1.0 else fltLeft - FLT_ROOM * 60.0
	return fltAt


## The weather it wants, as the title screen would fix it (CityWeather.Choice).
static func weather() -> int:
	match resTry.intWeather:
		Mission.Weather.DRY:
			return CityWeather.Choice.DRY
		Mission.Weather.RAIN:
			return CityWeather.Choice.DOWNPOUR
	return GameSettings.intWeather


## The vehicle to start on (CityPlayer.Mode): the car, or a big van for what the car has no room for.
static func vehicle() -> int:
	return int(CityPlayer.Mode.CAR if resTry.units_needed(resTry.intStops) <= LoadoutSettings.load_shared().carries(CityPlayer.Mode.CAR) else CityPlayer.Mode.BIG_VAN)


# ---------------------------------------------------------------- in the world

var arrRunners: Array[MissionRunner] = []
var nodNews: CityNews
var nodHome: CityHome
var nodPlayer: CityPlayer
var nodStreamer: CityStreamer
## Starts the shift: called once your pizza place has been found.
var cbShift: Callable
var bolShift: bool = false
var bolStarted: bool = false
## You have had time to read what they ask.
var bolAsked: bool = false
var objEvent: NewsEvent = null
var fltWait: float = 0.0


func setup(arrRunnersIn: Array[MissionRunner], nodDelivery: CityDelivery, cbShiftIn: Callable) -> void:
	arrRunners = arrRunnersIn
	nodNews = nodDelivery.nodNews
	nodHome = nodDelivery.nodHome
	nodPlayer = nodDelivery.nodPlayer
	nodStreamer = nodDelivery.nodStreamer
	cbShift = cbShiftIn
	nodNews.nowhere.connect(func(_objEvent: NewsEvent) -> void: _say_nowhere())
	for nodRunner: MissionRunner in arrRunners:
		nodRunner.nowhere.connect(_say_nowhere)
	set_process(false)


## The loading cover is gone.
func begin() -> void:
	set_process(true)


## The same mission from the start, somewhere else perhaps.
func again() -> void:
	for nodRunner: MissionRunner in arrRunners:
		nodRunner.refuse()
	for objOld: NewsEvent in nodNews.arrEvents.duplicate():
		nodNews.stop(objOld)
	objEvent = null
	bolStarted = false
	bolAsked = false
	fltWait = FLT_AGAIN


func _process(fltDelta: float) -> void:
	if not nodHome.bolSearched:
		return
	if not bolShift:
		bolShift = true
		cbShift.call()
		return
	fltWait -= fltDelta
	if fltWait > 0.0 or not nodNews.bolPlanned or not nodPlayer.bolPlaying or nodPlayer.bolWaiting or not nodStreamer.first_ring_ready():
		return
	if not bolStarted:
		bolStarted = true
		_start()
		return
	# A job with the news is asked once that is on.
	if objEvent != null and objEvent.is_on() and resTry.has_job():
		arrRunners[0].start([resTry], objEvent)
		objEvent = null
	for nodRunner: MissionRunner in arrRunners:
		if nodRunner.intState == MissionRunner.State.OFFERED:
			if bolAsked:
				nodRunner.accept()
			else:
				fltWait = FLT_READ
			bolAsked = not bolAsked


func _start() -> void:
	if [Mission.Comes.PHONE, Mission.Comes.SHIFT, Mission.Comes.PART].has(resTry.intComes):
		arrRunners[1].start([resTry], null)
		return
	var resNews: Mission = resTry
	if resTry.intComes == Mission.Comes.WITH_NEWS:
		resNews = MissionLibrary.by_id(resTry.arrNews[0]) if not resTry.arrNews.is_empty() else null
	if resNews == null:
		nodPlayer.say("This mission waits for news, but none is picked for it", 15.0)
		return
	objEvent = nodNews.start_now(resNews)
	objEvent.fltFrom = objEvent.fltSaid
	if resTry.has_job():
		objEvent.fltTo = maxf(objEvent.fltTo, objEvent.fltFrom + FLT_LASTS)


func _say_nowhere() -> void:
	nodPlayer.say("There is no place for this mission round here. The pause menu can start it again, and leads back to the editor", 15.0)
