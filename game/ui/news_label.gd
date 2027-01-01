class_name NewsLabel
extends Label
## What is in the news, a line for each under the shift's time while you ride: "! Late match, 1.2 km ahead".
## Gone behind the phone, whose News has more.

const FLT_TOP: float = 200.0
const FLT_LINE: float = 24.0

var nodNews: CityNews
var nodPhone: CityPhone
var fltWait: float = 0.0


func setup(nodNewsIn: CityNews, nodPhoneIn: CityPhone) -> void:
	nodNews = nodNewsIn
	nodPhone = nodPhoneIn


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_theme_font_size_override("font_size", 16)
	add_theme_color_override("font_color", NewsMapMarks.COL_NEWS)
	add_theme_color_override("font_outline_color", Ui.COL_CARD)
	add_theme_constant_override("outline_size", 7)
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_right = -16.0
	offset_top = FLT_TOP


## How much room it takes, for what is under it.
func room() -> float:
	return FLT_LINE * float(nodNews.shown().size())


func _process(fltDelta: float) -> void:
	fltWait -= fltDelta
	visible = not nodPhone.bolUp and text != ""
	if fltWait > 0.0:
		return
	fltWait = 0.25
	var arrLines: Array[String] = []
	for objEvent: NewsEvent in nodNews.shown():
		arrLines.append("! %s%s" % ["" if objEvent.is_on() else "Soon: ", _line(objEvent)])
	var strNew: String = "\n".join(arrLines)
	if strNew != text:
		text = strNew


func _line(objEvent: NewsEvent) -> String:
	return "%s, %s" % [objEvent.short_name(), where_text(nodNews, objEvent)]


## Where an event is from you: "whole city", "out in the desert", "you are in it", "1.2 km ahead".
static func where_text(nodFrom: CityNews, objEvent: NewsEvent) -> String:
	if not objEvent.has_place():
		return "out in the desert" if objEvent.resKind.bolDesert else "whole city"
	var trnCamera: Transform3D = nodFrom.nodCamera.global_transform
	var fltX: float = nodFrom.nodOrigin.world_x(trnCamera.origin.x)
	var fltZ: float = nodFrom.nodOrigin.world_z(trnCamera.origin.z)
	var fltAway: float = objEvent.distance(fltX, fltZ)
	if fltAway <= 0.0:
		return "you are in it"
	if objEvent.resKind.bolRace and fltAway < 15.0:
		return "you are on its route"
	var vc2To: Vector2 = Vector2(objEvent.fltX - fltX, objEvent.fltZ - fltZ).normalized()
	var fltAhead: float = vc2To.dot(Vector2(-trnCamera.basis.z.x, -trnCamera.basis.z.z).normalized())
	var fltRight: float = vc2To.dot(Vector2(trnCamera.basis.x.x, trnCamera.basis.x.z).normalized())
	var strWay: String = "ahead" if fltAhead > 0.7 else "behind you" if fltAhead < -0.7 else "to the right" if fltRight > 0.0 else "to the left"
	return "%s %s" % [CityWaypoint.metres_text(snappedf(fltAway, 10.0)), strWay]
