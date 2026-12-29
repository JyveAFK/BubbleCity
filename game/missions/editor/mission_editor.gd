class_name MissionEditor
extends Control
## The mission editor: make and change the missions (Mission): the news, the jobs that come with it and the ones by phone. Open
## mission_editor.tscn and press F6. Nothing in the game leads here.
##
## All the missions are on the left, the one that is open in the middle (MissionForm, whose lines are in MissionFields), and on the right
## what it comes to in plain words, what can't work (MissionChecks) and how it looks on the phone. Missions are saved in
## game/missions/list/ (MissionLibrary), so run it from the project: an exported game can't write there. Try it starts the game with the
## mission under way (MissionTry); the pause menu there comes back here with everything as it was, saved or not. How to use it:
## docs/MISSION_EDITOR.md.

const STR_WORLD: String = "res://game/world.tscn"
const INT_UNDO_MOST: int = 200
## Changes of the same line within this long are one step to undo, seconds.
const FLT_ONE_STEP: float = 0.8
const FLT_LEFT: float = 330.0
const FLT_RIGHT: float = 440.0
const STR_GROUPS: Array[String] = ["NEWS", "WITH THE NEWS", "BY PHONE", "FOR A WHOLE SHIFT", "PARTS OF A WHOLE SHIFT"]
## The made-up night the phone's card is shown for: the way there, metres, and what the places are called.
const FLT_SAMPLE_FAR: float = 1500.0
const STR_SAMPLE_PLACE: String = "Corb Hill"
const STR_SAMPLE_DOOR: String = "14 Rune Parkway"

## What was open when Try it was pressed, to come back to.
static var dicKept: Dictionary = {}

var resMission: Mission = null
## The file it came from, or "".
var strPath: String = ""
## Every state so far, for undo: arrHistory[intNow] is a copy of resMission.
var arrHistory: Array[Mission] = []
var intNow: int = 0
## Which of them is in the file, or -1.
var intSaved: int = -1
var strLastChange: String = ""
var fltSinceChange: float = 0.0
var fltMessage: float = 0.0
## What each line of the list stands for: a file, or "" for a heading.
var arrListed: Array[String] = []

var nodList: ItemList
var nodForm: MissionForm
var nodTitle: Label
var nodMessage: Label
var nodUndo: Button
var nodRedo: Button
var nodSummary: Label
var nodProblems: Label
var nodHints: Label
var nodNewsCard: PanelContainer
var nodNewsText: Label
var nodJobCard: PhoneErrandCard
## Only says how a job looks on the phone: it is never in the tree.
var nodSample: MissionRunner


func _enter_tree() -> void:
	get_tree().physics_interpolation = false # The world turns it on.
	GameSettings.setup()
	MissionTry.resTry = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	get_tree().auto_accept_quit = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nodSample = MissionRunner.new()
	_make_ui()
	if dicKept.is_empty():
		var arrAll: Array[Mission] = MissionLibrary.all()
		if arrAll.is_empty():
			start_from(Mission.new(), "")
		else:
			start_from(arrAll[0], arrAll[0].resource_path)
	else:
		arrHistory = dicKept["history"]
		intNow = dicKept["now"]
		intSaved = dicKept["saved"]
		strPath = dicKept["path"]
		nodForm.current_tab = dicKept["tab"]
		dicKept = {}
		_show_state()


func _notification(intWhat: int) -> void:
	if intWhat == NOTIFICATION_WM_CLOSE_REQUEST and nodForm != null:
		_unless_unsaved(func() -> void: get_tree().quit())


func _exit_tree() -> void:
	get_tree().auto_accept_quit = true
	nodSample.free()


func _process(fltDelta: float) -> void:
	fltSinceChange += fltDelta
	fltMessage -= fltDelta
	if fltMessage <= 0.0:
		nodMessage.text = ""


## Before the text boxes, which have an undo of their own that knows nothing of this one.
func _input(evInput: InputEvent) -> void:
	var evKey: InputEventKey = evInput as InputEventKey
	if evKey == null or not evKey.pressed or not (evKey.ctrl_pressed or evKey.meta_pressed):
		return
	if evKey.keycode == KEY_Z:
		step_back(1 if evKey.shift_pressed else -1)
	elif evKey.keycode == KEY_Y:
		step_back(1)
	elif evKey.keycode == KEY_S:
		save()
	else:
		return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- the mission and its history

## Begins work on a copy of a mission. strFrom: the file it is from, or "" for a new one.
func start_from(resFrom: Mission, strFrom: String) -> void:
	strPath = strFrom
	arrHistory = [resFrom.copy()]
	intNow = 0
	intSaved = 0 if strFrom != "" else -1
	strLastChange = ""
	_show_state()


## Takes up arrHistory[intNow].
func _show_state() -> void:
	resMission = arrHistory[intNow].copy()
	refresh()


## Call after any change to resMission: makes it a step to undo. strKind: changes of one kind, close together, are one step.
func changed(strKind: String) -> void:
	if strKind == strLastChange and fltSinceChange < FLT_ONE_STEP and intNow == arrHistory.size() - 1 and intNow > 0:
		arrHistory[intNow] = resMission.copy()
		if intSaved == intNow:
			intSaved = -1
	else:
		arrHistory.resize(intNow + 1)
		if intSaved > intNow:
			intSaved = -1
		arrHistory.append(resMission.copy())
		if arrHistory.size() > INT_UNDO_MOST:
			arrHistory.pop_front()
			intSaved = maxi(intSaved - 1, -1)
		intNow = arrHistory.size() - 1
	strLastChange = strKind
	fltSinceChange = 0.0
	refresh()


## Undo (-1) or redo (1).
func step_back(intBy: int) -> void:
	if intNow + intBy < 0 or intNow + intBy >= arrHistory.size():
		return
	intNow += intBy
	strLastChange = ""
	_show_state()


func is_unsaved() -> bool:
	return intNow != intSaved


func refresh() -> void:
	nodForm.refresh(resMission)
	nodTitle.text = "%s%s" % [resMission.strShort if resMission.strShort != "" else "(no name)", "  (not saved)" if is_unsaved() else ""]
	nodUndo.disabled = intNow == 0
	nodRedo.disabled = intNow == arrHistory.size() - 1
	nodSummary.text = MissionChecks.summary(resMission)
	var arrProblems: Array[String] = MissionChecks.problems(resMission)
	nodProblems.text = "Everything in it can work." if arrProblems.is_empty() else "%d WON'T WORK:\n%s" % [arrProblems.size(), _as_list(arrProblems)]
	var arrHints: Array[String] = MissionChecks.hints(resMission)
	nodHints.visible = not arrHints.is_empty()
	nodHints.text = "Good to know:\n%s" % _as_list(arrHints)
	_show_samples()
	_fill_list()


static func _as_list(arrLines: Array[String]) -> String:
	return "\n".join(arrLines.map(func(strLine: String) -> String: return "•  %s" % strLine))


func say(strText: String) -> void:
	nodMessage.text = strText
	fltMessage = 6.0


# ---------------------------------------------------------------- how it looks

## The news's card and the job's, for a made-up place.
func _show_samples() -> void:
	var objEvent: NewsEvent = NewsEvent.new()
	objEvent.resKind = resMission
	objEvent.strPlace = STR_SAMPLE_PLACE
	objEvent.intFaction = CityFactions.Faction.ELVES
	objEvent.intRival = CityFactions.ARR_RIVALS[CityFactions.Faction.ELVES]
	var objClosure: NewsClosure = NewsClosure.new()
	objClosure.strRoad = "Rune Bridge"
	objEvent.arrClosures.append(objClosure)
	nodNewsCard.visible = resMission.intComes == Mission.Comes.NEWS or resMission.strBanner != ""
	nodNewsText.text = "!  NEWS: %s\n%s\n\nOn the phone: %s" % [objEvent.title(), objEvent.banner(), objEvent.what()]
	nodJobCard.visible = resMission.has_job()
	if not resMission.has_job():
		return
	var objPlan: MissionRunner.Plan = MissionRunner.Plan.new()
	objPlan.resMission = resMission
	objPlan.strPlace = STR_SAMPLE_PLACE
	objPlan.intAsker = resMission.intFaction if resMission.intFaction >= 0 or resMission.intPickup != Mission.Pickup.THEIR_DOOR else int(CityFactions.Faction.ELVES)
	if resMission.intPickup == Mission.Pickup.THEIR_DOOR:
		objPlan.objFrom = CityAddresses.Address.new()
		objPlan.objFrom.strAddress = STR_SAMPLE_DOOR
	if resMission.intJob == Mission.Job.DELIVER:
		for intI: int in range(resMission.intStops):
			objPlan.arrStops.append(CityAddresses.Address.new())
			objPlan.arrStops[intI].strAddress = "7 Chromebridge Street"
	var intEach: int = resMission.intKnocks if resMission.intJob == Mission.Job.KNOCK else resMission.intStops
	objPlan.fltLimit = resMission.fltMinutes * 60.0 if resMission.fltMinutes > 0.0 else FLT_SAMPLE_FAR / resMission.fltPace + float(intEach) * resMission.fltEach + resMission.fltExtra
	nodSample.objPlan = objPlan
	nodSample.resWhole = resMission if resMission.is_whole() else null
	nodSample.arrAfter = []
	nodSample.arrAfter.resize(maxi(resMission.arrParts.size() - 1, 0))
	nodSample.intState = MissionRunner.State.OFFERED
	nodJobCard.ask(nodSample.title(), nodSample.words(), nodSample.terms())


# ---------------------------------------------------------------- the list

func _fill_list() -> void:
	var arrNew: Array[String] = []
	var arrTexts: Array[String] = []
	var arrAll: Array[Mission] = MissionLibrary.all()
	for intComes: int in range(STR_GROUPS.size()):
		arrNew.append("")
		arrTexts.append(STR_GROUPS[intComes])
		for resEach: Mission in arrAll:
			# The one that is open as it is now, not as it is in its file.
			var resNow: Mission = resMission if resEach.resource_path == strPath else resEach
			if resNow.intComes == intComes:
				arrNew.append(resEach.resource_path)
				arrTexts.append("%s%s%s%s" % [resNow.strShort, "  · off" if not resNow.bolOn else "", "  · with a job" if intComes == 0 and resNow.has_job() else "",
					"  *" if resEach.resource_path == strPath and is_unsaved() else ""])
	if arrNew != arrListed:
		nodList.clear()
		for strText: String in arrTexts:
			nodList.add_item(strText)
	arrListed = arrNew
	for intI: int in range(arrTexts.size()):
		nodList.set_item_text(intI, arrTexts[intI])
		nodList.set_item_selectable(intI, arrListed[intI] != "")
		if arrListed[intI] == "":
			nodList.set_item_custom_fg_color(intI, Color(Ui.COL_TEXT, 0.6))
	var intLine: int = arrListed.find(strPath) if strPath != "" else -1
	nodList.deselect_all()
	if intLine >= 0:
		nodList.select(intLine)
		nodList.ensure_current_is_visible.call_deferred()


func _on_listed(intLine: int) -> void:
	var strTo: String = arrListed[intLine]
	if strTo == "" or strTo == strPath:
		return
	_fill_list() # Still on the old one until that is settled.
	_unless_unsaved(func() -> void: start_from(load(strTo) as Mission, strTo))


# ---------------------------------------------------------------- files

func ask_new() -> void:
	_unless_unsaved(func() -> void:
		var arrLines: Array[String] = ["News: something happens in the city", "A job by phone: take something somewhere", "A job by phone: knock things about", "A job that comes with other news", "A whole shift: several jobs, one after another", "A job that is part of a whole shift"]
		_pick("New mission: what is it?", arrLines, "Start", func(intLine: int) -> void: start_from(_new_one(intLine), "")))


## Something that works already, to change.
static func _new_one(intWhich: int) -> Mission:
	var resNew: Mission = Mission.new()
	resNew.strShort = "My mission"
	resNew.intReach = 0
	if intWhich == 0:
		resNew.strShort = "My news"
		resNew.strTitle = "Something is up in {place}"
		resNew.strBanner = "The streets are full."
		resNew.strWhat = "Something is going on in {place}, and the traffic shows it."
		resNew.fltTraffic = 2.0
		return resNew
	resNew.intComes = Mission.Comes.PHONE
	resNew.fltHourFrom = 21.0
	resNew.fltHourTo = 6.0
	resNew.intJob = Mission.Job.DELIVER
	resNew.intPickup = Mission.Pickup.THEIR_DOOR
	resNew.strOne = "parcel"
	resNew.strMany = "parcels"
	resNew.intPay = 100
	resNew.strJobTitle = "A favour"
	resNew.strAsk = "Could you take this somewhere for us?"
	if intWhich == 2:
		resNew.intJob = Mission.Job.KNOCK
		resNew.intPickup = Mission.Pickup.NOTHING
		resNew.intPay = 5
		resNew.fltMinutes = 6.0
		resNew.fltCaused = 2.0
		resNew.fltVehicleDamage = 0.5
		resNew.intLend = CityPlayer.Mode.BIG_VAN
		resNew.strAsk = "{place} is too quiet. Take our van and wake it up."
	elif intWhich == 4:
		resNew.intComes = Mission.Comes.SHIFT
		resNew.intJob = Mission.Job.NONE
		resNew.intFaction = CityFactions.Faction.HUMAN
		resNew.intNeeds = Mission.Needs.TRUSTED
		resNew.intPay = 0
		resNew.intBonus = 500
		resNew.strAsk = "We need somebody we can trust, for the whole shift."
	elif intWhich == 5:
		resNew.intComes = Mission.Comes.PART
	elif intWhich == 3:
		resNew.intComes = Mission.Comes.WITH_NEWS
		resNew.arrNews = ["late_match"]
		resNew.intPickup = Mission.Pickup.PIZZA_PLACE
		resNew.intWhere = Mission.Where.AREA
		resNew.strOne = "pizza"
		resNew.strMany = "pizzas"
		resNew.intStops = 3
		resNew.intEnough = 2
		resNew.fltEach = 20.0
		resNew.intPay = 40
		resNew.strAsk = "We are stuck in {place} and starving. Bring us something."
	return resNew


## Saves it in its file, or a new one if it hasn't got one. cbAfter is called once it is saved.
func save(cbAfter: Callable = Callable()) -> void:
	resMission.strShort = resMission.strShort.strip_edges()
	if MissionLibrary.id_for(resMission.strShort) == "":
		_tell("Give it a name first, with a letter or a number in it. It is at the top.")
		return
	if strPath != "":
		_write(strPath, cbAfter)
		return
	var strId: String = MissionLibrary.id_for(resMission.strShort)
	if ResourceLoader.exists(MissionLibrary.path_for(strId)):
		_tell("There is a mission in the file %s.tres already. Give this one another name." % strId)
		return
	resMission.strId = strId
	_write(MissionLibrary.path_for(strId), cbAfter)


## Saves it as another one, called "... 2" or the first number that is free, and goes on with that.
func save_copy() -> void:
	var strBase: String = resMission.strShort.strip_edges()
	if MissionLibrary.id_for(strBase) == "":
		save()
		return
	var intNumber: int = 2
	while ResourceLoader.exists(MissionLibrary.path_for(MissionLibrary.id_for("%s %d" % [strBase, intNumber]))):
		intNumber += 1
	resMission.strShort = "%s %d" % [strBase, intNumber]
	resMission.strId = MissionLibrary.id_for(resMission.strShort)
	strPath = ""
	changed("copy")
	_write(MissionLibrary.path_for(resMission.strId), Callable())


func _write(strTo: String, cbAfter: Callable) -> void:
	var enmError: Error = MissionLibrary.save(resMission, strTo)
	if enmError != OK:
		_tell("It could not be saved in %s: %s" % [strTo, error_string(enmError)])
		return
	strPath = strTo
	arrHistory[intNow] = resMission.copy()
	intSaved = intNow
	strLastChange = ""
	refresh()
	say("Saved as %s" % strTo.trim_prefix("res://"))
	if cbAfter.is_valid():
		cbAfter.call()


## Starts the game with it under way. The pause menu there comes back.
func try_it() -> void:
	var arrProblems: Array[String] = MissionChecks.problems(resMission)
	if arrProblems.is_empty():
		_go_and_try()
	else:
		_ask("This won't work yet:\n%s" % _as_list(arrProblems), "Try it anyway", _go_and_try)


func _go_and_try() -> void:
	dicKept = {"history": arrHistory, "now": intNow, "saved": intSaved, "path": strPath, "tab": nodForm.current_tab}
	MissionTry.resTry = resMission.copy()
	get_tree().change_scene_to_file(STR_WORLD)


# ---------------------------------------------------------------- questions

func _unless_unsaved(cbThen: Callable) -> void:
	if not is_unsaved():
		cbThen.call()
		return
	_ask("%s has changes that aren't saved." % resMission.strShort, "Save first", save.bind(cbThen), "Don't save", cbThen)


func _tell(strText: String) -> void:
	var nodBox: AcceptDialog = AcceptDialog.new()
	nodBox.dialog_text = strText
	_pop(nodBox)


## A question with one or two answers besides Cancel.
func _ask(strText: String, strYes: String, cbYes: Callable, strOther: String = "", cbOther: Callable = Callable()) -> void:
	var nodBox: ConfirmationDialog = ConfirmationDialog.new()
	nodBox.dialog_text = strText
	nodBox.ok_button_text = strYes
	nodBox.confirmed.connect(cbYes)
	if strOther != "":
		nodBox.add_button(strOther, true, "other")
		nodBox.custom_action.connect(func(_strAction: StringName) -> void:
			nodBox.hide()
			cbOther.call())
	_pop(nodBox)


func _pop(nodBox: AcceptDialog) -> void:
	nodBox.title = "Mission editor"
	nodBox.dialog_autowrap = true
	nodBox.min_size = Vector2i(560, 0)
	add_child(nodBox)
	nodBox.visibility_changed.connect(func() -> void:
		if not nodBox.visible:
			nodBox.queue_free())
	nodBox.popup_centered()


## Pick one line from a list: a double click or the button.
func _pick(strTitle: String, arrLines: Array[String], strDo: String, cbPicked: Callable) -> void:
	var nodBox: ConfirmationDialog = ConfirmationDialog.new()
	var nodLines: ItemList = ItemList.new()
	nodLines.custom_minimum_size = Vector2(560.0, arrLines.size() * 30.0 + 20.0)
	for strLine: String in arrLines:
		nodLines.add_item(strLine)
	nodLines.select(0)
	nodBox.add_child(nodLines)
	nodBox.confirmed.connect(func() -> void: cbPicked.call(nodLines.get_selected_items()[0]))
	nodLines.item_activated.connect(func(intLine: int) -> void:
		nodBox.hide()
		cbPicked.call(intLine))
	_pop(nodBox)
	nodBox.title = strTitle
	nodBox.ok_button_text = strDo


# ---------------------------------------------------------------- the screen

func _make_ui() -> void:
	theme = Theme.new()
	theme.default_font_size = 16
	# Or an empty tick box is black on black.
	var resTick: StyleBoxFlat = StyleBoxFlat.new()
	resTick.bg_color = Color(0.3, 0.32, 0.42)
	resTick.set_content_margin_all(6)
	resTick.set_corner_radius_all(4)
	for strLook: String in ["normal", "pressed", "hover", "hover_pressed"]:
		theme.set_stylebox(strLook, "CheckBox", resTick)
	var nodBack: ColorRect = ColorRect.new()
	nodBack.color = Color(0.07, 0.06, 0.12)
	nodBack.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(nodBack)
	var nodAll: HBoxContainer = HBoxContainer.new()
	nodAll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	nodAll.add_theme_constant_override("separation", 14)
	add_child(nodAll)
	# The missions there are.
	var nodLeft: VBoxContainer = VBoxContainer.new()
	nodLeft.custom_minimum_size = Vector2(FLT_LEFT, 0.0)
	nodAll.add_child(nodLeft)
	nodLeft.add_child(Ui.text("Missions: click one to open it", 18))
	nodList = ItemList.new()
	nodList.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodList.item_selected.connect(_on_listed)
	nodLeft.add_child(nodList)
	# The one that is open.
	var nodMiddle: VBoxContainer = VBoxContainer.new()
	nodMiddle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodAll.add_child(nodMiddle)
	var nodButtons: HFlowContainer = HFlowContainer.new()
	nodMiddle.add_child(nodButtons)
	nodButtons.add_child(Ui.button("New", ask_new))
	nodButtons.add_child(Ui.button("Save", func() -> void: save()))
	nodButtons.add_child(Ui.button("Save a copy", save_copy))
	nodUndo = Ui.button("Undo", step_back.bind(-1))
	nodButtons.add_child(nodUndo)
	nodRedo = Ui.button("Redo", step_back.bind(1))
	nodButtons.add_child(nodRedo)
	nodButtons.add_child(Ui.button("  Try it  ", try_it))
	for nodEach: Node in nodButtons.get_children():
		(nodEach as Button).focus_mode = Control.FOCUS_NONE # Or Space would press it again.
	nodTitle = Ui.text("", 26)
	nodTitle.clip_text = true
	nodMiddle.add_child(nodTitle)
	nodForm = MissionForm.new()
	nodForm.changed.connect(changed)
	nodForm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nodMiddle.add_child(nodForm.name_row())
	nodMiddle.add_child(nodForm)
	nodMessage = Ui.text("", 16)
	nodMiddle.add_child(nodMessage)
	# What it comes to.
	var nodScroll: ScrollContainer = ScrollContainer.new()
	nodScroll.custom_minimum_size = Vector2(FLT_RIGHT, 0.0)
	nodScroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	nodAll.add_child(nodScroll)
	var nodRight: VBoxContainer = VBoxContainer.new()
	nodRight.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodRight.add_theme_constant_override("separation", 12)
	nodScroll.add_child(nodRight)
	nodRight.add_child(Ui.text("In plain words", 20))
	nodSummary = _words(nodRight, 16)
	var nodCheck: PanelContainer = _box(nodRight)
	nodProblems = _words(nodCheck, 16)
	nodHints = _words(nodRight, 15)
	nodRight.add_child(Ui.text("How it looks, for a made-up place", 20))
	nodNewsCard = _box(nodRight)
	nodNewsText = _words(nodNewsCard, 15)
	nodJobCard = PhoneErrandCard.new()
	nodJobCard.setup(func() -> void: pass, func() -> void: pass)
	nodRight.add_child(nodJobCard)


static func _words(nodParent: Control, intSize: int) -> Label:
	var nodOut: Label = Ui.text("", intSize)
	nodOut.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nodOut.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nodParent.add_child(nodOut)
	return nodOut


static func _box(nodParent: Control) -> PanelContainer:
	var nodOut: PanelContainer = PanelContainer.new()
	var resFace: StyleBoxFlat = Ui.card_style(0.9)
	resFace.set_content_margin_all(12.0)
	resFace.shadow_size = 0
	nodOut.add_theme_stylebox_override("panel", resFace)
	nodParent.add_child(nodOut)
	return nodOut
