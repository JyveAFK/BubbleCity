class_name AirSettings
extends Resource
## The traffic in the air: which kinds of craft fly over the city, how many and how. The values in use are in
## bubble_city/air/air_settings.tres: open it in the inspector.

const STR_PATH: String = "res://bubble_city/air/air_settings.tres"

@export var arrKinds: Array[AirKind] = []
## There are craft up to this far round you, metres, or as far as the city is built if that is less.
@export var fltReach: float = 1500.0
## New ones stand on roofs at least this far away, metres.
@export var fltNew: float = 260.0
## Late at night there is still this much of it (TrafficSettings.pckVolume thins it out with the cars).
@export_range(0.0, 1.0) var fltLeast: float = 0.6
## Turns a second of a fan's or main rotor's blades in the air.
@export var fltBladeTurns: float = 2.3


static func load_shared() -> AirSettings:
	var resOut: AirSettings = load(STR_PATH) as AirSettings
	return resOut if resOut != null else AirSettings.new()
