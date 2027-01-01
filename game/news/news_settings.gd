class_name NewsSettings
extends Resource
## The news events: how many a night, and the numbers a few of them need. The values in use are in
## game/news/news_settings.tres: open it in the inspector to change them. The events themselves are missions, one file
## each (MissionLibrary), made and switched on and off in the mission editor.

const STR_PATH: String = "res://game/news/news_settings.tres"

@export_group("How many")
## Events a night, at least and at most. They never overlap.
@export_range(0, 8) var intLeast: int = 1
@export_range(0, 8) var intMost: int = 2
## Events each shift out in the desert, at least and at most.
@export_range(0, 6) var intDesertLeast: int = 2
@export_range(0, 6) var intDesertMost: int = 3
## None starts in the first few minutes of a night, minutes on the game's clock.
@export_range(0.0, 120.0, 1.0) var fltQuietMinutes: float = 25.0

@export_group("Banner")
## How long it stays, seconds.
@export_range(1.0, 20.0, 0.5) var fltBannerSeconds: float = 6.0
@export var sndChime: AudioStream = null
@export_range(-60.0, 6.0, 0.5) var fltChimeDb: float = -8.0

@export_group("Jammed roads")
## At most this many cars stand in the jam near you, up to this far away, metres.
@export_range(0, 400) var intJamCars: int = 220
@export var fltJamReach: float = 200.0
## Seconds between cars getting away at the front of each lane, at least and at most.
@export var vc2JamGoes: Vector2 = Vector2(7.0, 18.0)
## Each car has this much of the road's width, metres: the main roads are wide, so they stand three or so
## abreast each way, with room between for a bike and nothing wider.
@export_range(2.6, 6.0, 0.1) var fltJamWide: float = 3.4
## The way on the map counts a jammed road as this many times its length when you are in a car.
@export_range(1.0, 20.0, 0.5) var fltJamCost: float = 6.0

@export_group("Checkpoints")
## At most this many round a district, and how long each car is held there, seconds. You as well, in the car.
@export_range(2, 8) var intChecks: int = 4
@export_range(1.0, 60.0, 0.5) var fltCheckSeconds: float = 9.0

@export_group("Street race")
## Whose drivers race: the name of a band in traffic_settings.tres.
@export var strRaceBand: String = "Street racers"

@export_group("Flash flood")
## How deep it gets, metres: the jetski needs about 0.4.
@export_range(0.2, 0.8, 0.05) var fltFloodDeep: float = 0.5
## The fastest through it, metres a second: the traffic, your car and the bicycle.
@export_range(1.0, 20.0, 0.5) var fltFloodTraffic: float = 3.5
@export_range(1.0, 20.0, 0.5) var fltFloodCar: float = 5.0
@export_range(1.0, 20.0, 0.5) var fltFloodOffRoader: float = 12.0
@export_range(1.0, 20.0, 0.5) var fltFloodBicycle: float = 4.0

@export_group("High winds")
## How fast the gusts tip the microlight's wing, degrees a second. How hard it blows is on the kind.
@export_range(0.0, 90.0, 1.0) var fltWindRollDeg: float = 26.0

@export_group("Food critic")
## The critic's order pays this many times as much if it is in time and the pizza is at least this good,
## percent; otherwise it is an ordinary order.
@export_range(1.0, 20.0, 0.5) var fltCriticPay: float = 6.0
@export_range(0.0, 100.0, 1.0) var fltCriticPizza: float = 85.0
## It goes no further than this, metres by road, or the pizza would cool too much on the way.
@export var fltCriticFar: float = 900.0


static func load_shared() -> NewsSettings:
	var resOut: NewsSettings = load(STR_PATH) as NewsSettings
	return resOut if resOut != null else NewsSettings.new()
