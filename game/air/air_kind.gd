class_name AirKind
extends Resource
## One kind of flying craft over the city: which role its craft are made for (FlyerMaker), how many there are and how they fly.
## AirSettings has the list.

## ROOFS: between the towers, up from a landing pad on one roof and down to another. OVER: just above the roofs from one side of the map to the
## other, round what is taller. STRAIGHT: high over everything in a straight line, now and then from or to a corporate tower's pad.
## CORPORATE: over the roofs from one corporate pad to another, or over the map's edge (fltAway). PATROL: over the roofs from one place to the
## next, where it comes down lower and hovers, still in the air, for as long as it would stand on a pad.
## PORTS: as OVER, but from and to the pads of a skyport where there is one.
enum Route { ROOFS, OVER, STRAIGHT, CORPORATE, PATROL, PORTS }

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
## Radians a second it turns round in the air over a pad, about.
@export var fltTurning: float = 1.1
## How far its nose goes down as it gathers speed and up as it slows down; 0 stays level. And for how long it tilts before it moves off, seconds.
@export var fltTilt: float = 0.7
@export var fltTiltFirst: float = 0.0
## How far it leans into a bend: 1 is what a real one would.
@export var fltLean: float = 1.15
## CORPORATE: how often it goes from a pad out over the map's edge, not to another pad. With 0 it only ever goes from pad to pad.
@export_range(0.0, 1.0) var fltAway: float = 0.0
## How often one is made with an escort of two private security craft, which stay with it.
@export_range(0.0, 1.0) var fltEscorted: float = 0.0


## Whether a new one first stands on a roof. The others come in from the edge of the map.
func starts_on_roof() -> bool:
	return intRoute == Route.ROOFS or (intRoute == Route.CORPORATE and fltAway <= 0.0)
