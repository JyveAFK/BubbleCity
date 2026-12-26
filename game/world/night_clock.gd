class_name NightClock
extends Node
## Runs the night in the world: a full night (NightSettings.fltNightMinutes of play, stopped while
## the game is paused), machine time, or one of the frozen times, which never end. It says when
## dawn begins and when the night is over; what happens then is the delivery game's business: here
## the city just goes on into the morning.
##
## Used by world.gd, which starts it once the loading cover is gone and asks values() for the look.
## For the game: connect to night_over (World's nodNightClock), or ask is_over().

## The first light: the last fltDawnMinutes have begun.
signal dawn_started
## The sun has just broken the horizon. Sent once a session, also if a machine-time night was already
## over when the clock started.
signal night_over

var resSettings: NightSettings
## CityNight.TimeOfNight.
var intTime: int = CityNight.TimeOfNight.MIDNIGHT
## Seconds of a full night played so far.
var fltElapsed: float = 0.0
var bolRunning: bool = false
var bolDawnSent: bool = false
var bolOverSent: bool = false


func setup(resNewSettings: NightSettings, intNewTime: int) -> void:
	resSettings = resNewSettings
	intTime = intNewTime


func start() -> void:
	bolRunning = true


func _process(fltDelta: float) -> void:
	if not bolRunning or not ends():
		return
	fltElapsed += fltDelta
	var fltDawn: float = dawn()
	if fltDawn > 0.0 and not bolDawnSent:
		bolDawnSent = true
		print("[Night] Dawn begins")
		dawn_started.emit()
	if fltDawn >= 1.0 and not bolOverSent:
		bolOverSent = true
		print("[Night] The sun is up: the night is over")
		night_over.emit()


## Whether this kind of night has an end (the frozen times don't).
func ends() -> bool:
	return intTime == CityNight.TimeOfNight.FULL_NIGHT or intTime == CityNight.TimeOfNight.CLOCK


func is_over() -> bool:
	return bolOverSent


## How far dawn has come: 0 through the night, 1 as the sun breaks the horizon, more after that.
func dawn() -> float:
	if intTime == CityNight.TimeOfNight.CLOCK:
		return CityNight.dawn_at_hour(CityNight.clock_hour(), resSettings)
	if intTime == CityNight.TimeOfNight.FULL_NIGHT:
		var fltNight: float = resSettings.fltNightMinutes * 60.0
		var fltDawn: float = clampf(resSettings.fltDawnMinutes * 60.0, 1.0, maxf(fltNight, 1.0))
		return maxf(1.0 + (fltElapsed - fltNight) / fltDawn, 0.0)
	return 0.0


## How much of the night has gone: 0 as it starts, 1 at sunrise. Only for nights that end.
func share() -> float:
	if intTime == CityNight.TimeOfNight.CLOCK:
		return resSettings.hours_into_night(CityNight.clock_hour()) / resSettings.night_hours()
	return fltElapsed / maxf(resSettings.fltNightMinutes * 60.0, 1.0)


## True while the look is changing quickly enough to be brought up to date several times a second.
func is_changing() -> bool:
	var fltDawn: float = dawn()
	return ends() and fltDawn > 0.0 and fltDawn < CityNight.FLT_MORNING


## The look now (CityNight.apply_time).
func values() -> Dictionary:
	if intTime == CityNight.TimeOfNight.FULL_NIGHT:
		return CityNight.dawn_values(dawn())
	return CityNight.time_values(intTime, resSettings)


## For the overlay: "Full night, 24:10 to sunrise".
func text() -> String:
	if intTime == CityNight.TimeOfNight.FULL_NIGHT:
		var intLeft: int = ceili(resSettings.fltNightMinutes * 60.0 - fltElapsed)
		if intLeft <= 0:
			return "Full night, the sun is up"
		@warning_ignore("integer_division")
		return "Full night, %d:%02d to sunrise" % [intLeft / 60, intLeft % 60]
	return CityNight.short_name(intTime)
