class_name OwnMeshes
extends RefCounted
## Turns a model of yours (ModelOverride) into one mesh, for the things drawn many at a time, and moves and joins meshes: what the city's and the
## vehicles' models both need. The vehicles' own ids and the rest are in  What a model needs: neon_shared/docs/OWN_MODELS.md.

## Paint that takes a faction's stripes (CarStripes), and where on your model they fit.
const STR_STRIPED_PAINT: String = "stripedpaint"
const FLT_SILL: float = 0.18
const FLT_WINDOWS: float = 0.62
## Materials with these names, in the traffic and the vehicle kit, are painted and lit by traffic.gdshader. Capitals, spaces and
## anything after the letters ("Paint.001") don't matter.
const DIC_PARTS: Dictionary[String, int] = {
	"paint": Shapes.Part.PAINT,
	STR_STRIPED_PAINT: Shapes.Part.PAINT,
	"headlight": Shapes.Part.HEADLIGHT,
	"taillight": Shapes.Part.TAIL,
	"indicatorleft": Shapes.Part.LEFT,
	"indicatorright": Shapes.Part.RIGHT,
	"policeblue": Shapes.Part.BLUE,
	"policered": Shapes.Part.RED,
	"underglow": Shapes.Part.UNDERGLOW,
	"inside": Shapes.Part.INSIDE,
	"blind": Shapes.Part.BLIND,
	"stripea": Shapes.Part.STRIPE_A,
	"stripeb": Shapes.Part.STRIPE_B,
	"stripec": Shapes.Part.STRIPE_C,
	"blades": Shapes.Part.SPIN,
	"sideblades": Shapes.Part.SPIN_SIDE,
}
const DIC_PART_COLOURS: Dictionary[int, Color] = {
	Shapes.Part.PAINT: Color.WHITE,
	Shapes.Part.HEADLIGHT: Shapes.COL_HEADLIGHT,
	Shapes.Part.TAIL: Shapes.COL_TAIL,
	Shapes.Part.LEFT: Shapes.COL_AMBER,
	Shapes.Part.RIGHT: Shapes.COL_AMBER,
	Shapes.Part.BLUE: Shapes.COL_BLUE,
	Shapes.Part.RED: Shapes.COL_TAIL,
	Shapes.Part.UNDERGLOW: Color.WHITE,
	Shapes.Part.INSIDE: Shapes.COL_INSIDE,
	Shapes.Part.BLIND: Shapes.COL_BLIND,
	Shapes.Part.STRIPE_A: Color.WHITE,
	Shapes.Part.STRIPE_B: Color.WHITE,
	Shapes.Part.STRIPE_C: Color.WHITE,
	Shapes.Part.SPIN: Shapes.COL_TRIM,
	Shapes.Part.SPIN_SIDE: Shapes.COL_TRIM,
}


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
	return SheetPaint.let_paint(mshOwn, bolVehicle or matCar != null)


## The part of a car a material stands for by its name (DIC_PARTS), or FIXED: it stays as it is.
static func part_of(matIn: Material) -> int:
	if matIn == null:
		return Shapes.Part.FIXED
	return DIC_PARTS.get(letters_of(matIn), Shapes.Part.FIXED)


## A material's name in small letters, without spaces, numbers or a last s.
static func letters_of(matIn: Material) -> String:
	var strLetters: String = ""
	for strOne: String in matIn.resource_name.to_lower():
		if strOne >= "a" and strOne <= "z":
			strLetters += strOne
	return strLetters.trim_suffix("s")


## Drawn by the traffic's material (CarLook.make_car_material), so UV.x says what its parts are.
static func is_car_surface(mshIn: Mesh, intSurface: int) -> bool:
	var matUsed: ShaderMaterial = mshIn.surface_get_material(intSurface) as ShaderMaterial
	return matUsed != null and matUsed.shader != null and (matUsed.shader.resource_path == SheetVehicles.STR_SHADER or matUsed.shader == SheetVehicles.shdSheet \
		or SheetVehicles.dicFar.values().has(matUsed.shader))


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
			var matUsed: Material = SheetPaint.swapped(nodMesh.material_override if nodMesh.material_override != null else nodMesh.get_active_material(intI))
			if not dicTools.has(matUsed):
				dicTools[matUsed] = SurfaceTool.new()
				dicTools[matUsed].begin(Mesh.PRIMITIVE_TRIANGLES)
			# Mirrored, its faces would be inside out.
			dicTools[matUsed].append_from(_indexed(nodMesh.mesh, intI, trnAt.basis.determinant() < 0.0), 0, trnAt)
	var mshOut: ArrayMesh = ArrayMesh.new()
	var objParts: SurfaceTool = null # All the painted and lit parts, which share a material.
	for matEach: Material in dicTools:
		var arrData: Array = dicTools[matEach].commit_to_arrays()
		var intPart: int = part_of(matEach) if matCar != null else int(Shapes.Part.FIXED)
		if intPart == Shapes.Part.FIXED:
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
		if intPart >= Shapes.Part.SPIN:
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


## Writes how far each point of the blades is from their hub, the origin, into pckParts' y and pckSpots (traffic.gdshader).
static func note_hub(pckPoints: PackedVector3Array, pckParts: PackedVector2Array, pckSpots: PackedVector2Array) -> void:
	for intV: int in range(pckParts.size()):
		if pckParts[intV].x > float(Shapes.Part.SPIN) - 0.5:
			pckParts[intV].y = pckPoints[intV].x
			pckSpots[intV] = Vector2(pckPoints[intV].y, pckPoints[intV].z)


## The same triangles in the same order, each facing the other way.
static func turned_over(pckIndices: PackedInt32Array) -> PackedInt32Array:
	for intI: int in range(0, pckIndices.size() - 2, 3):
		var intFirst: int = pckIndices[intI]
		pckIndices[intI] = pckIndices[intI + 2]
		pckIndices[intI + 2] = intFirst
	return pckIndices


## Where a node is within nodRoot, neither being in the scene yet.
static func within(nodAt: Node, nodRoot: Node) -> Transform3D:
	var trnOut: Transform3D = Transform3D.IDENTITY
	var nodUp: Node = nodAt
	while nodUp != null and nodUp != nodRoot:
		if nodUp is Node3D:
			trnOut = (nodUp as Node3D).transform * trnOut
		nodUp = nodUp.get_parent()
	return trnOut


# ---------------------------------------------------------------- changing and joining them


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
		if arrData[Mesh.ARRAY_COLOR] != null and arrData[Mesh.ARRAY_TEX_UV] != null and arrData[Mesh.ARRAY_TEX_UV2] != null and is_car_surface(mshIn, intI):
			_move_hubs(arrData, trnTo.basis)
		if bolMirrored:
			var pckOrder: PackedInt32Array = PackedInt32Array()
			if arrData[Mesh.ARRAY_INDEX] != null:
				pckOrder = arrData[Mesh.ARRAY_INDEX]
			if pckOrder.is_empty():
				pckOrder = PackedInt32Array(range(pckPoints.size()))
			arrData[Mesh.ARRAY_INDEX] = turned_over(pckOrder)
			if arrData[Mesh.ARRAY_COLOR] != null and arrData[Mesh.ARRAY_TEX_UV] != null and is_car_surface(mshIn, intI):
				var pckParts: PackedVector2Array = arrData[Mesh.ARRAY_TEX_UV]
				for intV: int in range(pckParts.size()):
					var intPart: int = roundi(pckParts[intV].x)
					if intPart == Shapes.Part.RIGHT or intPart == Shapes.Part.LEFT:
						pckParts[intV].x = float(Shapes.Part.RIGHT + Shapes.Part.LEFT - intPart)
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
		if pckParts[intV].x > float(Shapes.Part.SPIN) - 0.5:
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
	var mshOut: ArrayMesh = merge(nodAll, null)
	nodAll.free()
	return mshOut
