class_name HolySites
extends RefCounted
## Holy sites (docs/MECHANICS.md §3): territories worth more than their dice. The rules are read by
## MatchState (reinforcement_preview, cap_of, attack_modifiers, targets_from, can_see); here are the
## kinds, their names in every realm and where they go on a random realm.

const TEMPLE := "temple"
const FORGE := "forge"
const SANCTUARY := "sanctuary"
const GATE := "gate"
const ORACLE := "oracle"
## The kinds dealt on every realm, shuffled and repeated (the Oracle only under fog, once).
const KINDS: Array[String] = [TEMPLE, SANCTUARY, FORGE, GATE]

const TEMPLE_REINFORCE := 2  ## reinforcement dice per Temple held
const FORGE_CAP := 1  ## more dice a stack holds inside a Forge's aura
const SANCTUARY_DEFENSE := 1  ## defence inside a Sanctuary's aura
const GATE_REACH := 2  ## steps a Gate's attack may cross
const TERRITORIES_PER_SITE := 7.0

const RULES := {
	TEMPLE: "+%d reinforcement dice every turn" % TEMPLE_REINFORCE,
	FORGE: "this land and its holder's lands next to it hold %d more die" % FORGE_CAP,
	SANCTUARY: "+%d defence on this land and its holder's lands next to it" % SANCTUARY_DEFENSE,
	GATE: "attacks may reach any territory up to %d steps away from here" % GATE_REACH,
	ORACLE: "its holder sees the whole map",
}

## The order of the kinds in their pictures (docs/art_prompts/11: assets/sites/<realm>/1.png … 5.png).
const ART_ORDER: Array[String] = [TEMPLE, FORGE, SANCTUARY, GATE, ORACLE]

const KIND_NAMES := {TEMPLE: "Temple", FORGE: "Forge", SANCTUARY: "Sanctuary", GATE: "Gate", ORACLE: "Oracle"}

## Each kind's name in each realm (the map's look), MECHANICS.md §3.3.
const NAMES := {
	"greek": {TEMPLE: "Temple of Olympian Zeus", FORGE: "Forge of Hephaestus", SANCTUARY: "The Acropolis",
		GATE: "The Gates of Olympus", ORACLE: "Delphi"},
	"norse": {TEMPLE: "The Hof of Uppsala", FORGE: "The Forges of Nidavellir", SANCTUARY: "Fensalir, Frigg's Hall",
		GATE: "Bifröst", ORACLE: "Mímir's Well"},
	"egyptian": {TEMPLE: "Karnak", FORGE: "The Workshops of Ptah", SANCTUARY: "Philae",
		GATE: "The Gate of the Horizon", ORACLE: "The Oracle of Siwa"},
	"mesopotamian": {TEMPLE: "The Eanna of Uruk", FORGE: "The Forge of Gibil", SANCTUARY: "The Ekur of Nippur",
		GATE: "The Ishtar Gate", ORACLE: "The Tablet of Destinies"},
	"indian": {TEMPLE: "Amaravati, Indra's City", FORGE: "The Forge of Vishvakarma", SANCTUARY: "The Ashram of the Sages",
		GATE: "Rama's Bridge", ORACLE: "The Divine Eye of Sanjaya"},
	"chinese": {TEMPLE: "The Altar of Heaven", FORGE: "The Forge of Ganjiang and Moye", SANCTUARY: "The Penglai Retreat",
		GATE: "The Dragon Gate", ORACLE: "The Oracle Bones"},
	"mayan": {TEMPLE: "The Temple of the Feathered Serpent", FORGE: "The Obsidian Workshop", SANCTUARY: "The Sacred Cenote",
		GATE: "The White Road", ORACLE: "The Codex of Itzamna"},
	"yoruba": {TEMPLE: "The Shrine of Obatala", FORGE: "Ogun's Forge", SANCTUARY: "The Osun Grove",
		GATE: "Èṣù's Crossroads", ORACLE: "The Ifá Board"},
	"polynesian": {TEMPLE: "The Marae of Tāne", FORGE: "The Fire of Mahuika", SANCTUARY: "The Place of Refuge",
		GATE: "The Waka Landing", ORACLE: "The Star Compass"},
}


## A site's name in a realm ("Delphi"); the kind's plain name if the realm has none.
static func site_name(kind: String, realm_id: String) -> String:
	return NAMES.get(realm_id, {}).get(kind, KIND_NAMES.get(kind, kind))


## How many sites (the Oracle not counted) a realm of `territories` gets.
static func count_for(territories: int) -> int:
	return maxi(1, roundi(territories / TERRITORIES_PER_SITE))


## The sites of a random realm, {territory: kind}: the Oracle (with `fog`) on the most central territory,
## the others spread apart (farthest-point sampling over the territories' centres, from `rng`). `preset`:
## sites already chosen (a campaign's, place_at); they count toward the number, and their kinds come
## first in the order.
static func place(m: RealmMap, rng: RandomNumberGenerator, fog: bool, preset: Dictionary = {}) -> Dictionary:
	var n := m.count()
	var centres: Array[Vector2] = []
	var mid := Vector2.ZERO
	for t in m.territories:
		var p := RealmMap.layout_pos(m.grid, t.center)
		centres.append(p)
		mid += p
	mid /= float(n)
	var out := preset.duplicate()
	var taken: Array[int] = []
	for t: int in preset:
		taken.append(t)
	if fog and not out.values().has(ORACLE):
		var best := 0
		for t in n:
			if centres[t].distance_squared_to(mid) < centres[best].distance_squared_to(mid):
				best = t
		out[best] = ORACLE
		taken.append(best)
	var kinds: Array = KINDS.duplicate()
	for i in range(kinds.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = tmp
	for kind in preset.values():  # a preset kind has had its turn
		if kinds.has(kind):
			kinds.erase(kind)
			kinds.append(kind)
	var placed := 0
	for kind in out.values():
		if kind != ORACLE:
			placed += 1
	var count := mini(count_for(n) - placed, n - taken.size())
	for k in maxi(0, count):
		var pick := -1
		if taken.is_empty():
			pick = rng.randi_range(0, n - 1)
		else:
			var best_d := -1.0
			for t in n:
				if taken.has(t):
					continue
				var d := INF
				for s in taken:
					d = minf(d, centres[t].distance_squared_to(centres[s]))
				d += rng.randf() * 0.01  # ties broken by the seed
				if d > best_d:
					best_d = d
					pick = t
		out[pick] = kinds[k % kinds.size()]
		taken.append(pick)
	return out


## Sites at chosen places (a campaign recipe: [{kind, at: [u, v]}], u and v from -1 to 1 across the
## island), each on the free territory nearest its point.
static func place_at(m: RealmMap, wanted: Array) -> Dictionary:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var centres: Array[Vector2] = []
	for t in m.territories:
		var p := RealmMap.layout_pos(m.grid, t.center)
		centres.append(p)
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var mid := (lo + hi) / 2.0
	var half := (hi - lo) / 2.0
	var out := {}
	for w: Dictionary in wanted:
		var at: Array = w["at"]
		var goal := mid + Vector2(float(at[0]) * half.x, float(at[1]) * half.y)
		var best := -1
		for t in m.count():
			if out.has(t):
				continue
			if best < 0 or centres[t].distance_squared_to(goal) < centres[best].distance_squared_to(goal):
				best = t
		if best >= 0:
			out[best] = str(w["kind"])
	return out


## After a random deal: swaps territories between players until none starts with more than its fair
## share of sites (⌈sites ÷ players⌉). `owners` is changed in place.
static func even_out(owners: PackedInt32Array, sites: Dictionary, players: int) -> void:
	if sites.is_empty() or players < 2:
		return
	var fair := ceili(float(sites.size()) / players)
	for guard in 200:
		var counts: Array[int] = []
		counts.resize(players)
		for t: int in sites:
			counts[owners[t]] += 1
		var rich := -1
		var poor := -1
		for p in players:
			if counts[p] > fair and rich < 0:
				rich = p
			if counts[p] < fair and (poor < 0 or counts[p] < counts[poor]):
				poor = p
		if rich < 0 or poor < 0:
			return
		var give := -1
		for t: int in sites:
			if owners[t] == rich:
				give = t
				break
		var take := -1
		for t in owners.size():
			if owners[t] == poor and not sites.has(t):
				take = t
				break
		if give < 0 or take < 0:
			return
		owners[give] = poor
		owners[take] = rich
