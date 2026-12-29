class_name StartScreen
extends Control
## The start of a shift, with the game paused: pick a vehicle, then one of its loadouts, and go. The
## ones from last time are picked already, so one press starts. "Configure" changes what the loadout
## has fitted, and buys boxes. The coupe and those after it are shown from the side
## (StripesPreview); for the coupe, the wedge, the big van and the 4WD van a button changes their stripes. A vehicle you don't have yet shows what it costs.
## What is yours is in CourierKit. World opens it when a game begins, and after the break (BreakScreen).
##
## The one picked has a star before its name.

## The vehicle to start on; its loadout is CourierKit.dicPicked.
signal start_pressed(intVehicle: int)
## Bought or changed something: World saves.
signal kit_changed
signal back_pressed

const COL_SOFT: Color = Color(0.68, 0.7, 0.82)
const FLT_LEFT: float = 380.0
const FLT_RIGHT: float = 640.0
const STR_PICKED: String = "* "
## As wide as STR_PICKED, for the others.
const STR_NOT_PICKED: String = "   "
## How you go, by CityPlayer.Mode, for the start button. The rest are in PlayerVehicles, here and below.
const STR_ON: Array[String] = ["on foot", "on the bicycle", "on the hoverbike", "in the car", "with the jetski", "in the microlight",
	"in the coupe", "in the wedge", "in the big van", "in the 4WD van"]
## What each is good for, by CityPlayer.Mode, "" for the ones that need no words.
const STR_GOOD_FOR: Array[String] = ["", "", "", "", "", "", "A quicker car.", "The fastest car, with little room.",
	"Slower, with the most room.", "Off-road: hills, kerbs and floods."]
const FLT_LIST: float = 480.0

var objKit: CourierKit
var nodDelivery: CityDelivery
var nodHome: CityHome
## The vehicle looked at: maybe not one of yours.
var intShown: int = CityPlayer.Mode.BICYCLE
var bolConfiguring: bool = false
var bolAfterBreak: bool = false
var strShift: String = ""

var nodTitle: Label
var nodMoney: Label
var dicVehicles: Dictionary[int, Button] = {}
var nodName: Label
var nodAbout: Label
var nodBuy: Button
var arrLoadouts: Array[Button] = []
var nodConfigure: Button
var nodPreview: StripesPreview
var nodStripes: Button
## One for each of LoadoutSettings.arrBoxes.
var arrBoxRows: Array[Button] = []
var nodGo: Button
var nodBack: Button


func setup(objNewKit: CourierKit, nodDeliveryIn: CityDelivery, nodHomeIn: CityHome) -> void:
	objKit = objNewKit
	nodDelivery = nodDeliveryIn
	nodHome = nodHomeIn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Ui.theme()
	var nodShade: ColorRect = ColorRect.new()
	nodShade.color = Color(0.02, 0.0, 0.05, 0.5)
	add_child(nodShade)
	nodShade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var nodColumn: VBoxContainer = Ui.card(self, 0.92).get_child(0) as VBoxContainer
	nodTitle = Ui.title("", 40)
	nodColumn.add_child(nodTitle)
	nodMoney = Ui.text("", 22)
	nodMoney.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodColumn.add_child(nodMoney)
	var nodSides: HBoxContainer = HBoxContainer.new()
	nodSides.add_theme_constant_override("separation", 36)
	nodColumn.add_child(nodSides)
	var nodLeft: VBoxContainer = _side(nodSides, FLT_LEFT)
	nodLeft.add_child(Ui.text("Vehicle", 26))
	var nodScroll: ScrollContainer = ScrollContainer.new()
	nodScroll.custom_minimum_size = Vector2(FLT_LEFT, FLT_LIST)
	nodScroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nodScroll.follow_focus = true
	nodLeft.add_child(nodScroll)
	var nodList: VBoxContainer = VBoxContainer.new()
	nodList.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodList.add_theme_constant_override("separation", 6)
	nodScroll.add_child(nodList)
	for intWhich: int in CityPlayer.ARR_VEHICLES:
		dicVehicles[intWhich] = _choice(nodList, _show_vehicle.bind(intWhich), 60.0)
	var nodRight: VBoxContainer = _side(nodSides, FLT_RIGHT)
	# The same height whatever is shown, so that nothing jumps about.
	nodRight.custom_minimum_size.y = 524.0
	nodName = Ui.text("", 26)
	nodRight.add_child(nodName)
	nodAbout = Ui.text("", 18)
	nodAbout.add_theme_color_override("font_color", COL_SOFT)
	nodRight.add_child(nodAbout)
	nodPreview = StripesPreview.new()
	nodRight.add_child(nodPreview)
	nodBuy = Ui.button("", _buy_vehicle, 56.0)
	nodRight.add_child(nodBuy)
	for intI: int in range(objKit.resSettings.intLoadouts):
		arrLoadouts.append(_choice(nodRight, _pick_loadout.bind(intI), 46.0))
	nodStripes = _choice(nodRight, _next_stripes, 46.0)
	nodConfigure = Ui.button("", func() -> void:
		bolConfiguring = not bolConfiguring
		_refresh(), 46.0)
	nodRight.add_child(nodConfigure)
	for resBox: PizzaBox in objKit.resSettings.arrBoxes:
		arrBoxRows.append(_choice(nodRight, _press_box.bind(resBox), 46.0))
	nodGo = Ui.button("", _go, 62.0)
	nodColumn.add_child(nodGo)
	nodBack = Ui.button("", func() -> void: back_pressed.emit(), 46.0)
	nodColumn.add_child(nodBack)
	hide()


func _side(nodParent: Control, fltWide: float) -> VBoxContainer:
	var nodSide: VBoxContainer = VBoxContainer.new()
	nodSide.add_theme_constant_override("separation", 8)
	nodSide.custom_minimum_size = Vector2(fltWide, 0.0)
	nodParent.add_child(nodSide)
	return nodSide


func _choice(nodParent: Control, cbOnPress: Callable, fltHigh: float) -> Button:
	var nodButton: Button = Ui.button("", cbOnPress, fltHigh)
	nodButton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	nodButton.add_theme_font_size_override("font_size", 19)
	nodParent.add_child(nodButton)
	return nodButton


## Shows it for the shift about to begin. strNewShift: "Shift 2 of 3", strHours: "12:00 am to 3:00 am".
func open(strNewShift: String, strHours: String, bolFromBreak: bool) -> void:
	strShift = strNewShift
	bolAfterBreak = bolFromBreak
	bolConfiguring = false
	intShown = objKit.last_vehicle()
	nodTitle.text = "%s  ·  %s" % [strNewShift, strHours]
	nodBack.text = "Back" if bolFromBreak else "Back to title"
	_refresh()
	show()
	nodGo.grab_focus.call_deferred()


func _process(_fltDelta: float) -> void:
	if visible:
		_name_go()


# ---------------------------------------------------------------- what it shows

func _refresh() -> void:
	nodMoney.text = "You have %d credits%s" % [nodDelivery.intCredits, "  ·  all vehicles and boxes are lent to you (Options)" if objKit.has_all() else ""]
	for intWhich: int in dicVehicles:
		dicVehicles[intWhich].text = "%s%s\n%s%s" % [STR_PICKED if intWhich == intShown else STR_NOT_PICKED, _title_of(intWhich), STR_NOT_PICKED, _state_of(intWhich)]
	var bolMine: bool = objKit.owns(intShown)
	var intPrice: int = objKit.price(intShown)
	nodName.text = "Loadout for the %s" % CityPlayer.STR_NAMES[intShown] if bolMine else _title_of(intShown)
	nodAbout.text = _about(bolMine)
	nodBuy.visible = not bolMine and intPrice >= 0
	nodBuy.disabled = nodDelivery.intCredits < intPrice
	nodBuy.text = "Buy the %s: %d credits" % [CityPlayer.STR_NAMES[intShown], intPrice]
	var intStripes: int = objKit.stripes(intShown)
	# A whole model of yours keeps its looks.
	var bolStriped: bool = CityPlayer.DIC_STRIPED.has(intShown) and not bolConfiguring and not ModelOverride.has_override(OwnModels.STR_PLAYER_IDS[intShown])
	nodPreview.visible = bolStriped or (PlayerVehicles.has(intShown) and not bolConfiguring and not ModelOverride.has_override(OwnModels.STR_PLAYER_IDS[intShown]))
	if nodPreview.visible:
		nodPreview.open(intShown, intStripes if bolStriped else 0)
	nodStripes.visible = bolStriped and bolMine
	nodStripes.text = "%sStripes %d of %d:  %s, %s" % [STR_NOT_PICKED, intStripes + 1, CarStripes.STR_NAMES.size(), CarStripes.STR_NAMES[intStripes], CarStripes.STR_SHAPES[intStripes]]
	var intPicked: int = objKit.dicPicked[intShown]
	for intI: int in range(arrLoadouts.size()):
		var resIn: PizzaBox = objKit.box_in(intShown, intI)
		arrLoadouts[intI].visible = bolMine
		arrLoadouts[intI].text = "%sLoadout %d:  %s, %s" % [STR_PICKED if intI == intPicked else STR_NOT_PICKED, intI + 1, resIn.strName, resIn.about(objKit.resSettings.extra(intShown))]
	nodConfigure.visible = bolMine
	nodConfigure.text = "Done" if bolConfiguring else "Configure loadout %d" % (intPicked + 1)
	for intI: int in range(arrBoxRows.size()):
		_name_box(arrBoxRows[intI], objKit.resSettings.arrBoxes[intI], bolMine and bolConfiguring)
	_name_go()


static func _title_of(intWhich: int) -> String:
	return CityPlayer.title_of(intWhich)


func _state_of(intWhich: int) -> String:
	if objKit.owns(intWhich):
		return "Yours, for nearby deliveries" if intWhich == CityPlayer.Mode.BICYCLE else "Lent to you" if not objKit.arrVehicles.has(intWhich) else "Yours"
	if objKit.price(intWhich) < 0:
		return "Not yours yet: has to be earned"
	return "Not yours yet: %d credits" % objKit.price(intWhich)


func _about(bolMine: bool) -> String:
	var intExtra: int = objKit.resSettings.extra(intShown)
	var strRoom: String = " Room for %d %s than the box holds." % [absi(intExtra), "more" if intExtra > 0 else "fewer"] if intExtra != 0 else ""
	return ("%s%s\n%s" % [PlayerVehicles.good_for(intShown) if PlayerVehicles.has(intShown) else STR_GOOD_FOR[intShown], strRoom, _terms(bolMine)]).strip_edges()


## Whose it is, and where its orders come from.
func _terms(bolMine: bool) -> String:
	if not bolMine:
		if objKit.price(intShown) < 0:
			return "It isn't for sale: it has to be earned."
		return "Deliveries all over town, not only nearby. Once bought it is yours for good." if nodDelivery.intCredits >= objKit.price(intShown) \
			else "Deliveries all over town, not only nearby. You need %d more credits." % (objKit.price(intShown) - nodDelivery.intCredits)
	if intShown == CityPlayer.Mode.JETSKI:
		return "You start on foot: call it with your phone once you are at the water."
	if intShown == CityPlayer.Mode.BICYCLE:
		return "Orders come from up to %s away. The box stays with you all shift." % CityWaypoint.metres_text(objKit.resSettings.fltBicycleReach)
	return "Orders come from all over town. The box stays with you all shift."


func _name_box(nodRow: Button, resBox: PizzaBox, bolShown: bool) -> void:
	nodRow.visible = bolShown
	if not bolShown:
		return
	var bolFitted: bool = objKit.box_in(intShown, objKit.dicPicked[intShown]) == resBox
	var strDo: String = "Fit"
	if bolFitted:
		strDo = "Fitted"
	elif not objKit.owns_box(resBox):
		strDo = "Buy for %d credits and fit" % resBox.intPrice
	nodRow.text = "%s%s:  %s, %s" % [STR_PICKED if bolFitted else STR_NOT_PICKED, strDo, resBox.strName, resBox.about(objKit.resSettings.extra(intShown))]
	nodRow.disabled = not objKit.owns_box(resBox) and nodDelivery.intCredits < resBox.intPrice


func _name_go() -> void:
	var bolMine: bool = objKit.owns(intShown)
	nodGo.disabled = not bolMine or not nodHome.bolSearched
	if not bolMine:
		nodGo.text = "Pick a vehicle that is yours to start"
	elif not nodHome.bolSearched:
		nodGo.text = "Finding your pizza place..."
	else:
		nodGo.text = "Start %s" % (PlayerVehicles.aboard(intShown, CityPlayer.STR_NAMES[intShown]) if PlayerVehicles.has(intShown) else STR_ON[intShown])


# ---------------------------------------------------------------- the buttons

func _show_vehicle(intWhich: int) -> void:
	intShown = intWhich
	bolConfiguring = false
	_refresh()


func _pick_loadout(intWhich: int) -> void:
	objKit.dicPicked[intShown] = intWhich
	_refresh()


func _next_stripes() -> void:
	objKit.dicStripes[intShown] = (objKit.stripes(intShown) + 1) % CarStripes.STR_NAMES.size()
	kit_changed.emit()
	_refresh()


func _buy_vehicle() -> void:
	if objKit.buy_vehicle(intShown, nodDelivery):
		objKit.intVehicle = intShown
		kit_changed.emit()
	_refresh()
	nodGo.grab_focus() # The button pressed has gone.


## Fits a box to the loadout picked, buying it first if it isn't yours.
func _press_box(resBox: PizzaBox) -> void:
	if not objKit.owns_box(resBox) and not objKit.buy_box(resBox, nodDelivery):
		return
	objKit.fit(intShown, objKit.dicPicked[intShown], resBox)
	kit_changed.emit()
	_refresh()


func _go() -> void:
	start_pressed.emit(intShown)


func _unhandled_input(evInput: InputEvent) -> void:
	if not visible or not evInput.is_action_pressed("city_pause"):
		return
	get_viewport().set_input_as_handled()
	if bolConfiguring:
		bolConfiguring = false
		_refresh()
		nodConfigure.grab_focus()
	elif bolAfterBreak:
		back_pressed.emit()
