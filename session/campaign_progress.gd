class_name CampaignProgress
extends RefCounted
## The player's campaigns (docs/CAMPAIGNS.md §9), kept in user://campaigns.cfg: battles won per campaign,
## the openings seen, the difficulty, the gods last chosen for each pantheon. Also the battle being played
## now (not saved): the campaign screen sets it, the god choice and the war read it.

const PATH := "user://campaigns.cfg"

static var _loaded := false
static var won: Dictionary = {}  ## campaign id -> battles won (0..6)
static var seen: Dictionary = {}  ## campaign id -> true once its opening was shown
static var difficulty: int = 1  ## index into CampaignCatalog.DIFFICULTIES
static var gods: Dictionary = {}  ## pantheon -> [primary, secondary]

## The battle being played ("" = none: a war from New War, Quick War or online).
static var campaign: String = ""
static var battle: int = -1
## What the campaign screen shows when the player comes back: "victory" (the last battle's line, and the
## ending if it was the last), or "".
static var pending: String = ""


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	for c in CampaignCatalog.CAMPAIGNS:
		var id: String = c["id"]
		won[id] = clampi(int(cfg.get_value("won", id, 0)), 0, CampaignCatalog.BATTLES)
		seen[id] = bool(cfg.get_value("seen", id, false))
	difficulty = clampi(int(cfg.get_value("options", "difficulty", difficulty)), 0, CampaignCatalog.DIFFICULTIES.size() - 1)
	for p in GodCatalog.PANTHEONS:
		var pick = cfg.get_value("gods", p["id"], [])
		if pick is Array and pick.size() == 2:
			gods[p["id"]] = pick


## Reads the file again (cloud save wrote the progress of another device into it).
static func reload() -> void:
	_loaded = false
	won = {}
	seen = {}
	gods = {}
	ensure_loaded()


static func save() -> void:
	ensure_loaded()  # else a save before any read (New War -> Start) would wipe the progress
	var cfg := ConfigFile.new()
	for id in won:
		cfg.set_value("won", id, won[id])
	for id in seen:
		cfg.set_value("seen", id, seen[id])
	cfg.set_value("options", "difficulty", difficulty)
	for p in gods:
		cfg.set_value("gods", p, gods[p])
	cfg.save(PATH)


static func won_in(id: String) -> int:
	ensure_loaded()
	return won.get(id, 0)


static func is_complete(id: String) -> bool:
	return won_in(id) >= CampaignCatalog.BATTLES


## Campaign 1 is always open; every other one once the one before it is won.
static func is_open(id: String) -> bool:
	var i := CampaignCatalog.index_of(id)
	return i == 0 or (i > 0 and is_complete(CampaignCatalog.CAMPAIGNS[i - 1]["id"]))


## Whether the campaign can be played: open, and not one the full game unlocks (Edition, the Play edition).
static func is_playable(id: String) -> bool:
	return is_open(id) and not Edition.is_campaign_locked(id)


## Battles are played in order: the won ones and the next one are open.
static func is_battle_open(id: String, i: int) -> bool:
	return is_playable(id) and i <= won_in(id)


## The battle to show first on the campaign screen: the next one, or the last if all are won.
static func next_battle(id: String) -> int:
	return mini(won_in(id), CampaignCatalog.BATTLES - 1)


## The player's gods for a pantheon in the campaigns: the last chosen, else its first primary and secondary.
static func gods_for(pantheon: String) -> Array:
	ensure_loaded()
	var pick: Array = gods.get(pantheon, [])
	var ok := pick.size() == 2
	if ok:
		var p := GodCatalog.god(pick[0])
		var s := GodCatalog.god(pick[1])
		ok = not p.is_empty() and not s.is_empty() and p["pantheon"] == pantheon and s["pantheon"] == pantheon \
			and p["role"] == GodCatalog.PRIMARY and s["role"] == GodCatalog.SECONDARY
	if not ok:
		pick = [GodCatalog.gods_of(pantheon, GodCatalog.PRIMARY)[0]["id"], GodCatalog.gods_of(pantheon, GodCatalog.SECONDARY)[0]["id"]]
	return pick


static func set_god(pantheon: String, role: String, god_id: String) -> void:
	var pick := gods_for(pantheon).duplicate()
	pick[0 if role == GodCatalog.PRIMARY else 1] = god_id
	gods[pantheon] = pick


## The battle being played was won: counts it (a replay of an earlier one changes nothing).
static func record_victory() -> void:
	ensure_loaded()
	if campaign == "":
		return
	if battle == won_in(campaign):
		won[campaign] = battle + 1
	pending = "victory"
	save()


static func mark_seen(id: String) -> void:
	ensure_loaded()
	seen[id] = true
	save()
