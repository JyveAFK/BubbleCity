class_name DirectionArrow
extends Control
## A small arrow with its letters (N, NE, E and so on) beside it, for a list: which way something lies,
## in eight rough directions, so that things the same way have the same arrow. It turns with the view
## as the Compass does: pointing up is straight ahead of the camera.
##
## Drop it in: add one, call setup() with the camera, and point() whenever the direction may have changed.

const STR_POINTS: Array[String] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const VC2_SIZE: Vector2 = Vector2(57.0, 32.0)
## From the arrow's middle to its tip.
const FLT_REACH: float = 14.0
const INT_FONT_SIZE: int = 14

var nodCamera: Node3D
## Which of STR_POINTS, clockwise from north.
var intPoint: int = 0
## The way the camera faced when it was last drawn, clockwise from north, radians.
var fltHeading: float = 0.0


func setup(nodCameraIn: Node3D) -> void:
	nodCamera = nodCameraIn


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = VC2_SIZE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


## Points it along a way on the map, metres east and south.
func point(fltEast: float, fltSouth: float) -> void:
	var intNew: int = nearest_point(fltEast, fltSouth)
	if intNew != intPoint:
		intPoint = intNew
		queue_redraw()


## The nearest of the eight directions, as a place in STR_POINTS.
static func nearest_point(fltEast: float, fltSouth: float) -> int:
	return posmod(roundi(atan2(fltEast, -fltSouth) / (PI * 0.25)), 8)


func _process(_fltDelta: float) -> void:
	if nodCamera == null or not is_visible_in_tree():
		return
	var fltNew: float = Compass.heading_of(nodCamera)
	if fltNew != fltHeading:
		fltHeading = fltNew
		queue_redraw()


func _draw() -> void:
	var vc2Centre: Vector2 = Vector2(FLT_REACH + 1.0, size.y * 0.5)
	var vc2Dir: Vector2 = Vector2.UP.rotated(float(intPoint) * PI * 0.25 - fltHeading)
	var vc2Side: Vector2 = vc2Dir.orthogonal()
	var vc2Neck: Vector2 = vc2Centre + vc2Dir * 1.0
	draw_line(vc2Centre - vc2Dir * FLT_REACH, vc2Neck, Ui.COL_TEXT, 4.0, true)
	draw_colored_polygon(PackedVector2Array([vc2Centre + vc2Dir * FLT_REACH, vc2Neck + vc2Side * 8.0, vc2Neck - vc2Side * 8.0]), Ui.COL_TEXT)
	var resFont: Font = get_theme_default_font()
	var fltDrop: float = (resFont.get_ascent(INT_FONT_SIZE) - resFont.get_descent(INT_FONT_SIZE)) * 0.5
	draw_string(resFont, Vector2(FLT_REACH * 2.0 + 5.0, vc2Centre.y + fltDrop), STR_POINTS[intPoint], HORIZONTAL_ALIGNMENT_LEFT, -1.0, INT_FONT_SIZE, Ui.COL_TEXT)
