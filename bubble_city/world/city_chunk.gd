class_name CityChunk
extends Node3D
## One district cell in the scene: the meshes CityBlockout and CityStreets filled on a
## worker thread (roads, pavements, markings, signals, shore and bridges since M2; buildings
## with shader windows, their details, cables, piers and villages since M3), the debug borders and the cell's id label, and its collision once the
## camera comes near (CityStreamer asks for it, one cell a frame). Placed at the cell's square
## corner relative to the floating origin (CityStreamer moves it when the origin shifts).

const SHD_BLOCKOUT: Shader = preload("res://bubble_city/world/blockout.gdshader")
const SHD_ROAD: Shader = preload("res://bubble_city/world/road.gdshader")
## The buildings' own materials, by Mat: walls and all that is on them, metal, and struts.
enum Mat { STONE, METAL, STRUTS }
const STR_BUILDING_MATERIALS: Array[String] = ["res://bubble_city/world/materials/building_stone.tres",
	"res://bubble_city/world/materials/building_metal.tres", "res://bubble_city/world/materials/building_struts.tres"]
## A building surface's arrays are kept by its name and one of these, by Mat.
const ARR_MATERIAL_SUFFIX: Array[String] = ["", "/metal", "/struts"]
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
## The drains under the streets stop being drawn this far past the district's own reach, metres. Not from its middle, as for the
## rest: you are inside them, and where the big tunnels meet, at a district's corners, is the furthest from it. For the same reason they
## never fade (they would turn see-through round you) and fltRangeShare leaves them alone.
const FLT_SEWER_VIEW: float = 250.0

## The most edges a blackout's district has, and how far past them it reaches, metres (as in the shaders).
const INT_DARK_EDGES: int = 16
const FLT_DARK_GROW: float = 5.0

static var matBlockout: ShaderMaterial
static var matRoad: ShaderMaterial
## The road surface's material from CitySettings.matRoad (null: matRoad). Not the markings.
static var matRoadOwn: Material
## The buildings' materials, by Mat (building.gdshaderinc, or your own from CitySettings).
static var arrMatBuildings: Array[Material] = []
## The peoples' slots, as the building shader's tables (set_peoples), by uniform name.
static var dicPeopleTables: Dictionary[String, PackedVector4Array] = {}
## How much the building windows glow (CityNight.set_windows): 1 at night, 0 in the day.
static var fltWindows: float = 1.0
## The share of streets whose neon is on (CityNight.set_windows): 1 at night, 0 in the day.
static var fltNeon: float = 1.0
static var fltClockHour: float = 0.0
## The blackout (set_dark, set_dark_place).
static var fltDark: float = 0.0
static var pckDarkEdges: PackedVector3Array = PackedVector3Array()
## Whether the roads show puddles (CityOptions.bolPuddles, the options card).
static var bolPuddles: bool = true
## Small things are drawn out to this share of the distances above (QualitySettings.fltDetailRange).
static var fltRangeShare: float = 1.0
## The wet road's parameters by name (set_wet, set_rain_cover), for the material once it is made.
static var dicWet: Dictionary[String, Variant] = {}

## A thing's solid box has its middle this near to where it stands, along the ground, metres: a car's leans with the kerb.
const FLT_SAME_SPOT: float = 0.4

var vc2iCell: Vector2i
var objData: CityCellData
var nodDebug: Node3D
var bolShowDebug: bool = false
## What is still to be put in the scene (step()), and what from.
var arrSteps: Array[String] = []
var dicSurfaces: Dictionary = {}
var dicMeshes: Dictionary[String, ArrayMesh] = {}
## The collision triangles' corners, kept until the collision is made.
var pckCollision: PackedVector3Array = PackedVector3Array()
var nodBody: StaticBody3D
## What is solid about the things on the streets (CityCellData.pckStreetSolid), once the collision is made.
var shpStreet: ConcavePolygonShape3D
## The meshes that stop being drawn some way off, and how far that is before fltRangeShare.
var dicRanges: Dictionary[GeometryInstance3D, float] = {}
## Rough memory this chunk's meshes and collision hold, bytes (for the streamer's cache).
var intBytes: int = 0


## On a worker thread, the slow half of making a chunk: turns a cell's surface arrays into meshes,
## which are taken out of dicArrays as they are done ("meshes" holds them instead, by name; "bytes"
## is their rough size). What is left for the main thread is to put them in the scene.
static func make_meshes(dicArrays: Dictionary) -> void:
	dicArrays["bytes"] = _estimate_bytes(dicArrays)
	var dicMade: Dictionary[String, ArrayMesh] = {}
	for strSurface: String in CityBlockout.STR_SURFACES:
		if strSurface == "collision":
			continue
		if SharedSheet.bolOn and CityBlockout.DIC_BUILDING.has(strSurface):
			_join(dicArrays, strSurface)
		var mshOut: ArrayMesh = ArrayMesh.new()
		# Which material each of a building surface's parts has, by Mat.
		var pckMats: PackedInt32Array = PackedInt32Array()
		for intMat: int in range(ARR_MATERIAL_SUFFIX.size() if CityBlockout.DIC_BUILDING.has(strSurface) else 1):
			var strArrays: String = strSurface + ARR_MATERIAL_SUFFIX[intMat]
			if dicArrays.has(strArrays):
				mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dicArrays[strArrays])
				dicArrays.erase(strArrays)
				pckMats.append(intMat)
		if not pckMats.is_empty():
			mshOut.set_meta("mats", pckMats)
			dicMade[strSurface] = mshOut
	dicArrays["meshes"] = dicMade


## With one material for all of a building (SharedSheet), its stone, metal and struts are one surface: one draw call and not three.
static func _join(dicArrays: Dictionary, strSurface: String) -> void:
	var arrAll: Array = []
	for strSuffix: String in ARR_MATERIAL_SUFFIX:
		var strArrays: String = strSurface + strSuffix
		if not dicArrays.has(strArrays):
			continue
		if arrAll.is_empty():
			arrAll = dicArrays[strArrays]
		else:
			for intI: int in range(arrAll.size()):
				if arrAll[intI] != null:
					arrAll[intI].append_array(dicArrays[strArrays][intI])
		dicArrays.erase(strArrays)
	if not arrAll.is_empty():
		dicArrays[strSurface] = arrAll


## Starts the chunk from a worker's result: the cell's layout and what make_meshes() left. Then call
## step() until it returns true, over as many frames as it takes; it is not drawn until then.
func setup(objDataIn: CityCellData, dicSurfacesIn: Dictionary) -> void:
	objData = objDataIn
	vc2iCell = objData.vc2iCell
	name = "Cell_%d_%d" % [vc2iCell.x, vc2iCell.y]
	visible = false
	make_materials()
	if dicSurfacesIn.has("collision"):
		pckCollision = dicSurfacesIn["collision"]
	intBytes = int(dicSurfacesIn["bytes"]) + objData.pckStreetSolid.size() * 24
	dicSurfaces = dicSurfacesIn
	dicMeshes = dicSurfaces["meshes"]
	arrSteps.assign(dicMeshes.keys())
	arrSteps.erase("debug")
	arrSteps.append_array(["instances", "debug"])


## The materials every chunk shares, if they are not there yet.
static func make_materials() -> void:
	if matBlockout == null:
		matBlockout = ShaderMaterial.new()
		matBlockout.shader = SHD_BLOCKOUT
		WebLooks.simplify(matBlockout)
		matBlockout.set_shader_parameter("window_on", fltWindows)
	if arrMatBuildings.is_empty():
		set_building_materials([null, null, null])
	if matRoad == null:
		matRoad = ShaderMaterial.new()
		matRoad.shader = SHD_ROAD
		matRoad.set_shader_parameter("puddles_on", 1.0 if bolPuddles else 0.0)
		for strName: String in dicWet:
			matRoad.set_shader_parameter(strName, dicWet[strName])


## Puts the next piece in the scene. True once the chunk is whole.
func step() -> bool:
	if arrSteps.is_empty():
		return true
	var strStep: String = arrSteps.pop_front()
	match strStep:
		"instances":
			if dicSurfaces.has("instances"):
				_instances(dicSurfaces["instances"])
		"debug":
			_add_debug()
		_:
			_add_surface(strStep, dicMeshes[strStep])
	if not arrSteps.is_empty():
		return false
	dicSurfaces = {}
	dicMeshes = {}
	visible = true
	return true


## One of the cell's meshes, with its materials and how far off it is drawn.
func _add_surface(strSurface: String, mshSurface: ArrayMesh) -> void:
	var nodMesh: MeshInstance3D = _building_mesh(strSurface, mshSurface) if CityBlockout.DIC_BUILDING.has(strSurface) else _mesh(strSurface, mshSurface)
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
			nodMesh.visibility_range_end = mshSurface.get_aabb().size.length() * 0.5 + FLT_SEWER_VIEW
			nodMesh.visibility_range_end_margin = 20.0
		"village":
			nodMesh.visibility_range_end = FLT_VILLAGE_RANGE
			nodMesh.visibility_range_end_margin = 200.0
			nodMesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	if strSurface != "sewer":
		_set_range(nodMesh, nodMesh.visibility_range_end)
	add_child(nodMesh)


## fltRange: metres, 0 for a mesh that is always drawn.
func _set_range(nodShape: GeometryInstance3D, fltRange: float) -> void:
	if fltRange <= 0.0:
		return
	dicRanges[nodShape] = fltRange
	nodShape.visibility_range_end = fltRange * fltRangeShare


## fltRangeShare has changed.
func follow_range_share() -> void:
	for nodShape: GeometryInstance3D in dicRanges:
		nodShape.visibility_range_end = dicRanges[nodShape] * fltRangeShare


## The borders and the cell's label (B shows them).
func _add_debug() -> void:
	nodDebug = Node3D.new()
	nodDebug.name = "Debug"
	if dicMeshes.has("debug"):
		var nodBorders: MeshInstance3D = _mesh("Borders", dicMeshes["debug"])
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
	set_debug(bolShowDebug)


## True once the collision is made (or if the cell has none).
func has_collision() -> bool:
	return nodBody != null or (pckCollision.is_empty() and objData.pckStreetSolid.is_empty())


## Makes the cell's collision: one static body with the roads, kerbs, islands, seawall and
## bridges as one concave shape (both faces solid, so winding never matters).
func make_collision() -> void:
	if has_collision():
		return
	nodBody = StaticBody3D.new()
	nodBody.name = "Collision"
	if not pckCollision.is_empty():
		_add_faces(pckCollision)
	if not objData.pckStreetSolid.is_empty():
		shpStreet = _add_faces(objData.pckStreetSolid)
	add_child(nodBody)
	pckCollision = PackedVector3Array()


func _add_faces(pckFaces: PackedVector3Array) -> ConcavePolygonShape3D:
	var shpFaces: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	shpFaces.backface_collision = true
	shpFaces.set_faces(pckFaces)
	var nodShape: CollisionShape3D = CollisionShape3D.new()
	nodShape.shape = shpFaces
	nodBody.add_child(nodShape)
	return shpFaces


## Something on the streets that stood at vc3At, from the cell's corner, has been wrecked: it is no longer solid.
func clear_solid(vc3At: Vector3) -> void:
	var pckAll: PackedVector3Array = objData.pckStreetSolid
	for intI: int in range(0, pckAll.size(), StreetPlot.INT_BOX):
		var vc3Mid: Vector3 = Vector3.ZERO
		for intK: int in range(StreetPlot.INT_BOX):
			vc3Mid += pckAll[intI + intK]
		vc3Mid /= float(StreetPlot.INT_BOX)
		if Vector2(vc3Mid.x - vc3At.x, vc3Mid.z - vc3At.z).length_squared() > FLT_SAME_SPOT * FLT_SAME_SPOT:
			continue
		objData.pckStreetSolid = pckAll.slice(0, intI) + pckAll.slice(intI + StreetPlot.INT_BOX)
		if shpStreet != null:
			shpStreet.set_faces(objData.pckStreetSolid)
		return


## A rough size of the surface arrays (and the collision, which is built from them).
static func _estimate_bytes(dicArrays: Dictionary) -> int:
	var intTotal: int = 0
	for strSurface: String in dicArrays:
		if strSurface == "collision":
			intTotal += (dicArrays[strSurface] as PackedVector3Array).size() * 24
			continue
		if strSurface == "instances":
			for strKind: String in dicArrays[strSurface]:
				intTotal += (dicArrays[strSurface][strKind] as PackedFloat32Array).size() * 8 # CPU copy and the GPU buffer
			continue
		var arrArrays: Array = dicArrays[strSurface]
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
	bolShowDebug = bolOn
	if nodDebug != null:
		nodDebug.visible = bolOn


## The cell's repeated objects: one MultiMeshInstance3D per kind (CityInstances buffers, in the
## cell's frame). Children of the chunk, so they move with the floating origin and leave the
## scene with the chunk when it is cached. Each draws or hides as a whole, which is cheap
## to reason about at one cell (400 m) a kind. The bounds are round the instances as they stand,
## because how far away a node is, for its range, is measured to the middle of its bounds. Trees
## do it their own way (CityTrees).
func _instances(dicBuffers: Dictionary) -> void:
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
		nodKind.custom_aabb = _instances_box(pckBuffer, mmsKind.mesh.get_aabb())
		if not CityInstanceKinds.dicOwn.has(strKind):
			nodKind.material_override = matBlockout
		if CityInstanceKinds.BUILDING.has(strKind):
			nodKind.material_override = arrMatBuildings[Mat.METAL]
		var vc2Range: Vector2 = CityInstanceKinds.RANGES[strKind]
		_set_range(nodKind, vc2Range.x)
		nodKind.visibility_range_end_margin = vc2Range.y
		nodKind.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(nodKind)


## The box round a kind's instances, wherever each is turned.
static func _instances_box(pckBuffer: PackedFloat32Array, aabbMesh: AABB) -> AABB:
	var fltReach: float = maxf(aabbMesh.position.length(), aabbMesh.end.length())
	var aabbOut: AABB = AABB()
	for intI: int in range(0, pckBuffer.size(), CityInstances.INT_FLOATS):
		var vc3At: Vector3 = Vector3(pckBuffer[intI + 3], pckBuffer[intI + 7], pckBuffer[intI + 11])
		var fltScale: float = maxf(Vector3(pckBuffer[intI], pckBuffer[intI + 4], pckBuffer[intI + 8]).length(), Vector3(pckBuffer[intI + 1], pckBuffer[intI + 5], pckBuffer[intI + 9]).length())
		var aabbOne: AABB = AABB(vc3At, Vector3.ZERO).grow(fltReach * fltScale)
		aabbOut = aabbOne if intI == 0 else aabbOut.merge(aabbOne)
	return aabbOut


## A buildings' surface: one mesh with a surface for each material it has.
func _building_mesh(strName: String, mshOut: ArrayMesh) -> MeshInstance3D:
	var pckMats: PackedInt32Array = mshOut.get_meta("mats")
	for intI: int in range(pckMats.size()):
		mshOut.surface_set_material(intI, arrMatBuildings[pckMats[intI]])
	var nodMesh: MeshInstance3D = MeshInstance3D.new()
	nodMesh.name = strName.capitalize()
	nodMesh.mesh = mshOut
	return nodMesh


func _mesh(strName: String, mshOut: ArrayMesh) -> MeshInstance3D:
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
	_building_parameter("window_on", fltWindows)


## The traffic lights' clock, seconds (TrafficLights.advance): which lamps are lit.
static func set_signal_clock(fltSeconds: float) -> void:
	if matBlockout != null:
		matBlockout.set_shader_parameter("signal_clock", fltSeconds)


## Sets the share of streets whose neon (signs, lamps on the buildings, the peoples' lit trim) is
## on. Each street goes off as one, in its own turn (CityMeshBuilder.intStreet). Kept like the windows.
static func set_neon(fltOn: float) -> void:
	fltNeon = clampf(fltOn, 0.0, 1.0)
	_building_parameter("neon_on", fltNeon)


## How much of the power is gone in the blackout's district, 0 to 1, and which district that is: its edges
## (power.gdshaderinc), and the height under which the lights stay on. NewsBlackout.
static func set_dark(fltAmount: float) -> void:
	fltDark = fltAmount
	_power_parameter("dark_amount", fltAmount)


static func set_dark_place(pckEdges: PackedVector3Array, fltFloor: float) -> void:
	pckDarkEdges = pckEdges.slice(0, INT_DARK_EDGES)
	var pckAll: PackedVector3Array = pckDarkEdges.duplicate()
	pckAll.resize(INT_DARK_EDGES)
	_power_parameter("dark_edges", pckAll)
	_power_parameter("dark_count", pckDarkEdges.size())
	_power_parameter("dark_floor", fltFloor)


static func _power_parameter(strName: String, varValue: Variant) -> void:
	make_materials()
	matBlockout.set_shader_parameter(strName, varValue)
	_building_parameter(strName, varValue)


## How much power there is at a place in the scene, 0 to 1: the same sum as power_at() in power.gdshaderinc.
static func power_at(vc3At: Vector3) -> float:
	if fltDark <= 0.0:
		return 1.0
	for vc3Edge: Vector3 in pckDarkEdges:
		if vc3At.x * vc3Edge.x + vc3At.z * vc3Edge.y > vc3Edge.z + FLT_DARK_GROW:
			return 1.0
	return 1.0 - fltDark


## The time every clock on the buildings shows, hours (0 to 24). Kept like the windows.
static func set_clock(fltHour: float) -> void:
	fltClockHour = fltHour
	_building_parameter("clock_hour", fltClockHour)


## Hands the peoples' metal, trim and lights (CityPeople, by Kind) to the buildings' one
## material. Main thread, before the city shows. Kept for the material if no chunk has made it
## yet. Colours go in linear, as the shader works.
static func set_peoples(arrPeoples: Array[CityPeople]) -> void:
	var pckLight: PackedVector4Array = PackedVector4Array()
	var pckMetal: PackedVector4Array = PackedVector4Array()
	var pckFinish: PackedVector4Array = PackedVector4Array()
	var pckTrim: PackedVector4Array = PackedVector4Array()
	var pckGlow: PackedVector4Array = PackedVector4Array()
	var pckStruts: PackedVector4Array = PackedVector4Array()
	for pckTable: PackedVector4Array in [pckLight, pckMetal, pckFinish, pckTrim, pckGlow, pckStruts]:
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
		var colStruts: Color = resPeople.colStruts.srgb_to_linear()
		pckGlow[intI] = Vector4(resPeople.fltGlowStone, resPeople.fltGlowMetal, resPeople.fltGlowStruts, 0.0)
		pckStruts[intI] = Vector4(colStruts.r, colStruts.g, colStruts.b, resPeople.fltTint)
	dicPeopleTables = {"people_light": pckLight, "people_metal": pckMetal, "people_finish": pckFinish, "people_trim": pckTrim,
		"people_glow": pckGlow, "people_struts": pckStruts}
	_apply_people_tables()


static func _apply_people_tables() -> void:
	for strTable: String in dicPeopleTables:
		_building_parameter(strTable, dicPeopleTables[strTable])


## Sets one of building.gdshaderinc's parameters on all the buildings' materials that are shaders.
static func _building_parameter(strName: String, varValue: Variant) -> void:
	for matOne: Material in arrMatBuildings:
		if matOne is ShaderMaterial:
			(matOne as ShaderMaterial).set_shader_parameter(strName, varValue)


## The buildings' materials by Mat, from CitySettings (null: the ones in bubble_city/world/materials).
## Shaders are copied, so what is set here never ends up in the saved ones. Main thread, before
## the city shows. With your texture sheet, one material is all three.
static func set_building_materials(arrOwn: Array[Material]) -> void:
	arrMatBuildings = []
	if SharedSheet.start():
		arrMatBuildings = [SharedSheet.matSheet, SharedSheet.matSheet, SharedSheet.matSheet]
	for intMat: int in range(arrMatBuildings.size(), STR_BUILDING_MATERIALS.size()):
		var matOne: Material = arrOwn[intMat] if arrOwn[intMat] != null else load(STR_BUILDING_MATERIALS[intMat]) as Material
		if matOne is ShaderMaterial:
			var matShader: ShaderMaterial = matOne.duplicate() as ShaderMaterial
			var vc4On: Vector4 = Vector4.ZERO
			for intI: int in range(4):
				if matShader.get_shader_parameter(["albedo_texture", "normal_texture", "roughness_texture", "glow_texture"][intI]) != null:
					vc4On[intI] = 1.0
			matShader.set_shader_parameter("texture_on", vc4On)
			WebLooks.simplify(matShader)
			matOne = matShader
		arrMatBuildings.append(matOne)
	_apply_people_tables()
	_building_parameter("window_on", fltWindows)
	_building_parameter("neon_on", fltNeon)
	_building_parameter("clock_hour", fltClockHour)


## Turns the puddles on the roads on or off everywhere. Kept for the material if no chunk has
## made it yet.
static func set_puddles(bolOn: bool) -> void:
	bolPuddles = bolOn
	if matRoad != null:
		matRoad.set_shader_parameter("puddles_on", 1.0 if bolPuddles else 0.0)


## How wet the roads and pavements are (CityWeather): the share of a level road under puddles, the
## roughness between them, and how hard it rains (the ripples), all 0 to 1. A road material of your
## own that is a shader gets the same parameters: puddle_amount, wet_roughness, rain and rain_cover.
static func set_wet(fltPuddles: float, fltRoughness: float, fltRain: float) -> void:
	_road_parameter("puddle_amount", fltPuddles)
	_road_parameter("wet_roughness", fltRoughness)
	_road_parameter("rain", fltRain)


## The map of what is under cover round the camera (CityRain).
static func set_rain_cover(texCover: Texture2D) -> void:
	_road_parameter("rain_cover", texCover)


static func _road_parameter(strName: String, varValue: Variant) -> void:
	dicWet[strName] = varValue
	for matOne: Material in [matRoad, matRoadOwn]:
		if matOne is ShaderMaterial:
			(matOne as ShaderMaterial).set_shader_parameter(strName, varValue)


## How far on a street's neon is, 0 to 1, by its turn (CityMeshBuilder.street_turn): the same sum as in
## building.gdshaderinc.
static func neon_of(intTurn: int) -> float:
	return smoothstep(0.0, 0.012, fltNeon - (float(intTurn) + 0.3) / 16.0)
