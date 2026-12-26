class_name NightSettings
extends Resource
## How long a night lasts and when it is night on the machine's own clock. The values in use are
## in game/world/night_settings.tres: open it in the inspector to change them. Shared by the title
## screen and the world (NightClock).

const STR_PATH: String = "res://game/world/night_settings.tres"

@export_group("Full night")
## Minutes of real time from the start of a full night to sunrise. Set it as short as the dawn
## to start right at the first light.
@export_range(1.0, 240.0, 0.5, "or_greater") var fltNightMinutes: float = 30.0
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


## A machine-time night's length, hours.
func night_hours() -> float:
	var fltHours: float = fposmod(fltNightTo - fltNightFrom, 24.0)
	return fltHours if fltHours > 0.0 else 24.0


## Hours since the machine-time night last began (0 to 24).
func hours_into_night(fltHour: float) -> float:
	return fposmod(fltHour - fltNightFrom, 24.0)


func is_night(fltHour: float) -> bool:
	return hours_into_night(fltHour) < night_hours()


## An hour of the day as text: 20.5 is "20:30".
static func hour_text(fltHour: float) -> String:
	var intMinutes: int = posmod(floori(fltHour * 60.0 + 0.001), 24 * 60)
	@warning_ignore("integer_division")
	return "%02d:%02d" % [intMinutes / 60, intMinutes % 60]
