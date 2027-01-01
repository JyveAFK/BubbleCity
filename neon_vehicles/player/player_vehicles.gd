class_name PlayerVehicles
extends RefCounted
## The player's vehicles that come from the vehicle kit's cyberpunk set (the two trucks too), the hearse, and the six rare ones only a whole-shift
## mission can bring, one row each, in the order of Rides.Mode from
## INT_FIRST on (LENT has none here): their recipe (neon_vehicles/kit/recipes/) and what is particular to driving them. The ten before them have their numbers
## where they are used. How each drives is its recipe's handling (neon_vehicles/player/handling/), its price what its parts cost
## (LoadoutSettings), and its room for pizzas is in game/loadout/loadout_settings.tres.
##
## To add one: a Mode at the end of CityPlayer's, its name in STR_NAMES and ARR_VEHICLES there, a row here, and its id in OwnModels
## and in neon_vehicles/models/vehicle_slots.tscn.
##
## Yours from the vehicle editor that are for sale (VehicleRecipe.bolForSale) come after all of those, numbered from Rides.Mode.size() on
## in load_own(). Those numbers change as you make more, so a saved game goes by their files (own_files, CourierKit).

## The first Rides.Mode that has a row here.
const INT_FIRST: int = 10

## recipe: the file in neon_vehicles/kit/recipes/. half: half its width and length, and tall: its height, metres. cam: the camera's distance, the
## extra distance at speed, and how high it looks. minutes: flat out on a full tank. rough: made for bad ground, so a flood slows it less.
## good: what it is good for, on the start screen.
const ARR_ROWS: Array[Dictionary] = [
	{"recipe": "long_buggy", "half": Vector2(1.25, 2.78), "tall": 1.9, "cam": Vector3(9.4, 4.4, 1.9), "minutes": 12.0, "rough": true,
		"good": "A fast desert buggy: off-road and floods."},
	{"recipe": "small_truck", "half": Vector2(1.08, 2.37), "tall": 2.6, "cam": Vector3(8.8, 3.6, 2.2), "minutes": 14.0, "rough": true,
		"good": "Small and tough: kerbs, hills and floods."},
	{"recipe": "six_wheel_van", "half": Vector2(1.1, 2.98), "tall": 2.9, "cam": Vector3(10.2, 3.6, 2.5), "minutes": 15.0, "rough": true,
		"good": "Six wheels: goes nearly anywhere."},
	{"recipe": "giant_camper", "half": Vector2(1.35, 2.98), "tall": 2.9, "cam": Vector3(10.8, 3.6, 2.6), "minutes": 18.0, "rough": true,
		"good": "Slow and huge: rolls over nearly anything."},
	{"recipe": "tiny_jet_car", "half": Vector2(1.02, 1.88), "tall": 1.9, "cam": Vector3(7.2, 5.6, 1.6), "minutes": 8.0,
		"good": "Tiny and slow, until the boost lights its jet."},
	{"recipe": "stretched_van", "half": Vector2(1.09, 3.16), "tall": 1.9, "cam": Vector3(10.0, 4.2, 1.9), "minutes": 12.0,
		"good": "A low, fast van."},
	{"recipe": "scrambler", "half": Vector2(0.42, 1.5), "tall": 1.4, "cam": Vector3(5.4, 3.2, 1.5), "minutes": 10.0, "rough": true,
		"good": "A light motorbike for kerbs, hills and bad roads."},
	{"recipe": "fat_tyre_bike", "half": Vector2(0.42, 1.55), "tall": 1.4, "cam": Vector3(5.6, 3.4, 1.5), "minutes": 10.0,
		"good": "A steady motorbike that grips well."},
	{"recipe": "big_wheel_bike", "half": Vector2(0.42, 1.48), "tall": 1.4, "cam": Vector3(5.8, 3.8, 1.5), "minutes": 9.0,
		"good": "A big, fast motorbike that takes its time to turn."},
	{"recipe": "sleek_bike", "half": Vector2(0.4, 1.36), "tall": 1.2, "cam": Vector3(5.6, 4.0, 1.4), "minutes": 9.0,
		"good": "A quick motorbike that turns sharply."},
	{"recipe": "light_bike", "half": Vector2(0.4, 1.37), "tall": 1.2, "cam": Vector3(5.8, 4.4, 1.4), "minutes": 8.0,
		"good": "The fastest motorbike."},
	{"recipe": "jet_bike", "half": Vector2(0.46, 1.74), "tall": 0.7, "cam": Vector3(6.6, 4.4, 1.0), "minutes": 9.0,
		"good": "Hovers, over water too, and faster than the hoverbike."},
	{"recipe": "jet_pod", "half": Vector2(0.4, 1.7), "tall": 0.7, "cam": Vector3(6.8, 5.0, 1.0), "minutes": 8.0,
		"good": "Hovers, over water too. The fastest there is, and slow to turn."},
	{"recipe": "hearse", "half": Vector2(1.0, 3.02), "tall": 1.95, "cam": Vector3(9.8, 4.0, 2.0), "minutes": 14.0,
		"good": "Long, smooth and warm: pizzas hardly cool in it."},
	{"recipe": "hauler", "half": Vector2(1.36, 4.57), "tall": 3.0, "cam": Vector3(14.5, 3.6, 3.0), "minutes": 22.0, "rough": true,
		"good": "A nine metre truck for the biggest orders. Slow, and wide in the corners."},
	{"recipe": "tanker", "half": Vector2(1.38, 4.66), "tall": 3.2, "cam": Vector3(14.8, 3.6, 3.1), "minutes": 26.0, "rough": true,
		"good": "As much room as the hauler and more fuel. The heaviest there is."},
	{"recipe": "interceptor", "half": Vector2(1.2, 2.45), "tall": 1.35, "cam": Vector3(7.8, 5.2, 1.5), "minutes": 9.0,
		"good": "Rare. Low and very fast, with room for little."},
	{"recipe": "dragster", "half": Vector2(1.22, 2.55), "tall": 1.7, "cam": Vector3(8.6, 6.0, 1.7), "minutes": 7.0,
		"good": "Rare. Nothing on wheels boosts harder. Lazy in the corners."},
	{"recipe": "salt_racer", "half": Vector2(1.15, 2.5), "tall": 1.6, "cam": Vector3(8.4, 4.8, 1.6), "minutes": 10.0,
		"good": "Rare. Fast, and it turns like nothing else."},
	{"recipe": "engine_racer", "half": Vector2(1.2, 2.4), "tall": 1.5, "cam": Vector3(8.0, 4.8, 1.6), "minutes": 8.0,
		"good": "Rare. Quick off the mark, loud, and it slides. Takes kerbs."},
	{"recipe": "armoured_coupe", "half": Vector2(1.22, 2.35), "tall": 1.65, "cam": Vector3(8.0, 4.6, 1.6), "minutes": 13.0, "rough": true,
		"good": "Rare. A fast car for bad roads, with room for a round."},
	{"recipe": "rover_buggy", "half": Vector2(1.23, 2.65), "tall": 1.85, "cam": Vector3(9.2, 4.6, 1.9), "minutes": 13.0, "rough": true,
		"good": "Rare. Made for another moon: floats over kerbs, hills and bumps."},
]
## Longer than this, half of it, metres, and its nose, tail and sides meet walls too (CarController.fltHalfLength), not only the ball it
## rolls on; and it stands further out at the pizza place, clear of the awning.
const FLT_LONG: float = 4.0
## A rider's weight, added to a bike's, kg.
const FLT_RIDER: float = 80.0

## The vehicle from the vehicle editor that a mission lends you (Rides.Mode.LENT), and a row like those above for it, measured from it.
static var resLent: VehicleRecipe = null
static var dicLent: Dictionary = {}

## Yours: those for sale, and those you have bought; and a row for each, measured when it is first asked for.
static var arrOwn: Array[VehicleRecipe] = []
static var _dicOwnRows: Dictionary[int, Dictionary] = {}
static var _arrAll: Array[int] = []

static var _arrRecipes: Array[VehicleRecipe] = []


# ---------------------------------------------------------------- yours from the vehicle editor

## Finds yours, when a world starts, before anything asks for vehicles. pckBought: the files of those bought, which stay
## yours if they are no longer for sale.
## Only a file's name counts here, not its folder: older saved games have them in another one.
static func load_own(pckBought: PackedStringArray) -> void:
	arrOwn.clear()
	_dicOwnRows.clear()
	_arrAll.clear()
	var arrBought: Array[String] = []
	for strBought: String in pckBought:
		arrBought.append(strBought.get_file())
	for strFile: String in KitLibrary.files(KitLibrary.STR_YOURS):
		var resRecipe: VehicleRecipe = load(strFile) as VehicleRecipe
		if can_lend(resRecipe) and (resRecipe.bolForSale or arrBought.has(strFile.get_file())):
			arrOwn.append(resRecipe)
	if not arrOwn.is_empty():
		print("[PlayerVehicles] %d of your own from the vehicle editor" % arrOwn.size())


static func is_own(intMode: int) -> bool:
	return intMode >= Rides.Mode.size()


## All the vehicles in the order they are listed: the bicycle, yours, then the rest of Rides.ARR_VEHICLES. Not to be changed.
static func all() -> Array[int]:
	if _arrAll.is_empty():
		_arrAll.assign(Rides.ARR_VEHICLES)
		for intI: int in range(arrOwn.size()):
			_arrAll.insert(intI + 1, Rides.Mode.size() + intI)
	return _arrAll


## How many Rides.Modes there are with yours, for arrays by them.
static func count() -> int:
	return Rides.Mode.size() + arrOwn.size()


## The files of yours by their number now, for a saved game.
static func own_files() -> Dictionary[int, String]:
	var dicOut: Dictionary[int, String] = {}
	for intI: int in range(arrOwn.size()):
		dicOut[Rides.Mode.size() + intI] = arrOwn[intI].resource_path
	return dicOut


## The number of the one in a file, or -1 if it is gone.
static func own_by_file(strFile: String) -> int:
	for intI: int in range(arrOwn.size()):
		if arrOwn[intI].resource_path.get_file() == strFile.get_file():
			return Rides.Mode.size() + intI
	return -1


# ---------------------------------------------------------------- all of them


## Whether a Rides.Mode is one of these.
static func has(intMode: int) -> bool:
	if is_own(intMode):
		return intMode < count()
	if intMode == Rides.Mode.LENT:
		return resLent != null
	return intMode >= INT_FIRST and _index(intMode) < ARR_ROWS.size()


## Which row is whose: LENT, which has none, is in the middle.
static func _index(intMode: int) -> int:
	return intMode - INT_FIRST - (1 if intMode > Rides.Mode.LENT else 0)


static func _row(intMode: int) -> Dictionary:
	if is_own(intMode):
		if not _dicOwnRows.has(intMode):
			_dicOwnRows[intMode] = _measured(recipe(intMode))
		return _dicOwnRows[intMode]
	return dicLent if intMode == Rides.Mode.LENT else ARR_ROWS[_index(intMode)]


## Whether one from the vehicle editor can be lent, or sold: those for the water and the microlight have only the game's own,
## and nobody drives a flying craft.
static func can_lend(resRecipe: VehicleRecipe) -> bool:
	return resRecipe != null and not [VehicleRecipe.Drive.JETSKI, VehicleRecipe.Drive.MICROLIGHT, VehicleRecipe.Drive.FLYING].has(resRecipe.intDrive)


## Takes up the one that is lent, or null. By way of CityPlayer.lend(), which lets the last one's body go.
static func lend(resRecipe: VehicleRecipe) -> void:
	resLent = resRecipe if can_lend(resRecipe) else null
	dicLent = _measured(resLent) if resLent != null else {}


## A row for one from the vehicle editor.
static func _measured(resRecipe: VehicleRecipe) -> Dictionary:
	var vc3Size: Vector3 = VehicleKit.measure(resRecipe)
	var vc2Half: Vector2 = Vector2(vc3Size.x * 0.5, vc3Size.z * 0.5)
	var bolCar: bool = resRecipe.intDrive == VehicleRecipe.Drive.CAR
	return {"half": vc2Half, "tall": vc3Size.y, "cam": Vector3((2.6 if bolCar else 2.2) + vc2Half.y * (2.4 if bolCar else 2.2), 4.0, 0.5 + vc3Size.y * 0.7),
		"minutes": 12.0, "rough": vc3Size.y > 2.4, "good": ""}


static func recipe(intMode: int) -> VehicleRecipe:
	if is_own(intMode):
		return arrOwn[intMode - Rides.Mode.size()]
	if intMode == Rides.Mode.LENT:
		return resLent
	if _arrRecipes.is_empty():
		for dicRow: Dictionary in ARR_ROWS:
			_arrRecipes.append(load("res://neon_vehicles/kit/recipes/%s.tres" % dicRow["recipe"]) as VehicleRecipe)
	return _arrRecipes[_index(intMode)]


static func is_car(intMode: int) -> bool:
	return has(intMode) and recipe(intMode).intDrive == VehicleRecipe.Drive.CAR


static func is_motorbike(intMode: int) -> bool:
	return has(intMode) and [VehicleRecipe.Drive.MOTORBIKE, VehicleRecipe.Drive.BICYCLE].has(recipe(intMode).intDrive)


static func is_hover(intMode: int) -> bool:
	return has(intMode) and recipe(intMode).intDrive == VehicleRecipe.Drive.HOVERBIKE


static func is_rough(intMode: int) -> bool:
	return has(intMode) and bool(_row(intMode).get("rough", false))


## A body to drive it with, set up but for its handling and model. cbWaterHeight: as HoverBikeController's.
static func make_body(intMode: int, cbWaterHeight: Callable) -> Node3D:
	if is_hover(intMode):
		var nodHover: HoverBikeController = HoverBikeController.new()
		nodHover.cbWaterHeight = cbWaterHeight
		nodHover.vc3Size = Vector3(0.8, 0.8, half(intMode).y * 2.0)
		return nodHover
	var nodRolling: CarController = BicycleController.new() if is_motorbike(intMode) else CarController.new()
	nodRolling.bolMakeCamera = false
	nodRolling.bolPlayerControlled = false
	nodRolling.bolUseOverride = true
	nodRolling.fltWheelRadius = recipe(intMode).fltWheelRadius
	if is_long(intMode):
		nodRolling.fltHalfLength = half(intMode).y
		nodRolling.fltHalfWidth = half(intMode).x
	return nodRolling


## Half the width and length, metres.
static func half(intMode: int) -> Vector2:
	return _row(intMode)["half"]


static func is_long(intMode: int) -> bool:
	return has(intMode) and half(intMode).y > FLT_LONG


static func tall(intMode: int) -> float:
	return _row(intMode)["tall"]


static func camera(intMode: int) -> Vector3:
	return _row(intMode)["cam"]


static func minutes(intMode: int) -> float:
	return _row(intMode)["minutes"]


## "in the long buggy", "on the scrambler".
static func aboard(intMode: int, strName: String) -> String:
	return ("in the " if is_car(intMode) else "on the ") + strName


static func good_for(intMode: int) -> String:
	if is_own(intMode):
		return recipe(intMode).strGoodFor if recipe(intMode).strGoodFor != "" else "Your own design."
	return _row(intMode)["good"]


static func weight(intMode: int) -> float:
	return recipe(intMode).fltWeight + (0.0 if is_car(intMode) else FLT_RIDER)


## A round number for the end of its speed dial, km/h: past its speed with boost.
static func dial_most(intMode: int) -> float:
	var resDrives: VehicleHandling = recipe(intMode).handling()
	return ceilf(float(resDrives.get("fltMaxSpeed")) * float(resDrives.get("fltBoostMultiplier")) * 3.6 / 40.0) * 40.0


## How high its origin is over the ground its wheels stand on, metres: a hovering one's is its middle.
static func _origin_up(intMode: int) -> float:
	return tall(intMode) * 0.5 if is_hover(intMode) else 0.0


## Where its engine smokes from after a crash, in its own frame, metres.
static func engine_at(intMode: int) -> Vector3:
	return Vector3(0.0, tall(intMode) * 0.55 - _origin_up(intMode), -half(intMode).y * 0.65 if is_car(intMode) else 0.0)


## Around it at a garage, metres: how far out the spanners fly, and how high up.
static func round_at(intMode: int) -> Vector2:
	return half(intMode) + Vector2(0.8, 0.2)


static func middle(intMode: int) -> float:
	return maxf(tall(intMode) * 0.5 - _origin_up(intMode), 0.15)


## Where its fuel cap is, on its right.
static func tank_at(intMode: int) -> Vector3:
	return Vector3(half(intMode).x * 0.9, tall(intMode) * 0.5 - _origin_up(intMode), half(intMode).y * 0.4)


## Where the steam of the pizzas comes out if its model has no box to show.
static func box_at(intMode: int) -> Vector3:
	return Vector3(0.0, tall(intMode) - _origin_up(intMode) + 0.2, half(intMode).y * 0.25)


## Its back wheels on the ground, for the water they throw up. None if it hovers.
static func back_wheels(intMode: int) -> Array:
	if is_hover(intMode):
		return []
	var vc2Half: Vector2 = half(intMode)
	if is_motorbike(intMode):
		return [Vector3(0.0, 0.08, vc2Half.y * 0.7 + 0.3)]
	return [Vector3(-vc2Half.x * 0.86, 0.1, vc2Half.y * 0.7 + 0.3), Vector3(vc2Half.x * 0.86, 0.1, vc2Half.y * 0.7 + 0.3)]
