class_name MissionChecks
extends RefCounted
## Reads a Mission the way the game would: what it comes to in plain words (summary), what can't work (problems), and what is only good
## to know (hints). For the mission editor, and for a check over all of them.

## What the tank did in a minute of steady driving at whatever stood nearest, in a test, credits.
const FLT_BILL_MOST: float = 8500.0
const STR_JOBS: Array[String] = ["no job", "a delivery", "knocking things about", "a damage bill"]


# ---------------------------------------------------------------- what can't work

static func problems(resMission: Mission) -> Array[String]:
	var arrOut: Array[String] = _place_problems(resMission)
	if resMission.strShort.strip_edges() == "":
		arrOut.append("It has no name.")
	if not resMission.has_job() and resMission.intComes != Mission.Comes.NEWS:
		arrOut.append("It has no job, so nobody has anything to ask. Give it one, or let it come by itself as news.")
	if resMission.is_whole():
		_whole_problems(resMission, arrOut)
		return arrOut
	if not resMission.has_job() and not resMission.changes_city():
		arrOut.append("It changes nothing in the city and has no job.")
	if resMission.intComes == Mission.Comes.WITH_NEWS:
		_news_problems(resMission, arrOut)
	if resMission.intComes == Mission.Comes.NEWS and resMission.strTitle.strip_edges() == "":
		arrOut.append("The news has no headline (Words).")
	if resMission.has_job():
		_job_problems(resMission, arrOut)
	return arrOut


## Mixes that no place in the city can have.
static func _place_problems(resMission: Mission) -> Array[String]:
	var arrOut: Array[String] = []
	var arrArea: Array[String] = []
	for arrEach: Array in [["bolJam", "jammed roads"], ["bolChecks", "checkpoints"], ["bolLockdown", "shut streets"], ["bolBlackout", "a blackout"], ["bolFlood", "a flood"], ["bolFestival", "a festival"]]:
		if bool(resMission.get(arrEach[0])):
			arrArea.append(arrEach[1])
	var strArea: String = ", ".join(arrArea)
	if resMission.bolCloses and (resMission.bolRace or not arrArea.is_empty()):
		arrOut.append("A closed bridge is only that one road, so it can't go together with %s." % (strArea if strArea != "" else "a race"))
	elif resMission.bolRace and not arrArea.is_empty():
		arrOut.append("A race has a route of its own, so it can't go together with %s." % strArea)
	if resMission.intReach < 0 and not resMission.bolCloses and (resMission.bolRace or not arrArea.is_empty()):
		arrOut.append("With the whole city as the area there is no place for %s. Pick a smaller area (When)." % (strArea if strArea != "" else "a race"))
	if resMission.intReach > 0 and (resMission.bolBlackout or resMission.bolFlood):
		arrOut.append("%s only works in one district. Set the size of the area to that (When)." % ("A flood" if resMission.bolFlood else "A blackout"))
	if resMission.bolLockdown and resMission.intArea != Mission.INT_ANY_AREA and resMission.intArea != CityDistrictStyle.Style.CORE:
		arrOut.append("Every street shut only works in the corporate core, but the kind of district is %s." % CityDistrictStyle.STR_STYLE_NAMES[resMission.intArea].to_lower())
	if resMission.bolLockdown and resMission.bolFlood:
		arrOut.append("Floods need water nearby and shut streets the corporate core: there is hardly ever a place for both.")
	if resMission.intComes == Mission.Comes.NEWS and resMission.needs_area() and (resMission.bolCloses or resMission.bolRace):
		arrOut.append("The job is in an area, but a closed bridge or a race has none. Take it to doors that far from the start instead.")
	for arrFar: Array in [["vc2Far", "How far away"], ["vc2LastsMinutes", "Lasts"], ["vc2FromFar", "That door is"], ["vc2ToFar", "They are"]]:
		var vc2Value: Vector2 = resMission.get(arrFar[0])
		if vc2Value.x > vc2Value.y:
			arrOut.append("\"%s\": the least is more than the most." % arrFar[1])
	return arrOut


static func _whole_problems(resMission: Mission, arrOut: Array[String]) -> void:
	if resMission.arrParts.is_empty():
		arrOut.append("It has no jobs. Pick them (The job): missions that come only as part of a whole shift.")
	var strLast: String = ""
	for strId: String in resMission.arrParts:
		var resPart: Mission = MissionLibrary.by_id(strId)
		if resPart != null:
			var strNow: String = resPart.strLend if resPart.intLend == CityPlayer.Mode.LENT else ""
			if strNow != "" and strLast != "" and strNow != strLast:
				arrOut.append("\"%s\" and the job before it lend two different vehicles from the vehicle editor: there is only ever one of those at a time. Put another job between them." % resPart.strShort)
			strLast = strNow
		if resPart == null or resPart.intComes != Mission.Comes.PART:
			arrOut.append("One of its jobs is \"%s\", which isn't there, or doesn't come as part of a whole shift." % strId)
		elif not problems(resPart).is_empty():
			arrOut.append("Its job \"%s\" won't work: open that one to see why." % resPart.strShort)
	if resMission.strAsk.strip_edges() == "":
		arrOut.append("Nobody says anything on the phone: write what they ask (Words).")
	if resMission.intFaction < 0 and resMission.intKeep != Mission.INT_NO_VEHICLE:
		arrOut.append("Pick whose it is (When): the vehicle comes in their colours.")
	if resMission.intKeep != Mission.INT_NO_VEHICLE and resMission.strHow.strip_edges() == "":
		arrOut.append("Say how the %s can be had (Words): the phone tells whoever hasn't got it." % CityPlayer.name_of(resMission.intKeep))


static func _news_problems(resMission: Mission, arrOut: Array[String]) -> void:
	if resMission.arrNews.is_empty():
		arrOut.append("It waits for other news, but none is ticked (When).")
	var bolAnyOn: bool = false
	for strId: String in resMission.arrNews:
		var resNews: Mission = MissionLibrary.by_id(strId)
		if resNews == null or resNews.intComes != Mission.Comes.NEWS:
			arrOut.append("It waits for the news \"%s\", which there isn't." % strId)
		elif resNews.bolOn and resNews.fltWeight > 0.0:
			bolAnyOn = true
	if not resMission.arrNews.is_empty() and not bolAnyOn:
		arrOut.append("None of the news it waits for is in the game, so it never comes.")


static func _job_problems(resMission: Mission, arrOut: Array[String]) -> void:
	var bolDeliver: bool = resMission.intJob == Mission.Job.DELIVER
	if resMission.strAsk.strip_edges() == "":
		arrOut.append("Nobody says anything on the phone: write what they ask (Words).")
	if bolDeliver and (resMission.strOne.strip_edges() == "" or (resMission.intStops * resMission.intAtEach > 1 and resMission.strMany.strip_edges() == "")):
		arrOut.append("What you carry has no name.")
	if bolDeliver and resMission.intEnough > resMission.intStops:
		arrOut.append("%d have to be there, but there are only %d." % [resMission.intEnough, resMission.intStops])
	if resMission.intLend == CityPlayer.Mode.LENT:
		var resRecipe: VehicleRecipe = resMission.lent_recipe()
		if resRecipe == null:
			arrOut.append("The vehicle it lends is gone: %s." % resMission.strLend.get_file())
		elif not PlayerVehicles.can_lend(resRecipe):
			arrOut.append("%s can't be lent: of what swims or flies only the game's own can." % resRecipe.strName)
	if resMission.intLend == CityPlayer.Mode.JETSKI and not (resMission.bolFlood or _news_all(resMission, "bolFlood")) and resMission.bolOnIt:
		arrOut.append("It only counts on the jetski, but nothing floods the streets there.")
	if resMission.lends() and resMission.bolOnIt and bolDeliver and room_of(resMission) < resMission.units_needed(resMission.intStops):
		arrOut.append("What you carry needs %d units of room, but the %s has %d." % [resMission.units_needed(resMission.intStops), resMission.lent_name(), room_of(resMission)])
	if bolDeliver and resMission.intWhere == Mission.Where.ROOFS and resMission.lends() and resMission.bolOnIt and resMission.intLend != CityPlayer.Mode.MICROLIGHT:
		arrOut.append("Only the microlight gets to the roofs, but it only counts on the %s." % resMission.lent_name())
	if resMission.intJob == Mission.Job.KNOCK and resMission.fltCaused <= 0.0 and not resMission.bolWrecks:
		arrOut.append("You have to knock things about, but the damage you cause is 0.")
	if resMission.strTrinket != "" and TrinketSettings.load_shared().by_id(resMission.strTrinket) == null:
		arrOut.append("There is no trinket \"%s\"." % resMission.strTrinket)
	if resMission.intKeep != Mission.INT_NO_VEHICLE and resMission.strHow.strip_edges() == "":
		arrOut.append("Say how the %s can be had (Words): the phone tells whoever hasn't got it." % CityPlayer.STR_NAMES[resMission.intKeep])
	if resMission.bolCorporate and resMission.intPickup == Mission.Pickup.THEIR_DOOR and resMission.vc2FromFar.y < 100.0:
		arrOut.append("A corporate door that near is hardly ever there.")


## The units the lent vehicle has room for, with an ordinary box.
static func room_of(resMission: Mission) -> int:
	return resMission.lent_room(LoadoutSettings.load_shared().arrBoxes[0])


## Whether all the news it waits for does this to the city.
static func _news_all(resMission: Mission, strEffect: String) -> bool:
	return resMission.intComes == Mission.Comes.WITH_NEWS and not resMission.arrNews.is_empty() and resMission.arrNews.all(func(strId: String) -> bool:
		var resNews: Mission = MissionLibrary.by_id(strId)
		return resNews != null and bool(resNews.get(strEffect)))


# ---------------------------------------------------------------- what is good to know

static func hints(resMission: Mission) -> Array[String]:
	var arrOut: Array[String] = []
	if not resMission.bolOn:
		arrOut.append("It is switched off, so it never comes by itself. Try it works all the same.")
	elif resMission.fltWeight <= 0.0:
		arrOut.append("\"How often\" is 0, so it never comes by itself.")
	if resMission.intComes == Mission.Comes.PART and MissionLibrary.all().all(func(resWhole: Mission) -> bool: return not resWhole.is_whole() or not resWhole.arrParts.has(resMission.strId)):
		arrOut.append("No mission for a whole shift has it among its jobs yet.")
	if resMission.intComes == Mission.Comes.PHONE and resMission.changes_city():
		arrOut.append("As it changes the city, they only phone when nothing is in the news.")
	if (resMission.bolJam or resMission.bolRace) and resMission.bolOn:
		arrOut.append("It doesn't come with the traffic turned off on the title screen.")
	if resMission.intJob == Mission.Job.DELIVER and resMission.intWhere == Mission.Where.DRAINS:
		arrOut.append("The drains are only there with \"Sewers\" on, on the title screen. Without them it goes to doors.")
	if resMission.intJob == Mission.Job.DELIVER and resMission.intWhere == Mission.Where.VILLAGE:
		arrOut.append("With no village within %.0f km of the pizza place it goes to doors %.0f to %.0f m away instead." % [resMission.fltVillageFar / 1000.0, resMission.vc2ToFar.x, resMission.vc2ToFar.y])
	if resMission.intJob == Mission.Job.DELIVER and resMission.intWhere == Mission.Where.GRAVEYARD:
		arrOut.append("With no graveyard within %.1f km of the start it doesn't come." % (resMission.fltGraveyardFar / 1000.0))
		if resMission.lends() and resMission.bolOnIt and not [CityPlayer.Mode.BICYCLE, CityPlayer.Mode.HOVERBIKE].has(resMission.intLend):
			arrOut.append("The %s may not fit through the graveyard's gates (2.6 m), and it only counts on it or just off it." % resMission.lent_name())
		if resMission.intEnough < resMission.intStops:
			arrOut.append("The mausoleum is the last place, so with %d needed of %d it can be earned without it." % [resMission.intEnough, resMission.intStops])
	if resMission.intJob == Mission.Job.DELIVER and resMission.intWhere == Mission.Where.GUARDS:
		arrOut.append("It only comes in a city with giant walls, and with a gate within %.1f km of the start whose faction doesn't dislike you. They ask." % (resMission.fltGateFar / 1000.0))
		if resMission.intStops > 5:
			arrOut.append("A gate has one guard to take it to at the door and at most 4 along the top, so 5 places are the most.")
	if resMission.intJob == Mission.Job.DELIVER and resMission.intWhere == Mission.Where.PARLOR:
		arrOut.append("It only comes on a map with a desert and highways, and once you own a car. The parlor is some 15 to 22 km from the city.")
	if resMission.intJob == Mission.Job.DELIVER and resMission.intWhere == Mission.Where.HOMESTEADS and not resMission.bolDesert:
		arrOut.append("There are no homesteads near the city: tick \"Out in the desert\".")
	if resMission.intJob == Mission.Job.DELIVER and resMission.intWhere == Mission.Where.BLIMP:
		arrOut.append("It only comes while a massive blimp is within %.1f km of your pizza place, and only if you have something that flies or this lends it." % (resMission.fltBlimpFar / 1000.0))
		if resMission.lends() and not CityPlayer.is_flyer(resMission.intLend):
			arrOut.append("The %s doesn't get up there." % resMission.lent_name())
		if resMission.intStops > 1:
			arrOut.append("There is one door up there, so 1 place is the most.")
	if resMission.intStanding > 0 and resMission.has_job() and resMission.intFaction < 0 and resMission.intPickup != Mission.Pickup.THEIR_DOOR and resMission.intWhere != Mission.Where.GUARDS:
		arrOut.append("Nobody in particular asks, so nobody likes you better for it. Pick a faction, or start at the door of whoever asks.")
	if resMission.has_job() and resMission.intJob == Mission.Job.DELIVER and not resMission.lends() and resMission.units_needed(resMission.intStops) > 4:
		arrOut.append("It takes %d units of room, and a bicycle has 4. It only comes while you ride something with room for it, unless you lend one." % resMission.units_needed(resMission.intStops))
	if resMission.intJob == Mission.Job.KNOCK and not resMission.lends():
		arrOut.append("On a bicycle there is little to knock about. Lend something heavy, perhaps.")
	if resMission.crushes() and not resMission.lends():
		arrOut.append("Whatever you ride flattens cars, even a bicycle. Lend the tank, perhaps.")
	if resMission.intJob == Mission.Job.WRECK and resMission.fltMinutes > 0.0 and float(resMission.intBill) / resMission.fltMinutes > FLT_BILL_MOST:
		arrOut.append("%s credits of damage in %s is a lot: in a test the tank did about %s a minute." % [MissionRunner.thousands(resMission.intBill), DeliveryOrder.time_text(resMission.fltMinutes * 60.0),
			MissionRunner.thousands(roundi(FLT_BILL_MOST))])
	if resMission.has_job() and resMission.reward_text(true) == "their thanks" and not resMission.bolLikeStops:
		arrOut.append("There is no reward.")
	if resMission.bolCloses and resMission.needs_area() and resMission.intComes != Mission.Comes.NEWS:
		arrOut.append("The closed bridge and the job's area are each looked for by themselves, so they can be far apart.")
	return arrOut


# ---------------------------------------------------------------- in plain words

static func summary(resMission: Mission) -> String:
	var arrOut: Array[String] = [_when(resMission)]
	if resMission.is_whole():
		arrOut.append("All of these have to be done before the shift is over:")
		for strId: String in resMission.arrParts:
			var resPart: Mission = MissionLibrary.by_id(strId)
			arrOut.append("%d. %s" % [arrOut.size() - 1, _job(resPart).trim_prefix("The job: ") if resPart != null else strId])
		arrOut.append("The reward: %s." % resMission.reward_text(true))
		return "\n".join(arrOut)
	var strCity: String = ", ".join(_changes(resMission))
	if strCity != "":
		arrOut.append("While it is on, in %s: %s." % [MissionFields.STR_REACHES[clampi(resMission.intReach + 1, 0, 4)].to_lower(), strCity])
	if resMission.has_job():
		arrOut.append(_job(resMission))
		arrOut.append_array(resMission.risk_lines())
		arrOut.append("The reward: %s." % resMission.reward_text(true))
	return "\n".join(arrOut)


static func _when(resMission: Mission) -> String:
	var strOut: String = "News that comes by itself"
	if resMission.intComes == Mission.Comes.WITH_NEWS:
		var arrNames: Array[String] = []
		for strId: String in resMission.arrNews:
			var resNews: Mission = MissionLibrary.by_id(strId)
			arrNames.append(resNews.strShort if resNews != null else strId)
		strOut = "Comes with the news: %s" % (" or ".join(arrNames) if not arrNames.is_empty() else "none ticked yet")
	elif resMission.intComes == Mission.Comes.PHONE:
		strOut = "Somebody phones"
	elif resMission.is_whole():
		strOut = "Somebody phones as a shift begins"
	elif resMission.intComes == Mission.Comes.PART:
		strOut = "Never comes by itself, only as part of a whole shift"
	strOut += ", from %s to %s" % [NightSettings.watch_text(resMission.fltHourFrom), NightSettings.watch_text(resMission.fltHourTo)]
	strOut += ["", ", when it is dry", ", in the rain"][resMission.intWeather]
	if resMission.has_job():
		var strWho: String = CityFactions.STR_NAMES[resMission.intFaction] if resMission.intFaction >= 0 else "whoever asks"
		strOut += ". %s" % ("Faction neutral" if resMission.intFaction < 0 else "From the %s" % strWho)
		if resMission.intNeeds != Mission.Needs.NOTHING and (resMission.intFaction >= 0 or resMission.intPickup == Mission.Pickup.THEIR_DOOR):
			strOut += ", if %s %s you" % ["they" if resMission.intFaction >= 0 else strWho, ["", "like" if resMission.intFaction >= 0 else "likes", "trust" if resMission.intFaction >= 0 else "trusts"][resMission.intNeeds]]
	return strOut + "."


## Every effect that isn't as usual, by its line in the editor.
static func _changes(resMission: Mission) -> Array[String]:
	var arrOut: Array[String] = []
	var resUsual: Mission = Mission.new()
	for dicRow: Dictionary in MissionFields.ARR_ROWS:
		if int(dicRow["tab"]) != 1 or not dicRow.has("key") or not MissionFields.is_shown(resMission, dicRow) or resMission.get(dicRow["key"]) == resUsual.get(dicRow["key"]):
			continue
		var varValue: Variant = resMission.get(dicRow["key"])
		var strName: String = str(dicRow["name"]).to_lower()
		if varValue is bool:
			arrOut.append(strName)
		elif varValue is String:
			arrOut.append("%s \"%s\"" % [strName, varValue])
		else:
			arrOut.append("%s %s %s" % [strName, String.num(varValue, 2).trim_suffix(".0"), dicRow["unit"]])
	return arrOut


static func _job(resMission: Mission) -> String:
	var strFrom: String = ["your pizza place", "the door of whoever asks", "where you are"][resMission.intPickup]
	var strOut: String = ""
	if resMission.intJob == Mission.Job.WRECK:
		strOut = "The job: start %s and do %s credits of damage in the area" % ["where you are" if resMission.intPickup == Mission.Pickup.NOTHING else "at %s" % strFrom, MissionRunner.thousands(resMission.intBill)]
	elif resMission.intJob == Mission.Job.KNOCK:
		strOut = "The job: start %s and knock %d cars and street things about in the area" % ["where you are" if resMission.intPickup == Mission.Pickup.NOTHING else "at %s" % strFrom, resMission.intKnocks]
	else:
		var strTo: String = ["doors in the area", "roofs in the area", "the drains under it", "doors %.0f to %.0f m away" % [resMission.vc2ToFar.x, resMission.vc2ToFar.y], "doors in a village out past the city", "the mausoleum of the nearest graveyard" if resMission.intStops == 1 else "tombs in the nearest graveyard, its mausoleum last", "the guard at a gate in the giant walls" if resMission.intStops == 1 else "the guards at a gate in the giant walls, and along the top"][resMission.intWhere]
		strOut = "The job: take %s from %s to %s" % [resMission.cargo_text(resMission.intStops) if resMission.intStops * resMission.intAtEach > 1 else "the %s" % resMission.strOne, strFrom, strTo if resMission.intStops > 1 else strTo.replace("doors", "a door").replace("roofs", "a roof")]
		if resMission.intEnough < resMission.intStops:
			strOut += "; %d in time is enough" % resMission.intEnough
	if resMission.intComes == Mission.Comes.PART:
		strOut += "."
	else:
		strOut += ", in %s." % (DeliveryOrder.time_text(resMission.fltMinutes * 60.0) if resMission.fltMinutes > 0.0 else "a time that goes by how far it is")
	if resMission.lends():
		strOut += " You are lent the %s%s." % [resMission.lent_name(), ", and it only counts on that" if resMission.bolOnIt else ""]
	return strOut
