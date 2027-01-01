class_name VehicleRecipe
extends Resource
## What a vehicle is made of: a body, wheels, and the parts fitted on it, with its colours and what drives it. Make and
## change them in the vehicle editor (neon_vehicles/kit/editor/vehicle_editor.tscn, F6), or open one in the Inspector. The kit's
## own are in neon_vehicles/kit/recipes/, yours in own_vehicles/ (KitLibrary). VehicleKit puts them together.

## Which controller drives it. The bicycle and the motorbike are both BicycleController, with their own numbers. Nobody drives a
## flying craft: it is for the air over the city, and intRole says what it does there.
enum Drive { CAR, HOVERBIKE, JETSKI, MICROLIGHT, BICYCLE, MOTORBIKE, FLYING }

enum Era { OLD, CONTEMPORARY, FUTURISTIC }
## In the traffic: on any road; only on highways, which it never leaves for the streets; only outside the city; only as one of a
## TrafficBand or parked by the police, never as an ordinary car.
enum Where { ANYWHERE, HIGHWAYS, WILDS, SPECIAL }

const STR_ERAS: Array[String] = ["Old", "Contemporary", "Futuristic"]
const STR_WHERES: Array[String] = ["On any road", "Highways only", "Outside the city", "Never by itself"]
const STR_DRIVES: Array[String] = ["Car", "Hoverbike", "Jetski", "Microlight", "Bicycle", "Motorbike", "Flying craft"]
## How each drives unless resHandling says otherwise: neon_vehicles/player/handling/<this>.tres. The last only fills the place of a flying craft.
const STR_HANDLING: Array[String] = ["car", "hoverbike", "jetski", "microlight", "bicycle", "motorbike", "hoverbike"]
const STR_BODIES: String = "coupe,cruiser_van,fastback,lifted_van,two_door,wagon,wedge,hearse,hoverbike,jetski,microlight,bicycle,motorbike,fat_sports,long_buggy,hauler,armoured_truck,crew_pickup,offroad_coupe,small_truck,armoured_carrier,six_wheel_van,rover_buggy,giant_camper,tiny_car,interceptor,open_buggy,salt_racer,armoured_coupe,long_hood,stretched_van,raised_camper,engine_racer,dragster,desert_hauler,tanker,tank,big_wheel_bike,street_fat,scrambler,sleek_bike,light_bike,jet_bike,jet_pod,air_taxi,rocket_frame,dart_frame,sky_racer,needle,twin_tail,sky_truck,long_lifter,bubble_lifter,fork_nose,gunship,air_apc,sky_ambulance,sky_limo,skimmer,airliner,freighter,cargo_ship,blimp,skycrane"
const STR_HANDLING_FOLDER: String = "res://neon_vehicles/player/handling/"
## The units each kind of vehicle has room for unless intCarries says otherwise, in the order of Drive.
const INT_USUAL_ROOM: Array[int] = [20, 6, 6, 4, 4, 6, 20]
## intStripes: whatever the traffic or the player picks.
const INT_ANY_STRIPES: int = -1

## What it is called: "wedge".
@export var strName: String = ""
## One of the kit's bodies (KitBodies, KitCraft, KitFlyer), or the name of one of your own in user_models/scenes/kit/, "body_" left off.
@export_custom(PROPERTY_HINT_ENUM_SUGGESTION, STR_BODIES) var strBody: String = "two_door"
## Raises the body over its wheels, metres.
@export var fltLift: float = 0.0
@export var arrFittings: Array[KitFitting] = []

@export_group("Driving")
@export var intDrive: Drive = Drive.CAR
## How it drives, for the same kind of controller: coupe.tres, say. Empty: the usual one for intDrive.
@export var resHandling: VehicleHandling = null
## The units it has room for with an ordinary box: a pizza takes 1 (CargoItem). 0: the usual for intDrive (carries).
@export_range(0, 1000) var intCarries: int = 0
## How fast a pizza cools in it, as times the usual, on top of what the box does (PizzaBox.fltCooling). The hearse is warm.
@export_range(0.0, 2.0, 0.05) var fltCooling: float = 1.0

@export_group("In the air")
## What a flying craft is for, which says where it flies and whether it may carry weapons (FlyerRoles).
@export var intRole: FlyerRoles.Role = FlyerRoles.Role.PERSONAL

@export_group("In the shop")
## One of yours (KitLibrary.STR_YOURS) is for sale at the start of a shift with this on, for what its parts cost. Not those for the
## water or the air (PlayerVehicles.can_lend).
@export var bolForSale: bool = false
## What it is good for, in a few words, on the start screen. Empty: that it is your own design.
@export var strGoodFor: String = ""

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
## The second colour, on the bodies that have one (KitCyber).
@export var bolOwnSecond: bool = false
@export_color_no_alpha var colSecond: Color = Color(0.82, 0.36, 0.06)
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
## How old it looks. The "Road vehicles" option picks by it.
@export var intEra: Era = Era.OLD
## Where the traffic has it.
@export var intWhere: Where = Where.ANYWHERE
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


## The units it has room for, before its box adds any.
func carries() -> int:
	return intCarries if intCarries > 0 else INT_USUAL_ROOM[intDrive]


## How it drives: its own choice if that suits its controller, else the usual one.
func handling() -> VehicleHandling:
	var resUsual: VehicleHandling = load(STR_HANDLING_FOLDER + STR_HANDLING[intDrive] + ".tres") as VehicleHandling
	if resHandling != null and resHandling.get_script() == resUsual.get_script():
		return resHandling
	return resUsual
