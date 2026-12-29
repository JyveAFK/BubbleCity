class_name PhoneOrdersApp
extends PhoneApp
## The phone's orders: the ones you carry, with the time left, the pizza and what they pay now, and a
## Go button that sets the way there; and at your pizza place the ones waiting, with a Take button.
## At the pizza place each has an arrow with the rough way there from it (DirectionArrow), to see which go together.
## A vehicle mission (VehicleMissions) and an odd request (OddRequests) each have a card of their own (PhoneErrandCard) above the rest. With the mindflayers' foresight you see the waiting orders
## anywhere, but still take them there.
## The list scrolls when the news brings more orders than usual. Away from it, how far it is and the way back. The orders themselves are CityDelivery's.

const FLT_ROW: float = 62.0

var nodDelivery: CityDelivery
var nodWaypoint: CityWaypoint
var nodHome: CityHome
var nodCamera: Node3D
var nodList: VBoxContainer
var nodCredits: Label
var nodBagTitle: Label
var nodWaitingTitle: Label
var nodNote: Label
var nodGoHome: Button
var nodRequests: OddRequests
var nodMissions: VehicleMissions
var nodOdd: PhoneErrandCard
var nodMission: PhoneErrandCard
## Each row: [card, first line, second line, button, arrow, third line (only when it says something)].
var arrBag: Array[Array] = []
var arrWaiting: Array[Array] = []


func setup(nodDeliveryIn: CityDelivery, nodWaypointIn: CityWaypoint, nodHomeIn: CityHome, nodCameraIn: Node3D, nodRequestsIn: OddRequests, nodMissionsIn: VehicleMissions) -> void:
	nodMissions = nodMissionsIn
	nodRequests = nodRequestsIn
	strName = "Orders"
	nodDelivery = nodDeliveryIn
	nodWaypoint = nodWaypointIn
	nodHome = nodHomeIn
	nodCamera = nodCameraIn


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	var nodScroll: ScrollContainer = ScrollContainer.new()
	nodScroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodScroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nodList = VBoxContainer.new()
	nodList.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodList.add_theme_constant_override("separation", 6)
	nodScroll.add_child(nodList)
	nodCredits = CityPhone.line("", 18)
	add_child(nodCredits)
	add_child(nodScroll)
	nodMission = PhoneErrandCard.new()
	nodMission.setup(_mission_yes, _mission_no)
	nodList.add_child(nodMission)
	nodOdd = PhoneErrandCard.new()
	nodOdd.setup(_odd_yes, _odd_no)
	nodList.add_child(nodOdd)
	nodBagTitle = CityPhone.line("", 15)
	nodList.add_child(nodBagTitle)
	nodWaitingTitle = CityPhone.line("", 15)
	nodList.add_child(nodWaitingTitle)
	for intI: int in range(nodDelivery.most_offers()):
		arrWaiting.append(_row("Take", _take.bind(intI)))
	nodNote = CityPhone.line("", 15)
	add_child(nodNote)
	nodGoHome = CityPhone.button("Way to the pizza place", func() -> void:
		nodHome.go_home()
		refresh())
	add_child(nodGoHome)


func _refresh_odd() -> void:
	nodOdd.visible = nodRequests.intState != OddRequests.State.NONE
	if not nodOdd.visible:
		return
	var objTo: CityAddresses.Address = nodRequests.door()
	if nodRequests.intState == OddRequests.State.SHOWN:
		nodOdd.ask("Odd request", nodRequests.words(), "Fetch the %s from %s, take it on from there, and there is something odd in it for you." % [nodRequests.trinket().strParcel, objTo.strAddress])
		return
	nodOdd.follow("Odd request", nodRequests.words(), "%s\n%s %s" % [nodRequests.line(), "To" if nodRequests.intState == OddRequests.State.BRING else "At", objTo.strAddress],
		nodWaypoint.target() == objTo)


func _refresh_mission() -> void:
	nodMission.visible = nodMissions.intState != VehicleMissions.State.NONE
	if not nodMission.visible:
		return
	if nodMissions.intState == VehicleMissions.State.OFFERED:
		nodMission.ask(nodMissions.title(), nodMissions.words(), nodMissions.terms())
		return
	var objTo: CityAddresses.Address = nodMissions.target()
	nodMission.follow(nodMissions.title(), nodMissions.words(), "%s\nNext: %s" % [nodMissions.terms(), objTo.strAddress if objTo != null else ""], objTo == null or nodWaypoint.target() == objTo)


func _mission_yes() -> void:
	if nodMissions.intState == VehicleMissions.State.OFFERED:
		nodMissions.accept()
	elif nodMissions.intState != VehicleMissions.State.NONE:
		nodWaypoint.go_to(nodMissions.target())
	refresh()


func _mission_no() -> void:
	nodMissions.refuse()
	refresh()


func _odd_yes() -> void:
	if nodRequests.intState == OddRequests.State.SHOWN:
		nodRequests.accept()
	elif nodRequests.intState != OddRequests.State.NONE:
		nodWaypoint.go_to(nodRequests.door())
	refresh()


func _odd_no() -> void:
	nodRequests.refuse()
	refresh()


func _row(strButton: String, cbOnPress: Callable) -> Array:
	var nodCard: PanelContainer = PanelContainer.new()
	nodCard.add_theme_stylebox_override("panel", CityPhone.box(Color(1.0, 1.0, 1.0, 0.06), Color.TRANSPARENT, 12.0))
	nodCard.custom_minimum_size = Vector2(0.0, FLT_ROW)
	nodCard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodList.add_child(nodCard)
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 6)
	nodCard.add_child(nodRow)
	var nodWords: VBoxContainer = VBoxContainer.new()
	nodWords.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodWords.alignment = BoxContainer.ALIGNMENT_CENTER
	nodWords.add_theme_constant_override("separation", 0)
	nodRow.add_child(nodWords)
	var nodFirst: Label = CityPhone.line("", 17)
	nodWords.add_child(nodFirst)
	var nodSecond: Label = CityPhone.line("", 14)
	nodWords.add_child(nodSecond)
	var nodThird: Label = CityPhone.line("", 14)
	nodThird.visible = false
	nodWords.add_child(nodThird)
	var nodArrow: DirectionArrow = DirectionArrow.new()
	nodArrow.setup(nodCamera)
	nodRow.add_child(nodArrow)
	var nodButton: Button = CityPhone.button(strButton, cbOnPress)
	nodButton.custom_minimum_size = Vector2(62.0, 42.0)
	nodButton.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nodButton.size_flags_horizontal = Control.SIZE_SHRINK_END
	nodRow.add_child(nodButton)
	return [nodCard, nodFirst, nodSecond, nodButton, nodArrow, nodThird]


## A mark on the button while a request or mission waits for an answer.
func tab_text() -> String:
	return "%s !" % strName if nodRequests.intState == OddRequests.State.SHOWN or nodMissions.intState == VehicleMissions.State.OFFERED else strName


func refresh() -> void:
	_refresh_mission()
	_refresh_odd()
	nodCredits.text = "%d credits  ·  %d this shift" % [nodDelivery.intCredits, nodDelivery.intShiftCredits]
	nodBagTitle.text = "%s, %s: %s used" % [CityPlayer.title_of(nodDelivery.objKit.intRiding), nodDelivery.objKit.resBox.strName.to_lower(), nodDelivery.room_text()]
	while arrBag.size() < nodDelivery.arrOrders.size():
		var arrRow: Array = _row("Go", _go.bind(arrBag.size()))
		nodList.move_child(arrRow[0], nodBagTitle.get_index() + arrBag.size() + 1)
		arrBag.append(arrRow)
	for intI: int in range(arrBag.size()):
		var objOrder: DeliveryOrder = nodDelivery.arrOrders[intI] if intI < nodDelivery.arrOrders.size() else null
		arrBag[intI][0].visible = objOrder != null
		if objOrder == null:
			continue
		var bolHeading: bool = nodWaypoint.target() == objOrder.objAddress
		var vc2iPay: Vector2i = nodDelivery.pay_now(objOrder)
		arrBag[intI][1].text = "%d: %s" % [intI + 1, objOrder.objAddress.strAddress]
		arrBag[intI][2].text = "%s  ·  %s %.0f%%  ·  %s" % [objOrder.left_text(), objOrder.resItem.strName, objOrder.fltQuality,
			"%d cr" % vc2iPay.x if vc2iPay.y == 0 else "%d + %d cr" % [vc2iPay.x, vc2iPay.y]]
		arrBag[intI][5].text = "Takes %s" % CargoItem.units_text(objOrder.resItem.intUnits)
		arrBag[intI][5].visible = objOrder.resItem.intUnits > 1
		arrBag[intI][3].text = "Going" if bolHeading else "Go"
		arrBag[intI][3].disabled = bolHeading
		_point(arrBag[intI][4], objOrder)
	var strWhy: String = nodDelivery.why_not()
	var bolSees: bool = strWhy == "" or nodDelivery.objKit.sees_orders()
	nodWaitingTitle.visible = bolSees
	nodWaitingTitle.text = ("Waiting for you" if strWhy == "" else "Waiting at the pizza place") if not nodDelivery.arrOffers.is_empty() else "Waiting for orders to come in..."
	for intI: int in range(arrWaiting.size()):
		var bolThere: bool = bolSees and intI < nodDelivery.arrOffers.size()
		arrWaiting[intI][0].visible = bolThere
		if bolThere:
			var objOffer: DeliveryOrder = nodDelivery.arrOffers[intI]
			arrWaiting[intI][3].disabled = strWhy != "" or not nodDelivery.has_room(objOffer.resItem.intUnits)
			arrWaiting[intI][1].text = objOffer.objAddress.strAddress if objOffer.resItem.intUnits == 1 else "%s: %s, %s" % [objOffer.objAddress.strAddress, objOffer.resItem.strName, CargoItem.units_text(objOffer.resItem.intUnits)]
			var strNote: String = "" if objOffer.strNote == "" else "! %s" % objOffer.strNote
			arrWaiting[intI][2].text = "%s  ·  %d cr  ·  %s  ·  %s" % [CityWaypoint.metres_text(objOffer.fltRoad), objOffer.intPay,
				DeliveryOrder.time_text(objOffer.fltLimit), CityFactions.STR_NAMES[CityFactions.of_people(objOffer.objAddress.intPeople)]]
			if objOffer.fltBonusTimes > 0.0:
				arrWaiting[intI][2].text = "%s  ·  %d cr  ·  %s" % [CityWaypoint.metres_text(objOffer.fltRoad), objOffer.intPay, strNote]
				strNote = "+ %d cr if in time and pizza %.0f%%" % [roundi(float(objOffer.intPay) * objOffer.fltBonusTimes), objOffer.fltPerfect]
			arrWaiting[intI][5].text = strNote
			arrWaiting[intI][5].visible = strNote != ""
			_point(arrWaiting[intI][4], objOffer)
	nodNote.visible = strWhy != ""
	nodNote.text = strWhy
	var bolHome: bool = nodHome.objHome != null
	if bolHome and not nodDelivery.at_counter():
		nodNote.text += " (%s away)" % CityWaypoint.metres_text(nodHome.distance())
	nodGoHome.visible = bolHome and not nodDelivery.at_counter()
	nodGoHome.disabled = nodWaypoint.target() == nodHome.objHome


## The rough way to an order from the pizza place. Only there: further off it would be the wrong way to ride.
func _point(nodArrow: DirectionArrow, objOrder: DeliveryOrder) -> void:
	nodArrow.visible = nodDelivery.at_counter() and nodHome.objHome != null
	if nodArrow.visible:
		nodArrow.point(objOrder.objAddress.fltX - nodHome.objHome.fltX, objOrder.objAddress.fltZ - nodHome.objHome.fltZ)


func _go(intWhich: int) -> void:
	if nodDelivery.arrOrders[intWhich] != null:
		nodWaypoint.go_to(nodDelivery.arrOrders[intWhich].objAddress)
		refresh()


func _take(intWhich: int) -> void:
	if intWhich < nodDelivery.arrOffers.size():
		nodDelivery.take(nodDelivery.arrOffers[intWhich])
		refresh()
