class_name SheetVehicles
extends RefCounted
## Paints the game's own vehicles, on the ground and in the air, from your texture sheet (SharedSheet): panels in each one's paint and stripes,
## metal, tyres and glass. Which area is which is in sheet_layout.tres. Without the sheet they look as they always did, with the same shader.
##
## traffic.gdshader does it, with VEHICLE_SHEET defined, so paints, stripes, lamps, wheels and blades work the same. The meshes need nothing for it.

const STR_SHADER: String = "res://neon_shared/traffic.gdshader"
## The looks in the shader.
enum Look { METAL, PAINT, GLASS, TYRE, PLAIN }
## The shared material's values that these have too.
const ARR_SHARED: Array[String] = ["area_colour", "area_finish", "area_repeats", "glass_color", "glass_finish", "normal_strength"]

static var shdSheet: Shader = null
## All that are in use, to follow a change of maps.
static var arrDressed: Array[WeakRef] = []
## And the thin haze of its own that FarLook gives the same shader: made from the cars' shader, with your texture sheet or without.
static var dicFar: Dictionary[Shader, Shader] = {}
## The parked cars' one.
static var matParked: ShaderMaterial = null


## The shader for the cars: with the sheet or without.
static func shader() -> Shader:
	var shdPlain: Shader = load(STR_SHADER) as Shader
	if not SheetPaint.bolOn:
		return shdPlain
	if shdSheet == null:
		shdSheet = Shader.new()
		shdSheet.code = shdPlain.code.replace("shader_type spatial;", "shader_type spatial;\n#define VEHICLE_SHEET")
	return shdSheet


static func is_sheet(matCar: ShaderMaterial) -> bool:
	return matCar != null and matCar.shader != null and matCar.shader.code.contains("#define VEHICLE_SHEET")


## Gives a car material the sheet's pictures, if it takes them (shader()), now and when others are picked. bolGiant: for craft tens of metres long.
static func dress(matCar: ShaderMaterial, bolGiant: bool = false) -> void:
	if not is_sheet(matCar):
		return
	matCar.set_shader_parameter("glass_is", _plain(Shapes.COL_GLASS))
	matCar.set_shader_parameter("tyre_is", _plain(Shapes.COL_TYRE))
	matCar.set_shader_parameter("finer", 1.0 / maxf(SheetPaint.fltGiantSize if bolGiant else SheetPaint.fltCarSize, 0.01))
	matCar.set_shader_parameter("metal_share", SheetPaint.fltCarShine)
	_fill(matCar)
	arrDressed = arrDressed.filter(func(objRef: WeakRef) -> bool: return objRef.get_ref() != null)
	arrDressed.append(weakref(matCar))


## The maps have changed (SharedSheet).
static func follow() -> void:
	for objRef: WeakRef in arrDressed:
		var matCar: ShaderMaterial = objRef.get_ref() as ShaderMaterial
		if matCar != null:
			_fill(matCar)


static func _fill(matCar: ShaderMaterial) -> void:
	for strName: String in ARR_SHARED:
		matCar.set_shader_parameter(strName, SheetPaint.matSheet.get_shader_parameter(strName))
	matCar.set_shader_parameter("look_areas", SheetPaint.pckLookAreas)
	matCar.set_shader_parameter("look_colours", SheetPaint.pckLooks)


static func _plain(colIn: Color) -> Vector3:
	return Vector3(colIn.r, colIn.g, colIn.b)


# ---------------------------------------------------------------- without a copy's data

static func _still(intLook: int, colAll: Color) -> ShaderMaterial:
	var matOut: ShaderMaterial = ShaderMaterial.new()
	matOut.shader = shader()
	matOut.set_shader_parameter("only_look", intLook)
	matOut.set_shader_parameter("only_colour", _plain(colAll.srgb_to_linear()))
	dress(matOut)
	return matOut


## For the parked cars' placeholders (StreetModels), whose UV.x is a Look.
static func parked() -> ShaderMaterial:
	if matParked == null:
		matParked = _still(-2, Color.WHITE)
	else:
		_fill(matParked)
	return matParked


## The look of a point of a car's mesh.
static func look_of(intPart: int, colPart: Color) -> int:
	if intPart == Shapes.Part.PAINT:
		return Look.PAINT
	if intPart != Shapes.Part.FIXED:
		return Look.PLAIN
	return _by_colour(colPart, Look.METAL)


static func _by_colour(colIn: Color, intElse: int) -> int:
	if Shapes.is_like(colIn, Shapes.COL_GLASS):
		return Look.GLASS
	return Look.TYRE if Shapes.is_like(colIn, Shapes.COL_TYRE) else intElse


## Paints a model made of boxes (PlayerModels), all but the lights, the rider and the pizza box. cbIsPaint: whether a colour is its paint.
static func dress_model(nodRoot: Node3D, cbIsPaint: Callable) -> void:
	if not SheetPaint.bolOn:
		return
	for nodEach: Node in nodRoot.find_children("*", "MeshInstance3D", true, false):
		var mshPlain: PrimitiveMesh = (nodEach as MeshInstance3D).mesh as PrimitiveMesh
		var matWas: StandardMaterial3D = mshPlain.material as StandardMaterial3D if mshPlain != null else null
		if matWas == null or matWas.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or matWas.emission_energy_multiplier > 1.0 \
				or nodEach.name.begins_with("Delivery") or _is_rider(nodEach, nodRoot):
			continue
		var colWas: Color = matWas.albedo_color
		var intLook: int = Look.TYRE if nodEach.name.begins_with("Tyre") else _by_colour(colWas, Look.PAINT if bool(cbIsPaint.call(colWas)) else Look.METAL)
		mshPlain.material = _still(intLook, colWas)


static func _is_rider(nodEach: Node, nodRoot: Node) -> bool:
	var nodUp: Node = nodEach
	while nodUp != null and nodUp != nodRoot:
		if nodUp.name == "Rider":
			return true
		nodUp = nodUp.get_parent()
	return false
