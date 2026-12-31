class_name SheetArea
extends Resource
## One named area of your texture sheet that the buildings can repeat (SheetLayout).

@export var strName: String = ""
## Where it is on the sheet, in pixels of a picture SheetLayout.intPictureSize across. It must look right with itself side by side.
@export var rctArea: Rect2 = Rect2(0.0, 0.0, 512.0, 512.0)
## How much of a wall it covers once, metres.
@export var vc2Metres: Vector2 = Vector2(4.0, 4.0)
