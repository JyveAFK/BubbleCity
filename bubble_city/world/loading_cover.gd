class_name LoadingCover
extends Control
## Covers the screen while the world is first built, so you never see it half made: the
## game's splash picture (as at start-up) on black, with a turning pizza
## (LoadingPizza), what is being done and a progress bar under it.
## Adapted from SolarPunkGlider's loading cover. There it waits for NoiseTerrain; here it waits
## for cbIsReady (from M1: the first ring of city chunks around the camera), with set_stage()
## and set_progress() for the text and bar. With no cbIsReady (M0: there is nothing to build
## yet) it clears after a few drawn frames.

signal cleared

## The width of the bar and of the lines above it.
const FLT_WIDTH: float = 420.0

## Returns true once the world around the camera is built. Left empty, the world counts as
## ready at once.
var cbIsReady: Callable
## Never cover the screen longer than this, whatever cbIsReady says.
@export var fltMaxWait: float = 90.0
## Seconds without a long frame before it clears (0: at once), and the most it waits for that.
@export var fltSettle: float = 0.0
@export var fltSettleMax: float = 8.0
## Seconds the cover takes to fade away once everything is ready.
@export var fltFadeTime: float = 0.8
## The picture shown, the same one as the start-up splash (application/boot_splash/image).
@export var texPicture: Texture2D = preload("res://neon_shared/LuvDGodot.png")
## Never clears by itself: the title screen shows one while the world scene loads, so Start
## answers at once and the world's own cover takes over looking the same.
@export var bolHold: bool = false
## The text shown first.
@export var strFirstStage: String = "Loading the city..."

## Set before loading the world to leave the cover out (headless tools).
static var bolSkip: bool = false

var bolIsCleared: bool = false
var fltWaited: float = 0.0
var intSteady: int = 0
## Seconds since everything was ready, seconds without a long frame, and a usual frame's seconds.
var fltReadyFor: float = 0.0
var fltSteadyFor: float = 0.0
var fltUsual: float = 0.0
var bolFading: bool = false
var nodBar: ProgressBar
var nodNote: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if bolSkip:
		bolIsCleared = true
		hide()
		set_process(false)
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var nodBack: ColorRect = ColorRect.new()
	nodBack.color = Color.BLACK
	nodBack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(nodBack)
	nodBack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var nodColumn: VBoxContainer = VBoxContainer.new()
	nodColumn.alignment = BoxContainer.ALIGNMENT_CENTER
	nodColumn.add_theme_constant_override("separation", 18)
	add_child(nodColumn)
	nodColumn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var nodPicture: TextureRect = TextureRect.new()
	nodPicture.texture = texPicture
	nodPicture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	nodPicture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	nodPicture.custom_minimum_size = Vector2(0, 360)
	nodPicture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nodColumn.add_child(nodPicture)
	var nodTurning: CenterContainer = CenterContainer.new()
	nodTurning.add_child(LoadingPizza.new())
	nodColumn.add_child(nodTurning)
	var nodLines: CenterContainer = CenterContainer.new()
	nodColumn.add_child(nodLines)
	nodNote = Ui.text(strFirstStage, 22)
	# Room for five lines, so nothing jumps when the world's cover takes over from the title's.
	nodNote.custom_minimum_size = Vector2(FLT_WIDTH, 160)
	nodLines.add_child(nodNote)
	var nodCentre: CenterContainer = CenterContainer.new()
	nodColumn.add_child(nodCentre)
	nodBar = ProgressBar.new()
	nodBar.custom_minimum_size = Vector2(FLT_WIDTH, 10)
	nodBar.show_percentage = false
	nodBar.max_value = 1.0
	var resFill: StyleBoxFlat = StyleBoxFlat.new()
	resFill.bg_color = Ui.COL_ACCENT
	resFill.set_corner_radius_all(5)
	var resTrack: StyleBoxFlat = StyleBoxFlat.new()
	resTrack.bg_color = Color(1, 1, 1, 0.12)
	resTrack.set_corner_radius_all(5)
	nodBar.add_theme_stylebox_override("fill", resFill)
	nodBar.add_theme_stylebox_override("background", resTrack)
	nodCentre.add_child(nodBar)


## Shows strText under the picture, and fills the bar to at least fltFraction (0 to 1).
func set_stage(strText: String, fltFraction: float) -> void:
	if nodNote == null or bolFading:
		return
	nodNote.text = strText
	set_progress(fltFraction)


## Fills the bar to at least fltFraction (0 to 1); it never goes backwards.
func set_progress(fltFraction: float) -> void:
	if nodBar == null or bolFading:
		return
	nodBar.value = maxf(nodBar.value, clampf(fltFraction, 0.0, 1.0))


func _process(fltDelta: float) -> void:
	if bolFading or bolIsCleared or bolHold:
		return
	fltWaited += fltDelta
	var bolBuilt: bool = true
	if cbIsReady.is_valid():
		bolBuilt = bool(cbIsReady.call())
	# A few frames in a row, so what was built has been drawn at least once.
	intSteady = intSteady + 1 if bolBuilt else 0
	if (intSteady >= 4 and _has_settled(fltDelta)) or fltWaited > fltMaxWait:
		if fltWaited > fltMaxWait:
			print("[Loading] Gave up waiting after %.0f s (world not ready)" % fltWaited)
		_clear()


## Once everything is ready: true when no frame has stood out for fltSettle seconds, or the wait for that
## gets too long. Against the usual frame, not a fixed time, so a slow machine is not kept waiting.
func _has_settled(fltDelta: float) -> bool:
	if fltSettle <= 0.0:
		return true
	fltReadyFor += fltDelta
	if fltUsual <= 0.0:
		fltUsual = fltDelta
	if fltDelta > fltUsual * 2.0 + 0.02:
		fltSteadyFor = 0.0
	else:
		fltSteadyFor += fltDelta
	fltUsual = lerpf(fltUsual, fltDelta, 0.1)
	return fltSteadyFor >= fltSettle or fltReadyFor >= fltSettleMax


func _clear() -> void:
	bolFading = true
	nodBar.value = 1.0
	bolIsCleared = true
	cleared.emit()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var objTween: Tween = create_tween()
	objTween.tween_property(self, "modulate:a", 0.0, fltFadeTime).set_trans(Tween.TRANS_SINE)
	objTween.tween_callback(hide)
