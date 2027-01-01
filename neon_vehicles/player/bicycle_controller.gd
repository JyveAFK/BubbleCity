class_name BicycleController
extends CarController
## The bicycle (M5): CarController's rolling ball on a smaller ball, slower, and leaning well
## into its turns. Everything else (keys, overrides, teleport(), signals) is CarController's.
##
## How it drives is in neon_vehicles/player/handling/bicycle.tres (CarHandling): without that applied it
## drives like the car.
##
## Drop it in: as a CarController. The model's wheels need "wheel" in their names; the front
## one steers.


func _init() -> void:
	bolSmoke = false
	bolMakeCamera = false
