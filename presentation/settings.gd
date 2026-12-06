extends Control


func _ready() -> void:
	Ui.setup_screen(self)
	var col := Ui.centered_column(self, 12)
	Ui.title(col, "Settings")

	_audio_row(col, "Sound effects", GameSettings.sfx_enabled, GameSettings.sfx_volume,
		func(on: bool) -> void:
			GameSettings.sfx_enabled = on
			Sound.apply()
			Sound.play("toggle"),
		func(v: float) -> void:
			GameSettings.sfx_volume = v
			Sound.apply())
	_audio_row(col, "Music", GameSettings.music_enabled, GameSettings.music_volume,
		func(on: bool) -> void:
			GameSettings.music_enabled = on
			Music.apply()
			Sound.play("toggle"),
		func(v: float) -> void:
			GameSettings.music_volume = v
			Music.apply())

	var counts := CheckButton.new()
	counts.text = "Show the number of dice on every territory"
	counts.button_pressed = GameSettings.show_counts
	counts.toggled.connect(func(on: bool) -> void:
		GameSettings.show_counts = on
		Sound.play("toggle"))
	col.add_child(counts)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	var l := Label.new()
	l.text = "Battle speed"
	row.add_child(l)
	var speed := OptionButton.new()
	for n in GameSettings.ANIM_NAMES:
		speed.add_item(n)
	speed.selected = GameSettings.anim_speed
	speed.item_selected.connect(func(i: int) -> void: GameSettings.anim_speed = i)
	row.add_child(speed)

	var hold_row := HBoxContainer.new()
	hold_row.add_theme_constant_override("separation", 12)
	col.add_child(hold_row)
	var hold_label := Label.new()
	hold_label.text = "Battle result shown"
	hold_row.add_child(hold_label)
	var hold := OptionButton.new()
	for n in GameSettings.HOLD_NAMES:
		hold.add_item(n)
	hold.selected = GameSettings.battle_hold
	hold.item_selected.connect(func(i: int) -> void: GameSettings.battle_hold = i)
	hold_row.add_child(hold)

	var rivals := CheckButton.new()
	rivals.text = "Show the computer's battles"
	rivals.tooltip_text = "Off: the computer's attacks (on you too) are shown only on the map: an arrow for a second, then the outcome."
	rivals.button_pressed = GameSettings.show_ai_battles
	rivals.toggled.connect(func(on: bool) -> void:
		GameSettings.show_ai_battles = on
		Sound.play("toggle"))
	col.add_child(rivals)

	var tips_row := HBoxContainer.new()
	tips_row.add_theme_constant_override("separation", 12)
	col.add_child(tips_row)
	var tips := CheckButton.new()
	tips.text = "Explain new mechanics when they first appear"
	tips.button_pressed = GameSettings.show_tips
	tips.toggled.connect(func(on: bool) -> void:
		GameSettings.show_tips = on
		Sound.play("toggle"))
	tips_row.add_child(tips)
	var again := Button.new()
	again.text = "Show them all again"
	again.disabled = GameSettings.seen_tips.is_empty()
	again.tooltip_text = "The holy sites, omens, heroes, rites, ages, forged dice and Epic realms are explained again, each the next time a war has it."
	again.pressed.connect(func() -> void:
		GameSettings.seen_tips.clear()
		GameSettings.show_tips = true
		tips.button_pressed = true
		again.disabled = true
		Sound.play("toggle"))
	tips_row.add_child(again)

	if AppWindow.can_fullscreen():
		var full := CheckButton.new()
		full.text = "Full screen (F11)"
		full.button_pressed = GameSettings.fullscreen
		full.toggled.connect(func(on: bool) -> void: AppWindow.set_fullscreen(on))
		col.add_child(full)

	var back := IconButton.new(IconButton.Icon.BACK, false, "Back")
	back.pressed.connect(func() -> void:
		GameSettings.save()
		get_tree().change_scene_to_file("res://presentation/main_menu.tscn"))
	var holder := CenterContainer.new()
	holder.add_child(back)
	col.add_child(holder)


## A switch and its volume slider on one line; the slider is greyed while the switch is off.
func _audio_row(col: Control, text: String, on: bool, volume: float, toggled: Callable, changed: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	var check := CheckButton.new()
	check.text = text
	check.button_pressed = on
	check.custom_minimum_size.x = 185 if Ui.is_narrow() else 215  # both sliders start at the same place
	row.add_child(check)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = volume
	slider.custom_minimum_size = Vector2(110 if Ui.is_narrow() else 200, 24)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.editable = on
	slider.modulate.a = 1.0 if on else 0.45
	slider.value_changed.connect(changed)
	row.add_child(slider)
	check.toggled.connect(func(now: bool) -> void:
		slider.editable = now
		slider.modulate.a = 1.0 if now else 0.45
		toggled.call(now))
