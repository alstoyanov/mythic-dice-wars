class_name Omens
extends RefCounted
## Omens (docs/MECHANICS.md §4): every round one omen is drawn for everyone, for that round. An omen is
## an effect part (the same keys as the gods', see GodCatalog) given to every player by MatchState._parts.

## {id, name, weight, fx (effect keys), text}. `no_miracles` is the one key only an omen sets.
const OMENS: Array[Dictionary] = [
	{"id": "clear", "name": "Clear Skies", "weight": 3, "fx": {}, "text": "no omen this round"},
	{"id": "blood_moon", "name": "Blood Moon", "weight": 2, "fx": {"attack_bonus": 1}, "text": "+1 to every attack"},
	{"id": "still_earth", "name": "Still Earth", "weight": 2, "fx": {"defense_bonus": 1}, "text": "+1 to every defence"},
	{"id": "bountiful_year", "name": "Bountiful Year", "weight": 2, "fx": {"reinforce_bonus": 2}, "text": "+2 reinforcement dice"},
	{"id": "lean_year", "name": "Lean Year", "weight": 1, "fx": {"reinforce_bonus": -2}, "text": "−2 reinforcement dice"},
	{"id": "eclipse", "name": "Eclipse", "weight": 1, "fx": {"no_miracles": true}, "text": "no miracles this round"},
	{"id": "favourable_winds", "name": "Favourable Winds", "weight": 2, "fx": {"attack_wins_ties": true}, "text": "attacks win ties"},
	{"id": "harvest_moon", "name": "Harvest Moon", "weight": 2, "fx": {"defend_reward": 1}, "text": "a territory that holds gains 1 die"},
	{"id": "comet", "name": "Comet", "weight": 2, "fx": {"conquest_bonus": 1}, "text": "+1 die on the first territory conquered each turn"},
]


static func omen(id: String) -> Dictionary:
	for o in OMENS:
		if o["id"] == id:
			return o
	return {}


## The next omen, never the same as `last`, by weight.
static func draw(rng: RandomNumberGenerator, last: String) -> String:
	var total := 0
	for o in OMENS:
		if o["id"] != last:
			total += int(o["weight"])
	var roll := rng.randi_range(1, total)
	for o in OMENS:
		if o["id"] == last:
			continue
		roll -= int(o["weight"])
		if roll <= 0:
			return o["id"]
	return OMENS[0]["id"]
