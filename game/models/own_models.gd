class_name OwnModels
extends RefCounted
## Your own models in place of the placeholders, by ModelOverride (addons/model_override): the
## person, the nine vehicles, the traffic and the parts of the vehicle kit (VehicleKit). Each has an id, listed in the editor's Models
## dock because game/models/model_showroom.tscn has a ModelSlot for it. What a model needs: docs/OWN_MODELS.md.
##
## Without a model of yours for an id, everything is as before: the placeholder made in code.

## By CityPlayer.Mode.
const STR_PLAYER_IDS: Array[String] = ["player/person", "player/bicycle", "player/hoverbike", "player/car", "player/jetski", "player/microlight",
	"player/coupe", "player/wedge", "player/big_van", "player/4wd_van",
	"player/long_buggy", "player/small_truck", "player/six_wheel_van", "player/giant_camper", "player/tiny_jet_car", "player/stretched_van", "player/scrambler",
	"player/fat_tyre_bike", "player/big_wheel_bike", "player/sleek_bike", "player/light_bike", "player/jet_bike", "player/jet_pod",
	"", "player/hearse", "player/hauler", "player/tanker",
	"player/interceptor", "player/dragster", "player/salt_racer", "player/engine_racer", "player/armoured_coupe", "player/rover_buggy"] # The lent one is made from its recipe.
## The parts the game turns by themselves (the wheels are CarController's).
const STR_TURNED: Array[String] = ["LegL", "LegR", "ArmL", "ArmR", "Trike", "Propeller"]
## The parts taken from the placeholder when yours has none of that name.
const STR_BORROWED: Array[String] = ["Rider", "Headlight"]
const STR_CAR_SHADER: String = "res://game/traffic/traffic.gdshader"
## Paint that takes a faction's stripes (CarStripes), and where on your model they fit.
const STR_STRIPED_PAINT: String = "stripedpaint"
const FLT_SILL: float = 0.18
const FLT_WINDOWS: float = 0.62
## Materials with these names, in the traffic and the vehicle kit, are painted and lit by traffic.gdshader. Capitals, spaces and
## anything after the letters ("Paint.001") don't matter.
const DIC_PARTS: Dictionary[String, int] = {
	"paint": TrafficModels.Part.PAINT,
	STR_STRIPED_PAINT: TrafficModels.Part.PAINT,
	"headlight": TrafficModels.Part.HEADLIGHT,
	"taillight": TrafficModels.Part.TAIL,
	"indicatorleft": TrafficModels.Part.LEFT,
	"indicatorright": TrafficModels.Part.RIGHT,
	"policeblue": TrafficModels.Part.BLUE,
	"policered": TrafficModels.Part.RED,
	"underglow": TrafficModels.Part.UNDERGLOW,
	"inside": TrafficModels.Part.INSIDE,
	"blind": TrafficModels.Part.BLIND,
	"stripea": TrafficModels.Part.STRIPE_A,
	"stripeb": TrafficModels.Part.STRIPE_B,
	"stripec": TrafficModels.Part.STRIPE_C,
	"blades": TrafficModels.Part.SPIN,
	"sideblades": TrafficModels.Part.SPIN_SIDE,
}
const DIC_PART_COLOURS: Dictionary[int, Color] = {
	TrafficModels.Part.PAINT: Color.WHITE,
	TrafficModels.Part.HEADLIGHT: TrafficModels.COL_HEADLIGHT,
	TrafficModels.Part.TAIL: TrafficModels.COL_TAIL,
	TrafficModels.Part.LEFT: TrafficModels.COL_AMBER,
	TrafficModels.Part.RIGHT: TrafficModels.COL_AMBER,
	TrafficModels.Part.BLUE: TrafficModels.COL_BLUE,
	TrafficModels.Part.RED: TrafficModels.COL_TAIL,
	TrafficModels.Part.UNDERGLOW: Color.WHITE,
	TrafficModels.Part.INSIDE: TrafficModels.COL_INSIDE,
	TrafficModels.Part.BLIND: TrafficModels.COL_BLIND,
	TrafficModels.Part.STRIPE_A: Color.WHITE,
	TrafficModels.Part.STRIPE_B: Color.WHITE,
	TrafficModels.Part.STRIPE_C: Color.WHITE,
	TrafficModels.Part.SPIN: TrafficModels.COL_TRIM,
	TrafficModels.Part.SPIN_SIDE: TrafficModels.COL_TRIM,
}

## What takes_paint() has found, by CityPlayer.Mode.
static var dicPaintable: Dictionary[int, bool] = {}


# ---------------------------------------------------------------- the person and the vehicles

## The id of a CityPlayer.Mode, or "" for one from the vehicle editor: its parts have theirs.
static func player_id(intMode: int) -> String:
	return STR_PLAYER_IDS[intMode] if intMode < STR_PLAYER_IDS.size() else ""


## The model for a CityPlayer.Mode: yours, else scnSlot's, else the placeholder.
static func player(intMode: int, scnSlot: PackedScene = null) -> Node3D:
	var nodOwn: Node3D = ModelOverride.instantiate_override(player_id(intMode)) if player_id(intMode) != "" else null
	if nodOwn != null:
		return _fit(nodOwn, intMode)
	if scnSlot != null:
		return scnSlot.instantiate() as Node3D
	return PlayerModels.make(intMode)


## Whether your own model for a CityPlayer.Mode takes paint: some of it is on the shared sheet (SharedSheet).
static func takes_paint(intMode: int) -> bool:
	if not SharedSheet.bolOn or not ModelOverride.has_override(player_id(intMode)):
		return false
	if not dicPaintable.has(intMode):
		var nodOwn: Node3D = ModelOverride.instantiate_override(player_id(intMode))
		dicPaintable[intMode] = nodOwn != null and SharedSheet.is_on(nodOwn)
		if nodOwn != null:
			nodOwn.free()
	return dicPaintable[intMode]


## Puts your model under a node of its own, as the controllers set their model's position and rotation
## and would lose the ones from the Models dock, and gives it what it lacks.
static func _fit(nodOwn: Node3D, intMode: int) -> Node3D:
	var nodRoot: Node3D = Node3D.new()
	nodRoot.name = CityPlayer.title_of(intMode).to_pascal_case()
	nodRoot.add_child(nodOwn)
	for nodCamera: Node in nodOwn.find_children("*", "Camera3D", true, false):
		nodCamera.free()
	# The game has its own shapes for all of these.
	for nodSolid: Node in nodRoot.find_children("*", "CollisionObject3D", true, false):
		(nodSolid as CollisionObject3D).collision_layer = 0
		(nodSolid as CollisionObject3D).collision_mask = 0
	SharedSheet.swap_all(nodRoot)
	SharedSheet.wear(nodRoot, intMode, -1)
	dicPaintable[intMode] = SharedSheet.is_on(nodRoot)
	for strPart: String in STR_TURNED:
		_straighten(nodRoot, strPart)
	var nodSpare: Node3D = PlayerModels.make(intMode)
	for strPart: String in STR_BORROWED:
		_borrow(nodRoot, nodSpare, strPart)
	nodSpare.free()
	return nodRoot


## A part the game turns gets a pivot in its place, square to the vehicle, so it turns the right way
## however it (or the whole model) is turned round.
static func _straighten(nodRoot: Node3D, strPart: String) -> void:
	var nodPart: Node3D = nodRoot.find_child(strPart, true, false) as Node3D
	if nodPart == null:
		return
	var nodParent: Node = nodPart.get_parent()
	var trnPart: Transform3D = within(nodPart, nodRoot)
	var nodPivot: Node3D = Node3D.new()
	nodPart.name = strPart + "Model"
	nodPivot.name = strPart
	nodParent.add_child(nodPivot)
	nodPivot.transform = within(nodParent, nodRoot).affine_inverse() * Transform3D(Basis.IDENTITY, trnPart.origin)
	_move(nodPart, nodPivot)
	nodPart.transform = Transform3D(Basis.IDENTITY, trnPart.origin).affine_inverse() * trnPart


## Takes a part from the placeholder if your model has none. An empty named "Headlight" says where the
## placeholder's light goes.
static func _borrow(nodRoot: Node3D, nodSpare: Node3D, strPart: String) -> void:
	var nodSpot: Node3D = nodRoot.find_child(strPart, true, false) as Node3D
	var bolLight: bool = strPart == "Headlight"
	if nodSpot != null and (not bolLight or nodSpot is Light3D or not nodSpot.find_children("*", "Light3D", true, false).is_empty()):
		nodSpot.visible = false # Until someone is on, as in the placeholders.
		return
	var nodPart: Node3D = nodSpare.find_child(strPart, true, false) as Node3D
	if nodPart == null:
		return
	var trnAt: Transform3D = within(nodPart, nodSpare)
	if nodSpot != null:
		trnAt.origin = within(nodSpot, nodRoot).origin
		nodSpot.name = strPart + "Spot"
	# On the microlight they hang from the wing with the pod.
	var nodHolder: Node3D = nodRoot.find_child("Trike", true, false) as Node3D
	if nodHolder == null:
		nodHolder = nodRoot
	_move(nodPart, nodHolder)
	nodPart.transform = within(nodHolder, nodRoot).affine_inverse() * trnAt


static func _move(nodPart: Node3D, nodTo: Node3D) -> void:
	nodPart.owner = null
	nodPart.get_parent().remove_child(nodPart)
	nodTo.add_child(nodPart)


## Where a node is within nodRoot, neither being in the scene yet.
static func within(nodAt: Node, nodRoot: Node) -> Transform3D:
	var trnOut: Transform3D = Transform3D.IDENTITY
	var nodUp: Node = nodAt
	while nodUp != null and nodUp != nodRoot:
		if nodUp is Node3D:
			trnOut = (nodUp as Node3D).transform * trnOut
		nodUp = nodUp.get_parent()
	return trnOut


# ---------------------------------------------------------------- the traffic

## The id of a TrafficModels.Kind: "traffic/sports_car".
static func traffic_id(intKind: int) -> String:
	return "traffic/" + TrafficModels.name_of(intKind).replace(" ", "_")


## The mesh for a TrafficModels.Kind: yours, else mshSlot, else the placeholder. matCar and matPool are the
## traffic's materials (TrafficDraw). bolLeft: traffic keeps left, for the side a placeholder bus has its doors on.
static func traffic(intKind: int, matCar: Material, matPool: Material, mshSlot: Mesh = null, bolLeft: bool = false) -> Mesh:
	var mshOwn: ArrayMesh = mesh(traffic_id(intKind), matCar)
	if mshOwn != null:
		TrafficModels.add_pool(mshOwn, intKind)
		mshOwn.surface_set_material(mshOwn.get_surface_count() - 1, matPool)
		return mshOwn
	if mshSlot != null:
		return mshSlot
	if TrafficModels.has_recipe(intKind):
		var mshKit: ArrayMesh = VehicleKit.mesh(TrafficModels.recipe(intKind), matCar, true)
		TrafficModels.add_pool(mshKit, intKind)
		mshKit.surface_set_material(mshKit.get_surface_count() - 1, matPool)
		return mshKit
	var mshOut: ArrayMesh = TrafficModels.make(intKind, bolLeft)
	mshOut.surface_set_material(0, matCar)
	mshOut.surface_set_material(1, matPool)
	return mshOut


## Your model for any id as one mesh, for things a MultiMesh draws many of, or null if there is none. With
## matCar, the materials named in DIC_PARTS are swapped for it. That, or bolVehicle, also has it take paint where it is on the shared sheet.
static func mesh(strId: String, matCar: Material = null, bolVehicle: bool = false) -> ArrayMesh:
	var nodOwn: Node3D = ModelOverride.instantiate_override(strId)
	if nodOwn == null:
		return null
	var mshOwn: ArrayMesh = merge(nodOwn, matCar)
	nodOwn.free()
	if mshOwn.get_surface_count() == 0:
		push_warning("[OwnModels] Your model for %s has no meshes in it, using the placeholder." % strId)
		return null
	return SharedSheet.let_paint(mshOwn, bolVehicle or matCar != null)


## The part of a car a material stands for by its name (DIC_PARTS), or FIXED: it stays as it is.
static func part_of(matIn: Material) -> int:
	if matIn == null:
		return TrafficModels.Part.FIXED
	return DIC_PARTS.get(letters_of(matIn), TrafficModels.Part.FIXED)


## A material's name in small letters, without spaces, numbers or a last s.
static func letters_of(matIn: Material) -> String:
	var strLetters: String = ""
	for strOne: String in matIn.resource_name.to_lower():
		if strOne >= "a" and strOne <= "z":
			strLetters += strOne
	return strLetters.trim_suffix("s")


## The size of everything about to be joined.
static func _bounds(dicTools: Dictionary[Material, SurfaceTool]) -> AABB:
	var aabbOut: AABB = AABB()
	var bolFirst: bool = true
	for matEach: Material in dicTools:
		var aabbEach: AABB = dicTools[matEach].get_aabb()
		aabbOut = aabbEach if bolFirst else aabbOut.merge(aabbEach)
		bolFirst = false
	return aabbOut


## Tells car_stripes.gdshaderinc where on the vehicle each point of your paint is, as KitBodies does for its own: the faces
## that look sideways are the sides and those that look up are the bonnet and roof. The stripes fit between the sill and
## the windows, taken to be FLT_SILL and FLT_WINDOWS of the way up.
static func _place_stripes(arrData: Array, aabbAll: AABB, pckParts: PackedVector2Array, pckSpots: PackedVector2Array) -> void:
	var pckPoints: PackedVector3Array = arrData[Mesh.ARRAY_VERTEX]
	var pckNormals: PackedVector3Array = arrData[Mesh.ARRAY_NORMAL]
	var fltSill: float = aabbAll.position.y + aabbAll.size.y * FLT_SILL
	for intV: int in range(pckPoints.size()):
		var bolTop: bool = pckNormals[intV].y > 0.7
		if bolTop or absf(pckNormals[intV].x) > 0.5:
			pckParts[intV].y = 2.0 if bolTop else 1.0
		pckSpots[intV] = Vector2((pckPoints[intV].z - aabbAll.position.z) / maxf(aabbAll.size.z, 0.01),
			pckPoints[intV].x if bolTop else (pckPoints[intV].y - fltSill) / maxf(aabbAll.size.y * (FLT_WINDOWS - FLT_SILL), 0.01))


## Drawn by the traffic's material (TrafficDraw.make_car_material), so UV.x says what its parts are.
static func is_car_surface(mshIn: Mesh, intSurface: int) -> bool:
	var matUsed: ShaderMaterial = mshIn.surface_get_material(intSurface) as ShaderMaterial
	return matUsed != null and matUsed.shader != null and (matUsed.shader.resource_path == STR_CAR_SHADER or matUsed.shader == FarLook.shdFar)


## All of a model's meshes as one, with a surface for each material. With matCar, the materials named in DIC_PARTS are swapped for it.
static func merge(nodModel: Node3D, matCar: Material) -> ArrayMesh:
	var dicTools: Dictionary[Material, SurfaceTool] = {}
	var arrMeshNodes: Array[Node] = nodModel.find_children("*", "MeshInstance3D", true, false)
	if nodModel is MeshInstance3D:
		arrMeshNodes.push_front(nodModel)
	for nodEach: Node in arrMeshNodes:
		var nodMesh: MeshInstance3D = nodEach as MeshInstance3D
		if nodMesh.mesh == null or not nodMesh.visible:
			continue
		var trnAt: Transform3D = within(nodMesh, null)
		for intI: int in range(nodMesh.mesh.get_surface_count()):
			if nodMesh.mesh is ArrayMesh and (nodMesh.mesh as ArrayMesh).surface_get_primitive_type(intI) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var matUsed: Material = SharedSheet.swapped(nodMesh.material_override if nodMesh.material_override != null else nodMesh.get_active_material(intI))
			if not dicTools.has(matUsed):
				dicTools[matUsed] = SurfaceTool.new()
				dicTools[matUsed].begin(Mesh.PRIMITIVE_TRIANGLES)
			# Mirrored, its faces would be inside out.
			dicTools[matUsed].append_from(_indexed(nodMesh.mesh, intI, trnAt.basis.determinant() < 0.0), 0, trnAt)
	var mshOut: ArrayMesh = ArrayMesh.new()
	var objParts: SurfaceTool = null # All the painted and lit parts, which share a material.
	for matEach: Material in dicTools:
		var arrData: Array = dicTools[matEach].commit_to_arrays()
		var intPart: int = part_of(matEach) if matCar != null else int(TrafficModels.Part.FIXED)
		if intPart == TrafficModels.Part.FIXED:
			mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrData)
			mshOut.surface_set_material(mshOut.get_surface_count() - 1, matEach)
			continue
		var intCount: int = (arrData[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var pckColours: PackedColorArray = PackedColorArray()
		pckColours.resize(intCount)
		pckColours.fill(DIC_PART_COLOURS[intPart])
		var pckParts: PackedVector2Array = PackedVector2Array()
		pckParts.resize(intCount)
		pckParts.fill(Vector2(float(intPart), 0.0))
		var pckSpots: PackedVector2Array = PackedVector2Array()
		pckSpots.resize(intCount)
		if letters_of(matEach) == STR_STRIPED_PAINT:
			_place_stripes(arrData, _bounds(dicTools), pckParts, pckSpots)
		if intPart >= TrafficModels.Part.SPIN:
			note_hub(arrData[Mesh.ARRAY_VERTEX], pckParts, pckSpots)
		arrData[Mesh.ARRAY_TEX_UV2] = pckSpots
		arrData[Mesh.ARRAY_COLOR] = pckColours
		arrData[Mesh.ARRAY_TEX_UV] = pckParts
		var mshPart: ArrayMesh = ArrayMesh.new()
		mshPart.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrData)
		if objParts == null:
			objParts = SurfaceTool.new()
			objParts.begin(Mesh.PRIMITIVE_TRIANGLES)
		objParts.append_from(mshPart, 0, Transform3D.IDENTITY)
	if objParts != null:
		objParts.commit(mshOut)
		mshOut.surface_set_material(mshOut.get_surface_count() - 1, matCar)
	return mshOut


## Writes how far each point of the blades is from their hub, the origin, into pckParts' y and pckSpots (traffic.gdshader).
static func note_hub(pckPoints: PackedVector3Array, pckParts: PackedVector2Array, pckSpots: PackedVector2Array) -> void:
	for intV: int in range(pckParts.size()):
		if pckParts[intV].x > float(TrafficModels.Part.SPIN) - 0.5:
			pckParts[intV].y = pckPoints[intV].x
			pckSpots[intV] = Vector2(pckPoints[intV].y, pckPoints[intV].z)


## The same triangles in the same order, each facing the other way.
static func turned_over(pckIndices: PackedInt32Array) -> PackedInt32Array:
	for intI: int in range(0, pckIndices.size() - 2, 3):
		var intFirst: int = pckIndices[intI]
		pckIndices[intI] = pckIndices[intI + 2]
		pckIndices[intI + 2] = intFirst
	return pckIndices


## One surface, with its triangles the other way round if bolFlipped. It always has indices: SurfaceTool leaves out
## the meshes without any when it joins them to one that has.
static func _indexed(mshIn: Mesh, intSurface: int, bolFlipped: bool) -> ArrayMesh:
	var arrData: Array = mshIn.surface_get_arrays(intSurface)
	var pckIndices: PackedInt32Array = PackedInt32Array()
	if arrData[Mesh.ARRAY_INDEX] != null:
		pckIndices = arrData[Mesh.ARRAY_INDEX]
	if pckIndices.is_empty():
		pckIndices = PackedInt32Array(range((arrData[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
	if bolFlipped:
		pckIndices = turned_over(pckIndices)
	arrData[Mesh.ARRAY_INDEX] = pckIndices
	var mshOut: ArrayMesh = ArrayMesh.new()
	mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrData)
	return mshOut
