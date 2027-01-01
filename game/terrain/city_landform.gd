@tool
class_name CityLandform
extends Resource
## One pit, mound, canyon or mesa put on a map (Jyve, 2027-01-01): where it is, how big, how deep or high, and how steep its
## sides are. A region preset holds them (CityRegionPreset.arrLandforms); CityLandforms puts them in the ground. The terrain editor makes
## them, and a map of yours keeps them as plain numbers (LandValues).
##
## bolStreets: the city goes on over it, down into a pit or up a mound, and its sides are never steeper than the map's steepest
## road. Else it is open land with no city on it, as steep as you like. Canyons and mesas always are.

enum Kind { PIT, MOUND, CANYON, MESA }

const STR_KINDS: Array[String] = ["Pit", "Mound", "Canyon", "Mesa"]
## Open land never comes nearer to the start than this, metres: you start in a street.
const FLT_START_CLEAR: float = 700.0

@export var intKind: Kind = Kind.PIT
## Its middle, world metres from the start.
@export var fltX: float = 0.0
@export var fltZ: float = 0.0
## Rim to rim, metres: its length, and how wide it is. Turned by fltTurn degrees; at 0 the length runs west to east.
@export var fltLong: float = 800.0
@export var fltWide: float = 800.0
@export var fltTurn: float = 0.0
## How deep a pit or canyon is, or how high a mound or mesa, metres.
@export var fltHeight: float = 60.0
## How steep its sides are, as a share (1 is 45 degrees).
@export var fltSteep: float = 0.5
@export var bolStreets: bool = false


func has_streets() -> bool:
	return bolStreets and (intKind == Kind.PIT or intKind == Kind.MOUND)


## Down into the ground, rather than up.
func goes_down() -> bool:
	return intKind == Kind.PIT or intKind == Kind.CANYON


## World x, z as metres along its length and across it, from its middle.
func to_local(fltAtX: float, fltAtZ: float) -> Vector2:
	return Vector2(fltAtX - fltX, fltAtZ - fltZ).rotated(-deg_to_rad(fltTurn))


## Metres in from the rim at a local spot, below 0 outside. Round ends; never changes faster than you move.
func inward(vc2At: Vector2) -> float:
	var fltRound: float = minf(fltLong, fltWide) * 0.5
	var vc2Q: Vector2 = vc2At.abs() - Vector2(fltLong, fltWide) * 0.5 + Vector2(fltRound, fltRound)
	return fltRound - vc2Q.max(Vector2.ZERO).length() - minf(maxf(vc2Q.x, vc2Q.y), 0.0)


## The furthest anything of it may be from its middle, metres.
func reach() -> float:
	return Vector2(fltLong, fltWide).length() * 0.5 + minf(fltLong, fltWide) * 2.0
