class_name TeleportPopup
extends Control
## A small card for teleporting (T in the city): type world coordinates "x, z" in metres, or
## with km ("1000km, -20km"), or a cell id "cell 12, -3", then Enter. Emits teleport_to with
## world metres (64-bit floats); Esc or Cancel closes it.

signal teleport_to(fltX: float, fltZ: float)
signal teleport_to_cell(vc2iCell: Vector2i)
signal closed

var nodCard: PanelContainer
var nodEntry: LineEdit
var nodNote: Label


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


func open(strCurrent: String) -> void:
	nodEntry.text = strCurrent
	nodNote.text = ""
	show()
	nodEntry.grab_focus.call_deferred()
	nodEntry.select_all.call_deferred()


func close() -> void:
	hide()
	closed.emit()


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
	hide()
	if bolCell:
		teleport_to_cell.emit(Vector2i(roundi(arrValues[0]), roundi(arrValues[1])))
	else:
		teleport_to.emit(arrValues[0], arrValues[1])
	closed.emit()
