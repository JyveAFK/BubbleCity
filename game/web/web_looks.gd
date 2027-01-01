class_name WebLooks
extends Node3D
## Keeps the number of shaders down in a browser and on phones, where Godot's renderer (Compatibility) prepares each one the
## first time it is drawn, which can take seconds and freezes the page. On desktop none of this is used (is_on()).
##
## Three things: materials that differ in their shader only are given one that does the work of several (simplify(), the
## *_web.gdshader files beside this); a black lamp and a black spotlight reach everything, so that there is one mix of
## lights and not four (_make_lights()); and the shaders Godot prepares but never draws with are left empty
## (skip_unused()). CityWarmup then gets what is left ready behind the loading cover.
##
## One of these is in the world. It looks at each thing that comes into the scene, so new smoke and spray is taken care of by
## itself. Materials kept outside the scene, or that count before they are in it, are passed to simplify() where
## they are made.

const SHD_SURFACE: Shader = preload("res://game/web/surface_web.gdshader")
const SHD_BUILDING: Shader = preload("res://game/web/building_web.gdshader")
const SHD_TREE: Shader = preload("res://game/web/tree_web.gdshader")
const SHD_EFFECTS: Shader = preload("res://game/web/effects_web.gdshader")

## What a shader is replaced by: [the one that does several, the parameter that says which, its value].
static var dicSwaps: Dictionary[String, Array] = {
	"res://game/world/blockout.gdshader": [SHD_SURFACE, "look", 0],
	"res://game/world/far_ground.gdshader": [SHD_SURFACE, "look", 1],
	"res://game/news/flood.gdshader": [SHD_SURFACE, "look", 2],
	"res://game/world/building_stone.gdshader": [SHD_BUILDING, "made_of", 0],
	"res://game/world/building_metal.gdshader": [SHD_BUILDING, "made_of", 1],
	"res://game/world/building_struts.gdshader": [SHD_BUILDING, "made_of", 2],
	"res://game/world/trees/city_tree_model.gdshader": [SHD_TREE, "is_impostor", false],
	"res://game/world/trees/city_tree_impostor.gdshader": [SHD_TREE, "is_impostor", true],
	"res://game/player/wake.gdshader": [SHD_EFFECTS, "look", 1],
	"res://game/world/street/steam.gdshader": [SHD_EFFECTS, "look", 2],
	"res://game/decals/mark.gdshader": [SHD_EFFECTS, "look", 4],
	"res://game/decals/poster.gdshader": [SHD_EFFECTS, "look", 5],
}
## effects_web.gdshader's look for a particle that faces the camera, and for one plain colour.
const INT_PARTICLE: int = 0
const INT_PLAIN: int = 3
## The black lights reach this far, metres, and are this strong: Godot keeps the strongest few for each thing it draws, and these
## must always be among them.
const FLT_REACH: float = 50000.0
const FLT_STRONG: float = 100.0
## The Godot whose unused shaders skip_unused() knows. In another one they are all prepared, which is only slower.
const VC2I_GODOT: Vector2i = Vector2i(4, 8)

## What the Sun or moon and the sky make of a white thing, for effects that are lit on desktop, and the materials that use it.
static var vc3Lit: Vector3 = Vector3.ONE * 0.3
static var arrLit: Array[WeakRef] = []
static var bolSkipping: bool = false


static func is_on() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


func _enter_tree() -> void:
	name = "WebLooks"
	get_tree().node_added.connect(_on_node_added)
	_make_lights()


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_on_node_added)


## At the end of the frame: a thing in the middle of coming in may not have its material yet.
func _on_node_added(nodNew: Node) -> void:
	if nodNew is GeometryInstance3D:
		simplify_node.call_deferred(nodNew)


## They light nothing, being black, but the renderer counts them. They never move, as each move would make it
## look again at what they reach; the floating origin keeps the city within their reach.
func _make_lights() -> void:
	var nodLamp: OmniLight3D = OmniLight3D.new()
	nodLamp.omni_range = FLT_REACH
	var nodSpot: SpotLight3D = SpotLight3D.new()
	nodSpot.spot_range = FLT_REACH
	nodSpot.spot_angle = 60.0
	# From high above, straight down.
	nodSpot.position = Vector3(0.0, FLT_REACH * 0.5, 0.0)
	nodSpot.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	for nodLight: Light3D in [nodLamp, nodSpot]:
		nodLight.light_color = Color.BLACK
		nodLight.light_energy = FLT_STRONG
		nodLight.light_specular = 0.0
		nodLight.shadow_enabled = false
		# Every render layer, the warm-up's and the drains' too.
		nodLight.layers = 0xFFFFF
		nodLight.light_cull_mask = 0xFFFFFFFF
		add_child(nodLight)


# ---------------------------------------------------------------- fewer shaders

## All the materials of one thing in the scene.
static func simplify_node(varNode: Variant) -> void:
	if not is_instance_valid(varNode):
		return # Gone again already.
	var nodFrom: GeometryInstance3D = varNode as GeometryInstance3D
	simplify(nodFrom.material_override)
	if nodFrom is GPUParticles3D:
		var mshOne: PrimitiveMesh = (nodFrom as GPUParticles3D).draw_pass_1 as PrimitiveMesh
		if mshOne != null:
			var matNew: Material = particle(mshOne.material)
			if matNew != mshOne.material:
				mshOne.material = matNew


## Gives a material the shader that does several, if there is one. It stays the same material, with all its values.
static func simplify(matIn: Material) -> void:
	var matShader: ShaderMaterial = matIn as ShaderMaterial
	if matShader == null or matShader.shader == null or not is_on() or not dicSwaps.has(matShader.shader.resource_path):
		return
	var arrSwap: Array = dicSwaps[matShader.shader.resource_path]
	matShader.shader = arrSwap[0]
	matShader.set_shader_parameter(arrSwap[1], arrSwap[2])
	if matShader.shader == SHD_EFFECTS:
		_keep_lit(matShader)


## What to draw a particle with instead of an ordinary see-through material that faces the camera; anything else is given back
## as it is.
static func particle(matIn: Material) -> Material:
	var matFrom: StandardMaterial3D = matIn as StandardMaterial3D
	if matFrom == null or not is_on() or matFrom.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA or matFrom.blend_mode != BaseMaterial3D.BLEND_MODE_MIX \
			or matFrom.billboard_mode != BaseMaterial3D.BILLBOARD_PARTICLES or not matFrom.vertex_color_use_as_albedo or matFrom.emission_enabled:
		return matIn
	var matOut: ShaderMaterial = _effect(INT_PARTICLE, matFrom)
	matOut.set_shader_parameter("picture", matFrom.albedo_texture)
	matOut.set_shader_parameter("keep_scale", matFrom.billboard_keep_scale)
	return matOut


## The same for a see-through material of one colour.
static func plain(matFrom: StandardMaterial3D) -> Material:
	if is_on():
		return _effect(INT_PLAIN, matFrom)
	return matFrom


static func _effect(intLook: int, matFrom: StandardMaterial3D) -> ShaderMaterial:
	var matOut: ShaderMaterial = ShaderMaterial.new()
	matOut.shader = SHD_EFFECTS
	matOut.set_shader_parameter("look", intLook)
	matOut.set_shader_parameter("tint", matFrom.albedo_color)
	if matFrom.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
		_keep_lit(matOut)
	return matOut


## Makes an ordinary solid material (one colour, or the mesh's own colours; with or without a glow) need the same shader as
## all the others. It looks the same.
static func solid(matIn: StandardMaterial3D) -> StandardMaterial3D:
	if is_on():
		if not matIn.emission_enabled:
			matIn.emission_enabled = true
			matIn.emission = Color.BLACK
		# A mesh without colours counts as white.
		matIn.vertex_color_use_as_albedo = true
		matIn.vertex_color_is_srgb = true
		matIn.cull_mode = BaseMaterial3D.CULL_DISABLED
	return matIn


static func _keep_lit(matIn: ShaderMaterial) -> void:
	matIn.set_shader_parameter("lit", vc3Lit)
	arrLit = arrLit.filter(func(objRef: WeakRef) -> bool: return objRef.get_ref() != null)
	arrLit.append(weakref(matIn))


## dicTime: a look of CityNight.
static func set_light(dicTime: Dictionary) -> void:
	var colSky: Color = (dicTime["ambient"] as Color).srgb_to_linear() * float(dicTime["ambient_energy"])
	# As on a thing that faces up.
	var fltSun: float = float(dicTime["light_energy"]) * maxf(-sin(deg_to_rad((dicTime["light"] as Vector3).x)), 0.0)
	var colAll: Color = colSky + (dicTime["light_colour"] as Color).srgb_to_linear() * fltSun
	# Less than all of it: matched by eye to what lights make of the jetski's foam.
	colAll = (colAll * 0.6).clamp().linear_to_srgb()
	var vc3Now: Vector3 = Vector3(colAll.r, colAll.g, colAll.b)
	if vc3Now.is_equal_approx(vc3Lit):
		return
	vc3Lit = vc3Now
	for objRef: WeakRef in arrLit:
		var matOne: ShaderMaterial = objRef.get_ref() as ShaderMaterial
		if matOne != null:
			matOne.set_shader_parameter("lit", vc3Lit)


# ---------------------------------------------------------------- the shaders Godot never draws with

## Godot 4.8 prepares four shaders for each new one, with every kind of light and none of the city's settings, and then never
## draws with them (its own fix is planned for 4.9: godotengine/godot#124566). They are the slowest of
## all, so in a browser the page hands the browser an empty one in their place. They are known by what is not in
## them: DISABLE_LIGHTMAP, which is in everything drawn here, as nothing has a lightmap. So never use lightmaps on
## the web with this on.
static func skip_unused() -> void:
	if bolSkipping or not OS.has_feature("web") or not is_on():
		return
	var dicGodot: Dictionary = Engine.get_version_info()
	if Vector2i(dicGodot["major"], dicGodot["minor"]) != VC2I_GODOT:
		print("[WebLooks] Not made for this Godot: its unused shaders are prepared too")
		return
	bolSkipping = true
	JavaScriptBridge.eval("""(function () {
		var kind = WebGL2RenderingContext.prototype;
		var give = kind.shaderSource;
		window.bubbleSkipped = 0;
		kind.shaderSource = function (shader, source) {
			if (source.indexOf('#define BASE_PASS\\n') >= 0 && source.indexOf('#define USE_RADIANCE_MAP\\n') >= 0 && source.indexOf('#define DISABLE_LIGHTMAP\\n') < 0) {
				window.bubbleSkipped++;
				source = '#version 300 es\\nprecision highp float;\\nvoid main() {}\\n';
			}
			return give.call(this, shader, source);
		};
	})();""", true)


## How many it has skipped so far, for the timings.
static func skipped() -> int:
	if not bolSkipping:
		return 0
	@warning_ignore("integer_division")
	return int(JavaScriptBridge.eval("window.bubbleSkipped", true)) / 2 # Each has two halves.
