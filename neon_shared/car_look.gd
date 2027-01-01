class_name CarLook
extends RefCounted
## The material cars and craft are drawn with (traffic.gdshader): every paint, the stripes and the lamps. Shared by the city, which draws the
## traffic with it, and the vehicles.

## The physics layer they are on (3): your vehicles run into it (WallTouch), and nothing else does.
const INT_LAYER: int = 4
## Wheels are drawn turning at most this much of a turn a frame: with eight spokes, an eighth would look like standing still, and a little less like
## going backwards.
const FLT_WHEEL_STEP: float = 0.04
## What cars get painted. The sports cars' neon underneath is the brighter version of theirs.
const ARR_PAINT: Array[Color] = [Color(0.55, 0.57, 0.6), Color(0.12, 0.13, 0.15), Color(0.75, 0.76, 0.74), Color(0.3, 0.05, 0.05),
	Color(0.07, 0.13, 0.28), Color(0.08, 0.2, 0.17), Color(0.32, 0.29, 0.22), Color(0.2, 0.22, 0.26)]
const ARR_LOUD: Array[Color] = [Color(0.95, 0.35, 0.02), Color(0.1, 0.85, 0.75), Color(0.85, 0.08, 0.5), Color(0.9, 0.8, 0.05), Color(0.35, 0.15, 0.95)]
## And what the ones from the kit do, whose stripes have to show: white, black, olive.
const ARR_STRIPED: Array[Color] = [Color(0.86, 0.86, 0.83), Color(0.03, 0.03, 0.035), Color(0.2, 0.25, 0.19)]


## Every paint, by TrafficCar.intPaint.
static func paints() -> PackedColorArray:
	var arrPaints: Array[Color] = ARR_PAINT + ARR_LOUD + ARR_STRIPED
	arrPaints.resize(16)
	return PackedColorArray(arrPaints)


## What paints the cars and works their lights.
static func make_car_material() -> ShaderMaterial:
	var matOut: ShaderMaterial = ShaderMaterial.new()
	matOut.shader = SheetVehicles.shader()
	matOut.set_shader_parameter("paints", paints())
	matOut.set_shader_parameter("stripes", PackedColorArray(CarStripes.ARR_COLOURS))
	SheetVehicles.dress(matOut)
	return matOut


## Room for this many copies of a vehicle, for the car material's custom data. Each copy is white: without a colour of its own, Godot
## 4.8's web renderer makes it black, and with it the lamps and windows (fixed in later versions).
static func make_copies(mshOf: Mesh, intCount: int) -> MultiMesh:
	var mmsOut: MultiMesh = MultiMesh.new()
	mmsOut.transform_format = MultiMesh.TRANSFORM_3D
	mmsOut.use_colors = true
	mmsOut.use_custom_data = true
	mmsOut.mesh = mshOf
	mmsOut.instance_count = intCount
	for intI: int in range(intCount):
		mmsOut.set_instance_color(intI, Color.WHITE)
	return mmsOut
