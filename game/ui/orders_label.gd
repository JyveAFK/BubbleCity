class_name OrdersLabel
extends Label
## What you carry while you drive, under the shift's time: the units it takes of your room, then each order's number, time left and pizza, with a
## star at the one you are heading for, and a vehicle mission and the odd request under them. Gone when you carry none, and behind the phone, which shows them.

const FLT_TOP: float = 200.0
## With more orders than this, the ones with the least time left; the phone has them all.
const INT_MOST: int = 8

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
	if nodDelivery.carried() > 0:
		arrLines.append(nodDelivery.room_text())
	for intI: int in _shown():
		var objOrder: DeliveryOrder = nodDelivery.arrOrders[intI]
		arrLines.append("%s%d:  %s  ·  %s %.0f%%" % ["* " if nodWaypoint.target() == objOrder.objAddress else "", intI + 1, objOrder.left_text(), objOrder.resItem.strName, objOrder.fltQuality])
	if nodDelivery.carried() > INT_MOST:
		arrLines.append("and %d more on your phone" % (nodDelivery.carried() - INT_MOST))
	if nodMissions.line() != "":
		arrLines.append(nodMissions.line())
	if nodRequests.line() != "":
		arrLines.append(nodRequests.line())
	var strNew: String = "\n".join(arrLines)
	visible = strNew != "" and not nodPhone.bolUp
	if strNew != text:
		text = strNew


## Which of the orders to show, in the order of their numbers. The one you are heading for is always there.
func _shown() -> Array[int]:
	var arrOut: Array[int] = []
	for intI: int in range(nodDelivery.arrOrders.size()):
		if nodDelivery.arrOrders[intI] != null:
			arrOut.append(intI)
	if arrOut.size() > INT_MOST:
		arrOut.sort_custom(func(intA: int, intB: int) -> bool: return _urgency(intA) < _urgency(intB))
		arrOut.resize(INT_MOST)
		arrOut.sort()
	return arrOut


func _urgency(intWhich: int) -> float:
	var objOrder: DeliveryOrder = nodDelivery.arrOrders[intWhich]
	return -INF if nodWaypoint.target() == objOrder.objAddress else objOrder.left()
