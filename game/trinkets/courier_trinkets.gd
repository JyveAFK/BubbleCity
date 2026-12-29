class_name CourierTrinkets
extends RefCounted
## The trinkets you have and the ones you wear (at most TrinketSettings.intWorn), and what those add up to for the
## deliveries, the factions, the news and the checkpoints. They are yours, not a vehicle's. You change them at the pizza
## place only: with the phone (PhoneTrinketsApp) or on the StartScreen. Kept in the saved game with the rest of CourierKit.

signal changed

var resSettings: TrinketSettings
## True while everything is lent (CourierKit.has_all).
var cbHasAll: Callable = Callable()
## Ids; "suit:2" is the suit from faction 2.
var arrEarned: Array[String] = []
var arrWorn: Array[String] = []
## Spoilt for the rest of the shift, and how long you have been out in hard rain, seconds.
var bolSpoilt: bool = false
var fltWet: float = 0.0


func _init(resNewSettings: TrinketSettings) -> void:
	resSettings = resNewSettings


# ---------------------------------------------------------------- having and wearing them

## The ids of those you can wear.
func owned() -> Array[String]:
	return resSettings.all_ids() if cbHasAll.is_valid() and bool(cbHasAll.call()) else arrEarned


## Those you have on. Not one that was only lent, once the option is off.
func worn() -> Array[String]:
	var arrMine: Array[String] = owned()
	return arrWorn.filter(func(strId: String) -> bool: return arrMine.has(strId))


func is_worn(strId: String) -> bool:
	return worn().has(strId)


func earn(strId: String) -> void:
	if not arrEarned.has(strId):
		arrEarned.append(strId)
		changed.emit()


## The suit you wear, or "": you can only be in one at a time.
func suit() -> String:
	for strId: String in worn():
		if faction_of(strId) >= 0:
			return strId
	return ""


## Whether it can go on: there is room, or it is a suit and takes the place of the one you wear.
func can_wear(strId: String) -> bool:
	return owned().has(strId) and (worn().size() < resSettings.intWorn or (faction_of(strId) >= 0 and suit() != ""))


## Puts one on, or takes it off. False if you wear as many as you can already.
func toggle(strId: String) -> bool:
	arrWorn = worn()
	if arrWorn.has(strId):
		arrWorn.erase(strId)
	elif not can_wear(strId):
		return false
	else:
		if faction_of(strId) >= 0:
			arrWorn.erase(suit())
		arrWorn.append(strId)
	changed.emit()
	return true


## Whose one of each faction's it is, or Trinket.INT_NOBODY.
static func faction_of(strId: String) -> int:
	return int(strId.get_slice(":", 1)) if strId.contains(":") else Trinket.INT_NOBODY


func name_of(strId: String) -> String:
	var strName: String = resSettings.by_id(strId).strName
	return strName if faction_of(strId) < 0 else "%s (%s)" % [strName, CityFactions.STR_NAMES[faction_of(strId)]]


## "Undead: +2 standing" and "Humans: -2 standing", as its two lines.
func con_of(strId: String) -> String:
	var strCon: String = resSettings.by_id(strId).strCon
	return "Ruined until the next shift" if resSettings.by_id(strId).bolSpoils and bolSpoilt else strCon


## What you wear, in one line.
func worn_text() -> String:
	var arrNames: Array[String] = []
	for strId: String in worn():
		arrNames.append(name_of(strId))
	return ", ".join(arrNames) if not arrNames.is_empty() else "none"


# ---------------------------------------------------------------- what they do

## The ones that work just now.
func _working() -> Array[Trinket]:
	var arrOut: Array[Trinket] = []
	for strId: String in worn():
		var resTrinket: Trinket = resSettings.by_id(strId)
		if not (resTrinket.bolSpoils and bolSpoilt):
			arrOut.append(resTrinket)
	return arrOut


## How much more (or less) a delivery counts with a faction.
func standing_more(intFaction: int, bolCorporate: bool) -> int:
	var intOut: int = 0
	for resTrinket: Trinket in _working():
		if resTrinket.intUp == intFaction:
			intOut += resTrinket.intMore
		if resTrinket.intDown == intFaction:
			intOut -= resTrinket.intLess
		if not bolCorporate:
			intOut -= resTrinket.intLessElsewhere
	return intOut


## The tip of a faction for a pizza this good, as times the usual.
func tip_times(intFaction: int, fltQuality: float, bolCorporate: bool) -> float:
	var fltOut: float = 1.0
	for resTrinket: Trinket in _working():
		if resTrinket.intTipOf == intFaction:
			if fltQuality < resTrinket.fltPoor:
				fltOut = 0.0
			elif fltQuality >= resTrinket.fltGood:
				fltOut *= resTrinket.fltTip
		if bolCorporate:
			fltOut *= resTrinket.fltCorporateTip
	return fltOut


func pay_times() -> float:
	var fltOut: float = 1.0
	for resTrinket: Trinket in _working():
		fltOut *= resTrinket.fltPay
	return fltOut


func more_orders() -> int:
	var intOut: int = 0
	for resTrinket: Trinket in _working():
		intOut += resTrinket.intOrders
	return intOut


## The most of those there can ever be: the phone has a row for each.
func most_orders() -> int:
	var intOut: int = 0
	for resTrinket: Trinket in resSettings.arrTrinkets:
		intOut += resTrinket.intOrders
	return intOut


func check_times() -> float:
	var fltOut: float = 1.0
	for resTrinket: Trinket in _working():
		fltOut *= resTrinket.fltChecks
	return fltOut


func opens_lockdown() -> bool:
	for resTrinket: Trinket in _working():
		if resTrinket.bolLockdown:
			return true
	return false


# ---------------------------------------------------------------- spoiling

## A shift begins: everything is clean and dry again.
func freshen() -> void:
	bolSpoilt = false
	fltWet = 0.0


func _wears_delicate() -> bool:
	for resTrinket: Trinket in _working():
		if resTrinket.bolSpoils:
			return true
	return false


## A crash. True if it has just spoilt what you wear.
func crash() -> bool:
	if not _wears_delicate():
		return false
	bolSpoilt = true
	changed.emit()
	return true


## Out in rain this hard for fltDelta seconds. True if that has just spoilt it.
func get_wet(fltRain: float, fltDelta: float) -> bool:
	if fltRain < resSettings.fltHardRain or not _wears_delicate():
		return false
	fltWet += fltDelta
	return fltWet > resSettings.fltSoaked and crash()


# ---------------------------------------------------------------- for the saved game

func to_save() -> Dictionary:
	return {"earned": arrEarned.duplicate(), "worn": arrWorn.duplicate()}


func restore(dicSaved: Dictionary) -> void:
	var arrAll: Array[String] = resSettings.all_ids()
	for varId: Variant in dicSaved.get("earned", []):
		if arrAll.has(str(varId)) and not arrEarned.has(str(varId)):
			arrEarned.append(str(varId))
	for varId: Variant in dicSaved.get("worn", []):
		if arrAll.has(str(varId)) and not arrWorn.has(str(varId)) and arrWorn.size() < resSettings.intWorn:
			arrWorn.append(str(varId))
