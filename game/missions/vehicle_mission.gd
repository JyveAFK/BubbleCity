class_name VehicleMission
extends Resource
## A mission that earns a vehicle (VehicleMissions): whose it is, what in the news it waits for, where its pizzas go, and what
## it takes. Edit them all in game/missions/mission_settings.tres.

## DOORS: ordinary doors in the event's districts. ROOFS: over the tops of its towers. DRAINS: down in the storm drains under
## it; at doors where the city has none.
enum Where { DOORS, ROOFS, DRAINS }

@export var strId: String = ""
## The vehicle it lends you and earns you (CityPlayer.Mode), and who asks (CityFactions.Faction).
@export_enum("On foot", "Bicycle", "Hoverbike", "Car", "Jetski", "Microlight") var intVehicle: int = 4
@export_enum("Humans", "Shorts", "Elves", "Greenskins", "Undead", "Others") var intFaction: int = 0
## The kinds of news it can come with (NewsKind.strId).
@export var arrNews: Array[String] = []
@export var intWhere: Where = Where.DOORS

@export_group("What it takes")
## How many pizzas there are, and how many have to be there in time to earn the vehicle.
@export_range(1, 12) var intStops: int = 4
@export_range(1, 12) var intEnough: int = 3
## The time you get: this many metres a second along the way, this many seconds more for each stop, and this many once.
@export_range(1.0, 40.0, 0.5) var fltPace: float = 6.0
@export_range(0.0, 120.0, 1.0) var fltEach: float = 20.0
@export_range(0.0, 600.0, 5.0) var fltExtra: float = 60.0
## The towers of a ROOFS mission are at most this tall, metres.
@export_range(20.0, 400.0, 5.0) var fltTallest: float = 180.0
## Credits for each pizza.
@export_range(0, 500) var intPay: int = 40

@export_group("Words")
@export var strTitle: String = ""
## What they ask; {place} is where.
@export_multiline var strAsk: String = ""
## Once you have the pizzas: how to get on the vehicle.
@export_multiline var strLoaded: String = ""
## How the vehicle can be had, for the phone and the start of a shift.
@export var strHow: String = ""
