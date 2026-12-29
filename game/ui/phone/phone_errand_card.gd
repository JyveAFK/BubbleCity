class_name PhoneErrandCard
extends PanelContainer
## A card in the phone's Orders app for somebody's errand (OddRequests, VehicleMissions): a title, what they say, how things stand,
## and two buttons, for yes or go and for no.

var nodTitle: Label
var nodWords: Label
var nodState: Label
var nodYes: Button
var nodNo: Button


func setup(cbYes: Callable, cbNo: Callable) -> void:
	var resFace: StyleBoxFlat = CityPhone.box(Color(1.0, 1.0, 1.0, 0.1), Ui.COL_ACCENT, 12.0)
	resFace.set_border_width_all(2)
	add_theme_stylebox_override("panel", resFace)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.add_theme_constant_override("separation", 4)
	add_child(nodColumn)
	nodTitle = _words(nodColumn, 17)
	nodWords = _words(nodColumn, 15)
	nodState = _words(nodColumn, 14)
	var nodButtons: HBoxContainer = HBoxContainer.new()
	nodButtons.add_theme_constant_override("separation", 6)
	nodColumn.add_child(nodButtons)
	nodYes = CityPhone.button("", cbYes)
	nodNo = CityPhone.button("", cbNo)
	for nodButton: Button in [nodYes, nodNo]:
		nodButton.custom_minimum_size = Vector2(0.0, 40.0)
		nodButton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nodButtons.add_child(nodButton)


static func _words(nodColumn: Control, intSize: int) -> Label:
	var nodOut: Label = Ui.text("", intSize)
	nodOut.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nodOut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodColumn.add_child(nodOut)
	return nodOut


## Asked, and waiting for an answer.
func ask(strTitle: String, strWords: String, strState: String) -> void:
	_fill(strTitle, strWords, strState)
	nodYes.text = "I'll do it"
	nodYes.disabled = false
	nodNo.text = "No thanks"


## Under way. bolHeading: the way there is set already.
func follow(strTitle: String, strWords: String, strState: String, bolHeading: bool) -> void:
	_fill(strTitle, strWords, strState)
	nodYes.text = "Going" if bolHeading else "Go"
	nodYes.disabled = bolHeading
	nodNo.text = "Give up"


func _fill(strTitle: String, strWords: String, strState: String) -> void:
	nodTitle.text = strTitle
	nodWords.text = strWords
	nodState.text = strState
