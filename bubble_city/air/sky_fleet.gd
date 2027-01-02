class_name SkyFleet
extends RefCounted
## Which craft there are in the city's sky. The city flies them (AirTraffic, AirportTraffic, Blimps) and asks here for the designs, by what they are for
## (FlyerRoles.Role). This one is empty: nothing flies. A game puts its own in objNow before the city starts.

## The one in use.
static var objNow: SkyFleet = SkyFleet.new()


func is_empty() -> bool:
	return true


## The craft with this number for a role: always the same one for the same number.
func craft(_intRole: FlyerRoles.Role, _intNumber: int) -> SkyCraft:
	return SkyCraft.new()


## The same without what hangs under it, for a blimp or a crane that carries the city's own containers. bolLamps: with its own lamps.
func bare(_intRole: FlyerRoles.Role, _intNumber: int, _bolLamps: bool = true) -> SkyCraft:
	return SkyCraft.new()


## The shuttle that goes up to the neighbourhood in the sky (SkyTown), with its looks in this material: it flies, so it has no wash. Null: none goes.
func shuttle(_matCraft: Material) -> FerryHull:
	return null


## The shape of a blimp's gas bag from nose to tail: [metres along it, radius].
func bag() -> Array:
	return []
