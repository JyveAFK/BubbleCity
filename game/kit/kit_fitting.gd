class_name KitFitting
extends Resource
## One part fitted on a vehicle (VehicleRecipe): which, on which of the body's mounts, and moved, turned or stretched
## from there if you like.

## A part of the kit (KitParts), or the name of one of your own in user_models/scenes/kit/.
@export_custom(PROPERTY_HINT_ENUM_SUGGESTION, KitParts.STR_PARTS) var strPart: String = ""
## Where it goes. A mount with a right and a left, such as "Mirror", takes one on each side; "Mirror_R" is only the right one.
@export_custom(PROPERTY_HINT_ENUM_SUGGESTION, VehicleKit.STR_MOUNTS) var strMount: String = ""
## From the mount: metres right, up and back, then degrees, then how many times the size. On the left side all is mirrored.
@export var vc3Offset: Vector3 = Vector3.ZERO
@export var vc3Turn: Vector3 = Vector3.ZERO
@export var vc3Scale: Vector3 = Vector3.ONE


func placed() -> Transform3D:
	return Transform3D(Basis.from_euler(vc3Turn * (PI / 180.0)).scaled_local(vc3Scale), vc3Offset)
