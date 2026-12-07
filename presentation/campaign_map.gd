class_name CampaignMap
extends Control
## A campaign's map on the campaign screen: its painting (assets/campaigns/<id>/map.jpg, else the realm's
## menu painting), the road through its six battles and a medallion for each: won (a mark), the next one
## (glowing), later ones (locked, dim) and the chosen one (ringed). Clicking an open medallion picks it.

signal picked(battle: int)

var campaign_id: String
var selected: int = 0
var _picture: Texture2D
var _painted := false  # the campaign's own map (not the realm's painting)
var _time := 0.0


func _init(id: String) -> void:
	campaign_id = id
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var path := "res://assets/campaigns/%s/map.jpg" % id
	_painted = ResourceLoader.exists(path)
	if not _painted:
		var ui: Dictionary = Looks.of(CampaignCatalog.campaign(id)["enemy"])["ui"]
		path = ui["background"] if ResourceLoader.exists(ui["background"]) else ui["background_portrait"]
	if ResourceLoader.exists(path):
		_picture = load(path)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()  # the next battle's glow


## The part of the painting shown: it covers the map, cut to its shape.
func _shown() -> Rect2:
	var tex := Vector2(_picture.get_size())
	var shown := size / maxf(size.x / tex.x, size.y / tex.y)
	return Rect2((tex - shown) / 2.0, shown)


## The medallions stand on the painting's landmarks, so they follow its cut.
func _node_pos(i: int) -> Vector2:
	var at := CampaignCatalog.node(campaign_id, i)
	if _picture == null:
		return at * size
	var shown := _shown()
	return (at * Vector2(_picture.get_size()) - shown.position) / shown.size * size


func _radius() -> float:
	return clampf(minf(size.x, size.y) * 0.065, 13.0, 30.0)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if _picture != null:
		draw_texture_rect_region(_picture, rect, _shown())
		draw_rect(rect, Color(0, 0, 0, 0.12 if _painted else 0.25))
	else:
		draw_rect(rect, Color(0.12, 0.1, 0.09))
	var accent: Color = UiTheme.current_palette()["accent"]
	var won := CampaignProgress.won_in(campaign_id)
	var r := _radius()
	# The road: dashes, gold where it has been walked.
	for i in CampaignCatalog.BATTLES - 1:
		var a := _node_pos(i)
		var b := _node_pos(i + 1)
		var walked := i + 1 <= won
		var dashes := int(a.distance_to(b) / 12.0)
		for k in dashes:
			if k % 2 == 0:
				var p := a.lerp(b, float(k) / dashes)
				var q := a.lerp(b, float(k + 1) / dashes)
				draw_line(p, q, Color(0, 0, 0, 0.5), 5.0, true)
				draw_line(p, q, accent if walked else Color(1, 1, 1, 0.7), 2.5, true)
	var font := UiTheme.bold_font()
	for i in CampaignCatalog.BATTLES:
		var c := _node_pos(i)
		var open := CampaignProgress.is_battle_open(campaign_id, i)
		var done := i < won
		if i == won and open:
			var pulse := 0.5 + 0.5 * sin(_time * 3.0)
			draw_circle(c, r * (1.35 + 0.15 * pulse), Color(accent, 0.25 + 0.2 * pulse))
		draw_circle(c + Vector2(0, 3), r, Color(0, 0, 0, 0.5))
		var fill := accent.darkened(0.15) if done else (Color("3a2f28") if open else Color("2a2a2a"))
		draw_circle(c, r, fill)
		draw_arc(c, r, 0.0, TAU, 32, accent.lightened(0.3) if open else Color(0.5, 0.5, 0.5), 2.5, true)
		if i == selected:
			draw_arc(c, r + 5.0, 0.0, TAU, 40, Color.WHITE, 3.0, true)
		var text := str(i + 1)
		var fs := int(r * 1.05)
		var tsize := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var col := Color("1d1712") if done else (Color.WHITE if open else Color(0.6, 0.6, 0.6))
		draw_string(font, c + Vector2(-tsize.x / 2.0, fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		if done:  # a small mark: won
			var m := c + Vector2(r * 0.7, -r * 0.7)
			draw_circle(m, r * 0.38, Color("2f8a4a"))
			draw_polyline(PackedVector2Array([m + Vector2(-r * 0.18, 0.0), m + Vector2(-r * 0.04, r * 0.15), m + Vector2(r * 0.2, -r * 0.16)]),
				Color.WHITE, 2.0, true)


func _gui_input(event: InputEvent) -> void:
	var press: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var tap: bool = event is InputEventScreenTouch and event.pressed
	if not (press or tap):
		return
	for i in CampaignCatalog.BATTLES:
		if event.position.distance_to(_node_pos(i)) <= _radius() * 1.4 and CampaignProgress.is_battle_open(campaign_id, i):
			selected = i
			Sound.play("toggle")
			picked.emit(i)
			accept_event()
			return
