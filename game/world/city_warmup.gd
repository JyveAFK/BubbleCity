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
const STR_MIXES: Array[String] = ["no lamps", "a lamp", "a headlight", "a lamp and a headlight"]
## How many of the slowest materials are printed.
const INT_SLOWEST: int = 8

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
## For LoadTimings: when it started, when the frame being drawn began to be drawn (Time.get_ticks_usec), all
## drawing so far, and what each thing's first frame took: [milliseconds to draw it, what it is, milliseconds
## until the next frame].
var intStartedUs: int = 0
var intDrawUs: int = 0
var fltDrawnMs: float = 0.0
var arrTook: Array[Array] = []
## What is drawn for the first time in this frame, or empty.
var strDrawing: String = ""
## True until the last of arrTook has its time until the next frame.
var bolTiming: bool = false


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
	intStartedUs = Time.get_ticks_usec()
	RenderingServer.frame_pre_draw.connect(_before_draw)
	RenderingServer.frame_post_draw.connect(_after_draw)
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
	return "waiting" if intAll == 0 else "%d%% (%d of %d)" % [floori(progress() * 100.0), intAll - arrTodo.size(), intAll]


## Lets the camera see the city again. Also when it is cut short.
func finish() -> void:
	if bolRunning:
		RenderingServer.frame_pre_draw.disconnect(_before_draw)
		RenderingServer.frame_post_draw.disconnect(_after_draw)
		_note_times()
		nodCamera.cull_mask = intMask
		if nodSun != null:
			nodSun.layers = intSunLayers
	bolRunning = false
	bolDone = true
	for nodLeft: GeometryInstance3D in arrTodo:
		nodLeft.free()
	arrTodo.clear()


func _before_draw() -> void:
	var intNow: int = Time.get_ticks_usec()
	if bolTiming:
		arrTook.back()[2] = float(intNow - intDrawUs) / 1000.0
		bolTiming = false
	intDrawUs = intNow


func _after_draw() -> void:
	var fltMs: float = float(Time.get_ticks_usec() - intDrawUs) / 1000.0
	fltDrawnMs += fltMs
	if strDrawing != "":
		arrTook.append([fltMs, strDrawing, 0.0])
		bolTiming = true
	strDrawing = ""


## The drawing is where the shaders are prepared. The rest is waiting for the browser to show each frame, and
## the loading steps that run meanwhile.
func _note_times() -> void:
	LoadTimings.note("Materials ready (%d of %d): took %.2f s, of which drawing %.2f s" % [intAll - arrTodo.size(), intAll,
		LoadTimings.seconds_since(intStartedUs), fltDrawnMs / 1000.0])
	arrTook.sort_custom(func(arrA: Array, arrB: Array) -> bool: return float(arrA[0]) > float(arrB[0]))
	for arrOne: Array in arrTook.slice(0, INT_SLOWEST):
		LoadTimings.note("  slow material: %s: %.0f ms to draw, %.0f ms until the next frame" % [arrOne[1], float(arrOne[0]), float(arrOne[2])])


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
	strDrawing = String(nodNext.get_meta("what"))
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
			_add(nodText, intMix, "sign text")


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
	# Your own models on the street keep their own materials.
	for strKind: String in CityInstanceKinds.OWN_IDS:
		var mshKind: ArrayMesh = CityInstanceKinds.mesh_for(strKind)
		if CityInstanceKinds.dicOwn.has(strKind):
			for intI: int in range(mshKind.get_surface_count()):
				if mshKind.surface_get_material(intI) != null:
					_want(mshKind.surface_get_material(intI), true, strKind)


func _want_mesh(nodFrom: GeometryInstance3D, mshFrom: Mesh, bolMany: bool) -> void:
	if nodFrom.material_override != null:
		_want(nodFrom.material_override, bolMany, _user(nodFrom))
		return
	if mshFrom == null:
		return
	for intI: int in range(mshFrom.get_surface_count()):
		var matUsed: Material = mshFrom.surface_get_material(intI)
		if nodFrom is MeshInstance3D:
			matUsed = (nodFrom as MeshInstance3D).get_active_material(intI)
		if matUsed != null:
			_want(matUsed, bolMany, _user(nodFrom))


## A node made in script often has no name of its own; its parent's then says more.
static func _user(nodFrom: Node) -> String:
	var strOwn: String = nodFrom.name
	return strOwn if not strOwn.begins_with("@") or nodFrom.get_parent() == null else String(nodFrom.get_parent().name)


## bolMany: as drawn by a MultiMesh, which needs programs of its own.
## strUser: whose it is, for the timings.
func _want(matIn: Material, bolMany: bool, strUser: String = "the districts") -> void:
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
		_add(nodOut, intMix, _label(matIn, strUser) + (", many at once" if bolMany else ""))


func _want_particles(nodFrom: GPUParticles3D) -> void:
	var matLook: Material = nodFrom.draw_pass_1.surface_get_material(0) if nodFrom.draw_pass_1 != null else null
	if matLook == null or nodFrom.process_material == null:
		return
	# How they move is a program of its own, which no lamp touches: one mix will do for a new one of those.
	var bolNewLook: bool = _is_new("particles " + _key(matLook))
	var bolNewFlow: bool = _is_new("flow " + _key(nodFrom.process_material))
	for intMix: int in range(INT_MIXES if bolNewLook else 1 if bolNewFlow else 0):
		var nodOut: GPUParticles3D = GPUParticles3D.new()
		nodOut.amount = 1
		nodOut.process_material = nodFrom.process_material
		nodOut.draw_pass_1 = nodFrom.draw_pass_1
		nodOut.visibility_aabb = AABB(Vector3.ONE * -0.2, Vector3.ONE * 0.4)
		_add(nodOut, intMix, _label(matLook, _user(nodFrom)) + ", particles")


## What a material is called in the timings: its shader's or its own file, or else its kind and who uses it.
static func _label(matIn: Material, strUser: String) -> String:
	var strPath: String = matIn.resource_path
	if matIn is ShaderMaterial and (matIn as ShaderMaterial).shader != null:
		strPath = (matIn as ShaderMaterial).shader.resource_path
	return strPath.get_file() if strPath != "" else "%s on %s" % [matIn.get_class(), strUser]


## strWhat: for the timings.
func _add(nodOut: GeometryInstance3D, intMix: int, strWhat: String) -> void:
	nodOut.set_meta("what", "%s, with %s" % [strWhat, STR_MIXES[intMix]])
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
