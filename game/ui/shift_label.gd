class_name ShiftLabel
extends Label
## The time on the game's clock and what is left of the shift, under the compass. Only on a full
## night, which has shifts.

const FLT_TOP: float = 150.0

var nodClock: NightClock


func setup(nodClockIn: NightClock) -> void:
	nodClock = nodClockIn


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_theme_font_size_override("font_size", 16)
	add_theme_color_override("font_color", Ui.COL_TEXT)
	add_theme_color_override("font_outline_color", Ui.COL_CARD)
	add_theme_constant_override("outline_size", 6)
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_right = -16.0
	offset_top = FLT_TOP


func _process(_fltDelta: float) -> void:
	visible = nodClock.has_shifts()
	if visible:
		var strNew: String = "%s\nShift %d: %s" % [NightSettings.watch_text(nodClock.hour()), nodClock.intShift + 1, nodClock.left_text()]
		if strNew != text:
			text = strNew
