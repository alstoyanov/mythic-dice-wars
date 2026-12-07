class_name Rites
extends RefCounted
## Rites, the divine tech tree (docs/MECHANICS.md §6): permanent powers bought with favour, three
## branches of three tiers; at the second tier one of two. Each rite is an effect part (the gods' keys),
## a miracle like a god's, or Apotheosis (the secondary god wakes, its bane lifted).

const COSTS: Array[int] = [5, 8, 11]  ## favour for tiers 1, 2, 3
const BRANCHES: Array[String] = ["war", "hearth", "mysteries"]
const BRANCH_NAMES := {"war": "War", "hearth": "Hearth", "mysteries": "Mysteries"}

## {id, branch, tier (1..3), name, text, fx (effect keys) | miracle {kind, amount, cost} | apotheosis}.
const RITES: Array[Dictionary] = [
	{"id": "war_1", "branch": "war", "tier": 1, "name": "Battle Hymn", "text": "+2 to the first attack of each turn",
		"fx": {"first_attack_bonus": 2}},
	{"id": "war_2a", "branch": "war", "tier": 2, "name": "Blessed Blades", "text": "+1 to every attack",
		"fx": {"attack_bonus": 1}},
	{"id": "war_2b", "branch": "war", "tier": 2, "name": "Steady Hands", "text": "attacking 1s are rolled again",
		"fx": {"reroll_ones_attack": true}},
	{"id": "war_3", "branch": "war", "tier": 3, "name": "Glorious Conquest",
		"text": "+1 die on the first territory conquered each turn, and your attacks win ties",
		"fx": {"conquest_bonus": 1, "attack_wins_ties": true}},
	{"id": "hearth_1", "branch": "hearth", "tier": 1, "name": "First Fruits", "text": "+1 reinforcement die",
		"fx": {"reinforce_bonus": 1}},
	{"id": "hearth_2a", "branch": "hearth", "tier": 2, "name": "Strong Walls", "text": "+1 to every defence",
		"fx": {"defense_bonus": 1}},
	{"id": "hearth_2b", "branch": "hearth", "tier": 2, "name": "Stubborn Hearths", "text": "a territory that holds gains 1 die",
		"fx": {"defend_reward": 1}},
	{"id": "hearth_3", "branch": "hearth", "tier": 3, "name": "Granaries",
		"text": "stacks hold 1 more die, and reinforcements go to your borders first",
		"fx": {"max_dice_bonus": 1, "smart_reinforce": true}},
	{"id": "mysteries_1", "branch": "mysteries", "tier": 1, "name": "Temple Choirs", "text": "+1 favour at the end of each of your turns",
		"fx": {"favor_per_turn": 1}},
	{"id": "mysteries_2a", "branch": "mysteries", "tier": 2, "name": "Call the Storm",
		"text": "a miracle (3 favour): an enemy territory loses 2 dice", "miracle": {"kind": "smite", "amount": 2, "cost": 3}},
	{"id": "mysteries_2b", "branch": "mysteries", "tier": 2, "name": "Call the Harvest",
		"text": "a miracle (3 favour): one of your territories gains 2 dice", "miracle": {"kind": "bless", "amount": 2, "cost": 3}},
	{"id": "mysteries_3", "branch": "mysteries", "tier": 3, "name": "Apotheosis",
		"text": "your secondary god wakes now, and its bane is lifted", "apotheosis": true},
]

## Miracle ids of rites start with this, so they live beside the gods' ids (MatchState.miracle_gods).
const MIRACLE_PREFIX := "rite:"


static func rite(id: String) -> Dictionary:
	for r in RITES:
		if r["id"] == id:
			return r
	return {}


static func cost(id: String) -> int:
	var r := rite(id)
	return COSTS[int(r["tier"]) - 1] if not r.is_empty() else 999


static func of_branch(branch: String, tier: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in RITES:
		if r["branch"] == branch and int(r["tier"]) == tier:
			out.append(r)
	return out


## Why a player who owns `owned` may not buy `id` (cost and turn checked by MatchState); "" = may.
static func block_reason(id: String, owned: Array) -> String:
	var r := rite(id)
	if r.is_empty():
		return TranslationServer.translate("No such rite.")
	if owned.has(id):
		return TranslationServer.translate("Already yours.")
	var tier := int(r["tier"])
	var branch: String = r["branch"]
	for o in owned:
		var other := rite(str(o))
		if other.get("branch", "") == branch and int(other.get("tier", 0)) == tier:
			return TranslationServer.translate("You chose the other rite of this tier.")
	if tier > 1:
		var has_before := false
		for o in owned:
			var other := rite(str(o))
			if other.get("branch", "") == branch and int(other.get("tier", 0)) == tier - 1:
				has_before = true
		if not has_before:
			return TranslationServer.translate("First the rite before it (%s, tier %d).") % [TranslationServer.translate(BRANCH_NAMES[branch]), tier - 1]
	return ""
