class_name NewsKind
extends Resource
## One kind of news event: when it can happen, what the news says about it, and everything it changes. Each
## effect is a field of its own, so a kind can mix them: whoever is affected (the traffic, the orders,
## the garages...) asks CityNews for its number. It is one half of a Mission, and only ever used as one.
##
## In the words, {place} is the district, {road} the closed road, {faction} and {rival} whose event it is.

@export_group("When")
## What it is called in the code and the log.
@export var strId: String = ""
@export var bolOn: bool = true
## How often it is picked, next to the others.
@export_range(0.0, 10.0, 0.1) var fltWeight: float = 1.0
## It starts between these hours on the game's clock.
@export_range(0.0, 24.0, 0.25) var fltHourFrom: float = 21.5
@export_range(0.0, 24.0, 0.25) var fltHourTo: float = 4.0
## The news has it this long before it starts, minutes on the game's clock (10 is about a minute of play). 0: no
## warning.
@export_range(0.0, 60.0, 1.0) var fltNoticeMinutes: float = 10.0
## How long it lasts, at least and at most, minutes on the game's clock; or a whole shift, from its start.
@export var vc2LastsMinutes: Vector2 = Vector2(60.0, 80.0)
@export var bolWholeShift: bool = false
## It is regional: only out in the desert, and on shifts from the desert pizza parlor. The others, news and jobs, are the city's.
@export var bolDesert: bool = false

@export_group("Words")
@export var strShort: String = ""
@export var strTitle: String = ""
## The banner's one line, and the longer version on the phone.
@export var strBanner: String = ""
@export_multiline var strWhat: String = ""

@export_group("Where")
## Districts out from the middle one: 0 is just that one. Below 0 it is the whole city.
@export_range(-1, 3) var intReach: int = 1
## How far its middle is from your pizza place, metres, at least and at most.
@export var vc2Far: Vector2 = Vector2(400.0, 900.0)

@export_group("Traffic")
## This many times the usual traffic there, and this many more buses.
@export_range(0.0, 4.0, 0.05) var fltTraffic: float = 1.0
@export_range(0, 20) var intBuses: int = 0
## The main roads there stand solid.
@export var bolJam: bool = false
## A bridge nearby is closed, or a piece of main road where there is none to close.
@export var bolCloses: bool = false
## Police checkpoints on the main roads round it (NewsSettings, "Checkpoints").
@export var bolChecks: bool = false
## Every street into it is shut, but for a gap a bike fits through. Only in a corporate district.
@export var bolLockdown: bool = false
## What the signs on those barriers say, and whether fires burn beside them.
@export var strSign: String = "LOCKDOWN"
@export var bolFires: bool = false
## A street race on a set route, and how many racers of it are near you at once.
@export var bolRace: bool = false
@export_range(0, 20) var intRacers: int = 0
## No trains on the subway.
@export var bolStrike: bool = false

@export_group("The district itself")
## Its windows, neon and traffic lights go out (NewsBlackout). Only with a reach of 0.
@export var bolBlackout: bool = false
## Its streets are under water (NewsFlood, NewsSettings "Flash flood"): by the water if there is any near. It pours
## with rain as well. Only with a reach of 0.
@export var bolFlood: bool = false
## How hard the wind blows high up, metres a second, all over the city (NewsWind).
@export_range(0.0, 20.0, 0.5) var fltWind: float = 0.0

@export_group("Out in the desert")
## How thick a dust storm is, 0 to 1: how little you can see (NewsDust).
@export_range(0.0, 1.0, 0.05) var fltStorm: float = 0.0
## Now and then something big goes by under the sand, and does nothing else (SandMound).
@export var bolSandThings: bool = false

@export_group("Orders")
## Orders from there pay this many times as much, and tip this many times as much.
@export_range(0.0, 5.0, 0.05) var fltPay: float = 1.0
@export_range(0.0, 5.0, 0.05) var fltTip: float = 1.0
## This many more orders wait at the pizza place, and this share of the new ones comes from there.
@export_range(0, 6) var intOrders: int = 0
@export_range(0.0, 1.0, 0.05) var fltShare: float = 0.0
## One order is the food critic's (NewsSettings, "Food critic").
@export var bolCritic: bool = false

@export_group("Factions")
## A delivery there raises your standing this many times as much.
@export_range(0.0, 5.0, 0.5) var fltStanding: float = 1.0
## Two rivals are at odds: a delivery to either costs you this many times as much with the other. 0: no dispute.
@export_range(0.0, 10.0, 0.5) var fltDispute: float = 0.0
## It is the festival of whoever most of the people there are.
@export var bolFestival: bool = false

@export_group("Fuel")
## Fuel costs this many times as much, and this share of the pumps is dry.
@export_range(0.0, 10.0, 0.1) var fltFuel: float = 1.0
@export_range(0.0, 1.0, 0.05) var fltDry: float = 0.0


## Whether anything in the city is different while it is on.
func changes_city() -> bool:
	return fltTraffic != 1.0 or intBuses > 0 or bolJam or bolCloses or bolChecks or bolLockdown or bolRace or bolStrike or bolBlackout or bolFlood \
		or fltWind > 0.0 or fltPay != 1.0 or fltTip != 1.0 or intOrders > 0 or fltShare > 0.0 or bolCritic or fltStanding != 1.0 or fltDispute > 0.0 \
		or bolFestival or fltStorm > 0.0 or bolSandThings or fltFuel != 1.0 or fltDry > 0.0


func is_city_wide() -> bool:
	return intReach < 0 and not bolCloses
