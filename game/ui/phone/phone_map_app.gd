class_name PhoneMapApp
extends PhoneApp
## The phone's map: the city with you, your vehicles and the deliveries on it. Click a delivery's
## number or any spot to be shown the way, Next for the next delivery or Home for your pizza place. The map itself is the world's CityMapView, drawn over
## nodScreen while this app is open. The button at the top shows or hides the minimap.

var nodMap: CityMapView
var nodWaypoint: CityWaypoint
var nodDelivery: CityDelivery
var nodHome: CityHome
var nodScreen: Control
var nodWhere: Label
var nodFar: Label
var nodClear: Button
var nodNext: Button
var nodGoHome: Button


func setup(nodMapIn: CityMapView, nodWaypointIn: CityWaypoint, nodDeliveryIn: CityDelivery, nodHomeIn: CityHome) -> void:
	strName = "Map"
	nodMap = nodMapIn
	nodWaypoint = nodWaypointIn
	nodDelivery = nodDeliveryIn
	nodHome = nodHomeIn


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	nodScreen = Control.new()
	nodScreen.name = "Screen"
	nodScreen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodScreen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(nodScreen)
	nodWhere = CityPhone.line("", 18)
	add_child(nodWhere)
	nodFar = CityPhone.line("", 15)
	add_child(nodFar)
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 6)
	add_child(nodRow)
	nodRow.add_child(CityPhone.button("−", func() -> void: nodMap.zoom_by(1.0 / 1.5)))
	nodRow.add_child(CityPhone.button("+", func() -> void: nodMap.zoom_by(1.5)))
	nodRow.add_child(CityPhone.button("Me", nodMap.centre_on_you))
	nodNext = CityPhone.button("Next", _next_delivery)
	nodRow.add_child(nodNext)
	nodGoHome = CityPhone.button("Home", func() -> void:
		nodHome.go_home()
		refresh())
	nodRow.add_child(nodGoHome)
	nodClear = CityPhone.button("Clear", func() -> void:
		nodWaypoint.clear()
		refresh())
	nodRow.add_child(nodClear)
	nodHeader = CityPhone.button("", _switch_minimap)
	_name_minimap()


## Shows where something in the news is, with some of the city round it.
func show_event(objEvent: NewsEvent) -> void:
	nodMap.centre_on(objEvent.fltX, objEvent.fltZ, 700.0 if objEvent.arrCells.size() < 2 else 1700.0)


func _switch_minimap() -> void:
	GameSettings.bolMinimap = not GameSettings.bolMinimap
	GameSettings.save_settings()
	_name_minimap()


func _name_minimap() -> void:
	nodHeader.text = "Minimap: %s" % ("on" if GameSettings.bolMinimap else "off")


func opened() -> void:
	nodMap.open_on(nodScreen)


func closed() -> void:
	nodMap.close_on()


func refresh() -> void:
	var objTarget: CityAddresses.Address = nodWaypoint.target()
	nodClear.disabled = objTarget == null
	nodGoHome.disabled = nodHome.objHome == null or objTarget == nodHome.objHome
	nodNext.disabled = _next_index() < 0
	if objTarget == null:
		nodWhere.text = "No waypoint"
		nodFar.text = "Click a number (a delivery) or any spot"
		return
	var intJob: int = nodDelivery.doors().find(objTarget)
	if objTarget == nodHome.objHome:
		nodWhere.text = "%s: %s" % [nodHome.label(), objTarget.strAddress]
		nodFar.text = nodWaypoint.distance_text()
		return
	nodWhere.text = objTarget.strAddress if intJob < 0 else "%d: %s" % [intJob + 1, objTarget.strAddress]
	nodFar.text = nodWaypoint.distance_text()
	if objTarget.strDistrict != "":
		nodFar.text += "  ·  " + objTarget.strDistrict


## The delivery after the one you are heading for, by its number; -1 if there is no other.
func _next_index() -> int:
	var arrDoors: Array[CityAddresses.Address] = nodDelivery.doors()
	var intCount: int = arrDoors.size()
	var intNow: int = arrDoors.find(nodWaypoint.target()) if nodWaypoint.target() != null else -1
	for intStep: int in range(1, intCount + 1):
		var intI: int = (intNow + intStep) % intCount
		if intI != intNow and arrDoors[intI] != null:
			return intI
	return -1


func _next_delivery() -> void:
	var intI: int = _next_index()
	if intI >= 0:
		nodWaypoint.go_to(nodDelivery.doors()[intI])
		refresh()
