extends Control
## New War, step 1 (WarSetup): the battlefield. How many rivals and how strong, the realm's size, its board,
## the turn order and the fog of war, each a row of pictures. Next: the rules.

var _col: VBoxContainer
var _body: HBoxContainer  ## the groups, in columns of rows (see _arrange)
var _groups: Array[VBoxContainer] = []
var _maps: Array[MiniRealm] = []  ## the islands, drawn again on the chosen board


func _ready() -> void:
	Ui.setup_screen(self)
	_col = Ui.centered_column(self, 10)
	WarSetup.title(_col, "New War")
	WarSetup.step_bar(_col, 0)
	_body = HBoxContainer.new()
	_body.alignment = BoxContainer.ALIGNMENT_CENTER
	_body.add_theme_constant_override("separation", 30)
	_col.add_child(_body)

	var rivals := WarSetup.group("Rivals")
	var group := ButtonGroup.new()
	for n in range(1, 8):
		WarSetup.add_tile(rivals, WarPicture.new(WarPicture.Kind.RIVALS, n), "%d" % n,
			(tr("You and 1 rival") if n == 1 else tr("You and %d rivals") % n), Vector2(74, 92), group,
			GameSettings.players == n + 1, func() -> void: GameSettings.players = n + 1)
	_groups.append(rivals)

	var skill := WarSetup.group("Rivals' skill")
	group = ButtonGroup.new()
	var skill_tips := ["Novice: takes any fair-looking fight and sometimes stops early.",
		"Warlord: attacks only at good odds and joins up its land.",
		"Strategist: also weighs the counter-attack and guards its largest region."]
	for i in AiPlayer.LEVEL_NAMES.size():
		WarSetup.add_tile(skill, WarPicture.new(WarPicture.Kind.SKILL, i + 1), AiPlayer.LEVEL_NAMES[i], skill_tips[i],
			Vector2(118, 92), group, GameSettings.ai_level == i, func() -> void: GameSettings.ai_level = i)
	_groups.append(skill)

	var sizes := WarSetup.group("Realm size")
	group = ButtonGroup.new()
	var offered := MapGenerator.offered_sizes()
	for i in offered.size():
		var key: String = offered[i]
		var count: int = MapGenerator.SIZES[key]
		var map := MiniRealm.new(GameSettings.grid, count, 5, false, 7 + i)
		_maps.append(map)
		WarSetup.add_tile(sizes, map, key.capitalize(), tr("%s: %d territories") % [tr(key.capitalize()), count] +
				(" " + tr("(more than the screen shows at once)") if key == "epic" else ""),
			Vector2(118, 92), group, GameSettings.map_size == key, func() -> void: GameSettings.map_size = key)
	_groups.append(sizes)

	var board := WarSetup.group("Board")
	group = ButtonGroup.new()
	for kind in [RealmMap.GRID_SQUARE, RealmMap.GRID_HEX]:
		WarSetup.add_tile(board, MiniRealm.new(kind, 6, 9, false, 3), "Squares" if kind == RealmMap.GRID_SQUARE else "Hexagons",
			"Isometric squares: four neighbours per cell." if kind == RealmMap.GRID_SQUARE else "Hexagons: six neighbours per cell.",
			Vector2(118, 92), group, GameSettings.grid == kind, func() -> void:
				GameSettings.grid = kind
				for m in _maps:
					m.set_grid(kind))
	_groups.append(board)

	var turns := WarSetup.group("Turn order")
	group = ButtonGroup.new()
	WarSetup.add_tile(turns, WarPicture.new(WarPicture.Kind.TURNS, 1), "Head start",
		"Balanced: the later a player moves, the more extra dice they start with.", Vector2(118, 92), group,
		GameSettings.head_start, func() -> void: GameSettings.head_start = true)
	WarSetup.add_tile(turns, WarPicture.new(WarPicture.Kind.TURNS, 0), "Even start",
		"Classic: everyone starts with the same dice; moving first is an advantage.", Vector2(118, 92), group,
		not GameSettings.head_start, func() -> void: GameSettings.head_start = false)
	_groups.append(turns)

	var fog := WarSetup.group("Fog of war")
	group = ButtonGroup.new()
	for on in [false, true]:
		var map := MiniRealm.new(GameSettings.grid, 14, 5, on, 5, 6)
		_maps.append(map)
		WarSetup.add_tile(fog, map, "Fog" if on else "Clear",
			"Fog of war: you see only your own land and its neighbours." if on else "No fog: the whole map is in view.",
			Vector2(118, 92), group, GameSettings.fog == on, func() -> void: GameSettings.fog = on)
	_groups.append(fog)

	WarSetup.nav_row(_col, func() -> void: WarSetup.go(get_tree(), -1), func() -> void: WarSetup.go(get_tree(), 1), false)
	Ui.on_resize(_body, func() -> void: _fit.call_deferred())


## The ways to lay the groups out (by their order: 0 rivals, 1 skill, 2 size, 3 board, 4 turn order, 5 fog):
## columns of rows of groups, and the rivals' tiles to a row (0: all). The first that fits largest is used:
## two columns on a computer, three on a phone held sideways, one with pairs on a phone held upright.
const LAYOUTS := [
	{"columns": [[[0], [1], [2]], [[3], [4], [5]]], "rivals": 0},
	{"columns": [[[0], [1]], [[2], [3]], [[4], [5]]], "rivals": 0},
	{"columns": [[[0], [1], [2], [3, 5], [4]]], "rivals": 4, "tall": 1.3},
	{"columns": [[[0], [1], [2], [3, 5], [4]]], "rivals": 4, "tall": 1.15},
	{"columns": [[[0], [1], [2], [3, 5], [4]]], "rivals": 0, "tall": 1.3},
]


func _fit() -> void:
	WarSetup.fit(_col, LAYOUTS, _arrange)


func _arrange(layout: Dictionary, s: float) -> void:
	for g in _groups:
		if g.get_parent() != null:
			g.get_parent().remove_child(g)
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var gap := int(clampf(12.0 * s, 4.0, 16.0))
	for spec: Array in layout["columns"]:
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", gap)
		_body.add_child(column)
		for line: Array in spec:
			var row := HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", int(clampf(24.0 * s, 8.0, 32.0)))
			column.add_child(row)
			for i: int in line:
				row.add_child(_groups[i])
				WarSetup.arrange_group(_groups[i], s, layout["rivals"] if i == 0 else 0, layout.get("tall", 1.0))
	_body.add_theme_constant_override("separation", int(clampf(34.0 * s, 12.0, 44.0)))
