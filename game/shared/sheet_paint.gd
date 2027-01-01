class_name SheetPaint
extends RefCounted
## Your own models, and the game's vehicles (SheetVehicles), on the one texture sheet that the buildings have too: which materials are
## swapped for it, and the paint on top. The pictures are loaded by the city (SharedSheet, which extends this); without a city bolOn stays false
## and everything keeps its own look.

## A material with this name in your model is swapped for the shared one (OwnMeshes.letters_of).
const STR_MATERIAL: String = "sharedsheet"
## For paint(): the sheet's own colours.
const COL_NO_PAINT: Color = Color(0.0, 0.0, 0.0, 0.0)
const COL_UNKNOWN: Color = Color(-1.0, -1.0, -1.0, -1.0)
## True while the buildings are drawn with it, from the start of a world to the next. Workers read it.
static var bolOn: bool = false
static var matSheet: ShaderMaterial = null
## The main colour, as light, of the areas the game's own vehicles have (SheetLayout.looks).
static var pckLooks: PackedVector3Array = PackedVector3Array()
## The whole sheet is only made ready once a model asks for it.
static var bolModels: bool = false
## Makes the whole sheet ready, the first time a model asks for it.
static var cbModels: Callable = Callable()
## From sheet_layout.tres, for SheetVehicles: the areas of its looks, how big an area is on cars and on giant craft, and how metallic they are.
static var pckLookAreas: PackedInt32Array = PackedInt32Array()
static var fltCarSize: float = 0.4
static var fltGiantSize: float = 2.0
static var fltCarShine: float = 0.4


## What a model's own material is swapped for: the shared one if it is named after it and there is a sheet, else itself.
static func swapped(matIn: Material) -> Material:
	if not bolOn or matIn == null or OwnMeshes.letters_of(matIn) != STR_MATERIAL:
		return matIn
	if not bolModels:
		bolModels = true
		if cbModels.is_valid():
			cbModels.call()
	return matSheet


## The same for all of a model's meshes, kept as they are.
static func swap_all(nodModel: Node3D) -> void:
	for nodEach: Node in nodModel.find_children("*", "MeshInstance3D", true, false) + [nodModel]:
		var nodMesh: MeshInstance3D = nodEach as MeshInstance3D
		if nodMesh == null or nodMesh.mesh == null:
			continue
		for intI: int in range(nodMesh.mesh.get_surface_count()):
			var matWas: Material = nodMesh.get_active_material(intI)
			if swapped(matWas) != matWas:
				nodMesh.set_surface_override_material(intI, matSheet)
	paint(nodModel, COL_NO_PAINT)


## Whether any of a model is painted from the sheet, or would be.
static func is_on(nodModel: Node3D) -> bool:
	for nodEach: Node in nodModel.find_children("*", "MeshInstance3D", true, false) + [nodModel]:
		var nodMesh: MeshInstance3D = nodEach as MeshInstance3D
		if nodMesh == null or nodMesh.mesh == null:
			continue
		for intI: int in range(nodMesh.mesh.get_surface_count()):
			var matUsed: Material = nodMesh.get_active_material(intI)
			if is_sheet(matUsed) or (matUsed != null and OwnMeshes.letters_of(matUsed) == STR_MATERIAL):
				return true
	return false


# ---------------------------------------------------------------- paint


## Lets the shared surfaces of a mesh for a MultiMesh take paint, or not: each copy's then comes from the traffic's paints or the copy's colour
## (building.gdshaderinc). One of its own is put in by KitColours.
static func let_paint(mshOf: ArrayMesh, bolLet: bool) -> ArrayMesh:
	for intI: int in range(mshOf.get_surface_count()):
		if is_sheet(mshOf.surface_get_material(intI)):
			return _coloured(mshOf, [intI], Color.WHITE if bolLet else Color.BLACK)
	return mshOf


## A copy of a mesh with these surfaces, and any others on the sheet, all in one vertex colour.
static func _coloured(mshOf: Mesh, arrWhich: Array[int], colAll: Color) -> ArrayMesh:
	var mshOut: ArrayMesh = ArrayMesh.new()
	var mshArrays: ArrayMesh = mshOf as ArrayMesh
	if mshArrays != null:
		mshOut.blend_shape_mode = mshArrays.blend_shape_mode
		for intShape: int in range(mshArrays.get_blend_shape_count()):
			mshOut.add_blend_shape(mshArrays.get_blend_shape_name(intShape))
	for intI: int in range(mshOf.get_surface_count()):
		var arrData: Array = mshOf.surface_get_arrays(intI)
		if arrWhich.has(intI) or is_sheet(mshOf.surface_get_material(intI)):
			var pckColours: PackedColorArray = PackedColorArray()
			pckColours.resize((arrData[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
			pckColours.fill(colAll)
			arrData[Mesh.ARRAY_COLOR] = pckColours
		var intFlags: int = 0
		var intPrimitive: Mesh.PrimitiveType = Mesh.PRIMITIVE_TRIANGLES
		if mshArrays != null:
			intFlags = mshArrays.surface_get_format(intI) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
			intPrimitive = mshArrays.surface_get_primitive_type(intI)
		mshOut.add_surface_from_arrays(intPrimitive, arrData, mshOf.surface_get_blend_shape_arrays(intI), {}, intFlags)
		mshOut.surface_set_material(intI, mshOf.surface_get_material(intI))
	return mshOut


static func is_sheet(matIn: Material) -> bool:
	return matIn != null and matIn == matSheet


## Paints a model kept as it is (swap_all), or takes its paint off for COL_NO_PAINT. The paint is in its meshes' colours, so those
## painted get copies of their own.
static func paint(nodModel: Node3D, colPaint: Color) -> void:
	var colAll: Color = Color(colPaint, 0.0) if colPaint != COL_NO_PAINT else Color.BLACK
	for nodEach: Node in nodModel.find_children("*", "MeshInstance3D", true, false) + [nodModel]:
		var nodMesh: MeshInstance3D = nodEach as MeshInstance3D
		if nodMesh == null or nodMesh.mesh == null:
			continue
		var arrWhich: Array[int] = []
		var bolChange: bool = colPaint != COL_NO_PAINT
		for intI: int in range(nodMesh.mesh.get_surface_count()):
			if is_sheet(nodMesh.get_active_material(intI)):
				arrWhich.append(intI)
				# Colours it came with would count as paint.
				var mshArrays: ArrayMesh = nodMesh.mesh as ArrayMesh
				bolChange = bolChange or (mshArrays != null and mshArrays.surface_get_format(intI) & Mesh.ARRAY_FORMAT_COLOR != 0)
		if arrWhich.is_empty() or not bolChange or nodMesh.get_meta("paint", COL_UNKNOWN) == colAll:
			continue
		nodMesh.mesh = _coloured(nodMesh.mesh, arrWhich, colAll)
		nodMesh.set_meta("paint", colAll)
		for intI: int in arrWhich:
			nodMesh.set_surface_override_material(intI, matSheet)
