class_name LoadTimings
extends Node
## Prints how long each step from Start to play takes. Every line starts with "[Timing]" and the seconds since Start was
## pressed; in a browser they are in the developer tools' console (type Timing in its filter box). In a
## browser and on phones it then goes on to print every long frame once play has started (watch()), and a
## summary of the first minute. The title (Start), CityLoading (the steps) and CityWarmup (the materials)
## call it.

## A frame longer than this, and twice the usual one, is printed, milliseconds.
const FLT_LONG_MS: float = 100.0
## From here a gap may also be a hidden browser tab, which gets no frames, milliseconds.
const FLT_HIDDEN_MS: float = 2000.0
## The summary comes after this many seconds of play.
const FLT_SUMMARY: float = 60.0

## When Start was pressed, and when the world's scene began to be put together (Time.get_ticks_usec), or -1.
static var intStartUs: int = -1
static var intWorldUs: int = -1

var intPlayUs: int = 0
var intLastUs: int = 0
var fltUsualMs: float = 0.0
var fltLongestMs: float = 0.0
var intFrames: int = 0
var intLong: int = 0
var bolSummed: bool = false


## Start on the title. intLeft: files of the game not loaded yet.
static func start_pressed(intLeft: int) -> void:
	intStartUs = Time.get_ticks_usec()
	intWorldUs = -1
	note("Start pressed, %.2f s after the game opened, %d files still to load" % [float(Time.get_ticks_msec()) / 1000.0, intLeft])


## Every file is in; the world's scene is next.
static func files_loaded() -> void:
	note("Game files loaded: took %.2f s" % seconds_since(intStartUs))
	intWorldUs = Time.get_ticks_usec()


## The world's nodes are made. Without the title (the world run by itself) the count starts here.
static func world_made() -> void:
	if intStartUs < 0:
		intStartUs = Time.get_ticks_usec()
		note("World started without the title")
		return
	note("World put together: took %.2f s" % seconds_since(intWorldUs))


static func note(strText: String) -> void:
	print("[Timing] %6.2f s  %s" % [seconds_since(intStartUs), strText])


static func seconds_since(intUs: int) -> float:
	return float(Time.get_ticks_usec() - intUs) / 1000000.0


## Play has started.
func watch() -> void:
	name = "LoadTimings"
	process_mode = Node.PROCESS_MODE_ALWAYS
	intPlayUs = Time.get_ticks_usec()


func _process(_fltDelta: float) -> void:
	var intNow: int = Time.get_ticks_usec()
	if intLastUs > 0:
		_count(float(intNow - intLastUs) / 1000.0)
	intLastUs = intNow
	if not bolSummed and seconds_since(intPlayUs) >= FLT_SUMMARY:
		bolSummed = true
		print("[Timing] First %.0f s of play: %.1f frames a second on average, long frames: %d, longest frame %.0f ms" % [
			FLT_SUMMARY, float(intFrames) / seconds_since(intPlayUs), intLong, fltLongestMs])


func _count(fltMs: float) -> void:
	intFrames += 1
	fltLongestMs = maxf(fltLongestMs, fltMs)
	if fltUsualMs <= 0.0:
		fltUsualMs = fltMs
	if fltMs > FLT_LONG_MS and fltMs > fltUsualMs * 2.0:
		intLong += 1
		print("[Timing] Long frame: %.0f ms, %.2f s into play (usual frame %.0f ms)%s" % [fltMs, seconds_since(intPlayUs), fltUsualMs,
			", or the tab was hidden" if fltMs > FLT_HIDDEN_MS else ""])
	fltUsualMs = lerpf(fltUsualMs, minf(fltMs, fltUsualMs * 2.0), 0.05)
