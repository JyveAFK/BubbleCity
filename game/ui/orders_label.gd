class_name OrdersLabel
extends Label
## The orders you carry while you drive, under the shift's time: number, time left and pizza, with a
## star at the one you are heading for, and a vehicle mission and the odd request under them. Gone when you carry none, and behind the phone, which shows them.

const FLT_TOP: float = 200.0

var nodDelivery: CityDelivery
var nodWaypoint: CityWaypoint
var nodPhone: CityPhone
## The news, whose lines are above it.
var nodNews: NewsLabel
var nodRequests: OddRequests
var nodMissions: VehicleMissions


func setup(nodDeliveryIn: CityDelivery, nodWaypointIn: CityWaypoint, nodPhoneIn: CityPhone, nodNewsIn: NewsLabel, nodRequestsIn: OddRequests, nodMissionsIn: VehicleMissions) -> void:
	nodMissions = nodMissionsIn
	nodRequests = nodRequestsIn
	nodNews = nodNewsIn
	nodDelivery = nodDeliveryIn
	nodWaypoint = nodWaypointIn
	nodPhone = nodPhoneIn


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_theme_font_size_override("font_size", 19)
	add_theme_color_override("font_color", Ui.COL_TEXT)
	add_theme_color_override("font_outline_color", Ui.COL_CARD)
	add_theme_constant_override("outline_size", 7)
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_right = -16.0
	offset_top = FLT_TOP


func _process(_fltDelta: float) -> void:
	offset_top = FLT_TOP + nodNews.room()
	var arrLines: Array[String] = []
	for intI: int in range(nodDelivery.arrOrders.size()):
		var objOrder: DeliveryOrder = nodDelivery.arrOrders[intI]
		if objOrder != null:
			arrLines.append("%s%d:  %s  ·  pizza %.0f%%" % ["* " if nodWaypoint.target() == objOrder.objAddress else "", intI + 1, objOrder.left_text(), objOrder.fltQuality])
	if nodMissions.line() != "":
		arrLines.append(nodMissions.line())
	if nodRequests.line() != "":
		arrLines.append(nodRequests.line())
	var strNew: String = "\n".join(arrLines)
	visible = strNew != "" and not nodPhone.bolUp
	if strNew != text:
		text = strNew
