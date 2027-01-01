class_name StartScreen
extends Control
## The start of a shift, with the game paused: pick a vehicle, then one of its loadouts, and go. The
## ones from last time are picked already, so one press starts. "Configure" changes what the loadout
## has fitted (box, engine part, gadget), and buys them; "Trinkets" is where you
## put on what you wear (CourierTrinkets). The coupe and those after it are shown from the side
## (StripesPreview); for the coupe, the wedge, the big van and the 4WD van a button changes their stripes, and for one from a mission
## whose colours it is in, once its faction and their rival have both trusted you. A vehicle you
## don't have yet shows what it costs. Yours from the vehicle editor that are for sale come right after the bicycle. What is yours is in CourierKit. World opens it when a game begins, and after the break (BreakScreen).
##
## The one picked has a star before its name. Over them is where you start (ShiftBases): City Pizzas, or Desert Pizzas once that is open.

## The vehicle to start on; its loadout is CourierKit.dicPicked.
signal start_pressed(intVehicle: int)
## Bought or changed something: World saves.
signal kit_changed
signal back_pressed

const COL_SOFT: Color = Color(0.68, 0.7, 0.82)
const FLT_LEFT: float = 380.0
const FLT_RIGHT: float = 710.0
const STR_PICKED: String = "* "
## As wide as STR_PICKED, for the others.
const STR_NOT_PICKED: String = "   "
## How you go, by CityPlayer.Mode, for the start button. The rest are in PlayerVehicles, here and below.
const STR_ON: Array[String] = ["on foot", "on the bicycle", "on the hoverbike", "in the car", "with the jetski", "in the microlight",
	"in the coupe", "in the wedge", "in the big van", "in the 4WD van"]
## What each is good for, by CityPlayer.Mode, "" for the ones that need no words.
const STR_GOOD_FOR: Array[String] = ["", "", "", "", "", "", "A quicker car.", "The fastest car, with little room.",
	"Slower, with plenty of room.", "Off-road: hills, kerbs and floods."]
const STR_STAYS: String = "The box stays with you all shift."
const FLT_LIST: float = 414.0
## The list on the right while configuring, or picking trinkets.
const FLT_LONG_LIST: float = 392.0

var objKit: CourierKit
var nodDelivery: CityDelivery
var nodHome: CityHome
## The vehicle looked at: maybe not one of yours.
var intShown: int = CityPlayer.Mode.BICYCLE
var bolConfiguring: bool = false
var bolTrinkets: bool = false
var bolAfterBreak: bool = false
var strShift: String = ""
## Where you start (ShiftBases.Base).
var intBase: int = ShiftBases.Base.CITY

var nodTitle: Label
var nodMoney: Label
var dicBases: Dictionary[int, Button] = {}
var dicVehicles: Dictionary[int, Button] = {}
var nodName: Label
var nodAbout: Label
var nodBuy: Button
var arrLoadouts: Array[Button] = []
var nodConfigure: Button
var nodPreview: StripesPreview
var nodStripes: Button
## Whose colours a vehicle from a mission is in.
var nodPaint: Button
## One for each of LoadoutSettings.arrBoxes.
var arrBoxRows: Array[Button] = []
## By place (VehicleUpgrade.Place): its heading, "nothing", and one for each of LoadoutSettings.arrUpgrades that goes there.
var arrPlaceTitles: Array[Label] = []
var arrNothing: Array[Button] = []
var dicUpgradeRows: Dictionary[String, Button] = {}
## What is fitted, and buying it, in a list that scrolls; and the same for the trinkets, by id.
var nodFitting: ScrollContainer
var nodWearing: ScrollContainer
var dicTrinketRows: Dictionary[String, Button] = {}
var nodTrinkets: Button
var nodNoTrinkets: Label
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
	var nodWhere: HBoxContainer = HBoxContainer.new()
	nodWhere.add_theme_constant_override("separation", 12)
	nodColumn.add_child(nodWhere)
	var nodAsk: Label = Ui.text("Where you start", 22)
	nodAsk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nodWhere.add_child(nodAsk)
	for intWhich: int in ShiftBases.ARR_SHOWN:
		dicBases[intWhich] = _choice(nodWhere, _pick_base.bind(intWhich), 56.0)
		dicBases[intWhich].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dicBases[intWhich].clip_text = true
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
	for intWhich: int in CityPlayer.vehicles():
		if intWhich == CityPlayer.Mode.LENT:
			continue
		dicVehicles[intWhich] = _choice(nodList, _show_vehicle.bind(intWhich), 60.0)
		dicVehicles[intWhich].clip_text = true # Yours can have any name.
	nodTrinkets = _choice(nodLeft, _open_trinkets, 60.0)
	var nodRight: VBoxContainer = _side(nodSides, FLT_RIGHT)
	# The same height whatever is shown, so that nothing jumps about.
	nodRight.custom_minimum_size.y = 524.0
	nodName = Ui.text("", 26)
	nodName.clip_text = true
	nodRight.add_child(nodName)
	nodAbout = Ui.text("", 18)
	nodAbout.add_theme_color_override("font_color", COL_SOFT)
	nodAbout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nodAbout.custom_minimum_size.x = FLT_RIGHT
	nodRight.add_child(nodAbout)
	nodPreview = StripesPreview.new()
	nodRight.add_child(nodPreview)
	nodBuy = Ui.button("", _buy_vehicle, 56.0)
	nodBuy.clip_text = true
	nodRight.add_child(nodBuy)
	for intI: int in range(objKit.resSettings.intLoadouts):
		arrLoadouts.append(_choice(nodRight, _pick_loadout.bind(intI), 46.0))
	nodStripes = _choice(nodRight, _next_stripes, 46.0)
	nodPaint = _choice(nodRight, _next_paint, 46.0)
	_make_fitting(nodRight)
	_make_wearing(nodRight)
	nodConfigure = Ui.button("", _press_configure, 46.0)
	nodRight.add_child(nodConfigure)
	nodGo = Ui.button("", _go, 62.0)
	nodColumn.add_child(nodGo)
	nodBack = Ui.button("", func() -> void: back_pressed.emit(), 46.0)
	nodColumn.add_child(nodBack)
	hide()


func _list(nodParent: Control) -> ScrollContainer:
	var nodScroll: ScrollContainer = ScrollContainer.new()
	nodScroll.custom_minimum_size = Vector2(FLT_RIGHT, FLT_LONG_LIST)
	nodScroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nodScroll.follow_focus = true
	nodParent.add_child(nodScroll)
	var nodRows: VBoxContainer = VBoxContainer.new()
	nodRows.name = "Rows"
	nodRows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodRows.add_theme_constant_override("separation", 6)
	nodScroll.add_child(nodRows)
	return nodScroll


func _make_fitting(nodParent: Control) -> void:
	nodFitting = _list(nodParent)
	var nodRows: Control = nodFitting.get_node("Rows") as Control
	nodRows.add_child(Ui.text("Pizza box", 20))
	for resBox: PizzaBox in objKit.resSettings.arrBoxes:
		arrBoxRows.append(_choice(nodRows, _press_box.bind(resBox), 60.0 if resBox.intPeople >= 0 else 46.0))
	for intPlace: int in range(VehicleUpgrade.STR_PLACES.size()):
		arrPlaceTitles.append(Ui.text(VehicleUpgrade.STR_PLACES[intPlace], 20))
		nodRows.add_child(arrPlaceTitles[intPlace])
		arrNothing.append(_choice(nodRows, _press_upgrade.bind(intPlace, null), 40.0))
		for resUpgrade: VehicleUpgrade in objKit.resSettings.arrUpgrades:
			if resUpgrade.intPlace == intPlace:
				dicUpgradeRows[resUpgrade.strId] = _choice(nodRows, _press_upgrade.bind(intPlace, resUpgrade), 60.0)


func _make_wearing(nodParent: Control) -> void:
	nodWearing = _list(nodParent)
	var nodRows: Control = nodWearing.get_node("Rows") as Control
	nodNoTrinkets = Ui.text("None yet. Now and then someone sends an odd request to your phone\nwhile you are out: do it well and you get one.", 18)
	nodRows.add_child(nodNoTrinkets)
	for strId: String in objKit.objTrinkets.resSettings.all_ids():
		dicTrinketRows[strId] = _choice(nodRows, _press_trinket.bind(strId), 80.0)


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
	bolTrinkets = false
	intShown = objKit.last_vehicle()
	intBase = nodHome.intBase
	nodTitle.text = "%s  ·  %s" % [strNewShift, strHours]
	nodBack.text = "Back" if bolFromBreak else "Back to title"
	_refresh()
	show()
	nodGo.grab_focus.call_deferred()


func _process(_fltDelta: float) -> void:
	if visible:
		_name_bases()
		_name_go()


# ---------------------------------------------------------------- what it shows

func _refresh() -> void:
	nodMoney.text = "You have %d credits%s" % [nodDelivery.intCredits, "  ·  everything is lent to you (Options)" if objKit.has_all() else ""]
	for intWhich: int in dicVehicles:
		dicVehicles[intWhich].text = "%s%s\n%s%s" % [STR_PICKED if intWhich == intShown and not bolTrinkets else STR_NOT_PICKED, _title_of(intWhich), STR_NOT_PICKED, _state_of(intWhich)]
	nodTrinkets.text = "%sTrinkets\n%s%s" % [STR_PICKED if bolTrinkets else STR_NOT_PICKED, STR_NOT_PICKED, "Wearing: %s" % objKit.objTrinkets.worn_text()]
	nodTrinkets.clip_text = true
	_refresh_trinkets()
	var bolMine: bool = objKit.owns(intShown)
	var intPrice: int = objKit.price(intShown)
	nodName.text = "Loadout for the %s" % CityPlayer.name_of(intShown) if bolMine else _title_of(intShown)
	nodAbout.text = _about(bolMine)
	nodAbout.visible = not bolConfiguring
	if bolTrinkets:
		nodName.text = "Trinkets: wearing %d of %d" % [objKit.objTrinkets.worn().size(), objKit.objTrinkets.resSettings.intWorn]
		nodAbout.text = "Each helps you with some and costs you with others."
	nodBuy.visible = not bolMine and intPrice >= 0 and not bolTrinkets
	nodBuy.disabled = nodDelivery.intCredits < intPrice
	nodBuy.text = "Buy the %s: %d credits" % [CityPlayer.name_of(intShown), intPrice]
	var intStripes: int = objKit.stripes(intShown)
	# A whole model of yours keeps its looks.
	var bolStriped: bool = CityPlayer.DIC_STRIPED.has(intShown) and not bolConfiguring and not bolTrinkets and not ModelOverride.has_override(OwnModels.player_id(intShown))
	nodPreview.visible = bolStriped or (PlayerVehicles.has(intShown) and not bolConfiguring and not bolTrinkets and not ModelOverride.has_override(OwnModels.player_id(intShown)))
	if nodPreview.visible:
		var intPaint: int = -1 if bolStriped else objKit.livery(intShown)
		nodPreview.open(intShown, intStripes if bolStriped else maxi(PlayerModels.painted(intShown, intPaint).intStripes, 0), intPaint)
	nodStripes.visible = bolStriped and bolMine
	nodStripes.text = "%sStripes %d of %d:  %s, %s" % [STR_NOT_PICKED, intStripes + 1, CarStripes.STR_NAMES.size(), CarStripes.STR_NAMES[intStripes], CarStripes.STR_SHAPES[intStripes]]
	_name_paint(bolMine)
	var intPicked: int = objKit.dicPicked[intShown]
	for intI: int in range(arrLoadouts.size()):
		var resIn: PizzaBox = objKit.box_in(intShown, intI)
		arrLoadouts[intI].visible = bolMine and not bolConfiguring and not bolTrinkets
		arrLoadouts[intI].text = "%sLoadout %d:  %s%s" % [STR_PICKED if intI == intPicked else STR_NOT_PICKED, intI + 1, resIn.strName, _fitted_text(intI, resIn)]
	nodFitting.visible = bolMine and bolConfiguring
	nodConfigure.visible = bolMine or bolTrinkets
	nodConfigure.text = "Done" if bolConfiguring or bolTrinkets else "Configure loadout %d" % (intPicked + 1)
	for intI: int in range(arrBoxRows.size()):
		_name_box(arrBoxRows[intI], objKit.resSettings.arrBoxes[intI], bolMine and bolConfiguring)
	_name_upgrades(bolMine and bolConfiguring)
	_name_go()


## Whose colours it is in, and the button for the next; or what it takes to change them.
func _name_paint(bolMine: bool) -> void:
	var intFrom: int = objKit.giver(intShown)
	nodPaint.visible = bolMine and intFrom >= 0 and not CityPlayer.DIC_STRIPED.has(intShown) and not bolConfiguring and not bolTrinkets \
		and (OwnModels.takes_paint(intShown) or not ModelOverride.has_override(OwnModels.player_id(intShown)))
	if not nodPaint.visible:
		return
	var arrCan: Array[int] = objKit.paints(intShown)
	nodPaint.disabled = arrCan.size() < 2
	if arrCan.is_empty():
		var arrWho: Array[String] = []
		for intFaction: int in [intFrom, CityFactions.ARR_RIVALS[intFrom]]:
			if not objKit.arrOpened.has(intFaction):
				arrWho.append(CityFactions.STR_NAMES[intFaction])
		nodPaint.text = "%sRepaint it: once the %s trust you%s" % [STR_NOT_PICKED, " and the ".join(arrWho), " too" if arrWho.size() == 1 else ""]
		return
	var intNow: int = objKit.livery(intShown)
	if OwnModels.takes_paint(intShown): # Your own model has no stripes or patterns, only the paint.
		nodPaint.text = "%sPaint %d of %d:  %s, %s" % [STR_NOT_PICKED, arrCan.find(intNow) + 1, arrCan.size(), CityFactions.STR_NAMES[intNow],
			KitColours.words(TrinketLooks.ARR_CLOTH[intNow]).get_slice(",", 0).to_lower()]
		return
	nodPaint.text = "%sPaint %d of %d:  %s, %s" % [STR_NOT_PICKED, arrCan.find(intNow) + 1, arrCan.size(), CityFactions.STR_NAMES[intNow],
		CarStripes.STR_SHAPES[CarStripes.of_faction(intNow)] if PlayerVehicles.has(intShown) else TrinketLooks.STR_PATTERNS[intNow]]


## What a loadout has besides its box, or how much the box holds if that is all.
func _fitted_text(intLoadout: int, resIn: PizzaBox) -> String:
	var strOut: String = ""
	for intPlace: int in range(VehicleUpgrade.STR_PLACES.size()):
		var resFitted: VehicleUpgrade = objKit.upgrade_in(intShown, intLoadout, intPlace)
		if resFitted != null:
			strOut += ", %s" % resFitted.strName.to_lower()
	return strOut if strOut != "" else ", %s" % resIn.about(objKit.resSettings.room_on(intShown, resIn))


func _name_upgrades(bolShown: bool) -> void:
	if not bolShown:
		return
	for intPlace: int in range(VehicleUpgrade.STR_PLACES.size()):
		var resIn: VehicleUpgrade = objKit.upgrade_in(intShown, objKit.dicPicked[intShown], intPlace)
		var bolAny: bool = false
		for resUpgrade: VehicleUpgrade in objKit.resSettings.arrUpgrades:
			if resUpgrade.intPlace != intPlace:
				continue
			var nodRow: Button = dicUpgradeRows[resUpgrade.strId]
			nodRow.visible = resUpgrade.fits(intShown)
			bolAny = bolAny or nodRow.visible
			nodRow.disabled = not objKit.owns_upgrade(resUpgrade) and (not objKit.is_open(resUpgrade.intPeople) or nodDelivery.intCredits < resUpgrade.intPrice)
			nodRow.text = "%s%s:  %s\n%s%s" % [STR_PICKED if resUpgrade == resIn else STR_NOT_PICKED, _do_text(resUpgrade == resIn, objKit.owns_upgrade(resUpgrade), resUpgrade.intPeople, resUpgrade.intPrice),
				resUpgrade.strName, STR_NOT_PICKED, resUpgrade.strAbout.format({"key": GameSettings.prompt_text("city_gadget")})]
		arrPlaceTitles[intPlace].visible = bolAny
		arrNothing[intPlace].visible = bolAny
		arrNothing[intPlace].text = "%sNothing" % (STR_PICKED if resIn == null else STR_NOT_PICKED)


## "Fitted", "Fit", "Buy for 300 credits and fit", or whose trust it takes.
func _do_text(bolFitted: bool, bolOwned: bool, intPeople: int, intPrice: int) -> String:
	if bolFitted:
		return "Fitted"
	if bolOwned:
		return "Fit"
	if not objKit.is_open(intPeople):
		return "%s: once the %s trust you" % [CityPeople.STR_NAMES[intPeople], CityFactions.STR_NAMES[CityFactions.of_people(intPeople)]]
	return "Buy for %d credits and fit" % intPrice


func _refresh_trinkets() -> void:
	nodWearing.visible = bolTrinkets
	if not bolTrinkets:
		return
	var objTrinkets: CourierTrinkets = objKit.objTrinkets
	var arrOwned: Array[String] = objTrinkets.owned()
	var arrWorn: Array[String] = objTrinkets.worn()
	nodNoTrinkets.visible = arrOwned.is_empty()
	for strId: String in dicTrinketRows:
		var bolWorn: bool = arrWorn.has(strId)
		dicTrinketRows[strId].visible = arrOwned.has(strId)
		dicTrinketRows[strId].disabled = not bolWorn and not objTrinkets.can_wear(strId)
		dicTrinketRows[strId].text = "%s%s:  %s\n%s+ %s\n%s- %s" % [STR_PICKED if bolWorn else STR_NOT_PICKED, "Wearing" if bolWorn else "Wear", objTrinkets.name_of(strId),
			STR_NOT_PICKED, objTrinkets.resSettings.by_id(strId).strPro, STR_NOT_PICKED, objTrinkets.con_of(strId)]


static func _title_of(intWhich: int) -> String:
	return CityPlayer.title_of(intWhich)


func _state_of(intWhich: int) -> String:
	if objKit.owns(intWhich):
		return "Yours, for nearby deliveries" if intWhich == CityPlayer.Mode.BICYCLE else "Lent to you" if not objKit.arrVehicles.has(intWhich) else "Yours"
	if objKit.price(intWhich) < 0:
		return "Not yours yet: has to be earned"
	return "%s: %d credits" % ["Your design" if PlayerVehicles.is_own(intWhich) else "Not yours yet", objKit.price(intWhich)]


func _about(bolMine: bool) -> String:
	var strRoom: String = " Carries %s; a pizza is 1.%s" % [CargoItem.units_text(objKit.resSettings.carries(intShown)), _goods_text()]
	return ("%s%s\n%s" % [PlayerVehicles.good_for(intShown) if PlayerVehicles.has(intShown) else STR_GOOD_FOR[intShown], strRoom, _terms(bolMine)]).strip_edges()


## The larger orders there are for a vehicle with this much room.
func _goods_text() -> String:
	var intRoom: int = objKit.resSettings.room_on(intShown, objKit.box_in(intShown, objKit.dicPicked[intShown]))
	var arrNames: Array[String] = []
	for resEach: CargoItem in nodDelivery.arrGoods:
		if resEach.fits(intRoom):
			arrNames.append(resEach.strNames)
	return " Also gets orders for %s." % ", ".join(arrNames) if not arrNames.is_empty() else ""


## Whose it is, and where its orders come from.
func _terms(bolMine: bool) -> String:
	if not bolMine:
		if objKit.price(intShown) < 0:
			return "It isn't for sale. %s." % objKit.how_to_get(intShown)
		var strFree: String = "\nOr for nothing: %s." % objKit.dicHow[intShown] if objKit.dicHow.has(intShown) else ""
		return ("Deliveries all over town, not only nearby. Once bought it is yours for good." if nodDelivery.intCredits >= objKit.price(intShown) \
			else "Deliveries all over town, not only nearby. You need %d more credits." % (objKit.price(intShown) - nodDelivery.intCredits)) + strFree
	if intShown == CityPlayer.Mode.JETSKI:
		if intBase == ShiftBases.Base.DESERT:
			return "There is no water out in the desert."
		return "You start on foot: call it with your phone once you are at the water."
	if intBase == ShiftBases.Base.DESERT:
		return "Orders come from the homesteads round the parlor. %s" % STR_STAYS if intShown == CityPlayer.Mode.BICYCLE \
			else "Orders come from homesteads and truck stops, some of them far down the highway. Mind your fuel. %s" % STR_STAYS
	if intShown == CityPlayer.Mode.BICYCLE:
		return "Orders come from up to %s away. The box stays with you all shift." % CityWaypoint.metres_text(objKit.resSettings.fltBicycleReach)
	return "Orders come from all over town. The box stays with you all shift."


func _name_box(nodRow: Button, resBox: PizzaBox, bolShown: bool) -> void:
	nodRow.visible = bolShown
	if not bolShown:
		return
	var bolFitted: bool = objKit.box_in(intShown, objKit.dicPicked[intShown]) == resBox
	var strGap: String = ", " if resBox.intPeople < 0 else "\n" + STR_NOT_PICKED
	nodRow.text = "%s%s:  %s%s%s" % [STR_PICKED if bolFitted else STR_NOT_PICKED, _do_text(bolFitted, objKit.owns_box(resBox), resBox.intPeople, resBox.intPrice), resBox.strName, strGap, resBox.about(objKit.resSettings.room_on(intShown, resBox))]
	nodRow.disabled = not objKit.owns_box(resBox) and (not objKit.is_open(resBox.intPeople) or nodDelivery.intCredits < resBox.intPrice)


## Why you can't start there, or "".
func _why_not_base(intWhich: int) -> String:
	if intWhich == ShiftBases.Base.DESERT and not CityDesert.has_desert(nodDelivery.objLayout.objRegion.resPreset):
		return "This map has no desert"
	if intWhich == ShiftBases.Base.DESERT and not nodDelivery.objLayout.objHighways.enabled():
		return "Needs the highways, which are off in this city"
	if not objKit.has_all() and not nodHome.objBases.opened(intWhich):
		return ShiftBases.STR_HOW[intWhich]
	if intWhich != ShiftBases.Base.CITY and nodHome.arrDoors[intWhich] == null:
		return "No pizza place out there" if nodHome.bolDesertSearched else "Finding the way there..."
	if intWhich != nodHome.intBase and nodDelivery.carried() > 0:
		return "First deliver what you still carry"
	return ""


func _name_bases() -> void:
	for intWhich: int in dicBases:
		var strWhy: String = _why_not_base(intWhich)
		dicBases[intWhich].disabled = strWhy != "" and intWhich != intBase
		dicBases[intWhich].text = "%s%s\n%s%s" % [STR_PICKED if intWhich == intBase else STR_NOT_PICKED, ShiftBases.STR_NAMES[intWhich], STR_NOT_PICKED,
			strWhy if dicBases[intWhich].disabled else ShiftBases.STR_ABOUT[intWhich]]


func _pick_base(intWhich: int) -> void:
	if _why_not_base(intWhich) == "":
		intBase = intWhich
	_refresh()


func _name_go() -> void:
	var bolMine: bool = objKit.owns(intShown)
	var bolDry: bool = intBase == ShiftBases.Base.DESERT and intShown == CityPlayer.Mode.JETSKI
	nodGo.disabled = not bolMine or not nodHome.bolSearched or bolDry
	if not bolMine:
		nodGo.text = "Pick a vehicle that is yours to start"
	elif not nodHome.bolSearched:
		nodGo.text = "Finding your pizza place..."
	elif bolDry:
		nodGo.text = "No water for a jetski in the desert"
	else:
		nodGo.text = "Start %s" % (PlayerVehicles.aboard(intShown, CityPlayer.name_of(intShown)) if PlayerVehicles.has(intShown) else STR_ON[intShown])


# ---------------------------------------------------------------- the buttons

func _show_vehicle(intWhich: int) -> void:
	intShown = intWhich
	bolConfiguring = false
	bolTrinkets = false
	_refresh()


func _pick_loadout(intWhich: int) -> void:
	objKit.dicPicked[intShown] = intWhich
	_refresh()


func _next_stripes() -> void:
	objKit.dicStripes[intShown] = (objKit.stripes(intShown) + 1) % CarStripes.STR_NAMES.size()
	kit_changed.emit()
	_refresh()


func _next_paint() -> void:
	objKit.paint_next(intShown)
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


## Fits an engine part or a gadget (null: takes it out), buying it first if it isn't yours.
func _press_upgrade(intPlace: int, resUpgrade: VehicleUpgrade) -> void:
	if resUpgrade != null and not objKit.owns_upgrade(resUpgrade) and not objKit.buy_upgrade(resUpgrade, nodDelivery):
		return
	objKit.fit_upgrade(intShown, objKit.dicPicked[intShown], intPlace, resUpgrade)
	kit_changed.emit()
	_refresh()


func _open_trinkets() -> void:
	bolTrinkets = true
	bolConfiguring = false
	_refresh()


func _press_trinket(strId: String) -> void:
	if objKit.objTrinkets.toggle(strId):
		kit_changed.emit()
	_refresh()


## "Configure", or "Done" with that or with the trinkets.
func _press_configure() -> void:
	bolConfiguring = not bolConfiguring and not bolTrinkets
	bolTrinkets = false
	_refresh()


func _go() -> void:
	start_pressed.emit(intShown)


func _unhandled_input(evInput: InputEvent) -> void:
	if not visible or not evInput.is_action_pressed("city_pause"):
		return
	get_viewport().set_input_as_handled()
	if bolConfiguring or bolTrinkets:
		bolConfiguring = false
		bolTrinkets = false
		_refresh()
		nodConfigure.grab_focus()
	elif bolAfterBreak:
		back_pressed.emit()
