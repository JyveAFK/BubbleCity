extends SceneTree
## Tries out the flying craft the game makes up (FlyerMaker): that the plainest on every hull and way to fly is safe, how often a random one is, that the
## same number gives the same craft, that the ready-made ones are safe, and that every part and hull has a mesh, a place in the Models dock, a cost and a mount. Run it after changing a hull or
## a flying part, without a window:
##   godot --headless --path . -s neon_vehicles/tools/check_flyers.gd

const INT_MANY: int = 60


func _init() -> void:
	var intBad: int = 0
	var strSlots: String = FileAccess.get_file_as_string("res://neon_vehicles/models/vehicle_slots.tscn")
	for strPart: String in VehicleKit.part_names():
		if not strSlots.contains("\"kit/%s\"" % strPart) or not KitCosts.shared().has_cost(strPart) or KitLibrary.group_of(strPart) == KitLibrary.STR_OTHERS:
			print("INCOMPLETE %s: slot %s, cost %s, group %s" % [strPart, strSlots.contains("\"kit/%s\"" % strPart), KitCosts.shared().has_cost(strPart), KitLibrary.group_of(strPart)])
			intBad += 1
	for intRole: int in range(FlyerRoles.ARR_ROLES.size()):
		for strHull: String in FlyerRoles.hulls(intRole):
			for intWay: int in range((FlyerMaker.DIC_FITS[strHull]["ways"] as Array).size()):
				var resPlain: VehicleRecipe = FlyerMaker.put_together(intRole, strHull, null, intWay)
				var pckWrong: PackedStringArray = FlyerCheck.problems(resPlain)
				if not pckWrong.is_empty():
					print("UNSAFE %s, %s, way %d: %s" % [FlyerRoles.name_of(intRole), strHull, intWay, " / ".join(pckWrong)])
					intBad += 1
			var objDice: RandomNumberGenerator = RandomNumberGenerator.new()
			objDice.seed = 7
			var intSafe: int = 0
			var dicWhy: Dictionary[String, int] = {}
			for intI: int in range(INT_MANY):
				var pckWhy: PackedStringArray = FlyerCheck.problems(FlyerMaker.put_together(intRole, strHull, objDice))
				intSafe += 1 if pckWhy.is_empty() else 0
				for strWhy: String in pckWhy:
					dicWhy[strWhy] = dicWhy.get(strWhy, 0) + 1
			print("%s, %s: %d of %d first tries safe %s" % [FlyerRoles.name_of(intRole), strHull, intSafe, INT_MANY, str(dicWhy) if not dicWhy.is_empty() else ""])
		var dicKinds: Dictionary[String, bool] = {}
		var intTime: int = Time.get_ticks_msec()
		for intNumber: int in range(INT_MANY):
			var resMade: VehicleRecipe = FlyerMaker.make(intRole, intNumber)
			if not FlyerCheck.problems(resMade).is_empty():
				print("UNSAFE made: ", resMade.strName, FlyerCheck.problems(resMade))
				intBad += 1
			dicKinds[_words(resMade)] = true
			if _words(resMade) != _words(FlyerMaker.make(intRole, intNumber)):
				print("NOT THE SAME twice: ", resMade.strName)
				intBad += 1
		print("  %d different ones of %d, %.0f ms each" % [dicKinds.size(), INT_MANY, float(Time.get_ticks_msec() - intTime) / float(INT_MANY * 3)])
	for strFile: String in KitLibrary.files(KitLibrary.STR_KIT):
		var resReady: VehicleRecipe = load(strFile) as VehicleRecipe
		if resReady.intDrive == VehicleRecipe.Drive.FLYING and not FlyerCheck.problems(resReady).is_empty():
			print("UNSAFE ready-made: ", resReady.strName, FlyerCheck.problems(resReady))
			intBad += 1
	print("ALL GOOD" if intBad == 0 else "%d THINGS WRONG" % intBad)
	quit(0 if intBad == 0 else 1)


func _words(resOf: VehicleRecipe) -> String:
	var pckOut: PackedStringArray = [resOf.strBody, resOf.colPaint.to_html()]
	for resFitting: KitFitting in resOf.arrFittings:
		pckOut.append(resFitting.strMount + resFitting.strPart)
	return ",".join(pckOut)
