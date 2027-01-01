class_name HitFeels
extends Resource
## The choices for "Crashes" on the options card, in order (hit_feels.tres). To add one: duplicate a
## HitFeel file, give it a name, and add it to the list here.

const STR_PATH: String = "res://neon_shared/hits/hit_feels.tres"

@export var arrFeels: Array[HitFeel] = []

## How forgiving crashes are: which of these, 0 the most forgiving. The options card changes it, GameSettings saves it.
static var intCrashes: int = 0
static var resShared: HitFeels


static func shared() -> HitFeels:
	if resShared == null:
		resShared = load(STR_PATH) as HitFeels
	return resShared


func pick(intWhich: int) -> HitFeel:
	return arrFeels[clampi(intWhich, 0, arrFeels.size() - 1)]


func names() -> Array[String]:
	var arrOut: Array[String] = []
	for resFeel: HitFeel in arrFeels:
		arrOut.append(resFeel.strName)
	return arrOut
