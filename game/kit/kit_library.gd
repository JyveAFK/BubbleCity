class_name KitLibrary
extends RefCounted
## What there is to build vehicles from and what has been built: the kit's parts and your own, sorted for the vehicle editor, and
## the saved recipes. Yours are files in game/kit/vehicles/, so they go to GitHub with the rest and into an exported game. The ones
## ticked "In the city's traffic" are added to it by TrafficModels.

## The kit's own vehicles, and those saved from the vehicle editor.
const STR_KIT: String = "res://game/kit/recipes/"
const STR_YOURS: String = "res://game/kit/vehicles/"
const STR_OTHERS: String = "Others"
## The groups in the editor's list, by how a part's name starts. Your own fit in by the same names.
const DIC_GROUPS: Dictionary[String, String] = {
	"gear": "Legs and skids", "rotor": "Fans and rotors", "fan": "Fans and rotors", "thruster": "Thrusters", "rocket": "Thrusters", "lift": "Thrusters", "arm": "Arms, wings and tails", "tailfin": "Arms, wings and tails",
	"hardpoint": "Mounting points and weapons", "gun": "Mounting points and weapons", "missile": "Mounting points and weapons", "cargo": "Cargo and markings", "container": "Cargo and markings", "crane": "Cargo and markings",
	"hatch": "Cargo and markings", "marking": "Cargo and markings", "searchlight": "Lights", "running": "Lights",
	"body_": "Bodies", "wheel": "Wheels", "engine": "Engines", "exhaust": "Engines", "stacks": "Engines", "tank": "Engines", "propeller": "Engines", "hover": "Engines",
	"lamp": "Lights", "light": "Lights", "indicator": "Lights", "glow": "Lights", "beacons": "Lights", "rack": "Racks and roof", "slats": "Racks and roof", "porthole": "Racks and roof",
	"antenna": "Racks and roof", "cases": "Racks and roof", "jerrycans": "Racks and roof", "spare": "Racks and roof", "roll": "Racks and roof", "turret": "Racks and roof",
	"wing": "Wings and scoops", "scoop": "Wings and scoops", "sail": "Wings and scoops", "fin": "Wings and scoops", "bull": "Front and back", "bumper": "Front and back", "fairing": "Front and back", "cowl": "Front and back",
	"mirror": "Front and back", "seat": "Seats and bars", "saddle": "Seats and bars", "handlebars": "Seats and bars",
}
const STR_HULLS: String = "Flying hulls"
## The ones for flying craft: first in the list when that is what is being made.
const STR_FLYING: Array[String] = [STR_HULLS, "Fans and rotors", "Thrusters", "Arms, wings and tails", "Legs and skids", "Mounting points and weapons", "Cargo and markings"]
const STR_GROUPS: Array[String] = ["Bodies", "Wheels", "Engines", "Lights", "Racks and roof", "Wings and scoops", "Front and back", "Seats and bars", STR_HULLS, "Fans and rotors", "Thrusters", "Arms, wings and tails", "Legs and skids", "Mounting points and weapons", "Cargo and markings", STR_OTHERS]
## The mounts a new part goes on, by how its name starts: the first the body has that is still empty.
const DIC_MOUNTS: Dictionary[String, String] = {
	"gear_skid": "Skid", "gear": "Gear_Back,Gear_Front", "rotor_tail": "Rotor_Tail", "rotor": "Rotor", "fan": "Tip,Tip_Front,Tip_Back,Tip_Mid", "thruster_slim": "Tip,Thrust,Tip_Front,Tip_Back,Tip_Mid", "thruster": "Thrust,Tip", "rocket": "Main", "lift": "Lift_Front,Lift_Back",
	"arm": "Arm,Arm_Front,Arm_Back,Arm_Mid", "tailfin": "Tailfin,Tailfin_Low", "hardpoint": "Hardpoint", "gun_chin": "Chin", "gun": "Hardpoint", "missile": "Hardpoint", "searchlight": "Search,Belly", "running": "Glow", "hatch": "Hatch", "marking": "Marking",
	"container": "Cargo", "cargo_stack": "Cargo_1,Cargo_2,Cargo_3", "cargo": "Belly", "crane": "Belly",
	"antenna": "Antenna,Roof", "beacons": "Roof,Roof_Front", "bull": "Bumper_Front", "cases": "Rack,Bed", "fin": "Fin,Wing", "jerrycans": "Bed,Rack", "lamps_roof": "Roof_Front,Nose",
	"roll": "Cage", "spare": "Bed,Rack", "stacks": "Exhaust", "tank_big": "Tank", "tank": "Side", "turret": "Roof", "engine_turbine": "Side,Engine",
	"bumper": "Bumper_Front,Bumper_Back", "engine": "Engine", "exhaust": "Exhaust,Side", "propeller": "Propeller", "hover": "Pad_Front,Pad_Back",
	"indicator": "Indicator_Front,Indicator_Back", "lamp_tail": "Tail", "lamp": "Lamp", "light": "Roof_Front,Hood,Nose", "glow": "Glow,Side", "mirror": "Mirror",
	"porthole": "Porthole", "rack": "Rack", "slats": "Back_Window", "scoop_hood": "Hood,Roof", "scoop": "Side", "wing": "Wing", "sail": "Sail",
	"fairing": "Nose", "cowl": "Hood,Nose", "seat": "Seat", "saddle": "Seat", "handlebars": "Bars",
}


# ---------------------------------------------------------------- parts

## The names of your own parts: the files in the kit folders of your models, and the ids given in the Models dock.
static func own_parts() -> PackedStringArray:
	var pckOut: PackedStringArray = PackedStringArray()
	for strId: String in ModelOverride.get_mapped_ids():
		if strId.begins_with(VehicleKit.STR_ID):
			pckOut.append(strId.trim_prefix(VehicleKit.STR_ID))
	for strFolder: String in ["scenes", "meshes"]:
		var strIn: String = ModelOverride.get_folder().path_join(strFolder).path_join(VehicleKit.STR_ID)
		if not DirAccess.dir_exists_absolute(strIn):
			continue
		for strFile: String in DirAccess.get_files_at(strIn):
			var strName: String = strFile.trim_suffix(".import").trim_suffix(".remap").get_basename()
			if not pckOut.has(strName) and ModelOverride.has_override(VehicleKit.STR_ID + strName):
				pckOut.append(strName)
	return pckOut


## Every part there is, the kit's first.
static func all_parts() -> PackedStringArray:
	var pckOut: PackedStringArray = VehicleKit.part_names()
	for strPart: String in own_parts():
		if not pckOut.has(strPart):
			pckOut.append(strPart)
	return pckOut


static func group_of(strPart: String) -> String:
	if KitFlyer.has(strPart.trim_prefix(VehicleKit.STR_BODY)):
		return STR_HULLS
	for strStart: String in DIC_GROUPS:
		if strPart.begins_with(strStart):
			return DIC_GROUPS[strStart]
	return STR_OTHERS


static func is_body(strPart: String) -> bool:
	return strPart.begins_with(VehicleKit.STR_BODY)


## "scoop_hood" as "Scoop hood", and "body_coupe" as "Coupe".
static func title_of(strPart: String) -> String:
	var strWords: String = strPart.trim_prefix(VehicleKit.STR_BODY).replace("_", " ")
	return strWords.left(1).to_upper() + strWords.substr(1)


## The mounts of a body as they are given in a fitting: "Mirror" for one on each side.
static func mounts_of(strBody: String) -> PackedStringArray:
	var pckOut: PackedStringArray = PackedStringArray()
	for strMount: String in VehicleKit.mounts(strBody):
		var strBase: String = strMount.trim_suffix("_R").trim_suffix("_L")
		if strBase.begins_with("Wheel_") or strBase in ["Rider", "Hands", "Feet", "Delivery", "Headlight"] or pckOut.has(strBase):
			continue
		pckOut.append(strBase)
	return pckOut


## Which mount a new part goes on, or "" if the body has none for it.
static func mount_for(resRecipe: VehicleRecipe, strPart: String) -> String:
	var pckHas: PackedStringArray = mounts_of(resRecipe.strBody)
	for strStart: String in DIC_MOUNTS:
		if not strPart.begins_with(strStart):
			continue
		var strFirst: String = ""
		for strMount: String in DIC_MOUNTS[strStart].split(","):
			if not pckHas.has(strMount):
				continue
			if strFirst == "":
				strFirst = strMount
			if not resRecipe.arrFittings.any(func(resFitting: KitFitting) -> bool: return resFitting.strMount.trim_suffix("_R").trim_suffix("_L") == strMount):
				return strMount
		return strFirst
	return ""


# ---------------------------------------------------------------- vehicles

## The files in one of the two folders.
static func files(strFolder: String) -> PackedStringArray:
	var pckOut: PackedStringArray = PackedStringArray()
	if not DirAccess.dir_exists_absolute(strFolder):
		return pckOut
	for strFile: String in ResourceLoader.list_directory(strFolder):
		if strFile.get_extension() == "tres":
			pckOut.append(strFolder + strFile)
	pckOut.sort()
	return pckOut


## All the saved vehicles there are, the kit's first.
static func vehicles() -> Array[VehicleRecipe]:
	var arrOut: Array[VehicleRecipe] = []
	for strFile: String in files(STR_KIT) + files(STR_YOURS):
		var resRecipe: VehicleRecipe = load(strFile) as VehicleRecipe
		if resRecipe != null:
			arrOut.append(resRecipe)
	return arrOut


## Yours that are in the city's traffic. Only cars: the rest have nobody to drive them there.
static func in_traffic() -> Array[VehicleRecipe]:
	var arrOut: Array[VehicleRecipe] = []
	for strFile: String in files(STR_YOURS):
		var resRecipe: VehicleRecipe = load(strFile) as VehicleRecipe
		if resRecipe != null and resRecipe.bolInTraffic and resRecipe.intDrive == VehicleRecipe.Drive.CAR:
			arrOut.append(resRecipe)
	return arrOut


## The file one of yours by this name is saved in, or "" if the name has no letters or numbers to make one from.
static func path_for(strName: String) -> String:
	var strFile: String = ""
	for strOne: String in strName.strip_edges().to_lower():
		strFile += strOne if (strOne >= "a" and strOne <= "z") or (strOne >= "0" and strOne <= "9") else "_"
	strFile = strFile.lstrip("_").rstrip("_")
	return "" if strFile == "" else STR_YOURS + strFile + ".tres"


## One of the game's own vehicles has this name, which is also its id for your models ("traffic/van").
static func is_games(strName: String) -> bool:
	var strWanted: String = strName.strip_edges().to_lower().replace("_", " ")
	if TrafficModels.STR_NAMES.has(strWanted):
		return true
	for strFile: String in files(STR_KIT):
		if strFile.get_file().get_basename().replace("_", " ") == strWanted:
			return true
	return false


static func save(resRecipe: VehicleRecipe, strPath: String) -> Error:
	DirAccess.make_dir_recursive_absolute(strPath.get_base_dir())
	var resOut: VehicleRecipe = resRecipe.copy()
	var enmError: Error = ResourceSaver.save(resOut, strPath)
	if enmError == OK:
		resOut.take_over_path(strPath)
	return enmError
