class_name RulesOverlay
extends ScreenOverlay
## New War's Custom rules (docs/MECHANICS.md §2.1): a switch for each mythic mechanic that is available
## (Mechanics.AVAILABLE), with its one-line summary. Changes GameSettings.custom_rules as they are made.

signal changed


func _build() -> void:
	var k := k()
	var title := Label.new()
	title.text = "Custom rules"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UiTheme.title_font())
	title.add_theme_font_size_override("font_size", roundi(28 * k))
	col.add_child(title)
	var intro := Label.new()
	intro.text = "Each mechanic adds to the rules of a war; with none, the war is Classic."
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size.x = minf(room(), 620.0 * k)
	intro.add_theme_font_size_override("font_size", roundi(15 * k))
	intro.modulate = Color(1, 1, 1, 0.8)
	col.add_child(intro)
	for id in Mechanics.available():
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		col.add_child(row)
		var check := CheckButton.new()
		check.text = Mechanics.NAMES[id]
		check.button_pressed = GameSettings.custom_rules.has(id)
		check.add_theme_font_size_override("font_size", roundi(18 * k))
		check.toggled.connect(func(on: bool) -> void:
			Sound.play("toggle")
			if on and not GameSettings.custom_rules.has(id):
				GameSettings.custom_rules.append(id)
			elif not on:
				GameSettings.custom_rules.erase(id)
			changed.emit())
		row.add_child(check)
		var line := Label.new()
		line.text = Mechanics.SUMMARY[id]
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = minf(room(), 620.0 * k)
		line.add_theme_font_size_override("font_size", roundi(14 * k))
		line.modulate = Color(1, 1, 1, 0.75)
		row.add_child(line)
	back_row()
