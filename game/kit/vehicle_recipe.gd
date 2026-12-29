class_name VehicleRecipe
extends Resource
## What a vehicle is made of: a body, wheels, and the parts fitted on it, with its colours and what drives it. Make and
## change them in the vehicle editor (game/kit/editor/vehicle_editor.tscn, F6), or open one in the Inspector. The kit's
## own are in game/kit/recipes/, yours in game/kit/vehicles/ (KitLibrary). VehicleKit puts them together.

## Which controller drives it. The bicycle and the motorbike are both BicycleController, with their own numbers.
enum Drive { CAR, HOVERBIKE, JETSKI, MICROLIGHT, BICYCLE, MOTORBIKE }

const STR_DRIVES: Array[String] = ["Car", "Hoverbike", "Jetski", "Microlight", "Bicycle", "Motorbike"]
## How each drives unless resHandling says otherwise: game/player/handling/<this>.tres.
const STR_HANDLING: Array[String] = ["car", "hoverbike", "jetski", "microlight", "bicycle", "motorbike"]
const STR_HANDLING_FOLDER: String = "res://game/player/handling/"
## intStripes: whatever the traffic or the player picks.
const INT_ANY_STRIPES: int = -1

## What it is called: "wedge".
@export var strName: String = ""
## One of the kit's bodies (KitBodies, KitCraft), or the name of one of your own in user_models/scenes/kit/, "body_" left off.
@export_custom(PROPERTY_HINT_ENUM_SUGGESTION, "coupe,cruiser_van,fastback,lifted_van,two_door,wagon,wedge,hoverbike,jetski,microlight,bicycle,motorbike") var strBody: String = "two_door"
## Raises the body over its wheels, metres.
@export var fltLift: float = 0.0
@export var arrFittings: Array[KitFitting] = []

@export_group("Driving")
@export var intDrive: Drive = Drive.CAR
## How it drives, for the same kind of controller: coupe.tres, say. Empty: the usual one for intDrive.
@export var resHandling: VehicleHandling = null

@export_group("Wheels")
## Empty: none.
@export_custom(PROPERTY_HINT_ENUM_SUGGESTION, KitParts.STR_WHEELS) var strWheel: String = "wheel_road"
## From the hub to the road, and how wide they are, metres.
@export var fltWheelRadius: float = 0.33
@export var fltWheelWidth: float = 0.24
## The ones behind the front ones, where they differ: "" and 0 for the same.
@export_custom(PROPERTY_HINT_ENUM_SUGGESTION, KitParts.STR_WHEELS) var strBackWheel: String = ""
@export var fltBackRadius: float = 0.0
@export var fltBackWidth: float = 0.0

@export_group("Colours")
## Its paint. Off: as the traffic picks (white, black or olive).
@export var bolOwnPaint: bool = false
@export_color_no_alpha var colPaint: Color = Color(0.86, 0.86, 0.83)
## The dark trim of the body and the parts.
@export var bolOwnTrim: bool = false
@export_color_no_alpha var colTrim: Color = Color(0.09, 0.09, 0.1)
## Its headlights and light bars. The tail lights and indicators stay red and amber, unless a part has a colour of its own.
@export var bolOwnLights: bool = false
@export_color_no_alpha var colLights: Color = Color(1.0, 0.95, 0.82)
## The rims of its wheels.
@export var bolOwnRims: bool = false
@export_color_no_alpha var colRims: Color = Color(0.5, 0.52, 0.55)
## CarStripes.Kind, on bodies that take them.
@export_enum("As the traffic picks:-1", "No stripes:0", "Classic:1", "Humans:2", "Shorts:3", "Elves:4", "Greenskins:5", "Undead:6", "Others:7") var intStripes: int = INT_ANY_STRIPES

@export_group("In the traffic")
## One of yours (KitLibrary.STR_YOURS) joins the city's traffic with this on, if it drives as a car.
@export var bolInTraffic: bool = false
## How common it is, next to a saloon's 5.
@export var fltCommon: float = 0.8
## Kilograms, for when it is hit.
@export var fltWeight: float = 1300.0


## Another just like it, which shares no fittings with it.
func copy() -> VehicleRecipe:
	var resOut: VehicleRecipe = duplicate() as VehicleRecipe
	var arrOwn: Array[KitFitting] = []
	for resFitting: KitFitting in arrFittings:
		if resFitting != null:
			arrOwn.append(resFitting.duplicate() as KitFitting)
	resOut.arrFittings = arrOwn
	return resOut


## How it drives: its own choice if that suits its controller, else the usual one.
func handling() -> VehicleHandling:
	var resUsual: VehicleHandling = load(STR_HANDLING_FOLDER + STR_HANDLING[intDrive] + ".tres") as VehicleHandling
	if resHandling != null and resHandling.get_script() == resUsual.get_script():
		return resHandling
	return resUsual
