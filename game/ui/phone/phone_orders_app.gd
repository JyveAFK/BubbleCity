class_name PhoneOrdersApp
extends PhoneApp
## The phone's orders: the ones you carry, with the time left, the pizza and what they pay now, and a
## Go button that sets the way there; and at your pizza place the ones waiting, with a Take button.
## The list scrolls when the news brings more orders than usual. Away from it, how far it is and the way back. The orders themselves are CityDelivery's.

const FLT_ROW: float = 62.0

var nodDelivery: CityDelivery
var nodWaypoint: CityWaypoint
var nodHome: CityHome
var nodList: VBoxContainer
var nodCredits: Label
var nodBagTitle: Label
var nodWaitingTitle: Label
var nodNote: Label
var nodGoHome: Button
## Each row: [card, first line, second line, button].
var arrBag: Array[Array] = []
var arrWaiting: Array[Array] = []


func setup(nodDeliveryIn: CityDelivery, nodWaypointIn: CityWaypoint, nodHomeIn: CityHome) -> void:
	strName = "Orders"
	nodDelivery = nodDeliveryIn
	nodWaypoint = nodWaypointIn
	nodHome = nodHomeIn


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
	nodBagTitle = CityPhone.line("", 15)
	nodList.add_child(nodBagTitle)
	for intI: int in range(nodDelivery.objKit.resSettings.most_carry()):
		arrBag.append(_row("Go", _go.bind(intI)))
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


func _row(strButton: String, cbOnPress: Callable) -> Array:
	var nodCard: PanelContainer = PanelContainer.new()
	nodCard.add_theme_stylebox_override("panel", CityPhone.box(Color(1.0, 1.0, 1.0, 0.06), Color.TRANSPARENT, 12.0))
	nodCard.custom_minimum_size = Vector2(0.0, FLT_ROW)
	nodCard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodList.add_child(nodCard)
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 8)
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
	var nodButton: Button = CityPhone.button(strButton, cbOnPress)
	nodButton.custom_minimum_size = Vector2(74.0, 42.0)
	nodButton.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nodButton.size_flags_horizontal = Control.SIZE_SHRINK_END
	nodRow.add_child(nodButton)
	return [nodCard, nodFirst, nodSecond, nodButton]


func refresh() -> void:
	var resNumbers: DeliverySettings = nodDelivery.resSettings
	nodCredits.text = "%d credits  ·  %d this shift" % [nodDelivery.intCredits, nodDelivery.intShiftCredits]
	nodBagTitle.text = "%s: you carry %d of %d" % [nodDelivery.objKit.resBox.strName, nodDelivery.carried(), nodDelivery.room()]
	for intI: int in range(arrBag.size()):
		var objOrder: DeliveryOrder = nodDelivery.arrOrders[intI] if intI < nodDelivery.arrOrders.size() else null
		arrBag[intI][0].visible = objOrder != null
		if objOrder == null:
			continue
		var bolHeading: bool = nodWaypoint.target() == objOrder.objAddress
		var vc2iPay: Vector2i = resNumbers.pay_now(objOrder)
		arrBag[intI][1].text = "%d: %s" % [intI + 1, objOrder.objAddress.strAddress]
		arrBag[intI][2].text = "%s  ·  pizza %.0f%%  ·  %s" % [objOrder.left_text(), objOrder.fltQuality,
			"%d cr" % vc2iPay.x if vc2iPay.y == 0 else "%d + %d cr" % [vc2iPay.x, vc2iPay.y]]
		arrBag[intI][3].text = "Going" if bolHeading else "Go"
		arrBag[intI][3].disabled = bolHeading
	var strWhy: String = nodDelivery.why_not()
	nodWaitingTitle.visible = strWhy == ""
	nodWaitingTitle.text = "Waiting for you" if not nodDelivery.arrOffers.is_empty() else "Waiting for orders to come in..."
	for intI: int in range(arrWaiting.size()):
		var bolThere: bool = strWhy == "" and intI < nodDelivery.arrOffers.size()
		arrWaiting[intI][0].visible = bolThere
		if bolThere:
			var objOffer: DeliveryOrder = nodDelivery.arrOffers[intI]
			arrWaiting[intI][1].text = objOffer.objAddress.strAddress if objOffer.fltBonusTimes <= 0.0 else "! %s: %s" % [objOffer.strNote, objOffer.objAddress.strAddress]
			arrWaiting[intI][2].text = "%s  ·  %d cr  ·  %s  ·  %s" % [CityWaypoint.metres_text(objOffer.fltRoad), objOffer.intPay,
				DeliveryOrder.time_text(objOffer.fltLimit), CityFactions.STR_NAMES[CityFactions.of_people(objOffer.objAddress.intPeople)]]
			if objOffer.fltBonusTimes > 0.0:
				arrWaiting[intI][2].text = "%s  ·  %d cr, + %d if in time and %.0f%%" % [CityWaypoint.metres_text(objOffer.fltRoad), objOffer.intPay,
					roundi(float(objOffer.intPay) * objOffer.fltBonusTimes), objOffer.fltPerfect]
			elif objOffer.strNote != "":
				arrWaiting[intI][2].text += "  ·  ! %s" % objOffer.strNote
	nodNote.visible = strWhy != ""
	nodNote.text = strWhy
	var bolHome: bool = nodHome.objHome != null
	if bolHome and not nodDelivery.at_counter():
		nodNote.text += " (%s away)" % CityWaypoint.metres_text(nodHome.distance())
	nodGoHome.visible = bolHome and not nodDelivery.at_counter()
	nodGoHome.disabled = nodWaypoint.target() == nodHome.objHome


func _go(intWhich: int) -> void:
	if nodDelivery.arrOrders[intWhich] != null:
		nodWaypoint.go_to(nodDelivery.arrOrders[intWhich].objAddress)
		refresh()


func _take(intWhich: int) -> void:
	if intWhich < nodDelivery.arrOffers.size():
		nodDelivery.take(nodDelivery.arrOffers[intWhich])
		refresh()
