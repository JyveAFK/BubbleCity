class_name Rider
extends Node3D
## Whoever is out in the city, as the city and the vehicles know them: where they are, what they are on (a number of the vehicles', 0 is on
## foot), and what can be done to them. This one is nobody: the city can be flown round with it. A game makes its own (CityPlayer) and
## answers what it can; what it leaves out stays as harmless as it is here.

## One of the traffic's cars has hit your vehicle, or you it (knock, nudge).
@warning_ignore("unused_signal")
signal knocked(objHit: VehicleHit)
## A vehicle's body has been made, the first time it is wanted.
@warning_ignore("unused_signal")
signal vehicle_made(intWhich: int)

## What you are on: 0 is on foot, the rest the vehicles' numbers.
var intMode: int = 0
## True on the ground, false with the fly camera.
var bolPlaying: bool = false
## On a train.
var bolRiding: bool = false
## Being put somewhere: the city there isn't solid yet.
var bolWaiting: bool = false


# ---------------------------------------------------------------- who and where

## What you are now: the walker, or the vehicle you are on. Null until there is one.
func body() -> Node3D:
	return null


func body_of(_intWhich: int) -> Node3D:
	return null


## You on foot, or null until you have been down on the ground.
func walker() -> CharacterBody3D:
	return null


func is_on_foot() -> bool:
	return intMode == 0


## On foot and every vehicle, by number. None until there are bodies.
func all_of() -> Array[int]:
	return []


## Whether a body is somewhere in the world just now: you on foot, or a vehicle, ridden or not.
func is_out(_intWhich: int) -> bool:
	return false


## You and all your vehicles, for rays that should miss them.
func own_rids() -> Array[RID]:
	return []


# ---------------------------------------------------------------- how you move

## How fast you are going and which way, metres a second.
func velocity() -> Vector3:
	return Vector3.ZERO


## True while you are on a vehicle and it is moving by itself: not being put somewhere, nor held.
func is_driving() -> bool:
	return false


## In what rolls as a ball to whatever it touches: cars and bicycles.
func is_on_ball() -> bool:
	return false


## Going down in the water.
func is_sinking() -> bool:
	return false


## Where the back wheels are that slide or brake hard, in the body's own frame. None: they don't.
func skidding_wheels() -> Array:
	return []


## In a manhole, where it is dark.
func is_on_ladder() -> bool:
	return false


# ---------------------------------------------------------------- your shape and weight

## Half your width and length as the drivers see you, metres.
func half() -> Vector2:
	return Vector2(0.5, 0.4)


## Half the width and length you knock things over with, metres.
func bumper() -> Vector2:
	return Vector2.ZERO


## Your outlines from above, in metres to your right and behind you, each with the heights over your
## origin it is solid between: [PackedVector2Array, from, to].
func shapes() -> Array[Array]:
	return []


## Kilograms: in a hit the lighter one is thrown more.
func weight() -> float:
	return 80.0


# ---------------------------------------------------------------- what is done to you

## A line at the bottom of the screen for a few seconds.
func say(strText: String, _fltSeconds: float = 3.0) -> void:
	print(strText)


## Something has hit your vehicle: its speed changes by vc3Change (m/s) and it spins (radians a second).
func knock(_vc3Change: Vector3, _fltSpin: float, _objHit: VehicleHit) -> void:
	pass


## The same for a lighter touch: its speed changes, but you keep control.
func nudge(_vc3Change: Vector3, _objHit: VehicleHit) -> void:
	pass


## Slows a car or bicycle to a speed along the ground, by at most fltBy this tick, metres a second.
func slow_to(_fltMost: float, _fltBy: float) -> void:
	pass


## The world has moved the camera to world x, z.
func on_teleport(_fltX: float, _fltZ: float) -> void:
	pass


## What you stand on has turned: the view turns with it.
func turn_view(_fltTurn: float) -> void:
	pass


## Something large that carries you along is about (the top of a massive blimp), or null.
func stand_on(_nodDeck: Node3D) -> void:
	pass


# ---------------------------------------------------------------- what is fitted to your vehicle, and the job you are on

## How much an engine burns, as a share of the usual.
func burn_share(_intWhich: int) -> float:
	return 1.0


## How much a crash damages a vehicle, as a share of the usual.
func damage_share(_intWhich: int) -> float:
	return 1.0


## The same for a crash with the traffic: what a ram bar leaves of it.
func ram_share(_intWhich: int) -> float:
	return 1.0


## What the job you are on makes of any damage to a vehicle.
func damage_times() -> float:
	return 1.0
