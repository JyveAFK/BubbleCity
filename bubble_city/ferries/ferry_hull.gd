class_name FerryHull
extends RefCounted
## One kind of ferry, as FerryBoat needs to know it: its sizes, its looks and its solid shapes. This one is the car ferry (FerryMesh);
## SmallFerry is the one that goes round the islands.
##
## Every one is the same at both ends, with a ramp at each. Its frame: the deck at y 0, the bow at -z.

## Half its length and width, and half its ramps' width, metres.
var fltLong: float = FerryMesh.FLT_LONG
var fltWide: float = FerryMesh.FLT_WIDE
var fltLanes: float = FerryMesh.FLT_LANES
## Half the width of its narrow ends, and how far out a ramp reaches.
var fltEnd: float = FerryMesh.FLT_END
var fltRamp: float = FerryMesh.FLT_RAMP
## Where its horn is.
var fltHorn: float = FerryMesh.FLT_BRIDGE_TOP + 1.0
## The horn's pitch: 1 is the car ferry's.
var fltPitch: float = 1.0


## The boat, but for its ramps.
func boat() -> ArrayMesh:
	return FerryMesh.boat()


## A ramp: from its hinge at the origin out along +z.
func ramp() -> ArrayMesh:
	return FerryMesh.ramp(fltLanes, fltRamp)


## The foam along it and behind it; null for what flies.
func wash() -> ArrayMesh:
	return FerryMesh.wash()


## Puts its solid shapes into a body, but for the ramps'.
func add_solid(nodBody: Node3D) -> void:
	FerryMesh.add_solid(nodBody)
