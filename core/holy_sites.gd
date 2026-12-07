class_name HolySites
extends RefCounted
## Holy sites (docs/MECHANICS.md §3): sacred grounds where a site may be built. Every player starts with
## one Temple ground in their own land, with nothing on it: whoever holds a ground may build its Temple for
## favour (MatchState.build); taking the land razes the Temple, and its new holder may build their own.
## Under fog of war the most central territory holds the Oracle, the only one on the map: it stands from
## the start, is never razed and serves whoever holds its land. The rules
## are read by MatchState (reinforcement_preview, can_see); here are the kinds, their names in every
## realm and where the grounds go.

const TEMPLE := "temple"
const ORACLE := "oracle"

const TEMPLE_REINFORCE := 2  ## reinforcement dice per Temple standing
## The favour it costs to build each site.
const BUILD_COST := {TEMPLE: 6}
## The sites that stand from the start and are never razed (they change hands with their land).
const STANDING := {ORACLE: true}

const RULES := {
	TEMPLE: "+%d reinforcement dice every turn" % TEMPLE_REINFORCE,
	ORACLE: "its holder sees the whole map",
}

## The Temple's emblem in the realms' rows of five (docs/art_prompts/11: assets/sites/<realm>/1.png) and its
## building (art prompts 16: assets/buildings/<realm>/1.png). The Oracle is one
## on every map: one emblem (the all-seeing eye) and one building (the white tower of Delphi).
const TEMPLE_EMBLEM := 1
const TEMPLE_BUILDING := 1
const ORACLE_EMBLEM := "res://assets/sites/oracle.png"
const ORACLE_BUILDING := "res://assets/buildings/oracle.png"

const KIND_NAMES := {TEMPLE: "Temple", ORACLE: "Oracle"}

## Each kind's name in each realm (the map's look), MECHANICS.md §3.3.
const NAMES := {
	"greek": {TEMPLE: "Temple of Olympian Zeus"},
	"norse": {TEMPLE: "The Hof of Uppsala"},
	"egyptian": {TEMPLE: "Karnak"},
	"mesopotamian": {TEMPLE: "The Eanna of Uruk"},
	"indian": {TEMPLE: "Amaravati, Indra's City"},
	"chinese": {TEMPLE: "The Altar of Heaven"},
	"mayan": {TEMPLE: "The Temple of the Feathered Serpent"},
	"yoruba": {TEMPLE: "The Shrine of Obatala"},
	"polynesian": {TEMPLE: "The Marae of Tāne"},
}


## A site's name in a realm ("Karnak"); "The Oracle" on every map.
static func site_name(kind: String, realm_id: String) -> String:
	if kind == ORACLE:
		return TranslationServer.translate("The Oracle")
	return TranslationServer.translate(NAMES.get(realm_id, {}).get(kind, KIND_NAMES.get(kind, kind)))


## A site's emblem picture (the territory card, the Build button).
static func emblem_path(kind: String, realm_id: String) -> String:
	if kind == ORACLE:
		return ORACLE_EMBLEM
	return "res://assets/sites/%s/%d.png" % [realm_id if NAMES.has(realm_id) else "greek", TEMPLE_EMBLEM]


## A site's building picture on the map.
static func building_path(kind: String, realm_id: String) -> String:
	if kind == ORACLE:
		return ORACLE_BUILDING
	return "res://assets/buildings/%s/%d.png" % [realm_id, TEMPLE_BUILDING]


## The Oracle's ground, {territory: ORACLE}: the territory nearest the island's middle.
static func oracle_ground(m: RealmMap) -> Dictionary:
	var centres: Array[Vector2] = []
	var mid := Vector2.ZERO
	for t in m.territories:
		var p := RealmMap.layout_pos(m.grid, t.center)
		centres.append(p)
		mid += p
	mid /= float(m.count())
	var best := 0
	for t in m.count():
		if centres[t].distance_squared_to(mid) < centres[best].distance_squared_to(mid):
			best = t
	return {best: ORACLE}


## The Temple grounds, {territory: TEMPLE}: one in each player's land, after the deal, inside their
## largest region (the territory with the most of their own neighbours, kept apart from the other special
## territories in `taken`, the Oracle's ground). Deterministic.
static func temple_grounds(state: MatchState, taken: Dictionary) -> Dictionary:
	var out := {}
	for p in state.players:
		var best := -1
		var best_score := -INF
		for t in state.largest_region_cells(p.index):
			if taken.has(t) or out.has(t):
				continue
			var score := 0.0
			for nb in state.map.neighbors(t):
				if state.owners[nb] == p.index:
					score += 10.0
				if taken.has(nb) or out.has(nb):
					score -= 15.0
			if score > best_score or (score == best_score and t < best):
				best_score = score
				best = t
		if best >= 0:
			out[best] = TEMPLE
	return out


## The fixed shapes of the sacred grounds (MECHANICS.md §3.2), drawn on the map's layout (RealmMap.layout_pos,
## where a cell is 2 units wide), twice as wide as deep: an oval, a lozenge, a cushion. A Temple ground takes
## one of the three, the Oracle's the oval. Each is GROUND_SIZE average territories large.
const SHAPES: Array[String] = ["oval", "lozenge", "cushion"]
const GROUND_SIZE := 1.6
## Where the building and the dice stack stand on a ground, from the middle of its shape (layout units): the
## Temple a little left of the middle, its dice to its right, far enough that the picture (two cells wide)
## never covers them; the Oracle's tower in the middle, its dice beside it. Both stand a little to the front
## (+y), so the picture rises over the ground's own empty land behind it, not over a neighbour's dice, and
## the building's mass (above its foot) looks centred.
const BUILDING_AT := {TEMPLE: Vector2(-1.3, 0.8), ORACLE: Vector2(0.0, 0.8)}
const STACK_AT := {TEMPLE: Vector2(1.95, 1.05), ORACLE: Vector2(2.75, 1.05)}
## A neighbour giving up cells to a ground keeps at least this many.
const MIN_CELLS := 6


## Is `p` (layout units, from the shape's middle) inside `shape` of half depth `a` (half width 2a)?
static func in_shape(shape: String, p: Vector2, a: float) -> bool:
	var x := p.x / (2.0 * a)
	var y := p.y / a
	match shape:
		"lozenge":
			return absf(x) + absf(y) <= 1.0
		"cushion":
			return x * x * x * x + y * y * y * y <= 1.0
	return x * x + y * y <= 1.0


## The half depth of `shape` covering `area` (layout units squared).
static func shape_half(shape: String, area: float) -> float:
	match shape:
		"lozenge":
			return sqrt(area / 4.0)
		"cushion":
			return sqrt(area / 7.42)
	return sqrt(area / (2.0 * PI))


## The shape of sacred ground `t` (deterministic: the Temple grounds take turns through SHAPES).
static func shape_of(state: MatchState, t: int) -> String:
	if state.sites.get(t, "") == ORACLE:
		return "oval"
	var temples: Array = state.sites.keys().filter(func(g: int) -> bool: return state.sites[g] == TEMPLE)
	temples.sort()
	return SHAPES[temples.find(t) % SHAPES.size()]


## Gives every sacred ground of `state` its fixed shape (MECHANICS.md §3.2): the Oracle's centred on the
## island's middle, each Temple ground where its shape best fits around one of its own cells. A ground
## takes the cells inside its shape from the territories around it (each keeps MIN_CELLS and stays in one
## piece; a ground already shaped gives none), and hands its cells outside the shape to its neighbours.
## The middles go to state.ground_centres (the map's buildings and stacks stand by them). Changes the
## realm's cells and so perhaps who touches whom. Deterministic.
static func shape_grounds(state: MatchState) -> void:
	var m := state.map
	if state.sites.is_empty():
		return
	var cells_total := 0
	for terr in m.territories:
		cells_total += terr.cells.size()
	var area := float(cells_total) / m.count() * RealmMap.cell_area(m.grid) * GROUND_SIZE
	var land: Array = []  # [cell, layout position]
	var middle := Vector2.ZERO
	for terr in m.territories:
		for c in terr.cells:
			var pos := RealmMap.layout_pos(m.grid, c)
			land.append([c, pos])
			middle += pos
	middle /= float(land.size())
	var order: Array = state.sites.keys()
	order.sort_custom(func(a: int, b: int) -> bool:
		return (state.sites[a] == ORACLE and state.sites[b] != ORACLE) or (state.sites[a] == state.sites[b] and a < b))
	var done := {}
	for t: int in order:
		var kind: String = state.sites[t]
		var shape := shape_of(state, t)
		var a := shape_half(shape, area)
		var tries: Array = []  # [score, middle]
		for c in m.territories[t].cells:  # the middle: on one of the ground's cells, where the shape fits best
			var centre := RealmMap.layout_pos(m.grid, c)
			var score := 0.0
			for cp: Array in land:
				var d: Vector2 = cp[1] - centre
				if absf(d.x) > 2.0 * a + 1.0 or absf(d.y) > a + 1.0 or not in_shape(shape, d, a):
					continue
				var o := m.territory_at(cp[0])
				var free := o == t or not done.has(o)
				var core := d.distance_to(BUILDING_AT[kind]) < 1.6 or d.distance_to(STACK_AT[kind]) < 1.2
				score += (1.0 if free else -1.0) * (8.0 if core else 1.0)
			score -= centre.distance_to(middle) * (20.0 if kind == ORACLE else 0.0)
			tries.append([score, centre])
		tries.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		# The best middle whose building and dice spots end up on the ground (a neighbour may not give up
		# a cell there); else the best one.
		var before := _snapshot(m)
		for i in mini(tries.size(), 6):
			if i > 0:
				_restore(m, before)
			var centre: Vector2 = tries[i][1]
			_take_shape(m, t, shape, centre, a, done)
			state.ground_centres[t] = centre
			if _cell_owner_near(m, land, centre + BUILDING_AT[kind]) == t and _cell_owner_near(m, land, centre + STACK_AT[kind]) == t:
				break
			if i == mini(tries.size(), 6) - 1:  # none fits whole: the best
				_restore(m, before)
				_take_shape(m, t, shape, tries[0][1], a, done)
				state.ground_centres[t] = tries[0][1]
		done[t] = true
	m.finish()


## The territory whose cell is nearest layout point `p` (`land`: [cell, layout position] of every land cell).
static func _cell_owner_near(m: RealmMap, land: Array, p: Vector2) -> int:
	var best: Vector2i = land[0][0]
	var best_d := INF
	for cp: Array in land:
		var d: float = (cp[1] as Vector2).distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = cp[0]
	return m.territory_at(best)


## Which territory every cell belongs to, to undo a shape (_restore).
static func _snapshot(m: RealmMap) -> Array:
	var cells: Array = []
	for terr in m.territories:
		cells.append(terr.cells.duplicate())
	return [m.cell_territory.duplicate(), cells]


static func _restore(m: RealmMap, snap: Array) -> void:
	m.cell_territory = snap[0].duplicate()
	for i in m.territories.size():
		m.territories[i].cells.assign(snap[1][i])


## Makes territory `t` the cells inside `shape` around `centre` (see shape_grounds).
static func _take_shape(m: RealmMap, t: int, shape: String, centre: Vector2, a: float, done: Dictionary) -> void:
	var terr := m.territories[t]
	var inside := func(c: Vector2i) -> bool:
		return in_shape(shape, RealmMap.layout_pos(m.grid, c) - centre, a)
	# Grow: the cells inside the shape that touch the ground, nearest first, while any is taken.
	for guard in 200:
		var best := Vector2i(-1, -1)
		var best_d := INF
		for c in terr.cells:
			for n in m.cell_neighbors(c):
				var o := m.territory_at(n)
				if o < 0 or o == t or done.has(o) or not inside.call(n):
					continue
				var d := RealmMap.layout_pos(m.grid, n).distance_to(centre)
				if d < best_d and m.territories[o].cells.size() > MIN_CELLS and _stays_connected(m, m.territories[o], n):
					best_d = d
					best = n
		if best.x < 0:
			break
		_move_cell(m, best, t)
	# Shrink: the cells outside the shape go to a neighbour (the one they touch most), farthest first.
	for guard in 200:
		var best := Vector2i(-1, -1)
		var best_to := -1
		var best_d := -INF
		for c in terr.cells:
			if inside.call(c):
				continue
			var touching := {}
			for n in m.cell_neighbors(c):
				var o := m.territory_at(n)
				if o >= 0 and o != t and not done.has(o) and not m.territories[o].cells.is_empty():
					touching[o] = touching.get(o, 0) + 1
			if touching.is_empty():
				continue
			var d := RealmMap.layout_pos(m.grid, c).distance_to(centre)
			if d > best_d and _stays_connected(m, terr, c):
				best_d = d
				best = c
				best_to = -1
				for o: int in touching:
					if best_to < 0 or touching[o] > touching[best_to]:
						best_to = o
		if best.x < 0:
			break
		_move_cell(m, best, best_to)


static func _move_cell(m: RealmMap, c: Vector2i, to: int) -> void:
	var from := m.territories[m.territory_at(c)]
	from.cells.erase(c)
	m.territories[to].cells.append(c)
	m.cell_territory[c.y * m.size + c.x] = to


## Would territory `t` still be one piece without cell `without`?
static func _stays_connected(m: RealmMap, t: RealmMap.Territory, without: Vector2i) -> bool:
	var start := Vector2i(-1, -1)
	for c in t.cells:
		if c != without:
			start = c
			break
	if start.x < 0:
		return false
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for n in m.cell_neighbors(c):
			if n != without and not seen.has(n) and m.territory_at(n) == t.id:
				seen[n] = true
				queue.append(n)
	return seen.size() == t.cells.size() - 1
