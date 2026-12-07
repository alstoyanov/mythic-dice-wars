class_name Ages
extends RefCounted
## Ages of the war (docs/MECHANICS.md §7): four ages on a calendar, each changing one rule for every
## player; the flood when the second ends; and the calendar's end, when the player with the most
## territories wins. MatchState keeps the calendar (age_plan) and starts each age (_start_round).

const MUD := 0
const WOOD := 1
const TWINS := 2
const MAIZE := 3

## The effect part of each age (the same keys as the gods').
const FX: Array[Dictionary] = [
	{"max_dice_bonus": -2},
	{"reinforce_bonus": 2},
	{"underdog_bonus": 2},
	{"attack_wins_ties": true, "conquest_bonus": 1},
]
const RULES: Array[String] = [
	"stacks hold at most 6 dice",
	"stacks hold 8 again, the reserves pour out; +2 reinforcement dice",
	"+2 when attacking a larger stack",
	"attacks win ties; +1 die on the first territory conquered each turn",
]
const FLOOD_MIN := 6  ## stacks of this many dice or more lose FLOOD_LOSS when the Age of Wood ends
const FLOOD_LOSS := 2

## The calendar by realm size (MECHANICS.md §7.2): the rounds the four ages begin, then the last round.
## Chosen by the realm's territories (up to the key).
const CALENDARS := [
	[18, [1, 3, 6, 9], 14],
	[28, [1, 4, 8, 12], 18],
	[40, [1, 4, 9, 14], 22],
	[9999, [1, 5, 11, 17], 28],
]

## The ages' names in each realm (the map's look): age 1..4, the flood, the end.
const NAMES := {
	"mayan": ["Age of Mud", "Age of Wood", "Age of the Hero Twins", "Age of Maize", "Huracan's Flood", "The end of the Long Count"],
	"greek": ["Golden Age", "Silver Age", "Bronze Age", "Iron Age", "Deucalion's Flood", "The Fates cut the thread"],
	"norse": ["Age of Ymir", "Age of the Æsir", "Age of Heroes", "Fimbulwinter", "The Flood of Ymir's Blood", "Ragnarök"],
	"egyptian": ["Zep Tepi, the First Time", "Reign of Ra", "Reign of Osiris", "Reign of Horus", "The Eye of Ra Unleashed", "The Weighing of the Heart"],
	"mesopotamian": ["Age of the Igigi", "Age of Kings Before the Flood", "Age of Gilgamesh", "Age of Babylon", "The Deluge of Utnapishtim", "The Tablet of Destinies closes"],
	"indian": ["Satya Yuga", "Treta Yuga", "Dvapara Yuga", "Kali Yuga", "Manu's Flood", "The end of the Kalpa"],
	"chinese": ["Age of Pangu", "Age of Nüwa and Fuxi", "Age of the Sage Kings", "Age of the Warring States", "The Great Flood tamed by Yu", "The Mandate passes"],
	"yoruba": ["Age of the Waters", "Age of Obatala's Making", "Age of the Orishas on Earth", "Age of Oyo", "Olokun's Flood", "Èṣù closes the Crossroads"],
	"polynesian": ["Te Pō, the Night", "Te Ao Mārama, the World of Light", "Age of Māui", "Age of the Voyagers", "The Flood of Tāwhaki", "The Last Voyage"],
}


## The calendar of a realm of `territories`: {starts: [round age 1..4 begins], end: last round, last: the
## last age reached, long_count: the end decides}. `override` (a campaign battle's "ages"): {last: 0..3,
## long_count: bool}.
static func plan(territories: int, override: Dictionary = {}) -> Dictionary:
	var row: Array = CALENDARS[-1]
	for r: Array in CALENDARS:
		if territories <= int(r[0]):
			row = r
			break
	var last := clampi(int(override.get("last", MAIZE)), MUD, MAIZE)
	return {"starts": (row[1] as Array).duplicate(), "end": int(row[2]), "last": last,
		"long_count": bool(override.get("long_count", last == MAIZE))}


## The age that rules in round `r` of a calendar.
static func age_at(p: Dictionary, r: int) -> int:
	var age := MUD
	var starts: Array = p["starts"]
	for i in starts.size():
		if r >= int(starts[i]) and i <= int(p["last"]):
			age = i
	return age


## The names are translated (TranslationServer: the language shown).
static func age_name(age: int, realm_id: String) -> String:
	return TranslationServer.translate(NAMES.get(realm_id, NAMES["mayan"])[age])


static func flood_name(realm_id: String) -> String:
	return TranslationServer.translate(NAMES.get(realm_id, NAMES["mayan"])[4])


static func end_name(realm_id: String) -> String:
	return TranslationServer.translate(NAMES.get(realm_id, NAMES["mayan"])[5])
