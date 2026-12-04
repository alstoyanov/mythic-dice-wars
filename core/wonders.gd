class_name Wonders
extends RefCounted
## Wonders (docs/MECHANICS.md §10): every pantheon's sacred place, in the land of its first player. Its
## territory gets +2 defence; whoever holds it has its power everywhere (an effect part, the gods' keys).

const DEFENSE := 2

const WONDERS := {
	"greek": {"name": "Mount Olympus", "fx": {"attack_bonus": 1}, "text": "+1 to every attack"},
	"norse": {"name": "Yggdrasil", "fx": {"defend_reward": 1}, "text": "a territory that holds gains 1 die"},
	"egyptian": {"name": "The Benben Stone", "fx": {"max_dice_bonus": 1}, "text": "stacks hold 1 more die"},
	"mesopotamian": {"name": "Etemenanki", "fx": {"reinforce_bonus": 2}, "text": "+2 reinforcement dice"},
	"indian": {"name": "Mount Meru", "fx": {"defense_bonus": 1}, "text": "+1 to every defence"},
	"chinese": {"name": "Mount Kunlun", "fx": {"reinforce_bonus": 1, "smart_reinforce": true},
		"text": "+1 reinforcement die, and reinforcements go to the borders first"},
	"mayan": {"name": "The Gate of Xibalba", "fx": {"underdog_bonus": 2}, "text": "+2 when attacking a larger stack"},
	"yoruba": {"name": "Ile-Ife", "fx": {"conquest_bonus": 1}, "text": "+1 die on the first territory conquered each turn"},
	"polynesian": {"name": "Hawaiki", "fx": {"attack_wins_ties": true}, "text": "your attacks win ties"},
}


static func wonder(pantheon: String) -> Dictionary:
	return WONDERS.get(pantheon, {"name": "Wonder", "fx": {}, "text": ""})


## The wonders of a war, {territory: pantheon}: one per pantheon, in the land of its first player (by
## `players` order): the territory of their largest region with the most of their own neighbours, not a
## holy site.
static func place(state: MatchState, sites: Dictionary) -> Dictionary:
	var out := {}
	var done := {}
	for p in state.players:
		if done.has(p.pantheon):
			continue
		done[p.pantheon] = true
		var best := -1
		var best_score := -1
		for t in state.largest_region_cells(p.index):
			if sites.has(t) or out.has(t):
				continue
			var score := 0
			for nb in state.map.neighbors(t):
				if state.owners[nb] == p.index:
					score += 1
			if score > best_score or (score == best_score and t < best):
				best_score = score
				best = t
		if best >= 0:
			out[best] = p.pantheon
	return out
