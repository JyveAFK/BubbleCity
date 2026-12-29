class_name Dials
extends Control
## The dials at the bottom of the screen while you ride: speed on the bicycle; speed and a fuel gauge
## on everything with an engine; and a height dial as well on the hoverbike and the microlight. Each
## has its number in the middle, so nothing has to be read off a needle, and the fuel gauge says LOW
## and EMPTY. Damage is written under the speed.
##
## Drop it in: call setup() and add it to a CanvasLayer under the phone.

const FLT_BIG: float = 64.0
const FLT_SMALL: float = 48.0
const FLT_GAP: float = 14.0
## From the bottom of the screen to the dials' middles: above the prompt line.
const FLT_UP: float = 132.0
## A dial's needle goes round from here, clockwise, by this much, radians (0 is east, down is positive).
const FLT_FROM: float = PI * 0.75
const FLT_SWEEP: float = PI * 1.5
## The needle takes about this long to catch up, seconds.
const FLT_NEEDLE: float = 0.12
const COL_FACE: Color = Color(0.03, 0.025, 0.06, 0.82)
const COL_RIM: Color = Color(0.75, 0.78, 0.9, 0.9)
const COL_NEEDLE: Color = Color(1.0, 0.45, 0.2)

var nodPlayer: CityPlayer
var nodWear: VehicleWear
var fltSpeed: float = 0.0
var fltHeight: float = 0.0
var fltFuel: float = 1.0
var intShown: int = -1


func setup(nodPlayerIn: CityPlayer, nodWearIn: VehicleWear) -> void:
	nodPlayer = nodPlayerIn
	nodWear = nodWearIn


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


static func has_height(intMode: int) -> bool:
	return CityPlayer.is_hover(intMode) or intMode == CityPlayer.Mode.MICROLIGHT


func _process(fltDelta: float) -> void:
	visible = nodPlayer.bolPlaying and not nodPlayer.bolRiding and not nodPlayer.bolWaiting and nodPlayer.intMode != CityPlayer.Mode.FOOT
	if not visible:
		intShown = -1
		return
	var fltEase: float = 1.0 if intShown != nodPlayer.intMode else 1.0 - exp(-fltDelta / FLT_NEEDLE)
	intShown = nodPlayer.intMode
	fltSpeed = lerpf(fltSpeed, nodPlayer._speed(intShown) * 3.6, fltEase)
	fltHeight = lerpf(fltHeight, nodPlayer.height_over_ground(), fltEase)
	fltFuel = lerpf(fltFuel, nodWear.fuel(intShown), fltEase)
	queue_redraw()


## A round number for the end of the speed dial, km/h.
func _most() -> float:
	if PlayerVehicles.has(intShown):
		return PlayerVehicles.dial_most(intShown)
	match intShown:
		CityPlayer.Mode.BICYCLE:
			return 40.0
		CityPlayer.Mode.HOVERBIKE:
			return 280.0
		CityPlayer.Mode.MICROLIGHT:
			return 120.0
		CityPlayer.Mode.COUPE:
			return 200.0
		CityPlayer.Mode.WEDGE:
			return 240.0
	return 160.0


func _draw() -> void:
	if intShown < 0:
		return
	var bolFuel: bool = VehicleWear.has_engine(intShown)
	var bolHeight: bool = has_height(intShown)
	var fltWide: float = FLT_BIG * 2.0 + ((FLT_SMALL * 2.0 + FLT_GAP) if bolFuel else 0.0) + ((FLT_BIG * 2.0 + FLT_GAP) if bolHeight else 0.0)
	var vc2At: Vector2 = Vector2((size.x - fltWide) * 0.5 + FLT_BIG, size.y - FLT_UP)
	_draw_speed(vc2At)
	if bolFuel:
		vc2At.x += FLT_BIG + FLT_GAP + FLT_SMALL
		_draw_fuel(vc2At + Vector2(0.0, FLT_BIG - FLT_SMALL))
		vc2At.x += FLT_SMALL - FLT_BIG
	if bolHeight:
		vc2At.x += FLT_BIG * 2.0 + FLT_GAP
		_draw_height(vc2At)
	if nodPlayer.bolViewLocked:
		_plate(Vector2(size.x * 0.5, size.y - FLT_UP - FLT_BIG - 38.0), "VIEW LOCKED")


func _draw_speed(vc2At: Vector2) -> void:
	var fltMost: float = _most()
	_face(vc2At, FLT_BIG)
	for intI: int in range(9):
		var fltAngle: float = FLT_FROM + FLT_SWEEP * float(intI) / 8.0
		_tick(vc2At, FLT_BIG, fltAngle, intI % 2 == 0)
		if intI % 2 == 0:
			_write(vc2At + Vector2.from_angle(fltAngle) * (FLT_BIG - 20.0), "%.0f" % (fltMost * float(intI) / 8.0), 11, Ui.COL_TEXT)
	_needle(vc2At, FLT_BIG - 12.0, FLT_FROM + FLT_SWEEP * clampf(fltSpeed / fltMost, 0.0, 1.0), 3.0)
	_write(vc2At + Vector2(0.0, 22.0), "%.0f" % fltSpeed, 24, Color.WHITE)
	_write(vc2At + Vector2(0.0, 41.0), "km/h", 12, Ui.COL_TEXT)
	var fltDamage: float = nodWear.damage(intShown)
	if fltDamage >= 0.5 and GameSettings.bolCrashDamage:
		_plate(vc2At + Vector2(0.0, -FLT_BIG - 13.0), "DAMAGE %.0f%%" % fltDamage)


## A half round, from E on the left to F on the right.
func _draw_fuel(vc2At: Vector2) -> void:
	_face(vc2At, FLT_SMALL)
	for intI: int in range(5):
		_tick(vc2At, FLT_SMALL, PI + PI * float(intI) / 4.0, intI % 2 == 0)
	_write(vc2At + Vector2(-FLT_SMALL + 13.0, 12.0), "E", 14, Color.WHITE)
	_write(vc2At + Vector2(FLT_SMALL - 13.0, 12.0), "F", 14, Color.WHITE)
	_needle(vc2At, FLT_SMALL - 10.0, PI + PI * clampf(fltFuel, 0.0, 1.0), 2.5)
	var arrWords: PackedStringArray = nodWear.fuel_text(intShown).split(" ")
	_write(vc2At + Vector2(0.0, 18.0), arrWords[0], 14, Color.WHITE)
	_write(vc2At + Vector2(0.0, 34.0), "FUEL", 11, Ui.COL_TEXT)
	if arrWords.size() > 1 or arrWords[0] == "EMPTY":
		_plate(vc2At + Vector2(0.0, -FLT_SMALL - 13.0), "FUEL %s" % arrWords[-1])


## Like a clock: the long hand goes round once every 100 metres, the short one every 1,000.
func _draw_height(vc2At: Vector2) -> void:
	_face(vc2At, FLT_BIG)
	for intI: int in range(10):
		var fltAngle: float = -PI * 0.5 + TAU * float(intI) / 10.0
		_tick(vc2At, FLT_BIG, fltAngle, true)
		_write(vc2At + Vector2.from_angle(fltAngle) * (FLT_BIG - 18.0), "%d" % (intI * 10), 11, Ui.COL_TEXT)
	_needle(vc2At, FLT_BIG - 34.0, -PI * 0.5 + TAU * fposmod(fltHeight / 1000.0, 1.0), 5.0)
	_needle(vc2At, FLT_BIG - 12.0, -PI * 0.5 + TAU * fposmod(fltHeight / 100.0, 1.0), 2.5)
	_write(vc2At + Vector2(0.0, 18.0), "%.0f m" % fltHeight, 20, Color.WHITE)
	_write(vc2At + Vector2(0.0, 33.0), "HEIGHT", 10, Ui.COL_TEXT)


# ---------------------------------------------------------------- the parts

func _face(vc2At: Vector2, fltRadius: float) -> void:
	draw_circle(vc2At, fltRadius, COL_FACE)
	draw_arc(vc2At, fltRadius, 0.0, TAU, 64, COL_RIM, 2.0, true)


func _tick(vc2At: Vector2, fltRadius: float, fltAngle: float, bolLong: bool) -> void:
	var vc2Way: Vector2 = Vector2.from_angle(fltAngle)
	draw_line(vc2At + vc2Way * (fltRadius - (9.0 if bolLong else 6.0)), vc2At + vc2Way * (fltRadius - 2.0), COL_RIM, 2.0 if bolLong else 1.0, true)


func _needle(vc2At: Vector2, fltLong: float, fltAngle: float, fltThick: float) -> void:
	draw_line(vc2At, vc2At + Vector2.from_angle(fltAngle) * fltLong, COL_NEEDLE, fltThick, true)
	draw_circle(vc2At, 4.5, COL_NEEDLE)


## Text with its middle at a spot, with a dark edge so a needle behind it does no harm.
func _write(vc2At: Vector2, strText: String, intSize: int, colText: Color) -> void:
	var fntText: Font = get_theme_default_font()
	var fltWide: float = fntText.get_string_size(strText, HORIZONTAL_ALIGNMENT_LEFT, -1, intSize).x
	var vc2Text: Vector2 = vc2At + Vector2(-fltWide * 0.5, (fntText.get_ascent(intSize) - fntText.get_descent(intSize)) * 0.5)
	draw_string_outline(fntText, vc2Text, strText, HORIZONTAL_ALIGNMENT_LEFT, -1, intSize, 6, Color(COL_FACE, 1.0))
	draw_string(fntText, vc2Text, strText, HORIZONTAL_ALIGNMENT_LEFT, -1, intSize, colText)


## A warning: words in a white frame.
func _plate(vc2At: Vector2, strText: String) -> void:
	var fltWide: float = get_theme_default_font().get_string_size(strText, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 14.0
	var rctPlate: Rect2 = Rect2(vc2At - Vector2(fltWide * 0.5, 10.0), Vector2(fltWide, 20.0))
	draw_rect(rctPlate, Color(COL_FACE, 0.95))
	draw_rect(rctPlate, Color.WHITE, false, 1.5)
	_write(vc2At, strText, 13, Color.WHITE)
