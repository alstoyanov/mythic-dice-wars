class_name RealmMap
extends RefCounted
## The land of one match: a grid of cells, grouped into territories. The rules only care about which
## territories touch. Cells that belong to no territory are sky / sea (-1).
##
## Two kinds of grid (GRID_SQUARE, GRID_HEX), both stored as size x size cells:
##  * square: 4 neighbours, drawn as isometric diamonds;
##  * hex: flat-topped hexagons in columns, every odd column shifted half a cell down ("odd-q"),
##    6 neighbours, drawn from the same slanted camera (squashed by HEX_SQUASH).


class Territory extends RefCounted:
	var id: int
	var cells: Array[Vector2i] = []
	var neighbors: PackedInt32Array = PackedInt32Array()
	## The cell the dice stand on: the one deepest inside the territory.
	var center: Vector2i
	## 0..2: the territory is drawn raised by this many steps (looks only, no rules).
	var elevation: int = 0


const GRID_SQUARE := "square"
const GRID_HEX := "hex"
## How much the hexagons are flattened by the slanted camera (1 = seen from straight above).
const HEX_SQUASH := 0.62

var grid: String = GRID_SQUARE
var size: int = 0  ## The grid is size x size cells.
var cell_territory: PackedInt32Array = PackedInt32Array()
var territories: Array[Territory] = []

## Obstacles (the designed realms of the campaigns, docs/CAMPAIGNS.md §4): cells of land that belong to no
## territory, so the territories on either side do not touch. Per cell an index into OBSTACLES (0 = none);
## empty on a random realm.
const OBSTACLES: Array[String] = ["", "mountains", "river", "swamp", "canyon", "forest", "lava", "dunes"]
## How a board file writes each obstacle's cells (to_dict): two characters, like a territory's number.
const OBSTACLE_CODES: Array[String] = ["", "^^", "~~", "%%", "vv", "TT", "**", "::"]
var cell_obstacle: PackedByteArray = PackedByteArray()

const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
## Hex neighbours in the order: lower right, upper right, up, upper left, lower left, down.
const HEX_DIRS_EVEN: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(0, 1)]
const HEX_DIRS_ODD: Array[Vector2i] = [Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]


## The cells next to `c` (they may be outside the grid): 4 on a square grid (in DIRS order), 6 on a
## hex grid (in HEX_DIRS order).
static func cell_neighbors_of(grid_kind: String, c: Vector2i) -> Array[Vector2i]:
	var dirs: Array[Vector2i] = DIRS
	if grid_kind == GRID_HEX:
		dirs = HEX_DIRS_ODD if c.x & 1 else HEX_DIRS_EVEN
	var out: Array[Vector2i] = []
	for d in dirs:
		out.append(c + d)
	return out


func cell_neighbors(c: Vector2i) -> Array[Vector2i]:
	return cell_neighbors_of(grid, c)


## Where a cell lies on screen, in units where one cell covers cell_area() (the generator's island
## outline; RealmView scales the same layout).
static func layout_pos(grid_kind: String, c: Vector2i) -> Vector2:
	if grid_kind == GRID_HEX:
		return Vector2(c.x * 1.5, (c.y + 0.5 * (c.x & 1)) * sqrt(3.0) * HEX_SQUASH)
	return Vector2(c.x - c.y, (c.x + c.y) / 2.0)


static func cell_area(grid_kind: String) -> float:
	return 1.5 * sqrt(3.0) * HEX_SQUASH if grid_kind == GRID_HEX else 1.0


func count() -> int:
	return territories.size()


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < size and c.y < size


## The territory of a cell, -1 for sky / sea or outside the grid.
func territory_at(c: Vector2i) -> int:
	if not in_bounds(c):
		return -1
	return cell_territory[c.y * size + c.x]


## The obstacle on a cell ("" for none: a territory, the sea, outside the grid).
func obstacle_at(c: Vector2i) -> String:
	if not in_bounds(c) or cell_obstacle.is_empty():
		return ""
	return OBSTACLES[cell_obstacle[c.y * size + c.x]]


func are_adjacent(a: int, b: int) -> bool:
	return territories[a].neighbors.has(b)


func neighbors(t: int) -> PackedInt32Array:
	return territories[t].neighbors


## Fills in neighbours and centres from the cells (MapGenerator calls it once the cells are dealt).
func finish() -> void:
	for t in territories:
		t.neighbors = PackedInt32Array()
	for t in territories:
		var seen := {}
		for c in t.cells:
			for n in cell_neighbors(c):
				var other := territory_at(n)
				if other >= 0 and other != t.id and not seen.has(other):
					seen[other] = true
					t.neighbors.append(other)
		t.neighbors.sort()
		t.center = _deepest_cell(t)


## How strongly compact() evens out the territories' sizes against shortening their borders.
const COMPACT_BALANCE := 0.08


## Makes the territories rounder (MECHANICS.md §3.2): border cells pass from one territory to a neighbour
## while that shortens the borders between territories or evens out their sizes (each move lowers
## "border edges + COMPACT_BALANCE × the sum of the squared sizes", so it settles). A territory stays in one
## piece and keeps at least half the average size; those in `fixed` (the sacred grounds) are left as they
## are. Changes who touches whom only along the way; call finish() after. Deterministic.
func compact(fixed: Dictionary = {}) -> void:
	var total := 0
	var n := 0
	for t in territories:
		if not fixed.has(t.id):
			total += t.cells.size()
			n += 1
	if n < 2:
		return
	var min_cells := maxi(4, int(total / float(n) * 0.5))
	for pass_i in 40:
		var moved := 0
		for t in territories:
			if fixed.has(t.id):
				continue
			for c: Vector2i in t.cells.duplicate():
				if t.cells.size() <= min_cells:
					break
				var own := 0
				var across := {}  # neighbouring territory -> sides of `c` on it
				for nb in cell_neighbors(c):
					var o := territory_at(nb)
					if o == t.id:
						own += 1
					elif o >= 0 and not fixed.has(o):
						across[o] = across.get(o, 0) + 1
				var best := -1
				var best_change := -0.01
				for o: int in across:
					var change: float = own - across[o] + COMPACT_BALANCE * (2.0 * (territories[o].cells.size() - t.cells.size()) + 2.0)
					if change < best_change:
						best_change = change
						best = o
				if best >= 0 and _connected_without(t, c):
					t.cells.erase(c)
					territories[best].cells.append(c)
					cell_territory[c.y * size + c.x] = best
					moved += 1
		if moved == 0:
			break


## Would territory `t` still be one piece without cell `without`?
func _connected_without(t: Territory, without: Vector2i) -> bool:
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
		for nb in cell_neighbors(c):
			if nb != without and not seen.has(nb) and territory_at(nb) == t.id:
				seen[nb] = true
				queue.append(nb)
	return seen.size() == t.cells.size() - 1


## The cell farthest (in steps) from the territory's edge; ties go to the one nearest the middle.
func _deepest_cell(t: Territory) -> Vector2i:
	var dist := {}
	var queue: Array[Vector2i] = []
	for c in t.cells:
		for n in cell_neighbors(c):
			if territory_at(n) != t.id:
				dist[c] = 0
				queue.append(c)
				break
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		for n in cell_neighbors(c):
			if territory_at(n) == t.id and not dist.has(n):
				dist[n] = dist[c] + 1
				queue.append(n)
	var mid := Vector2.ZERO
	for c in t.cells:
		mid += layout_pos(grid, c)
	mid /= float(t.cells.size())
	var best := t.cells[0]
	var best_score := -INF
	for c in t.cells:
		var score: float = dist.get(c, 0) * 10.0 - layout_pos(grid, c).distance_to(mid)
		if score > best_score:
			best_score = score
			best = c
	return best


# --- Board files ------------------------------------------------------------------------------

## The realm as a board file (campaigns/maps/*.json): {grid, size, territories, elevation (per
## territory), rows}. Each row has two characters per cell: the territory's number ("07"), ".." for the
## sea, or an obstacle's code (OBSTACLE_CODES: "^^" mountains, "~~" river, "%%" swamp, "vv" canyon, "TT"
## forest, "**" lava, "::" dunes). Up to 100 territories.
func to_dict() -> Dictionary:
	var rows: Array[String] = []
	for y in size:
		var row := ""
		for x in size:
			var c := Vector2i(x, y)
			var t := territory_at(c)
			if t >= 0:
				row += "%02d" % t
			elif obstacle_at(c) != "":
				row += OBSTACLE_CODES[cell_obstacle[y * size + x]]
			else:
				row += ".."
		rows.append(row)
	var elevation: Array[int] = []
	for t in territories:
		elevation.append(t.elevation)
	return {"grid": grid, "size": size, "territories": count(), "elevation": elevation, "rows": rows}


## A realm from a board file (to_dict); null if the file is broken.
static func from_dict(d: Dictionary) -> RealmMap:
	var m := RealmMap.new()
	m.grid = GRID_HEX if str(d.get("grid", "")) == GRID_HEX else GRID_SQUARE
	m.size = int(d.get("size", 0))
	var rows: Array = d.get("rows", [])
	var elevation: Array = d.get("elevation", [])
	if m.size <= 0 or rows.size() != m.size:
		return null
	m.cell_territory.resize(m.size * m.size)
	m.cell_territory.fill(-1)
	m.cell_obstacle.resize(m.size * m.size)
	m.cell_obstacle.fill(0)
	for i in elevation.size():
		var t := Territory.new()
		t.id = i
		t.elevation = int(elevation[i])
		m.territories.append(t)
	for y in m.size:
		var row := str(rows[y])
		if row.length() != 2 * m.size:
			return null
		for x in m.size:
			var code := row.substr(2 * x, 2)
			if code == "..":
				continue
			var k := OBSTACLE_CODES.find(code)
			if k > 0:
				m.cell_obstacle[y * m.size + x] = k
			elif code.is_valid_int() and int(code) < m.territories.size():
				m.cell_territory[y * m.size + x] = int(code)
				m.territories[int(code)].cells.append(Vector2i(x, y))
			else:
				return null
	for t in m.territories:
		if t.cells.is_empty():
			return null
	m.finish()
	return m
