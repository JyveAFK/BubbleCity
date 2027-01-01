class_name WeatherSettings
extends Resource
## What the weather does over a night. The values in use are in bubble_city/world/weather_settings.tres:
## open it in the inspector to change them. Used by CityWeather.
##
## A night starts with one kind of weather, which lasts a share of the night and then leaves it dry;
## rarely another kind comes in the early hours. A year of seasons can later be one of these
## resources a season.

const STR_PATH: String = "res://bubble_city/world/weather_settings.tres"

@export_group("How often")
## How likely a night is to start dry, with drizzle or with a downpour, against each other.
@export_range(0.0, 10.0, 0.05, "or_greater") var fltDry: float = 0.15
@export_range(0.0, 10.0, 0.05, "or_greater") var fltDrizzle: float = 0.65
@export_range(0.0, 10.0, 0.05, "or_greater") var fltDownpour: float = 0.2

@export_group("How long")
## The first kind lasts between these shares of the night.
@export_range(0.0, 1.0, 0.01) var fltLastsMin: float = 0.4
@export_range(0.0, 1.0, 0.01) var fltLastsMax: float = 0.8
## How likely another kind is to come late in the night (0 never, 1 always), from which share of
## the night on, and the longest share it lasts.
@export_range(0.0, 1.0, 0.01) var fltSecondChance: float = 0.12
@export_range(0.0, 1.0, 0.01) var fltSecondFrom: float = 0.65
@export_range(0.0, 1.0, 0.01) var fltSecondLasts: float = 0.2
## Minutes for rain to come on fully, or to stop.
@export_range(0.05, 30.0, 0.05, "or_greater") var fltFadeMinutes: float = 1.0

@export_group("How hard")
## How hard it rains, 0 to 1 (1: every drop there is).
@export_range(0.0, 1.0, 0.01) var fltDrizzleStrength: float = 0.3
@export_range(0.0, 1.0, 0.01) var fltDownpourStrength: float = 1.0
## How much nearer a full downpour brings the distance fog (0: not at all, 1: it starts at half the distance).
@export_range(0.0, 10.0, 0.05, "or_greater") var fltHaze: float = 1.5

@export_group("Puddles")
## How much of a level road is under puddles, 0 to 1: after a long dry spell (the roads are always
## damp), in lasting drizzle and in a lasting downpour. Slopes hold less.
@export_range(0.0, 1.0, 0.01) var fltPuddlesDry: float = 0.2
@export_range(0.0, 1.0, 0.01) var fltPuddlesDrizzle: float = 0.38
@export_range(0.0, 1.0, 0.01) var fltPuddlesDownpour: float = 0.56
## Minutes for the puddles to grow or shrink most of the way.
@export_range(0.05, 60.0, 0.05, "or_greater") var fltFillMinutes: float = 3.0
@export_range(0.05, 60.0, 0.05, "or_greater") var fltDrainMinutes: float = 8.0


static func load_shared() -> WeatherSettings:
	var resOut: WeatherSettings = load(STR_PATH) as WeatherSettings
	return resOut if resOut != null else WeatherSettings.new()


## How much of a level road is under puddles once it has rained this hard for long.
func puddles_at(fltStrength: float) -> float:
	if fltStrength <= fltDrizzleStrength:
		return lerpf(fltPuddlesDry, fltPuddlesDrizzle, clampf(fltStrength / maxf(fltDrizzleStrength, 0.001), 0.0, 1.0))
	return lerpf(fltPuddlesDrizzle, fltPuddlesDownpour,
		clampf((fltStrength - fltDrizzleStrength) / maxf(fltDownpourStrength - fltDrizzleStrength, 0.001), 0.0, 1.0))
