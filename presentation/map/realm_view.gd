class_name RealmView
extends Control
## The isometric map: the island of territories drawn as raised blocks of land in their owner's
## colour, with each territory's dice standing on it as a little tower of cubes. The cells are
## diamonds (a square grid) or flattened hexagons (a hex grid), see RealmMap.grid; both are drawn the
## same way from the cell's outline (_shape), which edges border which neighbour (_edge_dir) and which
## edges face the camera and show a cliff (_front).
##
## Everything is drawn in code, in flat colours, from the RealmMap (docs/art_prompts/
## lists the art that will replace the flat colours). Shows what it was last told (refresh()), not
## the live MatchState, so the game screen decides when a battle's outcome appears.
##
## Fog of war (MatchState.fog): a territory the viewer cannot see is drawn as grey mist,
## without its owner's colour, dice, pennant or effects (is_seen).
##
## Obstacles (a campaign's designed realm, RealmMap.cell_obstacle): drawn by ObstacleArt in the realm's
## style, never tinted. The low ones (water, swamp, lava, sand, canyons) lie at or below the land and
## are drawn under it; the raised ones (mountains, forest) stand as high as the highest land and are
## drawn over it. Every cliff reaches only down to the ground in front of it (not to the island's
## base), so the layers meet without covering each other.
##
## Input: click / tap a territory (territory_clicked); mouse wheel, pinch or trackpad to zoom; drag to
## pan; right click to cancel. When zoomed out (or for a huge stack) a stack shrinks to one die and a
## number; hovering or selecting a territory shows its full tower again.
##
## Drawing is in three layers (five with obstacles: under and over the land), so a phone does not redraw the whole island every frame: the land (one
## mesh, built once per war: the territories take their colour from a palette of one pixel each, so a
## conquest changes a pixel, not the mesh; zooming only moves it; the selection, the targets and the
## hover are a small mesh of their own over it), the pieces on it (the arrow, and the pennants, dice and numbers as one mesh drawn from DiceArt.atlas), and
## the effects (flashes, dust, numbers rising; drawn only while one plays). Nothing moves while nothing
## happens, and the map is a handful of draw calls (the Compatibility renderer does not batch polygons:
## drawn one by one, the map was thousands). queue_redraw() on this control rebuilds the land and pieces.

signal territory_clicked(territory: int)
signal cancelled
signal hovered(territory: int)

const TW2 := 16.0  ## half the width of a square cell's diamond (world units)
const TH2 := 8.0  ## half its height
const HEX_R := 13.0  ## a hex cell's corner radius (about the same area as a diamond)
const LIFT := 5.0  ## height of one elevation step
const BASE := 14.0  ## thickness of the island below the lowest land
const DIE := 16.0  ## width of one die on the map
const COMPACT_BELOW := 12.0  ## on-screen die width below which stacks collapse to a single die
const DRAG_START := 10.0
const MIST := Color(0.6, 0.63, 0.69)  ## the ground of a territory hidden by the fog of war

var state: MatchState
var realm: RealmMap
var terrain: Dictionary = Looks.TERRAIN["greek"]
var realm_id: String = "greek"  ## whose land: the style of the obstacles (ObstacleArt.STYLES)

## What is shown (copied from the state by refresh()).
var owners: PackedInt32Array = PackedInt32Array()
var dice: PackedInt32Array = PackedInt32Array()

var selected: int = -1
var targets: Array[int] = []  ## highlighted (attack or miracle targets)
var target_color: Color = Color(1.0, 0.85, 0.3)
var hover: int = -1
var arrow: Vector2i = Vector2i(-1, -1)  ## an attack being fought: from, to
var interactive: bool = true
var viewer: int = -1  ## whose eyes the map shows under fog of war (-1: everything)
var me: int = -1  ## the player at this screen: their lands are outlined in white (-1: none)

var _order: Array[Vector2i] = []  ## cells in drawing order (back to front)
var _shape: PackedVector2Array = PackedVector2Array()  ## a cell's top outline around its centre
## For edge i (corner i to corner i+1): the index in RealmMap.cell_neighbors() of the cell across it.
var _edge_dir: Array[int] = []
## The edges facing the camera, drawn as cliffs: [corner a, corner b, shade 0..1].
var _front: Array = []
var _jitter: Dictionary = {}  ## cell -> brightness variation
var _seen: PackedByteArray = PackedByteArray()  ## per territory: 1 if the viewer sees it (refresh)
var _capitals: Dictionary = {}  ## player -> territory with their pennant (the heart of their largest region)
var _art: Dictionary = {}  ## path -> Texture2D or null: the mechanics' optional pictures (docs/art_prompts/11-15)
static var _tokens: Dictionary = {}  ## pantheon -> its hero's portrait cut to a disc (hero_token)
var _buildings: Dictionary = {}  ## sacred ground -> where its building stands (world units, before the lift)
var _building_width: Dictionary = {}  ## sacred ground -> its building picture's width (world units)
var _stack_points: Dictionary = {}  ## territory -> where its dice stand, where not its centre cell (world units, before the lift)
var _building_meshes: Dictionary = {}  ## territory -> its building drawn in blocks (where it has no picture)
var _foundation_meshes: Dictionary = {}  ## sacred ground -> the foundation shown while nothing stands on it
var _effects: Array[Dictionary] = []  ## {t, sheet, age, life, size, rise}
var _bounds: Rect2
var _zoom: float = 1.0
var _pan: Vector2 = Vector2.ZERO
var _xf: Transform2D = Transform2D.IDENTITY
var _time: float = 0.0
var _flashes: Array[Dictionary] = []  ## {t, color, age, life}
var _floaters: Array[Dictionary] = []  ## {t, text, color, age, life}
var _press_pos: Vector2
var _pressing: bool = false
var _dragging: bool = false
var _touches: Dictionary = {}  ## touch index -> position
var _pinch_dist: float = 0.0
var _under: _Layer  ## the island's shadow and the low obstacles
var _land: _Layer
var _over: _Layer  ## the raised obstacles
var _under_mesh: ArrayMesh
var _over_mesh: ArrayMesh
var _sprites_mesh: ArrayMesh  ## painted obstacle pieces, where they exist (drawn with _sprites)
var _sprites: Texture2D
var _pieces: _Layer
var _fx: _Layer
var _fx_shown := false  ## the effects layer has something drawn (it must be cleared once they end)
var _land_mesh: ArrayMesh  ## the island, in world units (MeshBuilder), built once
var _land_dirty := true
var _mine: PackedByteArray = PackedByteArray()  ## per territory: 1 if `me` holds it (as the land mesh shows)
var _palette_img: Image  ## one pixel per territory: its ground colour (and a last white one)
var _palette: ImageTexture
var _marks_mesh: ArrayMesh  ## the selection (raised, outlined in gold), the targets and the hover
## Per cell (in _order): the territory, and its edges to other territories as [corner, other territory].
var _cell_edges: Array = []
var _pieces_meshes: Array[ArrayMesh] = []  ## pennants, dice and number discs, on screen (kept while drawn)
var _world_tint := Color.WHITE  ## the light over the land (set_world_tint), also on the buildings
var _fx_mesh: ArrayMesh  ## the flashes


## A layer of the map: a control over the whole view that draws with one of the view's functions.
class _Layer extends Control:
	var paint: Callable

	func _init(p: Callable) -> void:
		paint = p
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		paint.call(self)


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_under = _Layer.new(func(ci: CanvasItem) -> void: _paint_mesh(ci, _under_mesh, null))
	_land = _Layer.new(_paint_land)
	_land.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # the palette: one exact colour per territory
	_over = _Layer.new(func(ci: CanvasItem) -> void:
		_paint_mesh(ci, _over_mesh, null)
		_paint_mesh(ci, _sprites_mesh, _sprites))
	_pieces = _Layer.new(_paint_pieces)
	_fx = _Layer.new(_paint_fx)
	for layer in [_under, _land, _over, _pieces, _fx]:
		add_child(layer)


## `realm_look`: the realm whose land this is (the obstacles' style; its colours are `realm_terrain`).
func setup(match_state: MatchState, realm_terrain: Dictionary, realm_look: String = "greek") -> void:
	state = match_state
	realm = match_state.map
	terrain = realm_terrain
	realm_id = realm_look
	_order.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for y in realm.size:
		for x in realm.size:
			var c := Vector2i(x, y)
			if realm.territory_at(c) >= 0:
				_order.append(c)
				_jitter[c] = rng.randf_range(-0.045, 0.045)
	_build_shape()
	_order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var pa := _cell_center(a)
		var pb := _cell_center(b)
		return pa.y < pb.y or (pa.y == pb.y and pa.x < pb.x))
	_cell_edges.clear()
	for c in _order:
		var t := realm.territory_at(c)
		var around := realm.cell_neighbors(c)
		var edges: Array = []
		for i in _shape.size():
			var other := realm.territory_at(around[_edge_dir[i]])
			if other < 0 and realm.obstacle_at(around[_edge_dir[i]]) != "":
				other = -2  # an obstacle
			if other != t:
				edges.append([i, other])
		_cell_edges.append([t, edges])
	var half := Vector2.ZERO
	for v in _shape:
		half = Vector2(maxf(half.x, absf(v.x)), maxf(half.y, absf(v.y)))
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for c in _order:
		var p := _cell_center(c)
		lo = Vector2(minf(lo.x, p.x - half.x), minf(lo.y, p.y - half.y - LIFT * 2.0 - DIE * 3.0))
		hi = Vector2(maxf(hi.x, p.x + half.x), maxf(hi.y, p.y + half.y + BASE + 6.0))
	_bounds = Rect2(lo, hi - lo)
	_place_buildings()
	_warm_art()
	_build_obstacles()
	refresh()
	resized.connect(_update_transform)
	_update_transform()


## Shows the state as it is now.
func refresh() -> void:
	owners = state.owners.duplicate()
	dice = state.dice.duplicate()
	_seen = state.visible_to(viewer)
	var mine := PackedByteArray()
	mine.resize(owners.size())
	for t in owners.size():
		mine[t] = 1 if me >= 0 and owners[t] == me else 0
	if mine != _mine:
		_mine = mine
		_land_dirty = true
	_update_palette()
	_capitals.clear()
	for p in state.alive_players():
		var best := -1
		for t in state.largest_region_cells(p):
			if best < 0 or dice[t] > dice[best] or (dice[t] == dice[best] and t < best):
				best = t
		if best >= 0:
			_capitals[p] = best
	queue_redraw()


## The light over the land (the age and the omen, see WorldPanel.tint): the ground, the cliffs and the
## obstacles, not the dice.
func set_world_tint(tint: Color) -> void:
	for layer in [_under, _land, _over]:
		layer.modulate = tint
	if tint != _world_tint:
		_world_tint = tint
		_pieces.queue_redraw()


func reset_view() -> void:
	_zoom = 1.0
	_pan = Vector2.ZERO
	_update_transform()


## Zooms to `zoom` (1 = the whole island) with territory `t` in the middle, as near as the edges allow.
func focus(t: int, zoom: float) -> void:
	if realm == null or t < 0 or t >= realm.count():
		return
	_zoom = clampf(zoom, 1.0, 4.0)
	_pan = Vector2.ZERO
	_update_transform()
	_pan = size / 2.0 - territory_screen_pos(t)
	_clamp_pan()
	_update_transform()


## Is the map zoomed in (not showing the whole island)?
func is_zoomed() -> bool:
	return _zoom > 1.001


## Is territory `t` on screen now (with a margin)?
func is_on_screen(t: int, margin: float = 24.0) -> bool:
	return Rect2(Vector2.ZERO, size).grow(-margin).has_point(territory_screen_pos(t))


# --- Geometry -----------------------------------------------------------------------------------

func _cell_center(c: Vector2i) -> Vector2:
	if realm.grid == RealmMap.GRID_HEX:
		return Vector2(c.x * 1.5 * HEX_R, (c.y + 0.5 * (c.x & 1)) * sqrt(3.0) * HEX_R * RealmMap.HEX_SQUASH)
	return Vector2((c.x - c.y) * TW2, (c.x + c.y) * TH2)


func _build_shape() -> void:
	if realm.grid == RealmMap.GRID_HEX:
		# Flat-topped: corner 0 on the right, then clockwise on screen (y points down).
		var h := sqrt(3.0) / 2.0 * HEX_R * RealmMap.HEX_SQUASH
		_shape = PackedVector2Array([Vector2(HEX_R, 0.0), Vector2(HEX_R / 2.0, h), Vector2(-HEX_R / 2.0, h),
			Vector2(-HEX_R, 0.0), Vector2(-HEX_R / 2.0, -h), Vector2(HEX_R / 2.0, -h)])
		# edges: lower right, down, lower left, upper left, up, upper right (see RealmMap.HEX_DIRS_*)
		_edge_dir = [0, 5, 4, 3, 2, 1]
		_front = [[2, 3, 0.88, 2], [1, 2, 0.74, 1], [0, 1, 0.6, 0]]  # (and the edge's index)
	else:
		_shape = PackedVector2Array([Vector2(0.0, -TH2), Vector2(TW2, 0.0), Vector2(0.0, TH2), Vector2(-TW2, 0.0)])
		# edges: N-E borders (0,-1), E-S (1,0), S-W (0,1), W-N (-1,0) (see RealmMap.DIRS)
		_edge_dir = [3, 0, 2, 1]
		_front = [[3, 2, 0.88, 2], [2, 1, 0.68, 1]]


func _lift(t: int) -> float:
	var l := _ground_lift(t)
	if t == selected:
		l += 4.0
	return l


## The middle of a territory's dice tower footing, in world units.
func territory_anchor(t: int) -> Vector2:
	return _stack_points.get(t, _cell_center(realm.territories[t].center)) - Vector2(0.0, _lift(t))


## The same point on screen (in this control's coordinates).
func territory_screen_pos(t: int) -> Vector2:
	return _xf * territory_anchor(t)


func _update_transform() -> void:
	if realm == null or size.x <= 0.0 or size.y <= 0.0:
		return
	var fit := minf(size.x / _bounds.size.x, size.y / _bounds.size.y) * 0.96
	var s := fit * _zoom
	var origin := size / 2.0 - _bounds.get_center() * s + _pan
	_xf = Transform2D(0.0, Vector2(s, s), 0.0, origin)
	_land.queue_redraw()  # the same land mesh, moved
	_under.queue_redraw()
	_over.queue_redraw()
	_pieces.queue_redraw()


func _zoom_at(screen_pos: Vector2, factor: float) -> void:
	var before := _xf.affine_inverse() * screen_pos
	_zoom = clampf(_zoom * factor, 1.0, 4.0)
	_update_transform()
	var after := _xf * before
	_pan += screen_pos - after
	_clamp_pan()
	_update_transform()


func _clamp_pan() -> void:
	var limit := size * 0.5 * _zoom
	_pan = _pan.clamp(-limit, limit)
	if _zoom <= 1.001:
		_pan = Vector2.ZERO


## The territory under a point on screen, -1 for none.
func territory_at_screen(p: Vector2) -> int:
	var w := _xf.affine_inverse() * p
	for i in range(_order.size() - 1, -1, -1):
		var c := _order[i]
		var t := realm.territory_at(c)
		if Geometry2D.is_point_in_polygon(w - (_cell_center(c) - Vector2(0.0, _lift(t))), _shape):
			return t
	return -1


## Does the viewer see territory `t` now (as of the last refresh)? Always true without fog.
func is_seen(t: int) -> bool:
	return t >= 0 and t < _seen.size() and _seen[t] == 1


# --- Effects (none over a territory hidden in the fog) ------------------------------------------

func flash(t: int, color: Color, life: float = 0.6) -> void:
	if not is_seen(t):
		return
	_flashes.append({"t": t, "color": color, "age": 0.0, "life": life})


func float_text(t: int, text: String, color: Color, life: float = 1.2) -> void:
	if not is_seen(t):
		return
	_floaters.append({"t": t, "text": text, "color": color, "age": 0.0, "life": life})


## Plays an effect sheet (Looks.fx: dust, lightning, motes, ward_dome, crumble) over a territory.
## `size`: world units across; `rise`: how far above the dice footing its centre sits (world units).
func play_fx(fx_name: String, t: int, life: float = 0.7, size: float = 48.0, rise: float = 14.0) -> void:
	var sheet := Looks.fx(fx_name)
	if sheet != null and is_seen(t):
		_effects.append({"t": t, "sheet": sheet, "age": 0.0, "life": life, "size": size, "rise": rise,
			"name": fx_name, "seed": randi()})


## Only the effects move: their layer is redrawn while one plays (and once more to clear it).
func _process(delta: float) -> void:
	_time += delta
	for list in [_flashes, _floaters, _effects]:
		for i in range(list.size() - 1, -1, -1):
			list[i]["age"] += delta
			if list[i]["age"] >= list[i]["life"]:
				list.remove_at(i)
	var busy := not (_flashes.is_empty() and _floaters.is_empty() and _effects.is_empty())
	if busy or _fx_shown:
		_fx.queue_redraw()
		_fx_shown = busy


# --- Input --------------------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		_pinch_dist = 0.0
		if _touches.size() >= 2:
			_dragging = true  # a pinch is never a tap
		return
	if event is InputEventScreenDrag:
		_touches[event.index] = event.position
		if _touches.size() >= 2:
			var pts: Array = _touches.values()
			var dist: float = (pts[0] as Vector2).distance_to(pts[1])
			if _pinch_dist > 0.0 and dist > 0.0:
				_zoom_at(((pts[0] as Vector2) + pts[1]) / 2.0, dist / _pinch_dist)
			_pinch_dist = dist
		return
	if event is InputEventMagnifyGesture:
		_zoom_at(event.position, event.factor)
		return
	if event is InputEventPanGesture:
		_pan -= event.delta * 8.0
		_clamp_pan()
		_update_transform()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_at(mb.position, 1.12)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_at(mb.position, 1.0 / 1.12)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			cancelled.emit()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_pressing = true
				_dragging = false
				_press_pos = mb.position
			else:
				if _pressing and not _dragging and _touches.size() < 2 and interactive:
					territory_clicked.emit(territory_at_screen(mb.position))
				_pressing = false
				_dragging = false
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _pressing and _touches.size() < 2:
			if not _dragging and mm.position.distance_to(_press_pos) > DRAG_START and _zoom > 1.001:
				_dragging = true
			if _dragging:
				_pan += mm.relative
				_clamp_pan()
				_update_transform()
		var t := territory_at_screen(mm.position)
		if t != hover:
			hover = t
			hovered.emit(t)
			queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and hover != -1:
		hover = -1
		hovered.emit(-1)
		queue_redraw()


# --- Drawing ------------------------------------------------------------------------------------

## The owner's colour for a territory's ground: the realm's ground colour, tinted (mist if hidden).
func _owner_color(t: int) -> Color:
	if not is_seen(t):
		return (terrain["top"] as Color).lerp(MIST, 0.7)
	return (terrain["top"] as Color).lerp(Looks.player_color(state.players[owners[t]].color_index), 0.72)


## What is laid over a territory's ground: selection, attack targets, hover (alpha 0 = none). Flashes
## are drawn on the effects layer.
func _overlay(t: int) -> Color:
	if t == selected:
		return Color(1, 1, 1, 0.3)
	if targets.has(t):
		return Color(target_color, 0.32)
	if t == hover and interactive:
		return Color(1, 1, 1, 0.14)
	return Color(1, 1, 1, 0)


## Asked to redraw (by refresh, the game screen, a selection): the marks and the pieces are rebuilt (and
## the land, after a refresh).
func _draw() -> void:
	if realm == null:
		return
	_land.queue_redraw()
	_pieces.queue_redraw()


## The island: its shadow, every cell's cliffs and top in its owner's colour, the edges (one mesh,
## rebuilt after a refresh); over it the marks (rebuilt every time: a few cells).
func _paint_land(ci: CanvasItem) -> void:
	if realm == null:
		return
	if _land_dirty or _land_mesh == null:
		_land_mesh = _build_land()
		_land_dirty = false
	_marks_mesh = _build_marks()
	ci.draw_set_transform_matrix(_xf)
	if _land_mesh != null:
		ci.draw_mesh(_land_mesh, _palette)
	if _marks_mesh != null:
		ci.draw_mesh(_marks_mesh, null)
	_paint_foundations(ci)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## The cells' raise (elevation; the selected territory is drawn raised more by the marks).
func _ground_lift(t: int) -> float:
	var l := realm.territories[t].elevation * LIFT
	if state != null and state.sites.has(t):
		l += HOLY_RAISE  # a sacred ground is a raised plateau
	return l


## The colours of the territories' ground, as the palette the land mesh is drawn with.
func _update_palette() -> void:
	var n := realm.count()
	if _palette_img == null:
		_palette_img = Image.create(n + 1, 1, false, Image.FORMAT_RGBA8)
		_palette_img.set_pixel(n, 0, Color.WHITE)
	for t in n:
		_palette_img.set_pixel(t, 0, _owner_color(t))
	if _palette == null:
		_palette = ImageTexture.create_from_image(_palette_img)
	else:
		_palette.update(_palette_img)
	_land.queue_redraw()


## The palette pixel of territory `t` (realm.count() = white), as a texture coordinate.
func _palette_uv(t: int) -> Vector2:
	return Vector2((t + 0.5) / (realm.count() + 1.0), 0.5)


func _build_land() -> ArrayMesh:
	var mb := MeshBuilder.new()
	mb.uv = _palette_uv(realm.count())
	var white := _palette_uv(realm.count())
	for i in _order.size():
		var c := _order[i]
		var t: int = _cell_edges[i][0]
		_add_cell(mb, c, t, _ground_lift(t), Color.WHITE, _palette_uv(t))
		mb.uv = white
		var top_pts := _offset(_shape, _cell_center(c) - Vector2(0.0, _ground_lift(t)))
		if _is_mine(t):
			_add_mine_rim(mb, c, t, top_pts)
		# Edges: a dark line between territories, a light rim along the coast.
		for edge in _cell_edges[i][1]:
			var a: Vector2 = top_pts[edge[0]]
			var b: Vector2 = top_pts[(edge[0] + 1) % top_pts.size()]
			if edge[1] == -2:  # along an obstacle: its edge, faintly
				mb.line(a, b, Color(0.08, 0.06, 0.05, 0.35), 1.0)
			elif edge[1] < 0:
				mb.line(a, b, Color(1, 1, 1, 0.35), 1.0)
			else:
				mb.line(a, b, Color(0.08, 0.06, 0.05, 0.75), 1.3)
	return mb.build()


const MINE_RIM := 3.2  ## the width of the white band inside the border of the player's lands (world units)


func _is_mine(t: int) -> bool:
	return t >= 0 and t < _mine.size() and _mine[t] == 1


## The white band inside the border of the player's lands, on cell `c` of territory `t` (its top at
## `top_pts`): along each edge to land that is not theirs, the coast or an obstacle.
func _add_mine_rim(mb: MeshBuilder, c: Vector2i, t: int, top_pts: PackedVector2Array) -> void:
	var centre := _cell_center(c) - Vector2(0.0, _ground_lift(t))
	var around := realm.cell_neighbors(c)
	for i in top_pts.size():
		if _is_mine(realm.territory_at(around[_edge_dir[i]])):
			continue
		var a: Vector2 = top_pts[i]
		var b: Vector2 = top_pts[(i + 1) % top_pts.size()]
		var n := (b - a).orthogonal().normalized()
		if n.dot(centre - a) < 0.0:
			n = -n
		var col := Color(1.0, 1.0, 0.97)
		mb.quad(a, b, b + n * MINE_RIM, a + n * MINE_RIM, col, col, col, col)


## One cell: its cliffs facing the camera and its top. `top_uv`: the top's colour from the palette
## (the land mesh); else `top` is the colour itself. The cliffs reach down to the ground in front of
## them (`full`: to the island's base, for the raised selection drawn over everything).
func _add_cell(mb: MeshBuilder, c: Vector2i, t: int, lift: float, top: Color, top_uv := Vector2(-1.0, -1.0),
		full := false) -> void:
	var top_pts := _offset(_shape, _cell_center(c) - Vector2(0.0, lift))
	_add_cliffs(mb, c, top_pts, lift, terrain["cliff"], full)
	var j: float = _jitter[c]
	if top_uv.x >= 0.0:
		mb.uv = top_uv
		var k := 1.0 + j * 1.6  # the cell's brightness, multiplied with its territory's colour
		mb.polygon(top_pts, Color(k, k, k, 1.0))
	else:
		mb.polygon(top_pts, Color(top.r + j, top.g + j, top.b + j, 1.0))


## A cell's cliffs (the edges facing the camera), shaded by direction and darker downwards, from its top
## at `lift` down to the ground across each edge (`full`: to the island's base).
func _add_cliffs(mb: MeshBuilder, c: Vector2i, top_pts: PackedVector2Array, lift: float, cliff: Color, full: bool) -> void:
	var dark := cliff.darkened(0.45)
	var around := realm.cell_neighbors(c)
	for face in _front:
		var drop := lift + BASE
		if not full:
			drop = lift - maxf(_ground_height(around[_edge_dir[face[3]]]), -BASE)
			if drop <= 0.01:
				continue
		var a: Vector2 = top_pts[face[0]]
		var b: Vector2 = top_pts[face[1]]
		var k: float = face[2]
		var upper := cliff.darkened(1.0 - k)
		var lower := upper.lerp(dark.darkened((1.0 - k) * 0.6), drop / (lift + BASE))
		var depth := Vector2(0.0, drop)
		mb.quad(a, b, b + depth, a + depth, upper, upper, lower, lower)


## The height of a cell's ground (world units above the lowest land; the sea: below the island's base).
func _ground_height(c: Vector2i) -> float:
	var t := realm.territory_at(c)
	if t >= 0:
		return _ground_lift(t)
	var kind := realm.obstacle_at(c)
	return ObstacleArt.HEIGHT[kind] if kind != "" else -INF


## The island's shadow and the low obstacles (under the land), the raised ones (over it), built once.
func _build_obstacles() -> void:
	var under := MeshBuilder.new()
	var shadow := Color(0, 0, 0, 0.28)
	var shadow_shape := PackedVector2Array()
	for v in _shape:
		shadow_shape.append(v * 1.08 + Vector2(4.0, BASE + 10.0))
	var low: Array[Vector2i] = []
	var high: Array[Vector2i] = []
	for y in realm.size:
		for x in realm.size:
			var c := Vector2i(x, y)
			var kind := realm.obstacle_at(c)
			if realm.territory_at(c) >= 0 or kind != "":
				under.polygon(_offset(shadow_shape, _cell_center(c)), shadow)  # on the sea below
			if kind != "":
				(high if ObstacleArt.is_raised(kind) else low).append(c)
	var by_depth := func(a: Vector2i, b: Vector2i) -> bool:
		var pa := _cell_center(a)
		var pb := _cell_center(b)
		return pa.y < pb.y or (pa.y == pb.y and pa.x < pb.x)
	low.sort_custom(by_depth)
	high.sort_custom(by_depth)
	for c in low:
		_add_obstacle(under, c, false)
	_under_mesh = under.build()
	var over := MeshBuilder.new()
	var pieces := _obstacle_pieces(high)
	for c in high:
		_add_obstacle(over, c, not pieces.has(c))
	_over_mesh = over.build()
	_sprites_mesh = pieces.get("mesh")


## One obstacle cell: its cliffs, its top and (`props`) what stands on it, drawn.
func _add_obstacle(mb: MeshBuilder, c: Vector2i, props: bool) -> void:
	var kind := realm.obstacle_at(c)
	var st := ObstacleArt.style(realm_id, kind)
	var h: float = ObstacleArt.HEIGHT[kind]
	var centre := _cell_center(c) - Vector2(0.0, h)
	var top_pts := _offset(_shape, centre)
	var rng := RandomNumberGenerator.new()
	rng.seed = c.x * 7919 + c.y * 104729 + 13  # the same look every time
	_add_cliffs(mb, c, top_pts, h, ObstacleArt.cliff_color(kind, st, terrain), false)
	if kind == "river":  # where it leaves the island: a waterfall
		var around := realm.cell_neighbors(c)
		for face in _front:
			if _ground_height(around[_edge_dir[face[3]]]) < -BASE:
				var a: Vector2 = top_pts[face[0]]
				var b: Vector2 = top_pts[face[1]]
				for i in 3:
					var x := a.lerp(b, (i + 0.5) / 3.0 + rng.randf_range(-0.08, 0.08))
					mb.line(x, x + Vector2(0.0, h + BASE - 1.0), Color(1, 1, 1, 0.55), 1.0)
	ObstacleArt.add_top(mb, kind, st, top_pts, centre, terrain, rng)
	if props and ObstacleArt.is_raised(kind):
		ObstacleArt.add_props(mb, kind, st, top_pts, centre, terrain, rng)


## The painted pieces on the raised obstacle cells whose style has pictures (assets/obstacles/<style>/
## 1.png ...): {cell: true, ..., "mesh": one mesh drawn with _sprites, an atlas of every picture used}.
func _obstacle_pieces(cells: Array[Vector2i]) -> Dictionary:
	var out := {}
	var styles := {}
	for c in cells:
		styles[ObstacleArt.style(realm_id, realm.obstacle_at(c))] = true
	var images: Array[Image] = []
	var variants := {}  # style -> [indexes into images]
	for st: String in styles:
		for i in range(1, 9):
			var path := "res://assets/obstacles/%s/%d.png" % [st, i]
			if not ResourceLoader.exists(path):
				break
			var img: Image = (load(path) as Texture2D).get_image()
			img.decompress()
			img.convert(Image.FORMAT_RGBA8)
			variants[st] = variants.get(st, []) + [images.size()]
			images.append(img)
	if images.is_empty():
		return out
	var w := 0
	var h := 0
	for img in images:
		w += img.get_width() + 2
		h = maxi(h, img.get_height())
	var atlas := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rects: Array[Rect2] = []
	var x := 0
	for img in images:
		atlas.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(x, 0))
		rects.append(Rect2(float(x) / w, 0.0, float(img.get_width()) / w, float(img.get_height()) / h))
		x += img.get_width() + 2
	atlas.generate_mipmaps()
	_sprites = ImageTexture.create_from_image(atlas)
	var mb := MeshBuilder.new()
	var foot_w := 0.0
	for v in _shape:
		foot_w = maxf(foot_w, absf(v.x))
	for c in cells:
		var kind := realm.obstacle_at(c)
		var st := ObstacleArt.style(realm_id, kind)
		if not variants.has(st):
			continue
		out[c] = true
		var pick: int = variants[st][(c.x * 31 + c.y * 17) % variants[st].size()]
		var img := images[pick]
		var width := foot_w * 2.0 * (1.15 if kind == "mountains" else 1.0)
		var height := width * img.get_height() / img.get_width()
		var foot := _cell_center(c) - Vector2(0.0, ObstacleArt.HEIGHT[kind]) + Vector2(0.0, foot_w * 0.22)
		var r := rects[pick]
		mb.textured_quad(PackedVector2Array([foot + Vector2(-width / 2.0, -height), foot + Vector2(width / 2.0, -height),
			foot + Vector2(width / 2.0, 0.0), foot + Vector2(-width / 2.0, 0.0)]),
			PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), Color.WHITE)
	out["mesh"] = mb.build()
	return out


func _paint_mesh(ci: CanvasItem, mesh: ArrayMesh, texture: Texture2D) -> void:
	if mesh == null:
		return
	ci.draw_set_transform_matrix(_xf)
	ci.draw_mesh(mesh, texture)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## Over the land: the targets and the hovered territory tinted, and the selected territory raised, lit
## and outlined in gold.
func _build_marks() -> ArrayMesh:
	var marked := {}
	for t in targets:
		marked[t] = true
	if hover >= 0 and interactive:
		marked[hover] = true
	if selected >= 0:
		marked[selected] = true
	if marked.is_empty():
		return null
	var mb := MeshBuilder.new()
	for i in _order.size():
		var t: int = _cell_edges[i][0]
		if not marked.has(t):
			continue
		var c := _order[i]
		var over := _overlay(t)
		var lift := _lift(t)
		if t == selected:
			_add_cell(mb, c, t, lift, _owner_color(t), Vector2(-1.0, -1.0), true)
		var top_pts := _offset(_shape, _cell_center(c) - Vector2(0.0, lift))
		if over.a > 0.0:
			mb.polygon(top_pts, over)
		if t == selected:
			for edge in _cell_edges[i][1]:
				mb.line(top_pts[edge[0]], top_pts[(edge[0] + 1) % top_pts.size()], Color(1.0, 0.86, 0.4), 2.2)
	return mb.build()


static func _offset(points: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(points.size())
	for i in points.size():
		out[i] = points[i] + by
	return out


## On the land: the attack arrow, the pennants, the dice and their numbers, the wards.
func _paint_pieces(ci: CanvasItem) -> void:
	if realm == null:
		return
	ci.draw_set_transform_matrix(_xf)
	_draw_arrow(ci)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	_draw_stacks(ci)


func _draw_arrow(ci: CanvasItem) -> void:
	if arrow.x < 0:
		return
	var a := territory_anchor(arrow.x)
	var b := territory_anchor(arrow.y)
	var mid := (a + b) / 2.0 - Vector2(0.0, a.distance_to(b) * 0.35 + 10.0)
	var pts := PackedVector2Array()
	for i in 17:
		var k := i / 16.0
		pts.append(a.lerp(mid, k).lerp(mid.lerp(b, k), k))
	var col := Color(1.0, 0.9, 0.55, 0.95)
	ci.draw_polyline(pts, Color(0, 0, 0, 0.5), 4.0, true)
	ci.draw_polyline(pts, col, 2.2, true)
	var dir := (pts[16] - pts[14]).normalized()
	var side := Vector2(-dir.y, dir.x)
	ci.draw_colored_polygon(PackedVector2Array([b, b - dir * 7.0 + side * 4.0, b - dir * 7.0 - side * 4.0]), col)


## The pennants, the dice and the discs of their numbers, drawn on screen (so the numbers stay sharp at
## any zoom) as one mesh from DiceArt.atlas (one draw call), back to front; then the numbers' text.
func _draw_stacks(ci: CanvasItem) -> void:
	var scale := _xf.get_scale().x
	var w := DIE * scale
	var compact := w < COMPACT_BELOW
	var screen := {}
	for t in realm.count():
		screen[t] = territory_screen_pos(t)
	var order: Array = range(realm.count())
	order.sort_custom(func(a: int, b: int) -> bool: return screen[a].y < screen[b].y)
	var mb := MeshBuilder.new()
	mb.uv = DiceArt.white_uv()
	for p in _capitals:
		var t: int = _capitals[p]
		if is_seen(t):
			_add_pennant(mb, screen[t] + Vector2(-w * 0.95, w * 0.1), scale, Looks.player_color(state.players[p].color_index))
	var counts: Array = []
	# The buildings stand among the stacks, back to front: the mesh so far is drawn before each one.
	_pieces_meshes.clear()
	var standing: Array = _buildings.keys().filter(func(b: int) -> bool: return state.built.has(b))
	var foot_y := {}
	for b: int in standing:
		foot_y[b] = (_xf * (_buildings[b] - Vector2(0.0, _lift(b)))).y
	standing.sort_custom(func(a: int, b: int) -> bool: return foot_y[a] < foot_y[b])
	var next := 0
	for t: int in order:
		while next < standing.size() and foot_y[standing[next]] < screen[t].y:
			_flush_pieces(ci, mb)
			mb = MeshBuilder.new()
			mb.uv = DiceArt.white_uv()
			_paint_building(ci, standing[next])
			next += 1
		if not is_seen(t):
			continue
		var player := state.players[owners[t]]
		var skin: String = GodCatalog.pantheon(player.pantheon)["dice"]
		var full := not compact or t == hover or t == selected or t == arrow.x or t == arrow.y
		var shown := dice[t] if full else 1
		var tint := Color.WHITE.lerp(Looks.player_color(player.color_index), 0.18)
		var cube_w := w if full else maxf(w, 9.0)
		var champ := state.champion_at(t)
		DiceArt.add_stack(mb, screen[t], cube_w, shown, skin, tint, t * 97, _champion_skin(champ, player.pantheon),
			CHAMPION_TINTS.get(champ, Color.WHITE))
		if GameSettings.show_counts or not full or dice[t] > 4:
			counts.append([t, cube_w])
	while next < standing.size():
		_flush_pieces(ci, mb)
		mb = MeshBuilder.new()
		_paint_building(ci, standing[next])
		next += 1
	mb.uv = DiceArt.white_uv()
	for c in counts:
		var t: int = c[0]
		var at_r := _count_at(screen[t], c[1])
		mb.circle(at_r[0], at_r[1] + 1.5, Color(0, 0, 0, 0.6))
		if owners[t] == me:  # the player's own: ringed in white, like their lands
			mb.circle(at_r[0], at_r[1] + 2.0, Color.WHITE)
		mb.circle(at_r[0], at_r[1], Looks.player_color(state.players[owners[t]].color_index).darkened(0.25))
	_flush_pieces(ci, mb)
	var font := UiTheme.bold_font()
	for c in counts:
		_draw_count_text(ci, c[0], screen[c[0]], c[1], font)
	_draw_wards(ci, scale)


# --- The mythic mechanics' marks (docs/MECHANICS.md) ----------------------------------------------

const SITE_COLORS := {HolySites.TEMPLE: Color(0.85, 0.72, 0.35), HolySites.ORACLE: Color(0.35, 0.8, 0.7)}
const CHAMPION_COLORS := {Forge.HERO: Color(0.98, 0.8, 0.3), Forge.BRONZE: Color(0.8, 0.52, 0.25),
	Forge.FURY: Color(0.85, 0.2, 0.2)}


## A forged die's picture (docs/art_prompts/15): assets/forge/<pantheon>/1.png (bronze), 2.png (fury).
static func forged_die_path(pantheon: String, kind: String) -> String:
	return "res://assets/forge/%s/%d.png" % [pantheon, 1 if kind == Forge.BRONZE else 2]


## A champion die on the map: the top die of its stack. A hero's has its portrait (DiceArt's "hero:"
## skins); a forged die is plain bronze or fury red.
const CHAMPION_TINTS := {Forge.HERO: Color.WHITE, Forge.BRONZE: Color(0.86, 0.56, 0.3), Forge.FURY: Color(0.78, 0.16, 0.12)}
const HOLY_RAISE := 7.0  ## how much higher a sacred ground stands (world units)
## A building's picture (docs/art_prompts/16) is as wide as this many cells (the Oracle's slender tower
## narrower). It stands on a diamond plinth as wide as the picture, so the plinth's centre is a quarter of
## that width above the picture's bottom. HolySites.STACK_AT keeps the dice clear of these widths.
const BUILDING_CELLS := {HolySites.TEMPLE: 2.0, HolySites.ORACLE: 1.4}


## The skin of a champion die ("" for none).
static func _champion_skin(kind: String, pantheon: String) -> String:
	match kind:
		Forge.HERO:
			return DiceArt.hero_skin(pantheon)
		Forge.BRONZE, Forge.FURY:
			return "plain"
	return ""


## Loads the buildings' pictures and makes the heroes' dice now: a texture made while drawing shows
## white until the next redraw.
func _warm_art() -> void:
	for t: int in _buildings:
		_building_art(t)
	DiceArt.atlas()


## A dice stack's reach around its footing on the map (world units), for keeping buildings clear of it:
## left (its back column, a capital's pennant), right (its front columns and the count badge, as wide as
## it gets at the smallest zoom), up (a full stack).
const STACK_LEFT := 18.0
const STACK_RIGHT := 30.0
const STACK_UP := 120.0


## Where each holy site's building and its dice stand: at the places fixed on its ground's shape
## (HolySites.BUILDING_AT, STACK_AT, from MatchState.ground_centres), which keep them apart; then the stacks
## of the other territories that a building would hide move to another of their cells (_clear_stacks).
## The foundation of a ground with nothing built yet, and the block drawing where there is no picture,
## are made here too.
func _place_buildings() -> void:
	_buildings.clear()
	_stack_points.clear()
	_building_width.clear()
	_building_meshes.clear()
	_foundation_meshes.clear()
	var unit := HEX_R if realm.grid == RealmMap.GRID_HEX else TW2  # world units per layout unit
	var boxes: Array = []  # the buildings' bodies on screen (world units) and their feet's y
	for t: int in state.sites:
		var kind: String = state.sites[t]
		var centre: Vector2 = state.ground_centres[t] * unit if state.ground_centres.has(t) \
			else _cell_center(realm.territories[t].center)
		_buildings[t] = centre + HolySites.BUILDING_AT[kind] * unit
		_stack_points[t] = centre + HolySites.STACK_AT[kind] * unit
		var wd := unit * 2.0 * float(BUILDING_CELLS[kind])
		_building_width[t] = wd
		var tex := _building_art(t)
		var ht := wd * (float(tex.get_height()) / tex.get_width() if tex != null else 1.2)
		var foot: Vector2 = _buildings[t] - Vector2(0.0, _ground_lift(t))
		boxes.append([Rect2(foot.x - wd * 0.42, foot.y - ht * 0.92 + wd * 0.25, wd * 0.84, ht * 0.92), foot.y])  # its body
		if tex == null:
			var mb := MeshBuilder.new()
			_add_building(mb, t, foot)
			_building_meshes[t] = mb.build()
		var fb := MeshBuilder.new()
		_add_foundation(fb, foot)
		_foundation_meshes[t] = fb.build()
	_clear_stacks(boxes)


## Moves the stack of every other territory whose dice a building would hide (standing behind its picture),
## or that would stand on a ground's stack, to the deepest cell of its own land that is in the clear (so it
## stays well inside its territory, not on the edge). `boxes`: [the building's body on screen, its foot's y].
func _clear_stacks(boxes: Array) -> void:
	var ground_feet: Array = []
	for t: int in _stack_points:
		ground_feet.append(_stack_foot(territory_anchor(t)))
	for t in realm.count():
		if state.sites.has(t):
			continue
		var up := Vector2(0.0, _ground_lift(t))
		var feet: Array = ground_feet.duplicate()  # the stacks it must not stand on, as they stand now
		var hidden := func(at: Vector2) -> float:
			var sum := _covered(_stack_foot(at), feet)
			for b: Array in boxes:
				if at.y < b[1]:  # behind the building: drawn first, so hidden by it
					sum += _covered(_stack_box(at), [b[0]])
			return sum
		var home := _cell_center(realm.territories[t].center)
		var home_hidden: float = hidden.call(home - up)
		if home_hidden <= 0.0:
			continue
		for o in realm.count():
			if o != t and not state.sites.has(o):
				feet.append(_stack_foot(territory_anchor(o)))
		var depth := _cell_depths(t)
		var best := home
		var best_score := -INF
		for c in realm.territories[t].cells:
			var at := _cell_center(c)
			var h: float = hidden.call(at - up)
			if h >= home_hidden:
				continue
			var score: float = -h * 10.0 + float(depth[c]) * 8.0 - at.distance_to(home) * 0.15
			if score > best_score:
				best_score = score
				best = at
		_stack_points[t] = best


## Each cell of territory `t` and its distance (in steps) from the territory's edge (0 on the edge).
func _cell_depths(t: int) -> Dictionary:
	var dist := {}
	var queue: Array[Vector2i] = []
	for c in realm.territories[t].cells:
		for n in realm.cell_neighbors(c):
			if realm.territory_at(n) != t:
				dist[c] = 0
				queue.append(c)
				break
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		for n in realm.cell_neighbors(c):
			if realm.territory_at(n) == t and not dist.has(n):
				dist[n] = dist[c] + 1
				queue.append(n)
	for c in realm.territories[t].cells:
		if not dist.has(c):
			dist[c] = 0
	return dist


## Where a dice stack standing on `at` reaches on screen (world units).
static func _stack_box(at: Vector2) -> Rect2:
	return Rect2(at.x - STACK_LEFT, at.y - STACK_UP, STACK_LEFT + STACK_RIGHT, STACK_UP + 8.0)


## The footing of a dice stack standing on `at`: its lower dice and its count badge (two stacks whose
## footings overlap read as one).
static func _stack_foot(at: Vector2) -> Rect2:
	return Rect2(at.x - 16.0, at.y - 34.0, 46.0, 42.0)


## How much of `box` the rectangles in `others` cover (their summed overlap area).
static func _covered(box: Rect2, others: Array) -> float:
	var sum := 0.0
	for o: Rect2 in others:
		if box.intersects(o):
			sum += box.intersection(o).get_area()
	return sum


## The picture of territory `t`'s building, or null (drawn in blocks): the Temple the realm's, the Oracle
## the same on every map (HolySites.building_path).
func _building_art(t: int) -> Texture2D:
	return art(HolySites.building_path(state.sites[t], realm_id))


## The foundations of the sacred grounds with nothing built on them, on the land (in world units: the
## caller set the view's transform). A selected territory's foundation rises with it.
func _paint_foundations(ci: CanvasItem) -> void:
	for t: int in _foundation_meshes:
		if state.built.has(t):
			continue
		ci.draw_set_transform_matrix(_xf * Transform2D(0.0, Vector2(0.0, -(_lift(t) - _ground_lift(t)))))
		ci.draw_mesh(_foundation_meshes[t], null)
	ci.draw_set_transform_matrix(_xf)


## Draws the pieces collected so far (kept until the next redraw: a mesh freed before it is shown is lost).
func _flush_pieces(ci: CanvasItem, mb: MeshBuilder) -> void:
	var mesh := mb.build()
	if mesh != null:
		_pieces_meshes.append(mesh)
		ci.draw_mesh(mesh, DiceArt.atlas())


## A standing building (a built site), drawn among the stacks (on screen); it rises with a
## selected territory and takes the world's light.
func _paint_building(ci: CanvasItem, t: int) -> void:
	var rise := _lift(t) - _ground_lift(t)
	var foot: Vector2 = _buildings[t] - Vector2(0.0, _lift(t))
	var tex := _building_art(t)
	ci.draw_set_transform_matrix(_xf)
	if tex != null:
		var wd: float = _building_width[t]
		var ht := wd * tex.get_height() / tex.get_width()
		ci.draw_texture_rect(tex, Rect2(foot - Vector2(wd / 2.0, ht - wd * 0.25), Vector2(wd, ht)), false, _world_tint)
	elif _building_meshes.has(t) and _building_meshes[t] != null:
		ci.draw_set_transform_matrix(_xf * Transform2D(0.0, Vector2(0.0, -rise)))
		ci.draw_mesh(_building_meshes[t], null, Transform2D.IDENTITY, _world_tint)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


# --- Buildings in blocks (until their pictures exist): the island's own look, flat-shaded boxes ----

const STONE := Color(0.84, 0.8, 0.72)
const MARBLE := Color(0.93, 0.91, 0.86)
const DARK_STONE := Color(0.46, 0.41, 0.37)


## A holy site's building, standing on `foot` (world units).
func _add_building(mb: MeshBuilder, t: int, foot: Vector2) -> void:
	var u := TW2 / 16.0 * 1.3  # the drawings are made for a 16-unit half cell
	var col: Color = SITE_COLORS.get(state.sites[t], Color.WHITE)
	match state.sites[t]:
		HolySites.TEMPLE:  # a plinth, a hall of columns, a roof
			_box(mb, foot, 13.0 * u, 0.0, 3.0 * u, MARBLE.darkened(0.05))
			_box(mb, foot, 10.5 * u, 3.0 * u, 11.0 * u, MARBLE)
			for k in 5:  # the columns' shadows on both fronts
				var f := (k + 0.5) / 5.0
				var wx := 10.5 * u
				var left := Vector2(-wx, 0.0).lerp(Vector2(0.0, wx * 0.5), f) + foot
				var right := Vector2(0.0, wx * 0.5).lerp(Vector2(wx, 0.0), f) + foot
				for at in [left, right]:
					mb.line(at - Vector2(0.0, 3.5 * u), at - Vector2(0.0, 13.0 * u), Color(0.35, 0.3, 0.25, 0.45), 1.1 * u)
			_pyramid(mb, foot, 12.0 * u, 14.0 * u, 6.0 * u, col.darkened(0.1))
		HolySites.ORACLE:  # a lookout tower
			_box(mb, foot, 6.0 * u, 0.0, 30.0 * u, STONE)
			_box(mb, foot, 8.5 * u, 30.0 * u, 3.0 * u, STONE.lightened(0.08))
			_pyramid(mb, foot, 8.5 * u, 33.0 * u, 9.0 * u, col)
			mb.circle(foot - Vector2(0.0, 22.0 * u) + Vector2(-3.0 * u, 1.5 * u), 1.6 * u, Color(1.0, 0.95, 0.7))
		_:
			_box(mb, foot, 9.0 * u, 0.0, 12.0 * u, STONE)


## The foundation of a site not built yet: a low platform of stone, a stump of wall at each corner.
func _add_foundation(mb: MeshBuilder, foot: Vector2) -> void:
	var u := TW2 / 16.0 * 1.3
	_box(mb, foot, 12.0 * u, 0.0, 1.6 * u, STONE.darkened(0.12))
	var along := Vector2(1.0, 0.5).normalized() * 9.0 * u
	var across := Vector2(-1.0, 0.5).normalized() * 9.0 * u
	for corner in [-along, -across, across, along]:  # back to front
		_box(mb, foot + corner, 1.8 * u, 1.6 * u, 3.5 * u, STONE)


## An upright box with a diamond footprint (half width `wx`), from height `z` to `z + h`: its two fronts
## shaded, its top lit.
static func _box(mb: MeshBuilder, foot: Vector2, wx: float, z: float, h: float, col: Color) -> void:
	var wy := wx * 0.5
	var low := foot - Vector2(0.0, z)
	var high := foot - Vector2(0.0, z + h)
	var w := Vector2(-wx, 0.0)
	var sd := Vector2(0.0, wy)
	var e := Vector2(wx, 0.0)
	var n := Vector2(0.0, -wy)
	mb.polygon(PackedVector2Array([high + w, high + sd, low + sd, low + w]), col.darkened(0.2))
	mb.polygon(PackedVector2Array([high + sd, high + e, low + e, low + sd]), col.darkened(0.36))
	mb.polygon(PackedVector2Array([high + n, high + e, high + sd, high + w]), col.lightened(0.06))


## A pyramid roof on a diamond (half width `wx`) at height `z`, `rh` high.
static func _pyramid(mb: MeshBuilder, foot: Vector2, wx: float, z: float, rh: float, col: Color) -> void:
	var base := foot - Vector2(0.0, z)
	var apex := base - Vector2(0.0, rh)
	var wy := wx * 0.5
	var w := base + Vector2(-wx, 0.0)
	var sd := base + Vector2(0.0, wy)
	var e := base + Vector2(wx, 0.0)
	var n := base + Vector2(0.0, -wy)
	mb.polygon(PackedVector2Array([w, n, apex]), col.lightened(0.12))
	mb.polygon(PackedVector2Array([n, e, apex]), col.darkened(0.05))
	mb.polygon(PackedVector2Array([w, sd, apex]), col.darkened(0.15))
	mb.polygon(PackedVector2Array([sd, e, apex]), col.darkened(0.32))


## A hero's portrait cut to a disc (its face: the upper middle of the picture), made once per pantheon.
static func hero_token(pantheon: String) -> Texture2D:
	if _tokens.has(pantheon):
		return _tokens[pantheon]
	var tex: Texture2D = null
	var path := Heroes.portrait_path(pantheon)
	var src: Image = (load(path) as Texture2D).get_image() if path != "" else null
	if src != null:
		if src.is_compressed():
			src.decompress()
		src.convert(Image.FORMAT_RGBA8)
		var side := mini(src.get_width(), src.get_height())
		var cut := int(side * 0.62)
		var img := src.get_region(Rect2i((src.get_width() - cut) / 2, int(side * 0.04), cut, cut))
		var n := 128
		img.resize(n, n, Image.INTERPOLATE_LANCZOS)
		var half := n / 2.0
		for y in n:
			for x in n:
				var dist := Vector2(x + 0.5 - half, y + 0.5 - half).length()
				var a := clampf(half - dist, 0.0, 1.0)
				if a < 1.0:
					var px := img.get_pixel(x, y)
					px.a *= a
					img.set_pixel(x, y, px)
		img.generate_mipmaps()
		tex = ImageTexture.create_from_image(img)
	_tokens[pantheon] = tex
	return tex


## A picture of the mechanics' art if it exists (cached), else null.
func art(path: String) -> Texture2D:
	if not _art.has(path):
		_art[path] = load(path) if ResourceLoader.exists(path) else null
	return _art[path]


## A small pennant in the player's colour on the heart of their largest region.
func _add_pennant(mb: MeshBuilder, foot: Vector2, scale: float, color: Color) -> void:
	var pole := 30.0 * scale
	var top := foot - Vector2(0.0, pole)
	mb.line(foot, top, Color(0.18, 0.12, 0.08), maxf(1.5, 1.6 * scale))
	mb.circle(top, maxf(1.5, 1.4 * scale), Color(0.9, 0.75, 0.35), 8)
	var length := 16.0 * scale
	var height := 8.0 * scale
	var shape := PackedVector2Array([top + Vector2(0.0, 1.0 * scale), top + Vector2(length * 0.5, 2.2 * scale),
		top + Vector2(length, 1.6 * scale), top + Vector2(length, 1.0 * scale + height * 0.15 + 1.6 * scale),
		top + Vector2(length * 0.5, 1.0 * scale + height * 0.58 + 1.2 * scale), top + Vector2(0.0, 1.0 * scale + height)])
	mb.polygon(shape, color)
	mb.polyline(shape + PackedVector2Array([shape[0]]), color.darkened(0.45), maxf(1.0, 0.8 * scale))


## A dome of light over each warded territory (the last frame of the ward effect), or a ring.
func _draw_wards(ci: CanvasItem, scale: float) -> void:
	var sheet := Looks.fx("ward_dome")
	for t in state.wards:
		if state.wards[t]["player"] != owners[t] or not is_seen(t):
			continue
		if sheet == null:
			continue
		var n := Looks.fx_frames(sheet)
		var side := 46.0 * scale
		var c := territory_screen_pos(t) - Vector2(0.0, 12.0 * scale)
		var region := Rect2((n - 1) * sheet.get_height(), 0, sheet.get_height(), sheet.get_height())
		var rect := Rect2(c - Vector2(side, side) / 2.0, Vector2(side, side))
		ci.draw_texture_rect_region(sheet, rect, region, Color(1.3, 1.5, 1.8, 0.85))
		# a glowing rim where the dome meets the ground
		var foot := territory_screen_pos(t) + Vector2(0.0, 2.0 * scale)
		ci.draw_set_transform(foot, 0.0, Vector2(1.0, 0.42))
		ci.draw_arc(Vector2.ZERO, side * 0.42, 0.0, TAU, 36, Color(0.7, 0.9, 1.0, 0.4), 5.0 * scale, true)
		ci.draw_arc(Vector2.ZERO, side * 0.42, 0.0, TAU, 36, Color(0.9, 0.97, 1.0, 0.8), 1.6 * scale, true)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _count_at(base: Vector2, w: float) -> Array:
	var r := clampf(w * 0.5, 7.0, 13.0)
	return [base + Vector2(w * 0.75 + r * 0.4, -r * 0.2), r]


func _draw_count_text(ci: CanvasItem, t: int, base: Vector2, w: float, font: Font) -> void:
	var at_r := _count_at(base, w)
	var at: Vector2 = at_r[0]
	var r: float = at_r[1]
	if state.wards.has(t) and state.wards[t]["player"] == owners[t] and Looks.fx("ward_dome") == null:
		ci.draw_arc(at, r + 4.0, 0.0, TAU, 24, Color(0.75, 0.9, 1.0, 0.9), 2.0, true)
	var text := str(dice[t])
	var fs := int(r * 1.35)
	var size_t := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	ci.draw_string(font, at + Vector2(-size_t.x / 2.0, fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


## The effects: flashes over territories, effect sheets (dust, lightning, motes…) and rising numbers.
func _paint_fx(ci: CanvasItem) -> void:
	if realm == null:
		return
	if not _flashes.is_empty():
		var mb := MeshBuilder.new()
		for f in _flashes:
			var t: int = f["t"]
			var k: float = 1.0 - f["age"] / f["life"]
			var col := Color(f["color"], k * 0.75)
			var lift := _lift(t)
			for c in realm.territories[t].cells:
				mb.polygon(_offset(_shape, _cell_center(c) - Vector2(0.0, lift)), col)
		_fx_mesh = mb.build()
		ci.draw_set_transform_matrix(_xf)
		ci.draw_mesh(_fx_mesh, null)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	_draw_effects(ci, _xf.get_scale().x)
	_draw_floaters(ci)


func _draw_effects(ci: CanvasItem, scale: float) -> void:
	for e in _effects:
		var sheet: Texture2D = e["sheet"]
		var n := Looks.fx_frames(sheet)
		var frame := mini(n - 1, int(e["age"] / e["life"] * n))
		var side: float = e["size"] * scale
		var c := territory_screen_pos(e["t"]) - Vector2(0.0, e["rise"] * scale)
		var tint := Color.WHITE
		match e["name"]:
			"dust":
				tint = Color(1.9, 1.7, 1.4)  # the painted dust is dark: lift it to a sandy cloud
			"lightning":
				_draw_bolt(ci, territory_screen_pos(e["t"]), side, e["age"] / e["life"], e["seed"], scale)
				tint = Color(1.6, 1.7, 2.0)
		ci.draw_texture_rect_region(sheet, Rect2(c - Vector2(side, side) / 2.0, Vector2(side, side)),
			Rect2(frame * sheet.get_height(), 0, sheet.get_height(), sheet.get_height()), tint)


## A jagged bolt from the sky onto `foot`, bright at first, flickering out (with the lightning sheet).
func _draw_bolt(ci: CanvasItem, foot: Vector2, length: float, k: float, seed_value: int, scale: float) -> void:
	if k > 0.6 or (k > 0.25 and int(k * 40.0) % 3 == 0):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pts := PackedVector2Array()
	var top := foot - Vector2(rng.randf_range(-0.2, 0.2) * length, length * 1.3)
	for i in 9:
		var f := i / 8.0
		var p := top.lerp(foot, f)
		if i > 0 and i < 8:
			p.x += rng.randf_range(-0.12, 0.12) * length
		pts.append(p)
	var fade := 1.0 - k / 0.6
	ci.draw_polyline(pts, Color(0.55, 0.75, 1.0, 0.35 * fade), 9.0 * scale, true)
	ci.draw_polyline(pts, Color(0.8, 0.9, 1.0, 0.8 * fade), 3.5 * scale, true)
	ci.draw_polyline(pts, Color(1, 1, 1, fade), 1.5 * scale, true)
	ci.draw_circle(foot, length * 0.18 * fade, Color(0.85, 0.92, 1.0, 0.35 * fade))


func _draw_floaters(ci: CanvasItem) -> void:
	var font := UiTheme.bold_font()
	for f in _floaters:
		var k: float = f["age"] / f["life"]
		var pos := territory_screen_pos(f["t"]) + Vector2(0.0, -30.0 - 40.0 * k)
		var col: Color = f["color"]
		col.a = 1.0 - k * k
		var fs := 22
		var text: String = f["text"]
		var sz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		ci.draw_string_outline(font, pos - Vector2(sz.x / 2.0, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, col.a * 0.8))
		ci.draw_string(font, pos - Vector2(sz.x / 2.0, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
