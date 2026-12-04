class_name ChoiceOverlay
extends ScreenOverlay
## A small page over the war asking for one of a few choices (a forged die's kind): a title, a line of
## text, and one button per option [{label, text, disabled, why}]; the choice is reported with `chosen`.

signal chosen(index: int)

var title_text: String
var body: String
var options: Array


func _init(page_title: String, text: String, choices: Array) -> void:
	super._init()
	title_text = page_title
	body = text
	options = choices


func _build() -> void:
	var k := k()
	var title := Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UiTheme.title_font())
	title.add_theme_font_size_override("font_size", roundi(26 * k))
	col.add_child(title)
	var line := Label.new()
	line.text = body
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.x = minf(room(), 560.0 * k)
	line.add_theme_font_size_override("font_size", roundi(15 * k))
	line.modulate = Color(1, 1, 1, 0.8)
	col.add_child(line)
	for i in options.size():
		var o: Dictionary = options[i]
		var b := Button.new()
		b.text = "%s\n%s" % [o["label"], o.get("text", "")] if o.get("text", "") != "" else o["label"]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = minf(room(), 520.0 * k)
		b.add_theme_font_size_override("font_size", roundi(16 * k))
		b.disabled = o.get("disabled", false)
		b.tooltip_text = o.get("why", "")
		b.pressed.connect(func() -> void:
			chosen.emit(i)
			close())
		col.add_child(b)
	back_row()
