class_name DeliveryFuss
extends Control
## The big moment: a card in the upper middle of the screen when you deliver an order, with rays turning
## behind it, coins flying up into it from the door, and your credits counting up as they land. It says in
## words how you did. GameJuice calls show_for(), and sets off the confetti and fireworks in the street.
##
## Drop it in: add it to a CanvasLayer under the phone.

const FLT_COIN_SECONDS: float = 0.75
const INT_COINS_MOST: int = 16
## The card's middle, as a share of the screen's height, and its size at 900 lines.
const FLT_HIGH: float = 0.31
const VC2_CARD: Vector2 = Vector2(560.0, 176.0)
const COL_GOLD: Color = Color(1.0, 0.8, 0.25)
const INT_RAYS: int = 14

var fltSeconds: float = 4.5
## Seconds since it came up, or below 0 while there is nothing to show.
var fltAge: float = -1.0
var strTitle: String = ""
var strHow: String = ""
var strPraise: String = ""
var intCredits: int = 0
var bolInTime: bool = true
var intCoins: int = 0
## Where the coins come from, on the screen.
var vc2Door: Vector2 = Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## fltHot: the pizza is still hot from this, percent. intDone and intLate: this shift's deliveries, with this one.
func show_for(objOrder: DeliveryOrder, vc2iPay: Vector2i, strStanding: String, fltHot: float, intDone: int, intLate: int, vc2From: Vector2) -> void:
	bolInTime = not objOrder.is_late()
	intCredits = vc2iPay.x + vc2iPay.y
	strTitle = title_for(objOrder, fltHot)
	if bolInTime:
		strHow = "In time, %s  ·  %s %.0f%%  ·  %d + %d tip" % [objOrder.left_text(), objOrder.what(), objOrder.fltQuality, vc2iPay.x, vc2iPay.y]
	else:
		strHow = "%s  ·  %s %.0f%%  ·  no tip" % [objOrder.left_text(), objOrder.what(), objOrder.fltQuality]
	strPraise = strStanding
	if bolInTime and intLate == 0 and intDone >= 2:
		strPraise = "%d out of %d in time this shift!  ·  %s" % [intDone, intDone, strStanding]
	intCoins = clampi(ceili(float(intCredits) / 3.0), 3, INT_COINS_MOST)
	vc2Door = vc2From
	fltAge = 0.0
	visible = true


static func title_for(objOrder: DeliveryOrder, fltHot: float) -> String:
	if objOrder.is_late():
		return "DELIVERED LATE"
	if objOrder.left() < 15.0:
		return "JUST IN TIME!"
	if not objOrder.resItem.bolCools:
		return "IN ONE PIECE!" if objOrder.fltQuality >= fltHot else "DELIVERED!"
	return "PIPING HOT!" if objOrder.fltQuality >= fltHot else "DELIVERED!"


func _process(fltDelta: float) -> void:
	if not visible:
		return
	fltAge += fltDelta
	if fltAge > fltSeconds:
		fltAge = -1.0
		visible = false
		return
	queue_redraw()


## When a coin lands, seconds.
func _lands(intCoin: int) -> float:
	return 0.25 + float(intCoin) * 0.07 + FLT_COIN_SECONDS


## The credits counted so far.
func counted() -> int:
	var intLanded: int = 0
	for intI: int in range(intCoins):
		if fltAge >= _lands(intI):
			intLanded += 1
	return roundi(float(intCredits) * float(intLanded) / float(maxi(intCoins, 1)))


func _draw() -> void:
	if fltAge < 0.0:
		return
	# In step with the screen, also a phone's held upright.
	var fltScale: float = minf(size.y / 900.0, (size.x - 24.0) / VC2_CARD.x)
	var fltLeave: float = clampf((fltSeconds - fltAge) / 0.35, 0.0, 1.0)
	var vc2Middle: Vector2 = Vector2(size.x * 0.5, size.y * FLT_HIGH)
	# It springs up a little too big and settles.
	var fltT: float = clampf(fltAge / 0.38, 0.0, 1.0) - 1.0
	var fltPop: float = maxf(1.0 + 2.9 * fltT * fltT * fltT + 1.9 * fltT * fltT, 0.0) * lerpf(0.8, 1.0, fltLeave)
	draw_set_transform(vc2Middle, 0.0, Vector2.ONE * fltScale * maxf(fltPop, 0.001))
	if bolInTime:
		_draw_rays(fltLeave)
	# Under the card, so they go in behind its words.
	_draw_coins(vc2Middle + Vector2(0.0, 30.0) * fltScale, fltScale)
	draw_set_transform(vc2Middle, 0.0, Vector2.ONE * fltScale * maxf(fltPop, 0.001))
	_draw_card(fltLeave)
	draw_set_transform(Vector2.ZERO)


func _draw_rays(fltAlpha: float) -> void:
	var fltIn: float = clampf(fltAge * 2.5, 0.0, 1.0)
	for intI: int in range(INT_RAYS):
		var fltAngle: float = TAU * float(intI) / float(INT_RAYS) + fltAge * 0.35
		var fltLong: float = (380.0 if intI % 2 == 0 else 310.0) * fltIn
		var fltHalf: float = PI / float(INT_RAYS) * 0.5
		# Bright in the middle, nothing at the ends.
		var colIn: Color = Color(COL_GOLD if intI % 2 == 0 else Ui.COL_EDGE, 0.42 * fltAlpha)
		var colOut: Color = Color(colIn, 0.0)
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(fltAngle - fltHalf) * fltLong, Vector2.from_angle(fltAngle + fltHalf) * fltLong]),
			PackedColorArray([colIn, colOut, colOut]))


func _draw_card(fltAlpha: float) -> void:
	var resStyle: StyleBoxFlat = Ui.card_style(0.88 * fltAlpha)
	resStyle.shadow_color.a *= fltAlpha
	resStyle.border_color = Color(COL_GOLD if bolInTime else Ui.COL_TEXT, fltAlpha)
	resStyle.set_border_width_all(3)
	draw_style_box(resStyle, Rect2(VC2_CARD * -0.5, VC2_CARD))
	_write(strTitle, -44.0, 50, Color(Color.WHITE, fltAlpha))
	# The number jumps with each coin.
	var fltJump: float = 0.0
	for intI: int in range(intCoins):
		fltJump = maxf(fltJump, 1.0 - absf(fltAge - _lands(intI) - 0.04) / 0.06)
	_write("+%d credits" % counted(), 10.0, 34 + roundi(maxf(fltJump, 0.0) * 5.0), Color(COL_GOLD, fltAlpha))
	_write(strHow, 46.0, 18, Color(Ui.COL_TEXT, fltAlpha))
	_write(strPraise, 70.0, 16, Color(Ui.COL_TEXT, 0.9 * fltAlpha))


## From the door up to the credits, one after another.
func _draw_coins(vc2To: Vector2, fltScale: float) -> void:
	for intI: int in range(intCoins):
		var fltT: float = (fltAge - _lands(intI)) / FLT_COIN_SECONDS + 1.0
		if fltT <= 0.0 or fltT >= 1.0:
			continue
		var fltEase: float = fltT * fltT * (3.0 - 2.0 * fltT)
		var vc2Bend: Vector2 = Vector2((float(intI % 5) - 2.0) * 70.0, 60.0) * fltScale
		var vc2At: Vector2 = vc2Door.lerp(vc2To, fltEase) + vc2Bend * sin(fltT * PI)
		# It turns over as it goes: narrower and wider.
		var fltWide: float = maxf(absf(cos(fltT * 9.0 + float(intI))), 0.15)
		draw_set_transform(vc2At, 0.0, Vector2(fltWide, 1.0) * fltScale * lerpf(1.25, 0.8, fltT))
		draw_circle(Vector2.ZERO, 15.0, Color(0.45, 0.28, 0.02))
		draw_circle(Vector2.ZERO, 13.0, COL_GOLD)
		draw_arc(Vector2.ZERO, 8.5, 0.0, TAU, 20, Color(0.62, 0.4, 0.05), 2.0, true)
	draw_set_transform(Vector2.ZERO)


## A line of text in the middle of the card, smaller if it would not fit.
func _write(strText: String, fltY: float, intSize: int, colText: Color) -> void:
	var fntText: Font = get_theme_default_font()
	var fltWide: float = fntText.get_string_size(strText, HORIZONTAL_ALIGNMENT_LEFT, -1, intSize).x
	var intFits: int = mini(intSize, floori(float(intSize) * (VC2_CARD.x - 28.0) / maxf(fltWide, 1.0)))
	fltWide = fntText.get_string_size(strText, HORIZONTAL_ALIGNMENT_LEFT, -1, intFits).x
	var vc2At: Vector2 = Vector2(-fltWide * 0.5, fltY + (fntText.get_ascent(intFits) - fntText.get_descent(intFits)) * 0.5)
	draw_string_outline(fntText, vc2At, strText, HORIZONTAL_ALIGNMENT_LEFT, -1, intFits, 7, Color(Ui.COL_CARD, colText.a))
	draw_string(fntText, vc2At, strText, HORIZONTAL_ALIGNMENT_LEFT, -1, intFits, colText)
