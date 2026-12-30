class_name KitFitting
extends Resource
## One part fitted on a vehicle (VehicleRecipe): which, on which of the body's mounts, and moved, turned or stretched
## from there if you like.

## A part of the kit (KitParts, KitFlyerParts), or the name of one of your own in user_models/scenes/kit/.
@export_custom(PROPERTY_HINT_ENUM_SUGGESTION, KitParts.STR_PARTS + "," + KitFlyerParts.STR_PARTS) var strPart: String = ""
## Where it goes. A mount with a right and a left, such as "Mirror", takes one on each side; "Mirror_R" is only the right one.
## Empty: no mount, measured from the ground in the middle of the body.
@export_custom(PROPERTY_HINT_ENUM_SUGGESTION, VehicleKit.STR_MOUNTS) var strMount: String = ""
## From the mount: metres right, up and back, then degrees, then how many times the size. On the left side all is mirrored.
@export var vc3Offset: Vector3 = Vector3.ZERO
@export var vc3Turn: Vector3 = Vector3.ZERO
@export var vc3Scale: Vector3 = Vector3.ONE
## Another on the other side, mirrored, if its mount is only one spot.
@export var bolBothSides: bool = false
## A colour of its own: of its light if it is a lamp, else its paint if it has any, else all of it.
@export var bolOwnColour: bool = false
@export_color_no_alpha var colOwn: Color = Color(0.5, 0.52, 0.55)


## Where it is, fitted on a spot. The offset is in metres even where the mount stretches its part.
func placed_on(trnSpot: Transform3D) -> Transform3D:
	var vc3Stretch: Vector3 = Vector3(trnSpot.basis.x.length(), trnSpot.basis.y.length(), trnSpot.basis.z.length())
	return trnSpot * Transform3D(Basis.from_euler(vc3Turn * (PI / 180.0)).scaled_local(vc3Scale), vc3Offset / vc3Stretch)
