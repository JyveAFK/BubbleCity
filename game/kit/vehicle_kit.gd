class_name VehicleKit
extends RefCounted
## Puts vehicles together from the parts of the kit: a VehicleRecipe says which body, wheels and other parts, and each
## body has mounts, named spots where they go. The bodies are in KitBodies, the rest in KitParts, and any of them can be
## your own model (OwnModels: ids "kit/body_coupe", "kit/wheel_road"...). How to make your own: docs/OWN_MODELS.md.
##
## All of it becomes one mesh for each recipe, once, while loading, so the traffic costs as much to draw as before.

const STR_ID: String = "kit/"
const STR_BODY: String = "body_"
## In your own body, empties with this in front are the mounts: "Mount_Engine".
const STR_MOUNT: String = "Mount_"
const STR_MOUNTS: String = "Hood,Engine,Roof,Roof_Front,Rack,Back_Window,Porthole,Wing,Side,Bumper_Front,Bumper_Back,Mirror,Lamp,Tail,Indicator_Front,Indicator_Back,Sign"
## The axles, front to back, for up to eight wheels. A motorbike's have no "_R" and "_L".
const STR_AXLES: Array[String] = ["Wheel_Front", "Wheel_Mid", "Wheel_Mid2", "Wheel_Back"]

const TRN_MIRROR: Transform3D = Transform3D(Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, 1.0)), Vector3.ZERO)

## Measured once for each recipe.
static var dicSizes: Dictionary[VehicleRecipe, Vector3] = {}


# ---------------------------------------------------------------- whole vehicles

## A vehicle as one mesh: a surface with matCar (TrafficDraw.make_car_material), and one for each material of your own parts.
static func mesh(resRecipe: VehicleRecipe, matCar: Material) -> ArrayMesh:
	var arrAll: Array[ArrayMesh] = [body(resRecipe, matCar)]
	for arrWheel: Array in wheels(resRecipe, matCar):
		arrAll.append(moved(arrWheel[2], Transform3D(Basis.IDENTITY, arrWheel[1])))
	return _joined(arrAll)


## All of it but the wheels.
static func body(resRecipe: VehicleRecipe, matCar: Material) -> ArrayMesh:
	var dicMounts: Dictionary[String, Transform3D] = mounts(resRecipe.strBody)
	var arrAll: Array[ArrayMesh] = []
	var mshBody: ArrayMesh = part(STR_BODY + resRecipe.strBody, matCar)
	if mshBody != null:
		arrAll.append(mshBody)
	for resFitting: KitFitting in resRecipe.arrFittings:
		if resFitting == null or resFitting.strPart == "":
			continue
		var mshPart: ArrayMesh = part(resFitting.strPart, matCar)
		var arrSpots: Array[Transform3D] = spots(dicMounts, resFitting.strMount)
		if arrSpots.is_empty():
			push_warning("[VehicleKit] %s: the body %s has no mount %s for its %s" % [resRecipe.strName, resRecipe.strBody, resFitting.strMount, resFitting.strPart])
		if mshPart == null:
			continue
		for trnSpot: Transform3D in arrSpots:
			arrAll.append(moved(mshPart, trnSpot * resFitting.placed()))
	return moved(_joined(arrAll), Transform3D(Basis.IDENTITY, Vector3(0.0, resRecipe.fltLift, 0.0)))


## Its wheels: [name ("WheelFrontL"), where the hub is, its mesh round the hub].
static func wheels(resRecipe: VehicleRecipe, matCar: Material) -> Array[Array]:
	var dicMounts: Dictionary[String, Transform3D] = mounts(resRecipe.strBody)
	var arrOut: Array[Array] = []
	for strAxle: String in STR_AXLES:
		var bolFront: bool = strAxle == STR_AXLES[0]
		var strWheel: String = resRecipe.strWheel if bolFront or resRecipe.strBackWheel == "" else resRecipe.strBackWheel
		var fltRadius: float = resRecipe.fltWheelRadius if bolFront or resRecipe.fltBackRadius <= 0.0 else resRecipe.fltBackRadius
		var fltWide: float = resRecipe.fltWheelWidth if bolFront or resRecipe.fltBackWidth <= 0.0 else resRecipe.fltBackWidth
		var mshWheel: ArrayMesh = part(strWheel, matCar)
		if mshWheel == null:
			continue
		var fltAcross: float = fltRadius * 2.0 / KitParts.FLT_WHEEL_ACROSS
		var basSize: Basis = Basis.from_scale(Vector3(fltWide / KitParts.FLT_WHEEL_WIDE, fltAcross, fltAcross))
		var arrSpots: Array[Transform3D] = spots(dicMounts, strAxle)
		for trnSpot: Transform3D in arrSpots:
			# It stands on the road whatever its size.
			var vc3Hub: Vector3 = Vector3(trnSpot.origin.x, fltRadius, trnSpot.origin.z)
			var bolLeft: bool = trnSpot.basis.determinant() < 0.0
			var strSide: String = "" if arrSpots.size() == 1 else "L" if bolLeft else "R"
			arrOut.append([strAxle.replace("_", "") + strSide, vc3Hub, moved(mshWheel, Transform3D((TRN_MIRROR.basis if bolLeft else Basis.IDENTITY) * basSize, Vector3.ZERO))])
	return arrOut


## Its width, height and length, metres. The width is without the mirrors and what else sticks out.
static func size(resRecipe: VehicleRecipe) -> Vector3:
	if not dicSizes.has(resRecipe):
		var mshAll: ArrayMesh = mesh(resRecipe, null)
		var aabbAll: AABB = mshAll.get_aabb()
		var fltHalf: float = 0.0
		var mshBody: ArrayMesh = part(STR_BODY + resRecipe.strBody, null)
		if mshBody != null:
			fltHalf = mshBody.get_aabb().size.x * 0.5
		for arrWheel: Array in wheels(resRecipe, null):
			fltHalf = maxf(fltHalf, absf((arrWheel[1] as Vector3).x) + (arrWheel[2] as ArrayMesh).get_aabb().size.x * 0.5)
		dicSizes[resRecipe] = Vector3(fltHalf * 2.0, aabbAll.end.y, maxf(aabbAll.end.z, -aabbAll.position.z) * 2.0)
	return dicSizes[resRecipe]


# ---------------------------------------------------------------- parts and mounts

## One part: yours, or the kit's. Null, with a warning, if there is neither.
static func part(strPart: String, matCar: Material) -> ArrayMesh:
	var mshOut: ArrayMesh = OwnModels.mesh(STR_ID + strPart, matCar)
	if mshOut != null:
		return mshOut
	mshOut = kit_part(strPart)
	if mshOut == null:
		push_warning("[VehicleKit] There is no part %s, in the kit or among your models (user_models/scenes/%s%s.glb)" % [strPart, STR_ID, strPart])
		return null
	mshOut.surface_set_material(0, matCar)
	return mshOut


## The kit's own part, or null if there is none by this name.
static func kit_part(strPart: String) -> ArrayMesh:
	if strPart.begins_with(STR_BODY) and KitBodies.DIC_SHAPES.has(strPart.trim_prefix(STR_BODY)):
		var objTool: SurfaceTool = SurfaceTool.new()
		objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
		objTool.set_smooth_group(-1)
		KitBodies.build(objTool, strPart.trim_prefix(STR_BODY))
		objTool.generate_normals()
		return objTool.commit()
	return KitParts.make(strPart)


## Every part there is in the kit, bodies first.
static func part_names() -> PackedStringArray:
	var pckOut: PackedStringArray = PackedStringArray()
	for strBody: String in KitBodies.DIC_SHAPES:
		pckOut.append(STR_BODY + strBody)
	pckOut.append_array(KitParts.names())
	return pckOut


## A body's mounts by name: the empties in your own, and the kit's for any it lacks.
static func mounts(strBody: String) -> Dictionary[String, Transform3D]:
	var dicOut: Dictionary[String, Transform3D] = {}
	if KitBodies.DIC_SHAPES.has(strBody):
		dicOut = KitBodies.mounts(strBody)
	var nodOwn: Node3D = ModelOverride.instantiate_override(STR_ID + STR_BODY + strBody)
	if nodOwn == null:
		return dicOut
	for nodMount: Node in nodOwn.find_children(STR_MOUNT + "*", "Node3D", true, false):
		var strMount: String = String(nodMount.name).trim_prefix(STR_MOUNT)
		# Whatever the kit's body has for this one goes: with only a right one of yours, the left is its mirror image.
		var strBase: String = strMount.trim_suffix("_R").trim_suffix("_L")
		for strOld: String in [strBase, strBase + "_R", strBase + "_L"]:
			if not nodOwn.find_child(STR_MOUNT + strOld, true, false):
				dicOut.erase(strOld)
		dicOut[strMount] = OwnModels.within(nodMount, null)
	nodOwn.free()
	return dicOut


## Where parts for a mount go: one spot, or one on each side. A spot on the left is a mirror image, and the left
## one is the right one's if the body has only that, and the other way round.
static func spots(dicMounts: Dictionary[String, Transform3D], strMount: String) -> Array[Transform3D]:
	var arrOut: Array[Transform3D] = []
	if dicMounts.has(strMount):
		arrOut.append(dicMounts[strMount] * TRN_MIRROR if strMount.ends_with("_L") else dicMounts[strMount])
		return arrOut
	if strMount.ends_with("_R") or strMount.ends_with("_L"):
		var strOther: String = strMount.left(-1) + ("L" if strMount.ends_with("R") else "R")
		if dicMounts.has(strOther):
			arrOut.append(TRN_MIRROR * dicMounts[strOther] * (TRN_MIRROR if strOther.ends_with("_L") else Transform3D.IDENTITY))
		return arrOut
	if dicMounts.has(strMount + "_R") or dicMounts.has(strMount + "_L"):
		arrOut.append_array(spots(dicMounts, strMount + "_R"))
		arrOut.append_array(spots(dicMounts, strMount + "_L"))
	return arrOut


## A mesh moved, turned, stretched or mirrored. Mirrored, its faces still look out and its right indicator is a left one.
static func moved(mshIn: ArrayMesh, trnTo: Transform3D) -> ArrayMesh:
	var mshOut: ArrayMesh = ArrayMesh.new()
	var bolMirrored: bool = trnTo.basis.determinant() < 0.0
	var basNormal: Basis = trnTo.basis.inverse().transposed()
	for intI: int in range(mshIn.get_surface_count()):
		var arrData: Array = mshIn.surface_get_arrays(intI)
		var pckPoints: PackedVector3Array = arrData[Mesh.ARRAY_VERTEX]
		arrData[Mesh.ARRAY_VERTEX] = trnTo * pckPoints
		if arrData[Mesh.ARRAY_NORMAL] != null:
			var pckNormals: PackedVector3Array = arrData[Mesh.ARRAY_NORMAL]
			for intV: int in range(pckNormals.size()):
				pckNormals[intV] = (basNormal * pckNormals[intV]).normalized()
			arrData[Mesh.ARRAY_NORMAL] = pckNormals
		if arrData[Mesh.ARRAY_TANGENT] != null:
			var pckTangents: PackedFloat32Array = arrData[Mesh.ARRAY_TANGENT]
			for intV: int in range(0, pckTangents.size(), 4):
				var vc3Along: Vector3 = (trnTo.basis * Vector3(pckTangents[intV], pckTangents[intV + 1], pckTangents[intV + 2])).normalized()
				pckTangents[intV] = vc3Along.x
				pckTangents[intV + 1] = vc3Along.y
				pckTangents[intV + 2] = vc3Along.z
				if bolMirrored:
					pckTangents[intV + 3] = -pckTangents[intV + 3]
			arrData[Mesh.ARRAY_TANGENT] = pckTangents
		if bolMirrored:
			var pckOrder: PackedInt32Array = PackedInt32Array()
			if arrData[Mesh.ARRAY_INDEX] != null:
				pckOrder = arrData[Mesh.ARRAY_INDEX]
			if pckOrder.is_empty():
				pckOrder = PackedInt32Array(range(pckPoints.size()))
			arrData[Mesh.ARRAY_INDEX] = OwnModels.turned_over(pckOrder)
			if arrData[Mesh.ARRAY_COLOR] != null and arrData[Mesh.ARRAY_TEX_UV] != null and OwnModels.is_car_surface(mshIn, intI):
				var pckParts: PackedVector2Array = arrData[Mesh.ARRAY_TEX_UV]
				for intV: int in range(pckParts.size()):
					var intPart: int = roundi(pckParts[intV].x)
					if intPart == TrafficModels.Part.RIGHT or intPart == TrafficModels.Part.LEFT:
						pckParts[intV].x = float(TrafficModels.Part.RIGHT + TrafficModels.Part.LEFT - intPart)
				arrData[Mesh.ARRAY_TEX_UV] = pckParts
		mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrData)
		mshOut.surface_set_material(intI, mshIn.surface_get_material(intI))
	return mshOut


## Several meshes as one, with a surface for each material.
static func _joined(arrMeshes: Array[ArrayMesh]) -> ArrayMesh:
	var nodAll: Node3D = Node3D.new()
	for mshEach: ArrayMesh in arrMeshes:
		var nodMesh: MeshInstance3D = MeshInstance3D.new()
		nodMesh.mesh = mshEach
		nodAll.add_child(nodMesh)
	var mshOut: ArrayMesh = OwnModels.merge(nodAll, null)
	nodAll.free()
	return mshOut
