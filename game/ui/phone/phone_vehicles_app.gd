class_name PhoneVehiclesApp
extends PhoneApp
## The phone's vehicles: each with its fuel and damage, and a button to bring it to you. One that
## can't come is greyed out, with the reason under its name (CityPlayer.why_not).
##
## At the top, the garage you are at, with what it charges and buttons to fill up and repair the vehicle you
## are on (GarageService); anywhere else, the way to the nearest garage and to the cheapest.

const FLT_ROW: float = 58.0
## Up to this far away a vehicle that has come is "here", metres.
const FLT_NEARBY: float = 16.0

var nodPlayer: CityPlayer
var nodWear: VehicleWear
var nodGarages: GarageService
var nodWaypoint: CityWaypoint
var nodHome: CityHome
## By CityPlayer.Mode.
var dicButtons: Dictionary[int, Button] = {}
var dicNames: Dictionary[int, Label] = {}
var dicNotes: Dictionary[int, Label] = {}
var dicCards: Dictionary[int, PanelContainer] = {}
var nodPlace: Label
var nodTerms: Label
var nodFuel: Button
var nodRepair: Button
var nodBar: ProgressBar
var nodNear: Button
var nodCheap: Button


func setup(nodPlayerIn: CityPlayer, nodWearIn: VehicleWear, nodGaragesIn: GarageService, nodWaypointIn: CityWaypoint, nodHomeIn: CityHome) -> void:
	strName = "Vehicles"
	nodPlayer = nodPlayerIn
	nodWear = nodWearIn
	nodGarages = nodGaragesIn
	nodWaypoint = nodWaypointIn
	nodHome = nodHomeIn


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	_make_garage_card()
	var nodScroll: ScrollContainer = ScrollContainer.new()
	nodScroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodScroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nodScroll.follow_focus = true
	add_child(nodScroll)
	var nodList: VBoxContainer = VBoxContainer.new()
	nodList.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodList.add_theme_constant_override("separation", 6)
	nodScroll.add_child(nodList)
	for intWhich: int in CityPlayer.vehicles():
		var nodRow: HBoxContainer = HBoxContainer.new()
		nodRow.add_theme_constant_override("separation", 10)
		dicCards[intWhich] = _card(nodList, FLT_ROW)
		dicCards[intWhich].add_child(nodRow)
		var nodWords: VBoxContainer = VBoxContainer.new()
		nodWords.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nodWords.alignment = BoxContainer.ALIGNMENT_CENTER
		nodWords.add_theme_constant_override("separation", 0)
		nodRow.add_child(nodWords)
		var nodName: Label = CityPhone.line("", 18)
		nodWords.add_child(nodName)
		dicNames[intWhich] = nodName
		var nodNote: Label = CityPhone.line("", 14)
		nodWords.add_child(nodNote)
		dicNotes[intWhich] = nodNote
		var nodButton: Button = CityPhone.button("Bring", _bring.bind(intWhich))
		nodButton.custom_minimum_size = Vector2(84.0, 40.0)
		nodButton.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		nodButton.size_flags_horizontal = Control.SIZE_SHRINK_END
		nodRow.add_child(nodButton)
		dicButtons[intWhich] = nodButton


func _card(nodInto: Control, fltHigh: float) -> PanelContainer:
	var nodCard: PanelContainer = PanelContainer.new()
	nodCard.add_theme_stylebox_override("panel", CityPhone.box(Color(1.0, 1.0, 1.0, 0.06), Color.TRANSPARENT, 12.0))
	nodCard.custom_minimum_size = Vector2(0.0, fltHigh)
	nodCard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodInto.add_child(nodCard)
	return nodCard


func _make_garage_card() -> void:
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.add_theme_constant_override("separation", 4)
	_card(self, 0.0).add_child(nodColumn)
	nodPlace = CityPhone.line("", 18)
	nodColumn.add_child(nodPlace)
	nodTerms = CityPhone.line("", 14)
	nodColumn.add_child(nodTerms)
	nodFuel = _small("", _press.bind(GarageService.Job.FUEL))
	nodColumn.add_child(nodFuel)
	nodRepair = _small("", _press.bind(GarageService.Job.REPAIR))
	nodColumn.add_child(nodRepair)
	nodBar = ProgressBar.new()
	nodBar.max_value = 1.0
	nodBar.step = 0.001
	nodBar.show_percentage = false
	nodBar.custom_minimum_size = Vector2(0.0, 12.0)
	nodBar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodColumn.add_child(nodBar)
	nodNear = _small("", func() -> void: _go(false))
	nodColumn.add_child(nodNear)
	nodCheap = _small("", func() -> void: _go(true))
	nodColumn.add_child(nodCheap)


static func _small(strText: String, cbOnPress: Callable) -> Button:
	var nodButton: Button = CityPhone.button(strText, cbOnPress)
	nodButton.custom_minimum_size = Vector2(0.0, 38.0)
	nodButton.add_theme_font_size_override("font_size", 16)
	nodButton.clip_text = true
	return nodButton


func refresh() -> void:
	if nodGarages.objHere != null:
		_refresh_here()
	else:
		_refresh_away()
	for intWhich: int in dicButtons:
		# The cyberpunk ones are only listed once you have them, or the list would be mostly those you haven't. One to earn is.
		dicCards[intWhich].visible = nodPlayer.owns(intWhich) or not (PlayerVehicles.has(intWhich) or intWhich == CityPlayer.Mode.LENT) or nodPlayer.objKit.dicHow.has(intWhich)
		if not dicCards[intWhich].visible:
			continue
		var strWhy: String = nodPlayer.why_not(intWhich)
		dicButtons[intWhich].disabled = strWhy != ""
		var fltFar: float = nodPlayer.vehicle_distance(intWhich)
		var strWhere: String = strWhy
		if strWhy == "":
			strWhere = "Ready" if is_nan(fltFar) else "%s away" % CityWaypoint.metres_text(fltFar)
		dicNames[intWhich].text = "%s  ·  %s" % [CityPlayer.title_of(intWhich), strWhere]
		dicNotes[intWhich].text = _state_text(intWhich) if nodPlayer.owns(intWhich) else nodPlayer.objKit.how_to_get(intWhich)


## "fuel 62%, damage 12%".
func _state_text(intWhich: int) -> String:
	var strFuel: String = "fuel %s, " % nodWear.fuel_text(intWhich) if VehicleWear.has_engine(intWhich) else ""
	return "%sdamage %.0f%%" % [strFuel, nodWear.damage(intWhich)]


func _refresh_here() -> void:
	var objHere: GarageService.Stop = nodGarages.objHere
	var objFactions: CityFactions = nodGarages.objFactions
	nodPlace.text = "%s  ·  %d credits" % [objHere.title(), nodGarages.nodDelivery.intCredits]
	nodTerms.text = "%s (%s): %s, %s" % [objFactions.word(objHere.intFaction), CityFactions.signed(objFactions.arrStanding[objHere.intFaction]),
		objFactions.price_text(objHere.intFaction), objFactions.time_text(objHere.intFaction)]
	nodTerms.visible = true
	var intVehicle: int = nodGarages.vehicle()
	var strWhich: String = "" if intVehicle == CityPlayer.Mode.FOOT else " " + CityPlayer.name_of(intVehicle)
	_name_job(nodFuel, GarageService.Job.FUEL, "Fill up" + strWhich)
	_name_job(nodRepair, GarageService.Job.REPAIR, "Repair" + strWhich)
	nodBar.visible = nodGarages.intJob != GarageService.Job.NONE
	nodBar.value = nodGarages.progress()
	nodNear.visible = false
	nodCheap.visible = false


func _name_job(nodButton: Button, intWhich: int, strDo: String) -> void:
	nodButton.visible = true
	var strWhy: String = nodGarages.why_not(intWhich)
	nodButton.disabled = strWhy != ""
	if nodGarages.intJob == intWhich:
		nodButton.text = "Stop  (%d credits, %.0f s to go)" % [nodGarages.price(intWhich), ceilf(nodGarages.seconds(intWhich))]
	elif strWhy != "":
		nodButton.text = "%s: %s" % [strDo, strWhy]
	else:
		nodButton.text = "%s: %d credits, %.0f s" % [strDo, nodGarages.price(intWhich), ceilf(nodGarages.seconds(intWhich))]


func _refresh_away() -> void:
	for nodPart: Control in [nodTerms, nodFuel, nodRepair, nodBar]:
		nodPart.visible = false
	nodPlace.text = "Fuel and repairs  ·  %d credits" % nodGarages.nodDelivery.intCredits
	var arrNear: Array[GarageService.Stop] = nodGarages.nearest()
	nodNear.visible = true
	nodNear.disabled = false
	if arrNear.is_empty() and nodGarages.wants_water():
		nodNear.text = "No water garage near here"
		nodNear.disabled = true
		nodCheap.visible = false
		return
	if arrNear.is_empty():
		# The home district always has one, or near enough.
		nodNear.text = "Way to the garage by the pizza place"
		nodNear.disabled = nodHome.objHome == null
		nodCheap.visible = false
		return
	nodNear.text = "Nearest: %s" % _garage_text(arrNear[0])
	var objCheap: GarageService.Stop = nodGarages.cheapest()
	nodCheap.visible = objCheap != arrNear[0]
	if nodCheap.visible:
		nodCheap.text = "Cheapest: %s" % _garage_text(objCheap)


func _garage_text(objStop: GarageService.Stop) -> String:
	return "%s, %s, %s" % [objStop.title() if objStop.bolPad else GarageService.STR_WHOSE[objStop.intFaction], CityWaypoint.metres_text(nodGarages.distance(objStop)),
		nodGarages.objFactions.price_text(objStop.intFaction)]


func _press(intWhich: int) -> void:
	if nodGarages.intJob == intWhich:
		nodGarages.stop_job()
	else:
		nodGarages.start_job(intWhich)
	refresh()


func _go(bolCheapest: bool) -> void:
	var arrNear: Array[GarageService.Stop] = nodGarages.nearest()
	if arrNear.is_empty():
		nodHome.go_home()
		return
	var objStop: GarageService.Stop = nodGarages.cheapest() if bolCheapest else arrNear[0]
	nodWaypoint.go_to_spot(objStop.fltX, objStop.fltZ, objStop.title())
	nodPlayer.say("The way to the %s is on your map" % objStop.title(), 4.0)


func _bring(intWhich: int) -> void:
	if nodPlayer.bring_vehicle(intWhich):
		var fltFar: float = nodPlayer.vehicle_distance(intWhich)
		if fltFar > FLT_NEARBY: # The microlight waits on a road.
			nodPlayer.say("Your %s is %s away" % [CityPlayer.name_of(intWhich), CityWaypoint.metres_text(fltFar)])
		else:
			nodPlayer.say("Your %s is here" % CityPlayer.name_of(intWhich))
	refresh()
