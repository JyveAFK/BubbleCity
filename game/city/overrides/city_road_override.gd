@tool
class_name CityRoadOverride
extends Resource
## An avenue placed by value, for a region preset (CityRegionPreset.arrRoadOverrides): straight from
## each point to the next, with a roundabout where two legs meet. It crosses any water in its way on
## bridges, however wide, which is how the Miami preset's islands are joined up (2026-12-28).
##
## Put the points on land, and leave at least 60 m of land along the line where a bridge comes down,
## or that bridge isn't built. To join two placed roads, end one on a point of the other's line.

## Only for whoever edits the preset; the street signs have the city's own made-up names.
@export var strName: String = ""
## World metres (x, z) from the start.
@export var pckPoints: PackedVector2Array = PackedVector2Array()
