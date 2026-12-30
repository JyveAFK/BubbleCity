class_name TabbedCard
extends PanelContainer
## A settings card with its title on top, a row of tabs under it and Back at the bottom. Only the part between
## scrolls, so the title, tabs and Back are always in view. The card keeps one size whichever tab is open.
## It knows nothing about this game and needs only `ui.gd`: docs/OPTIONS_SCREEN.md says how to use it in another.
##
## Drop it in: extend it, call make_card() in _ready, then add_tab() for each tab and fill the column it returns.
## Arrows and Enter pick a tab, LB and RB on a pad go to the one before or after.

signal closed

## The card, where the window has the room; and what is left free round it at least.
const VC2_CARD: Vector2 = Vector2(1100.0, 760.0)
const FLT_ROUND: float = 24.0
## How wide the rows of a plain tab get; they stand in the middle.
const FLT_ROWS: float = 760.0

var nodTabRow: HBoxContainer
var nodPages: PanelContainer
var nodBack: Button
var objTabGroup: ButtonGroup = ButtonGroup.new()
var arrTabs: Array[Button] = []
var arrPages: Array[ScrollContainer] = []
var intOpen: int = 0


func make_card(strTitle: String) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", Ui.card_style(0.92))
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var nodOuter: VBoxContainer = VBoxContainer.new()
	nodOuter.add_theme_constant_override("separation", 16)
	add_child(nodOuter)
	nodOuter.add_child(Ui.title(strTitle, 36))
	nodTabRow = HBoxContainer.new()
	nodTabRow.add_theme_constant_override("separation", 8)
	nodOuter.add_child(nodTabRow)
	nodPages = PanelContainer.new()
	nodPages.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	nodPages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodOuter.add_child(nodPages)
	nodBack = Ui.side_button("Back", go_back)
	nodOuter.add_child(nodBack)
	get_viewport().size_changed.connect(_fit)
	_fit()
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree() and not arrTabs.is_empty():
			arrTabs[intOpen].grab_focus.call_deferred())


## Adds a tab and returns the column its rows go in. fltWidest 0: as wide as the card.
func add_tab(strName: String, fltWidest: float = FLT_ROWS) -> VBoxContainer:
	var intTab: int = arrTabs.size()
	var nodTab: Button = Ui.pick_button(strName, objTabGroup, open_tab.bind(intTab))
	nodTabRow.add_child(nodTab)
	arrTabs.append(nodTab)
	var nodPage: ScrollContainer = ScrollContainer.new()
	nodPage.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nodPage.follow_focus = true
	nodPages.add_child(nodPage)
	arrPages.append(nodPage)
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.add_theme_constant_override("separation", 12)
	nodColumn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodColumn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if fltWidest > 0.0:
		nodColumn.custom_minimum_size.x = fltWidest
		nodColumn.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	nodPage.add_child(nodColumn)
	open_tab(intOpen)
	return nodColumn


func open_tab(intTab: int) -> void:
	intOpen = intTab
	for intI: int in arrPages.size():
		arrPages[intI].visible = intI == intTab
		# Without a signal the group doesn't let go of the last one, so every tab is set (LB and RB come this way).
		arrTabs[intI].set_pressed_no_signal(intI == intTab)


func go_back() -> void:
	closed.emit()


## As big as the window lets it be.
func _fit() -> void:
	custom_minimum_size = VC2_CARD.min(get_viewport_rect().size - Vector2.ONE * FLT_ROUND * 2.0)
	reset_size()


func _unhandled_input(evInput: InputEvent) -> void:
	var evPad: InputEventJoypadButton = evInput as InputEventJoypadButton
	if evPad == null or not evPad.pressed or not is_visible_in_tree() or arrTabs.is_empty():
		return
	var intStep: int = int(evPad.button_index == JOY_BUTTON_RIGHT_SHOULDER) - int(evPad.button_index == JOY_BUTTON_LEFT_SHOULDER)
	if intStep == 0:
		return
	get_viewport().set_input_as_handled()
	open_tab(posmod(intOpen + intStep, arrTabs.size()))
	arrTabs[intOpen].grab_focus()
