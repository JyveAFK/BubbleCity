class_name PhoneTrinketsApp
extends PhoneApp
## The phone's trinkets: every one you have earned, what it does for you (+) and against you (-), and which you are
## wearing, wherever you are. At the pizza place each has a button to put it on or take it off (CourierTrinkets).

const FLT_ROW: float = 74.0

var objKit: CourierKit
var nodDelivery: CityDelivery
var nodSummary: Label
var nodNote: Label
var nodNone: Label
## By trinket id: [card, name, pro, con, button].
var dicRows: Dictionary[String, Array] = {}


func setup(objNewKit: CourierKit, nodDeliveryIn: CityDelivery) -> void:
	strName = "Trinkets"
	objKit = objNewKit
	nodDelivery = nodDeliveryIn


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	nodSummary = CityPhone.line("", 18)
	add_child(nodSummary)
	nodNote = CityPhone.line("", 14)
	add_child(nodNote)
	var nodScroll: ScrollContainer = ScrollContainer.new()
	nodScroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodScroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(nodScroll)
	var nodList: VBoxContainer = VBoxContainer.new()
	nodList.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodList.add_theme_constant_override("separation", 6)
	nodScroll.add_child(nodList)
	nodNone = Ui.text("None yet. Now and then someone sends an odd request to your phone, in Orders. Fetch what they have and bring it where it goes, in time and in one piece, and you get one.", 16)
	nodNone.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nodNone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodList.add_child(nodNone)
	for strId: String in objKit.objTrinkets.resSettings.all_ids():
		dicRows[strId] = _row(nodList, strId)


func _row(nodList: Control, strId: String) -> Array:
	var nodCard: PanelContainer = PanelContainer.new()
	nodCard.add_theme_stylebox_override("panel", CityPhone.box(Color(1.0, 1.0, 1.0, 0.06), Color.TRANSPARENT, 12.0))
	nodCard.custom_minimum_size = Vector2(0.0, FLT_ROW)
	nodCard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodList.add_child(nodCard)
	var nodRow: HBoxContainer = HBoxContainer.new()
	nodRow.add_theme_constant_override("separation", 6)
	nodCard.add_child(nodRow)
	var nodWords: VBoxContainer = VBoxContainer.new()
	nodWords.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodWords.alignment = BoxContainer.ALIGNMENT_CENTER
	nodWords.add_theme_constant_override("separation", 0)
	nodRow.add_child(nodWords)
	var arrOut: Array = [nodCard]
	for intSize: int in [17, 13, 13]:
		var nodLine: Label = CityPhone.line("", intSize)
		if intSize == 13:
			nodLine.clip_text = false
			nodLine.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
			nodLine.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nodWords.add_child(nodLine)
		arrOut.append(nodLine)
	var nodButton: Button = CityPhone.button("", _press.bind(strId))
	nodButton.custom_minimum_size = Vector2(84.0, 42.0)
	nodButton.add_theme_font_size_override("font_size", 15)
	nodButton.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nodButton.size_flags_horizontal = Control.SIZE_SHRINK_END
	nodRow.add_child(nodButton)
	arrOut.append(nodButton)
	return arrOut


func refresh() -> void:
	var objTrinkets: CourierTrinkets = objKit.objTrinkets
	var arrOwned: Array[String] = objTrinkets.owned()
	var arrWorn: Array[String] = objTrinkets.worn()
	var bolHere: bool = nodDelivery.at_counter()
	nodSummary.text = "Wearing %d of %d" % [arrWorn.size(), objTrinkets.resSettings.intWorn]
	nodNote.text = "You are at your pizza place: change them here" if bolHere else "Change them at your pizza place"
	nodNone.visible = arrOwned.is_empty()
	for strId: String in dicRows:
		var arrRow: Array = dicRows[strId]
		arrRow[0].visible = arrOwned.has(strId)
		if not arrRow[0].visible:
			continue
		var bolWorn: bool = arrWorn.has(strId)
		arrRow[1].text = "%s%s" % ["* " if bolWorn else "", objTrinkets.name_of(strId)]
		arrRow[2].text = "+ %s" % objTrinkets.resSettings.by_id(strId).strPro
		arrRow[3].text = "- %s" % objTrinkets.con_of(strId)
		arrRow[4].text = ("Take off" if bolHere else "Worn") if bolWorn else "Wear"
		arrRow[4].visible = bolHere or bolWorn
		arrRow[4].disabled = not bolHere or (not bolWorn and not objTrinkets.can_wear(strId))


func _press(strId: String) -> void:
	if nodDelivery.at_counter():
		objKit.objTrinkets.toggle(strId)
	refresh()
