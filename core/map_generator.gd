class_name MapGenerator
extends RefCounted
## Makes a random realm: a single island of land (its outline seen from the slanted camera is a
## wobbly ellipse of the requested width : height) of square or hex cells, cut into territories of
## about equal size.
## Deterministic for a given seed.

## Cells per territory on average.
const CELLS_PER_TERRITORY := 22

const SIZES := {
	"small": 18,
	"medium": 28,
	"large": 40,
	"epic": 64,  # docs/MECHANICS.md §11; not online (ONLINE_SIZES), hidden by Mechanics.EPIC_AVAILABLE
}
## The sizes the online server knows.
const ONLINE_SIZES: Array[String] = ["small", "medium", "large"]


## The sizes offered in New War (Epic only while Mechanics.EPIC_AVAILABLE).
static func offered_sizes() -> Array[String]:
	var out: Array[String] = []
	for k: String in SIZES:
		if k != "epic" or Mechanics.EPIC_AVAILABLE:
			out.append(k)
	return out


## `territory_count`: how many territories; `aspect`: width / height of the island on screen
## (about 1.6 for a wide window, 0.8 for a phone held upright); `grid`: RealmMap.GRID_SQUARE or GRID_HEX.
static func generate(seed_value: int, territory_count: int, aspect: float = 1.6,
		grid: String = RealmMap.GRID_SQUARE) -> RealmMap:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var island := _island(rng, float(territory_count * CELLS_PER_TERRITORY), aspect, grid)
	var m: RealmMap = island["map"]
	var land: Dictionary = island["land"]

	var cells: Array[Vector2i] = []
	cells.assign(land.keys())
	cells.sort()  # dictionary order is insertion order, but be explicit: determinism matters
	var seeds := _spread_seeds(m, cells, territory_count, rng)
	for i in seeds.size():
		var t := RealmMap.Territory.new()
		t.id = i
		t.elevation = rng.randi_range(0, 2)
		m.territories.append(t)
	_grow(m, land, seeds, rng)
	m.finish()
	return m


## The island: a wobbly ellipse of about `land_target` cells. Returns {map (the grid, no territories yet),
## land (cell -> true: its largest connected piece), a, b (the ellipse's semi-axes across and down, in
## layout units, see RealmMap.layout_pos), middle (its centre)}.
static func _island(rng: RandomNumberGenerator, land_target: float, aspect: float, grid: String) -> Dictionary:
	aspect = clampf(aspect, 0.6, 2.4)
	var b := sqrt(land_target * RealmMap.cell_area(grid) / (PI * aspect))
	var a := aspect * b
	var n: int
	if grid == RealmMap.GRID_HEX:
		n = int(ceil(maxf(2.0 * a / 1.5, 2.0 * b / (sqrt(3.0) * RealmMap.HEX_SQUASH)) * 1.3)) + 3
	else:
		n = int(ceil(sqrt(a * a + 4.0 * b * b) * 1.3)) + 2
	var phases := [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]

	var m := RealmMap.new()
	m.grid = grid
	m.size = n
	m.cell_territory.resize(n * n)
	m.cell_territory.fill(-1)
	var middle := (RealmMap.layout_pos(grid, Vector2i(0, 0)) + RealmMap.layout_pos(grid, Vector2i(n - 1, n - 1))) / 2.0
	var land := {}
	for y in n:
		for x in n:
			var p := RealmMap.layout_pos(grid, Vector2i(x, y)) - middle
			var ang := atan2(p.y / b, p.x / a)
			var r := 1.0 + 0.14 * sin(3.0 * ang + phases[0]) + 0.08 * sin(5.0 * ang + phases[1]) \
				+ 0.05 * sin(9.0 * ang + phases[2]) + rng.randf_range(-0.04, 0.04)
			var d := sqrt((p.x / a) * (p.x / a) + (p.y / b) * (p.y / b))
			if d <= r:
				land[Vector2i(x, y)] = true
	return {"map": m, "land": _largest_component(m, land), "a": a, "b": b, "middle": middle}


# --- Designed realms (the campaigns, docs/CAMPAIGNS.md §4-5) -------------------------------------

## A piece of land cut off by obstacles that is smaller than this joins the obstacle; a larger one is a
## mistake in the design.
const POCKET_CELLS := 14
const MIN_TERRITORY_CELLS := 8


## A designed realm: an island like generate()'s with the recipe's `features` (obstacles) drawn into it,
## larger by the land they take, cut into `territory_count` territories that never cross an obstacle.
## Returns {"map": RealmMap (null on failure), "error": why it failed}. Deterministic for a seed; a
## failure can depend on the seed (a territory squeezed too small), so the baking tool tries others.
static func generate_designed(seed_value: int, territory_count: int, aspect: float, grid: String,
		features: Array) -> Dictionary:
	var target := float(territory_count * CELLS_PER_TERRITORY)
	var grow := 1.0
	for attempt in 8:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var island := _island(rng, target * grow, aspect, grid)
		var m: RealmMap = island["map"]
		var land: Dictionary = island["land"]
		var frame := [island["middle"], island["a"], island["b"]]
		var wobble := RandomNumberGenerator.new()
		wobble.seed = seed_value * 31 + 7
		var carved := {}  # cell -> obstacle kind (index into RealmMap.OBSTACLES)
		for i in features.size():
			var f: Dictionary = features[i]
			var kind := RealmMap.OBSTACLES.find(str(f.get("kind", "")))
			if kind <= 0:
				return {"map": null, "error": "feature %d: unknown kind %s" % [i, f.get("kind", "")]}
			var phase := [wobble.randf() * TAU, wobble.randf() * TAU, wobble.randf() * TAU]
			for c in _feature_cells(m, land, f, frame, phase, false):
				carved[c] = kind
			if f.has("path") or f.has("ring"):
				var leak := _leak(m, land, f, frame, phase)
				if leak != "":
					return {"map": null, "error": "feature %d (%s): %s" % [i, f["kind"], leak]}
		var rest := {}
		for c in land:
			if not carved.has(c):
				rest[c] = true
		var parts := _components(m, rest)
		if parts.is_empty():
			return {"map": null, "error": "no land left"}
		for i in range(1, parts.size()):
			if parts[i].size() >= POCKET_CELLS:
				return {"map": null, "error": "the obstacles cut off %d cells of land" % parts[i].size()}
			var kind := _kind_around(m, carved, parts[i])
			for c in parts[i]:
				carved[c] = kind
		var main := {}
		for c in parts[0]:
			main[c] = true
		if main.size() < target * 0.97:
			grow *= target / main.size() * 1.01
			continue
		m.cell_obstacle.resize(m.size * m.size)
		m.cell_obstacle.fill(0)
		for c: Vector2i in carved:
			m.cell_obstacle[c.y * m.size + c.x] = carved[c]
		var cells: Array[Vector2i] = []
		cells.assign(main.keys())
		cells.sort()
		var seeds := _spread_seeds(m, cells, territory_count, rng)
		for i in seeds.size():
			var t := RealmMap.Territory.new()
			t.id = i
			t.elevation = rng.randi_range(0, 2)
			m.territories.append(t)
		_grow(m, main, seeds, rng)
		m.finish()
		for t in m.territories:
			if t.cells.size() < MIN_TERRITORY_CELLS:
				return {"map": null, "error": "territory %d has only %d cells" % [t.id, t.cells.size()]}
		return {"map": m, "error": ""}
	return {"map": null, "error": "the island did not reach its size"}


## A point of a recipe (u, v: -1..1 across and down the island) in layout units.
static func _at(frame: Array, uv: Array) -> Vector2:
	return frame[0] + Vector2(float(uv[0]) * frame[1], float(uv[1]) * frame[2])


## The cells of land a feature covers. `phase`: its wobble (three random phases). `closed`: the gaps
## filled too (for the leak check).
static func _feature_cells(m: RealmMap, land: Dictionary, f: Dictionary, frame: Array, phase: Array,
		closed: bool) -> Array[Vector2i]:
	var spacing := sqrt(RealmMap.cell_area(m.grid))
	var out: Array[Vector2i] = []
	if f.has("at"):  # a blob with an irregular edge
		var centre := _at(frame, f["at"])
		var radius := float(f.get("radius", 0.2)) * sqrt(frame[1] * frame[2])
		for c: Vector2i in land:
			var d := RealmMap.layout_pos(m.grid, c) - centre
			var ang := d.angle()
			var r := radius * (1.0 + 0.16 * sin(2.0 * ang + phase[0]) + 0.1 * sin(3.0 * ang + phase[1])
				+ 0.06 * sin(5.0 * ang + phase[2]))
			if d.length() <= r:
				out.append(c)
		out.sort()
		return out
	var line := _feature_line(f, frame, phase, spacing)
	var pts: PackedVector2Array = line[0]
	var along: PackedFloat32Array = line[1]
	var length: float = along[along.size() - 1]
	var half := maxf(float(f.get("width", 1.5 if f.get("kind") == "river" else 1.2)) * spacing / 2.0, 0.6 * spacing)
	var gap_half := float(f.get("gap", 2.0)) * spacing / 2.0
	var gaps: Array = f.get("gaps", [])
	var ring := f.has("ring")
	var inside := {}
	var dist := {}
	for c: Vector2i in land:
		var near := _nearest_on(pts, along, RealmMap.layout_pos(m.grid, c))
		if near[0] > half:
			continue
		dist[c] = near[0]
		var in_gap := false
		if not closed:
			for g in gaps:
				var dg := absf(near[1] - float(g) * length)
				if ring:
					dg = minf(dg, length - dg)
				if dg <= gap_half:
					in_gap = true
		if not in_gap:
			inside[c] = true
	if m.grid == RealmMap.GRID_SQUARE:
		# Close the line up where two of its cells touch only at a corner (a chain of beads, and not
		# the look of a river): add the side cell nearer the line.
		for c: Vector2i in inside.keys():
			for d in [Vector2i(1, 1), Vector2i(1, -1)]:
				var o: Vector2i = c + d
				var p := Vector2i(c.x + d.x, c.y)
				var q := Vector2i(c.x, c.y + d.y)
				if inside.has(o) and not inside.has(p) and not inside.has(q):
					var dp: float = _nearest_on(pts, along, RealmMap.layout_pos(m.grid, p))[0]
					var dq: float = _nearest_on(pts, along, RealmMap.layout_pos(m.grid, q))[0]
					var pick := p if dp <= dq else q
					if land.has(pick):
						inside[pick] = true
	out.assign(inside.keys())
	out.sort()
	return out


## The feature's line in layout units, wandering a little (seeded by `phase`): [points, distance along
## the line at each point].
static func _feature_line(f: Dictionary, frame: Array, phase: Array, spacing: float) -> Array:
	var base := PackedVector2Array()
	var ring := f.has("ring")
	if ring:
		var r: Array = f["ring"]
		var centre := _at(frame, [r[0], r[1]])
		for i in 49:
			var ang := TAU * i / 48.0
			base.append(centre + Vector2(cos(ang) * float(r[2]) * frame[1], sin(ang) * float(r[2]) * frame[2]))
	else:
		for p in f["path"]:
			base.append(_at(frame, p))
	# Every 1.5 cells a point, pushed sideways by a smooth wave (whole waves round a ring, so it closes).
	var dense := PackedVector2Array()
	for i in base.size() - 1:
		var steps := maxi(1, int(ceil(base[i].distance_to(base[i + 1]) / (1.5 * spacing))))
		for k in steps:
			dense.append(base[i].lerp(base[i + 1], float(k) / steps))
	dense.append(base[base.size() - 1])
	var total := 0.0
	for i in dense.size() - 1:
		total += dense[i].distance_to(dense[i + 1])
	var amp := float(f.get("wobble", 0.8)) * spacing
	var waves := maxf(1.0, round(total / (9.0 * spacing)))
	var pts := PackedVector2Array()
	var along := PackedFloat32Array()
	var run := 0.0
	for i in dense.size():
		if i > 0:
			run += dense[i - 1].distance_to(dense[i])
		var t := run / maxf(total, 0.001)
		var dir := (dense[mini(i + 1, dense.size() - 1)] - dense[maxi(i - 1, 0)]).normalized()
		var side := Vector2(-dir.y, dir.x)
		var w := sin(TAU * waves * t + phase[0]) * 0.7 + sin(TAU * (waves * 2.0 + 1.0) * t + phase[1]) * 0.3
		if not ring:
			w *= minf(1.0, minf(t, 1.0 - t) * 6.0)  # the ends stay where they were put
		pts.append(dense[i] + side * w * amp)
	for i in pts.size():
		along.append(0.0 if i == 0 else along[i - 1] + pts[i - 1].distance_to(pts[i]))
	return [pts, along]


## [distance from `p` to the line, distance along the line of its nearest point].
static func _nearest_on(pts: PackedVector2Array, along: PackedFloat32Array, p: Vector2) -> Array:
	var best := INF
	var at := 0.0
	for i in pts.size() - 1:
		var a := pts[i]
		var ab := pts[i + 1] - a
		var k := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var d := p.distance_to(a + ab * k)
		if d < best:
			best = d
			at = along[i] + k * ab.length()
	return [best, at]


## "" if the feature's line, with its gaps filled, really divides the land where it crosses the island
## (a ring, or a line from coast to coast); else why not: the land leaks between its cells.
static func _leak(m: RealmMap, land: Dictionary, f: Dictionary, frame: Array, phase: Array) -> String:
	if f.has("path"):
		var ends: Array = [f["path"][0], f["path"][f["path"].size() - 1]]
		for e in ends:
			if Vector2(float(e[0]), float(e[1])).length() < 1.3:
				return ""  # it ends inland: it is meant to be walked round
	var wall := {}
	for c in _feature_cells(m, land, f, frame, phase, true):
		wall[c] = true
	var rest := {}
	for c in land:
		if not wall.has(c):
			rest[c] = true
	var big := 0
	for part in _components(m, rest):
		if part.size() >= POCKET_CELLS:
			big += 1
	return "" if big >= 2 else "it does not divide the land (it leaks, or misses the island)"


## The connected pieces of `cells`, largest first (deterministic).
static func _components(m: RealmMap, cells: Dictionary) -> Array:
	var parts: Array = []
	var seen := {}
	var keys: Array = cells.keys()
	keys.sort()
	for start in keys:
		if seen.has(start):
			continue
		var part: Array[Vector2i] = []
		var stack: Array[Vector2i] = [start]
		seen[start] = true
		while not stack.is_empty():
			var c: Vector2i = stack.pop_back()
			part.append(c)
			for nb in m.cell_neighbors(c):
				if cells.has(nb) and not seen.has(nb):
					seen[nb] = true
					stack.append(nb)
		part.sort()
		parts.append(part)
	parts.sort_custom(func(p: Array, q: Array) -> bool: return p.size() > q.size() or (p.size() == q.size() and p[0] < q[0]))
	return parts


## The obstacle most of a cut-off piece's neighbours belong to.
static func _kind_around(m: RealmMap, carved: Dictionary, part: Array) -> int:
	var votes := {}
	for c: Vector2i in part:
		for nb in m.cell_neighbors(c):
			if carved.has(nb):
				votes[carved[nb]] = votes.get(carved[nb], 0) + 1
	var best := 1
	var most := -1
	for k in votes:
		if votes[k] > most or (votes[k] == most and k < best):
			most = votes[k]
			best = k
	return best


static func _largest_component(m: RealmMap, land: Dictionary) -> Dictionary:
	var best := {}
	var seen := {}
	var keys: Array = land.keys()
	keys.sort()
	for start in keys:
		if seen.has(start):
			continue
		var part := {}
		var stack: Array[Vector2i] = [start]
		seen[start] = true
		while not stack.is_empty():
			var cell: Vector2i = stack.pop_back()
			part[cell] = true
			for nb in m.cell_neighbors(cell):
				if land.has(nb) and not seen.has(nb):
					seen[nb] = true
					stack.append(nb)
		if part.size() > best.size():
			best = part
	return best


## Seeds far apart from each other (each next one picked among the five cells farthest from the seeds
## so far, so maps differ).
static func _spread_seeds(m: RealmMap, cells: Array[Vector2i], count: int, rng: RandomNumberGenerator) -> Array[Vector2i]:
	var seeds: Array[Vector2i] = [cells[rng.randi_range(0, cells.size() - 1)]]
	var nearest := PackedFloat32Array()
	nearest.resize(cells.size())
	nearest.fill(INF)
	while seeds.size() < mini(count, cells.size()):
		var last := seeds[seeds.size() - 1]
		var ranked: Array = []
		for i in cells.size():
			nearest[i] = minf(nearest[i], RealmMap.layout_pos(m.grid, cells[i]).distance_squared_to(RealmMap.layout_pos(m.grid, last)))
			ranked.append([nearest[i], i])
		ranked.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0])
		var pick: int = ranked[rng.randi_range(0, mini(4, ranked.size() - 1))][1]
		seeds.append(cells[pick])
	return seeds


## Territories grow from their seeds one cell at a time; the smallest usually grows next, so they end
## up about the same size, but now and then a random one does, so the shapes are irregular.
static func _grow(m: RealmMap, land: Dictionary, seeds: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	var frontier: Array = []
	for i in seeds.size():
		m.cell_territory[seeds[i].y * m.size + seeds[i].x] = i
		m.territories[i].cells.append(seeds[i])
		frontier.append(_open_neighbors(m, land, seeds[i]))
	var growing: Array[int] = []
	for i in seeds.size():
		growing.append(i)
	while not growing.is_empty():
		var pick: int
		if rng.randf() < 0.7:
			pick = growing[0]
			for i in growing:
				if m.territories[i].cells.size() < m.territories[pick].cells.size():
					pick = i
		else:
			pick = growing[rng.randi_range(0, growing.size() - 1)]
		var options: Array = frontier[pick]
		var claimed := false
		while not options.is_empty() and not claimed:
			var cell: Vector2i = options.pop_at(rng.randi_range(0, options.size() - 1))
			if m.cell_territory[cell.y * m.size + cell.x] != -1:
				continue
			m.cell_territory[cell.y * m.size + cell.x] = pick
			m.territories[pick].cells.append(cell)
			options.append_array(_open_neighbors(m, land, cell))
			claimed = true
		if not claimed:
			growing.erase(pick)


static func _open_neighbors(m: RealmMap, land: Dictionary, cell: Vector2i) -> Array:
	var out: Array = []
	for nb in m.cell_neighbors(cell):
		if land.has(nb) and m.cell_territory[nb.y * m.size + nb.x] == -1:
			out.append(nb)
	return out
