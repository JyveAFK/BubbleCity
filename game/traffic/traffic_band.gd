class_name TrafficBand
extends Resource
## Some of the night's special drivers, and when they are out: street racers, cops, drunks,
## criminals. They mix with the ordinary traffic. Edited in game/traffic/traffic_settings.tres,
## "Bands": add one there and it works, no code needed.

@export var strName: String = ""
@export_group("When")
## On the game's clock, 0 to 24 (23 to 1 runs over midnight). Each night the whole band moves a
## little (TrafficSettings.fltDriftMinutes).
@export_range(0.0, 24.0, 0.25) var fltFrom: float = 23.0
@export_range(0.0, 24.0, 0.25) var fltTo: float = 1.0
## How many of them are near you at once, in the middle of the band.
@export_range(0, 30) var intCount: int = 3
@export_group("How they drive")
## How fast, as a multiple of what the ordinary traffic does on the same road.
@export_range(0.2, 4.0, 0.05) var fltSpeed: float = 1.0
## 1: keeps to its lane like anyone. Lower: weaves about it more, and brakes later.
@export_range(0.0, 1.0, 0.05) var fltControl: float = 0.9
## 0: smooth. Higher: jerks of the wheel, and sudden braking and speeding up.
@export_range(0.0, 1.0, 0.05) var fltTwitch: float = 0.0
## How likely they are to drive through a red light when nothing is in the way.
@export_range(0.0, 1.0, 0.05) var fltRunsLights: float = 0.0
## They overtake whatever holds them up, on the wrong side of the road if it is clear.
@export var bolOvertakes: bool = false
## The name of the band they chase with their lights flashing; they only turn up behind one of those.
## They never chase you. Empty: nobody.
@export var strChases: String = ""
## What they drive (TrafficModels.Kind).
@export var arrKinds: Array[TrafficModels.Kind] = [TrafficModels.Kind.SPORTS]
