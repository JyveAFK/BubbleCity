class_name CityWarmup
extends Node3D
## Gets the web and phone renderer (Compatibility) ready behind the loading cover. It makes a shader's
## program the first time a material is drawn, and another for each mix of lights that touches it
## (none, lamps, headlights, both): each one is a hitch, a bad one in a browser. So every material
## the world has is drawn once here with each mix, one a frame, on something tiny in front of the camera.
## Desktop's renderer sorts this out by itself (is_needed()).
##
## The camera only draws this node's own render layer while it runs, so the rest of the city does not get its
## programs made all in one frame. New materials need nothing here as long as they are in the world's
## nodes, shown or hidden, when it starts, or in _want_shared().

## The render layer it draws on, and nothing else uses (the last of the 20).
const INT_LAYER: int = 1 << 19
## A mix of lights is this far from the next, metres, and its lights reach this far.
const FLT_APART: float = 3.0
const FLT_REACH: float = 1.0
## In front of the camera, metres.
const FLT_AHEAD: float = 8.0
## Frames each thing stays: particles are only drawn once they have been moved.
const INT_SHOWN: int = 3

## A mix of lights, as a sum of these.
const INT_LAMP: int = 1
const INT_HEADLIGHT: int = 2
const INT_MIXES: int = 4

var nodCamera: Camera3D
var nodWorld: Node
var nodSun: DirectionalLight3D
var intMask: int = 0
var intSunLayers: int = 0
## What to call first, one a frame: things that would otherwise only be made once they are needed.
var arrFirst: Array[Callable] = []
var bolRunning: bool = false
var bolDone: bool = false
## What to draw, not in the scene yet, and what is being drawn: [node, frames left].
var arrTodo: Array[GeometryInstance3D] = []
var arrShown: Array[Array] = []
var intAll: int = 0
var dicSeen: Dictionary[String, bool] = {}
var mshBox: BoxMesh = BoxMesh.new()


static func is_needed() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


## Add it to the camera, then call start() once the world and its trees are there.
func setup(nodWorldIn: Node, nodCameraIn: Camera3D, nodSunIn: DirectionalLight3D) -> void:
	nodSun = nodSunIn
	nodWorld = nodWorldIn
	nodCamera = nodCameraIn
	name = "Warmup"
	# The world stands still while the land is surveyed; this does not.
	process_mode = Node.PROCESS_MODE_ALWAYS
	mshBox.size = Vector3.ONE * 0.1


func start() -> void:
	bolRunning = true
	intMask = nodCamera.cull_mask
	nodCamera.cull_mask = INT_LAYER
	# A camera only lights with what it sees, and the Sun is in every mix.
	if nodSun != null:
		intSunLayers = nodSun.layers
		nodSun.layers |= INT_LAYER
	_make_lights()


## 0 to 1.
func progress() -> float:
	if bolDone:
		return 1.0
	return 0.0 if intAll == 0 else float(intAll - arrTodo.size()) / float(intAll)


func progress_text() -> String:
	if bolDone:
		return "done"
	return "waiting" if intAll == 0 else "%d of %d" % [intAll - arrTodo.size(), intAll]


## Lets the camera see the city again. Also when it is cut short.
func finish() -> void:
	if bolRunning:
		nodCamera.cull_mask = intMask
		if nodSun != null:
			nodSun.layers = intSunLayers
	bolRunning = false
	bolDone = true
	for nodLeft: GeometryInstance3D in arrTodo:
		nodLeft.free()
	arrTodo.clear()


func _exit_tree() -> void:
	finish()


func _process(_fltDelta: float) -> void:
	if not bolRunning:
		return
	if not arrFirst.is_empty():
		(arrFirst.pop_front() as Callable).call()
		return
	if intAll == 0:
		_gather()
		intAll = arrTodo.size()
	for intI: int in range(arrShown.size() - 1, -1, -1):
		arrShown[intI][1] -= 1
		if arrShown[intI][1] <= 0:
			(arrShown[intI][0] as Node).queue_free()
			arrShown.remove_at(intI)
	if arrTodo.is_empty():
		if arrShown.is_empty():
			finish()
		return
	var nodNext: GeometryInstance3D = arrTodo.pop_front()
	add_child(nodNext)
	arrShown.append([nodNext, INT_SHOWN])


# ---------------------------------------------------------------- what to draw

## Where a mix of lights is, in front of the camera.
static func _spot(intMix: int) -> Vector3:
	return Vector3((float(intMix) - float(INT_MIXES - 1) * 0.5) * FLT_APART, 0.0, -FLT_AHEAD)


func _make_lights() -> void:
	for intMix: int in range(INT_MIXES):
		if intMix & INT_LAMP:
			var nodLamp: OmniLight3D = OmniLight3D.new()
			nodLamp.omni_range = FLT_REACH
			_add_light(nodLamp, _spot(intMix))
		if intMix & INT_HEADLIGHT:
			var nodBeam: SpotLight3D = SpotLight3D.new()
			nodBeam.spot_range = FLT_REACH
			_add_light(nodBeam, _spot(intMix) + Vector3(0.0, 0.0, FLT_REACH * 0.5))


func _add_light(nodLight: Light3D, vc3At: Vector3) -> void:
	nodLight.shadow_enabled = false
	nodLight.layers = INT_LAYER
	nodLight.light_cull_mask = INT_LAYER
	nodLight.position = vc3At
	add_child(nodLight)


func _gather() -> void:
	_want_shared()
	for nodEach: Node in nodWorld.find_children("*", "GeometryInstance3D", true, false):
		if nodEach is MeshInstance3D:
			_want_mesh(nodEach as GeometryInstance3D, (nodEach as MeshInstance3D).mesh, false)
		elif nodEach is MultiMeshInstance3D and (nodEach as MultiMeshInstance3D).multimesh != null:
			_want_mesh(nodEach as GeometryInstance3D, (nodEach as MultiMeshInstance3D).multimesh.mesh, true)
		elif nodEach is GPUParticles3D:
			_want_particles(nodEach as GPUParticles3D)
	# The signs of the pizza place and the garages, which are only put up once you come near.
	for bolBothSides: bool in [true, false]:
		for intMix: int in range(INT_MIXES):
			var nodText: Label3D = Label3D.new()
			nodText.text = "A"
			nodText.font_size = 16
			nodText.double_sided = bolBothSides
			_add(nodText, intMix)


## The materials the districts share, which may not have come in yet.
func _want_shared() -> void:
	CityChunk.make_materials()
	for matOne: Material in CityChunk.arrMatBuildings + [CityChunk.matBlockout, CityChunk.matRoad, CityChunk.matRoadOwn]:
		if matOne != null:
			_want(matOne, false)
	for matMany: Material in [CityChunk.matBlockout, CityChunk.arrMatBuildings[CityChunk.Mat.METAL]]:
		_want(matMany, true)
	for strKind: String in CityTrees.STR_KINDS:
		_want(CityTrees.dicModelMaterials[strKind], true)
		_want(CityTrees.dicCardMaterials[strKind], true)


func _want_mesh(nodFrom: GeometryInstance3D, mshFrom: Mesh, bolMany: bool) -> void:
	if nodFrom.material_override != null:
		_want(nodFrom.material_override, bolMany)
		return
	if mshFrom == null:
		return
	for intI: int in range(mshFrom.get_surface_count()):
		var matUsed: Material = mshFrom.surface_get_material(intI)
		if nodFrom is MeshInstance3D:
			matUsed = (nodFrom as MeshInstance3D).get_active_material(intI)
		if matUsed != null:
			_want(matUsed, bolMany)


## bolMany: as drawn by a MultiMesh, which needs programs of its own.
func _want(matIn: Material, bolMany: bool) -> void:
	if not _is_new("%s %s" % [_key(matIn), bolMany]):
		return
	for intMix: int in range(INT_MIXES):
		var nodOut: GeometryInstance3D
		if bolMany:
			var mmsOne: MultiMesh = MultiMesh.new()
			mmsOne.transform_format = MultiMesh.TRANSFORM_3D
			mmsOne.use_colors = true
			mmsOne.use_custom_data = true
			mmsOne.mesh = mshBox
			mmsOne.instance_count = 1
			mmsOne.set_instance_transform(0, Transform3D.IDENTITY)
			mmsOne.set_instance_color(0, Color.WHITE)
			nodOut = MultiMeshInstance3D.new()
			(nodOut as MultiMeshInstance3D).multimesh = mmsOne
		else:
			nodOut = MeshInstance3D.new()
			(nodOut as MeshInstance3D).mesh = mshBox
		nodOut.material_override = matIn
		_add(nodOut, intMix)


func _want_particles(nodFrom: GPUParticles3D) -> void:
	var matLook: Material = nodFrom.draw_pass_1.surface_get_material(0) if nodFrom.draw_pass_1 != null else null
	if matLook == null or not _is_new("particles " + _key(matLook)):
		return
	for intMix: int in range(INT_MIXES):
		var nodOut: GPUParticles3D = GPUParticles3D.new()
		nodOut.amount = 1
		nodOut.process_material = nodFrom.process_material
		nodOut.draw_pass_1 = nodFrom.draw_pass_1
		nodOut.visibility_aabb = AABB(Vector3.ONE * -0.2, Vector3.ONE * 0.4)
		_add(nodOut, intMix)


func _add(nodOut: GeometryInstance3D, intMix: int) -> void:
	nodOut.layers = INT_LAYER
	nodOut.position = _spot(intMix)
	arrTodo.append(nodOut)


func _is_new(strKey: String) -> bool:
	if dicSeen.has(strKey):
		return false
	dicSeen[strKey] = true
	return true


## The same for materials that share a shader. A BaseMaterial3D's shader is made from its switches and
## choices, and from which textures it has; its colours and numbers do not matter.
static func _key(matIn: Material) -> String:
	if matIn is ShaderMaterial:
		var shdUsed: Shader = (matIn as ShaderMaterial).shader
		return str(shdUsed.get_rid().get_id()) if shdUsed != null else ""
	var pckKey: PackedStringArray = PackedStringArray([matIn.get_class()])
	for dicProperty: Dictionary in matIn.get_property_list():
		if not int(dicProperty["usage"]) & PROPERTY_USAGE_STORAGE:
			continue
		var varValue: Variant = matIn.get(dicProperty["name"])
		if varValue is bool or varValue is int:
			pckKey.append(str(varValue))
		elif int(dicProperty["type"]) == TYPE_OBJECT:
			pckKey.append(str(varValue != null))
	return " ".join(pckKey)
