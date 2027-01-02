class_name BoatFleet
extends RefCounted
## Which boats there are on the city's water, as scenery. The city sails them (SeaBoats) and asks here for the designs. This one is
## empty: none sail. A game puts its own in objNow before the city starts.

## The one in use.
static var objNow: BoatFleet = BoatFleet.new()


## How many designs there are, the smallest first.
func count() -> int:
	return 0


## A design's mesh, its bow at -Z and the water at y 0, its surfaces with this material (CarLook).
func mesh(_intDesign: int, _matBoat: Material) -> ArrayMesh:
	return ArrayMesh.new()


## Its hull alone, in the mesh's own frame, without what reaches out over the water or is towed: the foam goes along this. With no size, the
## foam goes round the whole mesh.
func hull(_intDesign: int) -> AABB:
	return AABB()


## Boxes that are solid, in the mesh's own frame.
func solid(_intDesign: int) -> Array[AABB]:
	return []


## How fast it goes, metres a second.
func speed(_intDesign: int) -> float:
	return 5.0
