class_name Forge
extends RefCounted
## Forged dice (docs/MECHANICS.md §9): once a turn, for favour, one die of a stack becomes a champion
## die with its own faces. Champion dice (a hero or a forged die) are kept by MatchState (champion_at).

const BRONZE := "bronze"
const FURY := "fury"
const HERO := "hero"  ## the hero's champion die (a d6; its level is a bonus, see Heroes)

const KINDS: Array[String] = [BRONZE, FURY]
const COST := 3
const COST_WITH_FORGE := 2  ## while holding a Forge site

## The faces of each forged die.
const FACES := {
	BRONZE: [3, 4, 4, 5, 5, 6],
	FURY: [1, 1, 1, 8, 8, 8],
}
const NAMES := {BRONZE: "Bronze die", FURY: "Fury die", HERO: "Hero"}
const TEXT := {
	BRONZE: "faces 3 4 4 5 5 6: steady",
	FURY: "faces 1 1 1 8 8 8: wild, for long shots",
}


static func roll(kind: String, rng: RandomNumberGenerator) -> int:
	var faces: Array = FACES[kind]
	return int(faces[rng.randi_range(0, faces.size() - 1)])


static func is_forged(kind: String) -> bool:
	return FACES.has(kind)
