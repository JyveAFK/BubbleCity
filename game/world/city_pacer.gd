class_name CityPacer
extends RefCounted
## Decides how hard the streamer may work, from how long frames really take (from NoisyTerrain's
## NoiseTerrainPacer, converted to the coding rules).
##
## Late frames while cells are building cut the effort at once; frames that arrive on time let
## it grow back. It remembers the effort that last caused a late frame: getting back to just
## below that is quick, going past it is slow, so it settles instead of see-sawing.
## CityStreamer calls update() once per frame and reads the effort back.

const FLT_LATE: float = 1.2 ## A frame is late when it takes this many times longer than it should.
const FLT_CUT: float = 0.6 ## Each cut leaves this share of the effort.
const FLT_SETTLE_MS: float = 200.0 ## Wait after a cut, so the builders can finish what they are on.
const FLT_REGROW_MS: float = 2000.0 ## Time from no effort to full effort while below the known limit.
const FLT_PROBE_MS: float = 20000.0 ## The same, once past it.
const FLT_IGNORE_MS: float = 250.0 ## A single frame longer than this is a pause or a window being dragged, not judder.

## The frame rate to hold. 0 = always full effort.
var intTargetFps: int = 60
## 0 = the least (one builder), 1 = everything the settings allow.
var fltEffort: float = 1.0
## Frames that came late while cells were building, since the start.
var intLateFrames: int = 0

var fltLimit: float = 1.0 # Effort that last went with a late frame.
var fltSettle: float = 0.0 # Milliseconds until another cut is allowed.
var bolLong: bool = false # The last frame was over FLT_IGNORE_MS.
var fltIdleMean: float = 0.0 # Frame time with no building going on, or the least, and how much it varies.
var fltIdleSpread: float = 0.0


## Takes the last frame's length and whether cells were being built during it. fltDisplayFps is the
## most the screen or a frame cap allows (0 = no limit): frames cannot come faster than that.
func update(fltFrameMs: float, bolBuilding: bool, fltDisplayFps: float = 0.0) -> void:
	if intTargetFps <= 0:
		fltEffort = 1.0
		return
	var bolAlone: bool = fltFrameMs > FLT_IGNORE_MS and not bolLong
	bolLong = fltFrameMs > FLT_IGNORE_MS
	if bolAlone:
		return
	var fltDue: float = 1000.0 / float(intTargetFps)
	if fltDisplayFps > 0.0:
		fltDue = maxf(fltDue, 1000.0 / fltDisplayFps)
	if not bolBuilding or fltEffort == 0.0:
		# What the game manages without us, or with as little of us as there can be. If that misses
		# the target anyway, slowing the building down would not help, so only frames worse than this
		# count as late.
		var fltSample: float = minf(fltFrameMs, fltDue * 4.0)
		if fltIdleMean == 0.0:
			fltIdleMean = fltSample
		fltIdleSpread = lerpf(fltIdleSpread, absf(fltSample - fltIdleMean), 0.05)
		fltIdleMean = lerpf(fltIdleMean, fltSample, 0.05)
	fltSettle = maxf(fltSettle - fltFrameMs, 0.0)
	if bolBuilding and fltFrameMs > maxf(fltDue, fltIdleMean + 2.0 * fltIdleSpread) * FLT_LATE:
		intLateFrames += 1
		if fltSettle == 0.0:
			fltLimit = fltEffort
			fltEffort = fltEffort * FLT_CUT if fltEffort > 0.1 else 0.0
			fltSettle = FLT_SETTLE_MS
	elif fltSettle == 0.0:
		var bolKnown: bool = fltEffort < fltLimit * 0.85
		fltEffort = minf(fltEffort + fltFrameMs / (FLT_REGROW_MS if bolKnown else FLT_PROBE_MS), 1.0)


## Nothing to hold back for (a menu has everything stopped): full effort.
func rest() -> void:
	fltEffort = 1.0


## The game starts or goes on: from the least effort up, as fast as below a known limit.
func ease_in() -> void:
	fltEffort = 0.0
	fltLimit = 1.0
	fltSettle = 0.0


## How many of these builders may run now (at least one, so detail always keeps coming).
func builders(intMost: int) -> int:
	return maxi(1, roundi(lerpf(1.0, float(intMost), fltEffort)))


## Finished cells are added every this many frames: 1 at full effort, 4 at the least. Working
## out what to show costs about the same for one cell as for several, so fewer, fuller rounds
## are cheaper.
func frames_per_round() -> int:
	return 1 + roundi((1.0 - fltEffort) * 3.0)
