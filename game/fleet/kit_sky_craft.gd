class_name KitSkyCraft
extends SkyCraft
## A flying craft from the vehicle kit, as the city's sky wants it.

var resRecipe: VehicleRecipe


func _init(resOf: VehicleRecipe) -> void:
	resRecipe = resOf
	strName = resOf.strName
	strHull = resOf.strBody
	vc3Size = VehicleKit.measure(resOf)
	aabbHull = VehicleKit.part(VehicleKit.STR_BODY + resOf.strBody, null).get_aabb()
	fltLift = resOf.fltLift
	dicMounts = VehicleKit.mounts(resOf.strBody)
	for resFitting: KitFitting in resOf.arrFittings:
		if resFitting.strPart.begins_with("beacons"):
			bolBeacons = true
		elif resFitting.strPart == "searchlight" and FlyerRoles.is_armed(resOf.intRole):
			var arrSpots: Array[Transform3D] = VehicleKit.places(resFitting, VehicleKit.spots(dicMounts, resFitting.strMount))
			if not arrSpots.is_empty():
				# The lamp hangs under its mount and looks out in front.
				vc3Lamp = arrSpots[0] * Vector3(0.0, -0.46, -0.2) + Vector3(0.0, fltLift, 0.0)


func mesh(matCraft: Material) -> ArrayMesh:
	return VehicleKit.mesh(resRecipe, matCraft)


func pieces(matCraft: Material) -> Array[Array]:
	var arrOut: Array[Array] = []
	for arrPiece: Array in VehicleKit.pieces(resRecipe, matCraft):
		arrOut.append([arrPiece[1], arrPiece[2], arrPiece[0] >= 0 and resRecipe.arrFittings[arrPiece[0]].strMount == "Hatch"])
	return arrOut
