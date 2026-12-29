class_name NewsBanner
extends PanelContainer
## The news as it comes in: a card that slides in at the top of the screen with a chime, stays a few seconds
## and goes again. The game runs on. More than one at once wait their turn. It moves aside for the phone.
##
## Drop it in: call setup() and add it to a CanvasLayer.

const FLT_TOP: float = 14.0
const FLT_WIDE: float = 560.0
const FLT_SLIDE: float = 0.35

var nodNews: CityNews
var nodPhone: CityPhone
var nodTitle: Label
var nodText: Label
var nodHint: Label
var nodChime: AudioStreamPlayer
## Still to show: [title, text], and seconds left of the one that is up.
var arrWaiting: Array[Array] = []
var fltLeft: float = 0.0
## 0 out of sight, 1 all the way in.
var fltIn: float = 0.0


func setup(nodNewsIn: CityNews, nodPhoneIn: CityPhone) -> void:
	nodNews = nodNewsIn
	nodPhone = nodPhoneIn
	nodNews.announced.connect(func(objEvent: NewsEvent) -> void:
		show_news(objEvent.title(), "%s. %s" % [nodNews.when_text(objEvent), objEvent.banner()]))
	nodNews.started.connect(func(objEvent: NewsEvent) -> void:
		if objEvent.bolJob and objEvent.banner() == "":
			return # The phone has told you all about it.
		show_news(objEvent.title(), "%s. %s" % [nodNews.when_text(objEvent), objEvent.banner()]))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var resCard: StyleBoxFlat = Ui.card_style(0.92)
	resCard.set_content_margin_all(14.0)
	add_theme_stylebox_override("panel", resCard)
	custom_minimum_size = Vector2(FLT_WIDE, 0.0)
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.add_theme_constant_override("separation", 2)
	nodColumn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(nodColumn)
	nodTitle = Ui.text("", 22)
	nodText = Ui.text("", 17)
	nodText.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nodText.custom_minimum_size = Vector2(FLT_WIDE - 28.0, 0.0)
	nodHint = Ui.text("", 14)
	nodHint.modulate = Color(1.0, 1.0, 1.0, 0.75)
	for nodLine: Label in [nodTitle, nodText, nodHint]:
		nodLine.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nodColumn.add_child(nodLine)
	nodChime = AudioStreamPlayer.new()
	nodChime.name = "Chime"
	nodChime.stream = nodNews.resSettings.sndChime
	nodChime.volume_db = nodNews.resSettings.fltChimeDb
	nodChime.bus = "Effects"
	add_child(nodChime)
	visible = false


func show_news(strTitle: String, strText: String) -> void:
	arrWaiting.append([strTitle, strText])


func _process(fltDelta: float) -> void:
	if fltLeft <= 0.0 and fltIn <= 0.0:
		visible = false
		if arrWaiting.is_empty():
			return
		var arrNext: Array = arrWaiting.pop_front()
		nodTitle.text = "!  NEWS: %s" % arrNext[0]
		nodText.text = arrNext[1]
		nodHint.text = "%s: open the phone" % GameSettings.prompt_text("city_phone")
		fltLeft = nodNews.resSettings.fltBannerSeconds
		visible = true
		if nodChime.stream != null:
			nodChime.play()
	fltLeft -= fltDelta
	fltIn = move_toward(fltIn, 1.0 if fltLeft > 0.0 else 0.0, fltDelta / FLT_SLIDE)
	reset_size()
	var fltRoom: float = get_viewport_rect().size.x
	if nodPhone.bolUp:
		fltRoom -= CityPhone.VC2_SIZE.x + CityPhone.FLT_MARGIN
	var fltEase: float = 1.0 - pow(1.0 - fltIn, 3.0)
	position = Vector2((fltRoom - size.x) * 0.5, lerpf(-size.y - 10.0, FLT_TOP, fltEase))
