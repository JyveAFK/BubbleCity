class_name EditorPanel
extends PanelContainer
## The right-hand side of the vehicle editor (VehicleEditor): what is on the vehicle, and three tabs, for the vehicle, the chosen part and
## the colours. Colours are picked by name or from the picker, and always shown in words and as a number.

const STR_AS_IT_COMES: String = "As it comes"
const FLT_LABEL: float = 118.0

var nodEditor: VehicleEditor
## While the controls are being filled in: what they say then isn't a change.
var bolFilling: bool = false

var nodList: ItemList
## What each line of the list stands for.
var arrListed: Array[int] = []
var nodTabs: TabContainer
var nodName: LineEdit
var nodDrive: OptionButton
var nodHandling: OptionButton
var arrHandling: Array[VehicleHandling] = []
var nodLift: SpinBox
var nodForSale: CheckBox
var nodGoodFor: LineEdit
var nodTraffic: CheckBox
var nodEra: OptionButton
var nodWhere: OptionButton
var nodCommon: SpinBox
var nodWeight: SpinBox
var nodCarries: SpinBox
var nodCooling: SpinBox
var nodSize: Label
var nodRole: OptionButton
var nodFlies: Label
## What only shows for a flying craft, and what only for the rest.
var arrAir: Array[Control] = []
var arrGround: Array[Control] = []

var nodPart: Label
var nodCost: SpinBox
var nodFitting: VBoxContainer
var nodWheels: VBoxContainer
var nodMount: OptionButton
var nodBoth: CheckBox
var arrOffset: Array[SpinBox] = []
var arrTurn: Array[SpinBox] = []
var arrScale: Array[SpinBox] = []
var nodPartColour: Colour
var nodFrontWheel: OptionButton
var nodBackWheel: OptionButton
var arrWheels: Array[SpinBox] = []

var arrColours: Array[Colour] = []
var nodStripes: OptionButton


## A colour that may be left as it comes: names to pick from, a picker, and the colour in words.
class Colour:
	extends VBoxContainer

	var nodNames: OptionButton
	var nodPicker: ColorPickerButton
	var nodWords: Label
	## Called with whether it has a colour of its own, and which.
	var cbChanged: Callable
	var colNow: Color = Color.WHITE

	func _init(strLabel: String, cbOnChange: Callable) -> void:
		cbChanged = cbOnChange
		var arrNames: Array[String] = [EditorPanel.STR_AS_IT_COMES]
		arrNames.append_array(KitColours.DIC_NAMED.keys())
		arrNames.append("Another colour")
		nodNames = Ui.options(arrNames, 0, _on_name)
		add_child(EditorPanel.row(strLabel, nodNames, EditorPanel.FLT_LABEL))
		nodPicker = ColorPickerButton.new()
		nodPicker.custom_minimum_size = Vector2(64.0, 28.0)
		nodPicker.edit_alpha = false
		nodPicker.color_changed.connect(func(colPicked: Color) -> void: cbChanged.call(true, colPicked))
		nodWords = Ui.text("", 14)
		var nodRow: HBoxContainer = EditorPanel.row("", nodPicker, EditorPanel.FLT_LABEL)
		nodPicker.size_flags_horizontal = Control.SIZE_FILL
		nodRow.add_child(nodWords)
		add_child(nodRow)

	func _on_name(intLine: int) -> void:
		if intLine == 0:
			cbChanged.call(false, colNow)
		elif intLine <= KitColours.DIC_NAMED.size():
			cbChanged.call(true, KitColours.DIC_NAMED.values()[intLine - 1])
		else:
			cbChanged.call(true, colNow)
			nodPicker.get_popup().popup_centered()

	func fill(bolOwn: bool, colIn: Color) -> void:
		colNow = colIn
		nodPicker.color = colIn
		nodWords.text = KitColours.words(colIn) if bolOwn else "not changed"
		nodNames.selected = 0
		if bolOwn:
			nodNames.selected = KitColours.DIC_NAMED.size() + 1
			for intI: int in range(KitColours.DIC_NAMED.size()):
				if KitColours.DIC_NAMED.values()[intI].is_equal_approx(colIn):
					nodNames.selected = intI + 1


## A label and its control, smaller than the game's menus have them.
static func row(strLabel: String, nodControl: Control, fltLabelWidth: float) -> HBoxContainer:
	var nodRow: HBoxContainer = Ui.row(strLabel, nodControl, fltLabelWidth)
	if nodControl is OptionButton:
		# As wide as the panel, not as its longest line.
		(nodControl as OptionButton).fit_to_longest_item = false
		(nodControl as OptionButton).clip_text = true
	(nodRow.get_child(0) as Label).add_theme_font_size_override("font_size", 16)
	return nodRow


static func spin(fltLeast: float, fltMost: float, fltBy: float, strUnit: String) -> SpinBox:
	var nodSpin: SpinBox = SpinBox.new()
	nodSpin.min_value = fltLeast
	nodSpin.max_value = fltMost
	nodSpin.step = fltBy
	nodSpin.suffix = strUnit
	nodSpin.select_all_on_focus = true
	return nodSpin


func _ready() -> void:
	var nodColumn: VBoxContainer = VBoxContainer.new()
	add_child(nodColumn)
	nodColumn.add_child(Ui.text("On this vehicle", 18))
	nodList = ItemList.new()
	nodList.custom_minimum_size = Vector2(0.0, 220.0)
	nodList.item_selected.connect(func(intLine: int) -> void: nodEditor.choose(arrListed[intLine]))
	nodColumn.add_child(nodList)
	nodTabs = TabContainer.new()
	nodTabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodColumn.add_child(nodTabs)
	_make_vehicle(_tab("Vehicle"))
	_make_part(_tab("Part"))
	_make_colours(_tab("Colours"))


func _tab(strTitle: String) -> VBoxContainer:
	var nodScroll: ScrollContainer = ScrollContainer.new()
	nodScroll.name = strTitle
	nodScroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nodTabs.add_child(nodScroll)
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodColumn.add_theme_constant_override("separation", 8)
	nodScroll.add_child(nodColumn)
	return nodColumn


## Adds a labelled number that calls cbSet(value) and then makes it a step to undo.
func _number(nodColumn: VBoxContainer, strLabel: String, nodSpin: SpinBox, cbSet: Callable, bolMoves: bool = false) -> SpinBox:
	nodSpin.value_changed.connect(func(fltValue: float) -> void:
		if not bolFilling:
			cbSet.call(fltValue)
			nodEditor.changed(strLabel + str(nodEditor.nodView.intChosen), bolMoves))
	nodColumn.add_child(EditorPanel.row(strLabel, nodSpin, FLT_LABEL))
	return nodSpin


func _note(nodColumn: VBoxContainer, strText: String) -> Label:
	var nodNote: Label = Ui.text(strText, 14)
	nodNote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nodColumn.add_child(nodNote)
	return nodNote


func _make_vehicle(nodColumn: VBoxContainer) -> void:
	nodName = LineEdit.new()
	nodName.text_changed.connect(func(strText: String) -> void:
		nodEditor.resRecipe.strName = strText
		nodEditor.changed("name", true))
	nodColumn.add_child(EditorPanel.row("Name", nodName, FLT_LABEL))
	nodDrive = Ui.options(VehicleRecipe.STR_DRIVES, 0, func(intDrive: int) -> void:
		nodEditor.resRecipe.intDrive = intDrive as VehicleRecipe.Drive
		nodEditor.resRecipe.resHandling = null
		nodEditor.changed())
	nodColumn.add_child(EditorPanel.row("Driven as", nodDrive, FLT_LABEL))
	nodRole = Ui.options(FlyerRoles.names(), 0, func(intRole: int) -> void:
		nodEditor.resRecipe.intRole = intRole as FlyerRoles.Role
		nodEditor.changed())
	nodColumn.add_child(EditorPanel.row("Role", nodRole, FLT_LABEL))
	nodFlies = _note(nodColumn, "")
	arrAir = [nodRole.get_parent(), nodFlies]
	nodHandling = OptionButton.new()
	nodHandling.item_selected.connect(func(intLine: int) -> void:
		nodEditor.resRecipe.resHandling = arrHandling[intLine]
		nodEditor.changed())
	nodColumn.add_child(EditorPanel.row("Drives like", nodHandling, FLT_LABEL))
	nodLift = _number(nodColumn, "Raised by", spin(-1.0, 2.0, 0.01, "m"), func(fltValue: float) -> void: nodEditor.resRecipe.fltLift = fltValue)
	nodSize = _note(nodColumn, "")
	nodCarries = _number(nodColumn, "Carries", spin(1.0, 1000.0, 1.0, "units"), func(fltValue: float) -> void: nodEditor.resRecipe.intCarries = roundi(fltValue), true)
	_note(nodColumn, "A pizza is 1 unit. The big box adds a quarter.")
	nodCooling = _number(nodColumn, "Pizzas cool", spin(0.0, 2.0, 0.05, "times as fast"), func(fltValue: float) -> void: nodEditor.resRecipe.fltCooling = fltValue, true)
	var nodLine: HSeparator = HSeparator.new()
	nodColumn.add_child(nodLine)
	nodForSale = CheckBox.new()
	nodForSale.toggled.connect(func(bolOn: bool) -> void:
		if not bolFilling:
			nodEditor.resRecipe.bolForSale = bolOn
			nodEditor.changed("", true))
	nodColumn.add_child(nodForSale)
	nodGoodFor = LineEdit.new()
	nodGoodFor.placeholder_text = "Your own design."
	nodGoodFor.text_changed.connect(func(strText: String) -> void:
		nodEditor.resRecipe.strGoodFor = strText
		nodEditor.changed("good for", true))
	nodColumn.add_child(EditorPanel.row("Shop says", nodGoodFor, FLT_LABEL))
	var nodLineBelow: HSeparator = HSeparator.new()
	nodColumn.add_child(nodLineBelow)
	nodTraffic = CheckBox.new()
	nodTraffic.text = "In the city's traffic, once saved"
	nodTraffic.toggled.connect(func(bolOn: bool) -> void:
		if not bolFilling:
			nodEditor.resRecipe.bolInTraffic = bolOn
			nodEditor.changed("", true))
	nodColumn.add_child(nodTraffic)
	nodEra = Ui.options(VehicleRecipe.STR_ERAS, 0, func(intIndex: int) -> void:
		nodEditor.resRecipe.intEra = intIndex as VehicleRecipe.Era
		nodEditor.changed("", true))
	nodColumn.add_child(row("Looks", nodEra, FLT_LABEL))
	nodWhere = Ui.options(VehicleRecipe.STR_WHERES, 0, func(intIndex: int) -> void:
		nodEditor.resRecipe.intWhere = intIndex as VehicleRecipe.Where
		nodEditor.changed("", true))
	nodColumn.add_child(row("Drives", nodWhere, FLT_LABEL))
	nodCommon = _number(nodColumn, "How common", spin(0.0, 10.0, 0.05, "(saloon 5)"), func(fltValue: float) -> void: nodEditor.resRecipe.fltCommon = fltValue, true)
	nodWeight = _number(nodColumn, "Weight", spin(50.0, 500000.0, 10.0, "kg"), func(fltValue: float) -> void: nodEditor.resRecipe.fltWeight = fltValue, true)
	arrGround = [nodHandling.get_parent(), nodCooling.get_parent(), nodLine, nodForSale, nodGoodFor.get_parent(), nodLineBelow, nodTraffic, nodEra.get_parent(), nodWhere.get_parent(), nodCommon.get_parent()]


func _make_part(nodColumn: VBoxContainer) -> void:
	nodPart = Ui.text("", 20)
	nodColumn.add_child(nodPart)
	nodCost = spin(0.0, 1000000.0, 5.0, "credits each")
	nodCost.value_changed.connect(func(fltValue: float) -> void:
		if not bolFilling:
			nodEditor.set_cost(_chosen_part(), roundi(fltValue)))
	nodColumn.add_child(EditorPanel.row("Costs", nodCost, FLT_LABEL))
	_note(nodColumn, "The same on every vehicle that has it.")
	nodFitting = VBoxContainer.new()
	nodFitting.add_theme_constant_override("separation", 8)
	nodColumn.add_child(nodFitting)
	nodMount = OptionButton.new()
	nodMount.item_selected.connect(func(intLine: int) -> void:
		var resFitting: KitFitting = nodEditor.fitting()
		resFitting.strMount = nodMount.get_item_metadata(intLine)
		resFitting.vc3Offset = Vector3.ZERO
		nodEditor.changed())
	nodFitting.add_child(EditorPanel.row("Fixed on", nodMount, FLT_LABEL))
	nodBoth = CheckBox.new()
	nodBoth.text = "One on the other side too"
	nodBoth.toggled.connect(func(bolOn: bool) -> void:
		if not bolFilling:
			nodEditor.fitting().bolBothSides = bolOn
			nodEditor.changed())
	nodFitting.add_child(nodBoth)
	for intI: int in range(3):
		arrOffset.append(_number(nodFitting, ["Move right", "Move up", "Move back"][intI], spin(-60.0, 60.0, 0.01, "m"),
			func(fltValue: float) -> void: nodEditor.fitting().vc3Offset[intI] = fltValue, true))
	for intI: int in range(3):
		arrTurn.append(_number(nodFitting, ["Tip up", "Turn", "Lean"][intI], spin(-180.0, 180.0, 1.0, "°"),
			func(fltValue: float) -> void: nodEditor.fitting().vc3Turn[intI] = fltValue, true))
	var nodAll: HBoxContainer = HBoxContainer.new()
	for arrSize: Array in [["Smaller", 1.0 / 1.1], ["Bigger", 1.1], ["Own size", 0.0]]:
		nodAll.add_child(Ui.button(arrSize[0], func() -> void:
			var fltBy: float = arrSize[1]
			nodEditor.fitting().vc3Scale = Vector3.ONE if fltBy == 0.0 else (nodEditor.fitting().vc3Scale * fltBy).snappedf(0.01).clampf(0.05, 20.0)
			nodEditor.changed(arrSize[0], true)))
	nodFitting.add_child(EditorPanel.row("Size", nodAll, FLT_LABEL))
	for intI: int in range(3):
		arrScale.append(_number(nodFitting, ["Width", "Height", "Length"][intI], spin(0.05, 20.0, 0.01, "times"),
			func(fltValue: float) -> void: nodEditor.fitting().vc3Scale[intI] = fltValue, true))
	nodPartColour = Colour.new("Colour", func(bolOwn: bool, colPicked: Color) -> void:
		nodEditor.fitting().bolOwnColour = bolOwn
		nodEditor.fitting().colOwn = colPicked
		nodEditor.changed("part colour"))
	nodFitting.add_child(nodPartColour)
	var nodDo: HBoxContainer = HBoxContainer.new()
	nodDo.add_child(Ui.button("Another one", nodEditor.duplicate_part))
	nodDo.add_child(Ui.button("Remove", nodEditor.remove_part))
	nodFitting.add_child(nodDo)
	nodWheels = VBoxContainer.new()
	nodWheels.add_theme_constant_override("separation", 8)
	nodColumn.add_child(nodWheels)
	nodFrontWheel = OptionButton.new()
	nodFrontWheel.item_selected.connect(func(intLine: int) -> void:
		nodEditor.resRecipe.strWheel = nodFrontWheel.get_item_metadata(intLine)
		nodEditor.changed())
	nodWheels.add_child(EditorPanel.row("Wheels", nodFrontWheel, FLT_LABEL))
	nodBackWheel = OptionButton.new()
	nodBackWheel.item_selected.connect(func(intLine: int) -> void:
		nodEditor.resRecipe.strBackWheel = nodBackWheel.get_item_metadata(intLine)
		nodEditor.changed())
	nodWheels.add_child(EditorPanel.row("Back ones", nodBackWheel, FLT_LABEL))
	for arrSize: Array in [["Radius", "fltWheelRadius", 0.05], ["Width", "fltWheelWidth", 0.02], ["Back radius", "fltBackRadius", 0.0], ["Back width", "fltBackWidth", 0.0]]:
		arrWheels.append(_number(nodWheels, arrSize[0], spin(arrSize[2], 3.0, 0.01, "m"), func(fltValue: float) -> void: nodEditor.resRecipe.set(arrSize[1], fltValue)))
	_note(nodWheels, "Back radius and width: 0 is the same as the front.")


func _make_colours(nodColumn: VBoxContainer) -> void:
	for arrColour: Array in [["Paint", "bolOwnPaint", "colPaint"], ["Trim", "bolOwnTrim", "colTrim"], ["Headlights", "bolOwnLights", "colLights"], ["Wheel rims", "bolOwnRims", "colRims"],
			["Second colour", "bolOwnSecond", "colSecond"]]:
		var nodColour: Colour = Colour.new(arrColour[0], func(bolOwn: bool, colPicked: Color) -> void:
			nodEditor.resRecipe.set(arrColour[1], bolOwn)
			nodEditor.resRecipe.set(arrColour[2], colPicked)
			nodEditor.changed(arrColour[0]))
		arrColours.append(nodColour)
		nodColumn.add_child(nodColour)
	_note(nodColumn, "Paint as it comes is white, black or olive in the traffic. One part's colour is under Part. The second colour is on the cyberpunk bodies.")
	nodColumn.add_child(HSeparator.new())
	var arrStripes: Array[String] = ["As the traffic picks"]
	for intI: int in range(CarStripes.STR_NAMES.size()):
		arrStripes.append("%d %s: %s" % [intI, CarStripes.STR_NAMES[intI], CarStripes.STR_SHAPES[intI]])
	nodStripes = Ui.options(arrStripes, 0, func(intLine: int) -> void:
		nodEditor.resRecipe.intStripes = intLine - 1
		nodEditor.changed())
	nodColumn.add_child(EditorPanel.row("Stripes", nodStripes, FLT_LABEL))
	_note(nodColumn, "Stripes show on the car and van bodies, and on yours where they use the material Striped Paint.")


## Turns to the tab for the chosen part.
func show_part() -> void:
	nodTabs.current_tab = 1


## The chosen part's name as its cost is kept by.
func _chosen_part() -> String:
	match nodEditor.nodView.intChosen:
		EditorView.INT_BODY:
			return VehicleKit.STR_BODY + nodEditor.resRecipe.strBody
		EditorView.INT_WHEELS:
			return nodEditor.resRecipe.strWheel
	return nodEditor.fitting().strPart if nodEditor.fitting() != null else ""


## Fills everything in from the vehicle.
func refresh() -> void:
	bolFilling = true
	var resRecipe: VehicleRecipe = nodEditor.resRecipe
	_fill_list(resRecipe)
	if nodName.text != resRecipe.strName:
		nodName.text = resRecipe.strName
	nodDrive.selected = resRecipe.intDrive
	nodRole.selected = resRecipe.intRole
	nodFlies.text = "%s %s\nIt is for the traffic in the air, which isn't in the city yet." % [FlyerRoles.flies(resRecipe.intRole),
		"It may show weapons." if FlyerRoles.is_armed(resRecipe.intRole) else "No weapons, only empty mounting points."]
	for nodEach: Control in arrAir:
		nodEach.visible = nodEditor.is_flying()
	for nodEach: Control in arrGround:
		nodEach.visible = not nodEditor.is_flying()
	_fill_handling(resRecipe)
	nodLift.value = resRecipe.fltLift
	if not nodEditor.nodView.bolDragging:
		var vc3Size: Vector3 = VehicleKit.measure(resRecipe)
		nodSize.text = "%.2f m wide, %.2f m high, %.2f m long" % [vc3Size.x, vc3Size.y, vc3Size.z]
	var bolCar: bool = resRecipe.intDrive == VehicleRecipe.Drive.CAR
	_fill_shop(resRecipe)
	nodTraffic.disabled = not bolCar
	nodTraffic.text = "In the city's traffic, once saved" if bolCar else "Not for the traffic: only cars drive there"
	nodTraffic.button_pressed = resRecipe.bolInTraffic and bolCar
	nodEra.selected = resRecipe.intEra
	nodWhere.selected = resRecipe.intWhere
	nodCommon.value = resRecipe.fltCommon
	nodWeight.value = resRecipe.fltWeight
	nodCarries.value = resRecipe.carries()
	nodCooling.value = resRecipe.fltCooling
	_fill_part(resRecipe)
	arrColours[0].fill(resRecipe.bolOwnPaint, resRecipe.colPaint)
	arrColours[1].fill(resRecipe.bolOwnTrim, resRecipe.colTrim)
	arrColours[2].fill(resRecipe.bolOwnLights, resRecipe.colLights)
	arrColours[3].fill(resRecipe.bolOwnRims, resRecipe.colRims)
	arrColours[4].fill(resRecipe.bolOwnSecond, resRecipe.colSecond)
	nodStripes.selected = resRecipe.intStripes + 1
	bolFilling = false


## Whether the shop has it, for how much, or why it can't.
func _fill_shop(resRecipe: VehicleRecipe) -> void:
	var bolGames: bool = nodEditor.strPath.begins_with(KitLibrary.STR_KIT) and KitLibrary.is_games(resRecipe.strName)
	var bolCan: bool = PlayerVehicles.can_lend(resRecipe) and not bolGames
	nodForSale.disabled = not bolCan
	nodForSale.button_pressed = resRecipe.bolForSale and bolCan
	nodGoodFor.editable = bolCan
	if nodGoodFor.text != resRecipe.strGoodFor:
		nodGoodFor.text = resRecipe.strGoodFor
	if bolGames:
		nodForSale.text = "The game's own: save a copy to sell it"
	elif not bolCan:
		nodForSale.text = "Not for the shop: no jetskis or microlights"
	else:
		nodForSale.text = "In the shop for %d credits, once saved" % VehicleKit.cost(resRecipe)


func _fill_list(resRecipe: VehicleRecipe) -> void:
	nodList.clear()
	arrListed.clear()
	var dicCount: Dictionary[String, int] = VehicleKit.count_parts(resRecipe)
	arrListed.append(EditorView.INT_BODY)
	nodList.add_item("Body: %s, %d cr" % [KitLibrary.title_of(resRecipe.strBody).to_lower(), KitCosts.shared().cost_of(VehicleKit.STR_BODY + resRecipe.strBody)])
	if resRecipe.strWheel != "":
		arrListed.append(EditorView.INT_WHEELS)
		var intWheels: int = dicCount.get(resRecipe.strWheel, 0) + (dicCount.get(resRecipe.strBackWheel, 0) if resRecipe.strBackWheel != resRecipe.strWheel else 0)
		nodList.add_item("Wheels: %d, %s" % [intWheels, KitLibrary.title_of(resRecipe.strWheel).to_lower()])
	for intI: int in range(resRecipe.arrFittings.size()):
		var resFitting: KitFitting = resRecipe.arrFittings[intI]
		arrListed.append(intI)
		var intMany: int = VehicleKit.places(resFitting, VehicleKit.spots(VehicleKit.mounts(resRecipe.strBody), resFitting.strMount)).size()
		var strWhere: String = resFitting.strMount.replace("_", " ").to_lower() if resFitting.strMount != "" else "placed freely"
		var strCost: String = "%d cr" % (KitCosts.shared().cost_of(resFitting.strPart) * intMany)
		nodList.add_item("%s%s, %s, %s" % [KitLibrary.title_of(resFitting.strPart), " x%d" % intMany if intMany > 1 else "", strWhere, strCost if intMany > 0 else "NO PLACE on this body"])
	var intLine: int = arrListed.find(nodEditor.nodView.intChosen)
	if intLine >= 0:
		nodList.select(intLine)
		nodList.ensure_current_is_visible()


func _fill_handling(resRecipe: VehicleRecipe) -> void:
	nodHandling.clear()
	arrHandling = [null]
	nodHandling.add_item("The usual (%s)" % VehicleRecipe.STR_HANDLING[resRecipe.intDrive])
	var resUsual: Resource = load(VehicleRecipe.STR_HANDLING_FOLDER + VehicleRecipe.STR_HANDLING[resRecipe.intDrive] + ".tres")
	for strFile: String in KitLibrary.files(VehicleRecipe.STR_HANDLING_FOLDER):
		var resEach: VehicleHandling = load(strFile) as VehicleHandling
		if resEach != null and resEach != resUsual and resEach.get_script() == resUsual.get_script():
			arrHandling.append(resEach)
			nodHandling.add_item(KitLibrary.title_of(strFile.get_file().get_basename()))
	nodHandling.selected = maxi(arrHandling.find(resRecipe.resHandling), 0)


func _fill_part(resRecipe: VehicleRecipe) -> void:
	var strPart: String = _chosen_part()
	var resFitting: KitFitting = nodEditor.fitting()
	nodPart.text = KitLibrary.title_of(strPart) if strPart != "" else "Nothing chosen"
	if strPart != "" and not KitCosts.shared().has_cost(strPart):
		nodPart.text += "  (no cost yet)"
	nodCost.editable = strPart != ""
	nodCost.value = KitCosts.shared().cost_of(strPart)
	nodFitting.visible = resFitting != null
	nodWheels.visible = nodEditor.nodView.intChosen == EditorView.INT_WHEELS
	if resFitting != null:
		_fill_mounts(resRecipe, resFitting)
		nodBoth.visible = VehicleKit.spots(VehicleKit.mounts(resRecipe.strBody), resFitting.strMount).size() == 1
		nodBoth.button_pressed = resFitting.bolBothSides
		for intI: int in range(3):
			arrOffset[intI].value = resFitting.vc3Offset[intI]
			arrTurn[intI].value = resFitting.vc3Turn[intI]
			arrScale[intI].value = resFitting.vc3Scale[intI]
		nodPartColour.fill(resFitting.bolOwnColour, resFitting.colOwn)
	if nodWheels.visible:
		_fill_wheels(nodFrontWheel, resRecipe.strWheel, false)
		_fill_wheels(nodBackWheel, resRecipe.strBackWheel, true)
		arrWheels[0].value = resRecipe.fltWheelRadius
		arrWheels[1].value = resRecipe.fltWheelWidth
		arrWheels[2].value = resRecipe.fltBackRadius
		arrWheels[3].value = resRecipe.fltBackWidth


func _fill_wheels(nodOptions: OptionButton, strNow: String, bolBack: bool) -> void:
	nodOptions.clear()
	if bolBack:
		nodOptions.add_item("Same as the front")
		nodOptions.set_item_metadata(0, "")
	for strWheel: String in KitLibrary.all_parts():
		if KitLibrary.group_of(strWheel) == "Wheels":
			nodOptions.add_item(KitLibrary.title_of(strWheel))
			nodOptions.set_item_metadata(nodOptions.item_count - 1, strWheel)
	for intI: int in range(nodOptions.item_count):
		if nodOptions.get_item_metadata(intI) == strNow:
			nodOptions.selected = intI


func _fill_mounts(resRecipe: VehicleRecipe, resFitting: KitFitting) -> void:
	nodMount.clear()
	nodMount.add_item("Nothing: placed freely")
	nodMount.set_item_metadata(0, "")
	var dicMounts: Dictionary[String, Transform3D] = VehicleKit.mounts(resRecipe.strBody)
	var bolThere: bool = resFitting.strMount == ""
	for strMount: String in KitLibrary.mounts_of(resRecipe.strBody):
		var arrWays: Array[Array] = [[strMount, ""]]
		if VehicleKit.spots(dicMounts, strMount).size() > 1:
			arrWays = [[strMount, ", both sides"], [strMount + "_R", ", right only"], [strMount + "_L", ", left only"]]
		for arrWay: Array in arrWays:
			nodMount.add_item(strMount.replace("_", " ") + arrWay[1])
			nodMount.set_item_metadata(nodMount.item_count - 1, arrWay[0])
			if arrWay[0] == resFitting.strMount:
				nodMount.selected = nodMount.item_count - 1
				bolThere = true
	if not bolThere:
		nodMount.add_item("%s (not on this body)" % resFitting.strMount.replace("_", " "))
		nodMount.set_item_metadata(nodMount.item_count - 1, resFitting.strMount)
		nodMount.selected = nodMount.item_count - 1
