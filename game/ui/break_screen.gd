class_name BreakScreen
extends Control
## The break at the pizza place between two shifts: the game is paused and saved, and time stands
## still until you get ready for the next shift (StartScreen), or go back to the title and carry on another day
## (SavedGame). World opens it when CityHome says you are there.

signal next_pressed
signal later_pressed
signal title_pressed

var nodTitle: Label
var nodText: Label
var nodNext: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Ui.theme()
	var nodShade: ColorRect = ColorRect.new()
	nodShade.color = Color(0.02, 0.0, 0.05, 0.5)
	add_child(nodShade)
	nodShade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var nodCard: PanelContainer = Ui.card(self, 0.9)
	nodCard.custom_minimum_size = Vector2(560, 0)
	var nodColumn: VBoxContainer = nodCard.get_child(0) as VBoxContainer
	nodTitle = Ui.title("", 40)
	nodColumn.add_child(nodTitle)
	nodText = Ui.text("", 20)
	nodText.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodColumn.add_child(nodText)
	nodNext = Ui.button("", func() -> void: next_pressed.emit(), 58.0)
	nodColumn.add_child(nodNext)
	nodColumn.add_child(Ui.button("Not yet: stay out a while", func() -> void: later_pressed.emit(), 46.0))
	nodColumn.add_child(Ui.button("Back to title", func() -> void: title_pressed.emit(), 46.0))
	hide()


## Shows it for the shift that is over. bolSaved: whether the game could be saved.
func open(nodClock: NightClock, nodDelivery: CityDelivery, bolSaved: bool) -> void:
	var resNight: NightSettings = nodClock.resSettings
	var bolLast: bool = nodClock.is_last_shift()
	var intNext: int = 0 if bolLast else nodClock.intShift + 1
	nodTitle.text = "Night %d is done" % (nodClock.intNight + 1) if bolLast else "Shift %d of %d is done" % [nodClock.intShift + 1, resNight.intShifts]
	var strEarned: String = "%s\nYou have %d credits" % [nodDelivery.shift_text(), nodDelivery.intCredits]
	if nodDelivery.carried() > 0:
		strEarned += "\nStill to deliver: %d. The time for it stands still too." % nodDelivery.carried()
	nodText.text = "%s\n\nIt's %s. Put your feet up: time stands still\nuntil you're ready to go again.\n\n%s" % [strEarned, NightSettings.watch_text(nodClock.hour()),
		"Your game is saved." if bolSaved else "Your game could NOT be saved."]
	nodNext.text = "%s: %s to %s" % ["Get ready for night %d" % (nodClock.intNight + 2) if bolLast else "Get ready for shift %d" % (intNext + 1),
		NightSettings.watch_text(resNight.hour_at(float(intNext) / float(resNight.intShifts))),
		NightSettings.watch_text(resNight.hour_at(float(intNext + 1) / float(resNight.intShifts)))]
	show()
	nodNext.grab_focus.call_deferred()


func _unhandled_input(evInput: InputEvent) -> void:
	if visible and evInput.is_action_pressed("city_pause"):
		get_viewport().set_input_as_handled()
		later_pressed.emit()
