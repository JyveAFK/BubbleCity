class_name TrinketLooks
extends RefCounted
## Shows the trinkets you wear (CourierTrinkets) on the placeholder person and on the vehicles' riders, as far as they can
## be seen: on the face, the head, the chest, a flag on the back, and the suit instead of the jacket. A car or van, where
## you aren't seen, flies the flag from its roof. Your own models keep their looks.

const STR_NODE: String = "Trinkets"
const COL_BONE: Color = Color(0.93, 0.9, 0.8)
const COL_INK: Color = Color(0.03, 0.03, 0.04)
const COL_GOLD: Color = Color(0.95, 0.72, 0.2)
const COL_SILVER: Color = Color(0.82, 0.88, 0.9)
const COL_POLICE: Color = Color(0.1, 0.2, 0.65)
const COL_RIVAL: Color = Color(0.1, 0.45, 0.2)
const COL_EYE: Color = Color(0.55, 1.0, 0.75)
## The suits' cloth and pattern, by CityFactions.Faction. Each has a pattern of its own as well as its colours.
const ARR_CLOTH: Array[Color] = [Color(0.09, 0.13, 0.27), Color(0.33, 0.18, 0.08), Color(0.06, 0.27, 0.2), Color(0.24, 0.27, 0.08),
	Color(0.13, 0.06, 0.18), Color(0.05, 0.2, 0.24)]
const ARR_THREAD: Array[Color] = [Color(0.75, 0.82, 1.0), Color(0.95, 0.62, 0.25), Color(0.75, 0.9, 0.55), Color(0.95, 0.5, 0.1),
	Color(0.8, 0.7, 0.95), Color(0.95, 0.35, 0.75)]
const STR_PATTERNS: Array[String] = ["pinstripes", "slanted bars", "long curves", "zigzags", "checks", "rings"]
const INT_TILE: int = 32

## By faction: made once.
static var dicCloth: Dictionary[int, StandardMaterial3D] = {}


## Takes off what was shown, and shows what is worn now.
static func dress(nodModel: Node3D, objTrinkets: CourierTrinkets) -> void:
	for nodOld: Node in nodModel.find_children(STR_NODE + "*", "Node3D", true, false):
		nodOld.get_parent().remove_child(nodOld)
		nodOld.queue_free()
	var intSuit: int = -1
	var arrLooks: Array[int] = []
	for strId: String in objTrinkets.worn():
		var resTrinket: Trinket = objTrinkets.resSettings.by_id(strId)
		arrLooks.append(resTrinket.intLook)
		if resTrinket.intLook == Trinket.Look.SUIT:
			intSuit = CourierTrinkets.faction_of(strId)
	var nodWho: Node3D = nodModel if nodModel.name.begins_with("Person") else nodModel.find_child("Rider", true, false) as Node3D
	var nodHead: MeshInstance3D = nodWho.find_child("Head", false, false) as MeshInstance3D if nodWho != null else null
	if nodHead != null:
		_dress_person(nodWho, nodHead, arrLooks, intSuit)
	elif arrLooks.has(Trinket.Look.FLAG):
		var nodSign: Node3D = nodModel.find_child("Sign", true, false) as Node3D
		if nodSign != null:
			var nodOn: Node3D = Node3D.new()
			nodOn.name = STR_NODE
			nodOn.position = nodSign.position + Vector3(0.55, -0.1, 0.0)
			nodSign.get_parent().add_child(nodOn)
			_flag(nodOn, 0.7)


static func _dress_person(nodWho: Node3D, nodHead: MeshInstance3D, arrLooks: Array[int], intSuit: int) -> void:
	var nodOn: Node3D = Node3D.new()
	nodOn.name = STR_NODE
	nodOn.position = nodHead.position
	nodWho.add_child(nodOn)
	# The chest, from the head: a rider leans forward.
	var bolStands: bool = nodWho.name.begins_with("Person")
	var nodChest: Node3D = Node3D.new()
	nodChest.position = Vector3(0.0, -0.33, -0.14) if bolStands else Vector3(0.0, -0.36, -0.05)
	nodChest.rotation.x = 0.0 if bolStands else -0.33
	nodOn.add_child(nodChest)
	for intLook: int in arrLooks:
		match intLook:
			Trinket.Look.MASK:
				PlayerModels._box(nodOn, "Mask", Vector3(0.0, -0.01, -0.135), Vector3(0.24, 0.27, 0.03), COL_BONE, 0.25)
				for fltSide: float in [-1.0, 1.0]:
					PlayerModels._box(nodOn, "MaskEye", Vector3(fltSide * 0.055, 0.03, -0.155), Vector3(0.07, 0.07, 0.015), COL_INK)
					PlayerModels._box(nodOn, "MaskFlower", Vector3(fltSide * 0.09, 0.12, -0.15), Vector3(0.05, 0.05, 0.03), COL_GOLD, 0.8)
				for intI: int in range(4):
					PlayerModels._box(nodOn, "MaskTooth", Vector3(-0.045 + float(intI) * 0.03, -0.085, -0.155), Vector3(0.012, 0.05, 0.012), COL_INK)
			Trinket.Look.GOGGLES:
				PlayerModels._box(nodOn, "GogglesBand", Vector3(0.0, 0.035, 0.0), Vector3(0.24, 0.045, 0.26), COL_INK)
				for fltSide: float in [-1.0, 1.0]:
					PlayerModels._box(nodOn, "GogglesRim", Vector3(fltSide * 0.062, 0.035, -0.145), Vector3(0.105, 0.1, 0.05), COL_GOLD.darkened(0.35))
					PlayerModels._box(nodOn, "GogglesLens", Vector3(fltSide * 0.062, 0.035, -0.172), Vector3(0.07, 0.065, 0.01), Color(0.7, 1.0, 0.2), 1.5)
			Trinket.Look.CAP:
				PlayerModels._box(nodOn, "RivalCap", Vector3(0.0, 0.155, -0.04), Vector3(0.27, 0.11, 0.37), COL_RIVAL, 0.15)
				PlayerModels._box(nodOn, "RivalCapBand", Vector3(0.0, 0.125, -0.04), Vector3(0.28, 0.035, 0.38), COL_BONE, 0.2)
			Trinket.Look.EYE:
				var nodEye: MeshInstance3D = MeshInstance3D.new()
				var mshEye: SphereMesh = SphereMesh.new()
				mshEye.radius = 0.055
				mshEye.height = 0.11
				mshEye.radial_segments = 16
				mshEye.rings = 8
				mshEye.material = PlayerModels._material(COL_EYE, 2.5)
				nodEye.mesh = mshEye
				nodEye.position = Vector3(0.0, 0.0, -0.05)
				nodChest.add_child(nodEye)
				PlayerModels._box(nodChest, "EyeSlit", Vector3(0.0, 0.0, -0.1), Vector3(0.014, 0.07, 0.02), COL_INK)
			Trinket.Look.BADGE:
				PlayerModels._box(nodChest, "Badge", Vector3(-0.12, 0.05, -0.02), Vector3(0.1, 0.1, 0.03), COL_GOLD, 0.5)
				PlayerModels._box(nodChest, "BadgeFoam", Vector3(-0.12, 0.095, -0.03), Vector3(0.12, 0.035, 0.035), COL_BONE, 0.5)
			Trinket.Look.LEAF:
				var nodLeaf: MeshInstance3D = PlayerModels._box(nodChest, "Leaf", Vector3(0.12, 0.05, -0.02), Vector3(0.085, 0.085, 0.02), COL_SILVER, 0.8)
				nodLeaf.rotation.z = PI * 0.25
				var nodStem: MeshInstance3D = PlayerModels._box(nodChest, "LeafStem", Vector3(0.12, -0.03, -0.02), Vector3(0.012, 0.08, 0.015), COL_SILVER, 0.8)
				nodStem.rotation.z = 0.2
			Trinket.Look.LANYARD:
				for fltSide: float in [-1.0, 1.0]:
					var nodCord: MeshInstance3D = PlayerModels._box(nodChest, "Cord", Vector3(fltSide * 0.045, 0.02, -0.01), Vector3(0.018, 0.26, 0.012), COL_POLICE.lightened(0.4), 0.4)
					nodCord.rotation.z = -fltSide * 0.35
				PlayerModels._box(nodChest, "Card", Vector3(0.0, -0.16, -0.02), Vector3(0.1, 0.13, 0.015), COL_BONE, 0.6)
				PlayerModels._box(nodChest, "CardFace", Vector3(-0.02, -0.145, -0.03), Vector3(0.035, 0.045, 0.01), COL_POLICE)
			Trinket.Look.FLAG:
				var nodPole: Node3D = Node3D.new()
				nodPole.position = Vector3(0.2, -0.35, 0.2)
				nodOn.add_child(nodPole)
				_flag(nodPole, 1.05)
	_put_on_suit(nodWho, intSuit)


## A small flag on a pole fltTall high, with its words on both sides.
static func _flag(nodOn: Node3D, fltTall: float) -> void:
	PlayerModels._box(nodOn, "Pole", Vector3(0.0, fltTall * 0.5, 0.0), Vector3(0.02, fltTall, 0.02), PlayerModels.COL_METAL)
	PlayerModels._box(nodOn, "Flag", Vector3(0.0, fltTall - 0.13, 0.22), Vector3(0.012, 0.24, 0.42), COL_POLICE, 0.6)
	for fltSide: float in [-1.0, 1.0]:
		var nodText: Label3D = Label3D.new()
		nodText.text = "I SUPPORT\nPOLICE"
		nodText.font_size = 48
		nodText.pixel_size = 0.0014
		nodText.outline_size = 0
		nodText.double_sided = false
		nodText.position = Vector3(fltSide * 0.012, fltTall - 0.13, 0.22)
		nodText.rotation.y = fltSide * PI * 0.5
		nodOn.add_child(nodText)


# ---------------------------------------------------------------- the suit

## The jacket and trousers in the cloth of a faction's suit, or in their own colours again for -1.
static func _put_on_suit(nodWho: Node3D, intFaction: int) -> void:
	for nodEach: Node in nodWho.find_children("*", "MeshInstance3D", true, false):
		var nodPart: MeshInstance3D = nodEach as MeshInstance3D
		var bolCloth: bool = nodPart.name.begins_with("Bar") or nodPart.name.begins_with("@") or nodPart.name == "Body" or nodPart.name == "Mesh"
		if bolCloth and nodPart.mesh is BoxMesh and not nodWho.get_node(STR_NODE).is_ancestor_of(nodPart):
			nodPart.material_override = cloth(intFaction) if intFaction >= 0 else null


static func cloth(intFaction: int) -> StandardMaterial3D:
	if dicCloth.has(intFaction):
		return dicCloth[intFaction]
	var imgCloth: Image = Image.create_empty(INT_TILE, INT_TILE, false, Image.FORMAT_RGB8)
	for intY: int in range(INT_TILE):
		for intX: int in range(INT_TILE):
			imgCloth.set_pixel(intX, intY, ARR_THREAD[intFaction] if _is_thread(intFaction, float(intX) / float(INT_TILE), float(intY) / float(INT_TILE)) else ARR_CLOTH[intFaction])
	imgCloth.generate_mipmaps()
	var matCloth: StandardMaterial3D = PlayerModels._material(Color.WHITE, 0.0)
	matCloth.albedo_texture = ImageTexture.create_from_image(imgCloth)
	matCloth.uv1_scale = Vector3(9.0, 6.0, 1.0) # A box's six faces share one picture, three by two.
	dicCloth[intFaction] = matCloth
	return matCloth


## The recipe of one of PlayerVehicles in a faction's paint and stripes, or as it comes (-1).
static func painted(intMode: int, intFaction: int) -> VehicleRecipe:
	if intFaction < 0:
		return PlayerVehicles.recipe(intMode)
	return PlayerModels.painted(intMode, ARR_CLOTH[intFaction], ARR_THREAD[intFaction], CarStripes.of_faction(intFaction))


## Whether a spot of the tile is thread rather than cloth.
static func _is_thread(intFaction: int, fltX: float, fltY: float) -> bool:
	match intFaction:
		CityFactions.Faction.HUMAN:
			return fmod(fltX * 2.0, 1.0) < 0.16
		CityFactions.Faction.SHORTS:
			return fmod(fltX + fltY, 1.0) < 0.3
		CityFactions.Faction.ELVES:
			return absf(fltX - 0.5 - 0.3 * sin(fltY * TAU)) < 0.08
		CityFactions.Faction.GREENSKINS:
			return absf(fltY - 0.25 - absf(fltX - 0.5)) < 0.1
		CityFactions.Faction.UNDEAD:
			return (fltX < 0.5) != (fltY < 0.5)
	return absf(Vector2(fltX - 0.5, fltY - 0.5).length() - 0.33) < 0.08
