class_name MissionSettings
extends Resource
## How often jobs come and how long you have to answer. The values in use are in game/missions/mission_settings.tres: open it in the
## inspector to change them. The missions themselves: MissionLibrary.

const STR_PATH: String = "res://game/missions/mission_settings.tres"

@export_group("Jobs that come with the news")
## With a job you could have, a shift with no news for it gets some this often.
@export_range(0.0, 1.0, 0.05) var fltNewsChance: float = 0.6
## That news starts between these minutes of play into the shift.
@export var vc2NewsMinutes: Vector2 = Vector2(2.0, 6.0)

@export_group("Jobs by phone")
## Minutes of play from the start of a shift, and from the last one, until somebody phones, at least and at most.
@export var vc2FirstMinutes: Vector2 = Vector2(2.5, 5.0)
@export var vc2NextMinutes: Vector2 = Vector2(5.0, 8.0)
## Once a faction trusts you, this share of the shifts begins with one of them asking for the whole of it (Mission.Comes.SHIFT).
@export_range(0.0, 1.0, 0.05) var fltWholeShift: float = 0.5
## They ask in the first so many minutes of the shift, and there has to be this much time over, as times what the way takes.
@export var fltWholeWithin: float = 1.5
@export var fltWholeSpare: float = 1.1
## It is taken back if you don't answer in this many minutes.
@export var fltAnswerMinutes: float = 2.5


static func load_shared() -> MissionSettings:
	var resOut: MissionSettings = load(STR_PATH) as MissionSettings
	return resOut if resOut != null else MissionSettings.new()
