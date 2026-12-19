class_name Ui
extends RefCounted
## Shared look for the menus: rounded dark cards with a neon edge, big titles, plain labels.
## Adapted from SolarPunkGlider's Ui, in the city's night colours.

## Card background, neon edge and the accent (progress bars, highlights).
const COL_CARD: Color = Color(0.04, 0.03, 0.09)
const COL_EDGE: Color = Color(1.0, 0.22, 0.72)
const COL_ACCENT: Color = Color(0.25, 0.9, 1.0)
const COL_TEXT: Color = Color(0.9, 0.92, 1.0)


static func theme() -> Theme:
	var resTheme: Theme = Theme.new()
	resTheme.default_font_size = 22
	return resTheme


## The card's panel style, at a given opacity.
static func card_style(fltAlpha: float = 0.8) -> StyleBoxFlat:
	var resStyle: StyleBoxFlat = StyleBoxFlat.new()
	resStyle.bg_color = Color(COL_CARD, fltAlpha)
	resStyle.border_color = Color(COL_EDGE, maxf(fltAlpha, 0.85))
	resStyle.border_width_top = 4
	resStyle.set_corner_radius_all(14)
	resStyle.set_content_margin_all(28)
	resStyle.shadow_color = Color(COL_EDGE, 0.18)
	resStyle.shadow_size = 12
	return resStyle


static func card(nodParent: Control, fltAlpha: float = 0.8) -> PanelContainer:
	var nodPanel: PanelContainer = PanelContainer.new()
	nodPanel.add_theme_stylebox_override("panel", card_style(fltAlpha))
	nodPanel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	nodPanel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	nodPanel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.add_theme_constant_override("separation", 14)
	nodPanel.add_child(nodColumn)
	if nodParent != null:
		nodParent.add_child(nodPanel)
	return nodPanel


static func title(strText: String, intSize: int = 44) -> Label:
	var nodLabel: Label = Label.new()
	nodLabel.text = strText
	nodLabel.add_theme_font_size_override("font_size", intSize)
	nodLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nodLabel.add_theme_color_override("font_color", COL_TEXT)
	nodLabel.add_theme_color_override("font_shadow_color", Color(COL_EDGE, 0.55))
	nodLabel.add_theme_constant_override("shadow_offset_x", 0)
	nodLabel.add_theme_constant_override("shadow_offset_y", 3)
	return nodLabel


static func text(strText: String, intSize: int = 22) -> Label:
	var nodLabel: Label = Label.new()
	nodLabel.text = strText
	nodLabel.add_theme_font_size_override("font_size", intSize)
	nodLabel.add_theme_color_override("font_color", COL_TEXT)
	return nodLabel


static func button(strText: String, cbOnPress: Callable, fltHeight: float = 0.0) -> Button:
	var nodButton: Button = Button.new()
	nodButton.text = strText
	if fltHeight > 0.0:
		nodButton.custom_minimum_size = Vector2(0, fltHeight)
	nodButton.pressed.connect(cbOnPress)
	return nodButton


## A row: a fixed-width label, then the control.
static func row(strLabel: String, nodControl: Control, fltLabelWidth: float = 190.0) -> HBoxContainer:
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 12)
	var nodLabel: Label = text(strLabel)
	nodLabel.custom_minimum_size = Vector2(fltLabelWidth, 0)
	nodRow.add_child(nodLabel)
	nodControl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodRow.add_child(nodControl)
	return nodRow


static func options(arrNames: Array[String], intSelected: int, cbOnSelect: Callable) -> OptionButton:
	var nodOptions: OptionButton = OptionButton.new()
	for strName: String in arrNames:
		nodOptions.add_item(strName)
	nodOptions.selected = intSelected
	nodOptions.item_selected.connect(cbOnSelect)
	return nodOptions


## A slider from fltMin to fltMax, calling cbOnChange(value) as it moves.
static func slider(fltValue: float, fltMin: float, fltMax: float, fltStep: float, cbOnChange: Callable) -> HSlider:
	var nodSlider: HSlider = HSlider.new()
	nodSlider.min_value = fltMin
	nodSlider.max_value = fltMax
	nodSlider.step = fltStep
	nodSlider.value = fltValue
	nodSlider.custom_minimum_size = Vector2(200, 28)
	nodSlider.value_changed.connect(cbOnChange)
	return nodSlider
