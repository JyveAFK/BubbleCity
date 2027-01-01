class_name SharedSheet
extends SheetPaint
## One material for all the buildings and for your own models, painted from your texture sheet: one picture with stone, metal,
## glass and glowing areas on it. What is where is in sheet_layout.tres.
##
## The game has a plain sheet of its own (STR_DEFAULT, drawn by bubble_city/tools/make_default_sheet.gd). A sheet of yours is never in the repo: put it in
## user_models/shared_sheet/, which git ignores (neon_shared/docs/OWN_MODELS.md, "One sheet for everything"), and pick it in Options, "Building textures".
##
## Buildings repeat an area many times over, which one picture can't do cleanly (its neighbours show at the edges from afar), so each
## area is cut out into a layer of its own. Models use the whole picture by their UVs, as usual. Both are in the one shader,
## building_sheet.gdshader, which knows a model by the data that only the city's own buildings carry.

const STR_FOLDER: String = "res://user_models/shared_sheet"
## The sheet that comes with the game, all its maps in the one folder.
const STR_DEFAULT: String = "res://bubble_city/world/materials/default_sheet"
## The two sets of metallic and roughness maps, by CityOptions.Sheet.
const DIC_SETS: Dictionary[int, String] = {CityOptions.Sheet.MINE: "mine", CityOptions.Sheet.CLEAN: "clean"}
const SHD_SHEET: Shader = preload("res://bubble_city/world/building_sheet.gdshader")
## A file is told by one of these in its name.
const DIC_WORDS: Dictionary[String, Array] = {"normal": ["normal"], "rough": ["rough"], "metal": ["metal"], "glow": ["emissi", "glow"],
	"colour": ["colour", "color", "albedo", "diffuse", "basecol"]}
const COL_FLAT: Color = Color(0.5, 0.5, 1.0)

## The set of maps shown now (CityOptions.Sheet).
static var intShown: int = CityOptions.Sheet.OFF
## The option as it was last followed.
static var intAsked: int = -1
static var resLayout: SheetLayout = null


## The files there are, by what they are, in a folder.
static func _files(strFolder: String) -> Dictionary[String, String]:
	var dicOut: Dictionary[String, String] = {}
	if not DirAccess.dir_exists_absolute(strFolder):
		return dicOut
	for strFile: String in ResourceLoader.list_directory(strFolder):
		for strWhat: String in DIC_WORDS:
			var bolIs: bool = DIC_WORDS[strWhat].any(func(strWord: String) -> bool: return strFile.to_lower().contains(strWord))
			if bolIs and not dicOut.has(strWhat) and ResourceLoader.exists(strFolder.path_join(strFile), "Texture2D"):
				dicOut[strWhat] = strFolder.path_join(strFile)
				break
	return dicOut


## What there is to pick from (CityOptions.Sheet): the game's own sheet, yours with each set of maps that is installed, and off.
static func choices() -> Array[int]:
	var arrOut: Array[int] = [CityOptions.Sheet.DEFAULT]
	if _files(STR_FOLDER).has("colour"):
		for intSet: int in DIC_SETS:
			if not _files(STR_FOLDER.path_join(DIC_SETS[intSet])).is_empty():
				arrOut.append(intSet)
		if arrOut.size() == 1:
			arrOut.append(CityOptions.Sheet.CLEAN) # Only the colours: shown without maps.
	arrOut.append(CityOptions.Sheet.OFF)
	return arrOut


## The one to show: the one picked, or if that isn't installed, yours with the other maps, or else the game's own.
static func picked() -> int:
	var arrThere: Array[int] = choices()
	if arrThere.has(CityOptions.intSheet):
		return CityOptions.intSheet
	return arrThere[1] if arrThere.size() > 2 else CityOptions.Sheet.DEFAULT


## Before a world's first building is made, on the main thread. True if the buildings are to use the sheet.
static func start() -> bool:
	bolOn = false
	if CityOptions.intSheet == CityOptions.Sheet.OFF:
		return false
	resLayout = SheetLayout.load_shared()
	pckLookAreas = resLayout.looks()
	fltCarSize = resLayout.fltCarSize
	fltGiantSize = resLayout.fltGiantSize
	fltCarShine = resLayout.fltCarShine
	cbModels = func() -> void: _show(intShown)
	if matSheet == null:
		matSheet = ShaderMaterial.new()
		matSheet.shader = SHD_SHEET
	var intSet: int = picked()
	bolOn = _show(intSet) or (intSet != CityOptions.Sheet.DEFAULT and _show(CityOptions.Sheet.DEFAULT))
	return bolOn


## Follows the option between the sheets while a world runs. Off, or on again, waits for the next one.
static func follow() -> void:
	if bolOn and CityOptions.intSheet != CityOptions.Sheet.OFF and CityOptions.intSheet != intAsked:
		intAsked = CityOptions.intSheet
		if picked() != intShown:
			_show(picked())


# ---------------------------------------------------------------- paint


## Where on the sheet the paint goes, and the colour that is there now.
static func _set_paint(imgColour: Image) -> void:
	var pckAreas: PackedVector4Array = PackedVector4Array()
	var pckColours: PackedVector3Array = PackedVector3Array()
	for strName: String in resLayout.dicPaint:
		if pckAreas.size() >= SheetLayout.INT_PAINT:
			break
		var rctArea: Rect2 = resLayout.dicPaint[strName]
		var colMost: Color = _most(_cut(imgColour, rctArea, 64)).srgb_to_linear()
		pckAreas.append(Vector4(rctArea.position.x, rctArea.position.y, rctArea.end.x, rctArea.end.y) / float(resLayout.intPictureSize))
		pckColours.append(Vector3(colMost.r, colMost.g, colMost.b))
	matSheet.set_shader_parameter("paint_count", pckAreas.size())
	pckAreas.resize(SheetLayout.INT_PAINT)
	pckColours.resize(SheetLayout.INT_PAINT)
	matSheet.set_shader_parameter("paint_areas", pckAreas)
	matSheet.set_shader_parameter("paint_colours", pckColours)
	matSheet.set_shader_parameter("paint_amount", resLayout.fltPaint)
	matSheet.set_shader_parameter("paints", CarLook.paints())


## The colour there is most of in a picture: the middle of all that are close to it.
static func _most(imgFrom: Image) -> Color:
	var dicSums: Dictionary[Vector3i, Color] = {}
	var dicCounts: Dictionary[Vector3i, int] = {}
	var vc3iMost: Vector3i = Vector3i.ZERO
	for intY: int in range(imgFrom.get_height()):
		for intX: int in range(imgFrom.get_width()):
			var colAt: Color = imgFrom.get_pixel(intX, intY)
			var vc3iKey: Vector3i = Vector3i(Vector3(colAt.r, colAt.g, colAt.b) * 7.99)
			dicSums[vc3iKey] = dicSums.get(vc3iKey, Color(0.0, 0.0, 0.0, 0.0)) + colAt
			dicCounts[vc3iKey] = dicCounts.get(vc3iKey, 0) + 1
			if dicCounts[vc3iKey] > dicCounts.get(vc3iMost, 0):
				vc3iMost = vc3iKey
	return dicSums[vc3iMost] / float(dicCounts[vc3iMost])


# ---------------------------------------------------------------- the pictures

static func _show(intSet: int) -> bool:
	var intBegan: int = Time.get_ticks_msec()
	var bolLight: bool = ViewOptions.is_light()
	var intArea: int = resLayout.intAreaSizeLight if bolLight else resLayout.intAreaSize
	var intWhole: int = resLayout.intModelSizeLight if bolLight else resLayout.intModelSize
	var bolDefault: bool = intSet == CityOptions.Sheet.DEFAULT
	var dicSheet: Dictionary[String, String] = _files(STR_DEFAULT if bolDefault else STR_FOLDER)
	var dicMaps: Dictionary[String, String] = dicSheet if bolDefault else _files(STR_FOLDER.path_join(DIC_SETS[intSet]))
	if not dicMaps.has("normal") and dicSheet.has("normal"):
		dicMaps["normal"] = dicSheet["normal"]
	var imgColour: Image = _picture(dicSheet, "colour", Color.WHITE)
	if imgColour == null:
		return false
	if bolDefault:
		intWhole = mini(intWhole, imgColour.get_width())
	var imgNormal: Image = _picture(dicMaps, "normal", COL_FLAT)
	var imgRough: Image = _picture(dicMaps, "rough", Color(0.7, 0.7, 0.7))
	var imgMetal: Image = _picture(dicMaps, "metal", Color.BLACK)
	# With your sheet, the glass is always from your own maps, if they are there.
	var dicMine: Dictionary[String, String] = dicMaps if bolDefault else _files(STR_FOLDER.path_join(DIC_SETS[CityOptions.Sheet.MINE]))
	var imgMyRough: Image = _picture(dicMine, "rough", Color.BLACK) if intSet != CityOptions.Sheet.MINE and dicMine.has("rough") else imgRough
	var imgMyMetal: Image = _picture(dicMine, "metal", Color.BLACK) if intSet != CityOptions.Sheet.MINE and dicMine.has("metal") else imgMetal
	var vc2Glass: Vector2 = resLayout.rctGlass.get_center()
	var colGlass: Color = _at(imgColour, vc2Glass)
	var vc2Finish: Vector2 = Vector2(_at(imgMyMetal, vc2Glass).r, _at(imgMyRough, vc2Glass).r)
	var arrColour: Array[Image] = []
	var arrFinish: Array[Image] = []
	var pckMetres: PackedVector2Array = PackedVector2Array()
	for resArea: SheetArea in resLayout.arrAreas:
		arrColour.append(_ready_for(_cut(imgColour, resArea.rctArea, intArea), true))
		arrFinish.append(_ready_for(_joined(_cut(imgNormal, resArea.rctArea, intArea), _cut(imgRough, resArea.rctArea, intArea),
			_cut(imgMetal, resArea.rctArea, intArea)), false))
		pckMetres.append(Vector2.ONE / resArea.vc2Metres.max(Vector2(0.05, 0.05)))
	var texColour: Texture2DArray = Texture2DArray.new()
	var texFinish: Texture2DArray = Texture2DArray.new()
	if arrColour.is_empty() or texColour.create_from_images(arrColour) != OK or texFinish.create_from_images(arrFinish) != OK:
		push_warning("[SharedSheet] The areas of your sheet could not be cut out (sheet_layout.tres), so the buildings look as before.")
		return false
	pckMetres.resize(16)
	matSheet.set_shader_parameter("area_colour", texColour)
	matSheet.set_shader_parameter("area_finish", texFinish)
	matSheet.set_shader_parameter("area_repeats", pckMetres)
	matSheet.set_shader_parameter("glass_color", colGlass)
	matSheet.set_shader_parameter("glass_finish", vc2Finish)
	matSheet.set_shader_parameter("tint_amount", resLayout.fltTint)
	matSheet.set_shader_parameter("normal_strength", resLayout.fltNormal)
	_set_places()
	pckLooks.clear()
	for intLayer: int in resLayout.looks():
		var colMost: Color = _most(_cut(imgColour, resLayout.arrAreas[intLayer].rctArea, 64)).srgb_to_linear() if intLayer >= 0 else Color.WHITE
		pckLooks.append(Vector3(colMost.r, colMost.g, colMost.b))
	SheetVehicles.follow()
	var imgGlow: Image = _picture(dicSheet, "glow", Color.BLACK)
	_set_lights(imgGlow if dicSheet.has("glow") else null)
	if bolModels:
		_set_paint(imgColour)
		var rctGlass: Rect2 = resLayout.rctGlass
		var imgFinish: Image = _joined(_sized(imgNormal, intWhole), _sized(imgRough, intWhole), _sized(imgMetal, intWhole))
		var fltScale: float = float(intWhole) / float(resLayout.intPictureSize)
		if intSet != CityOptions.Sheet.MINE:
			# The whole slot, a little more than the area in its middle.
			imgFinish.fill_rect(Rect2i(Rect2(rctGlass.position * fltScale, rctGlass.size * fltScale).grow(maxf(5.0 * fltScale, 1.0))), Color(0.5, 0.5, vc2Finish.y, vc2Finish.x))
		matSheet.set_shader_parameter("sheet_colour", ImageTexture.create_from_image(_ready_for(_sized(imgColour, intWhole), true)))
		matSheet.set_shader_parameter("sheet_finish", ImageTexture.create_from_image(_ready_for(imgFinish, false)))
		@warning_ignore("integer_division")
		matSheet.set_shader_parameter("sheet_glow", ImageTexture.create_from_image(_ready_for(_sized(imgGlow, intWhole / 2), true)))
	intShown = intSet
	print("[SharedSheet] %s, ready in %d ms" % ["The game's own sheet" if bolDefault else "Your sheet with the maps in " + DIC_SETS[intSet], Time.get_ticks_msec() - intBegan])
	return true


## Which area each part of a building has, by the layers' numbers.
static func _set_places() -> void:
	var pckWalls: PackedInt32Array = PackedInt32Array()
	for strName: String in resLayout.arrWalls:
		if resLayout.area(strName) >= 0 and pckWalls.size() < SheetLayout.INT_WALLS:
			pckWalls.append(resLayout.area(strName))
	matSheet.set_shader_parameter("wall_count", pckWalls.size())
	pckWalls.resize(SheetLayout.INT_WALLS)
	matSheet.set_shader_parameter("wall_areas", pckWalls)
	var pckPeople: PackedInt32Array = PackedInt32Array()
	pckPeople.resize(CityPeople.INT_MAX)
	pckPeople.fill(-1)
	for intPeople: int in resLayout.dicPeopleWalls:
		pckPeople[intPeople] = resLayout.area(resLayout.dicPeopleWalls[intPeople])
	matSheet.set_shader_parameter("people_areas", pckPeople)
	# By CityMeshBuilder.Part; the walls' are above.
	var pckParts: PackedInt32Array = PackedInt32Array([-1, -1, resLayout.area(resLayout.strMetal), resLayout.area(resLayout.strTrim), -1,
		resLayout.area(resLayout.strRoof), resLayout.area(resLayout.strStruts), -1])
	matSheet.set_shader_parameter("part_areas", pckParts)


## The lit windows' colours, from the glowing blocks, or the shader's own for null.
static func _set_lights(imgGlow: Image) -> void:
	var dicPlaces: Dictionary[String, Vector2] = {"warm_color": resLayout.vc2Warm, "cool_color": resLayout.vc2Cool, "office_color": resLayout.vc2Office,
		"neon_a": resLayout.vc2NeonA, "neon_b": resLayout.vc2NeonB, "stained_color": resLayout.vc2Stained}
	for strName: String in dicPlaces:
		if imgGlow == null:
			matSheet.set_shader_parameter(strName, null)
		elif dicPlaces[strName] != Vector2.ZERO:
			matSheet.set_shader_parameter(strName, _at(imgGlow, dicPlaces[strName]))


## A file as a picture that can be worked on, or one plain colour if there is none. Null if it can't be read.
static func _picture(dicFrom: Dictionary[String, String], strWhat: String, colPlain: Color) -> Image:
	if dicFrom.has(strWhat):
		var texFile: Texture2D = load(dicFrom[strWhat]) as Texture2D
		var imgFile: Image = texFile.get_image() if texFile != null else null
		if imgFile != null and (not imgFile.is_compressed() or imgFile.decompress() == OK):
			imgFile.clear_mipmaps()
			while imgFile.get_width() >= resLayout.intPictureSize * 2:
				imgFile.shrink_x2() # An 8K or 16K file says no more than the size used, and takes four times as long.
				imgFile.clear_mipmaps()
			imgFile.convert(Image.FORMAT_RGBA8)
			return imgFile
		push_warning("[SharedSheet] Can't read %s. In its Import tab, set Compress > Mode to Lossless." % dicFrom[strWhat])
		if strWhat == "colour":
			return null
	var imgPlain: Image = Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	imgPlain.fill(colPlain)
	return imgPlain


## The colour at a place, measured on a picture intPictureSize across.
static func _at(imgFrom: Image, vc2Place: Vector2) -> Color:
	var vc2iAt: Vector2i = Vector2i(vc2Place * float(imgFrom.get_width()) / float(resLayout.intPictureSize))
	return imgFrom.get_pixelv(vc2iAt.clamp(Vector2i.ZERO, imgFrom.get_size() - Vector2i.ONE))


## An area as a square picture.
static func _cut(imgFrom: Image, rctArea: Rect2, intSize: int) -> Image:
	var fltScale: float = float(imgFrom.get_width()) / float(resLayout.intPictureSize)
	var rctCut: Rect2i = Rect2i(Vector2i((rctArea.position * fltScale).round()), Vector2i((rctArea.size * fltScale).round()).max(Vector2i.ONE))
	return _sized(imgFrom.get_region(rctCut.intersection(Rect2i(Vector2i.ZERO, imgFrom.get_size()))), intSize)


static func _sized(imgFrom: Image, intSize: int) -> Image:
	var imgOut: Image = imgFrom.duplicate() as Image
	if imgOut.get_size() != Vector2i(intSize, intSize):
		# Going down a lot needs the smaller copies, or fine lines break up.
		if imgOut.get_width() > intSize * 2 and imgOut.get_height() > intSize * 2:
			imgOut.generate_mipmaps()
			imgOut.resize(intSize, intSize, Image.INTERPOLATE_TRILINEAR)
			imgOut.clear_mipmaps()
		else:
			imgOut.resize(intSize, intSize, Image.INTERPOLATE_BILINEAR)
	return imgOut


## The normal map's x and y, the roughness and the metal in one picture, to use fewer: a browser allows only so many.
static func _joined(imgNormal: Image, imgRough: Image, imgMetal: Image) -> Image:
	var pckOut: PackedByteArray = imgNormal.get_data()
	var pckRough: PackedByteArray = imgRough.get_data()
	var pckMetal: PackedByteArray = imgMetal.get_data()
	for intI: int in range(0, pckOut.size(), 4):
		pckOut[intI + 2] = pckRough[intI]
		pckOut[intI + 3] = pckMetal[intI]
	return Image.create_from_data(imgNormal.get_width(), imgNormal.get_height(), false, Image.FORMAT_RGBA8, pckOut)


static func _ready_for(imgOut: Image, bolColour: bool) -> Image:
	if bolColour:
		imgOut.convert(Image.FORMAT_RGB8)
	imgOut.generate_mipmaps()
	return imgOut
