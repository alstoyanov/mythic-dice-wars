class_name WarPicture
extends Control
## The small drawn pictures of New War's choices (MiniRealm draws the islands):
##  * RIVALS: `value` dice of other pantheons, one per rival;
##  * SKILL: `value` crossed swords (the rivals' level, 1 to 3);
##  * TURNS: stacks of dice in the players' colours, growing for the later players when `value` is 1 (a head start);
##  * PANTHEON: the realm's painting with its die in front (`id`: the pantheon);
##  * PICTURE: a picture (`id`: its path), covering the space, or fitted inside it when `value` is 1.

enum Kind { RIVALS, SKILL, TURNS, PANTHEON, PICTURE }

var kind: Kind
var value: int
var id: String
var _textures: Array[Texture2D] = []
var _back: Texture2D


func _init(picture_kind: Kind, picture_value: int = 0, picture_id: String = "") -> void:
	kind = picture_kind
	value = picture_value
	id = picture_id
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = kind == Kind.PANTHEON or (kind == Kind.PICTURE and value == 0)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	match kind:
		Kind.RIVALS:
			var others: Array = GodCatalog.PANTHEONS.filter(func(p: Dictionary) -> bool: return p["id"] != GameSettings.pantheon)
			for i in value:
				_textures.append(DiceArt.face(others[i % others.size()]["dice"], i % 6 + 1))
		Kind.SKILL:
			_textures.append(Looks.icon("attack"))
		Kind.PANTHEON:
			var ui: Dictionary = Looks.of(id)["ui"]
			var path: String = ui["tile"] if ResourceLoader.exists(ui["tile"]) else ui["background"]
			_back = load(path) if ResourceLoader.exists(path) else null
			_textures.append(DiceArt.face(GodCatalog.pantheon(id)["dice"], 1))
		Kind.PICTURE:
			_back = load(id) if ResourceLoader.exists(id) else null


func _draw() -> void:
	match kind:
		Kind.RIVALS:
			_draw_rivals()
		Kind.SKILL:
			_draw_skill()
		Kind.TURNS:
			_draw_turns()
		Kind.PANTHEON:
			_draw_cover(_back)
			draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.18))
			var side := minf(size.x, size.y) * 0.62
			var at := (size - Vector2(side, side)) / 2.0
			draw_rect(Rect2(at + Vector2(3, 5), Vector2(side, side)), Color(0, 0, 0, 0.35))
			if _textures[0] != null:
				draw_texture_rect(_textures[0], Rect2(at, Vector2(side, side)), false)
		Kind.PICTURE:
			if value == 1:
				_draw_fit(_back)
			else:
				_draw_cover(_back)


## The rivals' dice: one row up to 2, else two rows.
func _draw_rivals() -> void:
	var rows := 1 if value <= 2 else 2
	var per_row := ceili(value / float(rows))
	var side := minf(size.x / (per_row + 0.15 * (per_row - 1)), size.y / (rows + 0.15 * (rows - 1)))
	side = minf(side, size.y * 0.7)
	var gap := side * 0.15
	for i in value:
		var row := i / per_row
		var in_row := mini(per_row, value - row * per_row)
		var width := in_row * side + (in_row - 1) * gap
		var height := rows * side + (rows - 1) * gap
		var at := Vector2((size.x - width) / 2.0 + (i % per_row) * (side + gap), (size.y - height) / 2.0 + row * (side + gap))
		if _textures[i] != null:
			draw_texture_rect(_textures[i], Rect2(at, Vector2(side, side)), false)


## Crossed swords, one more for each level: side by side, a little overlapped.
func _draw_skill() -> void:
	var tex := _textures[0]
	var side := minf(size.y * 0.9, size.x / (1.0 + 0.62 * (value - 1)))
	var width := side * (1.0 + 0.62 * (value - 1))
	for i in value:
		var at := Vector2((size.x - width) / 2.0 + i * side * 0.62, (size.y - side) / 2.0)
		if tex != null:
			draw_texture_rect(tex, Rect2(at, Vector2(side, side)), false)
		else:
			draw_circle(at + Vector2(side, side) / 2.0, side * 0.3, Color(1, 1, 1, 0.8))


## Four stacks of dice in the players' colours: 2 each, or 1 to 4 (the later players' head start).
func _draw_turns() -> void:
	var heights := [1, 2, 3, 4] if value == 1 else [2, 2, 2, 2]
	var cols := heights.size()
	var side := minf(size.x / (cols * 1.35), size.y / 5.3)
	var gap := side * 0.35
	var width := cols * side + (cols - 1) * gap
	var base := (size.y - 5.2 * side) / 2.0 + 4.1 * side
	for c in cols:
		var x := (size.x - width) / 2.0 + c * (side + gap)
		var colour := Looks.player_color(c)
		for k in heights[c]:
			var r := Rect2(x, base - (k + 1) * side * 1.02, side, side)
			draw_rect(r, colour)
			draw_rect(Rect2(r.position, Vector2(side, side * 0.22)), colour.lightened(0.3))
			draw_rect(r, Color(0, 0, 0, 0.55), false, maxf(1.0, side * 0.06))
			draw_circle(r.get_center(), side * 0.12, Color(1, 1, 1, 0.9))
		# The order of play under the stacks.
		var font := get_theme_default_font()
		var fs := int(maxf(8.0, side * 0.85))
		var text := str(c + 1)
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(x + (side - w) / 2.0, base + fs * 0.95), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
			Color(1, 1, 1, 0.75))


func _draw_cover(tex: Texture2D) -> void:
	if tex == null:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.15, 0.12, 0.1))
		return
	var t := Vector2(tex.get_size())
	var shown := size / maxf(size.x / t.x, size.y / t.y)
	draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), Rect2((t - shown) / 2.0, shown))


func _draw_fit(tex: Texture2D) -> void:
	if tex == null:
		return
	var t := Vector2(tex.get_size())
	var k := minf(size.x / t.x, size.y / t.y)
	draw_texture_rect(tex, Rect2((size - t * k) / 2.0, t * k), false)
