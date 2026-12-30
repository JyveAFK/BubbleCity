class_name MissionForm
extends TabContainer
## The middle of the mission editor (MissionEditor): a tab for each part of a mission and a control for each line of MissionFields.
## refresh() fills it in and shows only the lines that mean something for that mission.

## Something has been set, on the mission of the last refresh(). strKind: which setting.
signal changed(strKind: String)

const FLT_LABEL: float = 190.0
const STR_NONE: String = "None"
const FLT_LONG: float = 84.0

var resMission: Mission = null
## While the controls are being filled in: what they say then isn't a change.
var bolFilling: bool = false
## Each line: [row (MissionFields), what is shown or hidden, fill in: called with the mission].
var arrLines: Array[Array] = []
var nodName: LineEdit
## What the vehicle lists stand for: [CityPlayer.Mode, recipe file].
var arrVehicles: Array[Array] = []


func _init() -> void:
	arrVehicles = _vehicles()
	var arrColumns: Array[VBoxContainer] = []
	for strTab: String in MissionFields.STR_TABS:
		var nodScroll: ScrollContainer = ScrollContainer.new()
		nodScroll.name = strTab
		nodScroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		add_child(nodScroll)
		var nodColumn: VBoxContainer = VBoxContainer.new()
		nodColumn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nodColumn.add_theme_constant_override("separation", 7)
		nodScroll.add_child(nodColumn)
		arrColumns.append(nodColumn)
	for dicRow: Dictionary in MissionFields.rows():
		_make_line(arrColumns[dicRow["tab"]], dicRow)


## The name goes over the tabs, always in sight.
func name_row() -> Control:
	nodName = LineEdit.new()
	nodName.text_changed.connect(func(strText: String) -> void: _set_to("strShort", strText))
	return EditorPanel.row("Name", nodName, FLT_LABEL)


func refresh(resNow: Mission) -> void:
	resMission = resNow
	bolFilling = true
	if nodName.text != resNow.strShort:
		nodName.text = resNow.strShort
	for arrLine: Array in arrLines:
		(arrLine[1] as Control).visible = MissionFields.is_shown(resNow, arrLine[0])
		if (arrLine[1] as Control).visible and (arrLine[2] as Callable).is_valid():
			(arrLine[2] as Callable).call(resNow)
	bolFilling = false


func _set_to(strKey: String, varValue: Variant) -> void:
	if not bolFilling:
		resMission.set(strKey, varValue)
		changed.emit(strKey)


# ---------------------------------------------------------------- making the lines

func _make_line(nodColumn: VBoxContainer, dicRow: Dictionary) -> void:
	var strKey: String = dicRow.get("key", "")
	var cbFill: Callable = Callable()
	var nodControl: Control = null
	match int(dicRow["kind"]):
		MissionFields.Kind.HEAD:
			var nodHead: Label = Ui.text(dicRow["name"], 18)
			nodHead.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			nodColumn.add_child(nodHead)
			arrLines.append([dicRow, nodHead, cbFill])
			return
		MissionFields.Kind.TICK:
			var nodTick: CheckBox = CheckBox.new()
			var nodSide: HBoxContainer = HBoxContainer.new() # Or it is as wide as the form.
			nodSide.add_child(nodTick)
			nodTick.toggled.connect(func(bolOn: bool) -> void:
				nodTick.text = "Yes" if bolOn else "No"
				_set_to(strKey, bolOn))
			cbFill = func(resNow: Mission) -> void:
				nodTick.button_pressed = resNow.get(strKey)
				nodTick.text = "Yes" if nodTick.button_pressed else "No"
			nodControl = nodSide
		MissionFields.Kind.PICK:
			var intFirst: int = dicRow.get("first", 0)
			var arrNames: Array[String] = []
			arrNames.assign(dicRow["names"])
			var nodPick: OptionButton = Ui.options(arrNames, 0, func(intLine: int) -> void: _set_to(strKey, intLine + intFirst))
			cbFill = func(resNow: Mission) -> void: nodPick.selected = int(resNow.get(strKey)) - intFirst
			nodControl = nodPick
		MissionFields.Kind.NUMBER:
			var nodSpin: SpinBox = EditorPanel.spin(dicRow["from"], dicRow["to"], dicRow["by"], dicRow["unit"])
			nodSpin.value_changed.connect(func(fltValue: float) -> void:
				if resMission.get(strKey) is int:
					_set_to(strKey, roundi(fltValue))
				else:
					_set_to(strKey, fltValue))
			cbFill = func(resNow: Mission) -> void: nodSpin.value = resNow.get(strKey)
			nodControl = nodSpin
		MissionFields.Kind.RANGE:
			var nodPair: HBoxContainer = HBoxContainer.new()
			for intI: int in range(2):
				var nodEnd: SpinBox = EditorPanel.spin(dicRow["from"], dicRow["to"], dicRow["by"], dicRow["unit"])
				nodEnd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				nodEnd.value_changed.connect(func(fltValue: float) -> void:
					var vc2Value: Vector2 = resMission.get(strKey)
					vc2Value[intI] = fltValue
					_set_to(strKey, vc2Value))
				if intI == 1:
					nodPair.add_child(Ui.text("to", 16))
				nodPair.add_child(nodEnd)
			cbFill = func(resNow: Mission) -> void:
				(nodPair.get_child(0) as SpinBox).value = (resNow.get(strKey) as Vector2).x
				(nodPair.get_child(2) as SpinBox).value = (resNow.get(strKey) as Vector2).y
			nodControl = nodPair
		MissionFields.Kind.HOUR:
			var nodHour: SpinBox = EditorPanel.spin(0.0, 23.75, 0.25, "")
			var nodWatch: Label = Ui.text("", 16)
			nodHour.value_changed.connect(func(fltValue: float) -> void: _set_to(strKey, fltValue))
			nodHour.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nodWatch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cbFill = func(resNow: Mission) -> void:
				nodHour.value = fposmod(resNow.get(strKey), 24.0)
				nodWatch.text = "is %s" % NightSettings.watch_text(resNow.get(strKey))
			var nodBoth: HBoxContainer = HBoxContainer.new()
			nodBoth.add_child(nodHour)
			nodBoth.add_child(nodWatch)
			nodControl = nodBoth
		MissionFields.Kind.TEXT:
			var nodText: LineEdit = LineEdit.new()
			nodText.text_changed.connect(func(strText: String) -> void: _set_to(strKey, strText))
			cbFill = func(resNow: Mission) -> void:
				if nodText.text != resNow.get(strKey): # Or the cursor would jump to the start.
					nodText.text = resNow.get(strKey)
			nodControl = nodText
		MissionFields.Kind.LONG:
			var nodLong: TextEdit = TextEdit.new()
			nodLong.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
			nodLong.custom_minimum_size = Vector2(0.0, FLT_LONG)
			nodLong.text_changed.connect(func() -> void: _set_to(strKey, nodLong.text))
			cbFill = func(resNow: Mission) -> void:
				if nodLong.text != resNow.get(strKey):
					nodLong.text = resNow.get(strKey)
			nodControl = nodLong
		MissionFields.Kind.NEWS:
			var nodNews: GridContainer = GridContainer.new()
			nodNews.columns = 3
			cbFill = func(resNow: Mission) -> void: _fill_news(nodNews, resNow)
			nodControl = nodNews
		MissionFields.Kind.PARTS:
			var nodParts: VBoxContainer = VBoxContainer.new()
			cbFill = func(resNow: Mission) -> void: _fill_parts(nodParts, resNow)
			nodControl = nodParts
		MissionFields.Kind.VEHICLE:
			nodControl = _vehicle_list(dicRow)
			cbFill = func(resNow: Mission) -> void: _fill_vehicle(nodControl as OptionButton, resNow, dicRow)
		MissionFields.Kind.GOODS:
			nodControl = _goods_list()
		MissionFields.Kind.TRINKET:
			var arrIds: Array[String] = [""]
			var arrTitles: Array[String] = [STR_NONE]
			for resTrinket: Trinket in TrinketSettings.load_shared().arrTrinkets:
				arrIds.append(resTrinket.strId)
				arrTitles.append("%s%s: %s" % [resTrinket.strName, " (from each faction)" if resTrinket.bolOneEach else "", resTrinket.strPro])
			var nodTrinket: OptionButton = Ui.options(arrTitles, 0, func(intLine: int) -> void: _set_to(strKey, arrIds[intLine]))
			cbFill = func(resNow: Mission) -> void: nodTrinket.selected = arrIds.find(resNow.get(strKey))
			nodControl = nodTrinket
	_add_line(nodColumn, dicRow, nodControl, cbFill)


func _add_line(nodColumn: VBoxContainer, dicRow: Dictionary, nodControl: Control, cbFill: Callable) -> void:
	var nodWhole: VBoxContainer = VBoxContainer.new()
	nodWhole.add_theme_constant_override("separation", 0)
	nodWhole.add_child(EditorPanel.row(dicRow["name"], nodControl, FLT_LABEL))
	if dicRow.get("help", "") != "":
		var nodHelp: Label = Ui.text(dicRow["help"], 14)
		nodHelp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nodHelp.modulate = Color(1.0, 1.0, 1.0, 0.8)
		var nodInset: MarginContainer = MarginContainer.new()
		nodInset.add_theme_constant_override("margin_left", roundi(FLT_LABEL) + 12)
		nodInset.add_child(nodHelp)
		nodWhole.add_child(nodInset)
	nodColumn.add_child(nodWhole)
	arrLines.append([dicRow, nodWhole, cbFill])


# ---------------------------------------------------------------- the lists that come from the game

## A tick for every mission that is news.
func _fill_news(nodNews: Control, resNow: Mission) -> void:
	for nodOld: Node in nodNews.get_children():
		nodNews.remove_child(nodOld)
		nodOld.queue_free()
	var arrIds: Array[String] = []
	for resNews: Mission in MissionLibrary.news():
		arrIds.append(resNews.strId)
		_add_news(nodNews, resNow, resNews.strId, resNews.strShort + ("" if resNews.bolOn else "  (off)"))
	for strId: String in resNow.arrNews:
		if not arrIds.has(strId):
			_add_news(nodNews, resNow, strId, "%s  (there is none)" % strId)


func _add_news(nodNews: Control, resNow: Mission, strId: String, strText: String) -> void:
	var nodTick: CheckBox = CheckBox.new()
	nodTick.text = strText
	nodTick.button_pressed = resNow.arrNews.has(strId)
	nodNews.add_child(nodTick)
	nodTick.toggled.connect(func(bolOn: bool) -> void:
		var arrNew: Array[String] = resMission.arrNews.duplicate()
		if bolOn:
			arrNew.append(strId)
		else:
			arrNew.erase(strId)
		# Not while the tick box is still at it: filling in makes new ones.
		_set_to.call_deferred("arrNews", arrNew))


## A list of the parts there are for each job of a whole shift, and one more to add another. None takes one out.
func _fill_parts(nodParts: Control, resNow: Mission) -> void:
	for nodOld: Node in nodParts.get_children():
		nodParts.remove_child(nodOld)
		nodOld.queue_free()
	var arrIds: Array[String] = [""]
	var arrTitles: Array[String] = [STR_NONE]
	for resPart: Mission in MissionLibrary.parts():
		arrIds.append(resPart.strId)
		arrTitles.append(resPart.strShort)
	for strId: String in resNow.arrParts:
		if not arrIds.has(strId):
			arrIds.append(strId)
			arrTitles.append("%s  (gone)" % strId)
	for intI: int in range(mini(resNow.arrParts.size() + 1, Mission.INT_PARTS_MOST)):
		var intAt: int = arrIds.find(resNow.arrParts[intI]) if intI < resNow.arrParts.size() else 0
		nodParts.add_child(Ui.options(arrTitles, intAt, func(intLine: int) -> void:
			var arrNew: Array[String] = resMission.arrParts.duplicate()
			if intI < arrNew.size():
				arrNew.remove_at(intI)
			if intLine > 0:
				arrNew.insert(intI, arrIds[intLine])
			# Not while the list is still at it: filling in makes new ones.
			_set_to.call_deferred("arrParts", arrNew)))


## The goods there are. Picking one fills in what you carry, and the list goes back to its first line.
func _goods_list() -> OptionButton:
	var arrGoods: Array[CargoItem] = CargoItem.all()
	var arrTitles: Array[String] = ["Pick one of the goods..."]
	for resEach: CargoItem in arrGoods:
		arrTitles.append("%s%s: %s%s" % [resEach.strName.left(1).to_upper(), resEach.strName.substr(1), CargoItem.units_text(resEach.intUnits), ", fragile" if resEach.fltDamage > 1.0 else ""])
	var nodPick: OptionButton = OptionButton.new()
	for strTitle: String in arrTitles:
		nodPick.add_item(strTitle)
	nodPick.item_selected.connect(func(intLine: int) -> void:
		nodPick.selected = 0
		if intLine > 0:
			resMission.carry(arrGoods[intLine - 1])
			_set_to("strOne", resMission.strOne))
	return nodPick


## None, the game's vehicles, those from the vehicle editor, and the traffic's.
static func _vehicles() -> Array[Array]:
	var arrOut: Array[Array] = [[Mission.INT_NO_VEHICLE, ""]]
	var arrPaths: Array[String] = []
	for intWhich: int in CityPlayer.ARR_VEHICLES:
		if intWhich != CityPlayer.Mode.LENT:
			arrOut.append([intWhich, ""])
			if CityPlayer.recipe_of(intWhich) != null:
				arrPaths.append(CityPlayer.recipe_of(intWhich).resource_path)
	for strFolder: String in [KitLibrary.STR_YOURS, KitLibrary.STR_KIT]:
		for strFile: String in KitLibrary.files(strFolder):
			if not arrPaths.has(strFile) and PlayerVehicles.can_lend(load(strFile) as VehicleRecipe):
				arrOut.append([int(CityPlayer.Mode.LENT), strFile])
	return arrOut


static func _vehicle_text(arrVehicle: Array) -> String:
	if arrVehicle[0] == Mission.INT_NO_VEHICLE:
		return STR_NONE
	if arrVehicle[0] != CityPlayer.Mode.LENT:
		return CityPlayer.title_of(arrVehicle[0])
	var strName: String = (load(arrVehicle[1]) as VehicleRecipe).strName
	return "%s%s  (%s)" % [strName.left(1).to_upper(), strName.substr(1), "yours" if str(arrVehicle[1]).begins_with(KitLibrary.STR_YOURS) else "from the vehicle kit"]


func _vehicle_list(dicRow: Dictionary) -> OptionButton:
	var nodPick: OptionButton = OptionButton.new()
	for intI: int in range(arrVehicles.size()):
		if arrVehicles[intI][0] != CityPlayer.Mode.LENT or bool(dicRow.get("yours", false)):
			nodPick.add_item(_vehicle_text(arrVehicles[intI]), intI)
	nodPick.item_selected.connect(func(intLine: int) -> void:
		if nodPick.get_item_id(intLine) >= arrVehicles.size():
			return # The one that is gone.
		var arrVehicle: Array = arrVehicles[nodPick.get_item_id(intLine)]
		if dicRow["key"] == "intLend":
			resMission.strLend = arrVehicle[1]
		_set_to(dicRow["key"], arrVehicle[0]))
	return nodPick


func _fill_vehicle(nodPick: OptionButton, resNow: Mission, dicRow: Dictionary) -> void:
	var arrNow: Array = [int(resNow.get(dicRow["key"])), resNow.strLend if dicRow["key"] == "intLend" else ""]
	var intGone: int = nodPick.get_item_index(arrVehicles.size())
	if intGone >= 0:
		nodPick.remove_item(intGone)
	for intI: int in range(arrVehicles.size()):
		if arrVehicles[intI] == arrNow:
			nodPick.selected = nodPick.get_item_index(intI)
			return
	nodPick.add_item("%s  (gone)" % str(arrNow[1]).get_file(), arrVehicles.size())
	nodPick.selected = nodPick.item_count - 1
