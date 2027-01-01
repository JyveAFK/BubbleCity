class_name NightSettings
extends Resource
## How long a night lasts and when it is night on the machine's own clock. The values in use are
## in bubble_city/world/night_settings.tres: open it in the inspector to change them. Shared by the title
## screen and the world (NightClock).

const STR_PATH: String = "res://bubble_city/world/night_settings.tres"

@export_group("Full night")
## A full night is this many shifts, each this many minutes of real time, with a break at the pizza
## place after each. To look at the dawn, set one shift as short as the dawn.
@export_range(1, 12) var intShifts: int = 3
@export_range(1.0, 120.0, 0.5, "or_greater") var fltShiftMinutes: float = 20.0
## The hours the night runs over on the game's clock: from the first shift's start to sunrise.
@export_range(0.0, 24.0, 0.25) var fltStartHour: float = 21.0
@export_range(0.0, 24.0, 0.25) var fltEndHour: float = 6.0
## The last minutes of the night, over which it gets light. Machine time uses it too.
@export_range(0.5, 60.0, 0.5, "or_greater") var fltDawnMinutes: float = 5.0

@export_group("Machine time")
## Night on the machine's clock: from this hour to this hour, with sunrise at the end (20.5 is
## 20:30).
@export_range(0.0, 24.0, 0.25) var fltNightFrom: float = 20.0
@export_range(0.0, 24.0, 0.25) var fltNightTo: float = 6.0


static func load_shared() -> NightSettings:
	var resOut: NightSettings = load(STR_PATH) as NightSettings
	return resOut if resOut != null else NightSettings.new()


## Minutes of real time from the start of a full night to sunrise, the breaks left out.
func night_minutes() -> float:
	return maxf(float(intShifts) * fltShiftMinutes, 0.01)


## The game clock's hour (0 to 24) when this much of a full night has gone (0 to 1).
func hour_at(fltShare: float) -> float:
	var fltHours: float = fposmod(fltEndHour - fltStartHour, 24.0)
	return fposmod(fltStartHour + (fltHours if fltHours > 0.0 else 24.0) * fltShare, 24.0)


## A machine-time night's length, hours.
func night_hours() -> float:
	var fltHours: float = fposmod(fltNightTo - fltNightFrom, 24.0)
	return fltHours if fltHours > 0.0 else 24.0


## Hours since the machine-time night last began (0 to 24).
func hours_into_night(fltHour: float) -> float:
	return fposmod(fltHour - fltNightFrom, 24.0)


func is_night(fltHour: float) -> bool:
	return hours_into_night(fltHour) < night_hours()


## Whole minutes since midnight at an hour of the day.
static func minutes_of(fltHour: float) -> int:
	return posmod(floori(fltHour * 60.0 + 0.001), 24 * 60)


## An hour of the day as text: 20.5 is "20:30".
static func hour_text(fltHour: float) -> String:
	var intMinutes: int = minutes_of(fltHour)
	@warning_ignore("integer_division")
	return "%02d:%02d" % [intMinutes / 60, intMinutes % 60]


## The same the way a watch says it: 22.25 is "10:15 pm".
static func watch_text(fltHour: float) -> String:
	var intMinutes: int = minutes_of(fltHour)
	@warning_ignore("integer_division")
	var intHour: int = intMinutes / 60
	return "%d:%02d %s" % [posmod(intHour - 1, 12) + 1, intMinutes % 60, "am" if intHour < 12 else "pm"]
