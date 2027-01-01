class_name FlyerRoles
extends RefCounted
## What flying craft are for (VehicleRecipe.intRole). A role says where a craft flies, which hulls the game makes one from (FlyerMaker), and
## whether it may carry weapons: only police and private security do, the others have empty mounting points.

enum Role { TAXI, COURIER, PERSONAL, LARGE, POLICE, SECURITY, AMBULANCE, LIMO, SKIMMER, PLANE, CARGO_SHIP, BLIMP, SKYCRANE, CARGO_PLANE }

## In the order of Role: its name, where it flies (words for the editor), and its hulls.
const ARR_ROLES: Array[Dictionary] = [
	{"name": "Taxi", "flies": "Between the towers, from roof to roof.", "hulls": ["air_taxi"]},
	{"name": "Rocket courier", "flies": "High over the roofs, fast and nearly straight, from one corporate tower to another far away.", "hulls": ["rocket_frame", "dart_frame"]},
	{"name": "Personal", "flies": "Between the towers: up from a roof, then away, curving round the skyscrapers.", "hulls": ["sky_racer", "needle", "twin_tail"]},
	{"name": "Larger craft", "flies": "Just above the roofs: slow over the city, fast once it reaches the mountains.", "hulls": ["sky_truck", "long_lifter", "bubble_lifter", "fork_nose"]},
	{"name": "Police", "flies": "Just above the roofs, slow and heavy, dipping lower to hover.", "hulls": ["gunship", "air_apc"]},
	{"name": "Private security", "flies": "Just above the roofs, slow and heavy, dipping lower to hover.", "hulls": ["gunship", "air_apc"]},
	{"name": "Ambulance", "flies": "Just above the roofs, faster and smoother than the rest, down to corporate roof pads.", "hulls": ["sky_ambulance"]},
	{"name": "Corporate limo", "flies": "Slow and level between corporate towers, from roof pad to roof pad.", "hulls": ["sky_limo"]},
	{"name": "Skimmer", "flies": "From skyport to skyport, over the city.", "hulls": ["skimmer"]},
	{"name": "Passenger plane", "flies": "In to and out of the airports.", "hulls": ["airliner"]},
	{"name": "Cargo ship", "flies": "Highest of all, from airport to airport, climbing and coming down slowly.", "hulls": ["cargo_ship"]},
	{"name": "Cargo blimp", "flies": "Slowest of all, drifting between airports and docking spires.", "hulls": ["blimp"]},
	{"name": "Skycrane", "flies": "Hovers over the container port, warehouses and hangars, lifting containers.", "hulls": ["skycrane"]},
	{"name": "Cargo plane", "flies": "In to and out of the airports, to their hangars.", "hulls": ["freighter"]},
]


static func names() -> Array[String]:
	var arrOut: Array[String] = []
	for dicRole: Dictionary in ARR_ROLES:
		arrOut.append(dicRole["name"])
	return arrOut


static func name_of(intRole: int) -> String:
	return ARR_ROLES[intRole]["name"]


static func flies(intRole: int) -> String:
	return ARR_ROLES[intRole]["flies"]


static func is_armed(intRole: int) -> bool:
	return intRole == Role.POLICE or intRole == Role.SECURITY


## Needs a runway: wings keep it up, not fans or jets under it.
static func has_runway(intRole: int) -> bool:
	return intRole == Role.PLANE or intRole == Role.CARGO_PLANE


static func hulls(intRole: int) -> Array[String]:
	var arrOut: Array[String] = []
	arrOut.assign(ARR_ROLES[intRole]["hulls"])
	return arrOut
