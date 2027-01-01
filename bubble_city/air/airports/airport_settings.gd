class_name AirportSettings
extends Resource
## The planes and cargo ships at the airports (AirportTraffic): how many and how they fly. The values in use are in
## bubble_city/air/airports/airport_settings.tres: open it in the inspector.

const STR_PATH: String = "res://bubble_city/air/airports/airport_settings.tres"

## An airport is busy while you are this near it, metres.
@export var fltNear: float = 12000.0
@export_group("Planes")
## Passenger planes there is room for at the terminal, 0 to 5, and cargo planes in the hangars, 0 to 2.
@export_range(0, 5) var intStands: int = 5
@export_range(0, 2) var intHangars: int = 2
## How long one stands there, and how long its place stays empty after it, from and to, seconds.
@export var vc2PlaneStay: Vector2 = Vector2(50.0, 170.0)
@export var vc2CargoStay: Vector2 = Vector2(90.0, 240.0)
@export var vc2Empty: Vector2 = Vector2(10.0, 60.0)
## Metres a second: far out, and touching down.
@export var fltPlaneSpeed: float = 95.0
@export var fltLandSpeed: float = 64.0
## Rolling to the stand.
@export var fltTaxiSpeed: float = 11.0
## Planes level off this high over the airport, metres.
@export var fltPlaneHigh: float = 1000.0
@export_group("Cargo ships")
@export var bolShips: bool = true
@export var vc2ShipStay: Vector2 = Vector2(110.0, 260.0)
@export var vc2ShipEmpty: Vector2 = Vector2(20.0, 120.0)
@export var fltShipSpeed: float = 48.0
## Metres a second, each second: they take kilometres to gather speed.
@export var fltShipGain: float = 0.3
## They cross the city this high over it, from and to, metres. Under 700 they would often meet blimps.
@export var vc2ShipHigh: Vector2 = Vector2(740.0, 900.0)
## How many pass over from somewhere far away to somewhere else at the busiest hour, wherever you are.
@export_range(0, 4) var intPassing: int = 2
@export_group("How many different ones")
@export_range(1, 6) var intPlanes: int = 4
@export_range(1, 6) var intCargoPlanes: int = 3
@export_range(1, 6) var intShips: int = 3


static func load_shared() -> AirportSettings:
	var resOut: AirportSettings = load(STR_PATH) as AirportSettings
	return resOut if resOut != null else AirportSettings.new()
