class_name AirKind
extends Resource
## One kind of everyday flying craft over the city: which role its craft are made for (FlyerMaker), how many there are and how they fly.
## AirSettings has the list.

## ROOFS: between the towers, up from a landing pad on one roof and down to another. OVER: just above the roofs from one side of the map to the
## other, round what is taller. STRAIGHT: high over everything in a straight line, now and then from or to a corporate tower's pad.
## PORTS: as OVER, but from and to the pads of a skyport where there is one.
enum Route { ROOFS, OVER, STRAIGHT, PORTS }

@export var strName: String = "Craft"
@export var intRole: FlyerRoles.Role = FlyerRoles.Role.PERSONAL
@export var intRoute: Route = Route.ROOFS
## How many there are over a city at the busiest hour.
@export_range(0, 60) var intCount: int = 10
## How many different ones the game makes up, and on phones and the web.
@export_range(1, 12) var intDesigns: int = 6
@export_range(1, 12) var intDesignsLight: int = 3
## Metres a second: over the city, and over open country.
@export var fltSpeed: float = 20.0
@export var fltSpeedOpen: float = 20.0
## Metres a second, each second: gathering speed or slowing down, and sideways in a bend.
@export var fltAccel: float = 3.0
@export var fltBend: float = 4.0
## Straight up and down over a pad, metres a second.
@export var fltClimb: float = 6.0
## How far a trip from roof to roof is, from and to, metres.
@export var vc2Trip: Vector2 = Vector2(250.0, 1000.0)
## It flies between these heights over the ground, metres. STRAIGHT: at least the first.
@export var vc2Height: Vector2 = Vector2(35.0, 110.0)
## Stands on a pad this long between flights, from and to, seconds.
@export var vc2Wait: Vector2 = Vector2(8.0, 40.0)
