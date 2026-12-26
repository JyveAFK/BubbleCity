class_name TooBrightScreen
extends Control
## Shown instead of the city when the night runs on machine time and it is day there. Added by the
## title scene; Back (or Esc) returns to the title.

signal closed

const STR_MESSAGE: String = "The light is too bright, come back later when the dark arrives."
const COL_SKY: Color = Color(1.0, 0.97, 0.86)
const COL_GLARE: Color = Color(1.0, 0.84, 0.5)
const COL_INK: Color = Color(0.3, 0.2, 0.14)

var nodHours: Label
var nodBack: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Ui.theme()
	var resGradient: Gradient = Gradient.new()
	resGradient.set_color(0, Color.WHITE)
	resGradient.set_color(1, COL_GLARE)
	resGradient.add_point(0.35, COL_SKY)
	var texGlare: GradientTexture2D = GradientTexture2D.new()
	texGlare.gradient = resGradient
	texGlare.fill = GradientTexture2D.FILL_RADIAL
	texGlare.fill_from = Vector2(0.5, 0.42)
	texGlare.fill_to = Vector2(1.15, 0.42)
	var nodGlare: TextureRect = TextureRect.new()
	nodGlare.texture = texGlare
	nodGlare.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(nodGlare)
	nodGlare.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var nodCentre: CenterContainer = CenterContainer.new()
	add_child(nodCentre)
	nodCentre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.add_theme_constant_override("separation", 30)
	nodCentre.add_child(nodColumn)
	var nodMessage: Label = _line(STR_MESSAGE, 46)
	nodMessage.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nodMessage.custom_minimum_size = Vector2(900, 0)
	nodColumn.add_child(nodMessage)
	nodHours = _line("", 22)
	nodColumn.add_child(nodHours)
	nodBack = Ui.button("Back", func() -> void: closed.emit(), 52.0)
	nodBack.custom_minimum_size.x = 220.0
	nodBack.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	nodColumn.add_child(nodBack)
	hide()


func open(resNight: NightSettings) -> void:
	nodHours.text = "It is %s here. Night runs from %s to %s." % [NightSettings.hour_text(CityNight.clock_hour()),
		NightSettings.hour_text(resNight.fltNightFrom), NightSettings.hour_text(resNight.fltNightTo)]
	show()
	nodBack.grab_focus.call_deferred()


func _unhandled_input(evInput: InputEvent) -> void:
	if visible and evInput.is_action_pressed("city_pause"):
		get_viewport().set_input_as_handled()
		closed.emit()


func _line(strText: String, intSize: int) -> Label:
	var nodLabel: Label = Ui.text(strText, intSize)
	nodLabel.add_theme_color_override("font_color", COL_INK)
	nodLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return nodLabel
