@tool
class_name CityWaterOverride
extends Resource
## Places water by value (DESIGN.md 3.7): digs a lake or channel (ADD) or fills water back in
## (REMOVE, for an island or a land bridge), in the same style as NoisyTerrain's cell
## overrides. Put it in a region preset, in CitySettings.arrWaterOverrides, or add it with
## CityGen.add_water_override().

enum Mode { ADD, REMOVE }

@export var intMode: Mode = Mode.ADD
## The middle, in world metres (x, z) from the start.
@export var vc2Position: Vector2 = Vector2.ZERO
## Full width (x) and length (z) before turning, metres.
@export var vc2Size: Vector2 = Vector2(600.0, 2000.0)
@export var fltRotationDegrees: float = 0.0
## The shape: water where the texture is bright, stretched over the size. Empty: an ellipse.
@export var texShape: Texture2D
## How far the edge is smudged by the region's edge noise, metres.
@export var fltEdgeNoise: float = 80.0

## The texture's image, read once on the main thread (CityRegion.prepare), for the workers.
var imgShape: Image


## True if the spot (world x, z) is inside the shape. fltWarp (metres) moves the edge out.
func inside(fltX: float, fltZ: float, fltWarp: float) -> bool:
	var fltDX: float = fltX - vc2Position.x
	var fltDZ: float = fltZ - vc2Position.y
	var fltA: float = deg_to_rad(-fltRotationDegrees)
	var fltU: float = fltDX * cos(fltA) - fltDZ * sin(fltA)
	var fltV: float = fltDX * sin(fltA) + fltDZ * cos(fltA)
	var fltHalfX: float = maxf(vc2Size.x * 0.5, 1.0)
	var fltHalfZ: float = maxf(vc2Size.y * 0.5, 1.0)
	if imgShape == null:
		# An ellipse, its edge moved by fltWarp metres.
		var fltR: float = sqrt((fltU / fltHalfX) * (fltU / fltHalfX) + (fltV / fltHalfZ) * (fltV / fltHalfZ))
		return fltR < 1.0 + fltWarp / minf(fltHalfX, fltHalfZ)
	var fltTx: float = (fltU / fltHalfX) * 0.5 + 0.5
	var fltTz: float = (fltV / fltHalfZ) * 0.5 + 0.5
	if fltTx < 0.0 or fltTx >= 1.0 or fltTz < 0.0 or fltTz >= 1.0:
		return false
	var intX: int = clampi(int(fltTx * imgShape.get_width()), 0, imgShape.get_width() - 1)
	var intY: int = clampi(int(fltTz * imgShape.get_height()), 0, imgShape.get_height() - 1)
	return imgShape.get_pixel(intX, intY).get_luminance() + fltWarp / maxf(minf(fltHalfX, fltHalfZ), 1.0) > 0.5
