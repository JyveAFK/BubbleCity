class_name VehicleKit
extends RefCounted
## Puts vehicles together from the parts of the kit: a VehicleRecipe says which body, wheels and other parts, and each
## body has mounts, named spots where they go. The bodies are in KitBodies, KitCyber, KitCraft, KitCyberBikes and KitFlyer, the rest in KitParts and KitFlyerParts, and any of them can be
## your own model (OwnModels: ids "kit/body_coupe", "kit/wheel_road"...). How to make your own: docs/OWN_MODELS.md.
##
## What a part costs is in KitCosts, and a vehicle's total is cost() here. Which vehicles and parts there are: KitLibrary.
##
## All of it becomes one mesh for each recipe, once, while loading, so the traffic costs as much to draw as before.

const STR_ID: String = "kit/"
const STR_BODY: String = "body_"
## In your own body, empties with this in front are the mounts: "Mount_Engine".
const STR_MOUNT: String = "Mount_"
const STR_MOUNTS: String = "Hood,Engine,Roof,Roof_Front,Rack,Back_Window,Porthole,Wing,Side,Bumper_Front,Bumper_Back,Mirror,Lamp,Tail,Indicator_Front,Indicator_Back,Sign,Nose,Seat,Bars,Exhaust,Glow,Pad_Front,Pad_Back,Sail,Propeller,Antenna,Bed,Cage,Fin,Tank,Arm,Arm_Front,Arm_Mid,Arm_Back,Tip,Tip_Front,Tip_Mid,Tip_Back,Thrust,Main,Rotor,Rotor_Tail,Lift_Front,Lift_Back,Tailfin,Tailfin_Low,Gear_Front,Gear_Back,Skid,Chin,Search,Belly,Hardpoint,Hatch,Marking,Cargo"
## The axles, front to back, for up to eight wheels. A motorbike's have no "_R" and "_L".
const STR_AXLES: Array[String] = ["Wheel_Front", "Wheel_Mid", "Wheel_Mid2", "Wheel_Back"]

## On the microlight the sail stays put while all below it swings, and the propeller turns.
enum Moves { ALL, STILL, SAIL, PROPELLER }

## Added to TrafficModels.Part on wheels that traffic.gdshader turns, once for each turn they make while the vehicle's largest makes one.
const FLT_WHEEL: float = 20.0

const TRN_MIRROR: Transform3D = Transform3D(Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, 1.0)), Vector3.ZERO)

## Measured once for each recipe.
static var dicSizes: Dictionary[VehicleRecipe, Vector3] = {}
static var dicWarned: Dictionary[String, bool] = {}


# ---------------------------------------------------------------- whole vehicles

## A vehicle as one mesh: a surface with matCar (TrafficDraw.make_car_material), and one for each material of your own parts.
## bolRolling: its wheels are to turn (TrafficDraw). Only what is drawn with matCar does.
static func mesh(resRecipe: VehicleRecipe, matCar: Material, bolRolling: bool = false) -> ArrayMesh:
	var arrAll: Array[ArrayMesh] = [body(resRecipe, matCar)]
	for arrWheel: Array in wheels(resRecipe, matCar):
		if bolRolling:
			_note_wheel(arrWheel[2], roundf(largest_wheel(resRecipe) / maxf((arrWheel[1] as Vector3).y, 0.01)))
		arrAll.append(moved(arrWheel[2], Transform3D(Basis.IDENTITY, arrWheel[1])))
	return joined(arrAll)


## Marks a wheel made round its hub, the origin, for traffic.gdshader to turn it fltTimes for each turn of the largest: UV.x, and the way from the
## hub in UV.y and UV2. A whole number of times, so that nothing jumps when the largest has gone round.
static func _note_wheel(mshWheel: ArrayMesh, fltTimes: float) -> void:
	for intI: int in range(mshWheel.get_surface_count() - 1, -1, -1):
		if not OwnModels.is_car_surface(mshWheel, intI):
			continue
		var arrData: Array = mshWheel.surface_get_arrays(intI)
		var matUsed: Material = mshWheel.surface_get_material(intI)
		var pckPoints: PackedVector3Array = arrData[Mesh.ARRAY_VERTEX]
		var pckParts: PackedVector2Array = arrData[Mesh.ARRAY_TEX_UV]
		var pckSpots: PackedVector2Array = PackedVector2Array()
		pckSpots.resize(pckPoints.size())
		for intV: int in range(pckPoints.size()):
			pckParts[intV] = Vector2(pckParts[intV].x + FLT_WHEEL * fltTimes, pckPoints[intV].x)
			pckSpots[intV] = Vector2(pckPoints[intV].y, pckPoints[intV].z)
		arrData[Mesh.ARRAY_TEX_UV] = pckParts
		arrData[Mesh.ARRAY_TEX_UV2] = pckSpots
		mshWheel.surface_remove(intI)
		mshWheel.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrData)
		mshWheel.surface_set_material(mshWheel.get_surface_count() - 1, matUsed)


## The radius of its largest wheels, metres, or 0 if it has none.
static func largest_wheel(resRecipe: VehicleRecipe) -> float:
	return maxf(resRecipe.fltWheelRadius, resRecipe.fltBackRadius) if resRecipe.strWheel != "" else 0.0


## All of it but the wheels, or only what moves together in it (Moves).
static func body(resRecipe: VehicleRecipe, matCar: Material, intOnly: int = Moves.ALL) -> ArrayMesh:
	var arrAll: Array[ArrayMesh] = []
	for arrPiece: Array in pieces(resRecipe, matCar):
		if intOnly == Moves.ALL or intOnly == moves_of(resRecipe, arrPiece[0]):
			arrAll.append(moved(arrPiece[1], arrPiece[2]))
	return joined(arrAll)


## Which of Moves a piece belongs to, by its number in pieces().
static func moves_of(resRecipe: VehicleRecipe, intFitting: int) -> int:
	if intFitting >= 0 and resRecipe.arrFittings[intFitting].strPart.begins_with("sail"):
		return Moves.SAIL
	if intFitting >= 0 and resRecipe.arrFittings[intFitting].strPart.begins_with("propeller"):
		return Moves.PROPELLER
	return Moves.STILL


## The body and each part on it: [which of arrFittings (-1: the body), its mesh, where it is]. A part on both sides comes twice.
static func pieces(resRecipe: VehicleRecipe, matCar: Material) -> Array[Array]:
	var dicMounts: Dictionary[String, Transform3D] = mounts(resRecipe.strBody)
	var trnLift: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0.0, resRecipe.fltLift, 0.0))
	var arrOut: Array[Array] = []
	var mshBody: ArrayMesh = part(STR_BODY + resRecipe.strBody, matCar)
	if mshBody != null:
		arrOut.append([-1, KitColours.of_recipe(mshBody, resRecipe), trnLift])
	for intI: int in range(resRecipe.arrFittings.size()):
		var resFitting: KitFitting = resRecipe.arrFittings[intI]
		if resFitting == null or resFitting.strPart == "":
			continue
		var arrSpots: Array[Transform3D] = spots(dicMounts, resFitting.strMount)
		if arrSpots.is_empty():
			_warn("%s: the body %s has no mount %s for its %s" % [resRecipe.strName, resRecipe.strBody, resFitting.strMount, resFitting.strPart])
			continue
		var mshPart: ArrayMesh = part(resFitting.strPart, matCar)
		if mshPart == null:
			continue
		mshPart = KitColours.of_part(mshPart, resFitting.colOwn) if resFitting.bolOwnColour else KitColours.of_recipe(mshPart, resRecipe)
		for trnAt: Transform3D in places(resFitting, arrSpots):
			arrOut.append([intI, mshPart, trnLift * trnAt])
	return arrOut


## Where a fitting's parts are, on the spots of its mount.
static func places(resFitting: KitFitting, arrSpots: Array[Transform3D]) -> Array[Transform3D]:
	var arrOut: Array[Transform3D] = []
	for trnSpot: Transform3D in arrSpots:
		arrOut.append(resFitting.placed_on(trnSpot))
	if resFitting.bolBothSides and arrOut.size() == 1:
		arrOut.append(TRN_MIRROR * arrOut[0])
	return arrOut


## Its wheels: [name ("WheelFrontL"), where the hub is, its mesh round the hub].
static func wheels(resRecipe: VehicleRecipe, matCar: Material) -> Array[Array]:
	var dicMounts: Dictionary[String, Transform3D] = mounts(resRecipe.strBody)
	var arrOut: Array[Array] = []
	if resRecipe.strWheel == "":
		return arrOut
	for strAxle: String in STR_AXLES:
		var bolFront: bool = strAxle == STR_AXLES[0]
		var strWheel: String = resRecipe.strWheel if bolFront or resRecipe.strBackWheel == "" else resRecipe.strBackWheel
		var fltRadius: float = resRecipe.fltWheelRadius if bolFront or resRecipe.fltBackRadius <= 0.0 else resRecipe.fltBackRadius
		var fltWide: float = resRecipe.fltWheelWidth if bolFront or resRecipe.fltBackWidth <= 0.0 else resRecipe.fltBackWidth
		var mshWheel: ArrayMesh = part(strWheel, matCar)
		if mshWheel == null:
			continue
		mshWheel = KitColours.of_part(mshWheel, resRecipe.colRims) if resRecipe.bolOwnRims else KitColours.of_recipe(mshWheel, resRecipe)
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


## Its width, height and length, metres. The width is without the mirrors and what else sticks out, the height without antennas.
static func size(resRecipe: VehicleRecipe) -> Vector3:
	if not dicSizes.has(resRecipe):
		dicSizes[resRecipe] = measure(resRecipe)
	return dicSizes[resRecipe]


## The same, measured now: for one that is being changed.
static func measure(resRecipe: VehicleRecipe) -> Vector3:
	var aabbAll: AABB = AABB()
	for arrPiece: Array in pieces(resRecipe, null):
		var bolThin: bool = arrPiece[0] >= 0 and resRecipe.arrFittings[arrPiece[0]].strPart.begins_with("antenna")
		if not bolThin:
			var aabbPiece: AABB = (arrPiece[2] as Transform3D) * (arrPiece[1] as ArrayMesh).get_aabb()
			aabbAll = aabbPiece if aabbAll.size == Vector3.ZERO else aabbAll.merge(aabbPiece)
	if resRecipe.intDrive == VehicleRecipe.Drive.FLYING:
		# With its arms, fans and blades: that is what must fit between two towers.
		return Vector3(maxf(aabbAll.end.x, -aabbAll.position.x) * 2.0, aabbAll.end.y, maxf(aabbAll.end.z, -aabbAll.position.z) * 2.0)
	var fltHalf: float = 0.0
	var mshBody: ArrayMesh = part(STR_BODY + resRecipe.strBody, null)
	if mshBody != null:
		fltHalf = mshBody.get_aabb().size.x * 0.5
	for arrWheel: Array in wheels(resRecipe, null):
		aabbAll = aabbAll.merge(Transform3D(Basis.IDENTITY, arrWheel[1]) * (arrWheel[2] as ArrayMesh).get_aabb())
		fltHalf = maxf(fltHalf, absf((arrWheel[1] as Vector3).x) + (arrWheel[2] as ArrayMesh).get_aabb().size.x * 0.5)
	return Vector3(fltHalf * 2.0, aabbAll.end.y, maxf(aabbAll.end.z, -aabbAll.position.z) * 2.0)


# ---------------------------------------------------------------- what it costs

## How many of each part it has: {"wheel_road": 4, "body_coupe": 1}. A part on both sides is two.
static func count_parts(resRecipe: VehicleRecipe) -> Dictionary[String, int]:
	var dicOut: Dictionary[String, int] = {STR_BODY + resRecipe.strBody: 1}
	var dicMounts: Dictionary[String, Transform3D] = mounts(resRecipe.strBody)
	for resFitting: KitFitting in resRecipe.arrFittings:
		if resFitting != null and resFitting.strPart != "":
			var arrPlaces: Array[Transform3D] = places(resFitting, spots(dicMounts, resFitting.strMount))
			if not arrPlaces.is_empty():
				dicOut[resFitting.strPart] = dicOut.get(resFitting.strPart, 0) + arrPlaces.size()
	if resRecipe.strWheel != "":
		for strAxle: String in STR_AXLES:
			var intWheels: int = spots(dicMounts, strAxle).size()
			var strWheel: String = resRecipe.strWheel if strAxle == STR_AXLES[0] or resRecipe.strBackWheel == "" else resRecipe.strBackWheel
			if intWheels > 0:
				dicOut[strWheel] = dicOut.get(strWheel, 0) + intWheels
	return dicOut


## All its parts together, credits (KitCosts).
static func cost(resRecipe: VehicleRecipe) -> int:
	var intTotal: int = 0
	var dicParts: Dictionary[String, int] = count_parts(resRecipe)
	for strPart: String in dicParts:
		intTotal += KitCosts.shared().cost_of(strPart) * dicParts[strPart]
	return intTotal


# ---------------------------------------------------------------- parts and mounts

## One part: yours, or the kit's. Null, with a warning, if there is neither.
static func part(strPart: String, matCar: Material) -> ArrayMesh:
	var mshOut: ArrayMesh = OwnModels.mesh(STR_ID + strPart, matCar)
	if mshOut != null:
		return mshOut
	mshOut = kit_part(strPart)
	if mshOut == null:
		_warn("There is no part %s, in the kit or among your models (user_models/scenes/%s%s.glb)" % [strPart, STR_ID, strPart])
		return null
	mshOut.surface_set_material(0, matCar)
	return mshOut


## Says something once: the vehicle editor puts the same vehicle together over and over.
static func _warn(strText: String) -> void:
	if not dicWarned.has(strText):
		dicWarned[strText] = true
		push_warning("[VehicleKit] " + strText)


## The kit's own part, or null if there is none by this name.
static func kit_part(strPart: String) -> ArrayMesh:
	var strBody: String = strPart.trim_prefix(STR_BODY) if strPart.begins_with(STR_BODY) else ""
	if KitBodies.DIC_SHAPES.has(strBody) or KitCyber.DIC_SHAPES.has(strBody) or KitCyberBikes.DIC_SHAPES.has(strBody) or KitFlyer.has(strBody):
		var objTool: SurfaceTool = SurfaceTool.new()
		objTool.begin(Mesh.PRIMITIVE_TRIANGLES)
		objTool.set_smooth_group(-1)
		if KitBodies.DIC_SHAPES.has(strBody):
			KitBodies.build(objTool, strBody)
		elif KitCyber.DIC_SHAPES.has(strBody):
			KitCyber.build(objTool, strBody)
		elif KitFlyer.has(strBody):
			KitFlyer.build(objTool, strBody)
		else:
			KitCyber.add_shapes(objTool, KitCyberBikes.DIC_SHAPES[strBody])
		objTool.generate_normals()
		return objTool.commit()
	if KitCraft.DIC_MOUNTS.has(strBody):
		return KitCraft.make(strBody)
	var mshPart: ArrayMesh = KitParts.make(strPart)
	return _with_hub(mshPart) if strPart.begins_with("fan_") or strPart.begins_with("rotor_") else mshPart


## Notes on each point of a fan's or rotor's blades how far it is from the hub, the part's origin, for traffic.gdshader to turn it round: UV.y
## and UV2. moved() keeps that right wherever the part goes.
static func _with_hub(mshIn: ArrayMesh) -> ArrayMesh:
	if mshIn == null:
		return null
	var arrData: Array = mshIn.surface_get_arrays(0)
	OwnModels.note_hub(arrData[Mesh.ARRAY_VERTEX], arrData[Mesh.ARRAY_TEX_UV], arrData[Mesh.ARRAY_TEX_UV2])
	var mshOut: ArrayMesh = ArrayMesh.new()
	mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrData)
	return mshOut


## Every part there is in the kit, bodies first.
static func part_names() -> PackedStringArray:
	var pckOut: PackedStringArray = PackedStringArray()
	for dicBodies: Dictionary in [KitBodies.DIC_SHAPES, KitCyber.DIC_SHAPES, KitCraft.DIC_MOUNTS, KitCyberBikes.DIC_SHAPES, KitFlyer.DIC_SHAPES]:
		for strBody: String in dicBodies:
			pckOut.append(STR_BODY + strBody)
	pckOut.append_array(KitParts.names())
	pckOut.append_array(KitFlyerParts.names())
	return pckOut


## A body's mounts by name: the empties in your own, and the kit's for any it lacks.
static func mounts(strBody: String) -> Dictionary[String, Transform3D]:
	var dicOut: Dictionary[String, Transform3D] = {}
	if KitBodies.DIC_SHAPES.has(strBody):
		dicOut = KitBodies.mounts(strBody)
	elif KitCyber.DIC_SHAPES.has(strBody):
		dicOut = KitCyber.mounts(strBody)
	elif KitCraft.DIC_MOUNTS.has(strBody):
		dicOut = KitCraft.mounts(strBody)
	elif KitCyberBikes.DIC_SHAPES.has(strBody):
		dicOut = KitCyberBikes.mounts(strBody)
	elif KitFlyer.has(strBody):
		dicOut = KitFlyer.mounts(strBody)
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
	if strMount == "":
		arrOut.append(Transform3D.IDENTITY)
		return arrOut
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
		if arrData[Mesh.ARRAY_COLOR] != null and arrData[Mesh.ARRAY_TEX_UV] != null and arrData[Mesh.ARRAY_TEX_UV2] != null and OwnModels.is_car_surface(mshIn, intI):
			_move_hubs(arrData, trnTo.basis)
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


## The way from the hub to each point of the blades, turned and stretched with them.
static func _move_hubs(arrData: Array, basTo: Basis) -> void:
	var pckParts: PackedVector2Array = arrData[Mesh.ARRAY_TEX_UV]
	var pckSpots: PackedVector2Array = arrData[Mesh.ARRAY_TEX_UV2]
	var bolBlades: bool = false
	for intV: int in range(pckParts.size()):
		if pckParts[intV].x > float(TrafficModels.Part.SPIN) - 0.5:
			var vc3From: Vector3 = basTo * Vector3(pckParts[intV].y, pckSpots[intV].x, pckSpots[intV].y)
			pckParts[intV].y = vc3From.x
			pckSpots[intV] = Vector2(vc3From.y, vc3From.z)
			bolBlades = true
	if bolBlades:
		arrData[Mesh.ARRAY_TEX_UV] = pckParts
		arrData[Mesh.ARRAY_TEX_UV2] = pckSpots


## Several meshes as one, with a surface for each material.
static func joined(arrMeshes: Array[ArrayMesh]) -> ArrayMesh:
	var nodAll: Node3D = Node3D.new()
	for mshEach: ArrayMesh in arrMeshes:
		var nodMesh: MeshInstance3D = MeshInstance3D.new()
		nodMesh.mesh = mshEach
		nodAll.add_child(nodMesh)
	var mshOut: ArrayMesh = OwnModels.merge(nodAll, null)
	nodAll.free()
	return mshOut
