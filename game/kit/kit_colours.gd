class_name KitColours
extends RefCounted
## Colours the parts of the vehicle kit (VehicleKit) as a recipe says, and puts colours into words ("dark teal, #0D4F52"), so
## they can be picked and told apart without seeing them.

## Colours to pick by name in the vehicle editor.
const DIC_NAMED: Dictionary[String, Color] = {
	"White": Color(0.86, 0.86, 0.83), "Light grey": Color(0.62, 0.64, 0.66), "Grey": Color(0.36, 0.37, 0.4), "Dark grey": Color(0.16, 0.16, 0.18),
	"Black": Color(0.03, 0.03, 0.035), "Red": Color(0.75, 0.08, 0.07), "Dark red": Color(0.32, 0.04, 0.05), "Orange": Color(0.95, 0.4, 0.03),
	"Yellow": Color(0.95, 0.8, 0.08), "Brown": Color(0.32, 0.18, 0.09), "Cream": Color(0.92, 0.87, 0.68), "Lime": Color(0.6, 0.9, 0.12),
	"Green": Color(0.12, 0.52, 0.18), "Olive": Color(0.2, 0.25, 0.19), "Teal": Color(0.05, 0.5, 0.5), "Cyan": Color(0.2, 0.85, 1.0),
	"Blue": Color(0.1, 0.28, 0.85), "Navy": Color(0.05, 0.08, 0.28), "Purple": Color(0.38, 0.14, 0.72), "Magenta": Color(0.85, 0.08, 0.6),
	"Pink": Color(0.98, 0.55, 0.75),
}
## How close a point's colour is to TrafficModels.COL_TRIM or KitParts.COL_ACCENT to count as trim or the second colour: a mesh keeps colours in 256 steps.
const FLT_SAME: float = 0.012


## A part in the recipe's paint, trim and lights. The same mesh if it has none of its own.
static func of_recipe(mshIn: ArrayMesh, resRecipe: VehicleRecipe) -> ArrayMesh:
	if not resRecipe.bolOwnPaint and not resRecipe.bolOwnTrim and not resRecipe.bolOwnLights and not resRecipe.bolOwnSecond:
		return mshIn
	return _changed(mshIn, func(intMade: int, colWas: Color) -> Color:
		var intPart: int = _plain(intMade)
		if intPart == TrafficModels.Part.PAINT or intPart == TrafficModels.Part.UNDERGLOW:
			return Color(resRecipe.colPaint, 0.0) if resRecipe.bolOwnPaint else colWas
		if intPart == TrafficModels.Part.HEADLIGHT:
			return resRecipe.colLights if resRecipe.bolOwnLights else colWas
		if intPart == TrafficModels.Part.FIXED and resRecipe.bolOwnTrim and _is_like(colWas, TrafficModels.COL_TRIM):
			return Color(resRecipe.colTrim, 1.0)
		if intPart == TrafficModels.Part.FIXED and resRecipe.bolOwnSecond and _is_like(colWas, KitParts.COL_ACCENT):
			return Color(resRecipe.colSecond, 1.0)
		return colWas)


## A part in a colour of its own: its light if it has one, else its paint, else all of it, light and dark as before.
static func of_part(mshIn: ArrayMesh, colTo: Color) -> ArrayMesh:
	var bolLit: bool = false
	var bolPainted: bool = false
	var fltBrightest: float = 0.01
	for intI: int in range(mshIn.get_surface_count()):
		if SharedSheet.is_sheet(mshIn.surface_get_material(intI)):
			bolPainted = true
		if not OwnModels.is_car_surface(mshIn, intI):
			continue
		var arrData: Array = mshIn.surface_get_arrays(intI)
		for intV: int in range((arrData[Mesh.ARRAY_COLOR] as PackedColorArray).size()):
			var intPart: int = _plain(roundi((arrData[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[intV].x))
			bolLit = bolLit or _is_light(intPart)
			bolPainted = bolPainted or intPart == TrafficModels.Part.PAINT
			if intPart == TrafficModels.Part.FIXED:
				fltBrightest = maxf(fltBrightest, (arrData[Mesh.ARRAY_COLOR] as PackedColorArray)[intV].v)
	var mshOut: ArrayMesh = _changed(mshIn, func(intMade: int, colWas: Color) -> Color:
		var intPart: int = _plain(intMade)
		if bolLit:
			return Color(colTo, 1.0) if _is_light(intPart) else colWas
		if bolPainted:
			return Color(colTo, 0.0) if intPart == TrafficModels.Part.PAINT else colWas
		return Color(colTo * (colWas.v / fltBrightest), 1.0) if intPart == TrafficModels.Part.FIXED else colWas)
	# Your own part's own materials.
	for intI: int in range(mshOut.get_surface_count()):
		var matOwn: BaseMaterial3D = mshOut.surface_get_material(intI) as BaseMaterial3D
		if matOwn != null and not bolLit and not bolPainted:
			matOwn = matOwn.duplicate() as BaseMaterial3D
			matOwn.albedo_color = Color(colTo, matOwn.albedo_color.a)
			mshOut.surface_set_material(intI, matOwn)
	return mshOut


## Blades that turn are coloured like the rest of what they are on.
static func _plain(intPart: int) -> int:
	return TrafficModels.Part.FIXED if intPart >= TrafficModels.Part.SPIN else intPart


static func _is_like(colWas: Color, colOf: Color) -> bool:
	return absf(colWas.r - colOf.r) < FLT_SAME and absf(colWas.g - colOf.g) < FLT_SAME and absf(colWas.b - colOf.b) < FLT_SAME


static func _is_light(intPart: int) -> bool:
	return intPart != TrafficModels.Part.FIXED and intPart != TrafficModels.Part.PAINT and intPart < TrafficModels.Part.STRIPE_A


## A copy with each point's colour from cbColour(TrafficModels.Part, the colour it had), in the car material's surfaces and those
## painted from the shared sheet.
static func _changed(mshIn: ArrayMesh, cbColour: Callable) -> ArrayMesh:
	var mshOut: ArrayMesh = ArrayMesh.new()
	for intI: int in range(mshIn.get_surface_count()):
		var arrData: Array = mshIn.surface_get_arrays(intI)
		if OwnModels.is_car_surface(mshIn, intI):
			var pckColours: PackedColorArray = arrData[Mesh.ARRAY_COLOR]
			var pckParts: PackedVector2Array = arrData[Mesh.ARRAY_TEX_UV]
			for intV: int in range(pckColours.size()):
				pckColours[intV] = cbColour.call(roundi(pckParts[intV].x), pckColours[intV])
			arrData[Mesh.ARRAY_COLOR] = pckColours
		elif SharedSheet.is_sheet(mshIn.surface_get_material(intI)) and arrData[Mesh.ARRAY_COLOR] != null:
			var pckSheet: PackedColorArray = arrData[Mesh.ARRAY_COLOR]
			if not pckSheet.is_empty():
				pckSheet.fill(cbColour.call(TrafficModels.Part.PAINT, pckSheet[0])) # All of it: the shader knows which spots of the sheet take paint.
			arrData[Mesh.ARRAY_COLOR] = pckSheet
		mshOut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrData)
		mshOut.surface_set_material(intI, mshIn.surface_get_material(intI))
	return mshOut


# ---------------------------------------------------------------- in words

## "Dark teal, #0D4F52".
static func words(colIn: Color) -> String:
	for strName: String in DIC_NAMED:
		if DIC_NAMED[strName].is_equal_approx(Color(colIn, 1.0)):
			return "%s, #%s" % [strName, colIn.to_html(false).to_upper()]
	var strHue: String = ""
	if colIn.s < 0.13 or colIn.v < 0.07:
		strHue = "black" if colIn.v < 0.09 else "dark grey" if colIn.v < 0.28 else "grey" if colIn.v < 0.55 else "light grey" if colIn.v < 0.8 else "white"
	else:
		var fltHue: float = colIn.h * 360.0
		var arrHues: Array[Array] = [[14.0, "red"], [40.0, "orange"], [66.0, "yellow"], [95.0, "lime"], [155.0, "green"], [185.0, "teal"],
			[205.0, "cyan"], [250.0, "blue"], [285.0, "purple"], [325.0, "magenta"], [345.0, "pink"], [361.0, "red"]]
		for arrHue: Array in arrHues:
			if fltHue < float(arrHue[0]):
				strHue = arrHue[1]
				break
		if strHue == "orange" and colIn.v < 0.6:
			strHue = "brown"
		elif strHue == "yellow" and colIn.v < 0.5:
			strHue = "olive"
		if colIn.v < 0.45 and strHue != "olive":
			strHue = "dark " + strHue
		elif colIn.s < 0.45 and colIn.v > 0.6:
			strHue = "pale " + strHue
	return "%s, #%s" % [strHue.left(1).to_upper() + strHue.substr(1), colIn.to_html(false).to_upper()]
