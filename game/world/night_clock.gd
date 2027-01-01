class_name NightClock
extends Node
## Runs the night in the world: a full night (NightSettings), machine time, or one of the frozen
## times, which never end. A full night is a few shifts of play (stopped while the game is paused).
## When a shift's time is up the clock waits, for as long as the player likes, until next_shift():
## CityHome calls the player in for their break at the pizza place, and World opens it.
## Machine time can't wait, so it has no shifts. The clock says when dawn begins and when the night
## is over; what happens then is the delivery game's business.
##
## Used by CityWorld, which starts it once the loading cover is gone and asks values() for the look.
## For the game: hour() is the time, bolWaiting that a shift is over (no new orders), and the
## signals shift_ended, shift_started and night_over.

## The first light: the last fltDawnMinutes have begun.
signal dawn_started
## The sun has just broken the horizon. Sent once a night, also if a machine-time night was already
## over when the clock started.
signal night_over
## A shift's time is up (0: the first), and the clock waits; or one begins.
signal shift_ended(intShift: int)
signal shift_started(intShift: int)

var resSettings: NightSettings
## CityNight.TimeOfNight.
var intTime: int = CityNight.TimeOfNight.MIDNIGHT
## Seconds of a full night played so far.
var fltElapsed: float = 0.0
## Which night it is (0: the first), the shift being worked (0: the first), and whether that shift
## is over and the clock waits.
var intNight: int = 0
var intShift: int = 0
var bolWaiting: bool = false
## What this night's weather and traffic are rolled from.
var intNightSeed: int = 0
## The same for the night after, so a saved game carries on with the night it would have had.
var intNextSeed: int = 0
var bolRunning: bool = false
var bolDawnSent: bool = false
var bolOverSent: bool = false


func setup(resNewSettings: NightSettings, intNewTime: int) -> void:
	resSettings = resNewSettings
	intTime = intNewTime
	intNightSeed = randi()
	intNextSeed = randi()


## Goes on from a saved game: the start of a shift.
func restore(intSavedNight: int, intSavedShift: int, intSavedSeed: int) -> void:
	intNight = maxi(intSavedNight, 0)
	intShift = clampi(intSavedShift, 0, resSettings.intShifts - 1)
	intNightSeed = intSavedSeed
	fltElapsed = float(intShift) * _shift_seconds()


## Begins this many seconds into the night, somewhere in a shift.
func skip_to(fltSeconds: float) -> void:
	fltElapsed = fltSeconds
	intShift = clampi(floori(fltSeconds / _shift_seconds()), 0, resSettings.intShifts - 1)


func start() -> void:
	bolRunning = true


func _process(fltDelta: float) -> void:
	if not bolRunning or not ends():
		return
	if has_shifts():
		if bolWaiting:
			return
		fltElapsed = minf(fltElapsed + fltDelta, float(intShift + 1) * _shift_seconds())
	var fltDawn: float = dawn()
	if fltDawn > 0.0 and not bolDawnSent:
		bolDawnSent = true
		print("[Night] Dawn begins")
		dawn_started.emit()
	if has_shifts() and shift_left() <= 0.0:
		bolWaiting = true
		print("[Night] Shift %d of %d is over: the clock waits at %s" % [intShift + 1, resSettings.intShifts, NightSettings.watch_text(hour())])
		shift_ended.emit(intShift)
	if fltDawn >= 1.0 and not bolOverSent:
		bolOverSent = true
		print("[Night] The sun is up: the night is over")
		night_over.emit()


## After the break: the next shift, or after the last one the next night's first.
func next_shift() -> void:
	if not bolWaiting:
		return
	bolWaiting = false
	if is_last_shift():
		intNight += 1
		intShift = 0
		intNightSeed = intNextSeed
		intNextSeed = randi()
		fltElapsed = 0.0
		bolDawnSent = false
		bolOverSent = false
	else:
		intShift += 1
	print("[Night] Night %d, shift %d of %d begins" % [intNight + 1, intShift + 1, resSettings.intShifts])
	shift_started.emit(intShift)


## What comes after this shift: {night, shift, seed}, for the saved game.
func next_up() -> Dictionary:
	if is_last_shift():
		return {"night": intNight + 1, "shift": 0, "seed": intNextSeed}
	return {"night": intNight, "shift": intShift + 1, "seed": intNightSeed}


func has_shifts() -> bool:
	return intTime == CityNight.TimeOfNight.FULL_NIGHT


func is_last_shift() -> bool:
	return intShift >= resSettings.intShifts - 1


func _shift_seconds() -> float:
	return resSettings.night_minutes() * 60.0 / float(resSettings.intShifts)


## Seconds left of the shift.
func shift_left() -> float:
	return float(intShift + 1) * _shift_seconds() - fltElapsed


## Whether this kind of night has an end (the frozen times don't).
func ends() -> bool:
	return intTime == CityNight.TimeOfNight.FULL_NIGHT or intTime == CityNight.TimeOfNight.CLOCK


func is_over() -> bool:
	return bolOverSent


## The time of day, 0 to 24. The frozen times have the hour they look like.
func hour() -> float:
	match intTime:
		CityNight.TimeOfNight.FULL_NIGHT:
			return resSettings.hour_at(share())
		CityNight.TimeOfNight.CLOCK:
			return CityNight.clock_hour()
		CityNight.TimeOfNight.DUSK:
			return 21.0
		CityNight.TimeOfNight.BEFORE_DAWN:
			return 5.0
		CityNight.TimeOfNight.MIDDAY:
			return 12.0
	return 0.0


## How far dawn has come: 0 through the night, 1 as the sun breaks the horizon, more after that.
func dawn() -> float:
	if intTime == CityNight.TimeOfNight.CLOCK:
		return CityNight.dawn_at_hour(CityNight.clock_hour(), resSettings)
	if intTime == CityNight.TimeOfNight.FULL_NIGHT:
		var fltNight: float = resSettings.night_minutes() * 60.0
		var fltDawn: float = clampf(resSettings.fltDawnMinutes * 60.0, 1.0, maxf(fltNight, 1.0))
		return maxf(1.0 + (fltElapsed - fltNight) / fltDawn, 0.0)
	return 0.0


## How much of the night has gone: 0 as it starts, 1 at sunrise. Only for nights that end.
func share() -> float:
	if intTime == CityNight.TimeOfNight.CLOCK:
		return resSettings.hours_into_night(CityNight.clock_hour()) / resSettings.night_hours()
	return fltElapsed / maxf(resSettings.night_minutes() * 60.0, 1.0)


## True while the look is changing quickly enough to be brought up to date several times a second.
func is_changing() -> bool:
	var fltDawn: float = dawn()
	return ends() and not bolWaiting and fltDawn > 0.0 and fltDawn < CityNight.FLT_MORNING


## The look now (CityNight.apply_time).
func values() -> Dictionary:
	if intTime == CityNight.TimeOfNight.FULL_NIGHT:
		return CityNight.dawn_values(dawn())
	return CityNight.time_values(intTime, resSettings)


## For the phone and the overlay: "10:15 pm  ·  shift 1 of 3, 11:40 left".
func text() -> String:
	if not has_shifts():
		return CityNight.short_name(intTime)
	return "%s  ·  shift %d of %d, %s" % [NightSettings.watch_text(hour()), intShift + 1, resSettings.intShifts, left_text()]


## "11:40 left", or "over".
func left_text() -> String:
	var intLeft: int = ceili(shift_left())
	if bolWaiting or intLeft <= 0:
		return "over"
	@warning_ignore("integer_division")
	return "%d:%02d left" % [intLeft / 60, intLeft % 60]
