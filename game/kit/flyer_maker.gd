class_name FlyerMaker
extends RefCounted
## Makes up flying craft from the vehicle kit, for the air over the city and the vehicle editor's Make one up: make(role, number) gives a VehicleRecipe,
## always the same one for the same number. It picks a hull for the role (FlyerRoles), one of the hull's ways to fly, and the rest,
## all from what fits that hull, then has FlyerCheck look at it; one that isn't safe is made again.
##
## Another hull, or another part for one: add it to DIC_FITS. The first of every choice, in the first of a hull's ways, must be safe together,
## for when nothing else is (tools/check_flyers.gd tries them all).

const INT_TRIES: int = 16

## For each hull, its ways to fly and what else goes on it: which mounts, and the parts to pick one from for all of those. An
## empty name is nothing.
const DIC_FITS: Dictionary[String, Dictionary] = {
	"air_taxi": {
		"ways": [{"Arm_Front,Arm_Back": "arm_strut,arm_beam", "Tip_Front,Tip_Back": "fan_cowled,fan_open"}, {"Arm_Front,Arm_Mid,Arm_Back": "arm_beam,arm_strut", "Tip_Front,Tip_Mid,Tip_Back": "fan_open,fan_cowled"}, {"Rotor": "rotor_twin,rotor_main", "Rotor_Tail": "rotor_tail"}],
		"dress": {"Gear_Front,Gear_Back": "gear_leg,gear_foot", "Tailfin_Low": "tailfin_plate,tailfin_swept,", "Marking": "marking_bands,", "Glow": "running_light", "Lamp": "lamp_square,lamp_twin"}},
	"rocket_frame": {
		"ways": [{"Main": "rocket_engine", "Lift_Front,Lift_Back": "lift_jet"}],
		"dress": {"Seat": "seat", "Bars": "handlebars", "Skid": "gear_skid", "Tailfin": ",tailfin_swept,tailfin_plate", "Tailfin_Low": "tailfin_plate,tailfin_swept,", "Marking": "marking_bands,marking_teeth,", "Hardpoint": ",hardpoint", "Lamp": "lamp_round,lamp_square", "Tail": "lamp_tail", "Antenna": "antenna,"}},
	"dart_frame": {
		"ways": [{"Main": "rocket_engine", "Lift_Front,Lift_Back": "lift_jet"}],
		"dress": {"Seat": "seat", "Bars": "handlebars", "Skid": "gear_skid", "Tailfin": ",tailfin_swept", "Tailfin_Low": ",tailfin_plate,tailfin_swept", "Marking": "marking_bands,marking_teeth,", "Hardpoint": ",hardpoint", "Lamp": "lamp_square,lamp_round", "Tail": "lamp_tail", "Antenna": "antenna,"}},
	"sky_racer": {
		"ways": [{"Thrust": "thruster_round,thruster_square", "Lift_Front,Lift_Back": "lift_jet"}, {"Arm": "arm_wing_swept,arm_beam,arm_wing", "Tip": "thruster_slim,fan_cowled", "Lift_Front,Lift_Back": "lift_jet"}],
		"dress": {"Skid": "gear_skid", "Tailfin": ",tailfin_swept", "Tailfin_Low": ",tailfin_plate,tailfin_swept", "Marking": "marking_bands,marking_teeth,", "Hardpoint": "hardpoint", "Lamp": "lamp_twin,lamp_round,lamp_square", "Tail": "lamp_tail", "Antenna": "antenna,", "Glow": ",running_light"}},
	"needle": {
		"ways": [{"Thrust": "thruster_round,thruster_square,thruster_slim", "Lift_Front,Lift_Back": "lift_jet"}, {"Arm": "arm_wing_swept,arm_wing", "Thrust": "thruster_slim,thruster_round", "Lift_Front,Lift_Back": "lift_jet"}, {"Arm": "arm_wing,arm_beam", "Tip": "thruster_slim,fan_cowled", "Main": "rocket_engine", "Lift_Front,Lift_Back": "lift_jet"}],
		"dress": {"Gear_Front,Gear_Back": "gear_leg,gear_foot", "Tailfin_Low": "tailfin_swept,tailfin_plate,tailfin_tall", "Marking": "marking_bands,", "Hardpoint": "hardpoint", "Lamp": "lamp_round,lamp_square", "Tail": "lamp_tail", "Antenna": "antenna,", "Glow": ",running_light"}},
	"twin_tail": {
		"ways": [{"Thrust": "thruster_round,thruster_slim", "Lift_Front,Lift_Back": "lift_jet"}, {"Rotor": "rotor_main,rotor_twin", "Thrust": "thruster_slim,thruster_round"}, {"Arm": "arm_beam,arm_wing", "Tip": "fan_cowled,fan_open,thruster_slim", "Lift_Front,Lift_Back": "lift_jet"}],
		"dress": {"Skid": "gear_skid", "Tailfin": "tailfin_swept,tailfin_tall,tailfin_plate", "Marking": "marking_bands,", "Hardpoint": "hardpoint", "Lamp": "lamp_round,lamp_square", "Tail": "lamp_tail", "Antenna": "antenna,"}},
	"sky_truck": {
		"ways": [{"Thrust": "thruster_round,thruster_square", "Lift_Front,Lift_Back": "lift_jet"}, {"Arm": "arm_beam,arm_wing,arm_strut", "Tip": "fan_cowled,thruster_round,fan_open", "Lift_Front,Lift_Back": "lift_jet"}],
		"dress": {"Gear_Front,Gear_Back": "gear_foot,gear_leg", "Tailfin_Low": ",tailfin_plate,tailfin_tall", "Marking": "marking_bands,marking_hexagon,", "Hardpoint": "hardpoint", "Roof_Front": "lamps_roof,light_bar", "Lamp": "lamp_square,lamp_twin", "Tail": "lamp_tail", "Antenna": "antenna,", "Glow": ",running_light", "Belly": ",cargo_pod"}},
	"long_lifter": {
		"ways": [{"Arm": "arm_wing", "Thrust": "thruster_round,thruster_slim", "Lift_Front,Lift_Back": "lift_jet"}, {"Arm": "arm_wing,arm_beam", "Tip": "fan_cowled,thruster_slim,thruster_round", "Lift_Front,Lift_Back": "lift_jet"}],
		"dress": {"Gear_Front,Gear_Back": "gear_leg,gear_foot", "Tailfin": "tailfin_tall,tailfin_swept", "Tailfin_Low": "tailfin_plate,tailfin_tall", "Marking": "marking_teeth,marking_bands,", "Hardpoint": "hardpoint", "Lamp": "lamp_round,lamp_square", "Tail": "lamp_tail", "Antenna": "antenna", "Hatch": "hatch", "Glow": ",running_light"}},
	"bubble_lifter": {
		"ways": [{"Thrust": "thruster_round,thruster_square", "Lift_Front,Lift_Back": "lift_jet"}, {"Arm": "arm_wing,arm_wing_swept,arm_beam", "Tip": "thruster_round,fan_cowled,thruster_slim", "Lift_Front,Lift_Back": "lift_jet"}],
		"dress": {"Gear_Front,Gear_Back": "gear_foot,gear_leg", "Tailfin_Low": "tailfin_tall,tailfin_swept,tailfin_plate", "Marking": "marking_teeth,marking_bands,", "Hardpoint": "hardpoint", "Lamp": "lamp_round,lamp_twin", "Tail": "lamp_tail", "Antenna": "antenna,", "Glow": ",running_light"}},
	"fork_nose": {
		"ways": [{"Thrust": "thruster_round,thruster_square", "Lift_Front,Lift_Back": "lift_jet"}, {"Arm": "arm_wing_swept,arm_wing", "Tip": "thruster_slim,fan_cowled", "Main": "rocket_engine", "Lift_Front,Lift_Back": "lift_jet"}],
		"dress": {"Gear_Front,Gear_Back": "gear_foot,gear_leg", "Tailfin": "tailfin_tall,tailfin_swept,", "Marking_Nose": "marking_teeth,", "Marking": ",marking_bands", "Hardpoint": "hardpoint", "Lamp": "lamp_round,lamp_square", "Tail": "lamp_tail", "Antenna": "antenna", "Glow": ",running_light"}},
	"gunship": {
		"ways": [{"Rotor": "rotor_main,rotor_twin", "Rotor_Tail": "rotor_tail", "Thrust": "thruster_round,thruster_square", "Arm": "arm_wing,arm_beam"}, {"Rotor": "rotor_main,rotor_twin", "Rotor_Tail": "rotor_tail", "Arm": "arm_wing,arm_beam", "Tip": "thruster_round,thruster_slim"}],
		"dress": {"Gear_Front,Gear_Back": "gear_leg,gear_foot", "Tailfin_Low": "tailfin_plate,tailfin_tall", "Marking": "marking_bands,", "Lamp": "lamp_twin,lamp_round", "Tail": "lamp_tail", "Antenna": ","}},
	"air_apc": {
		"ways": [{"Arm": "arm_beam,arm_wing", "Tip": "fan_cowled"}, {"Arm_Front,Arm_Back": "arm_beam,arm_strut", "Tip_Front,Tip_Back": "fan_cowled,thruster_slim,thruster_round"}],
		"dress": {"Gear_Front,Gear_Back": "gear_foot,gear_leg", "Tailfin_Low": ",tailfin_plate,tailfin_tall", "Marking": "marking_bands,", "Lamp": "lamp_row,lamp_twin", "Tail": "lamp_tail", "Antenna": "antenna"}},
	"sky_ambulance": {
		"ways": [{"Rotor": "rotor_main,rotor_twin", "Thrust": "thruster_round,thruster_slim"}, {"Thrust": "thruster_round,thruster_square", "Lift_Front,Lift_Back": "lift_jet"}, {"Arm": "arm_wing,arm_beam", "Tip": "fan_cowled,thruster_round", "Lift_Front,Lift_Back": "lift_jet"}],
		"dress": {"Gear_Front,Gear_Back": "gear_leg,gear_foot", "Tailfin_Low": "tailfin_plate,tailfin_tall", "Marking": "marking_pulse", "Glow": "running_light", "Hatch": "hatch", "Lamp": "lamp_square,lamp_twin", "Tail": "lamp_tail"}},
	"sky_limo": {
		"ways": [{"Arm_Front,Arm_Back": "arm_beam,arm_wing", "Tip_Front,Tip_Back": "fan_tucked"}],
		"dress": {"Skid": "gear_skid", "Tailfin": "tailfin_plate", "Tailfin_Low": ",tailfin_plate,tailfin_swept", "Marking": "marking_hexagon", "Glow": "running_light", "Lamp": "lamp_square,lamp_twin", "Tail": "lamp_tail"}},
	"skimmer": {
		"ways": [{"Arm_Front,Arm_Back": "arm_beam,arm_strut", "Tip_Front,Tip_Back": "fan_cowled,fan_tucked"}, {"Thrust": "thruster_round,thruster_square", "Lift_Front,Lift_Back": "lift_jet"}],
		"dress": {"Gear_Front,Gear_Back": "gear_foot,gear_leg", "Tailfin_Low": "tailfin_plate,tailfin_tall,", "Marking": ",marking_hexagon", "Glow": "running_light,", "Lamp": "lamp_square,lamp_twin", "Tail": "lamp_tail"}},
	"airliner": {
		"ways": [{"Arm": "arm_wing_swept,arm_wing", "Thrust": "thruster_round,thruster_square"}],
		"dress": {"Gear_Front,Gear_Back": "gear_leg", "Tailfin": "tailfin_tall,tailfin_swept", "Tailfin_Low": "tailfin_tall,tailfin_plate", "Marking": "marking_hexagon,marking_bands,", "Lamp": "lamp_square", "Tail": "lamp_tail"}},
	"freighter": {
		"ways": [{"Arm": "arm_wing,arm_wing_swept", "Thrust": "thruster_round,thruster_square"}],
		"dress": {"Gear_Front,Gear_Back": "gear_leg", "Tailfin": "tailfin_tall,tailfin_swept", "Tailfin_Low": "tailfin_plate,tailfin_tall", "Marking": "marking_bands,marking_hexagon,", "Hatch": "hatch", "Lamp": "lamp_square,lamp_round", "Tail": "lamp_tail"}},
	"cargo_ship": {
		"ways": [{"Arm_Front,Arm_Mid,Arm_Back": "arm_beam", "Tip_Front,Tip_Mid,Tip_Back": "fan_cowled", "Main": "rocket_engine"}, {"Arm_Front,Arm_Back": "arm_beam", "Tip_Front,Tip_Back": "fan_cowled", "Lift_Front,Lift_Back": "lift_jet", "Main": "rocket_engine"}, {"Arm_Front,Arm_Mid,Arm_Back": "arm_beam", "Tip_Front,Tip_Mid,Tip_Back": "thruster_slim,thruster_square", "Lift_Front,Lift_Back": "lift_jet"}],
		"dress": {"Gear_Front,Gear_Back": "gear_foot", "Cargo_1": "cargo_stack,", "Cargo_2": "cargo_stack", "Cargo_3": "cargo_stack,", "Tailfin_Low": ",tailfin_tall", "Marking": "marking_bands,marking_hexagon,", "Glow": "running_light", "Lamp": "lamp_row", "Tail": "lamp_tail", "Antenna": "antenna", "Roof_Front": "lamps_roof"}},
	"blimp": {
		"ways": [{"Arm_Front,Arm_Back": "arm_beam,arm_strut", "Tip_Front,Tip_Back": "fan_cowled,thruster_slim"}],
		"dress": {"Tailfin": "tailfin_tall,tailfin_plate,tailfin_swept", "Tailfin_Low": "tailfin_tall,tailfin_plate", "Marking": ",marking_bands", "Glow": "running_light", "Lamp": "lamp_twin,lamp_row", "Tail": "lamp_tail", "Search": "searchlight,"}},
	"skycrane": {
		"ways": [{"Rotor": "rotor_main,rotor_twin", "Rotor_Tail": "rotor_tail", "Thrust": "thruster_round,thruster_square"}, {"Arm_Front,Arm_Back": "arm_beam,arm_strut", "Tip_Front,Tip_Back": "fan_cowled,fan_open,thruster_slim"}],
		"dress": {"Gear_Front,Gear_Back": "gear_leg", "Belly": "crane_sling", "Cargo": "container,", "Tailfin_Low": "tailfin_plate,", "Lamp": "lamp_twin,lamp_row", "Tail": "lamp_tail", "Search": "searchlight"}},
}

## What a role adds, in the same way: beacons, searchlights, weapons for show.
const DIC_ROLE_DRESS: Dictionary[int, Dictionary] = {
	FlyerRoles.Role.TAXI: {"Roof": ""},
	FlyerRoles.Role.POLICE: {"Roof": "beacons_air", "Search": "searchlight", "Chin": "gun_chin", "Hardpoint": "gun_pod,missile_rack"},
	FlyerRoles.Role.SECURITY: {"Search": "searchlight", "Chin": "gun_chin", "Hardpoint": "missile_rack,gun_pod"},
	FlyerRoles.Role.AMBULANCE: {"Roof": "beacons_white"},
}

## Paint, second colour, and what glows, by role.
const DIC_COLOURS: Dictionary[int, Array] = {
	FlyerRoles.Role.TAXI: [[Color(0.05, 0.06, 0.08), Color(0.3, 0.32, 0.36), Color(0.2, 0.55, 1.0)], [Color(0.88, 0.88, 0.86), Color(0.05, 0.05, 0.06), Color(0.2, 0.85, 1.0)], [Color(0.95, 0.66, 0.05), Color(0.05, 0.05, 0.06), Color(1.0, 0.75, 0.3)]],
	FlyerRoles.Role.COURIER: [[Color(0.86, 0.85, 0.8), Color(0.7, 0.07, 0.06), Color(0.2, 0.85, 1.0)], [Color(0.52, 0.55, 0.6), Color(0.95, 0.42, 0.06), Color(1.0, 0.45, 0.1)], [Color(0.93, 0.45, 0.05), Color(0.07, 0.12, 0.13), Color(0.5, 0.8, 1.0)], [Color(0.08, 0.3, 0.33), Color(0.9, 0.85, 0.7), Color(0.3, 1.0, 0.7)]],
	FlyerRoles.Role.PERSONAL: [[Color(0.2, 0.36, 0.46), Color(0.92, 0.38, 0.12), Color(0.2, 0.85, 1.0)], [Color(0.46, 0.45, 0.41), Color(0.7, 0.13, 0.1), Color(1.0, 0.45, 0.1)], [Color(0.07, 0.07, 0.1), Color(0.92, 0.62, 0.08), Color(1.0, 0.6, 0.1)], [Color(0.78, 0.76, 0.68), Color(0.82, 0.18, 0.12), Color(0.2, 0.85, 1.0)], [Color(0.36, 0.12, 0.42), Color(0.1, 0.75, 0.72), Color(1.0, 0.2, 0.8)], [Color(0.08, 0.33, 0.28), Color(0.85, 0.8, 0.62), Color(0.4, 1.0, 0.6)]],
	FlyerRoles.Role.LARGE: [[Color(0.86, 0.4, 0.05), Color(0.12, 0.12, 0.13), Color(1.0, 0.6, 0.2)], [Color(0.74, 0.72, 0.64), Color(0.8, 0.2, 0.08), Color(0.2, 0.85, 1.0)], [Color(0.72, 0.73, 0.66), Color(0.9, 0.56, 0.06), Color(0.3, 1.0, 0.5)], [Color(0.86, 0.76, 0.52), Color(0.92, 0.48, 0.05), Color(1.0, 0.6, 0.2)], [Color(0.22, 0.27, 0.31), Color(0.85, 0.45, 0.1), Color(0.2, 0.85, 1.0)], [Color(0.24, 0.3, 0.2), Color(0.8, 0.76, 0.6), Color(1.0, 0.7, 0.3)]],
	FlyerRoles.Role.POLICE: [[Color(0.06, 0.12, 0.24), Color(0.8, 0.82, 0.84), Color(0.3, 0.6, 1.0)], [Color(0.04, 0.045, 0.055), Color(0.12, 0.3, 0.75), Color(0.3, 0.6, 1.0)]],
	FlyerRoles.Role.SECURITY: [[Color(0.7, 0.58, 0.38), Color(0.08, 0.09, 0.1), Color(1.0, 0.3, 0.15)], [Color(0.8, 0.75, 0.62), Color(0.6, 0.1, 0.08), Color(1.0, 0.3, 0.15)], [Color(0.14, 0.22, 0.13), Color(0.88, 0.36, 0.1), Color(1.0, 0.6, 0.2)], [Color(0.14, 0.14, 0.17), Color(0.5, 0.15, 0.6), Color(0.8, 0.3, 1.0)]],
	FlyerRoles.Role.AMBULANCE: [[Color(0.92, 0.93, 0.92), Color(0.75, 0.08, 0.07), Color(1.0, 0.7, 0.35)], [Color(0.92, 0.93, 0.92), Color(0.04, 0.5, 0.5), Color(0.3, 1.0, 0.9)]],
	FlyerRoles.Role.LIMO: [[Color(0.015, 0.015, 0.02), Color(0.4, 0.42, 0.45), Color(0.2, 0.85, 1.0)], [Color(0.015, 0.015, 0.02), Color(0.4, 0.42, 0.45), Color(1.0, 0.75, 0.25)], [Color(0.015, 0.015, 0.02), Color(0.4, 0.42, 0.45), Color(1.0, 0.15, 0.5)], [Color(0.015, 0.015, 0.02), Color(0.4, 0.42, 0.45), Color(0.35, 1.0, 0.45)]],
	FlyerRoles.Role.SKIMMER: [[Color(0.75, 0.77, 0.78), Color(0.1, 0.5, 0.6), Color(0.2, 0.85, 1.0)], [Color(0.12, 0.2, 0.36), Color(0.9, 0.55, 0.1), Color(1.0, 0.7, 0.3)], [Color(0.5, 0.1, 0.12), Color(0.85, 0.82, 0.74), Color(1.0, 0.7, 0.3)]],
	FlyerRoles.Role.PLANE: [[Color(0.88, 0.89, 0.9), Color(0.08, 0.28, 0.6), Color(0.2, 0.85, 1.0)], [Color(0.85, 0.84, 0.78), Color(0.72, 0.14, 0.1), Color(1.0, 0.7, 0.3)], [Color(0.16, 0.19, 0.24), Color(0.1, 0.7, 0.6), Color(0.3, 1.0, 0.8)]],
	FlyerRoles.Role.CARGO_SHIP: [[Color(0.3, 0.33, 0.35), Color(0.85, 0.42, 0.06), Color(1.0, 0.6, 0.2)], [Color(0.4, 0.13, 0.09), Color(0.8, 0.76, 0.64), Color(1.0, 0.6, 0.2)], [Color(0.1, 0.2, 0.3), Color(0.9, 0.7, 0.1), Color(0.2, 0.85, 1.0)]],
	FlyerRoles.Role.BLIMP: [[Color(0.62, 0.63, 0.62), Color(0.75, 0.32, 0.08), Color(1.0, 0.7, 0.3)], [Color(0.76, 0.7, 0.56), Color(0.45, 0.1, 0.1), Color(1.0, 0.7, 0.3)], [Color(0.14, 0.2, 0.28), Color(0.2, 0.62, 0.66), Color(0.2, 0.85, 1.0)]],
	FlyerRoles.Role.SKYCRANE: [[Color(0.92, 0.6, 0.05), Color(0.1, 0.1, 0.11), Color(1.0, 0.6, 0.2)], [Color(0.75, 0.2, 0.08), Color(0.85, 0.84, 0.78), Color(1.0, 0.6, 0.2)], [Color(0.3, 0.36, 0.34), Color(0.95, 0.75, 0.1), Color(0.2, 0.85, 1.0)]],
	FlyerRoles.Role.CARGO_PLANE: [[Color(0.55, 0.57, 0.56), Color(0.9, 0.5, 0.06), Color(1.0, 0.6, 0.2)], [Color(0.2, 0.26, 0.3), Color(0.85, 0.8, 0.66), Color(0.2, 0.85, 1.0)], [Color(0.74, 0.68, 0.5), Color(0.5, 0.12, 0.1), Color(1.0, 0.7, 0.3)]],
}
## Kilograms and room in units, by role: first guesses.
const DIC_NUMBERS: Dictionary[int, Array] = {
	FlyerRoles.Role.TAXI: [1800.0, 30], FlyerRoles.Role.COURIER: [600.0, 6], FlyerRoles.Role.PERSONAL: [2200.0, 15], FlyerRoles.Role.LARGE: [16000.0, 300], FlyerRoles.Role.POLICE: [9000.0, 60], FlyerRoles.Role.SECURITY: [9000.0, 60],
	FlyerRoles.Role.AMBULANCE: [8000.0, 60], FlyerRoles.Role.LIMO: [3500.0, 30], FlyerRoles.Role.SKIMMER: [6000.0, 120], FlyerRoles.Role.PLANE: [60000.0, 600], FlyerRoles.Role.CARGO_SHIP: [300000.0, 1000], FlyerRoles.Role.BLIMP: [30000.0, 1000], FlyerRoles.Role.SKYCRANE: [12000.0, 400], FlyerRoles.Role.CARGO_PLANE: [70000.0, 900],
}


## The craft with this number for a role.
static func make(intRole: FlyerRoles.Role, intNumber: int) -> VehicleRecipe:
	var objDice: RandomNumberGenerator = RandomNumberGenerator.new()
	objDice.seed = hash([intRole, intNumber])
	var arrHulls: Array[String] = FlyerRoles.hulls(intRole)
	var strHull: String = arrHulls[objDice.randi() % arrHulls.size()]
	for intTry: int in range(INT_TRIES):
		var resOut: VehicleRecipe = put_together(intRole, strHull, objDice)
		if FlyerCheck.problems(resOut).is_empty():
			resOut.strName = "%s %d" % [FlyerRoles.name_of(intRole).to_lower(), intNumber]
			return resOut
	var resPlain: VehicleRecipe = put_together(intRole, strHull, null)
	resPlain.strName = "%s %d" % [FlyerRoles.name_of(intRole).to_lower(), intNumber]
	return resPlain


## One craft on this hull, not looked at yet. Without dice it takes the first of everything, or intWay of the hull's ways.
static func put_together(intRole: FlyerRoles.Role, strHull: String, objDice: RandomNumberGenerator, intWay: int = 0) -> VehicleRecipe:
	var resOut: VehicleRecipe = VehicleRecipe.new()
	resOut.strBody = strHull
	resOut.strWheel = ""
	resOut.intDrive = VehicleRecipe.Drive.FLYING
	resOut.intRole = intRole
	resOut.intEra = VehicleRecipe.Era.FUTURISTIC
	resOut.fltWeight = DIC_NUMBERS[intRole][0]
	resOut.intCarries = DIC_NUMBERS[intRole][1]
	var arrColours: Array = _pick(DIC_COLOURS[intRole], objDice)
	resOut.bolOwnPaint = true
	resOut.colPaint = arrColours[0]
	resOut.bolOwnSecond = true
	resOut.colSecond = arrColours[1]
	var arrWays: Array = DIC_FITS[strHull]["ways"]
	var dicChoices: Dictionary = (arrWays[intWay] if objDice == null else _pick(arrWays, objDice)).duplicate()
	dicChoices.merge(DIC_FITS[strHull]["dress"])
	dicChoices.merge(DIC_ROLE_DRESS.get(intRole, {}), true)
	for strMounts: String in dicChoices:
		var strPart: String = _pick(Array((dicChoices[strMounts] as String).split(",")), objDice)
		if strPart == "":
			continue
		for strMount: String in strMounts.split(","):
			var resFitting: KitFitting = KitFitting.new()
			resFitting.strPart = strPart
			resFitting.strMount = strMount
			if strPart in ["running_light", "marking_hexagon", "marking_pulse"]:
				resFitting.bolOwnColour = true
				resFitting.colOwn = arrColours[2]
			resOut.arrFittings.append(resFitting)
	return resOut


static func _pick(arrFrom: Array, objDice: RandomNumberGenerator) -> Variant:
	return arrFrom[0 if objDice == null else objDice.randi() % arrFrom.size()]
