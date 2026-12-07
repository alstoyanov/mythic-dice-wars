class_name HelpStage
extends Control
## How to play's pictures: small scenes drawn in code that play in a loop, each showing one rule
## (a conquest, a roll, reinforcements, the fog…), or a slideshow of a mythic rule's pictures.
## Everything is drawn on a 640 × 360 canvas, scaled to fit the control and centred.

enum Kind { GOAL, ATTACK, ROLL, CONQUER, REINFORCE, TURN_ORDER, FOG, MAP, GODS, SLIDES, EPIC, ONLINE, POINTS }

const W := 640.0
const H := 360.0
const FADE := 0.35  ## seconds: each loop fades in and out
const SLIDE := 2.8  ## seconds a slide is shown
const LOOPS := {
	Kind.GOAL: 7.5, Kind.ATTACK: 6.5, Kind.ROLL: 9.0, Kind.CONQUER: 9.0, Kind.REINFORCE: 8.0, Kind.TURN_ORDER: 6.0,
	Kind.FOG: 8.0, Kind.MAP: 9.0, Kind.GODS: 9.0, Kind.EPIC: 8.0, Kind.ONLINE: 8.0, Kind.POINTS: 6.5,
}
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]
## The board of the reinforcement and fog scenes: ten lands (axial hex coordinates).
const BOARD: Array[Vector2i] = [Vector2i(-2, 1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 0), Vector2i(0, -1),
	Vector2i(0, 1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(2, -1), Vector2i(2, 0)]

var kind := Kind.GOAL
var slides: Array = []  ## SLIDES: [{"path", "title", "text"}]

var _t := 0.0
var _r := 44.0  ## a land's radius in this scene
var _xf := Transform2D.IDENTITY  ## canvas -> control
var _font: Font
var _textures: Dictionary = {}
var _realm: MiniRealm


func _ready() -> void:
	clip_contents = true
	_font = get_theme_font("font", "Label")


func show_kind(k: Kind, slide_list: Array = []) -> void:
	kind = k
	slides = slide_list
	_t = 0.0
	if _realm != null:
		_realm.queue_free()
		_realm = null
	if k == Kind.EPIC:
		_realm = MiniRealm.new(GameSettings.grid, 64, 4, false, 11, 5)
		add_child(_realm)
	queue_redraw()


func _loop() -> float:
	return slides.size() * SLIDE if kind == Kind.SLIDES else float(LOOPS.get(kind, 6.0))


func _process(delta: float) -> void:
	_t += delta
	var u := fmod(_t, _loop())
	modulate.a = minf(smoothstep(0.0, FADE, u), 1.0 - smoothstep(_loop() - FADE, _loop(), u))
	if kind == Kind.SLIDES:
		modulate.a = 1.0
	if _realm != null:
		_epic_camera(u)
	queue_redraw()


func _draw() -> void:
	var s := minf(size.x / W, size.y / H)
	var base := Transform2D(0.0, Vector2(s, s), 0.0, (size - Vector2(W, H) * s) / 2.0)
	_xf = base
	draw_set_transform_matrix(_xf)
	_r = 44.0
	var u := fmod(_t, _loop())
	match kind:
		Kind.GOAL: _goal(u)
		Kind.ATTACK: _attack(u)
		Kind.ROLL: _roll(u)
		Kind.CONQUER: _conquer(u)
		Kind.REINFORCE: _reinforce(u)
		Kind.TURN_ORDER: _turn_order(u)
		Kind.FOG: _fog(u)
		Kind.MAP: _map(u)
		Kind.GODS: _gods(u)
		Kind.SLIDES: _slides(u)
		Kind.ONLINE: _online(u)
		Kind.POINTS: _points(u)
	draw_set_transform_matrix(Transform2D.IDENTITY)


# --- The scenes -------------------------------------------------------------------------------------

## Red takes the island land by land; a crown.
func _goal(u: float) -> void:
	_r = 60.0
	var cells: Array[Vector2i] = [Vector2i.ZERO]
	cells.append_array(DIRS)
	var pos := _layout(cells, Vector2(320, 175))
	var owners := [0, 1, 2, 3, 1, 3, 2]
	var dice := [3, 2, 4, 2, 3, 2, 3]
	var who: Array[int] = []
	for i in pos.size():
		var at := 0.8 + (i - 1) * 0.7  # land 0 is red from the start, then 1, 2… fall in turn
		who.append(0 if i == 0 or u >= at else owners[i])
		_land(pos[i], who[i], 0.0, 1.0 + (_bump(u - at, 0.35) * 0.12 if i > 0 else 0.0))
	for i in pos.size():
		_stack(pos[i], dice[i], who[i])
	var c := _ease_back(clampf((u - 5.2) / 0.5, 0.0, 1.0))
	if c > 0.0:
		var top := Vector2(320, 175)
		draw_circle(top, 75.0 * c, Color(0, 0, 0, 0.45 * c))
		for i in 16:
			var a := TAU * i / 16.0 + u * 0.4
			draw_line(top + Vector2.from_angle(a) * 60.0 * c, top + Vector2.from_angle(a) * 100.0 * c, Color(1, 0.85, 0.4, 0.55 * c), 4.0, true)
		_picture("res://assets/ui/icons/crown.png", top, 110.0 * c)


## Pick your land with 2+ dice, then a neighbour: an arrow.
func _attack(u: float) -> void:
	_r = 60.0
	var cells: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 0), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(1, 0)]
	var pos := _layout(cells, Vector2(330, 190))
	var owners := [0, 1, 2, 0, 1, 2]
	var dice := [4, 2, 3, 1, 3, 2]
	var picked := u >= 1.1
	var aimed := u >= 2.4
	for i in pos.size():
		var glow := 0.0
		if i == 0 and picked:
			glow = 1.0
		elif (i == 1 or i == 2) and picked and not (aimed and i == 2):
			glow = 0.45 + 0.35 * sin(u * 7.0)
		_land(pos[i], owners[i], glow)
	for i in pos.size():
		_stack(pos[i], dice[i], owners[i])
	if aimed:
		_arrow(pos[0], pos[1], clampf((u - 2.4) / 0.5, 0.0, 1.0), Color(1, 0.9, 0.5))
	var rest := Vector2(560, 330)
	var hand := rest
	if u < 1.1:
		hand = rest.lerp(pos[0], _ease(clampf((u - 0.2) / 0.8, 0.0, 1.0)))
	elif u < 2.4:
		hand = pos[0].lerp(pos[1], _ease(clampf((u - 1.5) / 0.8, 0.0, 1.0)))
	else:
		hand = pos[1]
	_pointer(hand, [1.1, 2.4], u)


## Both sides roll; the higher total wins; a tie goes to the defender.
func _roll(u: float) -> void:
	var round_i := 0 if u < 4.5 else 1
	var v := u if round_i == 0 else u - 4.5
	var reds: Array = [[6, 5, 3, 4], [4, 2, 3]][round_i]
	var blues: Array = [[2, 5, 3], [3, 4, 2]][round_i]
	var red_total := 0
	var blue_total := 0
	for x: int in reds:
		red_total += x
	for x: int in blues:
		blue_total += x
	_text(Vector2(160, 80), "Attacker", 20, Color(1, 1, 1, 0.75))
	_text(Vector2(480, 80), "Defender", 20, Color(1, 1, 1, 0.75))
	_text(Vector2(320, 175), "VS", 34, Color(1, 0.85, 0.4))
	var attacker_wins := red_total > blue_total
	if v > 2.1:
		var glow := 0.6 + 0.4 * sin(v * 6.0)
		var x := 160.0 if attacker_wins else 480.0
		var half := (reds.size() if attacker_wins else blues.size()) * 28.0 + 14.0
		_round_rect(Rect2(x - half, 125, half * 2.0, 90), Color(1, 0.85, 0.4, 0.9 * glow), 3.0)
	_dice_row(Vector2(160, 170), reds, 0, v, round_i)
	_dice_row(Vector2(480, 170), blues, 1, v, round_i + 7)
	if v > 1.3:
		var k := clampf((v - 1.3) / 0.5, 0.0, 1.0)
		_text(Vector2(160, 268), str(roundi(red_total * k)), 40, Looks.player_color(0).lightened(0.3))
		_text(Vector2(480, 268), str(roundi(blue_total * k)), 40, Looks.player_color(1).lightened(0.3))
	if v > 2.1:
		var line := "The attacker wins" if attacker_wins else "A tie: the defender wins"
		_text(Vector2(320, 330), line, 22, Color(1, 0.9, 0.6), _ease_back(clampf((v - 2.1) / 0.4, 0.0, 1.0)))


## A win (all dice but one move in) and a loss (one die stays).
func _conquer(u: float) -> void:
	_r = 78.0
	var win := u < 4.5
	var v := u if win else u - 4.5
	var a := Vector2(232, 215)
	var b := Vector2(408, 215)
	var moved := 0
	var landed := 0
	var hops: Array = []
	for i in 4:
		var at := 1.5 + i * 0.28
		if v >= at:
			moved += 1
			if v >= at + 0.45:
				landed += 1
			else:
				hops.append((v - at) / 0.45)
	var b_red := win and moved > 0
	_land(a, 0, 0.0)
	_land(b, 0 if b_red else 1, 0.0, 1.0 + _bump(v - 1.5, 0.35) * 0.1 if b_red else 1.0)
	if win:
		_stack(a, 5 - moved, 0)
		if b_red:
			_stack(b, landed, 0)
		else:
			_stack(b, 2, 1)
		for h: float in hops:
			var p := a.lerp(b, h) + Vector2(0, -sin(h * PI) * 60.0 - 20.0)
			_cube(p, _r * 0.46, 0, 6)
	else:
		var fall := clampf((v - 1.5) / 0.6, 0.0, 1.0)
		_stack(a, 1, 0)
		if fall < 1.0:
			for i in 4:
				var p := a + Vector2((i - 1.5) * 18.0, -40.0 - i * 6.0 + fall * 70.0)
				_cube(p, _r * 0.46, 0, 3 + i % 3, 1.0 - fall)
		_stack(b, 2, 1)
	if v >= 0.4:
		_arrow(a, b, clampf((v - 0.4) / 0.45, 0.0, 1.0), Color(1, 0.9, 0.5))
	if v >= 1.0:
		var pop := _ease_back(clampf((v - 1.0) / 0.4, 0.0, 1.0))
		_text(Vector2(320, 70), "Won!" if win else "Lost", 34, Color(0.55, 0.95, 0.55) if win else Color(1, 0.5, 0.45), pop)


## End turn: the largest group is counted, and as many dice drop on your lands.
func _reinforce(u: float) -> void:
	_r = 50.0
	var pos := _layout(BOARD, Vector2(320, 200))
	var owners := [0, 0, 0, 0, 1, 2, 2, 1, 0, 3]
	var dice := [2, 3, 1, 2, 3, 2, 4, 2, 1, 3]
	var group := [0, 1, 2, 3]
	var drops := [2, 8, 3, 0]  # the lands the four new dice fall on
	for i in pos.size():
		var k := group.find(i)
		var glow := 0.0
		if k >= 0 and u >= 0.9 + k * 0.4 and u < 6.5:
			glow = 0.9
		_land(pos[i], owners[i], glow)
	for i in pos.size():
		var n: int = dice[i]
		for d in drops.size():
			if drops[d] == i and u >= 3.6 + d * 0.4 + 0.35:
				n += 1
		_stack(pos[i], n, owners[i])
	for k in group.size():
		var at := 0.9 + k * 0.4
		if u >= at and u < 3.4:
			_text(pos[group[k]] + Vector2(0, -_r * 1.15), str(k + 1), 26, Color(1, 0.9, 0.55), _ease_back(clampf((u - at) / 0.3, 0.0, 1.0)))
	# The End turn button and the four dice it brings.
	var button := Vector2(545, 55)
	var pressed := u >= 2.9 and u < 3.2
	_round_rect(Rect2(button - Vector2(70, 22), Vector2(140, 44)), Color(0, 0, 0, 0.45), 0.0, true)
	_round_rect(Rect2(button - Vector2(70, 22), Vector2(140, 44)), Color(1, 0.85, 0.4, 1.0 if pressed else 0.6), 2.0)
	_picture("res://assets/ui/icons/end_turn.png", button + Vector2(-46, 0), 30.0)
	_text(button + Vector2(14, 0), "End turn", 18, Color.WHITE)
	if u >= 3.1 and u < 6.8:
		_text(button + Vector2(0, 46), "+4", 30, Color(1, 0.9, 0.55), _ease_back(clampf((u - 3.1) / 0.3, 0.0, 1.0)))
	for d in drops.size():
		var at := 3.6 + d * 0.4
		if u >= at and u < at + 0.35:
			var k := (u - at) / 0.35
			var target: Vector2 = pos[drops[d]] + Vector2(0, -30)
			_cube(target + Vector2(0, -120.0 * (1.0 - k * k)), _r * 0.46, 0, 1 + d)
	_pointer(button + Vector2(30, 6), [2.9], u, u >= 2.3 and u < 3.6)


## Later players begin with more dice.
func _turn_order(u: float) -> void:
	var extra: Array[int] = [0, 1, 2, 3]
	for row in 4:
		var y := 75.0 + row * 70.0
		var color := Looks.player_color(row)
		draw_circle(Vector2(150, y), 22.0, color)
		draw_arc(Vector2(150, y), 22.0, 0.0, TAU, 32, Color(1, 1, 1, 0.8), 2.0, true)
		_text(Vector2(150, y), str(row + 1), 22, Color.WHITE)
		_text(Vector2(225, y), ["1st", "2nd", "3rd", "4th"][row], 18, Color(1, 1, 1, 0.7))
		if extra[row] == 0:
			_text(Vector2(330, y), "no head start", 16, Color(1, 1, 1, 0.45))
		for k in extra[row]:
			var at := 0.6 + row * 0.55 + k * 0.2
			if u >= at:
				var pop := _ease_back(clampf((u - at) / 0.3, 0.0, 1.0))
				_die(Vector2(300 + k * 46.0, y), 36.0 * pop, row, 6 - k, 0.0)
	_text(Vector2(520, 75), "moves first", 16, Color(1, 1, 1, 0.55))
	_text(Vector2(520, 285), "moves last", 16, Color(1, 1, 1, 0.55))
	draw_line(Vector2(520, 100), Vector2(520, 258), Color(1, 1, 1, 0.35), 2.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(512, 256), Vector2(528, 256), Vector2(520, 268)]), Color(1, 1, 1, 0.35))


## Only your lands and their neighbours show; a conquest lifts the fog further.
func _fog(u: float) -> void:
	_r = 54.0
	var pos := _layout(BOARD, Vector2(320, 190))
	var owners := [0, 2, 1, 3, 1, 2, 3, 1, 2, 3]
	var dice := [5, 2, 3, 2, 4, 1, 3, 2, 4, 2]
	var took := u >= 3.0
	if took:
		owners[1] = 0
		dice[0] = 1
		dice[1] = 4
	var before := _seen(pos, [0])
	var after := _seen(pos, [0, 1])
	var clear: Array[float] = []
	for i in pos.size():
		clear.append(1.0 if before[i] else (clampf((u - 3.1) / 0.9, 0.0, 1.0) if after[i] else 0.0))
		_land(pos[i], owners[i], 0.0, 1.0 + (_bump(u - 3.0, 0.35) * 0.1 if i == 1 else 0.0))
	for i in pos.size():
		if clear[i] < 1.0:
			_mist(pos[i], 1.0 - clear[i], u + i)
	for i in pos.size():
		if clear[i] > 0.0:
			_stack(pos[i], dice[i], owners[i], clear[i])
	if u >= 2.2 and u < 3.3:
		_arrow(pos[0], pos[1], clampf((u - 2.2) / 0.5, 0.0, 1.0), Color(1, 0.9, 0.5))


## Zoom, drag, point at a target for the odds.
func _map(u: float) -> void:
	_r = 50.0
	var zoom := 1.0 + 0.55 * _ease(clampf(u / 1.4, 0.0, 1.0)) - 0.55 * _ease(clampf((u - 7.2) / 1.2, 0.0, 1.0))
	var pan := Vector2(90.0 * _ease(clampf((u - 2.0) / 1.5, 0.0, 1.0)), 0.0) * (1.0 - _ease(clampf((u - 7.2) / 1.2, 0.0, 1.0)))
	var cam := Transform2D(0.0, Vector2(zoom, zoom), 0.0, Vector2(320, 185) + pan) * Transform2D(0.0, Vector2(-320, -185))
	_xf = _xf * cam
	draw_set_transform_matrix(_xf)
	var pos := _layout(BOARD, Vector2(320, 185))
	var owners := [1, 0, 2, 0, 1, 2, 3, 1, 0, 3]
	var dice := [2, 5, 3, 2, 3, 2, 4, 2, 1, 3]
	var aim := u >= 4.0 and u < 7.0
	for i in pos.size():
		var glow := 0.0
		if aim and i == 1:
			glow = 1.0
		elif aim and i == 0:
			glow = 0.5 + 0.3 * sin(u * 7.0)
		_land(pos[i], owners[i], glow)
	for i in pos.size():
		_stack(pos[i], dice[i], owners[i])
	if aim:
		_arrow(pos[1], pos[0], clampf((u - 4.0) / 0.4, 0.0, 1.0), Color(1, 0.9, 0.5))
	var base := _xf * cam.affine_inverse()
	_xf = base
	draw_set_transform_matrix(_xf)
	if aim:
		var tip := cam * (pos[0] + Vector2(0, -_r * 1.6))
		var pop := _ease_back(clampf((u - 4.5) / 0.3, 0.0, 1.0))
		if pop > 0.0:
			_round_rect(Rect2(tip - Vector2(70, 22) * pop, Vector2(140, 44) * pop), Color(0.08, 0.07, 0.06, 0.92), 0.0, true)
			_round_rect(Rect2(tip - Vector2(70, 22) * pop, Vector2(140, 44) * pop), Color(1, 0.85, 0.4, 0.9), 2.0)
			_text(tip, "78% to win", 18, Color(0.6, 1.0, 0.6), pop)
	var hand := Vector2(470, 300)
	if u < 2.0:
		hand = Vector2(470, 300)
	elif u < 3.5:
		hand = Vector2(420, 240).lerp(Vector2(510, 240), _ease(clampf((u - 2.0) / 1.5, 0.0, 1.0)))
	else:
		hand = Vector2(510, 240).lerp(cam * pos[0], _ease(clampf((u - 3.5) / 0.5, 0.0, 1.0)))
	_pointer(hand, [], u, u >= 2.0 and u < 3.5)
	var chip := "Zoom" if u < 2.0 else ("Drag to look around" if u < 3.6 else ("Point at a target" if u < 7.0 else "Zoom out"))
	_round_rect(Rect2(Vector2(220, 318), Vector2(200, 34)), Color(0, 0, 0, 0.55), 0.0, true)
	_text(Vector2(320, 335), chip, 17, Color(1, 1, 1, 0.9))


## The first god from the start; the second wakes after a few conquests; favour buys miracles.
func _gods(u: float) -> void:
	var first := Vector2(200, 135)
	var second := Vector2(440, 135)
	var card := Vector2(120, 150)
	_card(first, card, GodCatalog.portrait_path(GameSettings.primary), 1.0, 1.0)
	var awake := clampf((u - 2.9) / 0.5, 0.0, 1.0)
	_card(second, card, GodCatalog.portrait_path(GameSettings.secondary), 0.35 + 0.65 * awake, awake)
	if awake < 1.0:
		_picture("res://assets/ui/icons/asleep.png", second + Vector2(card.x / 2.0 - 8, -card.y / 2.0 + 8), 44.0, 1.0 - awake)
	if u >= 2.9 and u < 3.9:
		var k := (u - 2.9) / 1.0
		draw_arc(second, 60.0 + k * 60.0, 0.0, TAU, 48, Color(1, 0.85, 0.4, 1.0 - k), 4.0, true)
	var need := MatchState.AWAKEN_CONQUESTS
	for i in need:
		var at := 0.6 + i * 0.5
		var lit := u >= at
		var p := second + Vector2((i - (need - 1) / 2.0) * 34.0, card.y / 2.0 + 26.0)
		_picture("res://assets/ui/icons/attack.png", p, 28.0 * (1.0 + _bump(u - at, 0.3) * 0.3), 1.0 if lit else 0.25)
	# Favour, then a miracle.
	var favour := 0
	for i in 6:
		if u >= 4.2 + i * 0.35:
			favour += 1
	var spent := u >= 7.0
	if spent:
		favour = 0
	var spot := Vector2(320, 300)
	_picture("res://assets/ui/icons/favour.png", spot + Vector2(-28, 0), 40.0)
	_text(spot + Vector2(18, 0), str(favour), 30, Color(1, 0.9, 0.55))
	for i in 6:
		var at := 4.2 + i * 0.35
		if u >= at and u < at + 0.6:
			var k := (u - at) / 0.6
			_text(spot + Vector2(60, -10 - k * 30.0), "+1", 18, Color(1, 0.9, 0.55, 1.0 - k))
	if u >= 7.0 and u < 8.4:
		var k := (u - 7.0) / 1.4
		var star := spot.lerp(first + Vector2(0, -20), _ease(k))
		_picture("res://assets/ui/icons/bless.png", star, 54.0 * (1.0 + sin(k * PI) * 0.4), 1.0 - k * 0.6)
		_text(first + Vector2(0, card.y / 2.0 + 26.0), "Miracle!", 22, Color(1, 0.9, 0.55), _ease_back(clampf(k * 3.0, 0.0, 1.0)))


## A mythic rule's pictures, one after another, each with its name and a line.
func _slides(u: float) -> void:
	if slides.is_empty():
		return
	var i := int(u / SLIDE) % slides.size()
	var v := fmod(u, SLIDE)
	var alpha := minf(smoothstep(0.0, 0.35, v), 1.0 - smoothstep(SLIDE - 0.35, SLIDE, v))
	var s: Dictionary = slides[i]
	var box := 190.0 * (1.0 + v * 0.02)
	var centre := Vector2(320, 135)
	draw_circle(centre, box * 0.62, Color(1, 0.85, 0.4, 0.08 * alpha))
	_picture(str(s["path"]), centre, box, alpha)
	_text(Vector2(320, 265), str(s["title"]), 26, Color(1, 0.88, 0.55, alpha))
	_text(Vector2(320, 300), str(s.get("text", "")), 18, Color(1, 1, 1, 0.85 * alpha))
	# Little dots for the slides.
	var n := slides.size()
	for k in n:
		var p := Vector2(320 + (k - (n - 1) / 2.0) * 16.0, 340)
		draw_circle(p, 4.0, Color(1, 0.85, 0.4, 0.9) if k == i else Color(1, 1, 1, 0.25))


## Players take the seats one by one, then the turn's clock runs.
func _online(u: float) -> void:
	var names := ["You", "Rival", "Rival", "Rival"]
	for i in 4:
		var p := Vector2(170 + i * 100.0, 165)
		var at := 0.5 + i * 0.7
		draw_arc(p, 34.0, 0.0, TAU, 40, Color(1, 1, 1, 0.3), 2.0, true)
		if u >= at:
			var pop := _ease_back(clampf((u - at) / 0.35, 0.0, 1.0))
			draw_circle(p, 32.0 * pop, Looks.player_color(i))
			draw_circle(p + Vector2(0, -8) * pop, 10.0 * pop, Color(1, 1, 1, 0.9))
			draw_arc(p + Vector2(0, 18) * pop, 16.0 * pop, PI, TAU, 16, Color(1, 1, 1, 0.9), 6.0 * pop, true)
			_text(p + Vector2(0, 56), names[i], 18, Color(1, 1, 1, 0.8), pop)
	if u >= 3.4:
		var pop := _ease_back(clampf((u - 3.4) / 0.4, 0.0, 1.0))
		_text(Vector2(320, 60), "The war begins", 26, Color(1, 0.88, 0.55), pop)
	if u >= 4.0:
		var k := clampf((u - 4.0) / 3.6, 0.0, 1.0)
		var p := Vector2(170, 165)
		draw_arc(p, 42.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - k), 48, Color(1, 0.85, 0.4), 5.0, true)
		_text(Vector2(320, 300), "Each turn has a clock", 18, Color(1, 1, 1, 0.75))


## Points by place: 3 for every player below you, 3 more for the winner.
func _points(u: float) -> void:
	var points: Array[int] = [12, 6, 3, 0]
	var places := ["1st", "2nd", "3rd", "4th"]
	for i in 4:
		var x := 200.0 + i * 80.0
		var k := _ease(clampf((u - 0.4 - i * 0.25) / 0.8, 0.0, 1.0))
		var h := (16.0 + points[i] * 15.0) * k
		var color := Looks.player_color(i)
		draw_rect(Rect2(x - 30, 290 - h, 60, h), color)
		draw_rect(Rect2(x - 30, 290 - h, 60, minf(h, 6.0)), color.lightened(0.3))
		_text(Vector2(x, 312), places[i], 18, Color(1, 1, 1, 0.75))
		if k > 0.0:
			_text(Vector2(x, 290 - h - 18), str(roundi(points[i] * k)), 24, Color(1, 0.9, 0.55))
	if u >= 2.0:
		_picture("res://assets/ui/icons/crown.png", Vector2(200, 290 - (16.0 + 12 * 15.0) - 52), 40.0 * _ease_back(clampf((u - 2.0) / 0.4, 0.0, 1.0)))


## An Epic realm: the camera comes close to the capital, and back.
func _epic_camera(u: float) -> void:
	_realm.size = size
	_realm.position = Vector2.ZERO
	var k := _ease(clampf((u - 1.0) / 1.6, 0.0, 1.0)) * (1.0 - _ease(clampf((u - 5.6) / 1.6, 0.0, 1.0)))
	_realm.pivot_offset = size * Vector2(0.62, 0.58)
	_realm.scale = Vector2.ONE * (1.0 + 1.6 * k)


# --- Drawing helpers --------------------------------------------------------------------------------

## Hex lands in axial coordinates around `centre`.
func _layout(cells: Array[Vector2i], centre: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var mid := Vector2.ZERO
	for c in cells:
		var p := Vector2(1.5 * _r * c.x, sqrt(3.0) * _r * (c.y + c.x / 2.0) * 0.78)
		out.append(p)
		mid += p
	mid /= cells.size()
	for i in out.size():
		out[i] += centre - mid
	return out


## Which lands show under the fog: the ones owned and their neighbours.
func _seen(pos: Array[Vector2], own: Array) -> Array[bool]:
	var out: Array[bool] = []
	for i in pos.size():
		var seen := own.has(i)
		for j: int in own:
			if pos[i].distance_to(pos[j]) < _r * 2.0:
				seen = true
		out.append(seen)
	return out


func _hex(p: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 6:
		var a := TAU * i / 6.0
		pts.append(p + Vector2(cos(a) * r, sin(a) * r * 0.78))
	return pts


func _land(p: Vector2, owner: int, glow: float = 0.0, grow: float = 1.0) -> void:
	var terrain: Dictionary = Looks.current()["terrain"]
	var r := _r * 0.97 * grow
	var fill: Color = Looks.player_color(owner).lerp(terrain["top"], 0.15)
	draw_colored_polygon(_hex(p + Vector2(0, _r * 0.22), r), Color(terrain["cliff"]).darkened(0.3))
	draw_colored_polygon(_hex(p, r), fill)
	var edge := _hex(p, r)
	edge.append(edge[0])
	draw_polyline(edge, fill.darkened(0.45), 2.0, true)
	if glow > 0.0:
		var ring := _hex(p, r * 0.9)
		ring.append(ring[0])
		draw_polyline(ring, Color(1, 0.95, 0.7, glow), 3.5, true)


func _mist(p: Vector2, alpha: float, t: float) -> void:
	draw_colored_polygon(_hex(p, _r * 0.97), Color(0.38, 0.39, 0.43, alpha))
	for k in 3:
		var o := Vector2(sin(t * 0.7 + k * 2.1), cos(t * 0.5 + k * 1.7) * 0.6) * _r * 0.3
		draw_circle(p + o, _r * (0.3 + k * 0.08), Color(0.8, 0.82, 0.86, 0.16 * alpha))


## A stack of `count` dice in a player's colour, as on the map (columns of up to 4), with its count.
func _stack(p: Vector2, count: int, owner: int, alpha: float = 1.0) -> void:
	if count <= 0:
		return
	var w := _r * 0.46
	var h := w * DiceArt.HEIGHT
	var foot := p + Vector2(0, w * 0.12)
	var front := foot + (Vector2(-0.27 * w, 0.07 * w) if count > 4 else Vector2.ZERO)
	var back := foot + Vector2(0.27 * w, -0.2 * w)
	for i in range(4, count):  # the back column first
		_cube(back - Vector2(0, (i - 4) * h), w, owner, (i * 5 + owner * 3) % 6 + 1, alpha)
	for i in mini(count, 4):
		_cube(front - Vector2(0, i * h), w, owner, (i * 5 + owner * 3) % 6 + 1, alpha)
	var badge := p + Vector2(_r * 0.62, _r * 0.22)
	draw_circle(badge, 10.0, Color(Looks.player_color(owner).darkened(0.35), alpha))
	draw_arc(badge, 10.0, 0.0, TAU, 20, Color(1, 1, 1, 0.85 * alpha), 1.5, true)
	_text(badge, str(count), 13, Color(1, 1, 1, alpha))


## A die seen from above at an angle, like the map's: its top and two sides, `foot` the middle of its base.
func _cube(foot: Vector2, w: float, owner: int, value: int, alpha: float = 1.0) -> void:
	if w <= 0.5:
		return
	var h := w * DiceArt.HEIGHT
	var c := foot - Vector2(0, h)  # the middle of the top
	var top := c + Vector2(0, -w / 4.0)
	var left := c + Vector2(-w / 2.0, 0)
	var right := c + Vector2(w / 2.0, 0)
	var bottom := c + Vector2(0, w / 4.0)
	var skin := DiceArt.classic_skin(owner)
	var faces := [[top, right - top, left - top, value, DiceArt.SIDE_SHADE[0]],
		[left, bottom - left, Vector2(0, h), value % 6 + 1, DiceArt.SIDE_SHADE[1]],
		[bottom, right - bottom, Vector2(0, h), (value + 1) % 6 + 1, DiceArt.SIDE_SHADE[2]]]
	for f in faces:
		var tex := DiceArt.face(skin, f[3])
		draw_set_transform_matrix(_xf * Transform2D(f[1], f[2], f[0]))
		if tex != null:
			var shade: float = f[4]
			draw_texture_rect(tex, Rect2(0, 0, 1, 1), false, Color(shade, shade, shade, alpha))
	draw_set_transform_matrix(_xf)
	var outline := PackedVector2Array([top, right, right + Vector2(0, h), bottom + Vector2(0, h), left + Vector2(0, h), left, top])
	draw_polyline(outline, Color(0, 0, 0, 0.45 * alpha), 1.2, true)


## One die: its face, with a darker side below.
func _die(p: Vector2, d: float, owner: int, value: int, angle: float, alpha: float = 1.0) -> void:
	if d <= 0.5:
		return
	draw_set_transform_matrix(_xf * Transform2D(angle, p))
	draw_rect(Rect2(Vector2(-d / 2.0, -d / 2.0 + d * 0.16), Vector2(d, d)), Color(Looks.player_color(owner).darkened(0.55), alpha))
	var tex := DiceArt.face(DiceArt.classic_skin(owner), value)
	if tex != null:
		draw_texture_rect(tex, Rect2(Vector2(-d / 2.0, -d / 2.0), Vector2(d, d)), false, Color(1, 1, 1, alpha))
	draw_set_transform_matrix(_xf)


## A row of dice that tumble, then settle on `values`.
func _dice_row(centre: Vector2, values: Array, owner: int, v: float, salt: int) -> void:
	var d := 46.0
	var n := values.size()
	for i in n:
		var p := centre + Vector2((i - (n - 1) / 2.0) * (d + 10.0), 0.0)
		var value: int = values[i]
		var angle := 0.0
		if v < 1.1:
			var left := 1.0 - v / 1.1
			value = (int(v * 14.0) + i * 7 + salt * 3) % 6 + 1
			angle = sin(v * 12.0 + i) * 0.5 * left
			p.y -= absf(sin(v * 9.0 + i * 1.3)) * 22.0 * left
		_die(p, d, owner, value, angle)


func _arrow(from: Vector2, to: Vector2, k: float, color: Color) -> void:
	if k <= 0.0:
		return
	var mid := (from + to) / 2.0 + Vector2(0, -from.distance_to(to) * 0.45)
	var pts := PackedVector2Array()
	var steps := 20
	for i in steps + 1:
		var t := k * i / float(steps)
		pts.append(from.lerp(mid, t).lerp(mid.lerp(to, t), t))
	draw_polyline(pts, Color(0, 0, 0, 0.35), 8.0, true)
	draw_polyline(pts, color, 5.0, true)
	var tip := pts[pts.size() - 1]
	var dir := (tip - pts[pts.size() - 2]).normalized()
	var side := dir.orthogonal()
	draw_colored_polygon(PackedVector2Array([tip + dir * 12.0, tip - dir * 6.0 + side * 10.0, tip - dir * 6.0 - side * 10.0]), color)


## A mouse pointer; a ripple where it clicks (at the times in `taps`).
func _pointer(p: Vector2, taps: Array, u: float, held: bool = false) -> void:
	for at: float in taps:
		if u >= at and u < at + 0.5:
			var k := (u - at) / 0.5
			draw_arc(p, 6.0 + k * 24.0, 0.0, TAU, 32, Color(1, 1, 1, 1.0 - k), 3.0, true)
	var shape := PackedVector2Array([Vector2(0, 0), Vector2(0, 26), Vector2(7, 20), Vector2(12, 31), Vector2(17, 29),
		Vector2(12, 18), Vector2(21, 18)])
	var pressed := held
	for at: float in taps:
		if u >= at - 0.05 and u < at + 0.15:
			pressed = true
	var s := 0.85 if pressed else 1.0
	var pts := PackedVector2Array()
	for q in shape:
		pts.append(p + q * s)
	draw_colored_polygon(pts, Color.WHITE)
	pts.append(pts[0])
	draw_polyline(pts, Color(0.1, 0.1, 0.1), 2.0, true)


func _card(p: Vector2, card: Vector2, path: String, light: float, glow: float) -> void:
	var rect := Rect2(p - card / 2.0, card)
	draw_rect(rect.grow(4.0), Color(0, 0, 0, 0.5))
	var tex := _texture(path)
	if tex != null:
		draw_texture_rect(tex, rect, false, Color(light, light, light))
	else:
		draw_rect(rect, Color(0.3, 0.3, 0.3))
	var gold := Color(1, 0.85, 0.4, 0.4 + 0.6 * glow)
	draw_rect(rect, gold, false, 3.0)


func _picture(path: String, p: Vector2, side: float, alpha: float = 1.0) -> void:
	var tex := _texture(path)
	if tex == null or side <= 0.5:
		return
	var aspect := float(tex.get_width()) / maxf(1.0, tex.get_height())
	var sz := Vector2(side, side / aspect) if aspect >= 1.0 else Vector2(side * aspect, side)
	draw_texture_rect(tex, Rect2(p - sz / 2.0, sz), false, Color(1, 1, 1, alpha))


func _round_rect(r: Rect2, color: Color, width: float, filled: bool = false) -> void:
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(int(minf(r.size.y / 2.0, 14.0)))
	box.anti_aliasing = true
	if filled:
		box.bg_color = color
	else:
		box.draw_center = false
		box.border_color = color
		box.set_border_width_all(int(width))
	draw_style_box(box, r)


## Text centred on `p`, drawn at the screen's own size so it stays sharp.
func _text(p: Vector2, text: String, size_px: float, color: Color, pop: float = 1.0) -> void:
	text = tr(text)
	if pop <= 0.01 or _font == null:
		return
	var scale := _xf.get_scale().x
	var fs := maxi(8, roundi(size_px * scale * pop))
	var at := _xf * p
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var base := at + Vector2(-w / 2.0, (_font.get_ascent(fs) - _font.get_descent(fs)) / 2.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_string_outline(_font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(2, fs / 7), Color(0, 0, 0, 0.7 * color.a))
	draw_string(_font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
	draw_set_transform_matrix(_xf)


func _texture(path: String) -> Texture2D:
	if path == "":
		return null
	if not _textures.has(path):
		_textures[path] = load(path) if ResourceLoader.exists(path) else null
	return _textures[path]


static func _ease(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


static func _ease_back(x: float) -> float:
	if x <= 0.0:
		return 0.0
	var c := 1.70158
	return 1.0 + (c + 1.0) * pow(x - 1.0, 3.0) + c * pow(x - 1.0, 2.0)


## 0 -> 1 -> 0 over `length` seconds after an event (for a little pop).
static func _bump(since: float, length: float) -> float:
	if since < 0.0 or since > length:
		return 0.0
	return sin(since / length * PI)
