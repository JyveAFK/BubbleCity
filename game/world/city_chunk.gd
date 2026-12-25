class_name CityChunk
extends Node3D
## One district cell in the scene: the meshes CityBlockout and CityStreets filled on a
## worker thread (roads, pavements, markings, signals, shore and bridges since M2; buildings
## with shader windows, their details, cables, piers and villages since M3), the debug borders and the cell's id label, and its collision once the
## camera comes near (CityStreamer asks for it, one cell a frame). Placed at the cell's square
## corner relative to the floating origin (CityStreamer moves it when the origin shifts).

const SHD_BLOCKOUT: Shader = preload("res://game/world/blockout.gdshader")
const SHD_ROAD: Shader = preload("res://game/world/road.gdshader")
const SHD_BUILDING: Shader = preload("res://game/world/building.gdshader")
## Low buildings, pavements and lights stop being drawn this far away, metres.
const FLT_LOW_RANGE: float = 1800.0
## Road markings and street furniture (signals, railings, the seawall's parapet) stop being
## drawn this far away, metres.
const FLT_MARKINGS_RANGE: float = 900.0
const FLT_STREET_RANGE: float = 1400.0
## M3: doors, signs, roof clutter, bollards and lamps; the cables over the streets; and the
## village and farm buildings past the city, metres.
const FLT_DETAILS_RANGE: float = 700.0
const FLT_CABLES_RANGE: float = 1100.0
const FLT_VILLAGE_RANGE: float = 3500.0
## The subway's tunnels, halls and entrance buildings, metres.
const FLT_SUBWAY_RANGE: float = 2000.0
## The drains under the streets stop being drawn this far away, metres.
const FLT_SEWER_RANGE: float = 500.0

static var matBlockout: ShaderMaterial
static var matRoad: ShaderMaterial
## The road surface's material from CitySettings.matRoad (null: matRoad). Not the markings.
static var matRoadOwn: Material
## The buildings' material (M3): blockout colours plus windows (building.gdshader).
static var matBuilding: ShaderMaterial
## CitySettings.matBuilding, in place of matBuilding everywhere (null: matBuilding).
static var matBuildingOwn: Material
## CitySettings.matWall and matMetal, as the building shader's parameters (set_own_materials).
static var dicOwnTextures: Dictionary[String, Variant] = {}
## The peoples' slots, as the building shader's tables (set_peoples), by uniform name.
static var dicPeopleTables: Dictionary[String, PackedVector4Array] = {}
## How much the building windows glow (CityNight.set_windows): 1 at night, 0 in the day.
static var fltWindows: float = 1.0
## Whether the roads show puddles (GameSettings.bolPuddles, the options card).
static var bolPuddles: bool = true

var vc2iCell: Vector2i
var objData: CityCellData
var nodDebug: Node3D
## The collision triangles' corners, kept until the collision is made.
var pckCollision: PackedVector3Array = PackedVector3Array()
var nodBody: StaticBody3D
## Rough memory this chunk's meshes and collision hold, bytes (for the streamer's cache).
var intBytes: int = 0


## Fills the chunk from a worker's result: the cell's layout and its surfaces' arrays.
func setup(objDataIn: CityCellData, dicSurfaces: Dictionary, bolDebug: bool) -> void:
	objData = objDataIn
	vc2iCell = objData.vc2iCell
	name = "Cell_%d_%d" % [vc2iCell.x, vc2iCell.y]
	if matBlockout == null:
		matBlockout = ShaderMaterial.new()
		matBlockout.shader = SHD_BLOCKOUT
		matBlockout.set_shader_parameter("window_on", fltWindows)
	if matBuilding == null:
		matBuilding = ShaderMaterial.new()
		matBuilding.shader = SHD_BUILDING
		_apply_people_tables()
		_apply_own_textures()
		matBuilding.set_shader_parameter("window_on", fltWindows)
	if matRoad == null:
		matRoad = ShaderMaterial.new()
		matRoad.shader = SHD_ROAD
		matRoad.set_shader_parameter("puddles_on", 1.0 if bolPuddles else 0.0)
	if dicSurfaces.has("collision"):
		pckCollision = dicSurfaces["collision"]
	intBytes = _estimate_bytes(dicSurfaces)
	for strSurface: String in CityBlockout.STR_SURFACES:
		if not dicSurfaces.has(strSurface) or strSurface == "debug" or strSurface == "collision":
			continue
		var nodMesh: MeshInstance3D = _mesh(strSurface, dicSurfaces[strSurface])
		match strSurface:
			"ground", "water", "roads", "markings", "slabs":
				nodMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"low":
				nodMesh.visibility_range_end = FLT_LOW_RANGE
				nodMesh.visibility_range_end_margin = 150.0
				nodMesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		match strSurface:
			"roads", "markings", "slabs":
				nodMesh.material_override = matRoad
			"low", "tall", "details", "cables", "village":
				nodMesh.material_override = matBuildingOwn if matBuildingOwn != null else matBuilding
		if strSurface == "roads" and matRoadOwn != null:
			nodMesh.material_override = matRoadOwn
		match strSurface:
			"slabs":
				nodMesh.visibility_range_end = FLT_LOW_RANGE * 1.5
			"markings":
				nodMesh.visibility_range_end = FLT_MARKINGS_RANGE
				nodMesh.visibility_range_end_margin = 100.0
				nodMesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			"street":
				nodMesh.visibility_range_end = FLT_STREET_RANGE
				nodMesh.visibility_range_end_margin = 100.0
				nodMesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			"details":
				nodMesh.visibility_range_end = FLT_DETAILS_RANGE
				nodMesh.visibility_range_end_margin = 80.0
				nodMesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
				nodMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"cables":
				nodMesh.visibility_range_end = FLT_CABLES_RANGE
				nodMesh.visibility_range_end_margin = 100.0
				nodMesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
				nodMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"subway":
				# Like the drains: on render layer 2, which the Sun does not light.
				nodMesh.layers = 2
				nodMesh.visibility_range_end = FLT_SUBWAY_RANGE
				nodMesh.visibility_range_end_margin = 100.0
				nodMesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
				nodMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"sewer":
				# The drains: on their own render layer, which the Sun does not light (World), so
				# the daylight does not shine through the ground into them.
				nodMesh.layers = 2
				nodMesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				nodMesh.visibility_range_end = FLT_SEWER_RANGE
				nodMesh.visibility_range_end_margin = 60.0
				nodMesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			"village":
				nodMesh.visibility_range_end = FLT_VILLAGE_RANGE
				nodMesh.visibility_range_end_margin = 200.0
				nodMesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(nodMesh)
	if dicSurfaces.has("instances"):
		_instances(dicSurfaces["instances"])
	nodDebug = Node3D.new()
	nodDebug.name = "Debug"
	if dicSurfaces.has("debug"):
		var nodBorders: MeshInstance3D = _mesh("Borders", dicSurfaces["debug"])
		nodBorders.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodDebug.add_child(nodBorders)
	var nodLabel: Label3D = Label3D.new()
	nodLabel.name = "Id"
	var strStyle: String = CityDistrictStyle.STR_STYLE_NAMES[objData.intStyle] if objData.bolBuilt else CityTerrainType.label(objData.intTerrain)
	nodLabel.text = "%d, %d\n%s" % [vc2iCell.x, vc2iCell.y, strStyle]
	nodLabel.position = Vector3(objData.vc2Site.x, 30.0, objData.vc2Site.y)
	nodLabel.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nodLabel.fixed_size = true
	nodLabel.pixel_size = 0.0007
	nodLabel.font_size = 36
	nodLabel.outline_size = 10
	nodLabel.modulate = Color(1.0, 0.85, 0.95)
	nodLabel.no_depth_test = true
	nodLabel.visibility_range_end = 2500.0
	nodDebug.add_child(nodLabel)
	add_child(nodDebug)
	set_debug(bolDebug)


## True once the collision is made (or if the cell has none).
func has_collision() -> bool:
	return nodBody != null or pckCollision.is_empty()


## Makes the cell's collision: one static body with the roads, kerbs, islands, seawall and
## bridges as one concave shape (both faces solid, so winding never matters).
func make_collision() -> void:
	if has_collision():
		return
	var shpFaces: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	shpFaces.backface_collision = true
	shpFaces.set_faces(pckCollision)
	nodBody = StaticBody3D.new()
	nodBody.name = "Collision"
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	nodShape.shape = shpFaces
	nodBody.add_child(nodShape)
	add_child(nodBody)
	pckCollision = PackedVector3Array()


## A rough size of the surface arrays (and the collision, which is built from them).
static func _estimate_bytes(dicSurfaces: Dictionary) -> int:
	var intTotal: int = 0
	for strSurface: String in dicSurfaces:
		if strSurface == "collision":
			intTotal += (dicSurfaces[strSurface] as PackedVector3Array).size() * 24
			continue
		if strSurface == "instances":
			for strKind: String in dicSurfaces[strSurface]:
				intTotal += (dicSurfaces[strSurface][strKind] as PackedFloat32Array).size() * 8 # CPU copy and the GPU buffer
			continue
		var arrArrays: Array = dicSurfaces[strSurface]
		for varArray: Variant in arrArrays:
			match typeof(varArray):
				TYPE_PACKED_VECTOR3_ARRAY:
					intTotal += (varArray as PackedVector3Array).size() * 12
				TYPE_PACKED_VECTOR2_ARRAY:
					intTotal += (varArray as PackedVector2Array).size() * 8
				TYPE_PACKED_COLOR_ARRAY:
					intTotal += (varArray as PackedColorArray).size() * 16
				TYPE_PACKED_INT32_ARRAY:
					intTotal += (varArray as PackedInt32Array).size() * 4
				TYPE_PACKED_BYTE_ARRAY:
					intTotal += (varArray as PackedByteArray).size()
				TYPE_PACKED_FLOAT32_ARRAY:
					intTotal += (varArray as PackedFloat32Array).size() # Tangents: a byte a number on the GPU.
	return intTotal


func set_debug(bolOn: bool) -> void:
	if nodDebug != null:
		nodDebug.visible = bolOn


## The cell's repeated objects: one MultiMeshInstance3D per kind (CityInstances buffers, in the
## cell's frame). Children of the chunk, so they move with the floating origin and leave the
## scene with the chunk when it is cached. Each draws or hides as a whole, which is cheap
## to reason about at one cell (400 m) a kind. The bounds are the whole cell, so the culling
## box never needs the instances' own (and never pops on hills or raised highways). Trees are
## the exception (CityTrees).
func _instances(dicBuffers: Dictionary) -> void:
	var fltCell: float = CityGen.cell_size()
	for strKind: String in dicBuffers:
		var pckBuffer: PackedFloat32Array = dicBuffers[strKind]
		@warning_ignore("integer_division")
		var intCount: int = pckBuffer.size() / CityInstances.INT_FLOATS
		if intCount == 0:
			continue
		if CityTrees.STR_KINDS.has(strKind):
			CityTrees.add(self, strKind, pckBuffer, intCount) # Models near, impostors far.
			continue
		var mmsKind: MultiMesh = MultiMesh.new()
		# Format and colours first: they cannot be changed once the count is set.
		mmsKind.transform_format = MultiMesh.TRANSFORM_3D
		mmsKind.use_colors = true
		mmsKind.mesh = CityInstanceKinds.mesh_for(strKind)
		mmsKind.instance_count = intCount
		mmsKind.buffer = pckBuffer
		var nodKind: MultiMeshInstance3D = MultiMeshInstance3D.new()
		nodKind.name = strKind.capitalize()
		nodKind.multimesh = mmsKind
		nodKind.custom_aabb = AABB(Vector3(0.0, -200.0, 0.0), Vector3(fltCell, 1400.0, fltCell))
		nodKind.material_override = matBlockout
		if CityInstanceKinds.BUILDING.has(strKind):
			nodKind.material_override = matBuildingOwn if matBuildingOwn != null else matBuilding
		var vc2Range: Vector2 = CityInstanceKinds.RANGES[strKind]
		nodKind.visibility_range_end = vc2Range.x
		nodKind.visibility_range_end_margin = vc2Range.y
		nodKind.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(nodKind)


func _mesh(strName: String, arrArrays: Array) -> MeshInstance3D:
	var mshOut: ArrayMesh = ArrayMesh.new()
	mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrArrays)
	var nodMesh: MeshInstance3D = MeshInstance3D.new()
	nodMesh.name = strName.capitalize()
	nodMesh.mesh = mshOut
	nodMesh.material_override = matBlockout
	return nodMesh


## Sets how much the lit windows glow on every building (0 turns their emission off, for
## daytime). Kept for the material if no chunk has made it yet.
static func set_windows(fltOn: float) -> void:
	fltWindows = clampf(fltOn, 0.0, 1.0)
	if matBlockout != null:
		matBlockout.set_shader_parameter("window_on", fltWindows)
	if matBuilding != null:
		matBuilding.set_shader_parameter("window_on", fltWindows)


## Hands the peoples' metal, trim and lights (CityPeople, by Kind) to the buildings' one
## material. Main thread, before the city shows. Kept for the material if no chunk has made it
## yet. Colours go in linear, as the shader works.
static func set_peoples(arrPeoples: Array[CityPeople]) -> void:
	var pckLight: PackedVector4Array = PackedVector4Array()
	var pckMetal: PackedVector4Array = PackedVector4Array()
	var pckFinish: PackedVector4Array = PackedVector4Array()
	var pckTrim: PackedVector4Array = PackedVector4Array()
	for pckTable: PackedVector4Array in [pckLight, pckMetal, pckFinish, pckTrim]:
		pckTable.resize(CityPeople.INT_MAX)
	# Humans (0) keep zeros: the shader leaves their buildings alone.
	for intI: int in range(1, mini(arrPeoples.size(), CityPeople.INT_MAX)):
		var resPeople: CityPeople = arrPeoples[intI]
		var colLight: Color = resPeople.colLight.srgb_to_linear()
		var colMetal: Color = resPeople.colMetal.srgb_to_linear()
		pckLight[intI] = Vector4(colLight.r, colLight.g, colLight.b, resPeople.fltLightShare)
		pckMetal[intI] = Vector4(colMetal.r, colMetal.g, colMetal.b, resPeople.fltRoughness)
		pckFinish[intI] = Vector4(resPeople.fltMetallic, resPeople.fltRust, resPeople.fltFlicker, resPeople.fltGlowLine)
		pckTrim[intI] = Vector4(float(resPeople.intBandStoreys), float(resPeople.intUprightColumns), 1.0 if resPeople.bolChecks else 0.0, 0.0)
	dicPeopleTables = {"people_light": pckLight, "people_metal": pckMetal, "people_finish": pckFinish, "people_trim": pckTrim}
	_apply_people_tables()


static func _apply_people_tables() -> void:
	if matBuilding == null:
		return
	for strTable: String in dicPeopleTables:
		matBuilding.set_shader_parameter(strTable, dicPeopleTables[strTable])


## Your own materials for the buildings (CitySettings, "Materials"): matWall and matMetal lend
## their textures to the buildings' one shader; matBuilding replaces it. Main thread, before the
## city shows.
static func set_own_materials(resSettings: CitySettings) -> void:
	matBuildingOwn = resSettings.matBuilding
	var vc2On: Vector2 = Vector2.ZERO
	var vc2Normals: Vector2 = Vector2.ZERO
	var vc2Rough: Vector2 = Vector2.ONE
	dicOwnTextures = {"own_tint": resSettings.fltTextureTint}
	for intI: int in range(2):
		var matOwn: BaseMaterial3D = resSettings.matWall if intI == 0 else resSettings.matMetal
		var strName: String = "wall" if intI == 0 else "metal"
		if matOwn == null:
			continue
		vc2On[intI] = 1.0
		vc2Normals[intI] = 1.0 if matOwn.normal_enabled and matOwn.normal_texture != null else 0.0
		var fltRepeat: float = 1.0 / maxf(resSettings.fltTextureMetres, 0.01)
		dicOwnTextures[strName + "_scale"] = Vector3(matOwn.uv1_scale.x * fltRepeat, matOwn.uv1_scale.y * fltRepeat, matOwn.normal_scale)
		dicOwnTextures[strName + "_albedo"] = matOwn.albedo_texture
		dicOwnTextures[strName + "_normal"] = matOwn.normal_texture
		if matOwn is ORMMaterial3D:
			dicOwnTextures[strName + "_rough"] = matOwn.orm_texture
			dicOwnTextures[strName + "_rough_mask"] = Vector4(0.0, 1.0, 0.0, 0.0)
		else:
			vc2Rough[intI] = matOwn.roughness
			dicOwnTextures[strName + "_rough"] = matOwn.roughness_texture
			var vc4Mask: Vector4 = Vector4(0.333, 0.333, 0.333, 0.0)
			if matOwn.roughness_texture_channel < BaseMaterial3D.TEXTURE_CHANNEL_GRAYSCALE:
				vc4Mask = Vector4.ZERO
				vc4Mask[matOwn.roughness_texture_channel] = 1.0
			dicOwnTextures[strName + "_rough_mask"] = vc4Mask
	dicOwnTextures["own_on"] = vc2On
	dicOwnTextures["own_normal_on"] = vc2Normals
	dicOwnTextures["own_rough"] = vc2Rough
	_apply_own_textures()


static func _apply_own_textures() -> void:
	if matBuilding == null:
		return
	for strName: String in dicOwnTextures:
		matBuilding.set_shader_parameter(strName, dicOwnTextures[strName])


## Turns the puddles on the roads on or off everywhere. Kept for the material if no chunk has
## made it yet.
static func set_puddles(bolOn: bool) -> void:
	bolPuddles = bolOn
	if matRoad != null:
		matRoad.set_shader_parameter("puddles_on", 1.0 if bolPuddles else 0.0)
