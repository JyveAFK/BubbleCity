class_name FactionSettings
extends Resource
## The factions' numbers: what a delivery does to your standing, what the standings are called, and
## what they do to a garage's prices. The values in use are in game/courier/faction_settings.tres: open
## it in the inspector to change them.

const STR_PATH: String = "res://game/courier/faction_settings.tres"

@export_group("Standing")
## A standing goes from minus this to plus this; everyone starts at 0.
@export var intMost: int = 50
## What a delivery to a faction adds to your standing with it, and takes from that with its rival.
@export var intDelivery: int = 2
@export var intRivalLoses: int = 1
## A fast one adds this instead: handed over with at least this share of its time left.
@export var intFastDelivery: int = 3
@export_range(0.0, 1.0, 0.05) var fltFast: float = 0.5
## From this up they like you, and from this trust you, which opens their upgrades (CourierKit.arrOpened); the same below 0 for disliked and hated.
@export var intLiked: int = 10
@export var intTrusted: int = 30

@export_group("Garages")
## What a garage charges, as a multiple of the ordinary price, at the worst and the best standing
## (1 at 0, in between in between).
@export_range(1.0, 5.0, 0.05) var fltPriceWorst: float = 1.6
@export_range(0.1, 1.0, 0.05) var fltPriceBest: float = 0.6
## The same for how long it takes.
@export_range(1.0, 5.0, 0.05) var fltTimeWorst: float = 1.75
@export_range(0.1, 1.0, 0.05) var fltTimeBest: float = 0.5

@export_group("Wall gates")
## At a gate in the giant walls (WallGates): with those who like you the door opens as you come. With the others you stop and wait this
## long, seconds; where they dislike you it is the longer one and costs so many credits; and where they hate you it stays shut.
@export_range(0.0, 60.0, 0.5) var fltGateWait: float = 4.0
@export_range(0.0, 60.0, 0.5) var fltGateLong: float = 10.0
@export_range(0, 500) var intGateToll: int = 15


static func load_shared() -> FactionSettings:
	var resOut: FactionSettings = load(STR_PATH) as FactionSettings
	return resOut if resOut != null else FactionSettings.new()


## A standing in a word.
func word(intStanding: int) -> String:
	if absi(intStanding) < intLiked:
		return "Neutral"
	if intStanding > 0:
		return "Trusted" if intStanding >= intTrusted else "Liked"
	return "Hated" if intStanding <= -intTrusted else "Disliked"


func price_times(intStanding: int) -> float:
	return _between(intStanding, fltPriceWorst, fltPriceBest)


func time_times(intStanding: int) -> float:
	return _between(intStanding, fltTimeWorst, fltTimeBest)


func _between(intStanding: int, fltWorst: float, fltBest: float) -> float:
	var fltShare: float = clampf(float(intStanding) / float(maxi(intMost, 1)), -1.0, 1.0)
	return lerpf(1.0, fltBest if fltShare > 0.0 else fltWorst, absf(fltShare))
