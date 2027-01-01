class_name ConfirmPopup
extends Control
## A yes / no question over the game, such as "Back to title?". Works with the mouse, keys and
## a pad. No has the focus, so a stray Enter or pad A keeps playing; Esc, pad B or Start also
## answer No. Call ask() and await it: true for Yes. Adapted from SolarPunkGlider's.

signal answered(bolYes: bool)

var nodQuestion: Label
var nodDetail: Label
var nodYes: Button
var nodNo: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Ui.theme()
	var nodShade: ColorRect = ColorRect.new()
	nodShade.color = Color(0.02, 0.0, 0.05, 0.45)
	add_child(nodShade)
	nodShade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var nodCard: PanelContainer = Ui.card(self, 0.92)
	var nodColumn: VBoxContainer = nodCard.get_child(0) as VBoxContainer
	nodQuestion = Ui.title("", 36)
	nodColumn.add_child(nodQuestion)
	nodDetail = Ui.text("", 20)
	nodDetail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodColumn.add_child(nodDetail)
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.alignment = BoxContainer.ALIGNMENT_CENTER
	nodRow.add_theme_constant_override("separation", 24)
	nodColumn.add_child(nodRow)
	nodYes = Ui.button("Yes", func() -> void: _answer(true), 56.0)
	nodYes.custom_minimum_size.x = 140.0
	nodRow.add_child(nodYes)
	nodNo = Ui.button("No", func() -> void: _answer(false), 56.0)
	nodNo.custom_minimum_size.x = 140.0
	nodRow.add_child(nodNo)
	nodCard.custom_minimum_size = Vector2(360, 0)
	# The arrows and Tab stay on the two answers, not on what is behind.
	for nodButton: Button in [nodYes, nodNo] as Array[Button]:
		var nodOther: Button = nodNo if nodButton == nodYes else nodYes
		for intSide: Side in [SIDE_LEFT, SIDE_RIGHT] as Array[Side]:
			nodButton.set_focus_neighbor(intSide, nodButton.get_path_to(nodOther))
		for intSide: Side in [SIDE_TOP, SIDE_BOTTOM] as Array[Side]:
			nodButton.set_focus_neighbor(intSide, NodePath("."))
		nodButton.focus_next = nodButton.get_path_to(nodOther)
		nodButton.focus_previous = nodButton.get_path_to(nodOther)
	hide()


## Shows the question, with more about it under it if given, and waits for the answer: true for Yes, false for No.
func ask(strQuestion: String, strDetail: String = "", strYes: String = "Yes", strNo: String = "No") -> bool:
	nodQuestion.text = strQuestion
	nodDetail.text = strDetail
	nodDetail.visible = strDetail != ""
	nodYes.text = strYes
	nodNo.text = strNo
	show()
	nodNo.grab_focus.call_deferred()
	var bolYes: bool = await answered
	return bolYes


func _answer(bolYes: bool) -> void:
	if not visible:
		return
	hide()
	answered.emit(bolYes)


func _unhandled_input(evInput: InputEvent) -> void:
	if not visible:
		return
	if evInput.is_action_pressed("ui_cancel") or evInput.is_action_pressed("city_pause"):
		get_viewport().set_input_as_handled()
		_answer(false)
