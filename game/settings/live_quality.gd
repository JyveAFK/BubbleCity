class_name LiveQuality
extends Node
## Holds the frame rate on the web and phones (QualitySettings.intHoldFps) by drawing less while frames are slow, and more
## once there is room. The world adds it when the light picture is on; it begins once the loading cover has gone.
## Every change is printed as a line that starts with "[Timing] Quality". From TunnelAway's WayAutoQuality, converted.
##
## It goes along a list of steps, from the most to the least, and starts in between, at the light picture as it is in
## light_quality.tres. Each step down from there takes a little away: first the 3D picture's resolution, then traffic, rain, and
## how far off small things are drawn. Each step up gives a little more, in the same order. Phones and tablets
## never go above the light picture: it would only cost them heat and battery. What the player picked on the options card stays as it is (is_on, GameSettings.bolTrafficPicked and
## bolDetailPicked), and steps that would change nothing are passed over.
##
## A browser never shows more frames than the screen does, so nothing says how much room there is. It tries a step up, and
## takes it back if frames then come late. If even the last step does not make frames faster, the drawing is not what takes
## the time (or the browser holds the frame rate down), so it goes back to where it was.

## What a step has, in this order.
enum Part { LINES, TRAFFIC, RAIN, DETAIL }

## Lines of 3D picture a step takes away, and gives above the light picture.
const INT_LINES_LESS: int = 100
const INT_LINES_MORE: int = 200
## Seconds of play that are looked at together, and the fewest frames that say enough.
const FLT_LOOK: float = 1.0
const INT_LEAST_FRAMES: int = 8
## This share of the frames, the longest, is left out: a district being added, not the drawing.
const FLT_SPIKES: float = 0.1
## Below this share of the wanted frame rate it is slow; from FLT_GOOD on there may be room. The gap keeps it from going to
## and fro. Below FLT_VERY_SLOW a look counts twice, and it goes two steps at a time.
const FLT_SLOW: float = 0.85
const FLT_GOOD: float = 0.95
const FLT_VERY_SLOW: float = 0.4
## Slow for this many looks in a row: less. Good for this many: more, which is judged after INT_TRIAL_LOOKS.
const INT_SLOW_LOOKS: int = 3
const INT_GOOD_LOOKS: int = 8
const INT_TRIAL_LOOKS: int = 3
## Drawing less helped if frames take less than this share of the time they took.
const FLT_HELPS: float = 0.9
## Seconds that do not count after a change, and when play starts.
const FLT_SETTLE: float = 1.0
const FLT_SETTLE_FIRST: float = 3.0
## Seconds until it tries again what did not work: twice as long each time, up to these. Trying more is soon taken back;
## trying less goes through every step.
const FLT_WAIT: float = 30.0
const FLT_MOST_WAIT_MORE: float = 120.0
const FLT_MOST_WAIT_LESS: float = 480.0
## One frame longer than this is a hidden tab or something loading, not slow drawing, milliseconds.
const FLT_PAUSE_MS: float = 500.0

## The steps, from the most to the least, and which of them is the light picture's own (steps()).
static var arrSteps: Array[PackedFloat32Array] = []
static var intHome: int = 0
## Where it is now. The next Start on the same page goes on from it (-1: not begun).
static var intStep: int = -1

var nodCover: LoadingCover
var nodStreamer: CityStreamer
var nodStreetThings: StreetThings
var nodTraffic: CityTraffic
var nodRain: CityRain

## When the last frame came (Time.get_ticks_usec), 0: there was none, or the game was paused.
var intLastUs: int = 0
var bolWasLong: bool = false
## What the player had picked when it last looked (_picks).
var intPicksSeen: int = -1
## This look: its frames, milliseconds, and how long it has been, seconds.
var pckFrames: PackedFloat32Array = PackedFloat32Array()
var fltLooked: float = 0.0
var fltSettle: float = FLT_SETTLE_FIRST
var intSlowLooks: int = 0
var intGoodLooks: int = 0
## The step before the one being tried (-1: not trying), and milliseconds a frame in each look at it.
var intTriedFrom: int = -1
var pckTrial: PackedFloat32Array = PackedFloat32Array()
## No trying more for this long, seconds, and how long after the next time it does not work.
var fltNoMore: float = 0.0
var fltMoreWait: float = FLT_WAIT
## Where it was when frames got slow (-1: they are not, or drawing less helped), and how long they took there.
var intFellFrom: int = -1
var fltFellMs: float = 0.0
## Drawing less did not help: not again for this long, and the next time.
var fltNoLess: float = 0.0
var fltLessWait: float = FLT_WAIT


# ---------------------------------------------------------------- the steps

## The player leaves the picture to the game, and there is a frame rate to hold.
static func is_on() -> bool:
	return GameSettings.intQuality == GameSettings.Quality.AUTO and GameSettings.light().intHoldFps > 0


## A phone or tablet, also in its browser.
static func is_phone() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


## The steps, made the first time.
static func steps() -> Array[PackedFloat32Array]:
	if not arrSteps.is_empty():
		return arrSteps
	var resLight: QualitySettings = GameSettings.light()
	var pckStep: PackedFloat32Array = PackedFloat32Array([resLight.intMostLines, resLight.fltTraffic, resLight.fltRain, resLight.fltDetailRange])
	if not is_phone():
		var pckMore: PackedFloat32Array = pckStep.duplicate()
		_add_lines(pckMore, resLight.intTopLines, INT_LINES_MORE)
		_add_steps(pckMore, Part.TRAFFIC, maxf(resLight.fltTopTraffic, resLight.fltTraffic), 2)
		_add_steps(pckMore, Part.RAIN, maxf(resLight.fltTopRain, resLight.fltRain), 1)
		_add_steps(pckMore, Part.DETAIL, maxf(resLight.fltTopDetail, resLight.fltDetailRange), 2)
		arrSteps.reverse()
	intHome = arrSteps.size()
	if intStep < 0:
		intStep = intHome
	arrSteps.append(pckStep.duplicate())
	_add_lines(pckStep, resLight.intLeastLines, -INT_LINES_LESS)
	_add_steps(pckStep, Part.TRAFFIC, minf(resLight.fltLeastTraffic, resLight.fltTraffic), 2)
	_add_steps(pckStep, Part.RAIN, minf(resLight.fltLeastRain, resLight.fltRain), 1)
	_add_steps(pckStep, Part.DETAIL, minf(resLight.fltLeastDetail, resLight.fltDetailRange), 2)
	return arrSteps


## Steps of the 3D picture's lines, intBy at a time, up or down to intTo.
static func _add_lines(pckStep: PackedFloat32Array, intTo: int, intBy: int) -> void:
	while (float(intTo) - pckStep[Part.LINES]) * signf(float(intBy)) > 0.0:
		pckStep[Part.LINES] = move_toward(pckStep[Part.LINES], float(intTo), absf(float(intBy)))
		arrSteps.append(pckStep.duplicate())


## intCount even steps of one part, to fltTo.
static func _add_steps(pckStep: PackedFloat32Array, intPart: int, fltTo: float, intCount: int) -> void:
	var fltFrom: float = pckStep[intPart]
	if is_equal_approx(fltTo, fltFrom):
		return
	for intI: int in range(1, intCount + 1):
		pckStep[intPart] = lerpf(fltFrom, fltTo, float(intI) / float(intCount))
		arrSteps.append(pckStep.duplicate())


## What a step comes to: the light picture's own values where the player has picked something.
static func values(intWanted: int) -> PackedFloat32Array:
	var pckOut: PackedFloat32Array = steps()[intHome].duplicate()
	if not is_on():
		return pckOut
	var pckStep: PackedFloat32Array = steps()[clampi(intWanted, 0, steps().size() - 1)]
	pckOut[Part.LINES] = pckStep[Part.LINES]
	if not GameSettings.bolTrafficPicked:
		pckOut[Part.TRAFFIC] = pckStep[Part.TRAFFIC]
	if not GameSettings.bolDetailPicked:
		pckOut[Part.RAIN] = pckStep[Part.RAIN]
		pckOut[Part.DETAIL] = pckStep[Part.DETAIL]
	return pckOut


## The most lines of 3D picture now (QualitySettings.apply_to_view).
static func most_lines() -> int:
	steps()
	return roundi(values(intStep)[Part.LINES])


## What the player has picked, as one number.
static func _picks() -> int:
	return int(is_on()) + 2 * int(GameSettings.bolTrafficPicked) + 4 * int(GameSettings.bolDetailPicked)


## The nearest step with less (1) or more (-1) that looks different from this one, or -1. A window with fewer lines than
## two steps have looks the same at both.
func _find_step(intWay: int) -> int:
	var fltLines: float = float(QualitySettings.lines(get_window()))
	var pckNow: PackedFloat32Array = values(intStep)
	var intTo: int = intStep + intWay
	while intTo >= 0 and intTo < steps().size():
		var pckTo: PackedFloat32Array = values(intTo)
		if minf(pckTo[Part.LINES], fltLines) != minf(pckNow[Part.LINES], fltLines) or pckTo.slice(1) != pckNow.slice(1):
			return intTo
		intTo += intWay
	return -1


# ---------------------------------------------------------------- watching the frames

func setup(nodNewCover: LoadingCover, nodNewStreamer: CityStreamer, nodNewThings: StreetThings, nodNewTraffic: CityTraffic, nodNewRain: CityRain) -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	nodCover = nodNewCover
	nodStreamer = nodNewStreamer
	nodStreetThings = nodNewThings
	nodTraffic = nodNewTraffic
	nodRain = nodNewRain
	steps()
	apply()


func _notification(intWhat: int) -> void:
	if intWhat == NOTIFICATION_PAUSED or intWhat == NOTIFICATION_UNPAUSED:
		intLastUs = 0
		_start_look(FLT_SETTLE)


func _process(_fltDelta: float) -> void:
	if nodCover != null and not nodCover.bolIsCleared:
		return
	var intNow: int = Time.get_ticks_usec() # Godot cuts fltDelta short for long frames.
	if intLastUs > 0:
		count(float(intNow - intLastUs) / 1000.0)
	intLastUs = intNow


## Takes the length of one frame, milliseconds.
func count(fltMs: float) -> void:
	if intPicksSeen != _picks():
		_picked()
	if not is_on():
		return
	var bolAlone: bool = fltMs > FLT_PAUSE_MS and not bolWasLong
	bolWasLong = fltMs > FLT_PAUSE_MS
	if bolAlone:
		return
	var fltSeconds: float = fltMs / 1000.0
	fltNoMore = maxf(fltNoMore - fltSeconds, 0.0)
	fltNoLess = maxf(fltNoLess - fltSeconds, 0.0)
	if fltSettle > 0.0:
		fltSettle -= fltSeconds
		return
	pckFrames.append(fltMs)
	fltLooked += fltSeconds
	if fltLooked >= FLT_LOOK and pckFrames.size() >= INT_LEAST_FRAMES:
		var fltUsual: float = _usual()
		_start_look()
		_judge(fltUsual)


## Play has started, or the player has picked something on the options card: begins again from there.
func _picked() -> void:
	var bolFirst: bool = intPicksSeen < 0
	intPicksSeen = _picks()
	if not is_on():
		intStep = intHome
	_start_look(FLT_SETTLE)
	intSlowLooks = 0
	intGoodLooks = 0
	intTriedFrom = -1
	intFellFrom = -1
	fltNoMore = 0.0
	fltNoLess = 0.0
	fltMoreWait = FLT_WAIT
	fltLessWait = FLT_WAIT
	apply()
	if is_on():
		print("[Timing] Quality: holding %d frames a second, %s %s" % [GameSettings.light().intHoldFps, "starting with" if bolFirst else "now with", _text()])
	else:
		print("[Timing] Quality: not adjusted, %s" % _text())


## Milliseconds a frame, without the longest ones.
func _usual() -> float:
	pckFrames.sort()
	var intCounted: int = pckFrames.size() - ceili(float(pckFrames.size()) * FLT_SPIKES)
	var fltSum: float = 0.0
	for intI: int in range(intCounted):
		fltSum += pckFrames[intI]
	return fltSum / float(intCounted)


func _start_look(fltWait: float = 0.0) -> void:
	pckFrames.clear()
	fltLooked = 0.0
	fltSettle = maxf(fltSettle, fltWait)


## The share of the wanted frame rate that frames of this length come to.
static func _share(fltMs: float) -> float:
	return 1000.0 / fltMs / float(GameSettings.light().intHoldFps)


func _judge(fltMs: float) -> void:
	if intTriedFrom >= 0:
		_judge_trial(fltMs)
		return
	var fltShare: float = _share(fltMs)
	intSlowLooks = intSlowLooks + (2 if fltShare < FLT_VERY_SLOW else 1) if fltShare < FLT_SLOW else 0
	intGoodLooks = intGoodLooks + 1 if fltShare >= FLT_GOOD else 0
	if intSlowLooks == 0:
		intFellFrom = -1
	if intSlowLooks >= INT_SLOW_LOOKS and fltNoLess <= 0.0:
		intSlowLooks = 0
		_draw_less(fltMs)
	elif intGoodLooks >= INT_GOOD_LOOKS and fltNoMore <= 0.0:
		intGoodLooks = 0
		var intTo: int = _find_step(-1)
		if intTo >= 0:
			intTriedFrom = intStep
			pckTrial.clear()
			_change(intTo, fltMs, "room to spare, trying more")


func _judge_trial(fltMs: float) -> void:
	pckTrial.append(fltMs)
	if pckTrial.size() < INT_TRIAL_LOOKS:
		return
	var fltSum: float = 0.0
	for fltEach: float in pckTrial:
		fltSum += fltEach
	var fltMean: float = fltSum / float(pckTrial.size())
	var intBack: int = intTriedFrom
	intTriedFrom = -1
	if _share(fltMean) < FLT_GOOD:
		fltNoMore = fltMoreWait
		fltMoreWait = minf(fltMoreWait * 2.0, FLT_MOST_WAIT_MORE)
		_change(intBack, fltMean, "too slow, back")


func _draw_less(fltMs: float) -> void:
	var intTo: int = _find_step(1)
	if intTo >= 0:
		if intFellFrom < 0:
			intFellFrom = intStep
			fltFellMs = fltMs
			fltNoMore = maxf(fltNoMore, fltMoreWait)
			fltMoreWait = minf(fltMoreWait * 2.0, FLT_MOST_WAIT_MORE)
		if _share(fltMs) < FLT_VERY_SLOW:
			intTo = mini(intTo + 1, steps().size() - 1)
		_change(intTo, fltMs, "slow, drawing less")
	elif intFellFrom >= 0: # Nothing left to take away.
		var intBack: int = intFellFrom
		intFellFrom = -1
		if fltMs > fltFellMs * FLT_HELPS:
			fltNoLess = fltLessWait
			fltLessWait = minf(fltLessWait * 2.0, FLT_MOST_WAIT_LESS)
			_change(intBack, fltMs, "drawing less does not help, back")


func _change(intTo: int, fltMs: float, strWhy: String) -> void:
	intStep = intTo
	apply()
	_start_look(FLT_SETTLE)
	print("[Timing] Quality: %.0f frames a second, %s: %s" % [1000.0 / fltMs, strWhy, _text()])


func _text() -> String:
	var pckNow: PackedFloat32Array = values(intStep)
	return "3D picture %d lines, traffic %d%%, rain %d%%, small details to %d%% of their distance" % [
		mini(roundi(pckNow[Part.LINES]), QualitySettings.lines(get_window())), roundi(pckNow[Part.TRAFFIC] * 100.0), roundi(pckNow[Part.RAIN] * 100.0),
		roundi(pckNow[Part.DETAIL] * 100.0)]


## Puts the step's values where they are used.
func apply() -> void:
	var pckNow: PackedFloat32Array = values(intStep)
	GameSettings.light().apply_to_view(get_window(), roundi(pckNow[Part.LINES]))
	nodTraffic.fltLightShare = pckNow[Part.TRAFFIC]
	nodRain.fltShare = pckNow[Part.RAIN]
	if not is_equal_approx(CityChunk.fltRangeShare, pckNow[Part.DETAIL]):
		CityChunk.fltRangeShare = pckNow[Part.DETAIL]
		nodStreamer.follow_range_share()
		nodStreetThings.bolChanged = true
