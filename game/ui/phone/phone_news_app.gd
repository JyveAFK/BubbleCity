class_name PhoneNewsApp
extends PhoneApp
## The phone's news: a card for each event that is on or about to be, with when, what it means, what it means
## for you, and a button that shows it on the map. Its button on the phone counts them. With World.bolDebugTools
## on there is a button for every kind of event at the bottom, to start one by hand.

var nodNews: CityNews
var nodDelivery: CityDelivery
var nodGarages: GarageService
var nodWear: VehicleWear
var bolTools: bool = false
## Opens the map at an event: called with the NewsEvent.
var cbShow: Callable
var nodList: VBoxContainer
var nodQuiet: Label
## The cards up now: event -> [card, "ON NOW" line, "For you" line].
var dicCards: Dictionary[NewsEvent, Array] = {}


func setup(nodNewsIn: CityNews, nodDeliveryIn: CityDelivery, nodGaragesIn: GarageService, nodWearIn: VehicleWear, cbShowIn: Callable, bolToolsIn: bool) -> void:
	strName = "News"
	nodNews = nodNewsIn
	nodDelivery = nodDeliveryIn
	nodGarages = nodGaragesIn
	nodWear = nodWearIn
	cbShow = cbShowIn
	bolTools = bolToolsIn


func tab_text() -> String:
	var intCount: int = nodNews.shown().size()
	return strName if intCount == 0 else "%s (%d)" % [strName, intCount]


func _ready() -> void:
	var nodScroll: ScrollContainer = ScrollContainer.new()
	nodScroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodScroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(nodScroll)
	var nodAll: VBoxContainer = VBoxContainer.new()
	nodAll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodAll.add_theme_constant_override("separation", 10)
	nodScroll.add_child(nodAll)
	nodQuiet = _words("Nothing in the news. A quiet night so far.", 17)
	nodAll.add_child(nodQuiet)
	nodList = VBoxContainer.new()
	nodList.add_theme_constant_override("separation", 10)
	nodAll.add_child(nodList)
	if not bolTools:
		return
	nodAll.add_child(_words("Debug: start one by hand", 14))
	var nodGrid: GridContainer = GridContainer.new()
	nodGrid.columns = 2
	nodAll.add_child(nodGrid)
	for resKind: NewsKind in nodNews.resSettings.arrKinds:
		var nodStart: Button = CityPhone.button(resKind.strShort, nodNews.start_now.bind(resKind))
		nodStart.add_theme_font_size_override("font_size", 14)
		nodGrid.add_child(nodStart)
	nodGrid.add_child(CityPhone.button("End all", func() -> void:
		for objEvent: NewsEvent in nodNews.shown():
			nodNews.stop(objEvent)))


static func _words(strText: String, intSize: int) -> Label:
	var nodLabel: Label = Ui.text(strText, intSize)
	nodLabel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nodLabel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return nodLabel


func refresh() -> void:
	var arrShown: Array[NewsEvent] = nodNews.shown()
	nodQuiet.visible = arrShown.is_empty()
	for objEvent: NewsEvent in dicCards.keys():
		if not arrShown.has(objEvent):
			dicCards[objEvent][0].queue_free()
			dicCards.erase(objEvent)
	for objEvent: NewsEvent in arrShown:
		if not dicCards.has(objEvent):
			dicCards[objEvent] = _card(objEvent)
		var arrCard: Array = dicCards[objEvent]
		arrCard[1].text = "%s  ·  %s" % ["ON NOW" if objEvent.is_on() else "HAPPENING SOON", nodNews.when_text(objEvent)]
		var strYou: String = for_you(objEvent)
		arrCard[2].visible = strYou != ""
		arrCard[2].text = "For you: " + strYou


func _card(objEvent: NewsEvent) -> Array:
	var nodCard: PanelContainer = PanelContainer.new()
	var resFace: StyleBoxFlat = CityPhone.box(Color(1.0, 1.0, 1.0, 0.07), NewsMapMarks.COL_NEWS, 12.0)
	resFace.border_width_left = 4
	resFace.set_content_margin_all(12.0)
	nodCard.add_theme_stylebox_override("panel", resFace)
	nodCard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodList.add_child(nodCard)
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.add_theme_constant_override("separation", 6)
	nodCard.add_child(nodColumn)
	var nodWhen: Label = _words("", 14)
	nodColumn.add_child(nodWhen)
	nodColumn.add_child(_words(objEvent.title(), 20))
	nodColumn.add_child(_words(objEvent.what(), 16))
	var nodYou: Label = _words("", 16)
	nodColumn.add_child(nodYou)
	if objEvent.has_place():
		nodColumn.add_child(CityPhone.button("Show on map", func() -> void: cbShow.call(objEvent)))
	return [nodCard, nodWhen, nodYou]


## What it means for you just now, or "".
func for_you(objEvent: NewsEvent) -> String:
	var resKind: NewsKind = objEvent.resKind
	if resKind.bolCritic:
		return _critic_text(objEvent)
	if resKind.fltFuel != 1.0:
		var strFuel: String = ""
		var intMode: int = nodGarages.nodPlayer.intMode
		if VehicleWear.has_engine(intMode):
			strFuel = "your tank is %.0f%% full" % (nodWear.fuel(intMode) * 100.0)
		for objStop: GarageService.Stop in nodGarages.nearest():
			if not nodNews.is_dry(objStop.fltX, objStop.fltZ):
				return strFuel + ("; the" if strFuel != "" else "the") + " nearest garage with fuel is %s away." % CityWaypoint.metres_text(nodGarages.distance(objStop))
		return strFuel + "." if strFuel != "" else ""
	if resKind.fltDispute > 0.0:
		return _dispute_text(objEvent)
	if resKind.bolStrike:
		return "" if nodNews.objLayout.objSubway != null and nodNews.objLayout.objSubway.enabled() else "you weren't taking the subway anyway, but the roads are full."
	if resKind.bolRace:
		return "the route passes %s." % ("right here" if objEvent.distance(nodNews.nodOrigin.world_x(nodNews.nodCamera.global_position.x),
			nodNews.nodOrigin.world_z(nodNews.nodCamera.global_position.z)) < 60.0 else NewsLabel.where_text(nodNews, objEvent) + " from you")
	if resKind.is_city_wide():
		return "%d orders wait at your pizza place." % nodDelivery.arrOffers.size() if resKind.intOrders > 0 and objEvent.is_on() else ""
	if resKind.bolCloses:
		return "the way on your map goes round it." if objEvent.is_on() else "%s from you." % NewsLabel.where_text(nodNews, objEvent)
	var intIn: int = 0
	for objDoor: CityAddresses.Address in nodDelivery.doors():
		intIn += int(objDoor != null and objEvent.holds(objDoor.fltX, objDoor.fltZ))
	if nodDelivery.carried() == 0:
		return "you carry no orders now."
	return "%s of your %d order%s in this area." % ["none" if intIn == 0 else str(intIn), nodDelivery.carried(), " is" if nodDelivery.carried() == 1 else "s are" if intIn != 1 else "s is"]


func _dispute_text(objEvent: NewsEvent) -> String:
	var intTheirs: int = 0
	for objOrder: DeliveryOrder in nodDelivery.arrOrders:
		if objOrder != null and [objEvent.intFaction, objEvent.intRival].has(CityFactions.of_people(objOrder.objAddress.intPeople)):
			intTheirs += 1
	return "none of the orders you carry are for either." if intTheirs == 0 else "%d of the orders you carry %s for one of them." % [intTheirs, "is" if intTheirs == 1 else "are"]


func _critic_text(objEvent: NewsEvent) -> String:
	if not objEvent.is_on():
		return "the order comes in when it starts."
	for objOrder: DeliveryOrder in nodDelivery.arrOrders:
		if objOrder != null and objOrder.fltBonusTimes > 0.0:
			return "you carry the mystery order. The pizza is at %.0f%%." % objOrder.fltQuality
	for objOrder: DeliveryOrder in nodDelivery.arrOffers:
		if objOrder.fltBonusTimes > 0.0:
			return "the mystery order waits at your pizza place."
	return ""
