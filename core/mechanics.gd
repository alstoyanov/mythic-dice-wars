class_name Mechanics
extends RefCounted
## The optional mechanics (docs/MECHANICS.md): their ids, names and texts, the presets of the New War
## screen, the kill switches, and which campaign teaches which. A war's rule set is a Dictionary
## {mechanic id: true} (MatchState.rules); an empty one is Classic, the game as it was before them.

const SITES := "sites"
const OMENS := "omens"
const HEROES := "heroes"
const RITES := "rites"
const AGES := "ages"
const FORGE := "forge"
const WONDERS := "wonders"

## Every mechanic, in the order the campaigns teach them.
const ALL: Array[String] = [SITES, OMENS, HEROES, RITES, AGES, FORGE, WONDERS]

## The kill switches (MECHANICS.md §2.2): false removes a mechanic from the whole game: New War does not
## offer it, Mythic leaves it out, the campaigns skip it, saved choices naming it are ignored.
const AVAILABLE := {
	SITES: true,
	OMENS: true,
	HEROES: true,
	RITES: true,
	AGES: true,
	FORGE: true,
	WONDERS: true,
}
## The Epic realm size (MapGenerator.SIZES["epic"]); false hides it from New War and the campaigns.
const EPIC_AVAILABLE := true

const PRESETS: Array[String] = ["classic", "mythic", "custom"]
const PRESET_NAMES := {"classic": "Classic", "mythic": "Mythic (every mechanic)", "custom": "Custom…"}

## The campaign that introduces each mechanic (MECHANICS.md §12.1); a campaign plays with what it and
## every earlier campaign introduced.
const CAMPAIGN_INTRO := {
	"two_lands": SITES,
	"between_rivers": OMENS,
	"ganga": HEROES,
	"middle_kingdom": RITES,
	"jaguar_jungle": AGES,
	"crossroads": FORGE,
	"great_ocean": WONDERS,
}

const NAMES := {
	SITES: "Holy sites",
	OMENS: "Omens",
	HEROES: "Heroes",
	RITES: "Rites",
	AGES: "Ages of the war",
	FORGE: "Forged dice",
	WONDERS: "Wonders",
}

## One line each (New War's Custom page, the briefings).
const SUMMARY := {
	SITES: "Temples, Forges, Sanctuaries, Gates and an Oracle: territories worth more than their dice.",
	OMENS: "Every round the sky gives one rule to everyone.",
	HEROES: "A champion die that leads your armies and grows stronger with every victory.",
	RITES: "Spend favour on a small tree of permanent powers.",
	AGES: "Four ages on a calendar, each changing one rule; a flood; the calendar's end decides the war.",
	FORGE: "For favour, turn one die of a stack into a steady bronze die or a wild fury die.",
	WONDERS: "Each pantheon's sacred place stands in its land; whoever holds it has its power.",
}

## The tips and the Help page: how each mechanic works (MECHANICS.md §13).
const TEXT := {
	SITES: "Some territories carry a holy site, and it serves whoever holds the land:\n• Temple: +2 reinforcement dice every turn (two Temples, +4).\n• Forge: that territory and your territories next to it hold 1 more die.\n• Sanctuary: that territory and your territories next to it get +1 defence.\n• Gate: attack any territory up to two steps away from it.\n• Oracle (only under fog of war, one per map): see the whole map.\nA site's emblem stands beside the dice; hover a territory to read its name.",
	OMENS: "At the start of every round one omen is drawn, for everyone, for that round: a Blood Moon (+1 to every attack), Still Earth (+1 to every defence), a Bountiful or Lean Year (±2 reinforcements), an Eclipse (no miracles), Favourable Winds (attacks win ties), a Harvest Moon (territories that hold gain a die), a Comet (+1 die on the first conquest) — or Clear Skies. The omen is shown under your gods.",
	HEROES: "Your hero is a champion die on one of your stacks: that stack adds the hero's level (1 to 4) to its total, in attack and defence. The hero gains a level with victories (3, 7 and 12 battles won), moves in with every conquest it leads, and once a turn can take command of a neighbouring stack (the Hero button). If its land falls, the hero falls too and returns at your capital two turns later.",
	RITES: "Favour, which you gain by fighting, also buys rites: permanent powers in three branches (War, Hearth, Mysteries) of three tiers, 5, 8 and 11 favour. Each tier needs the one before; at the second tier you choose one of two. One rite per turn. Open the tree with the Rites button.",
	AGES: "The war passes through four ages, each changing one rule for everyone:\n• Age of Mud: stacks hold at most 6 dice.\n• Age of Wood: stacks hold 8 again, the reserves pour out, +2 reinforcements.\n• The Flood ends it: every stack of 6 or more dice loses 2.\n• Age of the Hero Twins: +2 when attacking a larger stack.\n• Age of Maize: attacks win ties, +1 die on the first conquest each turn.\nIf no one has won when the calendar ends, the player with the most territories wins. The age and the rounds left are shown under your gods.",
	FORGE: "Once a turn, for 3 favour (2 if you hold a Forge), turn one die of a stack into a champion die:\n• Bronze die (3 4 4 5 5 6): steady.\n• Fury die (1 1 1 8 8 8): wild, for long shots.\nIt leads every conquest from its stack, stays behind when an attack fails, and is destroyed when its land falls. One champion die per stack (a hero counts).",
	WONDERS: "Every pantheon's wonder stands in its land: Mount Olympus, Yggdrasil, Etemenanki… Its territory gets +2 defence, and whoever holds it has its power everywhere (Olympus: +1 to every attack). Take your rivals' wonders, and keep your own.",
}

## The Help page's text for the Epic size.
const EPIC_TEXT := "An Epic realm has 64 territories, more than the screen shows at once: the map starts on your capital; Re-centre switches between the whole island and your capital."


static func is_available(id: String) -> bool:
	return AVAILABLE.get(id, false)


## The mechanics that can be used, in order.
static func available() -> Array[String]:
	var out: Array[String] = []
	for id in ALL:
		if is_available(id):
			out.append(id)
	return out


## A rule set from a list of ids: only known, available mechanics.
static func rules_from(ids: Array) -> Dictionary:
	var out := {}
	for id in ids:
		if is_available(str(id)):
			out[str(id)] = true
	return out


## The rule set of a New War preset (`custom`: the chosen ids).
static func rules_for_preset(preset: String, custom: Array = []) -> Dictionary:
	match preset:
		"mythic":
			return rules_from(ALL)
		"custom":
			return rules_from(custom)
	return {}


## The rule set of a campaign: every mechanic introduced by it or an earlier one in the chain.
static func rules_for_campaign(campaign_id: String) -> Dictionary:
	var ids: Array = []
	for c in CampaignCatalog.CAMPAIGNS:
		if CAMPAIGN_INTRO.has(c["id"]):
			ids.append(CAMPAIGN_INTRO[c["id"]])
		if c["id"] == campaign_id:
			break
	return rules_from(ids)


## The mechanic a campaign introduces ("" for none or one turned off).
static func introduced_by(campaign_id: String) -> String:
	var id: String = CAMPAIGN_INTRO.get(campaign_id, "")
	return id if is_available(id) else ""


## "holy sites, omens and heroes" (for briefings and the HUD).
static func describe(rules: Dictionary) -> String:
	var names: Array[String] = []
	for id in ALL:
		if rules.get(id, false):
			names.append(NAMES[id].to_lower())
	if names.is_empty():
		return "classic rules"
	if names.size() == 1:
		return names[0]
	return ", ".join(names.slice(0, names.size() - 1)) + " and " + names[-1]
