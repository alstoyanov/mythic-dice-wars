class_name TipOverlay
extends ScreenOverlay
## A mythic mechanic explained the first time a war has it (docs/MECHANICS.md §13): its name and the
## text of Mechanics.TEXT. "No more tips" turns them off (Settings turns them on again).

var title_text: String
var body: String


func _init(page_title: String, text: String) -> void:
	super._init()
	title_text = page_title
	body = text


func _build() -> void:
	var k := k()
	var title := Label.new()
	title.text = tr(title_text)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UiTheme.title_font())
	title.add_theme_font_size_override("font_size", roundi(26 * k))
	col.add_child(title)
	var line := Label.new()
	line.text = tr(body)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.x = minf(room(), 640.0 * k)
	line.add_theme_font_size_override("font_size", roundi(16 * k))
	col.add_child(line)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", roundi(20 * k))
	col.add_child(row)
	var ok := Button.new()
	ok.text = tr("Got it")
	ok.pressed.connect(close)
	row.add_child(ok)
	var stop := Button.new()
	stop.text = tr("No more tips")
	stop.tooltip_text = tr("Settings can turn them on again.")
	stop.pressed.connect(func() -> void:
		GameSettings.show_tips = false
		GameSettings.save()
		close())
	row.add_child(stop)
