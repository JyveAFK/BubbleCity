class_name LoadingPizza
extends Control
## The small turning pizza on the loading cover: drawn in code, and always moving, so you can tell
## the game is busy and not stuck.

## Seconds for one turn.
const FLT_TURN: float = 3.0
const INT_SLICES: int = 6
const COL_CRUST: Color = Color(0.86, 0.58, 0.27)
const COL_CHEESE: Color = Color(1.0, 0.82, 0.38)
const COL_TOPPING: Color = Color(0.8, 0.2, 0.14)


func _init() -> void:
	custom_minimum_size = Vector2(64, 64)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_fltDelta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var vc2Mid: Vector2 = size * 0.5
	var fltR: float = minf(size.x, size.y) * 0.5
	# By the clock, so it carries on turning from the title's cover to the world's.
	var fltTurn: float = fposmod(float(Time.get_ticks_msec()) / 1000.0 / FLT_TURN, 1.0) * TAU
	for intI: int in range(INT_SLICES):
		var fltMid: float = fltTurn + TAU * float(intI) / float(INT_SLICES)
		# One slice is pulled out a little, which makes the turning easy to see.
		var vc2Tip: Vector2 = vc2Mid + Vector2.from_angle(fltMid) * fltR * (0.2 if intI == 0 else 0.04)
		_slice(vc2Tip, fltMid, fltR * 0.8, COL_CRUST)
		_slice(vc2Tip, fltMid, fltR * 0.66, COL_CHEESE)
		draw_circle(vc2Tip + Vector2.from_angle(fltMid) * fltR * 0.44, fltR * 0.1, COL_TOPPING, true, -1.0, true)


func _slice(vc2Tip: Vector2, fltMid: float, fltR: float, colFill: Color) -> void:
	var fltHalf: float = PI / float(INT_SLICES) - 0.05
	var pckPoints: PackedVector2Array = PackedVector2Array([vc2Tip])
	for intK: int in range(7):
		pckPoints.append(vc2Tip + Vector2.from_angle(fltMid + lerpf(-fltHalf, fltHalf, float(intK) / 6.0)) * fltR)
	draw_colored_polygon(pckPoints, colFill)
