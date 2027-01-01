@tool
class_name CityLandCurve
extends Resource
## The land drawn from the side, as a line (Jyve, 2026-12-31): below 0 is sea, 0 to FLT_CITY flat land for the city, then hills, then
## mountains up to 100. A region preset with one (CityRegionPreset.resLandCurve) has its sea and mountains from this instead of from
## its bands. CityDrawnLand works out any spot from it.
##
## What the line runs along (intShape): west to east, with a second line from north to south that lifts or sinks the
## first; from the middle outwards; or the values of random noise, low to high. Past its ends the land carries on as it is there.

enum Shape { LINE, MIDDLE, NOISE }

## Up to this height is flat city land; past FLT_OPEN it is too hilly for one; past FLT_ROCK it is mountains.
const FLT_CITY: float = 10.0
const FLT_OPEN: float = 16.0
const FLT_ROCK: float = 30.0
const FLT_TOP: float = 100.0
const FLT_BOTTOM: float = -20.0

@export var intShape: Shape = Shape.LINE
## The line's points: x how far along it (0 to 1), y the height. In order, the first at 0 and the last at 1.
@export var pckAcross: PackedVector2Array = PackedVector2Array([Vector2(0.0, 5.0), Vector2(1.0, 5.0)])
## The same from north to south, added to the first (LINE only). Level at 0: the land is the same all the way.
@export var pckAlong: PackedVector2Array = PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.0, 0.0)])
## Metres from one end of the line to the other. MIDDLE: right across, so twice the line. NOISE: about how far apart the shapes are.
@export var fltSize: float = 100000.0
## How much noise moves the line up and down, and how far across its waves are, metres.
@export var fltWobble: float = 4.0
@export var fltWobbleSize: float = 6000.0
## Where on the line the player starts. Below 0, or where no city can be: the best place is found.
@export var fltStart: float = -1.0
@export var fltMountainHeight: float = 900.0


## The height of a line of points at fltAt, 0 to 1. Smooth, and never past the points on either side, so a level stretch stays level.
static func height_of(pckLine: PackedVector2Array, fltAt: float) -> float:
	var intLast: int = pckLine.size() - 1
	if intLast < 0:
		return 0.0
	if fltAt <= pckLine[0].x:
		return pckLine[0].y
	if fltAt >= pckLine[intLast].x:
		return pckLine[intLast].y
	var intI: int = 0
	while fltAt > pckLine[intI + 1].x:
		intI += 1
	var vc2A: Vector2 = pckLine[intI]
	var vc2B: Vector2 = pckLine[intI + 1]
	var fltWide: float = maxf(vc2B.x - vc2A.x, 0.0001)
	var fltT: float = (fltAt - vc2A.x) / fltWide
	var fltT2: float = fltT * fltT
	var fltT3: float = fltT2 * fltT
	return ((2.0 * fltT3 - 3.0 * fltT2 + 1.0) * vc2A.y + (fltT3 - 2.0 * fltT2 + fltT) * fltWide * _lean(pckLine, intI)
		+ (3.0 * fltT2 - 2.0 * fltT3) * vc2B.y + (fltT3 - fltT2) * fltWide * _lean(pckLine, intI + 1))


## How steep the line is at a point: level at a top, a bottom and the ends.
static func _lean(pckLine: PackedVector2Array, intI: int) -> float:
	if intI <= 0 or intI >= pckLine.size() - 1:
		return 0.0
	var vc2Was: Vector2 = pckLine[intI] - pckLine[intI - 1]
	var vc2Next: Vector2 = pckLine[intI + 1] - pckLine[intI]
	var fltWas: float = vc2Was.y / maxf(vc2Was.x, 0.0001)
	var fltNext: float = vc2Next.y / maxf(vc2Next.x, 0.0001)
	if fltWas * fltNext <= 0.0:
		return 0.0
	return 2.0 * fltWas * fltNext / (fltWas + fltNext)


func has_mountains() -> bool:
	var fltLift: float = 0.0
	if intShape == Shape.LINE:
		for vc2P: Vector2 in pckAlong:
			fltLift = maxf(fltLift, vc2P.y)
	for vc2P: Vector2 in pckAcross:
		if vc2P.y + fltLift > FLT_OPEN:
			return true
	return false


## What a height is, in a word.
static func word(fltUp: float) -> String:
	if fltUp < 0.0:
		return "sea"
	if fltUp <= FLT_CITY:
		return "city"
	return "hills" if fltUp < FLT_ROCK else "mountains"
