class_name VehicleEditor
extends Node3D
## The vehicle editor: put vehicles together from the parts of the kit and your own, see it in 3D, and save it as a recipe
## (VehicleRecipe). Open vehicle_editor.tscn and press F6. Nothing in the game leads here, but the shop sells what is ticked for it.
##
## The list of parts is on the left, the vehicle in the middle (EditorView) and what is chosen on the right (EditorPanel). Vehicles are
## saved in game/kit/vehicles/ (KitLibrary) and what parts cost in game/kit/kit_costs.tres (KitCosts), so run it from the project: an
## exported game can't write there. Drive tries the vehicle out in game/player/test/vehicle_test.tscn; Esc there comes back here with
## everything as it was, saved or not. How to use it: docs/VEHICLE_EDITOR.md.

const STR_SCENE: String = "res://game/kit/editor/vehicle_editor.tscn"
const STR_TEST: String = "res://game/player/test/vehicle_test.tscn"
## New: which of the kit's vehicles each kind starts from, by VehicleRecipe.Drive.
const STR_STARTS: Array[String] = ["two_door", "hoverbike", "jetski", "microlight", "bicycle", "motorbike", "sky_taxi"]
const INT_UNDO_MOST: int = 200
## Changes of the same kind within this long are one step to undo, seconds.
const FLT_ONE_STEP: float = 0.8
## Costs are written to their file this long after the last change, seconds.
const FLT_COSTS_WAIT: float = 1.0
const FLT_LEFT: float = 372.0
const FLT_RIGHT: float = 408.0
## A flying craft is looked over this long after the last change, seconds.
const FLT_CHECK_WAIT: float = 0.15
const ARR_STEPS: Array[float] = [0.01, 0.05, 0.1, 0.001]

## What was open when Drive was pressed, to come back to.
static var dicKept: Dictionary = {}

var resRecipe: VehicleRecipe = null
## The file it came from, or "".
var strPath: String = ""
## Every state so far, for undo: arrHistory[intNow] is a copy of resRecipe.
var arrHistory: Array[VehicleRecipe] = []
var intNow: int = 0
## Which of them is in the file, or -1.
var intSaved: int = -1
var strLastChange: String = ""
var fltSinceChange: float = 0.0
var fltCostsWait: float = 0.0
var fltCheckWait: float = 0.0
var dicButtons: Dictionary[String, Button] = {}
## The parts' groups on the left, and whether those for flying craft are on top.
var dicGroups: Dictionary[String, Control] = {}
var bolFlyingFirst: bool = false
var fltMessage: float = 0.0

var nodView: EditorView
var nodPanel: EditorPanel
var nodPictures: PartPictures
var nodUi: Control
var nodTitle: Label
var nodTotal: Label
var nodSafe: Label
var nodParts: ScrollContainer
var nodDrive: Button
var nodMakeUp: Button
var nodMessage: Label
var nodUndo: Button
var nodRedo: Button


func _enter_tree() -> void:
	get_tree().physics_interpolation = false # The test track turns it on.
	GameSettings.setup()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	get_tree().auto_accept_quit = false
	nodView = EditorView.new()
	nodView.name = "View"
	add_child(nodView)
	nodPictures = PartPictures.new()
	nodPictures.name = "Pictures"
	add_child(nodPictures)
	_make_ui()
	nodView.picked.connect(choose)
	nodView.dragged.connect(func() -> void: nodPanel.refresh())
	nodView.dropped.connect(func() -> void: changed("", true))
	nodPictures.taken.connect(_on_picture)
	var arrParts: Array[String] = []
	arrParts.assign(dicButtons.keys())
	nodPictures.take(arrParts)
	if dicKept.is_empty():
		start_from(load(KitLibrary.STR_KIT + STR_STARTS[0] + ".tres") as VehicleRecipe, "")
	else:
		arrHistory = dicKept["history"]
		intNow = dicKept["now"]
		intSaved = dicKept["saved"]
		strPath = dicKept["path"]
		dicKept = {}
		_show_state()
	nodView.look_from(140.0, -18.0)


func _notification(intWhat: int) -> void:
	if intWhat == NOTIFICATION_WM_CLOSE_REQUEST and nodUi != null:
		_unless_unsaved(func() -> void: get_tree().quit())


func _exit_tree() -> void:
	get_tree().auto_accept_quit = true
	if fltCostsWait > 0.0:
		KitCosts.shared().save()


func _process(fltDelta: float) -> void:
	fltSinceChange += fltDelta
	fltMessage -= fltDelta
	if fltMessage <= 0.0:
		nodMessage.text = ""
	if fltCheckWait > 0.0 and not nodView.bolDragging:
		fltCheckWait -= fltDelta
		if fltCheckWait <= 0.0:
			_look_over()
	if fltCostsWait > 0.0:
		fltCostsWait -= fltDelta
		if fltCostsWait <= 0.0:
			var enmError: Error = KitCosts.shared().save()
			say("Costs saved" if enmError == OK else "The costs could not be saved: %s" % error_string(enmError))


func _unhandled_key_input(evInput: InputEvent) -> void:
	var evKey: InputEventKey = evInput as InputEventKey
	if evKey == null or not evKey.pressed:
		return
	var bolControl: bool = evKey.ctrl_pressed or evKey.meta_pressed
	if bolControl and evKey.keycode == KEY_Z:
		step_back(1 if evKey.shift_pressed else -1)
	elif bolControl and evKey.keycode == KEY_Y:
		step_back(1)
	elif bolControl and evKey.keycode == KEY_S:
		save()
	elif bolControl and evKey.keycode == KEY_D:
		duplicate_part()
	elif evKey.keycode == KEY_DELETE:
		remove_part()
	else:
		return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- the vehicle and its history

## Begins work on a copy of a recipe. strFrom: the file it is from, or "" for a new one.
func start_from(resFrom: VehicleRecipe, strFrom: String) -> void:
	strPath = strFrom
	var resNew: VehicleRecipe = resFrom.copy()
	if strFrom == "":
		resNew.strName = "my %s" % VehicleRecipe.STR_DRIVES[resNew.intDrive].to_lower()
	arrHistory = [resNew]
	intNow = 0
	intSaved = 0
	strLastChange = ""
	nodView.intChosen = EditorView.INT_BODY
	_show_state()


## Takes up arrHistory[intNow].
func _show_state() -> void:
	resRecipe = arrHistory[intNow].copy()
	if nodView.intChosen >= resRecipe.arrFittings.size():
		nodView.intChosen = EditorView.INT_BODY
	nodView.show_recipe(resRecipe)
	refresh()


## Call after any change to resRecipe: shows it and makes it a step to undo. strKind: changes of one kind, close together, are one
## step. bolOnlyMoved: the chosen part has moved and nothing else.
func changed(strKind: String = "", bolOnlyMoved: bool = false) -> void:
	if strKind != "" and strKind == strLastChange and fltSinceChange < FLT_ONE_STEP and intNow == arrHistory.size() - 1 and intNow > 0:
		arrHistory[intNow] = resRecipe.copy()
		if intSaved == intNow:
			intSaved = -1
	else:
		arrHistory.resize(intNow + 1)
		if intSaved > intNow:
			intSaved = -1
		arrHistory.append(resRecipe.copy())
		if arrHistory.size() > INT_UNDO_MOST:
			arrHistory.pop_front()
			intSaved = maxi(intSaved - 1, -1)
		intNow = arrHistory.size() - 1
	strLastChange = strKind
	fltSinceChange = 0.0
	if bolOnlyMoved:
		nodView.place()
	else:
		nodView.show_recipe(resRecipe)
	refresh()


## Undo (-1) or redo (1).
func step_back(intBy: int) -> void:
	nodView.release()
	if intNow + intBy < 0 or intNow + intBy >= arrHistory.size():
		return
	intNow += intBy
	strLastChange = ""
	_show_state()


func is_unsaved() -> bool:
	return intNow != intSaved


func refresh() -> void:
	nodPanel.refresh()
	nodTitle.text = "%s%s" % [resRecipe.strName if resRecipe.strName != "" else "(no name)", "  (not saved)" if is_unsaved() else ""]
	nodTotal.text = "Parts cost %d credits" % VehicleKit.cost(resRecipe)
	nodUndo.disabled = intNow == 0
	nodRedo.disabled = intNow == arrHistory.size() - 1
	var bolFlying: bool = is_flying()
	nodDrive.disabled = bolFlying
	nodDrive.tooltip_text = "Nobody drives a flying craft: it is for the air over the city" if bolFlying else ""
	nodMakeUp.visible = bolFlying
	nodSafe.visible = bolFlying
	if bolFlying:
		fltCheckWait = FLT_CHECK_WAIT
	if bolFlying != bolFlyingFirst:
		_sort_groups(bolFlying)


func is_flying() -> bool:
	return resRecipe.intDrive == VehicleRecipe.Drive.FLYING


## Says whether a flying craft would work, and what is wrong if not.
func _look_over() -> void:
	if not is_flying():
		return
	var pckWrong: PackedStringArray = FlyerCheck.problems(resRecipe)
	nodSafe.text = "Safe to fly" if pckWrong.is_empty() else "NOT SAFE TO FLY\n- %s" % "\n- ".join(pckWrong)


## Puts another craft for the same role together, as the game does for the air over the city. Undo brings the last one back.
func make_one_up() -> void:
	resRecipe = FlyerMaker.make(resRecipe.intRole, randi_range(1, 99999))
	nodView.intChosen = EditorView.INT_BODY
	changed()
	nodView.look_from(rad_to_deg(nodView.fltYaw), rad_to_deg(nodView.fltPitch))


func say(strText: String) -> void:
	nodMessage.text = strText
	fltMessage = 6.0


# ---------------------------------------------------------------- parts

## The chosen fitting, or null.
func fitting() -> KitFitting:
	return resRecipe.arrFittings[nodView.intChosen] if nodView.intChosen >= 0 and nodView.intChosen < resRecipe.arrFittings.size() else null


## Chooses a part by its number, or EditorView.INT_BODY or INT_WHEELS.
func choose(intWhich: int) -> void:
	if nodView.intChosen != intWhich:
		nodView.choose(intWhich)
	nodPanel.show_part()
	refresh()


## A part from the list: a body or a set of wheels takes the place of the one there is, the rest are added.
func add_part(strPart: String) -> void:
	if KitLibrary.is_body(strPart):
		resRecipe.strBody = strPart.trim_prefix(VehicleKit.STR_BODY)
		nodView.intChosen = EditorView.INT_BODY
		_say_lost()
		changed()
		nodView.look_from(rad_to_deg(nodView.fltYaw), rad_to_deg(nodView.fltPitch))
		nodPanel.show_part()
		return
	match KitLibrary.group_of(strPart):
		"Wheels":
			resRecipe.strWheel = strPart
			resRecipe.strBackWheel = ""
			nodView.intChosen = EditorView.INT_WHEELS
			if VehicleKit.wheels(resRecipe, nodView.matCar).is_empty():
				say("This body has no places for wheels, so none show")
		_:
			var resNew: KitFitting = KitFitting.new()
			resNew.strPart = strPart
			resNew.strMount = KitLibrary.mount_for(resRecipe, strPart)
			if resNew.strMount == "":
				# Nowhere of its own: on top, in the middle, to be moved.
				resNew.vc3Offset.y = snappedf(_body_top(), 0.01)
				say("This body has no mount for that part, so it is on top. Move it where you want it.")
			resRecipe.arrFittings.append(resNew)
			nodView.intChosen = resRecipe.arrFittings.size() - 1
	changed()
	nodPanel.show_part()


func _body_top() -> float:
	var mshBody: ArrayMesh = VehicleKit.part(VehicleKit.STR_BODY + resRecipe.strBody, null)
	return mshBody.get_aabb().end.y if mshBody != null else 1.0


## Parts whose mount the new body lacks aren't shown: says which.
func _say_lost() -> void:
	var pckLost: PackedStringArray = PackedStringArray()
	for resFitting: KitFitting in resRecipe.arrFittings:
		if not has_place(resFitting):
			pckLost.append(KitLibrary.title_of(resFitting.strPart).to_lower())
	if not pckLost.is_empty():
		say("This body has no place for: %s. Give them another mount, or remove them." % ", ".join(pckLost))


func has_place(resFitting: KitFitting) -> bool:
	return not VehicleKit.spots(VehicleKit.mounts(resRecipe.strBody), resFitting.strMount).is_empty()


func duplicate_part() -> void:
	if fitting() == null:
		return
	var resNew: KitFitting = fitting().duplicate() as KitFitting
	resNew.vc3Offset += Vector3(0.0, 0.0, 0.2)
	resRecipe.arrFittings.append(resNew)
	nodView.intChosen = resRecipe.arrFittings.size() - 1
	changed()
	nodPanel.show_part()


func remove_part() -> void:
	if fitting() == null:
		if nodView.intChosen == EditorView.INT_WHEELS and resRecipe.strWheel != "":
			resRecipe.strWheel = ""
			resRecipe.strBackWheel = ""
			nodView.intChosen = EditorView.INT_BODY
			changed()
		return
	resRecipe.arrFittings.remove_at(nodView.intChosen)
	nodView.intChosen = EditorView.INT_BODY
	changed()


func set_cost(strPart: String, intCost: int) -> void:
	KitCosts.shared().set_cost(strPart, intCost)
	fltCostsWait = FLT_COSTS_WAIT
	_label_button(strPart)
	refresh()


# ---------------------------------------------------------------- files

func ask_new() -> void:
	_unless_unsaved(func() -> void:
		var arrLines: Array[String] = []
		for intDrive: int in range(STR_STARTS.size()):
			arrLines.append(VehicleRecipe.STR_DRIVES[intDrive])
		_pick("New vehicle: what drives it?", arrLines, "Start", func(intLine: int) -> void:
			start_from(load(KitLibrary.STR_KIT + STR_STARTS[intLine] + ".tres") as VehicleRecipe, "")
			nodView.look_from(140.0, -18.0)))


func ask_open() -> void:
	_unless_unsaved(func() -> void:
		var arrVehicles: Array[VehicleRecipe] = KitLibrary.vehicles()
		arrVehicles.reverse() # Yours first.
		var arrLines: Array[String] = []
		for resEach: VehicleRecipe in arrVehicles:
			arrLines.append(describe(resEach))
		_pick("Open a vehicle", arrLines, "Open", func(intLine: int) -> void:
			start_from(arrVehicles[intLine], arrVehicles[intLine].resource_path)
			nodView.look_from(140.0, -18.0)))


## A saved vehicle in one line.
static func describe(resOf: VehicleRecipe) -> String:
	var bolKit: bool = resOf.resource_path.begins_with(KitLibrary.STR_KIT)
	var strKind: String = VehicleRecipe.STR_DRIVES[resOf.intDrive].to_lower()
	if resOf.intDrive == VehicleRecipe.Drive.FLYING:
		strKind += ", " + FlyerRoles.name_of(resOf.intRole).to_lower()
	return "%s  ·  %s  ·  carries %d  ·  %d credits%s" % [resOf.strName, strKind, resOf.carries(), VehicleKit.cost(resOf),
		"  ·  the game's own, and its price in the shop" if bolKit and LoadoutSettings.load_shared().sells_by_parts(resOf) else "  ·  the game's own" if bolKit else "  ·  yours%s%s" % [
		", in the shop" if resOf.bolForSale and PlayerVehicles.can_lend(resOf) else "", ", in traffic" if resOf.bolInTraffic and resOf.intDrive == VehicleRecipe.Drive.CAR else ""]]


## Saves it in its file, or a new one if its name is new. cbAfter is called once it is saved.
func save(cbAfter: Callable = Callable()) -> void:
	resRecipe.strName = resRecipe.strName.strip_edges()
	var strTo: String = KitLibrary.path_for(resRecipe.strName)
	if strTo == "":
		_tell("Give it a name first, with a letter or a number in it. It is at the top of the Vehicle tab.")
		return
	if strPath != "" and (load(strPath) as VehicleRecipe).strName == resRecipe.strName:
		if not strPath.begins_with(KitLibrary.STR_KIT):
			_write(strPath, cbAfter)
			return
		_ask("%s is one of the game's own vehicles. Saving changes it wherever the game uses it, in the traffic and in the start-of-shift shop." % resRecipe.strName,
			"Change the game's", _write.bind(strPath, cbAfter), "Save as a copy", save_copy.bind(cbAfter))
		return
	if KitLibrary.is_games(resRecipe.strName):
		_tell("The game already has a vehicle called %s. Give yours another name." % resRecipe.strName)
		return
	if ResourceLoader.exists(strTo):
		_ask("You already have a vehicle called %s." % resRecipe.strName, "Replace it", _write.bind(strTo, cbAfter))
		return
	_write(strTo, cbAfter)


## Saves it as another one, called "... 2" or the first number that is free.
func save_copy(cbAfter: Callable = Callable()) -> void:
	var strBase: String = resRecipe.strName.strip_edges()
	if KitLibrary.path_for(strBase) == "":
		save()
		return
	var intNumber: int = 2
	while KitLibrary.is_games("%s %d" % [strBase, intNumber]) or ResourceLoader.exists(KitLibrary.path_for("%s %d" % [strBase, intNumber])):
		intNumber += 1
	resRecipe.strName = "%s %d" % [strBase, intNumber]
	changed()
	_write(KitLibrary.path_for(resRecipe.strName), cbAfter)


func _write(strTo: String, cbAfter: Callable) -> void:
	var enmError: Error = KitLibrary.save(resRecipe, strTo)
	if enmError != OK:
		_tell("It could not be saved in %s: %s" % [strTo, error_string(enmError)])
		return
	strPath = strTo
	arrHistory[intNow] = resRecipe.copy()
	intSaved = intNow
	strLastChange = ""
	refresh()
	say("Saved as %s" % strTo.trim_prefix("res://"))
	if cbAfter.is_valid():
		cbAfter.call()


## Tries it on the test track. Esc there comes back.
func drive() -> void:
	if is_flying():
		return
	dicKept = {"history": arrHistory, "now": intNow, "saved": intSaved, "path": strPath}
	VehicleTest.resTry = resRecipe.copy()
	get_tree().change_scene_to_file(STR_TEST)


# ---------------------------------------------------------------- questions

func _unless_unsaved(cbThen: Callable) -> void:
	if not is_unsaved():
		cbThen.call()
		return
	_ask("%s has changes that aren't saved." % resRecipe.strName, "Save first", save.bind(cbThen), "Don't save", cbThen)


func _tell(strText: String) -> void:
	var nodBox: AcceptDialog = AcceptDialog.new()
	nodBox.dialog_text = strText
	_pop(nodBox)


## A question with one or two answers besides Cancel.
func _ask(strText: String, strYes: String, cbYes: Callable, strOther: String = "", cbOther: Callable = Callable()) -> void:
	var nodBox: ConfirmationDialog = ConfirmationDialog.new()
	nodBox.dialog_text = strText
	nodBox.ok_button_text = strYes
	nodBox.confirmed.connect(cbYes)
	if strOther != "":
		nodBox.add_button(strOther, true, "other")
		nodBox.custom_action.connect(func(_strAction: StringName) -> void:
			nodBox.hide()
			cbOther.call())
	_pop(nodBox)


func _pop(nodBox: AcceptDialog) -> void:
	nodBox.title = "Vehicle editor"
	nodBox.dialog_autowrap = true
	nodBox.min_size = Vector2i(520, 0)
	nodUi.add_child(nodBox)
	nodBox.visibility_changed.connect(func() -> void:
		if not nodBox.visible:
			nodBox.queue_free())
	nodBox.popup_centered()


## Pick one line from a list: a double click or the button.
func _pick(strTitle: String, arrLines: Array[String], strDo: String, cbPicked: Callable) -> void:
	var nodBox: ConfirmationDialog = ConfirmationDialog.new()
	var nodList: ItemList = ItemList.new()
	nodList.custom_minimum_size = Vector2(560.0, minf(arrLines.size() * 30.0 + 20.0, 460.0))
	for strLine: String in arrLines:
		nodList.add_item(strLine)
	nodList.select(0)
	nodBox.add_child(nodList)
	nodBox.confirmed.connect(func() -> void: cbPicked.call(nodList.get_selected_items()[0]))
	nodList.item_activated.connect(func(intLine: int) -> void:
		nodBox.hide()
		cbPicked.call(intLine))
	_pop(nodBox)
	nodBox.title = strTitle
	nodBox.ok_button_text = strDo


## What everything costs, in one table: each part, to change there, and every saved vehicle's total.
func show_costs() -> void:
	var nodBox: AcceptDialog = AcceptDialog.new()
	var nodScroll: ScrollContainer = ScrollContainer.new()
	nodScroll.custom_minimum_size = Vector2(700.0, 560.0)
	nodScroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nodBox.add_child(nodScroll)
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodScroll.add_child(nodColumn)
	var arrVehicles: Array[VehicleRecipe] = KitLibrary.vehicles()
	var dicUsed: Dictionary[String, int] = {}
	for resEach: VehicleRecipe in arrVehicles:
		for strPart: String in VehicleKit.count_parts(resEach):
			dicUsed[strPart] = dicUsed.get(strPart, 0) + 1
	var nodTotals: Label = Ui.text("", 16)
	var cbTotals: Callable = func() -> void:
		var pckLines: PackedStringArray = PackedStringArray()
		for resEach: VehicleRecipe in arrVehicles:
			pckLines.append(describe(resEach))
		nodTotals.text = "\n".join(pckLines)
	nodColumn.add_child(Ui.text("What the saved vehicles' parts come to", 20))
	nodColumn.add_child(nodTotals)
	cbTotals.call()
	var pckParts: PackedStringArray = KitLibrary.all_parts()
	for strGroup: String in KitLibrary.STR_GROUPS:
		var bolHeaded: bool = false
		for strPart: String in pckParts:
			if KitLibrary.group_of(strPart) != strGroup:
				continue
			if not bolHeaded:
				nodColumn.add_child(HSeparator.new())
				nodColumn.add_child(Ui.text(strGroup, 20))
				bolHeaded = true
			var nodCost: SpinBox = EditorPanel.spin(0.0, 1000000.0, 5.0, "credits each")
			nodCost.set_value_no_signal(KitCosts.shared().cost_of(strPart))
			nodCost.value_changed.connect(func(fltCost: float) -> void:
				set_cost(strPart, roundi(fltCost))
				cbTotals.call())
			nodColumn.add_child(EditorPanel.row("%s  (on %d saved)%s" % [KitLibrary.title_of(strPart), dicUsed.get(strPart, 0), "" if KitCosts.shared().has_cost(strPart) else "  no cost yet"], nodCost, 400.0))
	_pop(nodBox)
	nodBox.title = "Costs"
	nodBox.ok_button_text = "Done"


# ---------------------------------------------------------------- the screen

func _make_ui() -> void:
	var nodLayer: CanvasLayer = CanvasLayer.new()
	add_child(nodLayer)
	nodUi = Control.new()
	nodUi.set_anchors_preset(Control.PRESET_FULL_RECT)
	nodUi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodUi.theme = Theme.new()
	nodUi.theme.default_font_size = 16
	# Or an empty tick box is black on black.
	var resTick: StyleBoxFlat = StyleBoxFlat.new()
	resTick.bg_color = Color(0.3, 0.32, 0.42)
	resTick.set_content_margin_all(6)
	resTick.set_corner_radius_all(4)
	for strLook: String in ["normal", "pressed", "hover", "hover_pressed"]:
		nodUi.theme.set_stylebox(strLook, "CheckBox", resTick)
	nodLayer.add_child(nodUi)
	_make_parts()
	nodPanel = EditorPanel.new()
	nodPanel.nodEditor = self
	_dock(nodPanel, Control.PRESET_RIGHT_WIDE)
	nodPanel.offset_left = -FLT_RIGHT
	# The buttons along the top, between the two.
	var nodTop: VBoxContainer = VBoxContainer.new()
	nodTop.set_anchors_preset(Control.PRESET_TOP_WIDE)
	nodTop.offset_left = FLT_LEFT + 14.0
	nodTop.offset_right = -FLT_RIGHT - 14.0
	nodTop.offset_top = 10.0
	nodTop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodUi.add_child(nodTop)
	var nodButtons: HFlowContainer = HFlowContainer.new()
	nodButtons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodTop.add_child(nodButtons)
	nodButtons.add_child(Ui.button("New", ask_new))
	nodButtons.add_child(Ui.button("Open", ask_open))
	nodButtons.add_child(Ui.button("Save", func() -> void: save()))
	nodButtons.add_child(Ui.button("Save a copy", func() -> void: save_copy()))
	nodUndo = Ui.button("Undo", step_back.bind(-1))
	nodButtons.add_child(nodUndo)
	nodRedo = Ui.button("Redo", step_back.bind(1))
	nodButtons.add_child(nodRedo)
	nodButtons.add_child(Ui.button("Costs", show_costs))
	nodDrive = Ui.button("Drive", drive)
	nodButtons.add_child(nodDrive)
	nodMakeUp = Ui.button("Make one up", make_one_up)
	nodButtons.add_child(nodMakeUp)
	for nodEach: Node in nodButtons.get_children():
		(nodEach as Button).focus_mode = Control.FOCUS_NONE # Or Space would press it again.
	nodTitle = Ui.text("", 26)
	nodTop.add_child(nodTitle)
	nodTotal = Ui.text("", 20)
	nodTop.add_child(nodTotal)
	nodSafe = Ui.text("", 18)
	nodSafe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nodTop.add_child(nodSafe)
	# And along the bottom: messages, the views and how to use the mouse.
	var nodBottom: VBoxContainer = VBoxContainer.new()
	nodBottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	nodBottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	nodBottom.offset_left = FLT_LEFT + 14.0
	nodBottom.offset_right = -FLT_RIGHT - 14.0
	nodBottom.offset_bottom = -10.0
	nodBottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodUi.add_child(nodBottom)
	nodMessage = Ui.text("", 18)
	nodMessage.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nodBottom.add_child(nodMessage)
	var nodViews: HFlowContainer = HFlowContainer.new()
	nodViews.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodBottom.add_child(nodViews)
	for arrView: Array in [["Corner", 140.0, -18.0], ["Side", 90.0, 0.0], ["Front", 180.0, 0.0], ["Back", 0.0, 0.0], ["Top", 90.0, -89.9]]:
		var nodLook: Button = Ui.button(arrView[0], nodView.look_from.bind(arrView[1], arrView[2]))
		nodLook.focus_mode = Control.FOCUS_NONE
		nodViews.add_child(nodLook)
	var arrSteps: Array[String] = ["Moves in 1 cm steps", "Moves in 5 cm steps", "Moves in 10 cm steps", "Moves freely"]
	var nodSteps: OptionButton = Ui.options(arrSteps, 0, func(intStep: int) -> void: nodView.fltStep = ARR_STEPS[intStep])
	nodSteps.focus_mode = Control.FOCUS_NONE
	nodViews.add_child(nodSteps)
	var nodHelp: Label = Ui.text("Click a part to choose it. Drag it, or one of its arrows. Drag the background to look round, wheel to come closer.  Ctrl+Z undo, Ctrl+D another one, Delete remove, Ctrl+S save", 14)
	nodHelp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nodBottom.add_child(nodHelp)


func _dock(nodCard: PanelContainer, enmSide: Control.LayoutPreset) -> void:
	var resStyle: StyleBoxFlat = Ui.card_style(0.92)
	resStyle.set_content_margin_all(12)
	resStyle.set_corner_radius_all(0)
	nodCard.add_theme_stylebox_override("panel", resStyle)
	nodCard.set_anchors_preset(enmSide)
	nodUi.add_child(nodCard)


## The parts to add, in groups, each a button with its picture, name and cost.
func _make_parts() -> void:
	var nodCard: PanelContainer = PanelContainer.new()
	_dock(nodCard, Control.PRESET_LEFT_WIDE)
	nodCard.offset_right = FLT_LEFT
	var nodScroll: ScrollContainer = ScrollContainer.new()
	nodScroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nodCard.add_child(nodScroll)
	nodParts = nodScroll
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodScroll.add_child(nodColumn)
	nodColumn.add_child(Ui.text("Parts: click one to put it on", 18))
	var pckParts: PackedStringArray = KitLibrary.all_parts()
	for strGroup: String in KitLibrary.STR_GROUPS:
		var nodGrid: GridContainer = null
		for strPart: String in pckParts:
			if KitLibrary.group_of(strPart) != strGroup:
				continue
			if nodGrid == null:
				var nodGroup: VBoxContainer = VBoxContainer.new()
				nodColumn.add_child(nodGroup)
				dicGroups[strGroup] = nodGroup
				nodGroup.add_child(Ui.text(strGroup, 20))
				nodGrid = GridContainer.new()
				nodGrid.columns = 3
				nodGroup.add_child(nodGrid)
			var nodButton: Button = Ui.button("", add_part.bind(strPart), 146.0)
			nodButton.custom_minimum_size.x = 110.0
			nodButton.clip_text = true
			nodButton.focus_mode = Control.FOCUS_NONE
			nodButton.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nodButton.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			nodButton.add_theme_font_size_override("font_size", 13)
			nodGrid.add_child(nodButton)
			dicButtons[strPart] = nodButton
			_label_button(strPart)


## Puts the groups for flying craft on top of the list, or back at the end.
func _sort_groups(bolFlying: bool) -> void:
	bolFlyingFirst = bolFlying
	var arrOrder: Array[String] = KitLibrary.STR_GROUPS.duplicate()
	if bolFlying:
		arrOrder = KitLibrary.STR_FLYING.duplicate()
		arrOrder.append_array(KitLibrary.STR_GROUPS.filter(func(strGroup: String) -> bool: return not KitLibrary.STR_FLYING.has(strGroup)))
	for strGroup: String in arrOrder:
		if dicGroups.has(strGroup):
			dicGroups[strGroup].move_to_front()
	nodParts.scroll_vertical = 0


func _label_button(strPart: String) -> void:
	if not dicButtons.has(strPart):
		return
	var strCost: String = "%d cr" % KitCosts.shared().cost_of(strPart) if KitCosts.shared().has_cost(strPart) else "no cost yet"
	var bolYours: bool = ModelOverride.has_override(VehicleKit.STR_ID + strPart)
	dicButtons[strPart].text = "%s\n%s%s" % [KitLibrary.title_of(strPart), strCost, ", yours" if bolYours else ""]
	dicButtons[strPart].tooltip_text = "%s, %s" % [strPart, strCost]


func _on_picture(strPart: String, texPicture: Texture2D) -> void:
	if dicButtons.has(strPart):
		dicButtons[strPart].icon = texPicture
