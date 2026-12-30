class_name Ui
extends RefCounted
## Shared look for the menus: rounded dark cards with a neon edge, big titles, plain labels.
## Adapted from SolarPunkGlider's Ui, in the city's night colours.

## Card background, neon edge and the accent (progress bars, highlights).
const COL_CARD: Color = Color(0.04, 0.03, 0.09)
const COL_EDGE: Color = Color(1.0, 0.22, 0.72)
const COL_ACCENT: Color = Color(0.25, 0.9, 1.0)
const COL_TEXT: Color = Color(0.9, 0.92, 1.0)
## Words that matter less, a block on a card, and the edge of a button that isn't picked.
const COL_SOFT: Color = Color(0.73, 0.75, 0.86)
const COL_BLOCK: Color = Color(0.105, 0.09, 0.2)
const COL_LINE: Color = Color(0.34, 0.31, 0.5)
const COL_INK: Color = Color(0.08, 0.03, 0.12)


static func theme() -> Theme:
	var resTheme: Theme = Theme.new()
	resTheme.default_font_size = 22
	tick_boxes(resTheme)
	return resTheme


## Gives a theme's tick boxes a light outline: Godot's own empty one is black, so it can't be seen on a dark card.
## Ticked, the box is filled and has a tick.
static func tick_boxes(resTheme: Theme) -> void:
	for bolFaint: bool in [false, true] as Array[bool]:
		var strEnd: String = "_disabled" if bolFaint else ""
		resTheme.set_icon("unchecked" + strEnd, "CheckBox", _tick_box(false, bolFaint))
		resTheme.set_icon("checked" + strEnd, "CheckBox", _tick_box(true, bolFaint))


## Drawn as an SVG, so that it stays sharp at any window size.
static func _tick_box(bolTicked: bool, bolFaint: bool) -> DPITexture:
	var strFill: String = (COL_ACCENT if bolTicked else COL_BLOCK).to_html(false)
	var strTick: String = "<path d='M6.5 12.5 L10.5 16.5 L17.5 8' fill='none' stroke='#%s' stroke-width='3'/>" % COL_INK.to_html(false) if bolTicked else ""
	return DPITexture.create_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24'><g opacity='%s'><rect x='2' y='2' width='20' height='20' rx='4' fill='#%s' stroke='#%s' stroke-width='2.5'/>%s</g></svg>" % [
		"0.45" if bolFaint else "1", strFill, COL_TEXT.to_html(false), strTick])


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


## A box to tick, calling cbOnToggle(on).
static func check(strText: String, bolOn: bool, cbOnToggle: Callable) -> CheckBox:
	var nodCheck: CheckBox = CheckBox.new()
	nodCheck.text = strText
	nodCheck.button_pressed = bolOn
	nodCheck.toggled.connect(cbOnToggle)
	return nodCheck


## Words that matter less, breaking where they need to.
static func soft(strText: String, intSize: int = 17) -> Label:
	var nodLabel: Label = text(strText, intSize)
	nodLabel.add_theme_color_override("font_color", COL_SOFT)
	nodLabel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return nodLabel


## A darker or lighter box with an edge: for blocks and buttons.
static func box(colFill: Color, colLine: Color, intLine: int, fltMargin: float) -> StyleBoxFlat:
	var resStyle: StyleBoxFlat = StyleBoxFlat.new()
	resStyle.bg_color = colFill
	resStyle.border_color = colLine
	resStyle.set_border_width_all(intLine)
	resStyle.set_corner_radius_all(9)
	resStyle.set_content_margin_all(fltMargin)
	return resStyle


## The same for a button, with more room beside its words than above and under them.
static func button_box(colFill: Color, colLine: Color, intLine: int, fltBeside: float) -> StyleBoxFlat:
	var resStyle: StyleBoxFlat = box(colFill, colLine, intLine, 8.0)
	resStyle.content_margin_left = fltBeside
	resStyle.content_margin_right = fltBeside
	return resStyle


## A block on a card, round one control.
static func block(nodInside: Control) -> PanelContainer:
	var nodPanel: PanelContainer = PanelContainer.new()
	nodPanel.add_theme_stylebox_override("panel", box(COL_BLOCK, COL_BLOCK, 0, 14.0))
	nodPanel.add_child(nodInside)
	return nodPanel


## The one button a screen is about: big, bright, with a white edge.
static func main_button(strText: String, cbOnPress: Callable, fltHeight: float = 70.0) -> Button:
	var nodButton: Button = button(strText, cbOnPress, fltHeight)
	nodButton.add_theme_font_size_override("font_size", 28)
	var colFill: Color = COL_EDGE.lightened(0.12)
	_colour_button(nodButton, box(colFill, Color.WHITE, 3, 8.0), box(colFill.lightened(0.25), Color.WHITE, 3, 8.0), box(colFill.darkened(0.15), Color.WHITE, 3, 8.0), COL_INK)
	return nodButton


## A plain button with an edge, for the rest of a screen.
static func side_button(strText: String, cbOnPress: Callable, fltHeight: float = 50.0, fltBeside: float = 18.0) -> Button:
	var nodButton: Button = button(strText, cbOnPress, fltHeight)
	_colour_button(nodButton, button_box(COL_BLOCK, COL_LINE, 2, fltBeside), button_box(COL_BLOCK.lightened(0.15), COL_LINE, 2, fltBeside), button_box(COL_BLOCK.lightened(0.25), COL_LINE, 2, fltBeside), COL_TEXT)
	nodButton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return nodButton


## One of a few to pick from: the picked one is light with a thick edge, the others dark.
static func pick_button(strText: String, objGroup: ButtonGroup, cbOnPick: Callable, fltHeight: float = 46.0) -> Button:
	var nodButton: Button = side_button(strText, cbOnPick, fltHeight, 6.0)
	nodButton.toggle_mode = true
	nodButton.button_group = objGroup
	var resPicked: StyleBoxFlat = button_box(COL_TEXT, COL_ACCENT, 4, 6.0)
	nodButton.add_theme_stylebox_override("pressed", resPicked)
	nodButton.add_theme_stylebox_override("hover_pressed", resPicked)
	for strColour: String in ["font_pressed_color", "font_hover_pressed_color"] as Array[String]:
		nodButton.add_theme_color_override(strColour, COL_INK)
	return nodButton


## A few to pick from, in rows of intColumns. cbOnPick gets the index.
static func picks(arrNames: Array[String], intPicked: int, cbOnPick: Callable, intColumns: int = 0, fltHeight: float = 46.0, intSize: int = 19) -> GridContainer:
	var nodGrid: GridContainer = GridContainer.new()
	nodGrid.columns = intColumns if intColumns > 0 else arrNames.size()
	nodGrid.add_theme_constant_override("h_separation", 8)
	nodGrid.add_theme_constant_override("v_separation", 8)
	nodGrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var objGroup: ButtonGroup = ButtonGroup.new()
	for intI: int in arrNames.size():
		var nodPick: Button = pick_button(arrNames[intI], objGroup, cbOnPick.bind(intI), fltHeight)
		nodPick.add_theme_font_size_override("font_size", intSize)
		nodPick.custom_minimum_size.x = 60.0
		nodPick.set_pressed_no_signal(intI == intPicked)
		nodGrid.add_child(nodPick)
	return nodGrid


static func _colour_button(nodButton: Button, resNormal: StyleBox, resHover: StyleBox, resPressed: StyleBox, colWords: Color) -> void:
	nodButton.add_theme_stylebox_override("normal", resNormal)
	nodButton.add_theme_stylebox_override("hover", resHover)
	nodButton.add_theme_stylebox_override("pressed", resPressed)
	# Outside the button's own edge, so that it shows on every one of them.
	var resFocus: StyleBoxFlat = box(Color.TRANSPARENT, COL_ACCENT, 3, 0.0)
	resFocus.draw_center = false
	resFocus.set_expand_margin_all(5.0)
	resFocus.set_corner_radius_all(13)
	nodButton.add_theme_stylebox_override("focus", resFocus)
	for strColour: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"] as Array[String]:
		nodButton.add_theme_color_override(strColour, colWords)
