class_name PhoneVehiclesApp
extends PhoneApp
## The phone's vehicles: a button each to bring it to you. One that can't come is greyed out,
## with the reason under its name (CityPlayer.why_not).

const FLT_ROW: float = 78.0
## Up to this far away a vehicle that has come is "here", metres.
const FLT_NEARBY: float = 16.0

var nodPlayer: CityPlayer
## By CityPlayer.Mode.
var dicButtons: Dictionary[int, Button] = {}
var dicNotes: Dictionary[int, Label] = {}


func setup(nodPlayerIn: CityPlayer) -> void:
	strName = "Vehicles"
	nodPlayer = nodPlayerIn


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	for intWhich: int in CityPlayer.ARR_VEHICLES:
		var nodCard: PanelContainer = PanelContainer.new()
		nodCard.add_theme_stylebox_override("panel", CityPhone.box(Color(1.0, 1.0, 1.0, 0.06), Color.TRANSPARENT, 12.0))
		nodCard.custom_minimum_size = Vector2(0.0, FLT_ROW)
		nodCard.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(nodCard)
		var nodRow: HBoxContainer = HBoxContainer.new()
		nodRow.add_theme_constant_override("separation", 10)
		nodCard.add_child(nodRow)
		var nodWords: VBoxContainer = VBoxContainer.new()
		nodWords.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nodWords.alignment = BoxContainer.ALIGNMENT_CENTER
		nodRow.add_child(nodWords)
		nodWords.add_child(CityPhone.line(CityPlayer.STR_NAMES[intWhich].capitalize(), 20))
		var nodNote: Label = CityPhone.line("", 15)
		nodWords.add_child(nodNote)
		dicNotes[intWhich] = nodNote
		var nodButton: Button = CityPhone.button("Bring", _bring.bind(intWhich))
		nodButton.custom_minimum_size = Vector2(96.0, 46.0)
		nodButton.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		nodButton.size_flags_horizontal = Control.SIZE_SHRINK_END
		nodRow.add_child(nodButton)
		dicButtons[intWhich] = nodButton


func refresh() -> void:
	for intWhich: int in dicButtons:
		var strWhy: String = nodPlayer.why_not(intWhich)
		dicButtons[intWhich].disabled = strWhy != ""
		if strWhy != "":
			dicNotes[intWhich].text = strWhy
			continue
		var fltFar: float = nodPlayer.vehicle_distance(intWhich)
		dicNotes[intWhich].text = "Ready to come" if is_nan(fltFar) else "%s away" % CityWaypoint.metres_text(fltFar)


func _bring(intWhich: int) -> void:
	if nodPlayer.bring_vehicle(intWhich):
		var fltFar: float = nodPlayer.vehicle_distance(intWhich)
		if fltFar > FLT_NEARBY: # The microlight waits on a road.
			nodPlayer.say("Your %s is %s away" % [CityPlayer.STR_NAMES[intWhich], CityWaypoint.metres_text(fltFar)])
		else:
			nodPlayer.say("Your %s is here" % CityPlayer.STR_NAMES[intWhich])
	refresh()
