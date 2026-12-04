class_name Heroes
extends RefCounted
## Heroes (docs/MECHANICS.md §5): every player's champion die. The stack it stands on adds the hero's
## level to its total; the level rises with the battles it wins. MatchState moves it (conquest, march)
## and brings it back after a fall.

const MAX_LEVEL := 4
## Experience needed for levels 2, 3 and 4 (level 1 at the start).
const LEVEL_XP: Array[int] = [3, 7, 12]
const RETURN_TURNS := 2  ## a fallen hero returns at the end of its owner's second turn after the fall

## Per pantheon: {name, title, portrait (a picture that exists now; "" = drawn emblem until art exists)}.
const HEROES := {
	"greek": {"name": "Heracles", "title": "of the Twelve Labours", "portrait": ""},
	"norse": {"name": "Sigurd", "title": "Slayer of Fáfnir", "portrait": ""},
	"egyptian": {"name": "Horus the Younger", "title": "Avenger of His Father", "portrait": "res://assets/gods/egyptian/horus.jpg"},
	"mesopotamian": {"name": "Gilgamesh", "title": "King of Uruk", "portrait": ""},
	"indian": {"name": "Arjuna", "title": "Archer of the Mahabharata", "portrait": ""},
	"chinese": {"name": "Erlang Shen", "title": "of the Third Eye", "portrait": "res://assets/gods/chinese/erlang_shen.jpg"},
	"mayan": {"name": "The Hero Twins", "title": "Hunahpu and Xbalanque", "portrait": "res://assets/gods/mayan/hunahpu.jpg"},
	"yoruba": {"name": "Oranmiyan", "title": "Founder of Oyo", "portrait": ""},
	"polynesian": {"name": "Rātā", "title": "Builder of the Waka", "portrait": ""},
}


static func hero(pantheon: String) -> Dictionary:
	return HEROES.get(pantheon, {"name": "The Hero", "title": "", "portrait": ""})


static func hero_name(pantheon: String) -> String:
	return hero(pantheon)["name"]


## The picture of a pantheon's hero: its own (assets/heroes/<pantheon>.jpg) once painted, else the god
## portrait it borrows, else "" (the map's drawn emblem).
static func portrait_path(pantheon: String) -> String:
	var own := "res://assets/heroes/%s.jpg" % pantheon
	if ResourceLoader.exists(own):
		return own
	var p: String = hero(pantheon)["portrait"]
	return p if p != "" and ResourceLoader.exists(p) else ""


## The level that `xp` experience gives.
static func level_for(xp: int) -> int:
	var level := 1
	for need in LEVEL_XP:
		if xp >= need:
			level += 1
	return mini(level, MAX_LEVEL)
