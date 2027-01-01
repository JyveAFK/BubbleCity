class_name BandCars
extends Resource
## What the drivers of one of the night's bands drive (TrafficBand). In game/fleet/fleet_settings.tres.

## The band's name in bubble_city/traffic/traffic_settings.tres.
@export var strBand: String = ""
## A kind that is in here twice is twice as common.
@export var arrKinds: Array[TrafficModels.Kind] = [TrafficModels.Kind.SPORTS]
