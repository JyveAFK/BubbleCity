class_name SkyCrane
extends RefCounted
## One flying crane and the place it works at (SkyCranes): a few places for stacks close together, and containers of its own that it moves from
## one to another.

enum Doing { FLY, LOWER, HOLD, RAISE }


## A container it moves about, on one of its spots.
class Box:
	extends RefCounted
	var intPaint: int = 8
	var intSpot: int = 0


## What its places are measured from, world metres (64-bit).
var fltBaseX: float = 0.0
var fltBaseZ: float = 0.0
## Its spots: the top of the stack there, from the base (y: height), and the way containers lie on it, radians.
var arrSpots: Array[Vector3] = []
var pckLie: PackedFloat32Array = PackedFloat32Array()
var arrBoxes: Array[Box] = []
## The one on its hook, and where it goes.
var objBox: Box = null
var intGoal: int = 0
## How high its hook's rope begins while it works.
var fltHigh: float = 0.0
## A blimp instead of a skycrane.
var bolBlimp: bool = false
var intPaint: int = 0
var intDoing: int = Doing.FLY
## Since it began what it is doing, seconds, and how long that takes.
var fltSince: float = 0.0
var fltLong: float = 1.0
## Where its rope begins, and where that was and will be when it has flown there; the ways it faces.
var vc3At: Vector3 = Vector3.ZERO
var vc3From: Vector3 = Vector3.ZERO
var vc3To: Vector3 = Vector3.ZERO
var fltYaw: float = 0.0
var fltYawFrom: float = 0.0
var fltYawTo: float = 0.0
## How far down the hook is, and how far down it goes here.
var fltRope: float = 2.5
var fltRopeFull: float = 2.5
## How the container lies, and how the hook swings: metres aside, and metres a second.
var fltLie: float = 0.0
var vc2Swing: Vector2 = Vector2.ZERO
var vc2SwingFast: Vector2 = Vector2.ZERO
var vc3Was: Vector3 = Vector3.ZERO
var vc3FastWas: Vector3 = Vector3.ZERO
var fltShown: float = 0.0
var bolLeaving: bool = false
var fltBlades: float = 0.0
var fltBeat: float = 0.0
## All of the air it works in, for the everyday craft to go round.
var objGiant: AirGiant = AirGiant.new()


## The top of what stands on a spot, its own containers too.
func top_of(intSpot: int) -> float:
	var fltTop: float = arrSpots[intSpot].y
	for objEach: Box in arrBoxes:
		if objEach.intSpot == intSpot and objEach != objBox:
			fltTop += CityPlaceholders.VC3_CONTAINER.y
	return fltTop


func is_free(intSpot: int) -> bool:
	for objEach: Box in arrBoxes:
		if objEach.intSpot == intSpot:
			return false
	return true


func begin(intWhat: int, fltFor: float) -> void:
	intDoing = intWhat
	fltSince = 0.0
	fltLong = maxf(fltFor, 0.5)
