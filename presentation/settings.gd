extends Control
## Settings: the language (a flag each), sound and music, how the war is shown, the window. Fitted to
## the screen like New War, so nothing scrolls: the flags above, the choices under them in one column
## or, where there is room across, two; everything shrinks together until it fits.

var _col: VBoxContainer
var _flags: GridContainer
var _columns: HBoxContainer
var _left: VBoxContainer
var _right: VBoxContainer
var _rows: Array[Control] = []  ## the choices' rows, in order
var _texts: Array[Control] = []  ## every control with text, for its font size
var _flag_buttons: Array[Button] = []
var _flag_names: Array[Label] = []
var _sliders: Array[HSlider] = []
var _audio_checks: Array[CheckButton] = []
var _back: IconButton


func _ready() -> void:
	Ui.setup_screen(self)
	_col = Ui.centered_column(self, 10)
	WarSetup.title(_col, "Settings")

	_flags = _language_grid()
	_col.add_child(_flags)
	_columns = HBoxContainer.new()
	_columns.alignment = BoxContainer.ALIGNMENT_CENTER
	_col.add_child(_columns)
	_left = VBoxContainer.new()
	_right = VBoxContainer.new()
	_columns.add_child(_left)
	_columns.add_child(_right)

	_rows.append(_audio_row("Sound effects", GameSettings.sfx_enabled, GameSettings.sfx_volume,
		func(on: bool) -> void:
			GameSettings.sfx_enabled = on
			Sound.apply()
			Sound.play("toggle"),
		func(v: float) -> void:
			GameSettings.sfx_volume = v
			Sound.apply()))
	_rows.append(_audio_row("Music", GameSettings.music_enabled, GameSettings.music_volume,
		func(on: bool) -> void:
			GameSettings.music_enabled = on
			Music.apply()
			Sound.play("toggle"),
		func(v: float) -> void:
			GameSettings.music_volume = v
			Music.apply()))
	_rows.append(_switch("Dice count on every land", "", GameSettings.show_counts,
		func(on: bool) -> void: GameSettings.show_counts = on))
	_rows.append(_pick("Battle speed", GameSettings.ANIM_NAMES, GameSettings.anim_speed,
		func(i: int) -> void: GameSettings.anim_speed = i))
	_rows.append(_pick("Battle result", GameSettings.HOLD_NAMES, GameSettings.battle_hold,
		func(i: int) -> void: GameSettings.battle_hold = i))
	_rows.append(_switch("Show the computer's battles",
		"Off: the computer's attacks (on you too) are shown only on the map: an arrow for a second, then the outcome.",
		GameSettings.show_ai_battles, func(on: bool) -> void: GameSettings.show_ai_battles = on))
	_rows.append(_tips_row())
	if AppWindow.can_fullscreen():
		var full := CheckButton.new()
		full.text = "Full screen (F11)"
		full.button_pressed = GameSettings.fullscreen
		full.toggled.connect(func(on: bool) -> void: AppWindow.set_fullscreen(on))
		_texts.append(full)
		_rows.append(full)

	_back = IconButton.new(IconButton.Icon.BACK, false, "Back")
	_back.pressed.connect(_leave)
	var holder := CenterContainer.new()
	holder.add_child(_back)
	_col.add_child(holder)
	Ui.on_resize(_col, func() -> void: _fit.call_deferred())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave()


func _leave() -> void:
	GameSettings.save()
	get_tree().change_scene_to_file("res://presentation/main_menu.tscn")


func _fit() -> void:
	WarSetup.fit(_col, ["one", "two"], _arrange, 1.2)


## One column of choices or two; `s` scales the text, the flags and the sliders.
func _arrange(layout: Variant, s: float) -> void:
	var two: bool = layout == "two"
	var split := ceili(_rows.size() / 2.0) if two else _rows.size()
	for i in _rows.size():
		var row := _rows[i]
		var to := _left if i < split else _right
		if row.get_parent() != to:
			if row.get_parent() != null:
				row.get_parent().remove_child(row)
			to.add_child(row)
	_right.visible = two
	var gap := roundi(clampf(10.0 * s, 4.0, 12.0))
	_col.add_theme_constant_override("separation", gap)
	_columns.add_theme_constant_override("separation", roundi(28.0 * s))
	for box in [_left, _right]:
		box.add_theme_constant_override("separation", gap)
	var font := clampi(roundi(18.0 * s), 12, 22)
	for c in _texts:
		c.add_theme_font_size_override("font_size", font)
	var flag := roundf(clampf(54.0 * s, 34.0, 60.0))
	for b in _flag_buttons:
		b.custom_minimum_size = Vector2(flag, flag * 0.78)
	for l in _flag_names:
		l.add_theme_font_size_override("font_size", clampi(roundi(13.0 * s), 9, 14))
	_flags.columns = 10 if two and s >= 0.9 else 5
	_flags.add_theme_constant_override("h_separation", roundi(clampf(8.0 * s, 4.0, 10.0)))
	_flags.add_theme_constant_override("v_separation", roundi(clampf(6.0 * s, 2.0, 8.0)))
	for sl in _sliders:
		sl.custom_minimum_size.x = roundf(clampf(170.0 * s, 80.0, 200.0))
	for c in _audio_checks:
		c.custom_minimum_size.x = 0.0
	var widest := 0.0
	for c in _audio_checks:
		widest = maxf(widest, c.get_combined_minimum_size().x)
	for c in _audio_checks:  # both sliders start at the same place
		c.custom_minimum_size.x = widest
	var button := clampf(60.0 * s, 44.0, 60.0)
	_back.custom_minimum_size = Vector2(button, button)


## One flag per language, its own name under it. Choosing one switches the game at once: the screen is
## built again, every text in the new language.
func _language_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for lang in Localization.LANGUAGES:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		grid.add_child(cell)
		var b := Button.new()
		b.theme_type_variation = "FlagButton"
		b.toggle_mode = true
		b.button_pressed = lang["code"] == GameSettings.language
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = lang["name"]
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var flag := FlagIcon.new(lang["code"])
		flag.set_anchors_preset(Control.PRESET_FULL_RECT)  # fills the button, inside its frame
		flag.offset_left = 5
		flag.offset_top = 5
		flag.offset_right = -5
		flag.offset_bottom = -5
		b.add_child(flag)
		b.pressed.connect(_on_language_chosen.bind(lang["code"], b))
		Ui.hover_effect(b)
		cell.add_child(b)
		_flag_buttons.append(b)
		var name_label := Label.new()
		name_label.text = lang["name"]
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # a language's own name stays as it is
		cell.add_child(name_label)
		_flag_names.append(name_label)
	return grid


func _on_language_chosen(code: String, button: Button) -> void:
	if code == GameSettings.language:
		button.button_pressed = true  # choosing the chosen language again must not un-press it
		return
	GameSettings.language = code
	GameSettings.save()
	Localization.apply(code)
	get_tree().reload_current_scene()


## A switch and its volume slider on one line; the slider is greyed while the switch is off.
func _audio_row(text: String, on: bool, volume: float, toggled: Callable, changed: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var check := CheckButton.new()
	check.text = text
	check.button_pressed = on
	row.add_child(check)
	_texts.append(check)
	_audio_checks.append(check)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = volume
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.editable = on
	slider.modulate.a = 1.0 if on else 0.45
	slider.value_changed.connect(changed)
	row.add_child(slider)
	_sliders.append(slider)
	check.toggled.connect(func(now: bool) -> void:
		slider.editable = now
		slider.modulate.a = 1.0 if now else 0.45
		toggled.call(now))
	return row


func _switch(text: String, tip: String, on: bool, toggled: Callable) -> CheckButton:
	var check := CheckButton.new()
	check.text = text
	check.tooltip_text = tip
	check.button_pressed = on
	check.toggled.connect(func(now: bool) -> void:
		toggled.call(now)
		Sound.play("toggle"))
	_texts.append(check)
	return check


## A name and a list to pick from, on one line.
func _pick(text: String, names: Array, selected: int, picked: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := Label.new()
	l.text = text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	_texts.append(l)
	var pick := OptionButton.new()
	for n: String in names:
		pick.add_item(n)
	pick.selected = selected
	pick.item_selected.connect(picked)
	row.add_child(pick)
	_texts.append(pick)
	return row


## The help pages for new mechanics, and a button to see them all again.
func _tips_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var tips := _switch("Explain new rules", "The first time a war has a mythic rule, a page explains it.",
		GameSettings.show_tips, func(on: bool) -> void: GameSettings.show_tips = on)
	tips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(tips)
	var again := Button.new()
	again.text = "Again"
	again.disabled = GameSettings.seen_tips.is_empty()
	again.tooltip_text = "The holy sites, omens, heroes, rites, ages, forged dice and Epic realms are explained again, each the next time a war has it."
	again.pressed.connect(func() -> void:
		GameSettings.seen_tips.clear()
		GameSettings.show_tips = true
		tips.button_pressed = true
		again.disabled = true
		Sound.play("toggle"))
	row.add_child(again)
	_texts.append(again)
	return row
