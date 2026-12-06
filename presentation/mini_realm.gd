class_name MiniRealm
extends Control
## A small drawn island for New War's pictures: territories in the players' colours on square or hex cells,
## with the realm's cliffs below. Not a real map (MapGenerator takes far too long for a screen of them): a
## wobbly island of `territories` regions of about `cells_per` cells each, the same every time for a seed.
## With `fog`, only player 0's lands and their neighbours show; the rest is grey mist.

var grid: String
var territories: int
var cells_per: int
var players: int
var fog: bool
var seed_value: int

var _pos: Array[Vector2] = []  ## each cell's centre, in layout units (RealmMap.layout_pos)
var _terr := PackedInt32Array()  ## each cell's territory
var _at: Dictionary = {}  ## a cell's centre, rounded (_key) -> its index
var _owner := PackedInt32Array()  ## each territory's player
var _seen := PackedByteArray()  ## each territory: shown under the fog
var _bounds := Rect2()
var _corners := PackedVector2Array()  ## one cell's outline around its centre


func _init(grid_kind: String, territory_count: int, per: int = 6, with_fog: bool = false, seed_number: int = 1,
		player_count: int = 4) -> void:
	grid = grid_kind
	territories = territory_count
	cells_per = per
	fog = with_fog
	seed_value = seed_number
	players = player_count
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


## Draws the same island again on other cells (the Board choice changed).
func set_grid(grid_kind: String) -> void:
	if grid_kind == grid:
		return
	grid = grid_kind
	_pos.clear()
	_terr = PackedInt32Array()
	_at.clear()
	_owner = PackedInt32Array()
	_seen = PackedByteArray()
	_corners = PackedVector2Array()
	_build()
	queue_redraw()


static func _key(p: Vector2) -> Vector2i:
	return Vector2i(roundi(p.x * 4.0), roundi(p.y * 4.0))


func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	if grid == RealmMap.GRID_HEX:
		for i in 6:
			var a := TAU * i / 6.0
			_corners.append(Vector2(cos(a), sin(a) * RealmMap.HEX_SQUASH))
	else:
		_corners = PackedVector2Array([Vector2(0, -0.5), Vector2(1, 0), Vector2(0, 0.5), Vector2(-1, 0)])
	# The island: a wobbly ellipse of about the cells wanted.
	var aspect := 1.45
	var b := sqrt(territories * cells_per * RealmMap.cell_area(grid) / (PI * aspect))
	var a := aspect * b
	var phase1 := rng.randf() * TAU
	var phase2 := rng.randf() * TAU
	var reach := ceili(a + 2.0 * b) + 2
	var cells: Dictionary = {}  # Vector2i -> layout position
	for x in range(-reach, reach + 1):
		for y in range(-reach, reach + 1):
			var c := Vector2i(x, y)
			var p := RealmMap.layout_pos(grid, c)
			var e := Vector2(p.x / a, p.y / b)
			var wobble := 1.0 + 0.1 * sin(3.0 * e.angle() + phase1) + 0.06 * sin(5.0 * e.angle() + phase2)
			if e.length() <= wobble:
				cells[c] = p
	# Its largest piece: everything reached from the cell nearest the middle.
	var start := Vector2i.ZERO
	var best := INF
	for c: Vector2i in cells:
		if (cells[c] as Vector2).length() < best:
			best = (cells[c] as Vector2).length()
			start = c
	var index: Dictionary = {start: 0}
	var order: Array[Vector2i] = [start]
	var i := 0
	while i < order.size():
		for n in RealmMap.cell_neighbors_of(grid, order[i]):
			if cells.has(n) and not index.has(n):
				index[n] = order.size()
				order.append(n)
		i += 1
	for c in order:
		_pos.append(cells[c])
		_at[_key(cells[c])] = _pos.size() - 1
	# The territories: seeds spread apart, then grown a random cell at a time.
	_terr.resize(order.size())
	_terr.fill(-1)
	var count := mini(territories, order.size())
	var seeds: Array[int] = [rng.randi_range(0, order.size() - 1)]
	while seeds.size() < count:
		var far := -1
		var far_d := -1.0
		for k in order.size():
			var d := INF
			for s in seeds:
				d = minf(d, _pos[k].distance_squared_to(_pos[s]))
			d *= 1.0 + 0.3 * rng.randf()
			if d > far_d:
				far_d = d
				far = k
		seeds.append(far)
	var frontier: Array = []  # [cell index, territory]
	for t in seeds.size():
		_terr[seeds[t]] = t
		frontier.append([seeds[t], t])
	while not frontier.is_empty():
		var pick: int = rng.randi_range(0, frontier.size() - 1)
		var item: Array = frontier[pick]
		frontier[pick] = frontier[-1]
		frontier.pop_back()
		for n in RealmMap.cell_neighbors_of(grid, order[item[0]]):
			if index.has(n) and _terr[index[n]] == -1:
				_terr[index[n]] = item[1]
				frontier.append([index[n], item[1]])
	# The owners: dealt evenly, at random.
	_owner.resize(count)
	var deal: Array = []
	for t in count:
		deal.append(t % maxi(1, players))
	for k in range(deal.size() - 1, 0, -1):
		var j := rng.randi_range(0, k)
		var tmp: Variant = deal[k]
		deal[k] = deal[j]
		deal[j] = tmp
	for t in count:
		_owner[t] = deal[t]
	if fog:  # player 0 holds two lands side by side, so most of the island is under the mist
		for t in count:
			if _owner[t] == 0:
				_owner[t] = 1 + t % maxi(1, players - 1)
		var home := _terr[seeds[0]]
		_owner[home] = 0
		var other := -1
		for k in _pos.size():
			if _terr[k] == home and other < 0:
				for n in _neighbours(k):
					if _terr[n] != home:
						other = _terr[n]
						break
		if other >= 0:
			_owner[other] = 0
	# Under the fog: player 0's lands and their neighbours.
	_seen.resize(count)
	_seen.fill(0 if fog else 1)
	if fog:
		for k in _pos.size():
			if _owner[_terr[k]] != 0:
				continue
			_seen[_terr[k]] = 1
			for n in _neighbours(k):
				_seen[_terr[n]] = 1
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in _pos:
		lo = lo.min(p + Vector2(-1, -0.6))
		hi = hi.max(p + Vector2(1, 0.6 + _depth()))
	_bounds = Rect2(lo, hi - lo)


## The cells beside cell `k` (by its outline's edges).
func _neighbours(k: int) -> Array[int]:
	var out: Array[int] = []
	for e in _corners.size():
		var mid := (_corners[e] + _corners[(e + 1) % _corners.size()]) / 2.0
		var n: int = _at.get(_key(_pos[k] + 2.0 * mid), -1)
		if n >= 0:
			out.append(n)
	return out


func _depth() -> float:
	return 0.55 if grid == RealmMap.GRID_HEX else 0.35


func _draw() -> void:
	if _pos.is_empty() or size.x <= 0.0:
		return
	var scale := minf(size.x / _bounds.size.x, size.y / _bounds.size.y)
	var offset := (size - _bounds.size * scale) / 2.0 - _bounds.position * scale
	draw_set_transform(offset, 0.0, Vector2(scale, scale))
	var terrain: Dictionary = Looks.current()["terrain"]
	var cliff: Color = terrain["cliff"]
	var down := Vector2(0, _depth())
	for p in _pos:  # the cliffs under the island
		draw_colored_polygon(_shape(p + down), cliff.darkened(0.25))
	for k in _pos.size():
		var t := _terr[k]
		var fill := Looks.player_color(_owner[t]).lerp(terrain["top"], 0.18) if _seen[t] else Color(0.36, 0.37, 0.41)
		draw_colored_polygon(_shape(_pos[k]), fill)
	# Borders between territories (and the mist's edge).
	var line := maxf(1.2, scale * 0.09) / scale
	for k in _pos.size():
		for e in _corners.size():
			var c0 := _corners[e]
			var c1 := _corners[(e + 1) % _corners.size()]
			var n: int = _at.get(_key(_pos[k] + c0 + c1), -1)
			if n >= 0 and _terr[n] != _terr[k]:
				draw_line(_pos[k] + c0, _pos[k] + c1, Color(0.08, 0.06, 0.05, 0.75), line, true)
	draw_set_transform(Vector2.ZERO)


func _shape(at: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for c in _corners:
		out.append(at + c)
	return out
