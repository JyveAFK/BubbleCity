class_name TeleportPopup
extends Control
## A small card for teleporting (T in the city): type world coordinates "x, z" in metres, or
## with km ("1000km, -20km"), or a cell id "cell 12, -3", then Enter. Emits teleport_to with
## world metres (64-bit floats); Esc or Cancel closes it.
##
## With CityWorld's bolDebugTools on (add_finder), a list to find the nearest airport, skyport,
## golf course, beach, landmark, service station or mountain road (CityFinder) and fill its coordinates in; Go then takes you there.
## Type in the box over its list to narrow that down; Enter there looks for the one picked, and Enter again goes.

signal teleport_to(fltX: float, fltZ: float)
signal teleport_to_cell(vc2iCell: Vector2i)
signal closed

var nodCard: PanelContainer
var nodEntry: LineEdit
var nodNote: Label
## Where the search starts from, world metres.
var fltFromX: float = 0.0
var fltFromZ: float = 0.0

var _objLayout: CityLayout
var _nodFindPart: VBoxContainer
var _nodFilter: LineEdit
var _nodKinds: ItemList
var _nodFind: Button
## What is picked in the list, as CityFinder numbers it, or -1; and what is being looked for.
var _intWhat: int = 0
var _intAsked: int = 0
var _objFinder: CityFinder
var _intTask: int = -1
## The search's answer, written by the worker and read once its task is done.
var _arrFound: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Ui.theme()
	nodCard = Ui.card(self, 0.92)
	nodCard.custom_minimum_size = Vector2(560, 0)
	var nodColumn: VBoxContainer = nodCard.get_child(0) as VBoxContainer
	nodColumn.add_child(Ui.title("Teleport", 32))
	nodColumn.add_child(Ui.text("World x, z in metres from the start (east, south),\ne.g. 2500, -800 or 1000km, 0 or cell 12, -3", 16))
	nodEntry = LineEdit.new()
	nodEntry.placeholder_text = "x, z"
	nodEntry.text_submitted.connect(func(_strText: String) -> void: _submit())
	nodColumn.add_child(nodEntry)
	nodNote = Ui.text("", 16)
	nodNote.add_theme_color_override("font_color", Ui.COL_EDGE)
	nodColumn.add_child(nodNote)
	_nodFindPart = VBoxContainer.new()
	_nodFindPart.add_theme_constant_override("separation", 8)
	_nodFindPart.hide()
	nodColumn.add_child(_nodFindPart)
	var nodButtons: HBoxContainer = HBoxContainer.new()
	nodButtons.add_theme_constant_override("separation", 12)
	var nodGo: Button = Ui.button("Go", _submit, 44.0)
	nodGo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodButtons.add_child(nodGo)
	var nodCancel: Button = Ui.button("Cancel", close, 44.0)
	nodCancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodButtons.add_child(nodCancel)
	nodColumn.add_child(nodButtons)
	hide()


## Debug: adds the "Find nearest" list, with a box to narrow it down.
func add_finder(objLayoutIn: CityLayout) -> void:
	_objLayout = objLayoutIn
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 12)
	_nodFindPart.add_child(nodRow)
	_nodFilter = LineEdit.new()
	_nodFilter.placeholder_text = "Search the list, e.g. graveyard"
	_nodFilter.clear_button_enabled = true
	_nodFilter.keep_editing_on_text_submit = true
	_nodFilter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nodFilter.text_changed.connect(_narrow)
	_nodFilter.text_submitted.connect(func(strText: String) -> void:
		_narrow(strText)
		_start_find())
	nodRow.add_child(_nodFilter)
	_nodFind = Ui.button("Find nearest", _start_find, 44.0)
	nodRow.add_child(_nodFind)
	_nodKinds = ItemList.new()
	_nodKinds.custom_minimum_size = Vector2(0, 200)
	_nodKinds.item_selected.connect(func(intRow: int) -> void: _intWhat = _nodKinds.get_item_metadata(intRow))
	_nodKinds.item_activated.connect(func(_intRow: int) -> void: _start_find())
	_nodFindPart.add_child(_nodKinds)
	_narrow("")
	_nodFindPart.show()


## Lists the kinds from A to Z, only those with every typed word in their name, in any order. What was picked stays picked
## while it is still there; otherwise the first one is.
func _narrow(strTyped: String) -> void:
	var pckWords: PackedStringArray = strTyped.to_lower().split(" ", false)
	var arrNames: Array[String] = CityFinder.names()
	var arrOrder: Array = range(arrNames.size())
	arrOrder.sort_custom(func(intA: int, intB: int) -> bool: return arrNames[intA].naturalnocasecmp_to(arrNames[intB]) < 0)
	var intPick: int = 0
	_nodKinds.clear()
	for intKind: int in arrOrder:
		var strName: String = arrNames[intKind].to_lower()
		var bolFits: bool = true
		for strWord: String in pckWords:
			bolFits = bolFits and strName.contains(strWord)
		if not bolFits:
			continue
		var intRow: int = _nodKinds.add_item(arrNames[intKind])
		_nodKinds.set_item_metadata(intRow, intKind)
		if intKind == _intWhat:
			intPick = intRow
	var bolAny: bool = _nodKinds.item_count > 0
	_intWhat = _nodKinds.get_item_metadata(intPick) if bolAny else -1
	if bolAny:
		_nodKinds.select(intPick)
		_nodKinds.ensure_current_is_visible.call_deferred()
	_nodFind.disabled = not bolAny or _intTask >= 0
	if _intTask < 0:
		nodNote.text = "" if bolAny else "Nothing in the list is called that"


func _start_find() -> void:
	if _intTask >= 0 or _intWhat < 0:
		return
	_nodFind.disabled = true
	nodNote.text = "Looking..."
	_intAsked = _intWhat
	_objFinder = CityFinder.new()
	_intTask = WorkerThreadPool.add_task(_find.bind(_objFinder, _intAsked, fltFromX, fltFromZ), false, "Find nearest")


## On a worker thread.
func _find(objFinder: CityFinder, intWhat: int, fltX: float, fltZ: float) -> void:
	_arrFound = objFinder.find(_objLayout, intWhat, fltX, fltZ)


func _process(_fltDelta: float) -> void:
	if _intTask < 0 or not WorkerThreadPool.is_task_completed(_intTask):
		return
	WorkerThreadPool.wait_for_task_completion(_intTask)
	_intTask = -1
	_nodFind.disabled = _intWhat < 0
	if _objFinder.bolStop:
		nodNote.text = ""
		return
	if _arrFound.is_empty():
		nodNote.text = "This map has no beaches" if _intAsked == CityFinder.INT_BEACH and not _objLayout.objBeach.enabled() else "None found within reach"
		return
	nodEntry.text = "%.0f, %.0f" % [_arrFound[1], _arrFound[2]]
	nodNote.text = "%s, %.1f km away. Press Go." % [_arrFound[0], float(_arrFound[3]) / 1000.0]
	nodEntry.grab_focus()
	print("[TeleportPopup] Nearest: %s at %.0f, %.0f" % [_arrFound[0], _arrFound[1], _arrFound[2]])


func _exit_tree() -> void:
	if _intTask >= 0:
		_objFinder.bolStop = true
		WorkerThreadPool.wait_for_task_completion(_intTask)
		_intTask = -1


func open(strCurrent: String) -> void:
	nodEntry.text = strCurrent
	nodNote.text = ""
	show()
	nodEntry.grab_focus.call_deferred()
	nodEntry.select_all.call_deferred()


func close() -> void:
	_stop_find()
	hide()
	closed.emit()


## A search still going on when the card goes is dropped.
func _stop_find() -> void:
	if _intTask >= 0:
		_objFinder.bolStop = true


func _unhandled_input(evInput: InputEvent) -> void:
	if visible and evInput.is_action_pressed("city_pause"):
		get_viewport().set_input_as_handled()
		close()


func _submit() -> void:
	var strText: String = nodEntry.text.strip_edges().to_lower()
	var bolCell: bool = strText.begins_with("cell")
	if bolCell:
		strText = strText.trim_prefix("cell").strip_edges()
	var arrParts: PackedStringArray = strText.replace(";", ",").split(",", false)
	if arrParts.size() != 2:
		nodNote.text = "Two numbers please: x, z"
		return
	var arrValues: Array[float] = []
	for strPart: String in arrParts:
		var strP: String = strPart.strip_edges().replace(" ", "")
		var fltScale: float = 1.0
		if strP.ends_with("km"):
			fltScale = 1000.0
			strP = strP.trim_suffix("km")
		elif strP.ends_with("m"):
			strP = strP.trim_suffix("m")
		if not strP.is_valid_float():
			nodNote.text = "'%s' isn't a number" % strPart.strip_edges()
			return
		arrValues.append(strP.to_float() * fltScale)
	_stop_find()
	hide()
	if bolCell:
		teleport_to_cell.emit(Vector2i(roundi(arrValues[0]), roundi(arrValues[1])))
	else:
		teleport_to.emit(arrValues[0], arrValues[1])
	closed.emit()
