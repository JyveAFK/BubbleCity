class_name KitCosts
extends Resource
## What each part of the vehicle kit costs, credits: the kit's and your own, all in game/kit/kit_costs.tres. A part has one
## cost wherever it is used, so changing it changes the total of every vehicle with it (VehicleKit.cost). Change them in the
## vehicle editor (Costs, or the part itself), or here in the Inspector. Nothing in the game reads them yet: what the start of a
## shift asks for a vehicle is in game/loadout/loadout_settings.tres.

const STR_PATH: String = "res://game/kit/kit_costs.tres"

## By the part's name: "wheel_road", or "body_coupe" for a body. One each: four wheels cost four times this.
@export var dicCosts: Dictionary[String, int] = {}

static var resShared: KitCosts = null


static func shared() -> KitCosts:
	if resShared == null:
		resShared = load(STR_PATH) as KitCosts if ResourceLoader.exists(STR_PATH) else null
		if resShared == null:
			resShared = KitCosts.new()
	return resShared


## 0 if nobody has given it one (has_cost).
func cost_of(strPart: String) -> int:
	return dicCosts.get(strPart, 0)


func has_cost(strPart: String) -> bool:
	return dicCosts.has(strPart)


func set_cost(strPart: String, intCost: int) -> void:
	dicCosts[strPart] = maxi(intCost, 0)


func save() -> Error:
	return ResourceSaver.save(self, STR_PATH)
