class_name BlimpSettings
extends Resource
## How many blimps and flying cranes there are, and how they fly (Blimps). Edit bubble_city/air/blimps/blimp_settings.tres.

@export_group("Cargo blimps")
## How many there are round you over the city. In simple graphics half as many.
@export var intCargo: int = 6
## Metres a second: the slowest thing in the air.
@export var fltCargoSpeed: float = 9.0
## Up and down, metres a second.
@export var fltCargoClimb: float = 2.6
## Metres kept over the roofs on its way.
@export var fltCargoOver: float = 38.0
## Share of its journeys that end at a docking spire or an airport's mast, if one is free round here.
@export_range(0.0, 1.0) var fltDocks: float = 0.6
## Seconds it stays docked, between these two.
@export var vc2Docked: Vector2 = Vector2(120.0, 360.0)

@export_group("Massive blimps")
## How many times as long, wide and high as a cargo blimp (60 m).
@export var fltMassive: float = 10.0
## Share of the highways between two interchanges that have one drifting along them, and the share of those by a port.
@export_range(0.0, 1.0) var fltChance: float = 0.04
@export_range(0.0, 1.0) var fltChancePort: float = 0.12
@export var fltMassiveSpeed: float = 5.5
## It flies this many times as high as the skyscrapers near it.
@export var fltTimesHigh: float = 1.5
## Seconds it stays over a port.
@export var fltPause: float = 480.0

@export_group("Cranes")
## How many lift containers at the yards and quays round you. Every fourth is a blimp. In simple graphics half as many.
@export var intCranes: int = 4
@export var fltCraneSpeed: float = 11.0
## The rope, metres a second.
@export var fltWinch: float = 3.2
## Metres between what stands about and what hangs under a crane.
@export var fltCraneOver: float = 10.0


static func load_shared() -> BlimpSettings:
	var resOut: BlimpSettings = load("res://bubble_city/air/blimps/blimp_settings.tres") as BlimpSettings
	return resOut if resOut != null else BlimpSettings.new()
