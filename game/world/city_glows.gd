class_name CityGlows
extends RefCounted
## Where one cell's signs, lanterns and runes glow, for CitySignLights. A worker fills it while
## meshing: CityMeshBuilder hands it every brightly glowing triangle, and the ones close together
## become one glow. to_array() is what the cell keeps (CityCellData.pckGlows).

## A glow in the array: place (x, y, z, in the cell's frame), colour (r, g, b, linear), power (0 to 1)
## and its street's turn to go dark at dawn.
const INT_FLOATS: int = 8
## Vertex colours glowing at least this much count.
const FLT_MIN_GLOW: float = 1.4
## Glows are gathered in cubes of this size, metres.
const FLT_CUBE: float = 4.0
## Only glows this close over the ground light the road, metres.
const FLT_MAX_HEIGHT: float = 12.0
## A glow this strong (square metres of face times how much it glows) has full power.
const FLT_FULL: float = 14.0

## Cube -> [sum of place * strength, sum of colour * strength, strength, street's turn].
var dicCubes: Dictionary[Vector3i, Array] = {}


## A glowing triangle, already lifted onto the ground.
func add(vc3A: Vector3, vc3B: Vector3, vc3C: Vector3, colIn: Color, intStreet: int) -> void:
	var fltStrength: float = (vc3B - vc3A).cross(vc3C - vc3A).length() * 0.5 * colIn.a
	if fltStrength <= 0.0:
		return
	var vc3At: Vector3 = (vc3A + vc3B + vc3C) / 3.0
	var vc3iCube: Vector3i = Vector3i((vc3At / FLT_CUBE).floor())
	var vc3Colour: Vector3 = Vector3(colIn.r, colIn.g, colIn.b)
	if not dicCubes.has(vc3iCube):
		dicCubes[vc3iCube] = [Vector3.ZERO, Vector3.ZERO, 0.0, intStreet]
	var arrCube: Array = dicCubes[vc3iCube]
	arrCube[0] = (arrCube[0] as Vector3) + vc3At * fltStrength
	arrCube[1] = (arrCube[1] as Vector3) + vc3Colour * fltStrength
	arrCube[2] = float(arrCube[2]) + fltStrength


## The glows near the ground. objGround: any of the cell's builders that follows the ground.
func to_array(objGround: CityMeshBuilder) -> PackedFloat32Array:
	var pckOut: PackedFloat32Array = PackedFloat32Array()
	for vc3iCube: Vector3i in dicCubes:
		var arrCube: Array = dicCubes[vc3iCube]
		var fltStrength: float = arrCube[2]
		var vc3At: Vector3 = (arrCube[0] as Vector3) / fltStrength
		if vc3At.y - objGround.ground_at(vc3At.x, vc3At.z) > FLT_MAX_HEIGHT:
			continue
		var vc3Colour: Vector3 = (arrCube[1] as Vector3) / fltStrength
		pckOut.append_array(PackedFloat32Array([vc3At.x, vc3At.y, vc3At.z, vc3Colour.x, vc3Colour.y, vc3Colour.z,
			minf(sqrt(fltStrength / FLT_FULL), 1.0), float(int(arrCube[3]))]))
	return pckOut
