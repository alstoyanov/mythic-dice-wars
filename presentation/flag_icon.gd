class_name FlagIcon
extends Control
## A small flag drawn in code (no image files) for the language buttons. It fills whatever rectangle it
## is given. Portuguese shows the flag of Brazil, where most of its speakers live.

const SPAIN_RED := Color("c60b1e")
const SPAIN_YELLOW := Color("ffc400")
const GERMANY_RED := Color("dd0000")
const GERMANY_GOLD := Color("ffce00")
const FRANCE_BLUE := Color("0055a4")
const FRANCE_RED := Color("ef4135")
const BULGARIA_GREEN := Color("00966e")
const BULGARIA_RED := Color("d62612")
const UK_BLUE := Color("012169")
const UK_RED := Color("c8102e")
const RUSSIA_BLUE := Color("0039a6")
const RUSSIA_RED := Color("d52b1e")
const ITALY_GREEN := Color("009246")
const ITALY_RED := Color("ce2b37")
const BRAZIL_GREEN := Color("009c3b")
const BRAZIL_YELLOW := Color("ffdf00")
const BRAZIL_BLUE := Color("002776")
const CHINA_RED := Color("de2910")
const CHINA_YELLOW := Color("ffde00")
const JAPAN_RED := Color("bc002d")

var code: String = "en"


func _init(p_code: String = "en") -> void:
	code = p_code
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var w := size.x
	var h := size.y
	match code:
		"es":
			draw_rect(Rect2(0, 0, w, h), SPAIN_RED)
			draw_rect(Rect2(0, h * 0.25, w, h * 0.5), SPAIN_YELLOW)
		"de":
			draw_rect(Rect2(0, 0, w, h / 3.0), Color.BLACK)
			draw_rect(Rect2(0, h / 3.0, w, h / 3.0), GERMANY_RED)
			draw_rect(Rect2(0, h * 2.0 / 3.0, w, h / 3.0 + 1.0), GERMANY_GOLD)
		"fr":
			draw_rect(Rect2(0, 0, w / 3.0, h), FRANCE_BLUE)
			draw_rect(Rect2(w / 3.0, 0, w / 3.0, h), Color.WHITE)
			draw_rect(Rect2(w * 2.0 / 3.0, 0, w / 3.0 + 1.0, h), FRANCE_RED)
		"bg":
			draw_rect(Rect2(0, 0, w, h / 3.0), Color.WHITE)
			draw_rect(Rect2(0, h / 3.0, w, h / 3.0), BULGARIA_GREEN)
			draw_rect(Rect2(0, h * 2.0 / 3.0, w, h / 3.0 + 1.0), BULGARIA_RED)
		"ru":
			draw_rect(Rect2(0, 0, w, h / 3.0), Color.WHITE)
			draw_rect(Rect2(0, h / 3.0, w, h / 3.0), RUSSIA_BLUE)
			draw_rect(Rect2(0, h * 2.0 / 3.0, w, h / 3.0 + 1.0), RUSSIA_RED)
		"it":
			draw_rect(Rect2(0, 0, w / 3.0, h), ITALY_GREEN)
			draw_rect(Rect2(w / 3.0, 0, w / 3.0, h), Color.WHITE)
			draw_rect(Rect2(w * 2.0 / 3.0, 0, w / 3.0 + 1.0, h), ITALY_RED)
		"pt":
			_draw_brazil(w, h)
		"zh":
			_draw_china(w, h)
		"ja":
			draw_rect(Rect2(0, 0, w, h), Color.WHITE)
			draw_circle(Vector2(w, h) / 2.0, h * 0.3, JAPAN_RED, true, -1.0, true)
		_:
			_draw_union_jack(w, h)
	draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.35), false, 1.5)  # thin outline so white stripes show


func _draw_union_jack(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), UK_BLUE)
	var top_left := Vector2.ZERO
	var top_right := Vector2(w, 0)
	var bottom_left := Vector2(0, h)
	var bottom_right := Vector2(w, h)
	draw_line(top_left, bottom_right, Color.WHITE, h * 0.22)
	draw_line(top_right, bottom_left, Color.WHITE, h * 0.22)
	draw_line(top_left, bottom_right, UK_RED, h * 0.08)
	draw_line(top_right, bottom_left, UK_RED, h * 0.08)
	draw_rect(Rect2(0, h * 0.5 - h * 0.17, w, h * 0.34), Color.WHITE)
	draw_rect(Rect2(w * 0.5 - h * 0.17, 0, h * 0.34, h), Color.WHITE)
	draw_rect(Rect2(0, h * 0.5 - h * 0.1, w, h * 0.2), UK_RED)
	draw_rect(Rect2(w * 0.5 - h * 0.1, 0, h * 0.2, h), UK_RED)


## Green field, yellow diamond, blue globe with a white band across it.
func _draw_brazil(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), BRAZIL_GREEN)
	var c := Vector2(w, h) / 2.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(w * 0.08, c.y), Vector2(c.x, h * 0.1), Vector2(w * 0.92, c.y), Vector2(c.x, h * 0.9)]), BRAZIL_YELLOW)
	var r := h * 0.25
	draw_circle(c, r, BRAZIL_BLUE, true, -1.0, true)
	# The band is part of a larger circle whose centre lies below the globe.
	var band_centre := c + Vector2(-r * 0.6, r * 2.2)
	var band_radius := r * 2.55
	var points := PackedVector2Array()
	for i in 41:
		var p := band_centre + Vector2.from_angle(lerpf(-PI * 0.75, -PI * 0.25, i / 40.0)) * band_radius
		if p.distance_to(c) < r * 0.96:
			points.append(p)
	if points.size() >= 2:
		draw_polyline(points, Color.WHITE, maxf(1.5, h * 0.06), true)


## Red field, a large yellow star and four small ones turned towards it (30 x 20 grid of the real flag).
func _draw_china(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), CHINA_RED)
	var unit := Vector2(w / 30.0, h / 20.0)
	var big := Vector2(5, 5) * unit
	_draw_star(big, h * 3.0 / 20.0, -PI / 2.0)
	for p in [Vector2(10, 2), Vector2(12, 4), Vector2(12, 7), Vector2(10, 9)]:
		var centre: Vector2 = p * unit
		_draw_star(centre, h / 20.0, (big - centre).angle())


func _draw_star(centre: Vector2, radius: float, point_angle: float) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var r := radius if i % 2 == 0 else radius * 0.382
		points.append(centre + Vector2.from_angle(point_angle + i * TAU / 10.0) * r)
	draw_colored_polygon(points, CHINA_YELLOW)
