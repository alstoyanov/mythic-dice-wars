class_name GameLayout
extends MarginContainer
## The frame shared by the Solo and Battle screens: a framed bar of texts (fill `info`), the board, an
## optional side panel (the move log) and the buttons (fill `buttons`; they wrap onto a second line
## when there is no room).
##
## An upright or roomy screen gets the texts on top, the board in the middle with the side panel
## beside it and the buttons at the bottom. A short, wide screen (a phone held sideways) gets the board
## at full height on the left, with the texts, side panel and buttons stacked on the right. The layout
## follows the window when it is resized or the phone is rotated; the game itself is untouched.

## Beside the board in the upright layout, the side panel only appears from this width on.
const SIDE_PANEL_MIN_WIDTH := 700.0

var info: VBoxContainer
var buttons: HFlowContainer
## The top bar's corners, either side of the texts (the war: Leave on the left, the age and the omen on
## the right).
var corner_left: HBoxContainer
var corner_right: HBoxContainer

var _bar: PanelContainer
var _board: Control
var _side: Control
var _side_wanted: bool
var _sideways := -1  # -1 until first arranged, then 0 or 1
var _spacer: Control  ## sideways: fills the column when the side panel is not shown
var _texts: Array = []  ## [label, lines on a wide screen, lines on a narrow one], see add_text


func _init(board: Control, side_panel: Control = null, side_wanted: bool = false) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_board = board
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side = side_panel
	_side_wanted = side_wanted
	_bar = PanelContainer.new()
	_bar.theme_type_variation = "TopBar"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_bar.add_child(row)
	corner_left = HBoxContainer.new()
	corner_left.alignment = BoxContainer.ALIGNMENT_BEGIN
	corner_left.size_flags_vertical = Control.SIZE_SHRINK_CENTER  # its buttons stay square when the texts take lines
	row.add_child(corner_left)
	info = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	corner_right = HBoxContainer.new()
	corner_right.alignment = BoxContainer.ALIGNMENT_END
	corner_right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(corner_right)
	buttons = HFlowContainer.new()
	buttons.alignment = FlowContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("h_separation", 8)
	buttons.add_theme_constant_override("v_separation", 8)


func _ready() -> void:
	Ui.on_resize(self, _arrange)


## A label for `info` that wraps when the line is too long for the screen. It always takes `lines` lines
## (`narrow_lines` on a narrow screen or in the sideways column), however long its text, cut short with "…"
## past them: the bar keeps its height, and the board its size, as the texts change.
func add_text(font_size: int, alpha: float = 1.0, lines: int = 1, narrow_lines: int = 2) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.add_theme_font_size_override("font_size", font_size)
	l.modulate = Color(1, 1, 1, alpha)
	info.add_child(l)
	_texts.append([l, lines, narrow_lines])
	_reserve_lines()
	return l


## Gives every text its fixed number of lines for the screen's shape.
func _reserve_lines() -> void:
	var narrow := Ui.is_narrow() or Ui.is_sideways()
	for t: Array in _texts:
		var l: Label = t[0]
		var n: int = t[2] if narrow else t[1]
		var fs := l.get_theme_font_size("font_size")
		var line := l.get_theme_font("font").get_height(fs) + l.get_theme_constant("line_spacing")
		l.max_lines_visible = n
		l.custom_minimum_size.y = ceilf(line * n)


func add_button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(90, 44)
	b.pressed.connect(on_press)
	Ui.hover_effect(b)
	buttons.add_child(b)
	return b


## A group of buttons that belong together (a framed row in `buttons`).
func add_group() -> HBoxContainer:
	var frame := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0, 0, 0, 0.28)
	box.border_color = Color(1, 1, 1, 0.1)
	box.set_border_width_all(1)
	box.set_corner_radius_all(10)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		box.set_content_margin(side, 4.0)
	frame.add_theme_stylebox_override("panel", box)
	buttons.add_child(frame)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	frame.add_child(row)
	return row


## Keeps the texts centred: both corners as wide as the wider one.
func balance_corners() -> void:
	corner_left.custom_minimum_size.x = 0.0
	corner_right.custom_minimum_size.x = 0.0
	var w := maxf(corner_left.get_combined_minimum_size().x, corner_right.get_combined_minimum_size().x)
	corner_left.custom_minimum_size.x = w
	corner_right.custom_minimum_size.x = w


func _arrange() -> void:
	var room := Ui.usable_size()
	var gap := 8 if Ui.is_compact() else 16
	for side in ["left", "right", "top", "bottom"]:
		add_theme_constant_override("margin_" + side, gap)
	Ui.apply_safe_area(self)
	var sideways := 1 if Ui.is_sideways() else 0
	if sideways != _sideways:
		_sideways = sideways
		_rebuild(sideways == 1, room)
	_reserve_lines()
	if _side != null:
		_side.visible = side_panel_shown()
		if _spacer != null:
			_spacer.visible = not _side.visible


## Whether the side panel is on screen: wanted, and not on a phone-sized screen (there it would leave
## the board too little room, and its rows too little to be read: the screen offers it full-screen).
func side_panel_shown() -> bool:
	var room := Ui.usable_size()
	return _side != null and _side_wanted and not Ui.is_compact() and room.x >= SIDE_PANEL_MIN_WIDTH


## Moves the parts into a fresh set of containers for the chosen arrangement.
func _rebuild(sideways: bool, room: Vector2) -> void:
	_spacer = null
	for part: Control in [_bar, _board, _side, buttons]:
		if part != null and part.get_parent() != null:
			part.get_parent().remove_child(part)
	for old in get_children():
		remove_child(old)
		old.queue_free()
	if sideways:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		add_child(row)
		row.add_child(_board)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 8)
		column.custom_minimum_size.x = clampf(room.x * 0.3, 220.0, 320.0)
		row.add_child(column)
		column.add_child(_bar)
		var spacer := Control.new()  # pushes the buttons down when there is no side panel to fill the space
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_spacer = spacer
		if _side != null:
			_side.size_flags_vertical = Control.SIZE_EXPAND_FILL
			column.add_child(_side)
		column.add_child(spacer)
		column.add_child(buttons)
	else:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 10)
		add_child(col)
		col.add_child(_bar)
		var middle := HBoxContainer.new()
		middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
		middle.add_theme_constant_override("separation", 12)
		col.add_child(middle)
		middle.add_child(_board)
		if _side != null:
			_side.size_flags_vertical = Control.SIZE_FILL
			middle.add_child(_side)
		col.add_child(buttons)
