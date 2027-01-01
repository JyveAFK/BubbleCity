class_name GameLinks
extends RefCounted
## Where this game is joined to the city and the vehicles, which know nothing of it or of each other: it gives the city the vehicles for its roads
## and its sky, and says what happens when you wreck something. Called first thing, by GameSettings.setup().

static var bolJoined: bool = false


static func join() -> void:
	if bolJoined:
		return
	bolJoined = true
	TrafficFleet.objNow = PizzaTraffic.new()
	SkyFleet.objNow = PizzaSky.new()
	WreckRules.resNow = WreckSettings.load_shared()
	VehicleEditor.cbIsSold = func(resRecipe: VehicleRecipe) -> bool: return LoadoutSettings.load_shared().sells_by_parts(resRecipe)
