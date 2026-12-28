class_name CityNames
extends RefCounted
## Made-up street names from the seed (DESIGN.md 9): a name part and a kind of road, with a
## Barcelona, gothic and neon mix. Pure functions of an id, safe on worker threads.

const ARR_FIRST: Array[String] = ["Nòria", "Ferro", "Vidre", "Corb", "Lluna", "Sombra", "Argent", "Brasa", "Neó",
	"Cendra", "Mercat", "Torre", "Gàrgola", "Plom", "Runa", "Salnitre", "Fosc", "Rajola", "Cripta", "Fum",
	"Ember", "Hollow", "Chrome", "Raven", "Lantern", "Cinder", "Gutter", "Static", "Mire", "Vesper",
	"Talisman", "Wyrm", "Silica", "Rune", "Pylon", "Neon", "Ashen", "Copper", "Glass", "Velvet"]
const ARR_SECOND: Array[String] = ["", "", "", "", "Vella", "Nova", "Alta", "Baixa", "gate", "wick", "more", "ford",
	"field", "well", "spire", "market", "bridge", "row"]
const DIC_KINDS: Dictionary[int, Array] = {
	0: ["Ronda", "Avenue", "Boulevard", "Way", "Parkway"],
	1: ["Diagonal", "Rambla", "Grand Avenue", "Passeig", "Broadway"],
	2: ["Carrer", "Street", "Lane", "Road", "Place", "Row"],
	3: ["Passatge", "Alley", "Close", "Yard", "Steps"],
}


const ARR_DISTRICTS: Array[String] = ["%s Quarter", "%s Heights", "%s End", "%s Docks", "%s Cross", "%s Hill", "Old %s", "Little %s", "%s Yards",
	"%s Point", "Lower %s", "Upper %s", "%s Green", "%s Circle"]


## A district's name from a stable id, for the news: "Old Lantern", "Raven Heights".
static func district_name(intId: int) -> String:
	return ARR_DISTRICTS[CitySettings.hash_ints([intId, 4]) % ARR_DISTRICTS.size()] % ARR_FIRST[CitySettings.hash_ints([intId, 5]) % ARR_FIRST.size()]


## A street name for road class intClass (CityCellData.RoadClass) from a stable id.
static func road_name(intId: int, intClass: int) -> String:
	var strFirst: String = ARR_FIRST[CitySettings.hash_ints([intId, 1]) % ARR_FIRST.size()]
	var strSecond: String = ARR_SECOND[CitySettings.hash_ints([intId, 2]) % ARR_SECOND.size()]
	var arrKinds: Array = DIC_KINDS.get(intClass, DIC_KINDS[2])
	var strKind: String = arrKinds[CitySettings.hash_ints([intId, 3]) % arrKinds.size()]
	var strPart: String = strFirst
	if strSecond != "":
		strPart = strFirst + (" " + strSecond if strSecond[0] == strSecond[0].to_upper() else strSecond)
	# Catalan kinds go first ("Carrer Nòria"), English ones after ("Nòria Street").
	if strKind in ["Ronda", "Diagonal", "Rambla", "Passeig", "Carrer", "Passatge"]:
		return "%s %s" % [strKind, strPart]
	return "%s %s" % [strPart, strKind]
