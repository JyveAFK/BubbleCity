class_name Trinket
extends Resource
## One kind of trinket: something you wear that changes how the factions and customers take to you, always for better
## and for worse. You get them from odd requests on the phone (OddRequests). What it does is one or more of the
## fields below, which CourierTrinkets adds up for whoever asks. All of them are in
## game/trinkets/trinket_settings.tres.

## How it is shown on you (TrinketLooks).
enum Look { NONE, MASK, FLAG, BADGE, LEAF, LANYARD, CAP, GOGGLES, EYE, SUIT }
const INT_NOBODY: int = -1

## What the saved game calls it: don't change it once there are saves. No colons.
@export var strId: String = ""
@export var strName: String = ""
@export var strPro: String = ""
@export var strCon: String = ""
@export var intLook: Look = Look.NONE

@export_group("Getting it")
## Who asks (CityFactions.Faction), or INT_NOBODY for anyone.
@export_range(-1, 5) var intFrom: int = INT_NOBODY
## What they say. {who} is whose building it is.
@export_multiline var strOdd: String = ""
## What you carry for them.
@export var strParcel: String = "parcel"
## There is one from each faction (id "suit:2"). Only those who like you ask, from a corporate district.
@export var bolOneEach: bool = false

@export_group("Standing")
## A delivery to this faction counts this much more with them; one to that faction this much less (never below nothing).
@export_range(-1, 5) var intUp: int = INT_NOBODY
@export var intMore: int = 0
@export_range(-1, 5) var intDown: int = INT_NOBODY
@export var intLess: int = 0
## Every delivery outside the corporate districts counts this much less.
@export var intLessElsewhere: int = 0

@export_group("Pay")
## Tips of this faction (INT_NOBODY: of nobody) are this many times as much; if fltGood is above 0 only for a pizza at least that
## good, percent, and there is none at all for one worse than fltPoor.
@export_range(-1, 5) var intTipOf: int = INT_NOBODY
@export_range(0.0, 5.0, 0.05) var fltTip: float = 1.0
@export_range(0.0, 100.0, 1.0) var fltGood: float = 0.0
@export_range(0.0, 100.0, 1.0) var fltPoor: float = 0.0
## Tips in the corporate districts are this many times as much.
@export_range(0.0, 5.0, 0.05) var fltCorporateTip: float = 1.0
## Everything pays this many times as much, and this many more orders wait.
@export_range(0.0, 5.0, 0.05) var fltPay: float = 1.0
@export_range(0, 6) var intOrders: int = 0

@export_group("Getting about")
## Checkpoints hold you for this share of the usual time.
@export_range(0.0, 1.0, 0.05) var fltChecks: float = 1.0
## The barriers of a megacorp lockdown are lifted for you.
@export var bolLockdown: bool = false
## A crash, or a minute in hard rain, spoils it for the rest of the shift.
@export var bolSpoils: bool = false
