class_name VehicleRecipe
extends Resource
## What a car or van is made of: a body, wheels, and the parts fitted on it. The ones in use are in game/kit/recipes/:
## open one in the inspector to change it. To make a new vehicle, duplicate one, change it, and add it to "More
## vehicles" in game/traffic/traffic_settings.tres. VehicleKit puts them together.

## What it is called: "wedge".
@export var strName: String = ""
## One of the kit's bodies (KitBodies), or the name of one of your own in user_models/scenes/kit/, "body_" left off.
@export_custom(PROPERTY_HINT_ENUM_SUGGESTION, "coupe,cruiser_van,fastback,lifted_van,two_door,wagon,wedge") var strBody: String = "two_door"
## Raises the body over its wheels, metres.
@export var fltLift: float = 0.0
@export var arrFittings: Array[KitFitting] = []

@export_group("Wheels")
@export_custom(PROPERTY_HINT_ENUM_SUGGESTION, KitParts.STR_WHEELS) var strWheel: String = "wheel_road"
## From the hub to the road, and how wide they are, metres.
@export var fltWheelRadius: float = 0.33
@export var fltWheelWidth: float = 0.24
## The ones behind the front ones, where they differ: "" and 0 for the same.
@export_custom(PROPERTY_HINT_ENUM_SUGGESTION, KitParts.STR_WHEELS) var strBackWheel: String = ""
@export var fltBackRadius: float = 0.0
@export var fltBackWidth: float = 0.0

@export_group("In the traffic")
## How common it is, next to a saloon's 5.
@export var fltCommon: float = 0.8
## Kilograms, for when it is hit.
@export var fltWeight: float = 1300.0
