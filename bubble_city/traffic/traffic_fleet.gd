class_name TrafficFleet
extends RefCounted
## Which vehicles there are on the city's roads. The city drives them (CityTraffic) and parks them, and asks here what they are: a kind is only a
## number to it. This one is empty: no cars. A game puts its own in objNow before the city starts, with the vehicles it has picked.

## What the traffic treats in a way of its own. Anything else is a CAR.
enum Role { CAR, SPORTS, TRUCK, POLICE, BUS, LORRY, TRAILER }

## The one in use.
static var objNow: TrafficFleet = TrafficFleet.new()

## A lorry pulls its trailer at a pin this far behind the lorry's middle, and this far in front of the trailer's; the
## trailer's wheels are this far behind its own middle, metres.
var fltHitch: float = 1.7
var fltPin: float = 4.7
var fltTrailerWheels: float = 3.6


# ---------------------------------------------------------------- what kinds there are

## Kinds are numbered from 0 to one less than this. 0: there is no traffic.
func count() -> int:
	return 0


func name_of(_intKind: int) -> String:
	return ""


func role_of(_intKind: int) -> Role:
	return Role.CAR


## The kind that is the city's bus, lorry or trailer, or -1: there is none.
func kind_of(_enmRole: Role) -> int:
	return -1


## Width, height and length, metres.
func size_of(_intKind: int) -> Vector3:
	return Vector3(1.8, 1.45, 4.5)


## Kilograms: in a hit the lighter one is thrown more.
func weight_of(_intKind: int) -> float:
	return 1300.0


## The radius of its largest wheels, or 0: they don't turn.
func wheel_of(_intKind: int) -> float:
	return 0.0


## Whether it is painted from CarLook.ARR_STRIPED, with stripes over that.
func has_stripes(_intKind: int) -> bool:
	return false


## The stripes (CarStripes.Kind) on one that comes out at world x, z.
func stripes_of(_intKind: int, _fltX: float, _fltZ: float) -> int:
	return 0


## Whether it only keeps to the highways.
func is_for_highways(_intKind: int) -> bool:
	return false


## Whether this kind is about tonight. The others' meshes are only made once one is needed after all.
func is_wanted(_intKind: int) -> bool:
	return true


# ---------------------------------------------------------------- picking one

## An ordinary car, as common as each is. bolWilds: outside the city.
func pick_common(_bolWilds: bool) -> int:
	return 0


## A truck that only highways have room for, or -1: an articulated lorry instead.
func pick_highway_truck() -> int:
	return -1


## What one of a band drives (TrafficBand.strName), or -1: anything. bolAlways: it must be one of the band's own (police).
func pick_for(_strBand: String, _bolAlways: bool) -> int:
	return -1


## Whether lorries fit in the streets, or only on the highways.
func has_street_lorries() -> bool:
	return true


# ---------------------------------------------------------------- how they look

## The mesh for a kind, with matCar on it and matPool on the light it throws on the road (its last surface). bolLeft: traffic keeps left.
func mesh(_intKind: int, _matCar: Material, _matPool: Material, _bolLeft: bool) -> Mesh:
	return null


## Whether there are cars to park: the city leaves the places for them empty otherwise.
func has_parked() -> bool:
	return count() > 0


## The model for one of StreetKinds.ARR_PARKED, when it isn't the one the city would make from parked_shape(), or null.
func parked_model(_strKind: String) -> Mesh:
	return null


## The shape of one of StreetKinds.ARR_PARKED, in the traffic's vertex colours (Shapes.Part): the city puts its lamps out.
func parked_shape(_strKind: String) -> ArrayMesh:
	return null
