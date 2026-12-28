class_name OwnModels
extends RefCounted
## Your own models in place of the placeholders, by ModelOverride (addons/model_override): the
## person, the five vehicles and the traffic. Each has an id, listed in the editor's Models
## dock because game/models/model_showroom.tscn has a ModelSlot for it. What a model needs: docs/OWN_MODELS.md.
##
## Without a model of yours for an id, everything is as before: the placeholder made in code.

## By CityPlayer.Mode.
const STR_PLAYER_IDS: Array[String] = ["player/person", "player/bicycle", "player/hoverbike", "player/car", "player/jetski", "player/microlight"]
## The parts the game turns by themselves (the wheels are CarController's).
const STR_TURNED: Array[String] = ["LegL", "LegR", "ArmL", "ArmR", "Trike", "Propeller"]
## The parts taken from the placeholder when yours has none of that name.
const STR_BORROWED: Array[String] = ["Rider", "Headlight"]
## Materials with these names, in the traffic, are painted and lit by traffic.gdshader. Capitals, spaces and
## anything after the letters ("Paint.001") don't matter.
const DIC_PARTS: Dictionary[String, int] = {
	"paint": TrafficModels.Part.PAINT,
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
}


# ---------------------------------------------------------------- the person and the vehicles

## The model for a CityPlayer.Mode: yours, else scnSlot's, else the placeholder.
static func player(intMode: int, scnSlot: PackedScene = null) -> Node3D:
	var nodOwn: Node3D = ModelOverride.instantiate_override(STR_PLAYER_IDS[intMode])
	if nodOwn != null:
		return _fit(nodOwn, intMode)
	if scnSlot != null:
		return scnSlot.instantiate() as Node3D
	return PlayerModels.make(intMode)


## Puts your model under a node of its own, as the controllers set their model's position and rotation
## and would lose the ones from the Models dock, and gives it what it lacks.
static func _fit(nodOwn: Node3D, intMode: int) -> Node3D:
	var nodRoot: Node3D = Node3D.new()
	nodRoot.name = CityPlayer.STR_NAMES[intMode].to_pascal_case()
	nodRoot.add_child(nodOwn)
	for nodCamera: Node in nodOwn.find_children("*", "Camera3D", true, false):
		nodCamera.free()
	# The game has its own shapes for all of these.
	for nodSolid: Node in nodRoot.find_children("*", "CollisionObject3D", true, false):
		(nodSolid as CollisionObject3D).collision_layer = 0
		(nodSolid as CollisionObject3D).collision_mask = 0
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
	return "traffic/" + TrafficModels.STR_NAMES[intKind].replace(" ", "_")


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
	var mshOut: ArrayMesh = TrafficModels.make(intKind, bolLeft)
	mshOut.surface_set_material(0, matCar)
	mshOut.surface_set_material(1, matPool)
	return mshOut


## Your model for any id as one mesh, for things a MultiMesh draws many of, or null if there is none. With
## matCar, the materials named in DIC_PARTS are swapped for it.
static func mesh(strId: String, matCar: Material = null) -> ArrayMesh:
	var nodOwn: Node3D = ModelOverride.instantiate_override(strId)
	if nodOwn == null:
		return null
	var mshOwn: ArrayMesh = _merge(nodOwn, matCar)
	nodOwn.free()
	if mshOwn.get_surface_count() == 0:
		push_warning("[OwnModels] Your model for %s has no meshes in it, using the placeholder." % strId)
		return null
	return mshOwn


## The part of a car a material stands for by its name (DIC_PARTS), or FIXED: it stays as it is.
static func part_of(matIn: Material) -> int:
	if matIn == null:
		return TrafficModels.Part.FIXED
	var strLetters: String = ""
	for strOne: String in matIn.resource_name.to_lower():
		if strOne >= "a" and strOne <= "z":
			strLetters += strOne
	return DIC_PARTS.get(strLetters.trim_suffix("s"), TrafficModels.Part.FIXED)


## All of a model's meshes as one, with a surface for each material.
static func _merge(nodModel: Node3D, matCar: Material) -> ArrayMesh:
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
			var matUsed: Material = nodMesh.material_override if nodMesh.material_override != null else nodMesh.get_active_material(intI)
			if not dicTools.has(matUsed):
				dicTools[matUsed] = SurfaceTool.new()
				dicTools[matUsed].begin(Mesh.PRIMITIVE_TRIANGLES)
			if trnAt.basis.determinant() < 0.0: # Mirrored, which would turn its faces inside out.
				dicTools[matUsed].append_from(_flipped(nodMesh.mesh, intI), 0, trnAt)
			else:
				dicTools[matUsed].append_from(nodMesh.mesh, intI, trnAt)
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


## One surface with its triangles the other way round.
static func _flipped(mshIn: Mesh, intSurface: int) -> ArrayMesh:
	var arrData: Array = mshIn.surface_get_arrays(intSurface)
	var pckIndices: PackedInt32Array = PackedInt32Array()
	if arrData[Mesh.ARRAY_INDEX] != null:
		pckIndices = arrData[Mesh.ARRAY_INDEX]
	if pckIndices.is_empty():
		pckIndices = PackedInt32Array(range((arrData[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
	pckIndices.reverse()
	arrData[Mesh.ARRAY_INDEX] = pckIndices
	var mshOut: ArrayMesh = ArrayMesh.new()
	mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrData)
	return mshOut
