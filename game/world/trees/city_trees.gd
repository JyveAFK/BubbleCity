class_name CityTrees
extends RefCounted
## Draws the placeholder trees (CityInstanceKinds BROADLEAF and PINE) as models up close and
## impostors further out, swapped tree by tree in the shaders. Each kind has one model material,
## one card mesh and one card material shared by every cell; bake() fills the card ones in at
## start-up, so cells made before it finishes need no changes. Options: CitySettings, "Trees".
## Main thread only.

enum Draw { MODELS_THEN_CARDS, MODELS_ONLY, CARDS_ONLY }
enum ImpostorLayout { OFF, FULL_QUAD, TIGHT_QUAD, BANDS, TRIANGLES }

const STR_KINDS: Array[String] = ["tree_broadleaf", "tree_pine"]
const SHD_MODEL: Shader = preload("res://game/world/trees/city_tree_model.gdshader")
const SHD_IMPOSTOR: Shader = preload("res://game/world/trees/city_tree_impostor.gdshader")
const SHD_CARD: Shader = preload("res://game/world/trees/city_tree_card.gdshader")
## Pixels up a flat card's side view.
const INT_CARD_HEIGHT: int = 256

static var resSettings: CitySettings
static var fltFadeStart: float = 200.0
static var fltFadeEnd: float = 260.0
static var dicModelMaterials: Dictionary[String, ShaderMaterial] = {}
static var dicCardMaterials: Dictionary[String, ShaderMaterial] = {}
static var dicCardMeshes: Dictionary[String, ArrayMesh] = {}
static var dicBaked: Dictionary[String, bool] = {}


## Call once when the world starts, before cells are added. nodHost holds the bake's viewports
## for a few frames (the tree's root, so leaving the world mid-bake is harmless).
static func setup(resSettingsIn: CitySettings, nodHost: Node) -> void:
	resSettings = resSettingsIn
	fltFadeStart = resSettings.fltTreeModelDistance
	fltFadeEnd = fltFadeStart + maxf(resSettings.fltTreeFadeDistance, 1.0)
	if resSettings.intTreeDraw == Draw.MODELS_ONLY:
		fltFadeStart = 1.0e7
		fltFadeEnd = 1.1e7
	elif resSettings.intTreeDraw == Draw.CARDS_ONLY:
		fltFadeStart = -2.0
		fltFadeEnd = -1.0
	dicBaked.clear() # The options may have changed since the last world.
	for strKind: String in STR_KINDS:
		_make_shared(strKind)
	if resSettings.intTreeDraw != Draw.MODELS_ONLY and DisplayServer.get_name() != "headless":
		_bake_all.call_deferred(nodHost)


static func _make_shared(strKind: String) -> void:
	if not dicModelMaterials.has(strKind):
		dicModelMaterials[strKind] = ShaderMaterial.new()
		dicModelMaterials[strKind].shader = SHD_MODEL
		dicCardMaterials[strKind] = ShaderMaterial.new()
		dicCardMeshes[strKind] = ArrayMesh.new()
	var matCard: ShaderMaterial = dicCardMaterials[strKind]
	matCard.shader = SHD_CARD
	matCard.set_shader_parameter("use_card_texture", false)
	var aabb: AABB = CityInstanceKinds.mesh_for(strKind).get_aabb()
	matCard.set_shader_parameter("width", maxf(aabb.size.x, aabb.size.z))
	matCard.set_shader_parameter("height", aabb.end.y)
	matCard.set_shader_parameter("foliage_color",
		CityInstanceKinds.COL_NEEDLE if strKind == CityInstanceKinds.PINE else CityInstanceKinds.COL_LEAF)
	_set_card_mesh(strKind, _quad())
	for matEach: ShaderMaterial in [dicModelMaterials[strKind], matCard]:
		_set_fades(matEach)


static func _set_fades(matTree: ShaderMaterial) -> void:
	matTree.set_shader_parameter("model_fade_start", fltFadeStart)
	matTree.set_shader_parameter("model_fade_end", fltFadeEnd)


## The two MultiMeshInstance3D of one kind in one cell (the card one only if cards are drawn).
static func add(nodChunk: Node3D, strKind: String, pckBuffer: PackedFloat32Array, intCount: int) -> void:
	# Tight bounds round the trees themselves: Godot measures visibility ranges from the middle
	# of the bounds, so the whole-cell box the other kinds use would put it 500 m up.
	var aabb: AABB = AABB(Vector3(pckBuffer[3], pckBuffer[7], pckBuffer[11]), Vector3.ZERO)
	for i: int in intCount:
		var intAt: int = i * CityInstances.INT_FLOATS
		aabb = aabb.expand(Vector3(pckBuffer[intAt + 3], pckBuffer[intAt + 7], pckBuffer[intAt + 11]))
	aabb = aabb.grow(8.0) # The biggest tree, scaled up.
	var fltReach: float = aabb.size.length() * 0.5
	var vc2Range: Vector2 = CityInstanceKinds.RANGES[strKind]
	var nodModel: MultiMeshInstance3D = _node(strKind.capitalize(), CityInstanceKinds.mesh_for(strKind), pckBuffer, intCount, aabb)
	nodModel.material_override = dicModelMaterials[strKind]
	nodModel.visibility_range_end = minf(vc2Range.x, fltFadeEnd + fltReach)
	if nodModel.visibility_range_end >= vc2Range.x:
		nodModel.visibility_range_end_margin = vc2Range.y
		nodModel.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	nodChunk.add_child(nodModel)
	if resSettings.intTreeDraw == Draw.MODELS_ONLY:
		return
	var nodCard: MultiMeshInstance3D = _node(strKind.capitalize() + " Card", dicCardMeshes[strKind], pckBuffer, intCount, aabb)
	nodCard.material_override = dicCardMaterials[strKind]
	nodCard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodCard.visibility_range_begin = maxf(0.0, fltFadeStart - fltReach)
	nodCard.visibility_range_end = vc2Range.x
	nodCard.visibility_range_end_margin = vc2Range.y
	nodCard.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	nodChunk.add_child(nodCard)


static func _node(strName: String, mshKind: Mesh, pckBuffer: PackedFloat32Array, intCount: int, aabb: AABB) -> MultiMeshInstance3D:
	var mmsKind: MultiMesh = MultiMesh.new()
	# Format and colours first: they cannot be changed once the count is set.
	mmsKind.transform_format = MultiMesh.TRANSFORM_3D
	mmsKind.use_colors = true
	mmsKind.mesh = mshKind
	mmsKind.instance_count = intCount
	mmsKind.buffer = pckBuffer
	var nodKind: MultiMeshInstance3D = MultiMeshInstance3D.new()
	nodKind.name = strName
	nodKind.multimesh = mmsKind
	nodKind.custom_aabb = aabb
	return nodKind


## A unit quad by UV; city_tree_card.gdshader places its corners.
static func _quad() -> Array:
	var pckVerts: PackedVector3Array = PackedVector3Array()
	var pckUv: PackedVector2Array = PackedVector2Array()
	var pckColors: PackedColorArray = PackedColorArray()
	for vc2Uv: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		pckVerts.append(Vector3.ZERO)
		pckUv.append(vc2Uv)
		pckColors.append(Color.WHITE)
	var arrArrays: Array = []
	arrArrays.resize(Mesh.ARRAY_MAX)
	arrArrays[Mesh.ARRAY_VERTEX] = pckVerts
	arrArrays[Mesh.ARRAY_TEX_UV] = pckUv
	arrArrays[Mesh.ARRAY_COLOR] = pckColors
	return arrArrays


## Swaps the shared card mesh's triangles in place, so every cell's MultiMesh follows.
static func _set_card_mesh(strKind: String, arrArrays: Array) -> void:
	var mshCard: ArrayMesh = dicCardMeshes[strKind]
	mshCard.clear_surfaces()
	mshCard.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrArrays)


## A copy of the kind's mesh with a plain vertex-colour material, which is what the bake draws.
static func _bake_source(strKind: String) -> ArrayMesh:
	var matBake: StandardMaterial3D = StandardMaterial3D.new()
	matBake.vertex_color_use_as_albedo = true
	matBake.roughness = 1.0
	matBake.metallic_specular = 0.0
	var mshOut: ArrayMesh = ArrayMesh.new()
	mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, CityInstanceKinds.mesh_for(strKind).surface_get_arrays(0))
	mshOut.surface_set_material(0, matBake)
	return mshOut


static func _bake_all(nodHost: Node) -> void:
	for strKind: String in STR_KINDS:
		if resSettings.intImpostorLayout == ImpostorLayout.OFF:
			await _bake_card(strKind, nodHost)
		else:
			await _bake_impostor(strKind, nodHost)


static func _bake_impostor(strKind: String, nodHost: Node) -> void:
	var objBaker: TreeImpostorBaker = TreeImpostorBaker.new()
	objBaker.views = resSettings.intImpostorViews
	objBaker.tile_size = resSettings.intImpostorTileSize
	objBaker.slices = resSettings.intImpostorSlices
	objBaker.triangles = resSettings.intImpostorTriangles
	objBaker.collapse_empty = resSettings.bolImpostorCollapseEmpty
	objBaker.blend_padding = resSettings.bolImpostorBlend
	objBaker.bake_normals = resSettings.bolImpostorNormalMap
	var resImpostor: TreeImpostor = await objBaker.bake(_bake_source(strKind), nodHost)
	if resImpostor == null:
		print("[CityTrees] %s: impostor bake failed, using a drawn card" % strKind)
		return
	var intLayout: int = resSettings.intImpostorLayout - 1
	var matCard: ShaderMaterial = dicCardMaterials[strKind]
	matCard.shader = SHD_IMPOSTOR
	resImpostor.apply(matCard, intLayout, resSettings.bolImpostorBlend)
	_set_fades(matCard)
	_set_card_mesh(strKind, resImpostor.make_mesh(intLayout).surface_get_arrays(0))
	dicCardMeshes[strKind].custom_aabb = AABB(resImpostor.center - Vector3.ONE * resImpostor.radius,
		Vector3.ONE * resImpostor.radius * 2.0)
	dicBaked[strKind] = true
	print("[CityTrees] %s: impostor %s, %d views, atlas %d px, %d triangles, baked in %.1f s" % [strKind,
		resImpostor.layouts[intLayout].name, resImpostor.frame_count(), resImpostor.views * resImpostor.tile_size,
		resImpostor.triangle_count(intLayout), resImpostor.bake_seconds])


## One side view of the model for the flat card (impostor_layout OFF).
static func _bake_card(strKind: String, nodHost: Node) -> void:
	var mshSource: ArrayMesh = _bake_source(strKind)
	var aabb: AABB = mshSource.get_aabb()
	var fltTop: float = aabb.end.y
	var fltWidth: float = maxf(aabb.size.x, aabb.size.z)
	var nodView: SubViewport = SubViewport.new()
	nodView.size = Vector2i(clampi(roundi(INT_CARD_HEIGHT * fltWidth / fltTop), 16, 512), INT_CARD_HEIGHT)
	nodView.own_world_3d = true
	nodView.transparent_bg = true
	nodView.msaa_3d = nodHost.get_viewport().msaa_3d # The game's level: Godot precompiles pipelines for one only.
	nodView.render_target_update_mode = SubViewport.UPDATE_ONCE
	var resEnv: Environment = Environment.new()
	resEnv.background_mode = Environment.BG_COLOR
	resEnv.background_color = Color(0.0, 0.0, 0.0, 0.0)
	resEnv.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	resEnv.ambient_light_color = Color.WHITE
	resEnv.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var nodEnv: WorldEnvironment = WorldEnvironment.new()
	nodEnv.environment = resEnv
	nodView.add_child(nodEnv)
	var nodModel: MeshInstance3D = MeshInstance3D.new()
	nodModel.mesh = mshSource
	nodView.add_child(nodModel)
	var nodCam: Camera3D = Camera3D.new()
	nodCam.projection = Camera3D.PROJECTION_ORTHOGONAL
	nodCam.size = fltTop
	nodCam.position = Vector3(0.0, fltTop * 0.5, 20.0)
	nodView.add_child(nodCam)
	nodCam.current = true
	nodHost.add_child(nodView)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var imgCard: Image = nodView.get_texture().get_image()
	nodView.queue_free()
	if imgCard == null or imgCard.is_empty():
		print("[CityTrees] %s: card bake failed, using a drawn card" % strKind)
		return
	imgCard.convert(Image.FORMAT_RGBA8)
	imgCard.generate_mipmaps()
	var matCard: ShaderMaterial = dicCardMaterials[strKind]
	matCard.set_shader_parameter("card_texture", ImageTexture.create_from_image(imgCard))
	matCard.set_shader_parameter("use_card_texture", true)
	matCard.set_shader_parameter("width", fltTop * float(imgCard.get_width()) / float(imgCard.get_height()))
	dicBaked[strKind] = true
