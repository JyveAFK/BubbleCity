class_name Compass
extends Control
## A small compass in the top right corner of the screen. The top of the dial is the way the
## camera faces, so N, E, S and W turn round it as you look about (north is -z, east +x, as in
## CityRegion). A second hand, in blue, points to world 0, 0, with the distance written below.
##
## Drop it in: add one to a CanvasLayer and call setup() with the camera and the floating origin.

const FLT_RADIUS: float = 52.0
## From the screen's top and right edges to the dial.
const FLT_MARGIN: float = 16.0
## Room under the dial for the distance.
const FLT_TEXT_HEIGHT: float = 26.0
const INT_FONT_SIZE: int = 16
## Nearer to 0, 0 than this (metres), a dot takes the hand's place.
const FLT_ARRIVED: float = 5.0

const STR_POINTS: Array[String] = ["N", "E", "S", "W"]
## The same points as map directions (x east, y south).
const VC2_POINTS: Array[Vector2] = [Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0)]

## Set before adding it: more room on the right, for something that stands there.
var fltBeside: float = 0.0
var nodCamera: Node3D
var nodOrigin: CityOrigin
## The way the camera faces, clockwise from north, radians.
var fltHeading: float = 0.0
## From the camera to world 0, 0: the direction on the map (length 1, or zero when there) and metres.
var vc2ToStart: Vector2 = Vector2.ZERO
var strDistance: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -fltBeside - FLT_MARGIN - FLT_RADIUS * 2.0
	offset_right = -fltBeside - FLT_MARGIN
	offset_top = FLT_MARGIN
	offset_bottom = FLT_MARGIN + FLT_RADIUS * 2.0 + FLT_TEXT_HEIGHT


func setup(nodNewCamera: Node3D, nodNewOrigin: CityOrigin) -> void:
	nodCamera = nodNewCamera
	nodOrigin = nodNewOrigin


func _process(_fltDelta: float) -> void:
	if nodCamera == null or nodOrigin == null:
		return
	var fltNewHeading: float = heading_of(nodCamera)
	# The true world position, not the scene's: the floating origin moves the scene.
	var fltToX: float = -nodOrigin.world_x(nodCamera.global_position.x)
	var fltToZ: float = -nodOrigin.world_z(nodCamera.global_position.z)
	var fltDistance: float = sqrt(fltToX * fltToX + fltToZ * fltToZ)
	var vc2New: Vector2 = Vector2.ZERO
	if fltDistance > FLT_ARRIVED:
		vc2New = Vector2(fltToX / fltDistance, fltToZ / fltDistance)
	var strNew: String = _distance_text(fltDistance)
	if fltNewHeading == fltHeading and vc2New == vc2ToStart and strNew == strDistance:
		return
	fltHeading = fltNewHeading
	vc2ToStart = vc2New
	strDistance = strNew
	queue_redraw()


## The way a camera faces, clockwise from north, radians. From its right, which stays level even when it
## looks straight up or down.
static func heading_of(nodFrom: Node3D) -> float:
	var vc3Right: Vector3 = nodFrom.global_transform.basis.x
	return atan2(vc3Right.z, vc3Right.x)


func _draw() -> void:
	var vc2Centre: Vector2 = Vector2(FLT_RADIUS, FLT_RADIUS)
	draw_circle(vc2Centre, FLT_RADIUS, Color(Ui.COL_CARD, 0.65))
	draw_arc(vc2Centre, FLT_RADIUS - 1.0, 0.0, TAU, 64, Color(Ui.COL_EDGE, 0.85), 2.0, true)
	# Ticks half way between the letters.
	for intI: int in range(4):
		var vc2Tick: Vector2 = Vector2.from_angle(PI * 0.25 + PI * 0.5 * float(intI) - fltHeading)
		draw_line(vc2Centre + vc2Tick * (FLT_RADIUS - 10.0), vc2Centre + vc2Tick * (FLT_RADIUS - 4.0), Color(Ui.COL_TEXT, 0.5), 2.0, true)
	var resFont: Font = get_theme_default_font()
	for intI: int in range(4):
		var vc2At: Vector2 = vc2Centre + VC2_POINTS[intI].rotated(-fltHeading) * (FLT_RADIUS - 13.0)
		var colLetter: Color = Ui.COL_EDGE if intI == 0 else Ui.COL_TEXT
		_draw_centred(resFont, STR_POINTS[intI], vc2At, colLetter)
	# The way you face: a fixed mark at the top.
	draw_colored_polygon(PackedVector2Array([vc2Centre + Vector2(0.0, -FLT_RADIUS + 3.0), vc2Centre + Vector2(-5.0, -FLT_RADIUS - 6.0),
		vc2Centre + Vector2(5.0, -FLT_RADIUS - 6.0)]), Ui.COL_TEXT)
	if vc2ToStart == Vector2.ZERO:
		draw_circle(vc2Centre, 5.0, Ui.COL_ACCENT)
	else:
		var vc2Dir: Vector2 = vc2ToStart.rotated(-fltHeading)
		var vc2Side: Vector2 = vc2Dir.orthogonal()
		var vc2Neck: Vector2 = vc2Centre + vc2Dir * 16.0
		draw_line(vc2Centre - vc2Dir * 14.0, vc2Neck, Ui.COL_ACCENT, 3.0, true)
		draw_colored_polygon(PackedVector2Array([vc2Centre + vc2Dir * 29.0, vc2Neck + vc2Side * 6.0, vc2Neck - vc2Side * 6.0]), Ui.COL_ACCENT)
		draw_circle(vc2Centre, 3.0, Ui.COL_ACCENT)
	var vc2Text: Vector2 = Vector2(FLT_RADIUS, FLT_RADIUS * 2.0 + FLT_TEXT_HEIGHT * 0.5 + 2.0)
	_draw_centred(resFont, strDistance, vc2Text + Vector2(1.0, 1.0), Color(0.0, 0.0, 0.0, 0.85))
	_draw_centred(resFont, strDistance, vc2Text, Ui.COL_ACCENT)


## Draws text with its middle at vc2At.
func _draw_centred(resFont: Font, strText: String, vc2At: Vector2, colText: Color) -> void:
	var fltWidth: float = resFont.get_string_size(strText, HORIZONTAL_ALIGNMENT_LEFT, -1.0, INT_FONT_SIZE).x
	var fltDrop: float = (resFont.get_ascent(INT_FONT_SIZE) - resFont.get_descent(INT_FONT_SIZE)) * 0.5
	draw_string(resFont, vc2At + Vector2(-fltWidth * 0.5, fltDrop), strText, HORIZONTAL_ALIGNMENT_LEFT, -1.0, INT_FONT_SIZE, colText)


## "850 m", "12.3 km" or "1200 km".
func _distance_text(fltMetres: float) -> String:
	if fltMetres < 999.5:
		return "%.0f m" % fltMetres
	if fltMetres < 99950.0:
		return "%.1f km" % (fltMetres / 1000.0)
	return "%.0f km" % (fltMetres / 1000.0)
