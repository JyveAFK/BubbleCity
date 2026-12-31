class_name FarLook
extends RefCounted
## What large flying craft are drawn with so they can be seen from kilometres away, far past where the city's fog hides everything: the cars'
## material (TrafficDraw.make_car_material: paints, lamp bits and turning blades work the same) with a thin haze of its own instead of the
## fog, and lamps that stay a few pixels wide however far away they are.
##
## Use: make the craft's mesh with FarLook.material(matCar) instead of matCar, add its lamps with add_lamp(), and draw it up to reach().
## World calls follow() with every change of the light, the rain and the fog.
##
## In a browser and on phones it is the cars' own material, as one more shader would take seconds to load: there craft fade into the fog
## as everything does, and these lamps don't show.

## Parts for the lamps, on from TrafficModels.Part: one that is always lit, and one that is with lamp bit 1 of the custom data.
const FLT_STEADY: float = 17.0
const FLT_FLASHING: float = 18.0
## Large craft are drawn this far, metres, or as far as the world is.
const FLT_REACH: float = 9500.0
## Where the haze begins, and how much further on about two thirds of a craft is haze, metres, on a dry night.
const FLT_BEGIN: float = 700.0
const FLT_SCALE: float = 4800.0

## Made from the cars' shader, with your texture sheet or without (SheetVehicles).
static var dicFar: Dictionary[Shader, Shader] = {}
## The one made last, and what it was made from.
static var matFar: ShaderMaterial = null
static var matFrom: ShaderMaterial = null
static var colHaze: Color = Color(0.22, 0.07, 0.2)
static var fltThick: float = 1.0


## How far off a large craft can be seen, metres.
static func reach() -> float:
	return minf(FLT_REACH, GameSettings.view_distance() * 0.97)


static func material(matCar: ShaderMaterial) -> ShaderMaterial:
	if WebLooks.is_on():
		return matCar
	if not dicFar.has(matCar.shader):
		var shdFar: Shader = Shader.new()
		shdFar.code = matCar.shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define FAR_LOOK")
		dicFar[matCar.shader] = shdFar
	if matFrom != matCar: # Another world's.
		matFrom = matCar
		matFar = matCar.duplicate() as ShaderMaterial
		matFar.shader = dicFar[matCar.shader]
		SheetVehicles.dress(matFar, true)
		_apply()
	return matFar


## The colour the fog has now, and how thick the air is (1: a dry night, more in the rain).
static func follow(colFog: Color, fltHaze: float) -> void:
	if colFog.is_equal_approx(colHaze) and is_equal_approx(fltHaze, fltThick):
		return
	colHaze = colFog
	fltThick = fltHaze
	if matFar != null:
		_apply()


static func _apply() -> void:
	var colLight: Color = colHaze.srgb_to_linear()
	matFar.set_shader_parameter("far_colour", Vector3(colLight.r, colLight.g, colLight.b))
	matFar.set_shader_parameter("far_begin", FLT_BEGIN / maxf(fltThick, 0.5))
	matFar.set_shader_parameter("far_scale", FLT_SCALE / maxf(fltThick, 0.5))
	matFar.set_shader_parameter("far_reach", reach())


## Adds a round lamp that always faces you to a mesh being made, this wide in metres from its middle. A flashing one shines while the
## craft's lamp bit 1 is set (AirDraw flashes it). Call it after generate_normals(), or on a tool of its own.
static func add_lamp(objTool: SurfaceTool, vc3At: Vector3, fltRadius: float, colLamp: Color, bolFlashing: bool = false) -> void:
	objTool.set_color(colLamp)
	objTool.set_normal(Vector3.UP)
	objTool.set_uv(Vector2(FLT_FLASHING if bolFlashing else FLT_STEADY, fltRadius))
	for vc2Corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, 1.0), Vector2(1.0, -1.0), Vector2(-1.0, -1.0), Vector2(-1.0, 1.0), Vector2(1.0, 1.0)]:
		objTool.set_uv2(vc2Corner)
		objTool.add_vertex(vc3At)
