class_name CarStripes
extends RefCounted
## The stripes on the cars and vans from the vehicle kit (VehicleKit), in the traffic and on yours. Each faction has a
## shape of its own as well as its own three colours, so you can tell whose it is without the colours. The
## shapes are drawn by car_stripes.gdshaderinc, by these numbers: change both together.

enum Kind { NONE, CLASSIC, HUMANS, SHORTS, ELVES, GREENSKINS, UNDEAD, OTHERS }

const STR_NAMES: Array[String] = ["No stripes", "Classic", "Humans", "Shorts", "Elves", "Greenskins", "Undead", "Others"]
## What the shape looks like, for the start screen.
const STR_SHAPES: Array[String] = ["plain paint", "three thin level lines", "level lines that kick up at the back", "three slanted blocks",
	"a sweeping curve that widens", "a jagged zigzag", "chequers", "rings"]
## The three colours of each, the brightest where it matters most.
const ARR_COLOURS: Array[Color] = [
	Color(1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0),
	Color(1.0, 0.8, 0.1), Color(0.95, 0.42, 0.05), Color(0.85, 0.1, 0.08),
	Color(0.55, 0.82, 1.0), Color(0.15, 0.45, 0.95), Color(0.1, 0.2, 0.6),
	Color(1.0, 0.85, 0.5), Color(0.95, 0.55, 0.12), Color(0.6, 0.26, 0.08),
	Color(0.95, 0.88, 0.45), Color(0.4, 0.8, 0.4), Color(0.05, 0.5, 0.35),
	Color(0.75, 0.9, 0.15), Color(0.95, 0.35, 0.05), Color(0.35, 0.5, 0.08),
	Color(0.85, 0.78, 0.95), Color(0.6, 0.25, 0.8), Color(0.35, 0.1, 0.5),
	Color(0.3, 0.95, 0.9), Color(0.95, 0.25, 0.7), Color(0.4, 0.25, 0.95),
]
## Of the striped cars in the traffic: this share has the stripes of whoever lives there, this one the classic
## ones, and this one none. The rest are from another faction, passing through.
const FLT_LOCAL: float = 0.5
const FLT_CLASSIC: float = 0.2
const FLT_PLAIN: float = 0.12


## The stripes of a CityFactions.Faction.
static func of_faction(intFaction: int) -> int:
	return Kind.HUMANS + intFaction


## What a car seen at world x, z might have.
static func pick(fltX: float, fltZ: float) -> int:
	var fltRoll: float = randf()
	if fltRoll < FLT_LOCAL:
		return of_faction(CityFactions.of_people(CityGen.people_at(fltX, fltZ)))
	if fltRoll < FLT_LOCAL + FLT_CLASSIC:
		return Kind.CLASSIC
	if fltRoll < FLT_LOCAL + FLT_CLASSIC + FLT_PLAIN:
		return Kind.NONE
	return of_faction(randi() % CityFactions.STR_NAMES.size())
