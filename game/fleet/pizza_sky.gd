class_name PizzaSky
extends SkyFleet
## The craft in this game's sky: all made up from the vehicle kit by FlyerMaker.


func is_empty() -> bool:
	return false


func craft(intRole: FlyerRoles.Role, intNumber: int) -> SkyCraft:
	return KitSkyCraft.new(FlyerMaker.make(intRole, intNumber))


func bare(intRole: FlyerRoles.Role, intNumber: int, bolLamps: bool = true) -> SkyCraft:
	var resRecipe: VehicleRecipe = FlyerMaker.make(intRole, intNumber)
	resRecipe.arrFittings.assign(resRecipe.arrFittings.filter(func(resFitting: KitFitting) -> bool: return not resFitting.strMount in ["Belly", "Cargo"]))
	if not bolLamps:
		resRecipe.arrFittings.assign(resRecipe.arrFittings.filter(func(resFitting: KitFitting) -> bool: return not resFitting.strPart.begins_with("lamp")))
	return KitSkyCraft.new(resRecipe)


func bag() -> Array:
	return KitFlyer.DIC_SHAPES["blimp"]["rounds"][0][1]
